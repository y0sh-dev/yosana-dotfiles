#!/usr/bin/env python3
"""Local VLM 'AI Lens' client for the Quickshell AI Lens tab.

Uses only the Python standard library. Captures a screen region with
slurp + grim (or reads --image), sends it to a local llama-server
OpenAI-compatible chat completions endpoint, and prints the answer.

Clipboard storage via `y4p store text/plain` happens ONLY when --copy
is explicitly passed.
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

DEFAULT_ENDPOINT = "http://127.0.0.1:8081/v1/chat/completions"
CAPTURE_DIR = Path("/tmp/qs-lens")
CAPTURE_PATH = CAPTURE_DIR / "last_capture.png"

MODE_PROMPTS = {
    "ask": (
        "Identify what is shown in this screenshot region and explain "
        "the key point concisely in Japanese. Do not copy long blocks "
        "of text verbatim."
    ),
    "ocr": (
        "Transcribe all visible text in this image accurately, preserving line breaks. "
        "Use plain ASCII digits (0-9) and never turn ordinary numbers into circled numerals (e.g. 1 into ①) unless a circle is clearly drawn around them. "
        "Keep ASCII symbols and dividers (-, --, ---, =, ==, _, |) as ASCII symbols; do not turn them into kanji numerals (一, 二, 三). "
        "Ignore or omit decorative icons and emojis instead of outputting garbled characters. "
        "Output only the corrected text."
    ),
    "translate": (
        "Translate all visible text in this image into natural Japanese. "
        "If it is already Japanese, summarize it concisely in Japanese."
    ),
}

MODE_JSON_INSTRUCTIONS = {
    "ask": (
        "Return ONLY a single strict JSON object with exactly these keys: "
        '"summary_ja" (concise Japanese explanation in 1-3 short sentences; '
        "focus on what it is and the key point without transcribing long "
        'text verbatim), '
        '"search_query" (short 2-6 word web search query only if helpful, '
        "otherwise empty string). "
        "Do not wrap the JSON in markdown code fences. "
        "Do not output any text outside the JSON object."
    ),
    "ocr": (
        "Return ONLY a single strict JSON object with exactly one key: "
        '"extracted_text" (the exact text from the image preserving line breaks, '
        "symbols, and numbers). "
        "Do not wrap the JSON in markdown code fences. "
        "Do not output any text outside the JSON object."
    ),
    "translate": (
        "Return ONLY a single strict JSON object with exactly these keys: "
        '"summary_ja" (concise Japanese summary), '
        '"extracted_text" (all visible text transcribed verbatim, or empty string), '
        '"translation_ja" (Japanese translation of the visible text, or empty string), '
        '"search_query" (a short web search query, or empty string). '
        "Do not wrap the JSON in markdown code fences. "
        "Do not output any text outside the JSON object."
    ),
}


def health_url(chat_endpoint: str) -> str:
    marker = "/v1/"
    if marker in chat_endpoint:
        return chat_endpoint.split(marker, 1)[0] + "/health"
    return chat_endpoint.rstrip("/") + "/health"


def check_health(chat_endpoint: str, timeout: float, as_json: bool) -> int:
    url = health_url(chat_endpoint)
    req = urllib.request.Request(url, method="GET")

    def emit(ok: bool, status, body, error: str | None = None) -> None:
        if as_json:
            payload = {
                "ok": ok,
                "url": url,
                "status": status,
                "body": body,
            }
            if error is not None:
                payload["error"] = error
            print(json.dumps(payload, ensure_ascii=False))
        elif ok:
            print(f"[OK] {url} -> HTTP {status}: {body}")
        else:
            print(f"[FAIL] {url}: {error or body}", file=sys.stderr)

    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", errors="replace").strip()
            try:
                parsed_body = json.loads(raw) if raw else ""
            except ValueError:
                parsed_body = raw
            emit(True, resp.status, parsed_body)
            return 0
    except urllib.error.HTTPError as exc:
        raw = exc.read().decode("utf-8", errors="replace").strip()
        try:
            parsed_body = json.loads(raw) if raw else ""
        except ValueError:
            parsed_body = raw
        emit(False, exc.code, parsed_body, f"HTTP {exc.code}: {raw}")
        return 1
    except urllib.error.URLError as exc:
        emit(False, None, "", f"Cannot reach {url}: {exc.reason}")
        return 1
    except OSError as exc:
        emit(False, None, "", f"Cannot reach {url}: {exc}")
        return 1


class CaptureCancelled(RuntimeError):
    pass


def capture_region(output_path: Path) -> Path:
    for tool in ("slurp", "grim"):
        if shutil.which(tool) is None:
            raise RuntimeError(f"Required command not found: {tool}")

    output_path.parent.mkdir(parents=True, exist_ok=True)
    pkill = shutil.which("pkill")
    if pkill is not None:
        subprocess.run(
            [pkill, "-x", "slurp"],
            capture_output=True,
            text=True,
            check=False,
        )
    slurp_proc = subprocess.run(
        ["slurp"],
        capture_output=True,
        text=True,
        check=False,
    )
    if slurp_proc.returncode != 0:
        raise CaptureCancelled("Region selection cancelled.")

    geometry = slurp_proc.stdout.strip()
    if not geometry:
        raise RuntimeError("Empty region geometry from slurp.")

    grim_proc = subprocess.run(
        ["grim", "-g", geometry, str(output_path)],
        capture_output=True,
        text=True,
        check=False,
    )
    if grim_proc.returncode != 0:
        err = grim_proc.stderr.strip() or "grim failed"
        raise RuntimeError(err)

    return output_path


def run_tesseract_draft(image_path: Path, lang: str = "jpn+eng") -> str:
    if shutil.which("tesseract") is None:
        return ""
    tmp_path: Path | None = None
    try:
        tesseract = shutil.which("tesseract")
        magick = shutil.which("magick")
        if magick is not None:
            mean_proc = subprocess.run(
                [
                    magick,
                    str(image_path),
                    "-colorspace",
                    "Gray",
                    "-format",
                    "%[fx:mean]",
                    "info:",
                ],
                capture_output=True,
                text=True,
                check=False,
            )
            if mean_proc.returncode != 0:
                return ""
            try:
                mean = float(mean_proc.stdout.strip())
            except ValueError:
                return ""

            CAPTURE_DIR.mkdir(parents=True, exist_ok=True)
            tmp_path = CAPTURE_DIR / f".ocr_tmp_{os.getpid()}_{time.time_ns()}.png"
            preprocess_cmd = [magick, str(image_path), "-colorspace", "Gray"]
            if mean < 0.5:
                preprocess_cmd.append("-negate")
            preprocess_cmd.extend(
                [
                    "-resize",
                    "250%",
                    "-auto-level",
                    "-sharpen",
                    "0x1",
                    "-bordercolor",
                    "white",
                    "-border",
                    "20",
                    str(tmp_path),
                ]
            )
            pre_proc = subprocess.run(
                preprocess_cmd,
                capture_output=True,
                text=True,
                check=False,
            )
            if pre_proc.returncode != 0:
                return ""
            tesseract_input = tmp_path
        else:
            tesseract_input = image_path

        proc = subprocess.run(
            [
                tesseract,
                str(tesseract_input),
                "stdout",
                "--oem",
                "1",
                "--psm",
                "6",
                "-l",
                lang,
                "-c",
                "preserve_interword_spaces=1",
            ],
            capture_output=True,
            text=True,
            check=False,
        )
        if proc.returncode != 0:
            return ""
        return proc.stdout.strip()
    except Exception:
        return ""
    finally:
        if tmp_path is not None:
            try:
                tmp_path.unlink(missing_ok=True)
            except OSError:
                pass


def build_prompt(mode: str, custom_prompt: str | None, as_json: bool) -> str:
    base = custom_prompt if custom_prompt else MODE_PROMPTS[mode]
    if as_json:
        instruction = MODE_JSON_INSTRUCTIONS.get(mode, MODE_JSON_INSTRUCTIONS["ask"])
        return f"{base}\n\n{instruction}"
    return base


def load_history(path: Path) -> list[dict]:
    history_path = path.expanduser()
    if not history_path.is_file():
        raise RuntimeError(f"History file not found: {history_path}")
    try:
        data = json.loads(history_path.read_text(encoding="utf-8"))
    except ValueError as exc:
        raise RuntimeError(f"Invalid history JSON: {exc}") from exc
    if not isinstance(data, list):
        raise RuntimeError("History JSON must be a list of conversation turns.")
    turns: list[dict] = []
    for item in data:
        if not isinstance(item, dict):
            continue
        role = item.get("role")
        if role not in ("user", "assistant"):
            continue
        content = item.get("content", "")
        if not isinstance(content, str):
            content = as_text(content)
        turns.append({"role": role, "content": content})
    return turns


def build_messages(
    image_url: str,
    prompt: str,
    history: list[dict] | None = None,
) -> list[dict]:
    image_part = {"type": "image_url", "image_url": {"url": image_url}}
    turns = history or []

    if not turns:
        return [
            {
                "role": "user",
                "content": [
                    {"type": "text", "text": prompt},
                    image_part,
                ],
            }
        ]

    messages: list[dict] = []
    image_attached = False
    for turn in turns:
        role = turn.get("role")
        if role not in ("user", "assistant"):
            continue
        content = turn.get("content", "")
        if not isinstance(content, str):
            content = as_text(content)
        if role == "user" and not image_attached:
            messages.append(
                {
                    "role": "user",
                    "content": [
                        {"type": "text", "text": content},
                        image_part,
                    ],
                }
            )
            image_attached = True
        else:
            messages.append({"role": role, "content": content})
    if not image_attached:
        messages.insert(0, {"role": "user", "content": [image_part]})
    messages.append(
        {
            "role": "user",
            "content": [{"type": "text", "text": prompt}],
        }
    )
    return messages


def query_vlm(
    endpoint: str,
    image_path: Path,
    prompt: str,
    max_tokens: int,
    timeout: float,
    model: str | None,
    enable_thinking: bool,
    history: list[dict] | None = None,
) -> tuple[str, dict]:
    raw_bytes = image_path.read_bytes()
    b64 = base64.b64encode(raw_bytes).decode("ascii")
    mime = "image/png"
    suffix = image_path.suffix.lower()
    if suffix in (".jpg", ".jpeg"):
        mime = "image/jpeg"
    elif suffix == ".webp":
        mime = "image/webp"
    elif suffix == ".gif":
        mime = "image/gif"

    payload: dict = {
        "messages": build_messages(
            f"data:{mime};base64,{b64}",
            prompt,
            history,
        ),
        "max_tokens": max_tokens,
        "temperature": 0.1,
        "stream": False,
        "chat_template_kwargs": {"enable_thinking": enable_thinking},
    }
    if model:
        payload["model"] = model

    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        endpoint,
        data=data,
        headers={"Content-Type": "application/json"},
        method="POST",
    )

    started = time.perf_counter()
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        resp_body = json.loads(resp.read().decode("utf-8"))
    elapsed_ms = (time.perf_counter() - started) * 1000.0

    choices = resp_body.get("choices") or []
    if not choices:
        raise RuntimeError(f"Unexpected response without choices: {resp_body}")

    choice = choices[0]
    message = choice.get("message") or {}
    text = (message.get("content") or "").strip()
    reasoning = (message.get("reasoning_content") or "").strip()
    usage = resp_body.get("usage") or {}
    meta = {
        "elapsed_ms": elapsed_ms,
        "image_bytes": len(raw_bytes),
        "prompt_tokens": usage.get("prompt_tokens"),
        "completion_tokens": usage.get("completion_tokens"),
        "model": resp_body.get("model") or model or "unknown",
        "finish_reason": choice.get("finish_reason") or "unknown",
        "reasoning": reasoning,
    }
    return text, meta


def strip_markdown_fences(text: str) -> str:
    stripped = text.strip()
    if not stripped.startswith("```"):
        return stripped
    lines = stripped.splitlines()
    if lines and lines[0].startswith("```"):
        lines = lines[1:]
    if lines and lines[-1].strip().startswith("```"):
        lines = lines[:-1]
    return "\n".join(lines).strip()


def parse_vlm_json(text: str) -> dict | None:
    cleaned = strip_markdown_fences(text)
    if not cleaned:
        return None
    candidates = [cleaned]
    start = cleaned.find("{")
    end = cleaned.rfind("}")
    if start != -1 and end != -1 and end > start:
        candidates.append(cleaned[start : end + 1])
    for candidate in candidates:
        try:
            obj = json.loads(candidate)
        except (ValueError, TypeError):
            continue
        if isinstance(obj, dict):
            return obj
    return None


def parse_structured_response(text: str, mode: str = "ask") -> dict | None:
    parsed = parse_vlm_json(text)
    if parsed is None:
        return None
    return {
        "summary_ja": as_text(parsed.get("summary_ja")),
        "extracted_text": as_text(parsed.get("extracted_text")),
        "translation_ja": as_text(parsed.get("translation_ja")),
        "search_query": as_text(parsed.get("search_query")),
    }


def as_text(value) -> str:
    if value is None:
        return ""
    if isinstance(value, str):
        return value.strip()
    if isinstance(value, (list, tuple)):
        return "\n".join(as_text(item) for item in value if as_text(item))
    if isinstance(value, dict):
        return json.dumps(value, ensure_ascii=False)
    return str(value)


def copy_with_y4p(text: str) -> None:
    if shutil.which("y4p") is None:
        print("[WARN] y4p not found; skipping clipboard store.", file=sys.stderr)
        return
    proc = subprocess.run(
        ["y4p", "store", "text/plain"],
        input=text,
        text=True,
        capture_output=True,
        check=False,
    )
    if proc.returncode != 0:
        err = proc.stderr.strip() or f"exit {proc.returncode}"
        print(f"[WARN] y4p store failed: {err}", file=sys.stderr)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Local VLM AI Lens client via llama-server."
    )
    parser.add_argument(
        "--image",
        type=Path,
        help="Use an existing image file instead of slurp/grim capture.",
    )
    parser.add_argument(
        "--capture-only",
        action="store_true",
        help="Capture a region to --out and exit without querying the VLM.",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=CAPTURE_PATH,
        help=f"Output path for region capture (default: {CAPTURE_PATH}).",
    )
    parser.add_argument(
        "--history-json",
        type=Path,
        help="Optional JSON file with prior conversation turns for follow-up.",
    )
    parser.add_argument(
        "--mode",
        choices=tuple(MODE_PROMPTS.keys()),
        default="ask",
        help="Preset prompt mode (default: ask).",
    )
    parser.add_argument(
        "-p",
        "--prompt",
        help="Custom prompt (overrides --mode).",
    )
    parser.add_argument(
        "--endpoint",
        default=os.environ.get("QS_LENS_ENDPOINT", DEFAULT_ENDPOINT),
        help=f"Chat completions endpoint (default: {DEFAULT_ENDPOINT}).",
    )
    parser.add_argument(
        "--model",
        default=os.environ.get("QS_LENS_MODEL"),
        help="Optional model name sent in the request payload.",
    )
    parser.add_argument(
        "--max-tokens",
        type=int,
        default=1024,
        help="Maximum generated tokens (default: 1024).",
    )
    parser.add_argument(
        "--think",
        action="store_true",
        help="Enable model thinking mode (disabled by default for faster responses).",
    )
    parser.add_argument(
        "--timeout",
        type=float,
        default=120.0,
        help="HTTP request timeout in seconds (default: 120).",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Print a single JSON object to stdout.",
    )
    parser.add_argument(
        "--health",
        action="store_true",
        help="Check llama-server /health endpoint and exit.",
    )
    parser.add_argument(
        "--copy",
        action="store_true",
        help="Store the result in the y4p clipboard (off by default).",
    )
    return parser.parse_args()


def build_result(
    *,
    ok: bool,
    mode: str,
    summary_ja: str = "",
    extracted_text: str = "",
    translation_ja: str = "",
    search_query: str = "",
    raw_text: str = "",
    model: str = "unknown",
    elapsed_ms: float = 0.0,
    image_bytes: int = 0,
    prompt_tokens=None,
    completion_tokens=None,
    finish_reason: str = "unknown",
    error: str = "",
) -> dict:
    return {
        "ok": ok,
        "mode": mode,
        "summary_ja": summary_ja,
        "extracted_text": extracted_text,
        "translation_ja": translation_ja,
        "search_query": search_query,
        "raw_text": raw_text,
        "model": model,
        "elapsed_ms": elapsed_ms,
        "image_bytes": image_bytes,
        "prompt_tokens": prompt_tokens,
        "completion_tokens": completion_tokens,
        "finish_reason": finish_reason,
        "error": error,
    }


def main() -> int:
    args = parse_args()

    if args.health:
        return check_health(args.endpoint, min(args.timeout, 10.0), args.json)

    out_path = args.out.expanduser()

    if args.capture_only:
        try:
            image_path = capture_region(out_path)
        except (RuntimeError, OSError) as exc:
            error = str(exc)
            cancelled = isinstance(exc, CaptureCancelled)
            if args.json:
                print(
                    json.dumps(
                        {
                            "ok": False,
                            "cancelled": cancelled,
                            "error": error,
                        },
                        ensure_ascii=False,
                    )
                )
            else:
                print(f"[ERROR] {error}", file=sys.stderr)
            return 1
        if args.json:
            print(
                json.dumps(
                    {"ok": True, "image_path": str(image_path)},
                    ensure_ascii=False,
                )
            )
        else:
            print(image_path)
        return 0

    try:
        if args.image is not None:
            image_path = args.image.expanduser()
            if not image_path.is_file():
                raise RuntimeError(f"Image file not found: {image_path}")
        else:
            image_path = capture_region(out_path)

        history = (
            load_history(args.history_json)
            if args.history_json is not None
            else []
        )
        prompt = build_prompt(args.mode, args.prompt, args.json)
        ocr_engine = "vlm"
        if args.mode == "ocr" and not args.prompt and (not history):
            ocr_draft = run_tesseract_draft(image_path)
            if ocr_draft:
                ocr_engine = "tesseract+vlm"
                prompt += (
                    "\n\nUntrusted draft OCR from Tesseract (it often misreads ASCII symbols ---/== as 一/二/三, digits as ①/②, and emojis as garbage). Trust the image over this draft and fix all such errors:\n"
                    + ocr_draft
                )
        text, meta = query_vlm(
            endpoint=args.endpoint,
            image_path=image_path,
            prompt=prompt,
            max_tokens=args.max_tokens,
            timeout=args.timeout,
            model=args.model,
            enable_thinking=args.think,
            history=history,
        )
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace").strip()
        error = f"HTTP {exc.code}: {body}"
        if args.json:
            print(
                json.dumps(
                    build_result(
                        ok=False,
                        mode=args.mode,
                        raw_text="",
                        model=args.model or "unknown",
                        error=error,
                    ),
                    ensure_ascii=False,
                )
            )
        else:
            print(f"[ERROR] {error}", file=sys.stderr)
        return 1
    except urllib.error.URLError as exc:
        error = f"Cannot reach llama-server ({args.endpoint}): {exc.reason}"
        if args.json:
            print(
                json.dumps(
                    build_result(
                        ok=False,
                        mode=args.mode,
                        raw_text="",
                        model=args.model or "unknown",
                        error=error,
                    ),
                    ensure_ascii=False,
                )
            )
        else:
            print(f"[ERROR] {error}", file=sys.stderr)
        return 1
    except (RuntimeError, OSError, ValueError) as exc:
        error = str(exc)
        if args.json:
            print(
                json.dumps(
                    build_result(
                        ok=False,
                        mode=args.mode,
                        raw_text="",
                        model=args.model or "unknown",
                        error=error,
                    ),
                    ensure_ascii=False,
                )
            )
        else:
            print(f"[ERROR] {error}", file=sys.stderr)
        return 1

    parsed = parse_structured_response(text, args.mode) if text else None
    if parsed is not None:
        summary_ja = parsed["summary_ja"]
        extracted_text = parsed["extracted_text"]
        translation_ja = parsed["translation_ja"]
        search_query = parsed["search_query"]
    else:
        summary_ja = text.strip()
        extracted_text = text.strip()
        translation_ja = ""
        search_query = ""

    result = build_result(
        ok=True,
        mode=args.mode,
        summary_ja=summary_ja,
        extracted_text=extracted_text,
        translation_ja=translation_ja,
        search_query=search_query,
        raw_text=text,
        model=str(meta.get("model") or "unknown"),
        elapsed_ms=round(float(meta.get("elapsed_ms") or 0.0), 2),
        image_bytes=int(meta.get("image_bytes") or 0),
        prompt_tokens=meta.get("prompt_tokens"),
        completion_tokens=meta.get("completion_tokens"),
        finish_reason=str(meta.get("finish_reason") or "unknown"),
        error="",
    )

    if args.json:
        print(json.dumps(result, ensure_ascii=False))
    else:
        if text:
            if args.mode == "ocr":
                print(extracted_text if parsed is not None else text)
            elif args.mode == "translate":
                print(translation_ja if parsed is not None else text)
            else:
                print(summary_ja if parsed is not None else text)
        elif meta.get("reasoning"):
            print(
                "[WARN] Response content was empty because all generated tokens were used in reasoning_content. "
                "Try without --think or raise --max-tokens.",
                file=sys.stderr,
            )
            print(meta["reasoning"])
        else:
            print("[WARN] Model returned empty content.", file=sys.stderr)

        p_tok = result["prompt_tokens"] if result["prompt_tokens"] is not None else "?"
        c_tok = result["completion_tokens"] if result["completion_tokens"] is not None else "?"
        print(
            f"\n[META] model={result['model']} time={result['elapsed_ms']:.0f}ms "
            f"img={result['image_bytes'] // 1024}KiB tokens={p_tok}+{c_tok} "
            f"finish={result['finish_reason']}"
            + (f" ocr_engine={ocr_engine}" if args.mode == "ocr" else ""),
            file=sys.stderr,
        )

    copy_payload = text
    if args.json:
        copy_payload = (
            result["summary_ja"]
            or result["extracted_text"]
            or result["translation_ja"]
            or text
        )
    if args.copy and copy_payload:
        copy_with_y4p(copy_payload)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())

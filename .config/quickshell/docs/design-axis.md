# Quickshell Design Axis

Concise reference distilled from Apple HIG principles and adapted to this dotfiles' dark, unmanned-station aesthetic (`PHILOSOPHY.md`). Rules are starting points — any deviation must be justifiable in one sentence.

## 1. Surfaces & Depth
- **Outer panel shell**: `color: Theme.panelBgSoft` (opaque matte charcoal-obsidian, micro-tinted from `#0c0c0c`), `border.width: 0`, `radius: Math.round(Theme.radiusPanel * Theme.uiScale)`.
- **Inner Bento cards**: `color: Theme.cardBg` (opaque raised matte plate, micro-tinted from `#141414`), `border.width: 0`. Avoid nesting bordered boxes inside bordered boxes.
- **Opaque micro-tinted matte step ladder**: `cardInset #060606` < `panelBg #080808` < `panelBgSoft #0c0c0c` < `cardBg #141414` < `cardBgHover #1c1c1c` < `cardBgPressed #232323`, each tinted 1.5–6.5% by `Theme.accent` while remaining fully opaque (zero wallpaper bleed-through); top 1px reflected highlight `cardHighlightTop` (`#1f1f1f` tinted 8% by `Theme.accent`; no four-sided borders).
- **Concentric radius**: inner radius = outer radius minus padding (`Theme.radiusPanel` 18 / `Theme.radiusWindow` 14 / `Theme.radiusPill` 10 / `Theme.radiusSmall` 6).
- **Dark-only**: Do not design for light-theme inversion. Guard contrast against arbitrary Pywal wallpapers (`Theme.contrastRatio()`).

## 2. Spacing & Layout
- Use `Theme.space*` scale (`4 / 8 / 12 / 16 / 20 / 24 / 32`).
- Standardise card left/right padding at `18 * Theme.uiScale` across peer panels.
- Primary panels (`UPLINK`, `Audio`, `Mesh`) should fit their fixed pane without vertical scrolling at 1440p.
- Inset horizontal fill bars (`anchors.leftMargin` / `rightMargin` matching text padding, small `radius`) so Qt Quick's rectangular `clip: true` never pokes bars outside rounded corners.

## 3. Typography
- **Single font family**: `Theme.fontFamily` (`FiraCode Nerd Font`).
- **Readable floor: 12px (`Theme.fontCaption`)**. Avoid shrinking secondary metadata to 10px — squinting steals attention. Build hierarchy via **contrast (`Theme.subtextDim` vs `Theme.fgSoft`), weight, and scale ratio against hero numerals**.
- Use semantic tokens (`Theme.fontCaption` 12 / `fontBody` 14 / `fontSubtitle` 16 / `fontTitle` 18) rather than raw literals.

## 4. Controls & Visual Rhythm
- **Quiet actions**: Secondary actions (e.g. `btop ↗`, `RECON`, `SEVER`, `Apps`, `EQ`, DSP toggles) sit quietly in `Theme.subtext` and light up (`Theme.accent` / `Theme.urgent`) only on hover. Do not crowd hero numerals with bright pill capsules.
- **Hero contrast**: Pair one dominant focal element (large numeral, live VU meter, clock) with calm, minimal supporting metadata. Avoid explanatory sentences/captions.
- **Straight geometry**: Prefer crisp 90° orthogonal lines over decorative curves.

## 5. Motion (Intentional Override)
- Keep the transit/Tokyo-station animation system in `Theme.qml` (`Easing.BezierSpline`, decoupled opacity curves, unclipped slide tracks) rather than forcing generic `Easing.OutCubic`.
- Keep high-frequency hover/press feedback snappy (`60–150ms`).

## 6. Verification (Mandatory)
- Static check: `/usr/lib/qt6/bin/qmllint <modified.qml>` -> exit 0, zero errors.
- Runtime check: `quickshell log --tail 20` -> confirm `INFO: Configuration Loaded` with zero `ERROR:` lines after reload (`qmllint` misses runtime errors like read-only `implicitHeight` on `Row`/`Column`).
- Never assign `implicitHeight` on `Row` or `Column` (use `Layout.preferredHeight`).

#!/usr/bin/env python3
"""
net_monitor.py - High-Reliability Event & Telemetry Network Monitor
Combines /sys/class/net, iw, ip, /proc/net/dev, and tailscale.
Outputs clean single-line JSON stream to stdout for Quickshell consumption.
"""

import sys
import os
import time
import json
import subprocess
import re
import shutil
import socket
import selectors
import signal

IFACE_SKIP_PREFIXES = ("tailscale", "docker", "veth", "br", "tun", "tap")

# Linux rtnetlink multicast groups (RTMGRP_* constants).
RTMGRP_LINK = 1
RTMGRP_IPV4_IFADDR = 0x10
RTMGRP_IPV4_ROUTE = 0x40
RTMGRP_IPV6_IFADDR = 0x100
RTMGRP_IPV6_ROUTE = 0x400

TICK_INTERVAL = 1.5
EVENT_DEBOUNCE = 0.2
LINK_REFRESH_INTERVAL = 30.0
WIFI_REFRESH_INTERVAL = 6.0
TAILSCALE_REFRESH_INTERVAL = 15.0
HEAVY_REFRESH_INTERVAL = 30.0
HEAVY_EVENT_MIN_INTERVAL = 3.0
ERROR_BACKOFF = 1.0

_STOP = False
_SELECTOR = None
_NL_SOCK = None


def _handle_stop_signal(signum, frame):
    global _STOP
    _STOP = True
    # Unblock the selector promptly; the main loop performs final cleanup.
    try:
        if _SELECTOR is not None:
            _SELECTOR.close()
    except Exception:
        pass
    try:
        if _NL_SOCK is not None:
            _NL_SOCK.close()
    except Exception:
        pass


def _is_virtual_interface(name):
    return name == "lo" or name.startswith(IFACE_SKIP_PREFIXES)


def get_default_interface():
    # Check default route interface via /proc/net/route
    try:
        with open("/proc/net/route") as f:
            for line in f.readlines()[1:]:
                parts = line.strip().split()
                if len(parts) >= 2 and parts[1] == "00000000":
                    return parts[0]
    except Exception:
        pass
    # Fallback: scan /sys/class/net for a usable physical interface
    candidates = []
    try:
        for name in sorted(os.listdir("/sys/class/net/")):
            if not _is_virtual_interface(name):
                candidates.append(name)
    except Exception:
        pass
    for name in candidates:
        try:
            with open(f"/sys/class/net/{name}/operstate") as f:
                if f.read().strip() == "up":
                    return name
        except Exception:
            pass
    if candidates:
        return candidates[0]
    return ""


def get_ip_address(iface):
    if not iface or not shutil.which("ip"):
        return "—"
    try:
        res = subprocess.run(["ip", "-4", "-brief", "addr", "show", iface], capture_output=True, text=True, timeout=1.5)
        parts = res.stdout.strip().split()
        if len(parts) >= 3:
            return parts[2].split("/")[0]
    except Exception:
        pass
    return "—"

def get_wifi_telemetry(iface):
    # Query kernel wireless telemetry for the resolved physical interface
    telemetry = {
        "connected": False,
        "ssid": "",
        "rssi": -100,
        "freq": "—",
        "band": "—",
        "phyRate": "—"
    }

    try:
        if not iface or not shutil.which("iw"):
            raise RuntimeError("iw unavailable")
        res = subprocess.run(["iw", "dev", iface, "link"], capture_output=True, text=True, timeout=1.5)
        out = res.stdout
        if "Connected to" in out:
            telemetry["connected"] = True
            
            # SSID
            m = re.search(r"SSID:\s*(.+)", out)
            if m:
                telemetry["ssid"] = m.group(1).strip()
            
            # Signal
            m = re.search(r"signal:\s*(-?\d+)\s*dBm", out)
            if m:
                telemetry["rssi"] = int(m.group(1))

            # Freq
            m = re.search(r"freq:\s*(\d+)", out)
            if m:
                freq_mhz = int(m.group(1))
                freq_ghz = freq_mhz / 1000.0
                if freq_mhz >= 5955:
                    telemetry["band"] = "6GHz (Wi-Fi 6E)"
                elif freq_mhz >= 5000:
                    telemetry["band"] = "5GHz (High Band)"
                else:
                    telemetry["band"] = "2.4GHz"
                telemetry["freq"] = f"{freq_ghz:.3f} GHz"

            # Bitrate
            m = re.search(r"tx bitrate:\s*([0-9.]+)\s*(\w+/s)", out)
            if m:
                telemetry["phyRate"] = f"{m.group(1)} {m.group(2)}"
    except Exception:
        pass

    # If 'iw' link didn't report SSID, check iwd or operstate fallback
    if not telemetry["connected"]:
        try:
            with open(f"/sys/class/net/{iface}/operstate") as f:
                if f.read().strip() == "up":
                    telemetry["connected"] = True
        except Exception:
            pass

    return telemetry

def get_traffic_rates(iface, last_bytes, last_time):
    now = time.monotonic()
    rx_bytes = 0
    tx_bytes = 0
    found = False
    try:
        with open("/proc/net/dev") as f:
            for line in f:
                if ":" in line and line.split(":", 1)[0].strip() == iface:
                    cols = line.split()
                    rx_bytes = int(cols[1])
                    tx_bytes = int(cols[9])
                    found = True
                    break
    except Exception:
        pass

    def fmt(s):
        if s >= 1024 * 1024:
            return f"{s / (1024 * 1024):.1f} MB/s"
        if s >= 1024:
            return f"{s / 1024:.0f} KB/s"
        return f"{s:.0f} B/s"

    dt = (now - last_time) if last_time is not None else 0.0
    iface_changed = last_bytes.get("iface") != iface
    rollover = rx_bytes < last_bytes["rx"] or tx_bytes < last_bytes["tx"]
    if (
        not iface
        or not found
        or iface_changed
        or rollover
        or dt <= 0.0
        or last_bytes["rx"] == 0
    ):
        rx_speed = 0.0
        tx_speed = 0.0
    else:
        rx_speed = max(0.0, (rx_bytes - last_bytes["rx"]) / dt)
        tx_speed = max(0.0, (tx_bytes - last_bytes["tx"]) / dt)

    last_bytes["rx"] = rx_bytes
    last_bytes["tx"] = tx_bytes
    last_bytes["iface"] = iface
    return fmt(rx_speed), fmt(tx_speed), rx_speed, tx_speed, now


def get_gateway():
    if not shutil.which("ip"):
        return ""
    try:
        out = subprocess.run(["ip", "route", "show", "default"], capture_output=True,
                             text=True, timeout=1.5).stdout
        # Prefer default via on physical interfaces (wlan*, enp*, eth*)
        for line in out.splitlines():
            if "dev wlan" in line or "dev enp" in line or "dev eth" in line:
                m = re.search(r"default via (\S+)", line)
                if m:
                    return m.group(1)
        m = re.search(r"default via (\S+)", out)
        if m:
            return m.group(1)
    except Exception:
        pass
    return ""


def get_rtt(gateway):
    if not shutil.which("ping"):
        return "-- ms"
    targets = [gateway, "1.1.1.1", "9.9.9.9"] if gateway else ["1.1.1.1", "9.9.9.9"]
    env = dict(os.environ, LC_ALL="C")
    for target in targets:
        if not target:
            continue
        try:
            out = subprocess.run(["ping", "-c", "1", "-W", "1", "-n", target],
                                 capture_output=True, text=True, timeout=1.5, env=env).stdout
            # Extract avg RTT from statistics summary first
            m = re.search(r"rtt [^=]+=\s*[0-9.]+/([0-9.]+)/", out)
            if m:
                val = float(m.group(1))
                return f"{val:.1f} ms"
            # Fallback to single packet time=
            m = re.search(r"time=([0-9.]+)", out)
            if m:
                val = float(m.group(1))
                return f"{val:.1f} ms"
        except Exception:
            pass
    return "-- ms"

SERVICE_UNITS = (
    ("unbound", "unbound"),
    ("iwd", "iwd"),
    ("networkd", "systemd-networkd"),
    ("nftables", "nftables"),
    ("tailscaled", "tailscaled"),
)


def default_cake():
    return {
        "active": False,
        "qdisc": "",
        "mode": "",
        "bandwidth": "",
        "rtt": "",
        "overhead": "",
        "dropped": 0,
        "overlimits": 0,
        "memUsed": "",
        "memMax": "",
        "tiers": [],
    }


def default_services():
    return {key: "unknown" for key, _ in SERVICE_UNITS}


def query_unit_state(unit):
    if not shutil.which("systemctl"):
        return "unknown"
    try:
        res = subprocess.run(
            ["systemctl", "show", unit, "-p", "Type,ActiveState,Result,ExecMainStatus"],
            capture_output=True, text=True, timeout=1.0
        )
        if res.returncode != 0:
            return "unknown"
        props = {}
        for line in (res.stdout or "").splitlines():
            if "=" in line:
                prop, value = line.split("=", 1)
                props[prop.strip()] = value.strip()
        active_state = props.get("ActiveState", "")
        service_type = props.get("Type", "")
        result = props.get("Result", "")
        exec_status = props.get("ExecMainStatus", "")
        if active_state == "active":
            return "active"
        if service_type == "oneshot" and result == "success" and exec_status == "0":
            return "loaded"
        if result not in ("", "success") or exec_status not in ("", "0"):
            return "failed"
        return "inactive"
    except Exception:
        return "unknown"


def get_services():
    services = default_services()
    for key, unit in SERVICE_UNITS:
        try:
            services[key] = query_unit_state(unit)
        except Exception:
            pass
    return services


BACKEND_CANDIDATES = {
    "dns": [
        ("unbound", "unbound"),
        ("dnsmasq", "dnsmasq"),
        ("systemd-resolved", "systemd-resolved"),
        ("dnscrypt-proxy", "dnscrypt-proxy"),
        ("stubby", "stubby"),
    ],
    "firewall": [
        ("nftables", "nftables"),
        ("ufw", "ufw"),
        ("firewalld", "firewalld"),
        ("iptables", "iptables"),
        ("ip6tables", "ip6tables"),
    ],
    "netStack": [
        ("NetworkManager", "NetworkManager"),
        ("systemd-networkd", "systemd-networkd"),
        ("iwd", "iwd"),
        ("wpa_supplicant", "wpa_supplicant"),
        ("dhcpcd", "dhcpcd"),
    ],
}


def detect_backend(candidates):
    for name, unit in candidates:
        state = query_unit_state(unit)
        if state in ("active", "loaded"):
            return {"backend": name, "state": state}
    return {"backend": "none", "state": "inactive"}


def get_nameservers():
    nameservers = []
    try:
        with open("/etc/resolv.conf") as f:
            for line in f:
                m = re.match(r"^\s*nameserver\s+(\S+)", line)
                if m:
                    nameservers.append(m.group(1))
    except Exception:
        pass
    return nameservers


def get_networkctl_links():
    links = []
    if not shutil.which("networkctl"):
        return links
    try:
        res = subprocess.run(["networkctl", "list", "--no-legend"],
                             capture_output=True, text=True, timeout=1.5)
        for line in (res.stdout or "").splitlines():
            parts = line.split()
            if len(parts) < 5:
                continue
            # Columns: index, name, type, oper, setup
            name = parts[1]
            if name == "lo":
                continue
            links.append({
                "name": name,
                "type": parts[2],
                "oper": parts[3],
                "setup": parts[4],
            })
    except Exception:
        pass
    return links


def rate_to_kbps(value):
    try:
        m = re.match(r"\s*([0-9.]+)\s*([KMG]?)(?:bit|bps)", value, re.IGNORECASE)
        if not m:
            return 0.0
        num = float(m.group(1))
        unit = m.group(2).upper()
        factor = {"": 1.0, "K": 1.0, "M": 1000.0, "G": 1000000.0}.get(unit, 1.0)
        return num * factor
    except Exception:
        return 0.0


def get_cake(iface):
    cake = default_cake()
    if not iface or not shutil.which("tc"):
        return cake
    try:
        out = subprocess.run(["tc", "-s", "qdisc", "show", "dev", iface],
                             capture_output=True, text=True, timeout=1.5).stdout
        if not out.strip():
            return cake
        m = re.search(r"qdisc\s+(\S+)\s+\S+:\s+(?:dev\s+\S+\s+)?root\b", out)
        if not m:
            m = re.search(r"qdisc\s+([A-Za-z0-9_]+)", out)
        if m:
            cake["qdisc"] = m.group(1)
        if "qdisc cake" not in out:
            return cake
        cake["active"] = True

        m = re.search(r"\b(diffserv\d*)\b", out)
        if m:
            cake["mode"] = m.group(1)

        m = re.search(r"\bbandwidth\s+(\S+)", out)
        if m:
            cake["bandwidth"] = m.group(1)

        m = re.search(r"\brtt\s+(\S+)", out)
        if m:
            cake["rtt"] = m.group(1)

        m = re.search(r"\boverhead\s+(\S+)", out)
        if m:
            cake["overhead"] = m.group(1)

        m = re.search(r"\bdropped\s+(\d+)", out)
        if m:
            cake["dropped"] = int(m.group(1))

        m = re.search(r"\boverlimits\s+(\d+)", out)
        if m:
            cake["overlimits"] = int(m.group(1))

        m = re.search(r"memory used:\s*(\S+)\s+of\s+(\S+)", out)
        if m:
            cake["memUsed"] = m.group(1)
            cake["memMax"] = m.group(2)

        lines = out.splitlines()
        for i, line in enumerate(lines):
            if not re.match(r"^\s*thresh\s+", line):
                continue
            values = line.split()[1:]
            header = ""
            for j in range(i - 1, -1, -1):
                if lines[j].strip():
                    header = lines[j].strip()
                    break
            names = re.split(r"\s{2,}", header) if header else []
            if len(names) == len(values):
                for name, thresh in zip(names, values):
                    cake["tiers"].append({
                        "name": name.strip(),
                        "thresh": thresh.strip(),
                        "kbps": rate_to_kbps(thresh),
                    })
            break
    except Exception:
        return default_cake()
    return cake


def get_system_snapshot(iface):
    """Collect non-hot-path system telemetry; never raises."""
    snapshot = {
        "services": default_services(),
        "nameservers": [],
        "networkctl": [],
        "cake": default_cake(),
        "dns": {"backend": "none", "state": "inactive"},
        "firewall": {"backend": "none", "state": "inactive"},
        "netStack": {"backend": "none", "state": "inactive"},
    }
    try:
        snapshot["services"] = get_services()
    except Exception:
        pass
    for backend_key, candidates in BACKEND_CANDIDATES.items():
        try:
            snapshot[backend_key] = detect_backend(candidates)
        except Exception:
            pass
    try:
        snapshot["nameservers"] = get_nameservers()
    except Exception:
        pass
    try:
        snapshot["networkctl"] = get_networkctl_links()
    except Exception:
        pass
    try:
        snapshot["cake"] = get_cake(iface)
    except Exception:
        pass
    return snapshot


def get_tailscale_status():
    ts_active = False
    ts_ip = "—"
    try:
        if os.path.exists("/sys/class/net/tailscale0"):
            ts_active = True
            if not shutil.which("ip"):
                return ts_active, ts_ip
            res = subprocess.run(["ip", "-4", "-brief", "addr", "show", "tailscale0"], capture_output=True, text=True, timeout=1.0)
            parts = res.stdout.strip().split()
            if len(parts) >= 3:
                ts_ip = parts[2].split("/")[0]
    except Exception:
        pass
    return ts_active, ts_ip

def _setup_netlink():
    """Create and bind the rtnetlink multicast socket, or return None on fallback."""
    sock = None
    try:
        sock = socket.socket(socket.AF_NETLINK, socket.SOCK_RAW, socket.NETLINK_ROUTE)
        sock.setblocking(False)
        groups = (
            RTMGRP_LINK
            | RTMGRP_IPV4_IFADDR
            | RTMGRP_IPV4_ROUTE
            | RTMGRP_IPV6_IFADDR
            | RTMGRP_IPV6_ROUTE
        )
        sock.bind((0, groups))
        selector = selectors.DefaultSelector()
        selector.register(sock, selectors.EVENT_READ, data="netlink")
        return sock, selector
    except Exception as e:
        print(
            f"net_monitor: netlink unavailable ({e}); falling back to periodic timer mode",
            file=sys.stderr,
            flush=True,
        )
        if sock is not None:
            try:
                sock.close()
            except Exception:
                pass
        return None, None


def main():
    global _STOP, _SELECTOR, _NL_SOCK
    _STOP = False
    _SELECTOR = None
    _NL_SOCK = None
    signal.signal(signal.SIGTERM, _handle_stop_signal)
    signal.signal(signal.SIGINT, _handle_stop_signal)

    last_bytes = {"rx": 0, "tx": 0, "iface": ""}
    last_time = None

    iface = ""
    is_wired = False
    ip = "—"
    gateway = ""
    connected = False
    ssid = "Disconnected"
    rssi = -100
    band = "—"
    freq = "—"
    phy_rate = "—"
    ts_active = False
    ts_ip = "—"
    cached_rtt = "-- ms"
    snapshot = {
        "services": default_services(),
        "nameservers": [],
        "networkctl": [],
        "cake": default_cake(),
        "dns": {"backend": "none", "state": "inactive"},
        "firewall": {"backend": "none", "state": "inactive"},
        "netStack": {"backend": "none", "state": "inactive"},
    }

    def refresh_link():
        nonlocal iface, is_wired, ip, gateway
        iface = get_default_interface()
        is_wired = bool(iface) and not os.path.exists(f"/sys/class/net/{iface}/wireless")
        ip = get_ip_address(iface)
        gateway = get_gateway()

    def refresh_wifi():
        nonlocal connected, ssid, rssi, band, freq, phy_rate
        if is_wired:
            connected = True
            ssid = "Ethernet"
            rssi = 0
            band = "10GbE / Full-Duplex"
            freq = "Direct Copper"
            phy_rate = "1000 Mbps"
        else:
            wifi = get_wifi_telemetry(iface)
            connected = wifi["connected"]
            ssid = wifi["ssid"] if wifi["ssid"] else ("Active Link" if connected else "Disconnected")
            rssi = wifi["rssi"]
            band = wifi["band"]
            freq = wifi["freq"]
            phy_rate = wifi["phyRate"]

    def refresh_tailscale():
        nonlocal ts_active, ts_ip
        ts_active, ts_ip = get_tailscale_status()

    def refresh_heavy():
        nonlocal cached_rtt, snapshot
        cached_rtt = get_rtt(gateway)
        snapshot = get_system_snapshot(iface)

    try:
        _NL_SOCK, _SELECTOR = _setup_netlink()

        # Initial full collection so the first emitted frame is complete.
        refresh_link()
        refresh_wifi()
        refresh_tailscale()
        refresh_heavy()
        now = time.monotonic()
        last_link_refresh = now
        last_wifi_refresh = now
        last_tailscale_refresh = now
        last_heavy_refresh = now
        next_tick = now + TICK_INTERVAL
        pending_refresh = False
        pending_deadline = 0.0

        while not _STOP:
            try:
                now = time.monotonic()
                next_wake = next_tick
                if pending_refresh:
                    next_wake = min(next_wake, pending_deadline)
                timeout = max(0.0, next_wake - now)

                events = []
                if _SELECTOR is not None:
                    try:
                        events = _SELECTOR.select(timeout)
                    except (OSError, ValueError):
                        if _STOP:
                            break
                        raise
                else:
                    time.sleep(timeout)
                if _STOP:
                    break
                now = time.monotonic()

                if events and _NL_SOCK is not None:
                    # Drain all queued netlink datagrams; coalesce bursts.
                    while True:
                        try:
                            _NL_SOCK.recv(65535)
                        except BlockingIOError:
                            break
                        except OSError:
                            break
                    if not pending_refresh:
                        pending_refresh = True
                        pending_deadline = now + EVENT_DEBOUNCE

                refresh_needed = False

                # Debounced netlink-triggered refresh.
                if pending_refresh and now >= pending_deadline:
                    pending_refresh = False
                    refresh_link()
                    last_link_refresh = now
                    refresh_wifi()
                    last_wifi_refresh = now
                    refresh_tailscale()
                    last_tailscale_refresh = now
                    if now - last_heavy_refresh >= HEAVY_EVENT_MIN_INTERVAL:
                        refresh_heavy()
                        last_heavy_refresh = now
                    refresh_needed = True

                # Periodic safety / freshness refreshes (also cover fallback mode).
                if now - last_link_refresh >= LINK_REFRESH_INTERVAL:
                    refresh_link()
                    last_link_refresh = now
                    if not is_wired:
                        refresh_wifi()
                        last_wifi_refresh = now
                    refresh_needed = True
                if now - last_wifi_refresh >= WIFI_REFRESH_INTERVAL:
                    refresh_wifi()
                    last_wifi_refresh = now
                    refresh_needed = True
                if now - last_tailscale_refresh >= TAILSCALE_REFRESH_INTERVAL:
                    refresh_tailscale()
                    last_tailscale_refresh = now
                    refresh_needed = True
                if now - last_heavy_refresh >= HEAVY_REFRESH_INTERVAL:
                    refresh_heavy()
                    last_heavy_refresh = now
                    refresh_needed = True

                if now >= next_tick or refresh_needed:
                    rx_rate, tx_rate, rx_bps, tx_bps, last_time = get_traffic_rates(
                        iface, last_bytes, last_time
                    )
                    state = {
                        "wired": is_wired,
                        "connected": connected,
                        "ssid": ssid,
                        "rssi": rssi,
                        "ip": ip,
                        "iface": iface,
                        "band": band,
                        "freq": freq,
                        "phyRate": phy_rate,
                        "txRate": tx_rate,
                        "rxRate": rx_rate,
                        "txBps": tx_bps,
                        "rxBps": rx_bps,
                        "rtt": cached_rtt,
                        "tailscaleActive": ts_active,
                        "tailscaleIp": ts_ip,
                        "gateway": gateway,
                        "services": snapshot["services"],
                        "nameservers": snapshot["nameservers"],
                        "networkctl": snapshot["networkctl"],
                        "cake": snapshot["cake"],
                        "dns": snapshot["dns"],
                        "firewall": snapshot["firewall"],
                        "netStack": snapshot["netStack"],
                    }
                    print(json.dumps(state), flush=True)

                    if now >= next_tick:
                        while next_tick <= now:
                            next_tick += TICK_INTERVAL
            except Exception as e:
                if _STOP:
                    break
                print(f"net_monitor: loop error: {e!r}", file=sys.stderr, flush=True)
                time.sleep(ERROR_BACKOFF)
    finally:
        try:
            if _SELECTOR is not None:
                _SELECTOR.close()
        except Exception:
            pass
        try:
            if _NL_SOCK is not None:
                _NL_SOCK.close()
        except Exception:
            pass
        _SELECTOR = None
        _NL_SOCK = None
    return 0


if __name__ == "__main__":
    sys.exit(main())

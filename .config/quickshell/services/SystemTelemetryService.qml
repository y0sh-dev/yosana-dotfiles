pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ─────────────────────────────────────────────────────────────────────────
// SYSTEM TELEMETRY SERVICE
// Single-shot capability-gated sampler. One `timeout 1 sh -c` probe emits a
// JSON snapshot per tick; every value is raw data (bytes, °C, RPM, W) and all
// formatting / threshold policy lives in the panel. Polling stops completely
// while the panel is closed (zero idle overhead).
// The probe carries only what the Bento instrument board renders: CPU, GPU,
// memory, watched storages, thermals and battery. PSI, process tables and
// whole-disk I/O were removed with the old two-pane layout to keep the tick
// fork-free (`ps` was the only subprocess in the hot path).
// ─────────────────────────────────────────────────────────────────────────
QtObject {
    id: telemetry

    // ── Lifecycle ────────────────────────────────────────────────────────
    property bool active: false
    property bool showBattery: true
    property int sampleSeq: 0   // bumped per snapshot; drives UI-side hysteresis

    // ── Capabilities: the only source of truth for card visibility ───────
    property var caps: ({
        gpu: false,
        gpuPower: false,
        gpuFan: false,
        fans: false,
        nvmeTemps: false,
        multiStorage: false
    })

    // ── Static identity (one-shot probe, see identityProc) ───────────────
    property string distroName: "Arch"
    property string cpuModel: ""
    property string gpuModel: "AMD Radeon GPU"

    // ── CPU ──────────────────────────────────────────────────────────────
    property real cpuPercent: 0
    property int cpuTctlC: 0
    readonly property int cpuTempC: cpuTctlC   // legacy alias
    property int cpuTccdC: 0
    property int cpuFreqMhz: 0
    property var cpuHistory: []          // 68 samples ≈ 102 s at 1.5 s cadence

    // ── GPUs (primary = largest VRAM; iGPU is retained but not displayed) ─
    property var gpus: []                // [{ id, busy, vramUsedGb, vramTotalGb,
                                         //    edgeC, junctionC, memC, powerW,
                                         //    powerCapW, fanRpm, freqMhz }]
    property int primaryGpu: 0
    readonly property var primaryGpuData:
        (gpus.length > primaryGpu && primaryGpu >= 0) ? gpus[primaryGpu] : null

    readonly property bool hasGpu: gpus.length > 0
    readonly property real gpuPercent: primaryGpuData ? primaryGpuData.busy : 0
    readonly property real gpuVramUsedGb: primaryGpuData ? primaryGpuData.vramUsedGb : 0
    readonly property real gpuVramTotalGb: primaryGpuData ? primaryGpuData.vramTotalGb : 0
    readonly property int gpuTempC: primaryGpuData ? primaryGpuData.edgeC : 0
    readonly property int gpuJunctionC: primaryGpuData ? primaryGpuData.junctionC : 0
    readonly property real gpuPowerW: primaryGpuData ? primaryGpuData.powerW : 0
    readonly property real gpuPowerCapW: primaryGpuData ? primaryGpuData.powerCapW : 0
    readonly property int gpuFanRpm: primaryGpuData ? primaryGpuData.fanRpm : 0
    readonly property int gpuFreqMhz: primaryGpuData ? primaryGpuData.freqMhz : 0

    // ── Memory ───────────────────────────────────────────────────────────
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real memPercent: 0
    property real swapUsedGb: 0
    property real swapTotalGb: 0

    // ── Storage (intentional watch list; local mounts only) ──────────────
    property var watchMounts: ["/", "/data"]
    property var storages: []            // [{ mount, dev, usedGb, totalGb, percent, tempC }]
    readonly property var primaryStorage: storages.length > 0 ? storages[0] : null
    readonly property real diskPercent: primaryStorage ? primaryStorage.percent : 0
    readonly property real diskUsedGb: primaryStorage ? primaryStorage.usedGb : 0
    readonly property real diskTotalGb: primaryStorage ? primaryStorage.totalGb : 0

    // ── Thermal / fans (optional hardware) ───────────────────────────────
    property var temps: ({ gpuEdge: 0, gpuJunction: 0, gpuMem: 0, nvme: [], boardVrm: 0 })
    property var fans: []                // [{ label, rpm }] filtered to rpm > 0

    // ── Static kernel / uptime ───────────────────────────────────────────
    property string kernel: ""
    property string uptimeText: ""

    // ── Battery (capability-gated) ───────────────────────────────────────
    property bool hasBattery: false
    property int batteryPercent: 0
    property string batteryStatus: ""
    readonly property bool batteryVisible: hasBattery && showBattery

    // ── Delta bookkeeping ────────────────────────────────────────────────
    property real _prevTotal: 0
    property real _prevIdle: 0

    onActiveChanged: {
        if (active) {
            // Never let a stale pre-close counter produce a fake first delta.
            _prevTotal = 0;
            _prevIdle = 0;
            refresh();
        } else {
            _prevTotal = 0;
            _prevIdle = 0;
            cpuHistory = [];
        }
    }

    function refresh() {
        if (!probeProc.running) {
            probeProc.running = true;
        }
    }

    function num(value, fallback) {
        var n = Number(value);
        return isFinite(n) ? n : fallback;
    }

    function round1(value) {
        return Math.round(value * 10) / 10;
    }

    function formatUptime(seconds) {
        var s = Math.floor(seconds);
        var d = Math.floor(s / 86400);
        var h = Math.floor((s % 86400) / 3600);
        var m = Math.floor((s % 3600) / 60);
        if (d > 0) return d + "d " + h + "h " + m + "m";
        if (h > 0) return h + "h " + m + "m";
        return m + "m";
    }

    function parseOutput(raw) {
        if (!raw) return;
        // Drop any in-flight sample that lands after the panel has closed.
        if (!active) return;

        var d;
        try {
            d = JSON.parse(raw);
        } catch (e) {
            console.warn("SystemTelemetryService parse error:", e);
            return;
        }

        try {
            // ── CPU utilisation (delta of /proc/stat totals) ─────────────
            var cpu = d.cpu || {};
            var ct = num(cpu.total, 0);
            var ci = num(cpu.idle, 0);
            if (ct > 0) {
                if (_prevTotal > 0 && ct > _prevTotal) {
                    var dt = ct - _prevTotal;
                    var di = ci - _prevIdle;
                    if (dt > 0) {
                        var pct = Math.max(0, Math.min(100, ((dt - di) / dt) * 100));
                        cpuPercent = round1(pct);
                        var ch = cpuHistory.slice();
                        ch.push(cpuPercent);
                        if (ch.length > 68) ch.shift();
                        cpuHistory = ch;
                    }
                }
                _prevTotal = ct;
                _prevIdle = ci;
            }
            cpuTctlC = Math.round(num(cpu.tctlC, 0));
            cpuTccdC = Math.round(num(cpu.tccdC, 0));
            cpuFreqMhz = Math.round(num(cpu.freqMhz, 0));

            // ── Memory / swap ────────────────────────────────────────────
            var mem = d.mem || {};
            var mt = num(mem.totalKb, 0);
            var ma = num(mem.availKb, 0);
            if (mt > 0) {
                var usedKb = Math.max(0, mt - ma);
                memTotalGb = round1(mt / 1048576);
                memUsedGb = round1(usedKb / 1048576);
                memPercent = round1((usedKb / mt) * 100);
            }
            var st = num(mem.swapTotalKb, 0);
            var sf = num(mem.swapFreeKb, 0);
            swapTotalGb = round1(st / 1048576);
            swapUsedGb = round1(Math.max(0, st - sf) / 1048576);

            // ── GPUs (sorted by VRAM so index 0 is the primary) ──────────
            var rawGpus = Array.isArray(d.gpus) ? d.gpus : [];
            var parsedGpus = [];
            for (var gi = 0; gi < rawGpus.length; gi++) {
                var g = rawGpus[gi] || {};
                parsedGpus.push({
                    id: String(g.id || ("gpu" + gi)),
                    busy: round1(num(g.busy, 0)),
                    vramUsedGb: round1(num(g.vramUsed, 0) / 1073741824),
                    vramTotalGb: round1(num(g.vramTotal, 0) / 1073741824),
                    edgeC: Math.round(num(g.edgeC, 0)),
                    junctionC: Math.round(num(g.junctionC, 0)),
                    memC: Math.round(num(g.memC, 0)),
                    powerW: Math.round(num(g.powerW, 0)),
                    powerCapW: Math.round(num(g.powerCapW, 0)),
                    fanRpm: Math.round(num(g.fanRpm, 0)),
                    freqMhz: Math.round(num(g.freqMhz, 0))
                });
            }
            parsedGpus.sort(function(a, b) { return b.vramTotalGb - a.vramTotalGb; });
            gpus = parsedGpus;
            primaryGpu = 0;

            // ── Storages ─────────────────────────────────────────────────
            var rawStorages = Array.isArray(d.storages) ? d.storages : [];
            var parsedStorages = [];
            for (var si = 0; si < rawStorages.length; si++) {
                var s = rawStorages[si] || {};
                var size = num(s.size, 0);
                var used = num(s.used, 0);
                parsedStorages.push({
                    mount: String(s.mount || "?"),
                    dev: String(s.dev || ""),
                    usedGb: Math.round(used / 1073741824),
                    totalGb: Math.round(size / 1073741824),
                    percent: size > 0 ? round1((used / size) * 100) : 0,
                    tempC: 0
                });
            }
            storages = parsedStorages;

            // ── Thermal / fans ───────────────────────────────────────────
            var tr = d.temps || {};
            var nvme = [];
            var rawNvme = Array.isArray(tr.nvme) ? tr.nvme : [];
            for (var ni = 0; ni < rawNvme.length; ni++) {
                var nv = Math.round(num(rawNvme[ni], 0));
                if (nv > 0) nvme.push(nv);
            }
            var pg = parsedGpus.length > 0 ? parsedGpus[0] : null;
            temps = {
                gpuEdge: pg ? pg.edgeC : 0,
                gpuJunction: pg ? pg.junctionC : 0,
                gpuMem: pg ? pg.memC : 0,
                nvme: nvme,
                boardVrm: Math.round(num(tr.vrm, 0))
            };

            var rawFans = Array.isArray(d.fans) ? d.fans : [];
            var parsedFans = [];
            for (var fi = 0; fi < rawFans.length; fi++) {
                var f = rawFans[fi] || {};
                var rpm = Math.round(num(f.rpm, 0));
                if (rpm > 0) parsedFans.push({ label: String(f.label || "FAN"), rpm: rpm });
            }
            fans = parsedFans;

            // ── Static identity ──────────────────────────────────────────
            kernel = d.kernel ? String(d.kernel) : "";
            if (d.uptimeSec !== undefined) uptimeText = formatUptime(num(d.uptimeSec, 0));

            // ── Battery (never keep a stale value when hardware is absent) ─
            var bat = d.battery;
            if (bat && bat.capacity !== undefined) {
                hasBattery = true;
                batteryPercent = Math.round(num(bat.capacity, 0));
                batteryStatus = String(bat.status || "");
            } else {
                hasBattery = false;
                batteryPercent = 0;
                batteryStatus = "";
            }

            // ── Capabilities ─────────────────────────────────────────────
            caps = {
                gpu: parsedGpus.length > 0,
                gpuPower: parsedGpus.length > 0 && parsedGpus[0].powerCapW > 0,
                gpuFan: parsedGpus.length > 0 && parsedGpus[0].fanRpm > 0,
                fans: parsedFans.length > 0,
                nvmeTemps: nvme.length > 0,
                multiStorage: parsedStorages.length > 1
            };

            sampleSeq = sampleSeq + 1;
        } catch (e) {
            console.warn("SystemTelemetryService apply error:", e);
        }
    }

    property var pollTimer: Timer {
        interval: 1500
        repeat: true
        running: telemetry.active
        onTriggered: telemetry.refresh()
    }

    // One shell invocation per tick. Sysfs is read with the builtin `read`
    // (no cat forks); `timeout 1` guarantees a stuck probe cannot pile up.
    readonly property string probeScript: [
        "exec 2>/dev/null;",
        "read -r _ u n s id io iq sq st _ < /proc/stat;",
        "ctot=$((u+n+s+id+io+iq+sq+st)); cidl=$((id+io));",
        "cf=0; read -r cf < /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null || cf=0;",
        "ctctl=0; ctccd=0; nv0=0; nv1=0; vrm=0; f1=0; f3=0; f4=0; f1l=''; f3l=''; f4l='';",
        "mt=0; ma=0; stot=0; sfree=0;",
        "for h in /sys/class/hwmon/hwmon*; do",
        "  nm=\"\"; read -r nm < \"$h/name\" 2>/dev/null || continue;",
        "  case \"$nm\" in",
        "    k10temp)",
        "      read -r tt < \"$h/temp1_input\" 2>/dev/null && ctctl=$((tt/1000));",
        "      read -r tt < \"$h/temp3_input\" 2>/dev/null && ctccd=$((tt/1000));",
        "      ;;",
        "    nvme)",
        "      read -r tt < \"$h/temp1_input\" 2>/dev/null;",
        "      if [ -n \"$tt\" ]; then if [ \"$nv0\" -eq 0 ]; then nv0=$((tt/1000)); else nv1=$((tt/1000)); fi; fi;",
        "      ;;",
        "    nct6687)",
        "      for i in 1 2 3 4 5 6 7 8; do",
        "        lb=\"\"; read -r lb < \"$h/temp${i}_label\" 2>/dev/null || continue;",
        "        case \"$lb\" in *VRM*) read -r tt < \"$h/temp${i}_input\" 2>/dev/null && vrm=$((tt/1000));; esac;",
        "      done;",
        "      read -r f1 < \"$h/fan1_input\" 2>/dev/null || f1=0;",
        "      read -r f3 < \"$h/fan3_input\" 2>/dev/null || f3=0;",
        "      read -r f4 < \"$h/fan4_input\" 2>/dev/null || f4=0;",
        "      read -r f1l < \"$h/fan1_label\" 2>/dev/null || f1l='';",
        "      read -r f3l < \"$h/fan3_label\" 2>/dev/null || f3l='';",
        "      read -r f4l < \"$h/fan4_label\" 2>/dev/null || f4l='';",
        "      ;;",
        "  esac;",
        "done;",
        "while read -r k v _; do case \"$k\" in MemTotal:) mt=$v;; MemAvailable:) ma=$v;; SwapTotal:) stot=$v;; SwapFree:) sfree=$v;; esac; done < /proc/meminfo;",
        "gpus_json=\"\"; gsep=\"\";",
        "for c in /sys/class/drm/card[0-9]*/device; do",
        "  [ -r \"$c/gpu_busy_percent\" ] || continue;",
        "  busy=0; vru=0; vrt=0;",
        "  read -r busy < \"$c/gpu_busy_percent\" 2>/dev/null || busy=0;",
        "  read -r vru < \"$c/mem_info_vram_used\" 2>/dev/null || vru=0;",
        "  read -r vrt < \"$c/mem_info_vram_total\" 2>/dev/null || vrt=0;",
        "  edge=0; junc=0; memt=0; gpw=0; gcap=0; gfan=0; gfreq=0;",
        "  for gh in \"$c\"/hwmon/hwmon*; do",
        "    [ -d \"$gh\" ] || continue;",
        "    read -r tt < \"$gh/temp1_input\" 2>/dev/null && edge=$((tt/1000));",
        "    read -r tt < \"$gh/temp2_input\" 2>/dev/null && junc=$((tt/1000));",
        "    read -r tt < \"$gh/temp3_input\" 2>/dev/null && memt=$((tt/1000));",
        "    read -r tt < \"$gh/power1_average\" 2>/dev/null && gpw=$((tt/1000000));",
        "    read -r tt < \"$gh/power1_cap\" 2>/dev/null && gcap=$((tt/1000000));",
        "    read -r tt < \"$gh/fan1_input\" 2>/dev/null && gfan=$tt;",
        "    read -r tt < \"$gh/freq1_input\" 2>/dev/null && gfreq=$((tt/1000000));",
        "    break;",
        "  done;",
        "  gid=${c#/sys/class/drm/}; gid=${gid%/device};",
        "  gjson=$(printf '{\"id\":\"%s\",\"busy\":%s,\"vramUsed\":%s,\"vramTotal\":%s,\"edgeC\":%s,\"junctionC\":%s,\"memC\":%s,\"powerW\":%s,\"powerCapW\":%s,\"fanRpm\":%s,\"freqMhz\":%s}' \"$gid\" \"$busy\" \"$vru\" \"$vrt\" \"$edge\" \"$junc\" \"$memt\" \"$gpw\" \"$gcap\" \"$gfan\" \"$gfreq\");",
        "  gpus_json=\"$gpus_json$gsep$gjson\"; gsep=\",\";",
        "done;",
        "storages_json=\"\"; ssep=\"\";",
        "for m in / /data; do",
        "  set -- $(df -B1 --output=source,used,size \"$m\" 2>/dev/null | tail -n 1);",
        "  [ -n \"$1\" ] || continue;",
        "  sjson=$(printf '{\"mount\":\"%s\",\"dev\":\"%s\",\"used\":%s,\"size\":%s}' \"$m\" \"$1\" \"$2\" \"$3\");",
        "  storages_json=\"$storages_json$ssep$sjson\"; ssep=\",\";",
        "done;",
        "fans_json=$(printf '{\"label\":\"%s\",\"rpm\":%s},{\"label\":\"%s\",\"rpm\":%s},{\"label\":\"%s\",\"rpm\":%s}' \"$f1l\" \"$f1\" \"$f3l\" \"$f3\" \"$f4l\" \"$f4\");",
        "hbat=false; bpct=0; bstat=\"\";",
        "for b in /sys/class/power_supply/BAT*; do",
        "  [ -d \"$b\" ] || continue;",
        "  hbat=true;",
        "  read -r bpct < \"$b/capacity\" 2>/dev/null || bpct=0;",
        "  read -r bstat < \"$b/status\" 2>/dev/null || bstat=\"\";",
        "  break;",
        "done;",
        "bjson=null; [ \"$hbat\" = true ] && bjson=$(printf '{\"capacity\":%s,\"status\":\"%s\"}' \"$bpct\" \"$bstat\");",
        "kernel=\"\"; read -r kernel < /proc/sys/kernel/osrelease 2>/dev/null || kernel=\"\"; kernel=${kernel%-*-*};",
        "upraw=0; read -r upraw _ < /proc/uptime 2>/dev/null || upraw=0; up=${upraw%.*};",
        "nv_json=\"\"; [ \"$nv0\" -gt 0 ] && nv_json=\"$nv0\"; [ \"$nv1\" -gt 0 ] && nv_json=\"${nv_json:+$nv_json,}$nv1\";",
        "printf '{\"cpu\":{\"total\":%s,\"idle\":%s,\"tctlC\":%s,\"tccdC\":%s,\"freqMhz\":%s},\"mem\":{\"totalKb\":%s,\"availKb\":%s,\"swapTotalKb\":%s,\"swapFreeKb\":%s},\"gpus\":[%s],\"storages\":[%s],\"temps\":{\"nvme\":[%s],\"vrm\":%s},\"fans\":[%s],\"battery\":%s,\"kernel\":\"%s\",\"uptimeSec\":%s}\\n' \"$ctot\" \"$cidl\" \"$ctctl\" \"$ctccd\" \"$((cf/1000))\" \"$mt\" \"$ma\" \"$stot\" \"$sfree\" \"$gpus_json\" \"$storages_json\" \"$nv_json\" \"$vrm\" \"$fans_json\" \"$bjson\" \"$kernel\" \"$up\""
    ].join(" ")

    property var probeProc: Process {
        command: ["timeout", "1", "sh", "-c", telemetry.probeScript]
        stdout: StdioCollector {
            onDataChanged: {
                telemetry.parseOutput((data || "").toString().trim());
            }
        }
        onExited: function(exitCode, exitStatus) {
            if (exitCode !== 0 && exitCode !== 143 && telemetry.active) {
                console.warn("SystemTelemetryService probe exited:", exitCode);
            }
        }
    }

    // ── Static identity probe (runs once at startup, never per tick) ──────
    // /etc/os-release → distroName, /proc/cpuinfo → cpuModel, lspci → gpuModel.
    // Every field has a deterministic fallback so the header never renders
    // an empty string on exotic hardware.
    readonly property string identityScript: [
        "exec 2>/dev/null;",
        "d=Arch; while IFS='=' read -r k v; do [ \"$k\" = PRETTY_NAME ] && d=${v//\\\"}; done < /etc/os-release;",
        "c=$(awk -F': ' '/^model name/ {print $2; exit}' /proc/cpuinfo);",
        "[ -n \"$c\" ] || c=\"CPU\";",
        "g=\"AMD Radeon GPU\";",
        "if command -v lspci >/dev/null 2>&1; then",
        "  gl=$(lspci -mm 2>/dev/null | awk -F'\"' '/VGA compatible controller|3D controller/ {print $6; exit}');",
        "  [ -n \"$gl\" ] && g=$gl;",
        "fi;",
        "c=${c//\\\"/}; g=${g//\\\"/}; d=${d//\\\"/};",
        "printf '{\"distro\":\"%s\",\"cpu\":\"%s\",\"gpu\":\"%s\"}\\n' \"$d\" \"$c\" \"$g\""
    ].join(" ")

    property var identityProc: Process {
        command: ["sh", "-c", telemetry.identityScript]
        stdout: StdioCollector {
            onDataChanged: {
                var raw = (data || "").toString().trim();
                if (!raw) return;
                try {
                    var d = JSON.parse(raw);
                    if (d.distro) telemetry.distroName = String(d.distro);
                    if (d.cpu) telemetry.cpuModel = String(d.cpu);
                    if (d.gpu) telemetry.gpuModel = String(d.gpu);
                } catch (e) {
                    console.warn("SystemTelemetryService identity parse error:", e);
                }
            }
        }
    }

    Component.onCompleted: identityProc.running = true
}

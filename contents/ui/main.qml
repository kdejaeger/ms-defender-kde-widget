import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    Theme {
        id: theme
    }

    // ── data ─────────────────────────────────────────────────────────────
    property var health: ({})
    property var scheduled: ({})
    property var threatItems: []
    property var quarantineItems: []
    property var scanItems: []
    property var allowedItems: []
    property var deep: null

    property var activity: []
    property var knownKeys: ({})
    property bool historyReady: false
    property string historyError: ""

    property var exclusions: null
    property bool exclusionsUnlocked: false
    property bool exclusionsLoading: false
    property string exclusionsError: ""

    property var threatDetails: ({})
    property string threatDetailError: ""

    property string homeDir: ""
    property bool managedProfile: false
    property string serviceState: ""
    property string mdatpPath: "mdatp"
    property bool mdatpMissing: false

    property bool collecting: false
    property bool firstRunDone: false
    property string lastError: ""
    property var lastUpdate: null
    property bool scanRunning: false

    // Pinned keeps the popup open while a polkit prompt steals focus, which is
    // what happens as soon as an action needs root.
    property bool pinned: false
    // A privileged command holds the pin for its lifetime and releases it
    // afterwards, unless the popup was pinned by hand in the meantime.
    property int pinHolds: 0
    property bool pinBeforeHold: false
    property bool pinOverridden: false

    function pinHold() {
        if (root.pinHolds === 0) {
            root.pinBeforeHold = root.pinned
            root.pinOverridden = false
            root.pinned = true
        }
        root.pinHolds++
    }

    function pinRelease() {
        root.pinHolds--
        if (root.pinHolds > 0) return
        root.pinHolds = 0
        if (!root.pinOverridden) root.pinned = root.pinBeforeHold
    }

    property bool lastRtpState: Plasmoid.configuration.lastRtpState
    property string toast: ""
    property string currentPage: Plasmoid.configuration.lastPage || "overview"

    // ── derived state ────────────────────────────────────────────────────
    readonly property bool rtpEnabled: root.hv("realTimeProtectionEnabled", false) === true
    readonly property string definitionsVersion: String(root.hv("definitionsVersion", ""))
    readonly property int definitionsAgeMinutes: Number(root.hv("definitionsUpdatedMinutesAgo", 0))
    readonly property string definitionsState: {
        var s = root.health.definitionsStatus;
        if (s && typeof s === "object" && s["$type"])
            return String(s["$type"]);
        return "";
    }
    readonly property bool healthy: root.hv("healthy", false) === true
    readonly property string agentVersion: String(root.hv("appVersion", ""))
    readonly property string engineVersion: String(root.hv("engineVersion", ""))
    readonly property string orgId: String(root.hv("orgId", ""))
    readonly property string machineId: String(root.hv("edrMachineId", ""))
    readonly property string managedBy: String(root.hv("managedBy", ""))
    readonly property int quarantineCount: root.quarantineItems.length
    readonly property int historyDays: Plasmoid.configuration.historyDays
    readonly property string defaultScope: Plasmoid.configuration.defaultScope

    readonly property string statusLevel: {
        if (root.mdatpMissing)
            return "stopped";
        if (!root.healthy)
            return "stopped";
        if (root.quarantineCount > 0)
            return "threat";
        if (!root.rtpEnabled)
            return "attention";
        if (root.definitionsAgeMinutes > 4320)
            return "attention";
        if (root.definitionsState === "outOfDate" || root.definitionsState === "updateFailed")
            return "attention";
        return "protected";
    }

    readonly property string statusHeadline: {
        if (root.mdatpMissing)
            return i18n("Defender is not installed");
        if (!root.healthy)
            return i18n("Protection needs attention");
        if (root.statusLevel === "threat")
            return i18np("%1 item is quarantined", "%1 items are quarantined", root.quarantineCount);
        if (root.statusLevel === "attention")
            return i18n("Something needs your attention");
        return i18n("Your device is protected");
    }

    readonly property string statusDetail: {
        if (root.mdatpMissing)
            return i18n("The mdatp command was not found on this system.");
        if (!root.healthy)
            return i18n("The Defender service reports an unhealthy state. Check the service and the configuration page.");
        if (root.statusLevel === "threat")
            return i18n("Detected items are locked away in quarantine. Review them and delete what you do not need.");
        if (!root.rtpEnabled)
            return i18n("Real-time protection is off. Files you open are not scanned.");
        if (root.definitionsAgeMinutes > 4320)
            return i18n("Security intelligence has not been updated for a while.");
        return i18n("Real-time protection is on, security intelligence is current and nothing needs your attention.");
    }

    readonly property string shieldSource: {
        switch (root.statusLevel) {
        case "threat":
            return Qt.resolvedUrl("icons/shield-bad.svg");
        case "attention":
            return Qt.resolvedUrl("icons/shield-warn.svg");
        case "stopped":
            return Qt.resolvedUrl("icons/shield-off.svg");
        default:
            return Qt.resolvedUrl("icons/shield-ok.svg");
        }
    }

    readonly property color statusColor: {
        switch (root.statusLevel) {
        case "threat":
            return theme.red;
        case "attention":
            return theme.amber;
        case "stopped":
            return "#8a8a8a";
        default:
            return theme.green;
        }
    }

    // ── helpers ──────────────────────────────────────────────────────────
    function hv(key, fallback) {
        var v = root.health ? root.health[key] : undefined;
        if (v === undefined || v === null)
            return fallback;
        if (typeof v === "object" && v.hasOwnProperty("value"))
            return v.value;
        return v;
    }

    function hManaged(key) {
        var v = root.health ? root.health[key] : undefined;
        return (v && typeof v === "object") ? v.isManaged === true : false;
    }

    function q(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function scriptPath(name) {
        return Qt.resolvedUrl("../scripts/" + name).toString().replace(/^file:\/\//, "");
    }

    function relTime(ms) {
        if (!ms)
            return i18n("never");
        var diff = Date.now() - Number(ms);
        if (diff < 0)
            diff = 0;
        var min = Math.floor(diff / 60000);
        if (min < 1)
            return i18n("just now");
        if (min < 60)
            return i18np("%1 minute ago", "%1 minutes ago", min);
        var h = Math.floor(min / 60);
        if (h < 24)
            return i18np("%1 hour ago", "%1 hours ago", h);
        var d = Math.floor(h / 24);
        return i18np("%1 day ago", "%1 days ago", d);
    }

    function fmtDateTime(ms) {
        if (!ms)
            return "";
        var date = new Date(Number(ms));
        var now = new Date();
        var sameDay = date.toDateString() === now.toDateString();
        if (sameDay)
            return i18n("Today %1", Qt.formatDateTime(date, "HH:mm"));
        return Qt.formatDateTime(date, "d MMM, HH:mm");
    }

    function fmtTime(ms) {
        return Qt.formatDateTime(new Date(Number(ms)), "HH:mm");
    }

    function fmtDay(ms) {
        var date = new Date(Number(ms));
        var now = new Date();
        var yesterday = new Date(now.getTime() - 86400000);
        if (date.toDateString() === now.toDateString())
            return i18n("Today");
        if (date.toDateString() === yesterday.toDateString())
            return i18n("Yesterday");
        return Qt.formatDateTime(date, "d MMMM");
    }

    function fmtDuration(ms) {
        var s = Math.max(0, Math.round(Number(ms) / 1000));
        if (s < 60)
            return s + " s";
        var m = Math.floor(s / 60);
        if (m < 60)
            return m + " min";
        return Math.floor(m / 60) + " h " + (m % 60) + " min";
    }

    function fmtCount(n) {
        return Number(n).toLocaleString(Qt.locale(), 'f', 0);
    }

    function statusWord(state) {
        switch (state) {
        case "succeeded":
            return i18n("completed");
        case "failed":
            return i18n("failed");
        case "running":
            return i18n("running");
        case "cancelled":
            return i18n("cancelled");
        default:
            return state || "";
        }
    }

    // ── command plumbing ─────────────────────────────────────────────────
    // One queue for the short calls so a refresh can never overlap itself, and
    // a second source for long jobs (scans, pkexec) so the poll keeps running
    // while a full scan takes an hour.
    Plasma5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        property string activeSource: ""
        property var activeCallback: null

        onNewData: (source, data) => {
            if (source !== activeSource || data["exit code"] === undefined)
                return;
            var callback = activeCallback;
            var stdout = data["stdout"] || "";
            var stderr = data["stderr"] || "";
            var code = Number(data["exit code"]);
            activeSource = "";
            activeCallback = null;
            disconnectSource(source);
            Qt.callLater(function () {
                if (callback)
                    callback(stdout, code, stderr);
            });
        }

        function start(cmd, callback) {
            activeSource = cmd;
            activeCallback = callback;
            connectSource(cmd);
        }
    }

    Plasma5Support.DataSource {
        id: execLong
        engine: "executable"
        connectedSources: []
        property string activeSource: ""
        property var activeCallback: null

        onNewData: (source, data) => {
            if (source !== activeSource || data["exit code"] === undefined)
                return;
            var callback = activeCallback;
            var stdout = data["stdout"] || "";
            var stderr = data["stderr"] || "";
            var code = Number(data["exit code"]);
            activeSource = "";
            activeCallback = null;
            disconnectSource(source);
            Qt.callLater(function () {
                if (callback)
                    callback(stdout, code, stderr);
            });
        }

        function start(cmd, callback) {
            activeSource = cmd;
            activeCallback = callback;
            connectSource(cmd);
        }
    }

    property var queue: []
    property bool queueBusy: false
    property var activeJob: null

    // The timeout(1) wrapper should always end a job, but if the engine ever
    // loses an exit code the queue would stay busy and the widget would stop
    // refreshing forever. This releases it after the budget plus slack.
    Timer {
        interval: 5000
        repeat: true
        running: root.queueBusy
        onTriggered: {
            if (!root.activeJob)
                return;
            if (Date.now() - root.activeJob.started < root.activeJob.budget)
                return;
            var job = root.activeJob;
            root.activeJob = null;
            root.queueBusy = false;
            exec.disconnectSource(job.cmd);
            if (job.callback)
                job.callback("", 124, "Command timed out");
            root.pumpQueue();
        }
    }

    // The executable data engine splits the string into argv and runs it
    // directly - there is no shell. Pipes, || and redirects only work when the
    // command is handed to bash explicitly, so every job goes through bash -c.
    function shell(command, timeoutMs) {
        var seconds = Math.max(1, Math.floor((timeoutMs || 15000) / 1000));
        var inner = "timeout --signal=TERM --kill-after=2s " + seconds + "s " + command;
        return "bash -c " + root.q(inner);
    }

    function run(command, timeoutMs, callback) {
        var budget = timeoutMs || 15000;
        root.queue.push({
            cmd: root.shell(command, budget),
            callback: callback,
            budget: budget
        });
        root.pumpQueue();
    }

    function pumpQueue() {
        if (root.queueBusy || root.queue.length === 0)
            return;
        var job = root.queue.shift();
        root.queueBusy = true;
        job.started = Date.now();
        root.activeJob = job;
        exec.start(job.cmd, function (out, code, err) {
            if (root.activeJob !== job)
                return;
            root.activeJob = null;
            root.queueBusy = false;
            if (job.callback)
                job.callback(out, code, err);
            root.pumpQueue();
        });
    }

    function runLong(command, timeoutMs, callback) {
        execLong.start(root.shell(command, timeoutMs || 60000), callback);
    }

    function runPrivileged(args, callback) {
        root.pinHold();
        root.runLong("pkexec " + root.q(root.mdatpPath) + " " + args, 180000, function (out, code, err) {
            root.pinRelease();
            if (callback) callback(out, code, err);
        });
    }

    // ── lifecycle ────────────────────────────────────────────────────────
    Component.onCompleted: {
        root.run("which mdatp 2>/dev/null || echo ''", 8000, function (out) {
            var path = String(out).trim().split("\n")[0];
            if (path === "") {
                root.mdatpMissing = true;
                return;
            }
            root.mdatpPath = path;
            root.loadHistoryKeys();
            root.refresh(true);
        });
        pollTimer.restart();
    }

    Timer {
        id: pollTimer
        interval: Math.max(10, Plasmoid.configuration.refreshInterval) * 1000
        repeat: true
        running: false
        onTriggered: if (!root.mdatpMissing)
            root.refresh(false)
    }

    // ── refresh ──────────────────────────────────────────────────────────
    function refresh(withDeep) {
        if (root.collecting || root.mdatpMissing)
            return;
        root.collecting = true;
        var deepFlag = withDeep ? " --deep" : "";
        root.run("bash " + root.q(root.scriptPath("collect.sh")) + deepFlag, 30000, function (out, code, err) {
            root.collecting = false;
            if (!out) {
                root.lastError = String(err || "").trim() || i18n("Could not read Defender state");
                return;
            }
            var data;
            try {
                data = JSON.parse(out);
            } catch (e) {
                root.lastError = i18n("Unreadable output from collect.sh");
                return;
            }
            root.applyData(data);
        });
    }

    function applyData(d) {
        root.health = d.health || ({});
        root.scheduled = d.scheduled || ({});
        root.threatItems = root.parseThreatScans(d.threats);
        root.quarantineItems = root.parseQuarantine(d.quarantine);
        root.scanItems = (d.scans || []).slice().sort(function (a, b) {
            return Number(b.startTime) - Number(a.startTime);
        });
        root.allowedItems = (d.allowed && d.allowed.list) ? d.allowed.list : [];
        if (d.deep && d.deep !== null)
            root.deep = d.deep;
        root.managedProfile = d.managedProfile === true;
        root.homeDir = d.home || root.homeDir;
        root.serviceState = d.serviceState || "";
        root.lastError = (d.errors && d.errors.length) ? d.errors.join(" · ") : "";
        root.lastUpdate = new Date();
        root.afterRefresh();
    }

    function parseThreatScans(threats) {
        var out = [];
        var scans = (threats && threats.threats && threats.threats.scans) || [];
        for (var i = 0; i < scans.length; i++) {
            var list = scans[i].threats || [];
            for (var j = 0; j < list.length; j++) {
                var entry = list[j];
                var info = entry.threat || {};
                var status = info.status || "";
                if (entry.history && entry.history.length)
                    status = entry.history[entry.history.length - 1].value;
                out.push({
                    id: info.tracking_id || "",
                    name: info.name || "",
                    type: info.type || "",
                    status: status,
                    detected: Number(entry.detection_time) || 0,
                    scanType: scans[i].type || ""
                });
            }
        }
        return out;
    }

    function parseQuarantine(quarantine) {
        var out = [];
        var list = (quarantine && quarantine.threats) || [];
        for (var i = 0; i < list.length; i++) {
            var entry = list[i];
            var info = entry.threat || {};
            var status = info.status || "";
            if (entry.history && entry.history.length)
                status = entry.history[entry.history.length - 1].value;
            out.push({
                id: info.tracking_id || "",
                name: info.name || "",
                type: info.type || "",
                status: status,
                detected: Number(entry.detection_time) || 0
            });
        }
        return out;
    }

    function afterRefresh() {
        var events = root.buildEvents();
        var fresh = [];
        for (var i = 0; i < events.length; i++) {
            if (!root.knownKeys[events[i].key])
                fresh.push(events[i]);
        }
        if (root.firstRunDone) {
            for (var j = 0; j < fresh.length; j++) {
                var e = fresh[j];
                var recent = (Date.now() - e.ts) < 15 * 60 * 1000;
                if (!recent)
                    continue;
                if (e.kind === "threat" && Plasmoid.configuration.notifyThreat)
                    root.notify(e.title, e.detail);
                else if (e.kind === "protection" && Plasmoid.configuration.notifyProtection)
                    root.notify(e.title, e.detail);
            }
            root.checkStaleDefinitions();
        }
        if (fresh.length > 0) {
            for (var k = 0; k < fresh.length; k++)
                root.knownKeys[fresh[k].key] = true;
            root.appendEvents(events);
        }
        root.firstRunDone = true;
    }

    function buildEvents() {
        var events = [];
        var now = Date.now();

        for (var i = 0; i < root.threatItems.length; i++) {
            var item = root.threatItems[i];
            events.push({
                key: "threat:" + item.id,
                ts: item.detected || now,
                kind: "threat",
                title: item.status === "quarantined" ? i18n("Threat quarantined") : i18n("Threat detected"),
                detail: item.name + " · " + item.type + " · " + item.status,
                status: item.status === "quarantined" ? "warn" : "bad"
            });
        }

        for (var s = 0; s < root.scanItems.length; s++) {
            var scan = root.scanItems[s];
            var start = Number(scan.startTime) || now;
            var end = Number(scan.endTime) || start;
            var hits = (scan.threats && scan.threats.length) ? scan.threats.length : 0;
            var type = String(scan.type || "scan");
            events.push({
                key: "scan:" + scan.startTime + ":" + type,
                ts: start,
                kind: "scan",
                title: type.charAt(0).toUpperCase() + type.slice(1) + " scan " + root.statusWord(scan.state),
                detail: root.fmtCount(scan.filesScanned || 0) + " " + i18n("files") + " · " + root.fmtDuration(end - start) + (hits > 0 ? " · " + i18np("%1 threat", "%1 threats", hits) : "") + (scan.scheduled ? " · " + i18n("scheduled") : ""),
                status: hits > 0 ? "warn" : (scan.state === "failed" ? "bad" : "ok")
            });
        }

        var defsUpdated = Number(root.hv("definitionsUpdated", 0));
        if (root.definitionsVersion !== "") {
            events.push({
                key: "defs:" + root.definitionsVersion,
                ts: defsUpdated || now,
                kind: "update",
                title: i18n("Security intelligence %1", root.definitionsVersion),
                detail: i18n("Updated %1", root.relTime(defsUpdated)),
                status: "ok"
            });
        }

        var rtp = root.rtpEnabled;
        if (root.firstRunDone && rtp !== root.lastRtpState) {
            events.push({
                key: "rtp:" + now,
                ts: now,
                kind: "protection",
                title: rtp ? i18n("Real-time protection enabled") : i18n("Real-time protection disabled"),
                detail: rtp ? i18n("Files are scanned again when opened") : i18n("Files opened now are not scanned"),
                status: rtp ? "ok" : "warn"
            });
        }
        if (rtp !== root.lastRtpState) {
            root.lastRtpState = rtp;
            Plasmoid.configuration.lastRtpState = rtp;
        }

        return events;
    }

    function checkStaleDefinitions() {
        if (!Plasmoid.configuration.notifyDefinitions)
            return;
        if (root.definitionsAgeMinutes <= 4320)
            return;
        var day = Qt.formatDateTime(new Date(), "yyyyMMdd");
        var key = "stale:" + day;
        if (root.knownKeys[key])
            return;
        root.knownKeys[key] = true;
        root.notify(i18n("Security intelligence is out of date"), i18n("The last update was %1. Open the widget and check for updates.", root.relTime(Number(root.hv("definitionsUpdated", 0)))));
        root.appendEvents([
            {
                key: key,
                ts: Date.now(),
                kind: "update",
                title: i18n("Security intelligence is out of date"),
                detail: i18n("Last update %1", root.relTime(Number(root.hv("definitionsUpdated", 0)))),
                status: "warn"
            }
        ]);
    }

    function notify(summary, body) {
        var cmd = "busctl --user call org.freedesktop.Notifications /org/freedesktop/Notifications " + "org.freedesktop.Notifications Notify 'susssasa{sv}i' " + "'Microsoft Defender' 0 'security-high' " + root.q(summary) + " " + root.q(body) + " 0 0 0";
        root.run(cmd, 8000, function () {});
    }

    // ── history ──────────────────────────────────────────────────────────
    function loadHistoryKeys() {
        root.run("bash " + root.q(root.scriptPath("history.sh")) + " keys", 15000, function (out, code) {
            var map = ({});
            if (code === 0) {
                var lines = String(out).split("\n");
                for (var i = 0; i < lines.length; i++) {
                    var key = lines[i].trim();
                    if (key !== "")
                        map[key] = true;
                }
            } else {
                root.historyError = i18n("jq is required to keep activity history");
            }
            root.knownKeys = map;
            root.historyReady = true;
            root.loadHistory();
        });
    }

    function loadHistory() {
        root.run("bash " + root.q(root.scriptPath("history.sh")) + " list", 15000, function (out, code) {
            if (code !== 0)
                return;
            var events = [];
            var lines = String(out).split("\n");
            for (var i = 0; i < lines.length; i++) {
                if (lines[i].trim() === "")
                    continue;
                try {
                    events.push(JSON.parse(lines[i]));
                } catch (e) {}
            }
            root.activity = events;
        });
    }

    function appendEvents(events) {
        if (events.length === 0)
            return;
        var payload = events.map(function (e) {
            return JSON.stringify(e);
        }).join("\n");
        root.run("printf '%s\\n' " + root.q(payload) + " | bash " + root.q(root.scriptPath("history.sh")) + " append " + Plasmoid.configuration.historyDays, 20000, function (out, code) {
            if (code === 0)
                root.loadHistory();
            else
                root.historyError = String(out).trim();
        });
    }

    function logAction(title, detail, status) {
        var event = {
            key: "action:" + Date.now(),
            ts: Date.now(),
            kind: "action",
            title: title,
            detail: detail,
            status: status || "ok"
        };
        root.knownKeys[event.key] = true;
        root.appendEvents([event]);
    }

    function clearHistory() {
        root.run("bash " + root.q(root.scriptPath("history.sh")) + " clear", 10000, function () {
            root.activity = [];
            root.knownKeys = ({});
        });
    }

    function exportHistory(format, path) {
        var plain = String(path).replace(/^file:\/\//, "");
        root.run("bash " + root.q(root.scriptPath("history.sh")) + " export " + format + " " + root.q(plain), 30000, function (out, code, err) {
            if (code === 0)
                root.toast = i18n("Exported to %1", plain);
            else
                root.toast = i18n("Export failed: %1", String(err || out).trim());
            toastTimer.restart();
        });
    }

    Timer {
        id: toastTimer
        interval: 4000
        onTriggered: root.toast = ""
    }

    // ── actions: scans and updates ───────────────────────────────────────
    function startScan(kind) {
        if (root.scanRunning)
            return;
        root.scanRunning = true;
        var timeout = kind === "full" ? 14400000 : 1800000;
        root.runLong("mdatp scan " + kind, timeout, function () {
            root.scanRunning = false;
            root.refresh(false);
        });
        root.logAction(i18n("Scan started"), kind + " " + i18n("from the widget"), "ok");
    }

    function cancelScan() {
        root.run("mdatp scan cancel", 20000, function (out, code) {
            root.scanRunning = false;
            root.toast = String(out).trim() || i18n("Scan cancelled");
            toastTimer.restart();
            root.refresh(false);
        });
    }

    function updateDefinitions() {
        root.run("mdatp definitions update", 300000, function (out, code) {
            var text = String(out).trim() || String(out).trim();
            root.toast = text;
            toastTimer.restart();
            root.logAction(i18n("Security intelligence update requested"), text, code === 0 ? "ok" : "warn");
            root.refresh(false);
        });
    }

    // ── actions: protection ──────────────────────────────────────────────
    function setRealTimeProtection(enabled) {
        root.runPrivileged("config real-time-protection --value " + (enabled ? "enabled" : "disabled"), function (out, code, err) {
            if (code !== 0) {
                root.toast = String(err || out).trim() || i18n("Could not change real-time protection");
                toastTimer.restart();
                return;
            }
            root.logAction(enabled ? i18n("Real-time protection enabled") : i18n("Real-time protection disabled"), i18n("Changed from the widget"), enabled ? "ok" : "warn");
            root.refresh(false);
        });
    }

    // Scheduled scans are written in one batch: a single pkexec call means one
    // password prompt, and && stops at the first command Defender refuses.
    readonly property var scheduledFlagOptions: ({
        "lowPriority": "low-priority",
        "runScanWhenIdle": "scan-when-idle",
        "checkForDefinitionsUpdate": "check-for-definitions"
    })

    function scheduledScript(groups) {
        var bin = root.q(root.mdatpPath)
        var commands = []
        for (var i = 0; i < groups.length; i++) {
            var group = groups[i]
            if (group.enabled !== undefined)
                commands.push(bin + " config scheduled-scan settings feature --value "
                              + (group.enabled ? "enabled" : "disabled"))
            if (group.quickHours !== undefined)
                commands.push(bin + " config scheduled-scan quick-scan hourly-interval --value "
                              + Number(group.quickHours))
            if (group.day !== undefined)
                commands.push(bin + " config scheduled-scan weekly-scan --day-of-week " + Number(group.day)
                              + " --time-of-day " + Number(group.minutes))
            if (group.flags) {
                for (var key in group.flags) {
                    var option = root.scheduledFlagOptions[key]
                    if (!option) continue
                    commands.push(bin + " config scheduled-scan settings " + option + " --value "
                                  + (group.flags[key] ? "true" : "false"))
                }
            }
        }
        return commands.join(" && ")
    }

    function applyScheduledPlan(plan, summary) {
        var script = root.scheduledScript([plan])
        if (script === "") return
        root.pinHold();
        root.runLong("pkexec " + root.q("/bin/bash") + " -c " + root.q(script), 180000, function (out, code, err) {
            root.pinRelease();
            if (code !== 0) {
                root.toast = String(err || out).trim() || i18n("Defender refused the change")
                toastTimer.restart()
                return
            }
            root.toast = i18n("Scheduled scans saved")
            toastTimer.restart()
            root.logAction(i18n("Scheduled scans changed"), summary || "", "ok")
            root.refresh(true)
        })
    }

    // ── actions: quarantine ──────────────────────────────────────────────
    function deleteQuarantined(id, name) {
        root.runPrivileged("threat quarantine remove --id " + root.q(id), function (out, code, err) {
            if (code !== 0) {
                root.toast = String(err || out).trim() || i18n("Could not remove the item");
                toastTimer.restart();
                return;
            }
            root.logAction(i18n("Removed from quarantine"), name, "ok");
            root.refresh(false);
        });
    }

    function restoreQuarantined(id, name, destination) {
        root.runPrivileged("threat quarantine restore threat-id --id " + root.q(id) + " --destination-path " + root.q(destination), function (out, code, err) {
            if (code !== 0) {
                root.toast = String(err || out).trim() || i18n("Could not restore the file");
                toastTimer.restart();
                return;
            }
            root.logAction(i18n("Restored from quarantine"), name + " → " + destination, "warn");
            root.refresh(false);
        });
    }

    function allowThreat(name) {
        root.runPrivileged("threat allowed add --name " + root.q(name), function (out, code, err) {
            if (code !== 0) {
                root.toast = String(err || out).trim() || i18n("Could not allow the threat");
                toastTimer.restart();
                return;
            }
            root.logAction(i18n("Threat allowed"), name, "warn");
            root.refresh(false);
        });
    }

    function disallowThreat(name) {
        root.runPrivileged("threat allowed remove --name " + root.q(name), function (out, code, err) {
            if (code !== 0) {
                root.toast = String(err || out).trim() || i18n("Could not remove the allowance");
                toastTimer.restart();
                return;
            }
            root.refresh(false);
        });
    }

    function loadThreatDetail(id) {
        root.runPrivileged("threat get --id " + root.q(id) + " --output json", function (out, code, err) {
            if (code !== 0) {
                root.threatDetailError = String(err || out).trim();
                return;
            }
            try {
                var parsed = JSON.parse(out);
                var map = root.threatDetails;
                map[id] = parsed;
                root.threatDetails = map;
            } catch (e) {
                root.threatDetailError = i18n("Could not read threat details");
            }
        });
    }

    // ── actions: exclusions ──────────────────────────────────────────────
    function unlockExclusions(force) {
        if (root.exclusionsLoading)
            return;
        if (root.exclusions !== null && !force)
            return;
        root.exclusionsLoading = true;
        root.exclusionsError = "";
        root.runPrivileged("exclusion list --output json", function (out, code, err) {
            root.exclusionsLoading = false;
            var body = String(out).trim();
            if (code !== 0) {
                root.exclusionsError = String(err).trim() || body || i18n("Authentication failed or was cancelled");
                return;
            }
            var brace = body.indexOf("{");
            var bracket = body.indexOf("[");
            var cut = -1;
            if (brace >= 0 && bracket >= 0)
                cut = Math.min(brace, bracket);
            else
                cut = Math.max(brace, bracket);
            if (cut > 0)
                body = body.slice(cut);

            var parsed = null;
            try {
                parsed = JSON.parse(body);
            } catch (e) {
                parsed = null;
            }
            if (parsed !== null) {
                root.exclusions = root.parseExclusions(parsed);
                if (root.exclusions.length === 0 && body.length > 2) {
                    root.exclusions = root.parseExclusionText(out);
                }
                root.exclusionsUnlocked = true;
            } else {
                root.exclusions = root.parseExclusionText(out);
                root.exclusionsUnlocked = root.exclusions.length > 0;
                if (!root.exclusionsUnlocked)
                    root.exclusionsError = i18n("Could not read the exclusion list");
            }
        });
    }

    function parseExclusions(doc) {
        var list = null;
        if (Array.isArray(doc)) {
            list = doc;
        } else if (doc && Array.isArray(doc.exclusions)) {
            list = doc.exclusions;
        } else if (doc && doc.exclusionSettings && Array.isArray(doc.exclusionSettings.exclusions)) {
            list = doc.exclusionSettings.exclusions;
        } else if (doc && doc.exclusionSettings && Array.isArray(doc.exclusionSettings)) {
            list = doc.exclusionSettings;
        } else {
            var found = null;
            var walk = function (node, depth) {
                if (found !== null || depth > 5 || node === null || typeof node !== "object")
                    return;
                if (Array.isArray(node)) {
                    if (node.length > 0 && node[0] && typeof node[0] === "object" && (node[0]["$type"] || node[0].path || node[0].extension || node[0].name)) {
                        found = node;
                        return;
                    }
                    for (var i = 0; i < node.length; i++) {
                        walk(node[i], depth + 1);
                        if (found)
                            return;
                    }
                    return;
                }
                for (var key in node) {
                    walk(node[key], depth + 1);
                    if (found)
                        return;
                }
            };
            walk(doc, 0);
            list = found || [];
        }

        var out = [];
        for (var j = 0; j < list.length; j++) {
            var entry = list[j] || {};
            var type = String(entry["$type"] || "");
            var path = String(entry.path || entry.name || entry.extension || "");
            if (path === "")
                continue;
            var kind = "folder";
            if (type === "excludedFileExtension" || entry.extension)
                kind = "extension";
            else if (type === "excludedFileName")
                kind = "process";
            else if (type === "excludedPath")
                kind = entry.isDirectory === false ? "file" : "folder";
            var scopes = entry.scopes || (entry.scope ? [entry.scope] : []);
            var scope = (scopes && scopes.length) ? scopes.join(", ") : "epp";
            out.push({
                kind: kind,
                path: path,
                scope: scope
            });
        }
        return out;
    }

    function parseExclusionText(text) {
        var out = [];
        var kind = "folder";
        var lines = String(text).split("\n");
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            var m;
            if ((m = line.match(/^Excluded (folder|file|process|file extension)$/i)))
                kind = m[1].toLowerCase();
            else if ((m = line.match(/^Path:\s*"(.+)"\s*$/)))
                out.push({
                    kind: kind === "file" ? "file" : "folder",
                    path: m[1],
                    scope: "epp"
                });
            else if ((m = line.match(/^(?:Process name|Process):\s*"?(.+?)"?\s*$/)))
                out.push({
                    kind: "process",
                    path: m[1],
                    scope: "epp"
                });
            else if ((m = line.match(/^(?:Extension|File extension):\s*"?(.+?)"?\s*$/)))
                out.push({
                    kind: "extension",
                    path: m[1],
                    scope: "epp"
                });
        }
        return out;
    }

    function usablePath(value) {
        // A newline or control character cannot be passed through the CLI
        // anyway; refuse it rather than build a broken command.
        return !/[\n\r\t]/.test(value);
    }

    function addExclusion(kind, value, scope) {
        if (value === "")
            return;
        if (!root.usablePath(value)) {
            root.toast = i18n("That path contains control characters");
            toastTimer.restart();
            return;
        }
        var command = "";
        if (kind === "extension") {
            command = "exclusion extension add --name " + root.q(value);
        } else if (kind === "file") {
            command = "exclusion file add --path " + root.q(value) + " --scope " + scope;
        } else if (kind === "process") {
            command = "exclusion process add --path " + root.q(value) + " --scope " + scope;
        } else {
            command = "exclusion folder add --path " + root.q(value) + " --scope " + scope;
        }
        root.runPrivileged(command, function (out, code, err) {
            var text = (String(out) + " " + String(err)).toLowerCase();
            if (code !== 0 && text.indexOf("same as the current value") === -1) {
                root.toast = String(err || out).trim() || i18n("Could not add the exclusion");
                toastTimer.restart();
                return;
            }
            root.logAction(i18n("Exclusion added"), value + " · " + scope, "warn");
            root.unlockExclusions(true);
        });
    }

    function removeExclusion(kind, value, scope) {
        var command = "";
        if (kind === "extension") {
            command = "exclusion extension remove --name " + root.q(value);
        } else if (kind === "file") {
            command = "exclusion file remove --path " + root.q(value) + " --scope " + scope;
        } else if (kind === "process") {
            command = "exclusion process remove --path " + root.q(value) + " --scope " + scope;
        } else {
            command = "exclusion folder remove --path " + root.q(value) + " --scope " + scope;
        }
        root.runPrivileged(command, function (out, code, err) {
            if (code !== 0) {
                root.toast = String(err || out).trim() || i18n("Could not remove the exclusion");
                toastTimer.restart();
                return;
            }
            root.logAction(i18n("Exclusion removed"), value, "ok");
            root.unlockExclusions(true);
        });
    }

    function togglePinned() {
        root.pinned = !root.pinned;
        if (root.pinHolds > 0) root.pinOverridden = true;
    }

    function setPage(page) {
        root.currentPage = page;
        Plasmoid.configuration.lastPage = page;
        if ((page === "config" || page === "scans") && root.deep === null)
            root.refresh(true);
        if (page === "exclusions" && root.exclusions === null && !root.exclusionsLoading)
            root.exclusionsUnlocked = false;
    }

    // ── representations ──────────────────────────────────────────────────
    hideOnWindowDeactivate: !root.pinned

    switchWidth: 560
    switchHeight: 700
    toolTipMainText: i18n("Microsoft Defender")
    toolTipSubText: root.statusHeadline + "\n" + (root.lastUpdate ? i18n("Updated %1", root.relTime(root.lastUpdate.getTime())) : i18n("Reading state…"))

    compactRepresentation: MouseArea {
        id: compactArea
        implicitWidth: 24
        implicitHeight: 24
        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        Image {
            id: compactIcon
            anchors.centerIn: parent
            width: 22
            height: 22
            source: root.shieldSource
            sourceSize.width: Math.round(44 * 2)
            sourceSize.height: Math.round(44 * 2)
            opacity: root.statusLevel === "stopped" ? 0.7 : 1
        }

        Rectangle {
            visible: Plasmoid.configuration.showBadge && root.quarantineCount > 0
            width: Math.max(13, badgeLabel.implicitWidth + 6)
            height: 13
            radius: 7
            color: "#c92a2a"
            border.width: 1.5
            border.color: "#1c1c1f"
            anchors.right: compactIcon.right
            anchors.rightMargin: -5
            anchors.top: compactIcon.top
            anchors.topMargin: -3

            Text {
                id: badgeLabel
                anchors.centerIn: parent
                text: root.quarantineCount > 99 ? "99+" : root.quarantineCount
                color: "#ffffff"
                font.pixelSize: 9
                font.weight: Font.Bold
            }
        }
    }

    fullRepresentation: DefenderPopup {
        app: root
        t: theme
    }
}

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Flickable {
    id: page

    property QtObject app
    property QtObject t

    // ── draft state ──────────────────────────────────────────────────────
    // Nothing is written until Apply: every changed field goes into one
    // pkexec call, so the password prompt appears once instead of per field.
    property bool draftEnabled: false
    property int draftQuick: 0
    property int draftDay: 0
    property string draftTime: "00:00"
    property var draftFlags: ({})
    property bool edited: false

    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight + 26
    boundsBehavior: Flickable.StopAtBounds

    QQC2.ScrollBar.vertical: QQC2.ScrollBar {}

    readonly property var flagDefs: [
        {
            key: "lowPriority",
            label: i18n("Run with low priority"),
            detail: i18n("Yields to whatever else the machine is doing.")
        },
        {
            key: "runScanWhenIdle",
            label: i18n("Only when the system is idle"),
            detail: i18n("Waits for you to stop typing and clicking.")
        },
        {
            key: "checkForDefinitionsUpdate",
            label: i18n("Update intelligence first"),
            detail: i18n("Fetches new signatures before starting.")
        }
    ]

    // ── reading Defender's answer ────────────────────────────────────────
    // The schedule is reported as nested objects whose field names are not
    // documented, so match by hint rather than by exact name.
    function box(key) {
        var s = page.app.deep ? page.app.deep.scheduled_scan : null;
        return s ? s[key] : null;
    }

    function unwrap(value) {
        if (value === null || value === undefined)
            return null;
        if (typeof value === "object" && value.hasOwnProperty("value"))
            return value.value;
        return value;
    }

    function field(obj, hints) {
        if (!obj || typeof obj !== "object")
            return null;
        for (var key in obj) {
            var lower = String(key).toLowerCase();
            for (var i = 0; i < hints.length; i++)
                if (lower.indexOf(hints[i]) !== -1)
                    return obj[key];
        }
        return null;
    }

    readonly property bool featureOn: String(page.unwrap(page.box("enabled"))) === "enabled"
    readonly property int quickHours: Number(page.field(page.unwrap(page.box("dailyScanConfiguration")), ["interval", "hour"]) || 0)
    readonly property int weeklyDay: Number(page.field(page.unwrap(page.box("weeklyScanConfiguration")), ["day"]) || 0)
    readonly property int weeklyMinutes: Number(page.field(page.unwrap(page.box("weeklyScanConfiguration")), ["time"]) || 0)

    function persistedFlag(key) {
        var raw = page.unwrap(page.box(key));
        return raw === true || String(raw) === "true" || String(raw) === "enabled";
    }

    function clock(minutes) {
        var m = Math.max(0, Math.min(1439, Number(minutes) || 0));
        var hh = Math.floor(m / 60);
        var mm = m % 60;
        return (hh < 10 ? "0" : "") + hh + ":" + (mm < 10 ? "0" : "") + mm;
    }

    function parseClock(text) {
        var m = String(text).match(/^(\d{1,2}):(\d{2})$/);
        if (!m)
            return -1;
        var h = Number(m[1]), mi = Number(m[2]);
        if (h > 23 || mi > 59)
            return -1;
        return h * 60 + mi;
    }

    function load() {
        page.draftEnabled = page.featureOn;
        page.draftQuick = Math.max(0, Math.min(24, page.quickHours));
        page.draftDay = Math.max(0, Math.min(8, page.weeklyDay));
        page.draftTime = page.clock(page.weeklyMinutes);
        var flags = ({});
        for (var i = 0; i < page.flagDefs.length; i++)
            flags[page.flagDefs[i].key] = page.persistedFlag(page.flagDefs[i].key);
        page.draftFlags = flags;
        page.edited = false;
    }

    Component.onCompleted: load()

    Connections {
        target: page.app
        function onDeepChanged() {
            if (!page.edited)
                page.load();
        }
    }

    // ── applying ─────────────────────────────────────────────────────────
    readonly property int draftMinutes: page.parseClock(page.draftTime)

    readonly property var plan: {
        var out = {};
        if (page.draftEnabled !== page.featureOn)
            out.enabled = page.draftEnabled;
        if (page.draftQuick !== Math.max(0, Math.min(24, page.quickHours)))
            out.quickHours = page.draftQuick;
        if (page.draftMinutes >= 0 && (page.draftDay !== page.weeklyDay || page.draftMinutes !== page.weeklyMinutes)) {
            out.day = page.draftDay;
            out.minutes = page.draftMinutes;
        }
        var flags = ({});
        for (var i = 0; i < page.flagDefs.length; i++) {
            var key = page.flagDefs[i].key;
            if (Boolean(page.draftFlags[key]) !== page.persistedFlag(key))
                flags[key] = Boolean(page.draftFlags[key]);
        }
        if (Object.keys(flags).length > 0)
            out.flags = flags;
        return out;
    }

    readonly property bool valid: page.draftMinutes >= 0

    // Count what actually differs from Defender, not how many groups the plan
    // has, so three toggles read as three changes.
    readonly property int changeCount: {
        var n = 0;
        if (page.draftEnabled !== page.featureOn)
            n++;
        if (page.draftQuick !== Math.max(0, Math.min(24, page.quickHours)))
            n++;
        if (page.draftMinutes >= 0 && (page.draftDay !== page.weeklyDay || page.draftMinutes !== page.weeklyMinutes))
            n++;
        for (var i = 0; i < page.flagDefs.length; i++) {
            var key = page.flagDefs[i].key;
            if (Boolean(page.draftFlags[key]) !== page.persistedFlag(key))
                n++;
        }
        return n;
    }

    readonly property bool dirty: page.changeCount > 0

    function apply() {
        if (!page.valid) {
            page.app.toast = i18n("Use a time like 03:30");
            return;
        }
        if (!page.dirty)
            return;
        page.app.applyScheduledPlan(page.plan, page.summary());
        page.edited = false;
    }

    // What the activity list should say, instead of the raw mdatp command line.
    function summary() {
        var parts = [];
        if (page.plan.enabled !== undefined)
            parts.push(page.plan.enabled ? i18n("switched on") : i18n("switched off"));
        if (page.plan.quickHours !== undefined)
            parts.push(page.plan.quickHours === 0
                        ? i18n("quick scan never")
                        : i18np("quick scan every hour", "quick scan every %1 hours", page.plan.quickHours));
        if (page.plan.day !== undefined) {
            var days = [i18n("never"), i18n("Sunday"), i18n("Monday"), i18n("Tuesday"), i18n("Wednesday"),
                        i18n("Thursday"), i18n("Friday"), i18n("Saturday"), i18n("every day")];
            parts.push(i18n("weekly scan %1 at %2", days[page.plan.day], page.clock(page.plan.minutes)));
        }
        if (page.plan.flags) {
            for (var i = 0; i < page.flagDefs.length; i++) {
                var key = page.flagDefs[i].key;
                if (page.plan.flags[key] !== undefined)
                    parts.push(page.flagDefs[i].label);
            }
        }
        return parts.join(" · ");
    }

    // ── UI ───────────────────────────────────────────────────────────────
    ColumnLayout {
        id: content
        x: 17
        width: page.width - 48
        spacing: 0

        Item {
            Layout.preferredHeight: 15
        }

        RowLayout {
            spacing: 8

            Image {
                source: Qt.resolvedUrl("icons/tile-scan.svg")
                sourceSize.width: 34
                sourceSize.height: 34
                width: 17
                height: 17
            }

            Text {
                text: i18n("Scheduled scans")
                color: page.t.text
                font.pixelSize: page.t.fH1
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
        }

        Text {
            Layout.topMargin: 4
            Layout.fillWidth: true
            text: i18n("Defender can scan on a timer without you asking. The switch alone schedules nothing: it has to be paired with an interval, or with a day and time.")
            color: page.t.dim
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }

        Rectangle {
            Layout.topMargin: 10
            Layout.preferredHeight: enabledBlock.implicitHeight + 16
            Layout.fillWidth: true
            radius: 6
            color: page.t.card
            border.width: 1
            border.color: "#262626"

            ColumnLayout {
                id: enabledBlock
                x: 11
                y: 9
                width: parent.width - 22
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: i18n("Scheduled scans enabled")
                        color: page.t.text
                        font.pixelSize: 12
                    }

                    QQC2.Switch {
                        checked: page.draftEnabled
                        onToggled: {
                            page.draftEnabled = checked;
                            page.edited = true;
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: page.draftEnabled ? i18n("Scheduled scans will run once you save a schedule below.") : i18n("Off: nothing runs. Defender also hides any stored schedule while the feature is off, so the fields below read as empty until you turn it on.")
                    color: page.t.dimmer
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                }
            }
        }

        RowLayout {
            Layout.topMargin: 11
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: i18n("Quick scan")
                color: page.t.text
                font.pixelSize: 12
            }

            Combo {
                id: quickBox
                implicitWidth: 170
                currentIndex: page.draftQuick
                model: {
                    var labels = [i18n("Never")];
                    for (var h = 1; h <= 24; h++) labels.push(i18np("Every hour", "Every %1 hours", h));
                    return labels;
                }
                onActivated: function (index) {
                    page.draftQuick = index;
                    if (!page.draftEnabled) page.draftEnabled = true;
                    page.edited = true;
                }
            }
        }

        Text {
            Layout.topMargin: 2
            Layout.fillWidth: true
            text: i18n("A background on-access scan at this interval. Every 12 or 24 hours is a sane compromise.")
            color: page.t.dimmer
            font.pixelSize: 11
            wrapMode: Text.Wrap
        }

        Rectangle {
            Layout.topMargin: 11
            Layout.preferredHeight: 1
            Layout.fillWidth: true
            color: "#222222"
        }

        RowLayout {
            Layout.topMargin: 9
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: i18n("Weekly scan")
                color: page.t.text
                font.pixelSize: 12
            }

            Combo {
                id: dayBox
                implicitWidth: 130
                currentIndex: page.draftDay
                model: [i18n("Never"), i18n("Sunday"), i18n("Monday"), i18n("Tuesday"),
                        i18n("Wednesday"), i18n("Thursday"), i18n("Friday"), i18n("Saturday"),
                        i18n("Every day")]
                onActivated: function (index) {
                    page.draftDay = index;
                    if (!page.draftEnabled) page.draftEnabled = true;
                    page.edited = true;
                }
            }

            QQC2.TextField {
                id: timeField
                implicitHeight: 28
                implicitWidth: 78
                font.pixelSize: 12
                text: page.draftTime
                inputMask: "99:99"
                horizontalAlignment: Text.AlignHCenter
                onTextEdited: {
                    page.draftTime = text;
                    page.edited = true;
                }
                background: Rectangle {
                    color: "#131313"
                    border.width: 1
                    border.color: page.valid ? "#2c2c2c" : page.t.amber
                    radius: 4
                }
            }
        }

        Text {
            Layout.topMargin: 2
            Layout.fillWidth: true
            text: i18n("A deeper scan of the whole disk, on the day and time you pick. \"Every day\" turns it into a daily full scan, which is heavy.")
            color: page.t.dimmer
            font.pixelSize: 11
            wrapMode: Text.Wrap
        }

        Rectangle {
            Layout.topMargin: 11
            Layout.preferredHeight: 1
            Layout.fillWidth: true
            color: "#222222"
        }

        SectionTitle {
            Layout.topMargin: 9
            Layout.fillWidth: true
            t: page.t
            text: i18n("Behaviour")
            icon: "configure"
        }

        Repeater {
            model: page.flagDefs

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 10

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: modelData.label
                        color: page.t.text
                        font.pixelSize: 12
                    }

                    Text {
                        Layout.fillWidth: true
                        text: modelData.detail
                        color: page.t.dimmer
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                    }
                }

                QQC2.Switch {
                    checked: Boolean(page.draftFlags[modelData.key])
                    onToggled: {
                        if (checked === Boolean(page.draftFlags[modelData.key]))
                            return;
                        // Replacing the object is what re-runs the bindings that
                        // read it; mutating it in place would not notify.
                        var flags = {};
                        for (var key in page.draftFlags)
                            flags[key] = page.draftFlags[key];
                        flags[modelData.key] = checked;
                        page.draftFlags = flags;
                        page.edited = true;
                    }
                }
            }
        }

        // ── apply / revert ───────────────────────────────────────────────
        Rectangle {
            Layout.topMargin: 12
            Layout.fillWidth: true
            Layout.preferredHeight: applyRow.implicitHeight + 16
            radius: 5
            color: page.dirty ? "#191919" : "transparent"
            border.width: page.dirty ? 1 : 0
            border.color: "#2a2a2a"

            RowLayout {
                id: applyRow
                x: 10
                y: 8
                width: parent.width - 20
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text: page.dirty ? i18np("1 change ready", "%1 changes ready", page.changeCount) : i18n("Nothing changed")
                    color: page.dirty ? page.t.text : page.t.dimmer
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                }

                Btn {
                    t: page.t
                    small: true
                    ghost: true
                    text: i18n("Revert")
                    enabled: page.dirty
                    onClicked: page.load()
                }

                Btn {
                    t: page.t
                    small: true
                    primary: page.dirty
                    text: i18n("Save")
                    enabled: page.dirty && page.valid
                    onClicked: page.apply()
                }
            }
        }

        Text {
            Layout.topMargin: 6
            Layout.fillWidth: true
            text: i18n("Saving runs the mdatp commands in one go, so you get a single password prompt.")
            color: page.t.dimmer
            font.pixelSize: 11
            wrapMode: Text.Wrap
        }

        Rectangle {
            Layout.topMargin: 12
            Layout.preferredHeight: notice.implicitHeight + 16
            Layout.fillWidth: true
            radius: 5
            color: page.t.warnBg
            border.width: 1
            border.color: page.t.warnBorder

            Text {
                id: notice
                x: 9
                y: 8
                width: parent.width - 18
                text: i18n("Scheduling is a preview feature in Defender (\"[PREVIEW]\" in mdatp config scheduled-scan), so a future agent version may change or drop it.")
                color: "#c4bb9a"
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}

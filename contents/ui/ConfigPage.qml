import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Flickable {
    id: page

    property QtObject app
    property QtObject t
    property string filter: "all"

    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight + 24
    boundsBehavior: Flickable.StopAtBounds

    QQC2.ScrollBar.vertical: QQC2.ScrollBar {}

    function deepVal(section, key) {
        var d = page.app.deep;
        if (!d || !d[section])
            return undefined;
        return d[section][key];
    }

    function deepBox(section, key, fallback) {
        var value = page.deepVal(section, key);
        if (value === undefined || value === null)
            return fallback;
        if (typeof value === "object" && value.hasOwnProperty("value"))
            return value.value;
        return value;
    }

    function tagText() {
        var tags = page.app.hv("edrDeviceTags", null);
        if (!tags || !tags.length)
            return "—";
        var out = [];
        for (var i = 0; i < tags.length; i++)
            out.push(tags[i].key + " = " + tags[i].value);
        return out.join(", ");
    }

    function onOff(value, on, off) {
        if (typeof value === "boolean")
            return value ? on : off;
        return String(value);
    }

    readonly property var sections: {
        // Touch the two data properties so the binding re-evaluates when either
        // the fast poll or the deep read lands.
        var h = page.app.health || {};
        var d = page.app.deep || {};

        var protection = [
            {
                key: i18n("Enforcement level"),
                value: String(page.app.hv("antivirusEnforcementLevel", "")),
                origin: page.app.hManaged("antivirusEnforcementLevel") ? "portal" : "local"
            },
            {
                key: i18n("Passive mode"),
                value: page.onOff(page.app.hv("passiveModeEnabled", false), i18n("on"), i18n("off")),
                origin: page.app.hManaged("passiveModeEnabled") ? "portal" : "local"
            },
            {
                key: i18n("Behaviour monitoring"),
                value: String(page.app.hv("behaviorMonitoring", "")),
                origin: page.app.hManaged("behaviorMonitoring") ? "portal" : "local"
            },
            {
                key: i18n("Memory scan"),
                value: String(page.deepBox("advanced_settings", "memoryScan", "—")),
                origin: "local"
            },
            {
                key: i18n("Tamper protection"),
                value: String(page.app.hv("tamperProtectionEnforcementLevel", "—")),
                origin: page.app.hManaged("tamperProtectionEnforcementLevel") ? "portal" : "local"
            },
            {
                key: i18n("Network protection"),
                value: String(page.app.hv("networkProtectionEnforcementLevel", "—")),
                origin: page.app.hManaged("networkProtectionEnforcementLevel") ? "portal" : "local"
            },
            {
                key: i18n("On-demand threads"),
                value: String(page.deepBox("antivirus", "maximumOnDemandScanThreads", "—")),
                origin: "local"
            },
            {
                key: i18n("Scan archives"),
                value: page.onOff(page.deepBox("antivirus", "scanArchives", "—"), i18n("on"), i18n("off")),
                origin: "local"
            },
            {
                key: i18n("Scan when idle"),
                value: page.onOff(page.deepBox("scheduled_scan", "runScanWhenIdle", "—"), i18n("on"), i18n("off")),
                origin: "local"
            }
        ];

        var cloud = [
            {
                key: i18n("Cloud-delivered protection"),
                value: page.onOff(page.app.hv("cloudEnabled", false), i18n("on"), i18n("off")),
                origin: page.app.hManaged("cloudEnabled") ? "portal" : "local"
            },
            {
                key: i18n("Cloud diagnostic data"),
                value: page.onOff(page.app.hv("cloudDiagnosticEnabled", false), i18n("on"), i18n("off")),
                origin: page.app.hManaged("cloudDiagnosticEnabled") ? "portal" : "local"
            },
            {
                key: i18n("Sample submission"),
                value: String(page.app.hv("cloudAutomaticSampleSubmissionConsent", "—")),
                origin: page.app.hManaged("cloudAutomaticSampleSubmissionConsent") ? "portal" : "local"
            },
            {
                key: i18n("Automatic updates"),
                value: page.onOff(page.app.hv("automaticDefinitionUpdateEnabled", false), i18n("on"), i18n("off")),
                origin: page.app.hManaged("automaticDefinitionUpdateEnabled") ? "portal" : "local"
            },
            {
                key: i18n("Proxy"),
                value: String(page.app.hv("proxy", "—")),
                origin: page.app.hManaged("proxy") ? "portal" : "local"
            }
        ];

        var edr = [
            {
                key: i18n("Managed by"),
                value: page.app.managedBy !== "" ? page.app.managedBy : "—",
                origin: page.app.hManaged("managedBy") ? "portal" : "local"
            },
            {
                key: i18n("Organization id"),
                value: page.app.orgId !== "" ? page.app.orgId : "—",
                origin: "portal"
            },
            {
                key: i18n("Device tag"),
                value: page.tagText(),
                origin: "portal"
            },
            {
                key: i18n("Machine id"),
                value: page.app.machineId !== "" ? page.app.machineId : "—",
                origin: "—"
            },
            {
                key: i18n("Group ids"),
                value: String(page.app.hv("edrGroupIds", "")) !== "" ? String(page.app.hv("edrGroupIds", "")) : "—",
                origin: "local"
            },
            {
                key: i18n("Preferred geo"),
                value: String(page.deepBox("edr", "edrPreferredGeo", "—")),
                origin: "—"
            }
        ];

        var device = [
            {
                key: i18n("Agent"),
                value: page.app.agentVersion !== "" ? page.app.agentVersion : "—",
                origin: "—"
            },
            {
                key: i18n("Engine"),
                value: page.app.engineVersion !== "" ? page.app.engineVersion : "—",
                origin: "—"
            },
            {
                key: i18n("Security intelligence"),
                value: page.app.definitionsVersion !== "" ? page.app.definitionsVersion : "—",
                origin: "—"
            },
            {
                key: i18n("Engine load"),
                value: String(page.app.hv("engineLoadStatus", "—")),
                origin: "—"
            },
            {
                key: i18n("Licensed"),
                value: page.onOff(page.app.hv("licensed", false), i18n("yes"), i18n("no")),
                origin: "—"
            },
            {
                key: i18n("Service"),
                value: page.app.serviceState !== "" ? page.app.serviceState : "—",
                origin: "—"
            },
            {
                key: i18n("Managed profile"),
                value: page.app.managedProfile ? i18n("present") : i18n("absent"),
                origin: "—"
            },
            {
                key: i18n("Exclusion merge policy"),
                value: page.app.managedProfile ? i18n("see policy file") : i18n("merge (default)"),
                origin: "default"
            }
        ];

        return [
            {
                id: "protection",
                title: i18n("Protection"),
                rows: protection
            },
            {
                id: "cloud",
                title: i18n("Cloud"),
                rows: cloud
            },
            {
                id: "edr",
                title: i18n("Managed by your organisation"),
                rows: edr
            },
            {
                id: "device",
                title: i18n("Device"),
                rows: device
            }
        ];
    }

    function visibleSections() {
        var out = [];
        for (var i = 0; i < page.sections.length; i++) {
            if (page.filter === "all" || page.filter === page.sections[i].id)
                out.push(page.sections[i]);
        }
        return out;
    }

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
                source: Qt.resolvedUrl("icons/tile-update.svg")
                sourceSize.width: 34
                sourceSize.height: 34
                width: 17
                height: 17
            }

            Text {
                text: i18n("Configuration")
                color: page.t.text
                font.pixelSize: page.t.fH1
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
        }

        Text {
            Layout.topMargin: 4
            Layout.fillWidth: true
            text: i18n("Effective values and who set them. Managed values come from the portal; local ones from this machine.")
            color: page.t.dim
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }

        // ── switches ─────────────────────────────────────────────────────
        Rectangle {
            Layout.topMargin: 10
            Layout.fillWidth: true
            Layout.preferredHeight: switches.implicitHeight + 14
            radius: 6
            color: page.t.card
            border.width: 1
            border.color: "#262626"

            ColumnLayout {
                id: switches
                x: 11
                y: 8
                width: parent.width - 22
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: i18n("Real-time protection")
                        color: page.t.text
                        font.pixelSize: 12
                    }

                    QQC2.Switch {
                        id: rtpSwitch
                        checked: page.app.rtpEnabled
                        onToggled: {
                            if (checked === page.app.rtpEnabled)
                                return;
                            page.app.setRealTimeProtection(checked, function () {
                                // The command failed or the prompt was cancelled:
                                // show what Defender actually reports.
                                rtpSwitch.checked = page.app.rtpEnabled;
                            });
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: i18n("Scheduled scans are on the Scans page")
                        color: page.t.dimmer
                        font.pixelSize: 11
                    }

                    Btn {
                        t: page.t
                        small: true
                        ghost: true
                        text: i18n("Open")
                        onClicked: page.app.setPage("scans")
                    }
                }
            }
        }

        // ── filters ──────────────────────────────────────────────────────
        RowLayout {
            Layout.topMargin: 9
            Layout.fillWidth: true
            spacing: 5

            Repeater {
                model: [
                    {
                        id: "all",
                        label: i18n("All")
                    },
                    {
                        id: "protection",
                        label: i18n("Protection")
                    },
                    {
                        id: "cloud",
                        label: i18n("Cloud")
                    },
                    {
                        id: "edr",
                        label: i18n("EDR")
                    },
                    {
                        id: "device",
                        label: i18n("Device")
                    }
                ]

                Rectangle {
                    implicitHeight: 22
                    implicitWidth: filterLabel.implicitWidth + 18
                    radius: 11
                    color: page.filter === modelData.id ? "#2f2f2f" : "#1b1b1b"
                    border.width: 1
                    border.color: page.filter === modelData.id ? "#454545" : "#2c2c2c"

                    Text {
                        id: filterLabel
                        anchors.centerIn: parent
                        text: modelData.label
                        color: page.filter === modelData.id ? "#ffffff" : "#b9b9b9"
                        font.pixelSize: 11
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.filter = modelData.id
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }

        // ── table ────────────────────────────────────────────────────────
        // Plain Column + explicit widths: nested Layouts over Repeaters do not
        // report a usable implicit height here.
        Item {
            Layout.fillWidth: true
            Layout.topMargin: 4
            implicitHeight: table.implicitHeight

            Column {
                id: table
                width: parent.width
                spacing: 0

                Repeater {
                    model: page.visibleSections()

                    delegate: Column {
                        id: block
                        width: table.width
                        property var section: modelData

                        Text {
                            width: block.width
                            height: 22
                            verticalAlignment: Text.AlignBottom
                            bottomPadding: 3
                            text: block.section ? block.section.title : ""
                            color: "#6a6a6a"
                            font.pixelSize: 10
                            font.letterSpacing: 0.7
                            font.capitalization: Font.AllUppercase
                        }

                        Repeater {
                            model: block.section ? block.section.rows : []

                            delegate: Item {
                                id: rowItem
                                width: block.width
                                height: 23
                                property var row: modelData

                                Text {
                                    x: 0
                                    y: 0
                                    height: parent.height
                                    width: rowItem.width * 0.55
                                    verticalAlignment: Text.AlignVCenter
                                    text: rowItem.row.key
                                    color: "#ececec"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }

                                Text {
                                    x: rowItem.width * 0.55 + 8
                                    y: 0
                                    height: parent.height
                                    width: rowItem.width - (rowItem.width * 0.55 + 8) - 70
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: Text.AlignRight
                                    text: rowItem.row.value
                                    color: "#d4d4d4"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }

                                Chip {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 62
                                    t: page.t
                                    text: rowItem.row.origin
                                    fg: rowItem.row.origin === "portal" ? "#6fc3ef" : page.t.dim
                                    fill: rowItem.row.origin === "portal" ? "#10293a" : "#232323"
                                }

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: 1
                                    color: page.t.lineSoft
                                }
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.topMargin: 10
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                text: page.app.deep === null ? i18n("Reading detailed settings…") : i18n("Values marked portal are set centrally and cannot be changed here.")
                color: page.t.dimmer
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }

            Btn {
                t: page.t
                small: true
                ghost: true
                text: i18n("Refresh")
                onClicked: page.app.refresh(true)
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Flickable {
    id: page

    property QtObject app
    property QtObject t

    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight + 26
    boundsBehavior: Flickable.StopAtBounds

    QQC2.ScrollBar.vertical: QQC2.ScrollBar { }


    readonly property var lastScan: (page.app.scanItems.length > 0) ? page.app.scanItems[0] : null
    readonly property int lastScanThreats: page.lastScan && page.lastScan.threats ? page.lastScan.threats.length : 0

    ColumnLayout {
        id: content
        x: 17
        width: page.width - 48
        spacing: 0

        Item { Layout.preferredHeight: 15 }

        RowLayout {
            spacing: 8

            Image {
                source: Qt.resolvedUrl("icons/shield-ok.svg")
                sourceSize.width: 34
                sourceSize.height: 34
                width: 17
                height: 17
            }

            Text {
                text: i18n("Security at a glance")
                color: page.t.text
                font.pixelSize: page.t.fH1
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
        }

        Text {
            Layout.topMargin: 4
            Layout.fillWidth: true
            text: i18n("See what's happening with the security and health of this device, and take any actions needed.")
            color: page.t.dim
            font.pixelSize: 12
            lineHeight: 1.25
            wrapMode: Text.Wrap
        }

        Rectangle {
            Layout.topMargin: 10
            Layout.preferredHeight: 1
            Layout.fillWidth: true
            color: "#222222"
        }

        RowLayout {
            Layout.topMargin: 10
            spacing: 11

            Image {
                source: page.app.shieldSource
                sourceSize.width: 68
                sourceSize.height: 68
                width: 34
                height: 34
                Layout.alignment: Qt.AlignTop
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: page.app.statusHeadline
                    color: page.t.text
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }

                Text {
                    text: page.app.statusDetail
                    color: page.t.dim
                    font.pixelSize: 12
                    lineHeight: 1.25
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                }
            }
        }

        Rectangle {
            Layout.topMargin: 10
            Layout.preferredHeight: 1
            Layout.fillWidth: true
            color: "#222222"
        }

        GridLayout {
            Layout.topMargin: 10
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            Tile {
                Layout.fillWidth: true
                t: page.t
                iconSource: page.app.rtpEnabled ? Qt.resolvedUrl("icons/shield-ok.svg")
                                                : Qt.resolvedUrl("icons/shield-warn.svg")
                label: i18n("Real-time protection")
                stateText: page.app.rtpEnabled ? i18n("Enabled") : i18n("Disabled")
                stateColor: page.app.rtpEnabled ? page.t.green : page.t.amber
                detail: page.app.hv("realTimeProtectionSubsystem", "") + " · "
                        + page.app.hv("supplementaryEventsSubsystem", "")
            }

            Tile {
                Layout.fillWidth: true
                t: page.t
                iconSource: Qt.resolvedUrl("icons/tile-update.svg")
                label: i18n("Security intelligence")
                stateText: page.app.definitionsVersion !== "" ? page.app.definitionsVersion : i18n("unknown")
                stateColor: page.app.definitionsAgeMinutes > 4320 ? page.t.amber : page.t.green
                detail: i18n("Updated %1", page.app.relTime(Number(page.app.hv("definitionsUpdated", 0))))
            }

            Tile {
                Layout.fillWidth: true
                t: page.t
                iconSource: Qt.resolvedUrl("icons/tile-scan.svg")
                label: i18n("Last scan")
                stateText: {
                    if (page.lastScan === null)
                        return i18n("Never run");
                    if (page.lastScan.state === "failed")
                        return i18n("Failed");
                    if (page.lastScanThreats > 0)
                        return i18np("%1 threat", "%1 threats", page.lastScanThreats);
                    return i18n("Clean");
                }
                stateColor: {
                    if (page.lastScan === null)
                        return page.t.dimmer;
                    if (page.lastScan.state === "failed")
                        return page.t.amber;
                    return page.lastScanThreats > 0 ? page.t.amber : page.t.green;
                }
                detail: page.lastScan === null ? i18n("Run a scan to see results here")
                        : (page.app.fmtDateTime(page.lastScan.startTime) + " · " + page.lastScan.type + "\n"
                           + page.app.fmtCount(page.lastScan.filesScanned || 0) + " " + i18n("files") + " · "
                           + page.app.fmtDuration((Number(page.lastScan.endTime) || Number(page.lastScan.startTime))
                                                          - Number(page.lastScan.startTime)))
            }

            Tile {
                Layout.fillWidth: true
                t: page.t
                iconSource: page.app.quarantineCount > 0 ? Qt.resolvedUrl("icons/tile-quarantine.svg")
                                                         : Qt.resolvedUrl("icons/shield-ok.svg")
                label: i18n("Quarantine")
                stateText: page.app.quarantineCount > 0
                           ? i18np("%1 item", "%1 items", page.app.quarantineCount)
                           : i18n("Empty")
                stateColor: page.app.quarantineCount > 0 ? page.t.amber : page.t.green
                detail: page.app.quarantineCount > 0
                        ? (page.app.quarantineItems[0].name + "\n"
                           + page.app.fmtDateTime(page.app.quarantineItems[0].detected))
                        : i18n("Nothing is locked away")
            }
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
            text: i18n("Quick actions")
            icon: "dialog-information"
        }

        RowLayout {
            Layout.topMargin: 6
            spacing: 7

            Btn {
                t: page.t
                text: page.app.scanRunning ? i18n("Scan running…") : i18n("Quick scan")
                icon: "system-search"
                primary: true
                enabled: !page.app.scanRunning
                onClicked: page.app.startScan("quick")
            }

            Btn {
                t: page.t
                text: i18n("Check for updates")
                icon: "arrow-down"
                onClicked: page.app.updateDefinitions()
            }

            Btn {
                t: page.t
                text: page.app.scanRunning ? i18n("Stop") : i18n("Full scan")
                ghost: !page.app.scanRunning
                enabled: true
                onClicked: page.app.scanRunning ? page.app.cancelScan() : page.app.startScan("full")
            }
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
            text: i18n("Recent activity")
            icon: "view-history"
            linkText: page.app.activity.length > 0 ? i18n("View all →") : ""
            onLinkActivated: page.app.setPage("activity")
        }

        ColumnLayout {
            Layout.topMargin: 2
            Layout.fillWidth: true
            spacing: 0

            Repeater {
                model: Math.min(3, page.app.activity.length)

                EventRow {
                    Layout.fillWidth: true
                    t: page.t
                    icon: page.app.eventIcon(page.app.activity[index].kind, page.app.activity[index].status)
                    title: page.app.activity[index].title
                    detail: page.app.activity[index].detail
                    time: page.app.fmtDay(page.app.activity[index].ts) === i18n("Today")
                          ? page.app.fmtTime(page.app.activity[index].ts)
                          : page.app.fmtDay(page.app.activity[index].ts)
                    showBorder: index < Math.min(3, page.app.activity.length) - 1
                }
            }

            Text {
                Layout.topMargin: 8
                Layout.fillWidth: true
                visible: page.app.activity.length === 0
                text: page.app.historyError !== "" ? page.app.historyError
                                                   : i18n("Nothing recorded yet. Events appear here as Defender reports them.")
                color: page.t.dimmer
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
        }

        // Diagnostics stay quiet unless something is actually wrong.
        RowLayout {
            Layout.topMargin: 10
            Layout.fillWidth: true
            visible: page.app.lastError !== "" || page.app.mdatpMissing
            spacing: 7

            Kirigami.Icon {
                source: "dialog-warning"
                implicitWidth: 13
                implicitHeight: 13
                Layout.alignment: Qt.AlignTop
            }

            Text {
                Layout.fillWidth: true
                text: page.app.mdatpMissing ? i18n("mdatp was not found. Install Microsoft Defender for Endpoint to use this widget.")
                                            : page.app.lastError
                color: page.t.amber
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
        }

        Item { Layout.fillHeight: true }
    }
}

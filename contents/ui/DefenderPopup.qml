import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Item {
    id: popup

    property QtObject app
    property QtObject t

    implicitWidth: 560
    implicitHeight: 700

    Rectangle {
        anchors.fill: parent
        color: popup.t.bg
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ── rail ─────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 148
            Layout.minimumWidth: 148
            Layout.maximumWidth: 148
            color: popup.t.rail

            Rectangle {
                width: 1
                height: parent.height
                anchors.right: parent.right
                color: "#1c1c1c"
            }

            Column {
                id: rail
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: 15
                anchors.rightMargin: 8
                anchors.topMargin: 13
                spacing: 2

                Row {
                    spacing: 7
                    leftPadding: 6
                    bottomPadding: 12

                    Image {
                        source: Qt.resolvedUrl("icons/shield-ok.svg")
                        sourceSize.width: 34
                        sourceSize.height: 34
                        width: 17
                        height: 17
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: i18n("Defender")
                        color: popup.t.text
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                NavItem {
                    width: rail.width - 6
                    t: popup.t
                    label: i18n("Overview")
                    icon: "security-high"
                    active: popup.app.currentPage === "overview"
                    onClicked: popup.app.setPage("overview")
                }

                NavItem {
                    width: rail.width - 6
                    t: popup.t
                    label: i18n("Activity")
                    icon: "view-history"
                    active: popup.app.currentPage === "activity"
                    onClicked: popup.app.setPage("activity")
                }

                NavItem {
                    width: rail.width - 6
                    t: popup.t
                    label: i18n("Scans")
                    icon: "media-playback-start"
                    active: popup.app.currentPage === "scans"
                    onClicked: popup.app.setPage("scans")
                }

                NavItem {
                    width: rail.width - 6
                    t: popup.t
                    label: i18n("Quarantine")
                    icon: "package-x-generic"
                    active: popup.app.currentPage === "quarantine"
                    count: popup.app.quarantineCount
                    onClicked: popup.app.setPage("quarantine")
                }

                NavItem {
                    width: rail.width - 6
                    t: popup.t
                    label: i18n("Exclusions")
                    icon: "object-locked"
                    active: popup.app.currentPage === "exclusions"
                    onClicked: popup.app.setPage("exclusions")
                }

                NavItem {
                    width: rail.width - 6
                    t: popup.t
                    label: i18n("Config")
                    icon: "configure"
                    active: popup.app.currentPage === "config"
                    onClicked: popup.app.setPage("config")
                }
            }

            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 15
                anchors.rightMargin: 10
                anchors.bottomMargin: 10
                spacing: 2

                Text {
                    width: parent.width
                    text: popup.app.managedBy !== "" ? i18n("Managed by %1", popup.app.managedBy) : i18n("Not onboarded")
                    color: "#9c9c9c"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    visible: popup.app.orgId !== ""
                    text: popup.app.orgId.substring(0, 8)
                    color: "#6d6d6d"
                    font.pixelSize: 11
                    font.family: "monospace"
                }

                Text {
                    width: parent.width
                    visible: popup.app.serviceState !== "" && popup.app.serviceState !== "active"
                    text: i18n("Service: %1", popup.app.serviceState)
                    color: popup.t.amber
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
        }

        // ── pages ────────────────────────────────────────────────────────
        StackLayout {
            // Without an explicit preferred width the layout takes the widest
            // page's implicit width and pushes itself past the popup.
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            Layout.minimumWidth: 0
            currentIndex: {
                switch (popup.app.currentPage) {
                case "activity":
                    return 1;
                case "scans":
                    return 2;
                case "quarantine":
                    return 3;
                case "exclusions":
                    return 4;
                case "config":
                    return 5;
                default:
                    return 0;
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                OverviewPage {
                    anchors.fill: parent
                    app: popup.app
                    t: popup.t
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ActivityPage {
                    anchors.fill: parent
                    app: popup.app
                    t: popup.t
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ScansPage {
                    anchors.fill: parent
                    app: popup.app
                    t: popup.t
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                QuarantinePage {
                    anchors.fill: parent
                    app: popup.app
                    t: popup.t
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ExclusionsPage {
                    anchors.fill: parent
                    app: popup.app
                    t: popup.t
                }
            }
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                ConfigPage {
                    anchors.fill: parent
                    app: popup.app
                    t: popup.t
                }
            }
        }
    }

    // ── pin ──────────────────────────────────────────────────────────────
    // Sits above the pages so it stays put while they scroll.
    Rectangle {
        id: pinButton
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 9
        anchors.rightMargin: 10
        width: 24
        height: 24
        radius: 4
        z: 6
        color: popup.app.pinned ? popup.t.selected : (pinHover.hovered ? popup.t.hover : "transparent")

        Kirigami.Icon {
            anchors.centerIn: parent
            source: "pin"
            implicitWidth: 13
            implicitHeight: 13
            opacity: popup.app.pinned ? 1 : 0.55
        }

        HoverHandler {
            id: pinHover
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: popup.app.togglePinned()
        }
    }

    // ── toast ────────────────────────────────────────────────────────────
    Rectangle {
        id: toast
        visible: popup.app.toast !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        width: Math.min(parent.width - 60, toastText.implicitWidth + 24)
        height: toastText.implicitHeight + 16
        radius: 5
        color: "#202020"
        border.width: 1
        border.color: "#3a3a3a"
        z: 10

        Text {
            id: toastText
            anchors.centerIn: parent
            width: toast.width - 24
            text: popup.app.toast
            color: popup.t.text
            font.pixelSize: 12
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
        }
    }
}

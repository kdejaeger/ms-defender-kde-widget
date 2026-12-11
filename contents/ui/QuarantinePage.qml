import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

Item {
    id: page

    property QtObject app
    property QtObject t
    property string pendingRestoreId: ""
    property string pendingRestoreName: ""

    function pathFrom(detail) {
        if (!detail)
            return "";
        var found = "";
        var walk = function (node, depth) {
            if (found !== "" || depth > 4 || node === null || typeof node !== "object")
                return;
            for (var key in node) {
                var value = node[key];
                if (typeof value === "string" && /path/i.test(key) && value.indexOf("/") === 0) {
                    found = value;
                    return;
                }
                if (typeof value === "object")
                    walk(value, depth + 1);
                if (found !== "")
                    return;
            }
        };
        walk(detail, 0);
        return found;
    }

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        model: page.app.quarantineItems
        topMargin: 17
        bottomMargin: 12
        leftMargin: 17
        rightMargin: 40
        spacing: 9
        boundsBehavior: Flickable.StopAtBounds
        QQC2.ScrollBar.vertical: QQC2.ScrollBar {}

        header: ColumnLayout {
            width: list.width - 57
            x: 17
            spacing: 0

            RowLayout {
                spacing: 8

                Image {
                    source: Qt.resolvedUrl("icons/tile-quarantine.svg")
                    sourceSize.width: 34
                    sourceSize.height: 34
                    width: 17
                    height: 17
                }

                Text {
                    text: i18n("Quarantine")
                    color: page.t.text
                    font.pixelSize: page.t.fH1
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
            }

            Text {
                Layout.topMargin: 4
                Layout.fillWidth: true
                text: page.app.quarantineCount > 0 ? i18np("%1 item is locked away and cannot run. Restore only if you trust the file.", "%1 items are locked away and cannot run. Restore only if you trust them.", page.app.quarantineCount) : i18n("Nothing is quarantined. Defender moves detected malware here so it cannot run.")
                color: page.t.dim
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }

            Rectangle {
                Layout.topMargin: 10
                Layout.preferredHeight: 1
                Layout.fillWidth: true
                color: "#222222"
            }
        }

        delegate: Rectangle {
            id: card
            width: list.width - 57
            height: cardContent.implicitHeight + 22
            radius: 6
            color: page.t.card
            border.width: 1
            border.color: "#2a2a2a"

            ColumnLayout {
                id: cardContent
                x: 11
                y: 10
                width: card.width - 22
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    Kirigami.Icon {
                        source: "dialog-error"
                        implicitWidth: 15
                        implicitHeight: 15
                    }

                    Text {
                        text: modelData.name
                        color: page.t.text
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Chip {
                        t: page.t
                        text: modelData.status
                        fg: page.t.red
                        fill: "#341a1a"
                    }
                }

                GridLayout {
                    Layout.topMargin: 8
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 3

                    Text {
                        text: i18n("Detected")
                        color: "#757575"
                        font.pixelSize: 11
                    }
                    Text {
                        Layout.fillWidth: true
                        text: page.app.fmtDateTime(modelData.detected) + " · " + i18n("real-time")
                        color: "#c9c9c9"
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }

                    Text {
                        text: i18n("Type")
                        color: "#757575"
                        font.pixelSize: 11
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.type
                        color: "#c9c9c9"
                        font.pixelSize: 11
                    }

                    Text {
                        text: i18n("Original path")
                        color: "#757575"
                        font.pixelSize: 11
                        visible: pathLabel.text !== ""
                    }
                    Text {
                        id: pathLabel
                        Layout.fillWidth: true
                        text: page.pathFrom(page.app.threatDetails[modelData.id])
                        color: "#c9c9c9"
                        font.pixelSize: 11
                        font.family: "monospace"
                        elide: Text.ElideMiddle
                        visible: text !== ""
                    }

                    Text {
                        text: i18n("Threat id")
                        color: "#757575"
                        font.pixelSize: 11
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.id
                        color: "#c9c9c9"
                        font.pixelSize: 11
                        font.family: "monospace"
                        elide: Text.ElideMiddle
                    }
                }

                RowLayout {
                    Layout.topMargin: 10
                    spacing: 7

                    Btn {
                        t: page.t
                        small: true
                        danger: true
                        text: i18n("Delete")
                        icon: "edit-delete"
                        onClicked: page.app.deleteQuarantined(modelData.id, modelData.name)
                    }

                    Btn {
                        t: page.t
                        small: true
                        text: i18n("Restore…")
                        icon: "document-save-as"
                        onClicked: {
                            page.pendingRestoreId = modelData.id;
                            page.pendingRestoreName = modelData.name;
                            restoreDialog.open();
                        }
                    }

                    Btn {
                        t: page.t
                        small: true
                        ghost: true
                        text: i18n("Allow")
                        onClicked: page.app.allowThreat(modelData.name)
                    }

                    Btn {
                        t: page.t
                        small: true
                        ghost: true
                        text: page.app.threatDetails[modelData.id] ? i18n("Hide details") : i18n("Details")
                        onClicked: {
                            if (page.app.threatDetails[modelData.id]) {
                                var map = page.app.threatDetails;
                                delete map[modelData.id];
                                page.app.threatDetails = map;
                            } else {
                                page.app.loadThreatDetail(modelData.id);
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }
            }
        }

        footer: ColumnLayout {
            width: list.width - 57
            x: 17
            spacing: 0

            Rectangle {
                Layout.topMargin: 4
                Layout.preferredHeight: 1
                Layout.fillWidth: true
                color: "#222222"
                visible: page.app.quarantineCount > 0
            }

            SectionTitle {
                Layout.topMargin: 10
                Layout.fillWidth: true
                t: page.t
                text: i18n("Allowed threats")
                icon: "security-high"
            }

            Repeater {
                model: page.app.allowedItems

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4

                    Text {
                        Layout.fillWidth: true
                        text: modelData
                        color: "#dcdcdc"
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }

                    Btn {
                        t: page.t
                        small: true
                        ghost: true
                        text: i18n("Don't allow")
                        onClicked: page.app.disallowThreat(modelData)
                    }
                }
            }

            Text {
                Layout.topMargin: 4
                Layout.fillWidth: true
                visible: page.app.allowedItems.length === 0
                text: i18n("None allowed. Allowed threats are still detected but never acted on.")
                color: page.t.dimmer
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }

            SectionTitle {
                Layout.topMargin: 14
                Layout.fillWidth: true
                t: page.t
                text: i18n("Quarantine folder")
                icon: "object-locked"
            }

            Text {
                Layout.topMargin: 3
                Layout.fillWidth: true
                text: "/var/opt/microsoft/mdatp/quarantine"
                color: "#c9c9c9"
                font.pixelSize: 11
                font.family: "monospace"
            }

            Text {
                Layout.topMargin: 1
                Layout.fillWidth: true
                text: i18n("Managed by Defender. Use the buttons above rather than touching the files.")
                color: page.t.dimmer
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
        }
    }

    FolderDialog {
        id: restoreDialog
        title: i18n("Restore to folder")
        currentFolder: "file://" + page.app.homeDir
        onAccepted: page.app.restoreQuarantined(page.pendingRestoreId, page.pendingRestoreName, selectedFolder.toString().replace(/^file:\/\//, ""))
    }
}

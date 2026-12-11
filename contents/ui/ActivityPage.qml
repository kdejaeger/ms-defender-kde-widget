import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami

Item {
    id: page

    property QtObject app
    property QtObject t
    property string searchText: ""
    property string kind: "all"
    property int rangeDays: 7
    property var model: []

    function iconFor(kind, status) {
        if (kind === "threat")
            return "dialog-error";
        if (kind === "protection")
            return status === "warn" ? "dialog-warning" : "security-high";
        if (kind === "update")
            return "arrow-down";
        if (kind === "scan")
            return status === "bad" ? "dialog-error" : (status === "warn" ? "dialog-warning" : "dialog-ok");
        return "configure";
    }

    function matches(event) {
        if (page.kind !== "all" && event.kind !== page.kind)
            return false;
        if (page.rangeDays > 0 && event.ts < Date.now() - page.rangeDays * 86400000)
            return false;
        if (page.searchText !== "") {
            var needle = page.searchText.toLowerCase();
            var hay = (String(event.title) + " " + String(event.detail)).toLowerCase();
            if (hay.indexOf(needle) === -1)
                return false;
        }
        return true;
    }

    function rebuild() {
        var rows = [];
        var lastDay = "";
        for (var i = 0; i < page.app.activity.length; i++) {
            var event = page.app.activity[i];
            if (!page.matches(event))
                continue;
            var day = page.app.fmtDay(event.ts);
            if (day !== lastDay) {
                rows.push({
                    header: true,
                    label: day
                });
                lastDay = day;
            }
            rows.push({
                header: false,
                event: event
            });
        }
        page.model = rows;
    }

    Component.onCompleted: rebuild()

    Connections {
        target: page.app
        function onActivityChanged() {
            page.rebuild();
        }
    }

    onKindChanged: rebuild()
    onRangeDaysChanged: rebuild()
    onSearchTextChanged: rebuild()

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        ColumnLayout {
            Layout.margins: 17
            Layout.bottomMargin: 0
            Layout.fillWidth: true
            spacing: 0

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
                    text: i18n("Protection history")
                    color: page.t.text
                    font.pixelSize: page.t.fH1
                    font.weight: Font.DemiBold
                    Layout.fillWidth: true
                }
            }

            Text {
                Layout.topMargin: 4
                Layout.fillWidth: true
                text: i18n("Everything Defender did on this device, plus the changes you made here.")
                color: page.t.dim
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }

            QQC2.TextField {
                id: search
                Layout.topMargin: 9
                Layout.fillWidth: true
                implicitHeight: 27
                placeholderText: i18n("Search paths, threats, settings…")
                color: page.t.text
                font.pixelSize: 12
                leftPadding: 9
                onTextChanged: page.searchText = text
                background: Rectangle {
                    color: "#131313"
                    border.width: 1
                    border.color: "#272727"
                    radius: 4
                }
            }

            RowLayout {
                Layout.topMargin: 7
                Layout.fillWidth: true
                spacing: 5

                Repeater {
                    model: [
                        {
                            id: "all",
                            label: i18n("All")
                        },
                        {
                            id: "threat",
                            label: i18n("Threats")
                        },
                        {
                            id: "scan",
                            label: i18n("Scans")
                        },
                        {
                            id: "update",
                            label: i18n("Updates")
                        },
                        {
                            id: "protection",
                            label: i18n("Protection")
                        },
                        {
                            id: "action",
                            label: i18n("Changes")
                        }
                    ]

                    Rectangle {
                        implicitHeight: 22
                        implicitWidth: label.implicitWidth + 18
                        radius: 11
                        color: page.kind === modelData.id ? "#2f2f2f" : "#1b1b1b"
                        border.width: 1
                        border.color: page.kind === modelData.id ? "#454545" : "#2c2c2c"

                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: modelData.label
                            color: page.kind === modelData.id ? "#ffffff" : "#b9b9b9"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.kind = modelData.id
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                Rectangle {
                    implicitHeight: 22
                    implicitWidth: rangeLabel.implicitWidth + 16
                    radius: 11
                    color: "#1b1b1b"
                    border.width: 1
                    border.color: "#2c2c2c"

                    Text {
                        id: rangeLabel
                        anchors.centerIn: parent
                        text: page.rangeDays === 1 ? i18n("24 hours") : page.rangeDays === 7 ? i18n("7 days") : page.rangeDays === 30 ? i18n("30 days") : i18n("All time")
                        color: "#b9b9b9"
                        font.pixelSize: 11
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.rangeDays = page.rangeDays === 1 ? 7 : page.rangeDays === 7 ? 30 : page.rangeDays === 30 ? 0 : 1
                    }
                }
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 8
            clip: true
            rightMargin: 24
            model: page.model
            boundsBehavior: Flickable.StopAtBounds
            QQC2.ScrollBar.vertical: QQC2.ScrollBar {}

            delegate: Item {
                id: cell
                width: list.width - list.rightMargin
                height: modelData.header ? 26 : 40

                Text {
                    visible: modelData.header
                    anchors.left: parent.left
                    anchors.leftMargin: 17
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4
                    text: modelData.header ? modelData.label.toUpperCase() : ""
                    color: "#6a6a6a"
                    font.pixelSize: 10
                    font.letterSpacing: 0.7
                }

                EventRow {
                    visible: !modelData.header
                    anchors.fill: parent
                    anchors.leftMargin: 17
                    anchors.rightMargin: 17
                    t: page.t
                    icon: modelData.header ? "" : page.iconFor(modelData.event.kind, modelData.event.status)
                    title: modelData.header ? "" : modelData.event.title
                    detail: modelData.header ? "" : modelData.event.detail
                    time: modelData.header ? "" : page.app.fmtTime(modelData.event.ts)
                    showBorder: true
                }
            }

            Text {
                anchors.centerIn: parent
                width: parent.width - 60
                horizontalAlignment: Text.AlignHCenter
                visible: page.model.length === 0
                text: page.app.historyError !== "" ? page.app.historyError : (page.app.activity.length === 0 ? i18n("Nothing recorded yet.\nDefender does not keep a local event log, so this list grows as the widget watches.") : i18n("No events match this filter."))
                color: page.t.dimmer
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            Layout.leftMargin: 17
            Layout.rightMargin: 17
            spacing: 8

            Rectangle {
                width: parent.width
                height: 1
                color: page.t.line
                Layout.alignment: Qt.AlignTop
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            Layout.leftMargin: 17
            Layout.rightMargin: 17
            Layout.bottomMargin: 8
            spacing: 8

            Text {
                text: i18np("%1 event", "%1 events", page.app.activity.length) + " · " + i18n("kept %1 days", page.app.historyDays)
                color: "#6f6f6f"
                font.pixelSize: 11
                Layout.fillWidth: true
            }

            Btn {
                t: page.t
                small: true
                ghost: true
                text: i18n("Export…")
                enabled: page.app.activity.length > 0
                onClicked: exportDialog.open()
            }
        }
    }

    FileDialog {
        id: exportDialog
        title: i18n("Export protection history")
        fileMode: FileDialog.SaveFile
        nameFilters: [i18n("CSV file (*.csv)"), i18n("JSON file (*.json)")]
        currentFile: page.app.homeDir + "/defender-activity.csv"
        onAccepted: {
            var path = selectedFile.toString();
            page.app.exportHistory(path.endsWith(".json") ? "json" : "csv", path);
        }
    }
}

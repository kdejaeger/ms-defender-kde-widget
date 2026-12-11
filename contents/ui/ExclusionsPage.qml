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
    property string kindFilter: "all"
    property bool showAdd: false
    property string addKind: "folder"
    property string addValue: ""
    property string addScope: "epp"

    property var model: []

    function buildModel() {
        if (page.app.exclusions === null) {
            page.model = [];
            return;
        }
        var wanted = ["folder", "file", "process", "extension"];
        var groups = {
            folder: [],
            file: [],
            process: [],
            extension: []
        };
        for (var i = 0; i < page.app.exclusions.length; i++) {
            var item = page.app.exclusions[i];
            if (page.kindFilter !== "all" && item.kind !== page.kindFilter)
                continue;
            if (page.searchText !== "" && item.path.toLowerCase().indexOf(page.searchText.toLowerCase()) === -1)
                continue;
            if (!groups[item.kind])
                groups[item.kind] = [];
            groups[item.kind].push(item);
        }

        var rows = [];
        var labels = {
            folder: i18n("Folders"),
            file: i18n("Files"),
            process: i18n("Processes"),
            extension: i18n("File extensions")
        };
        for (var k = 0; k < wanted.length; k++) {
            var kind = wanted[k];
            var list = groups[kind] || [];
            if (list.length === 0)
                continue;
            list.sort(function (a, b) {
                return a.path.localeCompare(b.path);
            });
            rows.push({
                header: true,
                label: labels[kind] + " (" + list.length + ")"
            });
            for (var j = 0; j < list.length; j++)
                rows.push({
                    header: false,
                    item: list[j]
                });
        }
        page.model = rows;
    }

    Component.onCompleted: {
        page.addScope = page.app.defaultScope;
        page.buildModel();
    }

    Connections {
        target: page.app
        function onExclusionsChanged() {
            page.buildModel();
        }
    }

    onKindFilterChanged: buildModel()
    onSearchTextChanged: buildModel()

    // Defender's scope values are epp (antivirus only) and global (also hides
    // the path from EDR). Nobody outside a SOC knows "epp".
    function scopeLabel(scope) {
        var parts = String(scope).split(",");
        var out = [];
        for (var i = 0; i < parts.length; i++) {
            var v = parts[i].trim();
            if (v === "epp")
                out.push(i18n("antivirus"));
            else if (v === "global")
                out.push(i18n("antivirus + EDR"));
            else if (v !== "")
                out.push(v);
        }
        return out.join(" + ");
    }

    function countOf(kind) {
        if (page.app.exclusions === null)
            return 0;
        var n = 0;
        for (var i = 0; i < page.app.exclusions.length; i++)
            if (kind === "all" || page.app.exclusions[i].kind === kind)
                n++;
        return n;
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── header ───────────────────────────────────────────────────────
        ColumnLayout {
            Layout.margins: 17
            Layout.bottomMargin: 0
            Layout.fillWidth: true
            spacing: 0

            RowLayout {
                spacing: 8

                Image {
                    source: Qt.resolvedUrl("icons/shield-off.svg")
                    sourceSize.width: 34
                    sourceSize.height: 34
                    width: 17
                    height: 17
                    opacity: 0.9
                }

                Text {
                    text: i18n("Exclusions")
                    color: page.t.text
                    font.pixelSize: page.t.fH1
                    font.weight: Font.DemiBold
                }

                Chip {
                    visible: page.app.exclusions !== null
                    t: page.t
                    text: String(page.countOf("all"))
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            Text {
                Layout.topMargin: 4
                Layout.fillWidth: true
                text: i18n("Paths Defender never scans. An exclusion can stop at antivirus and behaviour monitoring, or also hide the path from EDR.")
                color: page.t.dim
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }

            Rectangle {
                Layout.topMargin: 9
                Layout.fillWidth: true
                Layout.preferredHeight: managedNotice.implicitHeight + 16
                radius: 5
                color: page.t.warnBg
                border.width: 1
                border.color: page.t.warnBorder

                Text {
                    id: managedNotice
                    x: 9
                    y: 8
                    width: parent.width - 18
                    text: page.app.managedProfile ? i18n("A central policy file exists (mdatp_managed.json). Managed exclusions are read-only here and can only be removed in the portal.") : i18n("No central policy file on this device, so every exclusion below is local and yours to change.")
                    color: "#c4bb9a"
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                }
            }
        }

        // ── locked state ─────────────────────────────────────────────────
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 17
            visible: page.app.exclusions === null
            spacing: 8

            Item {
                Layout.fillHeight: true
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: page.app.exclusionsError !== "" ? page.app.exclusionsError : i18n("Reading the exclusion list needs administrator rights.")
                color: page.app.exclusionsError !== "" ? page.t.amber : page.t.dim
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: i18n("Defender guards the list behind root. You will be asked for your password once; the list stays in memory until Plasma restarts.")
                color: page.t.dimmer
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4

                Btn {
                    t: page.t
                    primary: true
                    text: page.app.exclusionsLoading ? i18n("Waiting for password…") : i18n("Unlock")
                    icon: "object-locked"
                    enabled: !page.app.exclusionsLoading
                    onClicked: page.app.unlockExclusions(true)
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }

        // ── list ─────────────────────────────────────────────────────────
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: page.app.exclusions !== null
            spacing: 0

            QQC2.TextField {
                id: search
                Layout.leftMargin: 17
                Layout.rightMargin: 17
                Layout.topMargin: 9
                Layout.fillWidth: true
                implicitHeight: 27
                placeholderText: i18n("Filter %1 exclusions…", page.countOf("all"))
                color: page.t.text
                font.pixelSize: 12
                            leftPadding: 12
                onTextChanged: page.searchText = text
                background: Rectangle {
                    color: "#131313"
                    border.width: 1
                    border.color: "#272727"
                    radius: 4
                }
            }

            RowLayout {
                Layout.leftMargin: 17
                Layout.rightMargin: 17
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
                            id: "folder",
                            label: i18n("Folders")
                        },
                        {
                            id: "file",
                            label: i18n("Files")
                        },
                        {
                            id: "process",
                            label: i18n("Processes")
                        },
                        {
                            id: "extension",
                            label: i18n("Extensions")
                        }
                    ]

                    Rectangle {
                        implicitHeight: 22
                        implicitWidth: chipLabel.implicitWidth + 18
                        radius: 11
                        color: page.kindFilter === modelData.id ? "#2f2f2f" : "#1b1b1b"
                        border.width: 1
                        border.color: page.kindFilter === modelData.id ? "#454545" : "#2c2c2c"

                        Text {
                            id: chipLabel
                            anchors.centerIn: parent
                            text: modelData.label + " " + page.countOf(modelData.id)
                            color: page.kindFilter === modelData.id ? "#ffffff" : "#b9b9b9"
                            font.pixelSize: 11
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.kindFilter = modelData.id
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            Text {
                Layout.leftMargin: 17
                Layout.rightMargin: 17
                Layout.topMargin: 5
                Layout.fillWidth: true
                text: i18n("antivirus: scans and behaviour monitoring skip the path, EDR still reports on it. antivirus + EDR: the sensor stops seeing the path as well, so no alerts will ever fire for it.")
                color: page.t.dimmer
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: 6
                Layout.leftMargin: 17
                Layout.rightMargin: 17
                clip: true
                rightMargin: 28
                model: page.model
                boundsBehavior: Flickable.StopAtBounds
                QQC2.ScrollBar.vertical: QQC2.ScrollBar {}

                delegate: Item {
                    id: cell
                    width: list.width - list.rightMargin
                    height: modelData.header ? 22 : 26

                    Text {
                        visible: modelData.header
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 3
                        text: modelData.header ? modelData.label.toUpperCase() : ""
                        color: "#6a6a6a"
                        font.pixelSize: 10
                        font.letterSpacing: 0.7
                    }

                    RowLayout {
                        visible: !modelData.header
                        anchors.fill: parent
                        spacing: 7

                        Text {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: modelData.header ? "" : modelData.item.path
                            color: "#dcdcdc"
                            font.pixelSize: 12
                            font.family: "monospace"
                            elide: Text.ElideMiddle
                        }

                        Chip {
                            t: page.t
                            visible: !modelData.header && modelData.item.scope !== ""
                            text: modelData.header ? "" : page.scopeLabel(modelData.item.scope)
                        }

                        // Without a central policy file every entry came from
                        // this machine, so the origin is known. With one, an
                        // entry could be either and the CLI does not say.
                        Chip {
                            t: page.t
                            visible: !modelData.header && !page.app.managedProfile
                            text: modelData.header ? "" : i18n("local")
                        }

                        Text {
                            visible: !modelData.header
                            Layout.rightMargin: 4
                            text: "✕"
                            color: "#6b6b6b"
                            font.pixelSize: 12
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.app.removeExclusion(modelData.item.kind, modelData.item.path, modelData.item.scope)
                            }
                        }
                    }

                    Rectangle {
                        visible: !modelData.header
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: page.t.lineSoft
                    }
                }

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    visible: page.model.length === 0
                    text: page.searchText !== "" ? i18n("No exclusion matches this filter.") : i18n("No exclusions. Defender scans everything.")
                    color: page.t.dimmer
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                }
            }

            // ── add form ─────────────────────────────────────────────────
            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 17
                Layout.rightMargin: 17
                Layout.topMargin: 6
                visible: page.showAdd
                height: formContent.implicitHeight + 18
                radius: 5
                color: "#151515"
                border.width: 1
                border.color: "#2a2a2a"

                ColumnLayout {
                    id: formContent
                    x: 10
                    y: 9
                    width: parent.width - 20
                    spacing: 7

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7

                        QQC2.ComboBox {
                            id: kindBox
                            leftPadding: 12
                            Layout.preferredWidth: 110
                            implicitHeight: 26
                            font.pixelSize: 12
                            textRole: "label"
                            valueRole: "id"
                            model: [
                                {
                                    id: "folder",
                                    label: i18n("Folder")
                                },
                                {
                                    id: "file",
                                    label: i18n("File")
                                },
                                {
                                    id: "process",
                                    label: i18n("Process")
                                },
                                {
                                    id: "extension",
                                    label: i18n("Extension")
                                }
                            ]
                            onActivated: page.addKind = currentValue
                        }

                        QQC2.TextField {
                            id: valueField
                            Layout.fillWidth: true
                            implicitHeight: 26
                            font.pixelSize: 12
                            color: page.t.text
                            placeholderText: page.addKind === "extension" ? i18n(".hprof") : page.addKind === "process" ? i18n("/usr/bin/java") : i18n("/home/you/.m2")
                            onTextChanged: page.addValue = text
                            background: Rectangle {
                                color: "#101010"
                                border.width: 1
                                border.color: "#2c2c2c"
                                radius: 4
                            }
                        }

                        Btn {
                            t: page.t
                            small: true
                            ghost: true
                            text: i18n("Pick…")
                            onClicked: page.addKind === "folder" ? folderDialog.open() : fileDialog.open()
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 7

                        QQC2.ComboBox {
                            id: scopeBox
                            leftPadding: 12
                            Layout.preferredWidth: 150
                            implicitHeight: 26
                            font.pixelSize: 12
                            enabled: page.addKind !== "extension"
                            textRole: "label"
                            valueRole: "id"
                            model: [
                                {
                                    id: "epp",
                                    label: i18n("Antivirus only")
                                },
                                {
                                    id: "global",
                                    label: i18n("Everything (incl. EDR)")
                                }
                            ]
                            Component.onCompleted: currentIndex = page.addScope === "global" ? 1 : 0
                            onActivated: page.addScope = currentValue
                        }

                        Text {
                            Layout.fillWidth: true
                            text: page.addScope === "global" ? i18n("Global exclusions hide the path from EDR completely.") : i18n("Antivirus and behaviour monitoring skip it; EDR still sees it.")
                            color: page.t.dimmer
                            font.pixelSize: 11
                            wrapMode: Text.Wrap
                        }

                        Btn {
                            t: page.t
                            small: true
                            primary: true
                            text: i18n("Add")
                            enabled: page.addValue.trim() !== ""
                            onClicked: {
                                page.app.addExclusion(page.addKind, page.addValue.trim(), page.addKind === "extension" ? "epp" : page.addScope);
                                page.addValue = "";
                                valueField.text = "";
                                page.showAdd = false;
                            }
                        }

                        Btn {
                            t: page.t
                            small: true
                            ghost: true
                            text: i18n("Cancel")
                            onClicked: page.showAdd = false
                        }
                    }
                }
            }

            // ── footer ───────────────────────────────────────────────────
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 17
                Layout.rightMargin: 17
                Layout.topMargin: 8
                Layout.bottomMargin: 10
                spacing: 7

                Btn {
                    t: page.t
                    small: true
                    primary: !page.showAdd
                    ghost: false
                    text: i18n("Add exclusion")
                    icon: "list-add"
                    onClicked: page.showAdd = !page.showAdd
                }

                Text {
                    Layout.fillWidth: true
                    text: i18n("%1 of %2 shown", page.model.filter(function (r) {
                        return !r.header;
                    }).length, page.countOf("all"))
                    color: "#6f6f6f"
                    font.pixelSize: 11
                }

                Btn {
                    t: page.t
                    small: true
                    ghost: true
                    text: i18n("Refresh")
                    enabled: !page.app.exclusionsLoading
                    onClicked: page.app.unlockExclusions(true)
                }
            }
        }
    }

    FolderDialog {
        id: folderDialog
        title: i18n("Exclude a folder")
        currentFolder: "file://" + page.app.homeDir
        onAccepted: {
            page.addValue = selectedFolder.toString().replace(/^file:\/\//, "");
            valueField.text = page.addValue;
            page.showAdd = true;
        }
    }

    FileDialog {
        id: fileDialog
        title: i18n("Exclude a file")
        fileMode: FileDialog.OpenFile
        currentFolder: "file://" + page.app.homeDir
        onAccepted: {
            page.addValue = selectedFile.toString().replace(/^file:\/\//, "");
            valueField.text = page.addValue;
            page.showAdd = true;
        }
    }
}

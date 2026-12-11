import QtQuick
import QtQuick.Controls as QQC2

// A small combo box for the widget's own dark look.
//
// The Plasma style paints a non-editable ComboBox's label inside its background
// item, so neither ContentItem nor Control.leftPadding can move it. Rather than
// fight that, this control draws its own row and menu.
Rectangle {
    id: control

    property var model: []
    property string textRole: ""
    property string valueRole: ""
    property int currentIndex: 0
    property int popupMaxHeight: 260

    readonly property int count: model ? (model.length !== undefined ? model.length : 0) : 0

    function entryAt(index) {
        if (!control.model || index < 0 || index >= control.count) return null
        return control.model[index]
    }

    function labelAt(index) {
        var entry = control.entryAt(index)
        if (entry === null) return ""
        if (control.textRole !== "" && typeof entry === "object") return String(entry[control.textRole])
        return String(entry)
    }

    function valueAt(index) {
        var entry = control.entryAt(index)
        if (entry === null) return undefined
        if (control.valueRole !== "" && typeof entry === "object") return entry[control.valueRole]
        return index
    }

    readonly property string currentText: control.labelAt(control.currentIndex)
    readonly property var currentValue: control.valueAt(control.currentIndex)

    signal activated(int index)

    implicitHeight: 28
    implicitWidth: 150
    radius: 4
    color: "#131313"
    border.width: 1
    border.color: menu.opened ? "#4cc2ff" : "#2c2c2c"

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 11
        anchors.right: arrow.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: control.currentText
        color: control.enabled ? "#ffffff" : "#8a8a8a"
        font.pixelSize: 12
        elide: Text.ElideRight
    }

    Text {
        id: arrow
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        text: "▾"
        color: "#cfcfcf"
        font.pixelSize: 11
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        enabled: control.enabled
        onClicked: menu.opened ? menu.close() : menu.open()
    }

    QQC2.Popup {
        id: menu
        parent: control
        y: control.height + 2
        width: Math.max(control.width, 140)
        padding: 0
        modal: false
        closePolicy: QQC2.Popup.CloseOnEscape | QQC2.Popup.CloseOnPressOutside

        background: Rectangle {
            color: "#1b1b1b"
            border.width: 1
            border.color: "#3a3a3a"
            radius: 4
        }

        contentItem: ListView {
            implicitHeight: Math.min(menuContent.contentHeight, control.popupMaxHeight)
            model: control.model
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            currentIndex: control.currentIndex
            QQC2.ScrollBar.vertical: QQC2.ScrollBar { }

            delegate: Rectangle {
                required property int index
                width: menu.width
                height: 26
                color: index === control.currentIndex ? "#2f2f2f"
                     : (rowHover.hovered ? "#262626" : "transparent")

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 11
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: control.labelAt(index)
                    color: "#ffffff"
                    font.pixelSize: 12
                    elide: Text.ElideRight
                }

                HoverHandler { id: rowHover }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        control.currentIndex = index
                        control.activated(index)
                        menu.close()
                    }
                }
            }

            Item {
                id: menuContent
                visible: false
                implicitHeight: control.count * 26
            }
        }
    }
}

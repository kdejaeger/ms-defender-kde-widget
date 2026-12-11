import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: nav

    property QtObject t
    property string label: ""
    property string icon: ""
    property bool active: false
    property int count: 0

    signal clicked()

    height: 32
    radius: 5
    color: nav.active ? (t ? t.selected : "#262626")
                      : (hover.hovered ? (t ? t.hover : "#1c1c1c") : "transparent")

    // Fluent's selected-item indicator.
    Rectangle {
        visible: nav.active
        width: 2.5
        height: nav.height - 16
        radius: 2
        color: "#ffffff"
        anchors.left: parent.left
        anchors.leftMargin: -7
        anchors.verticalCenter: parent.verticalCenter
    }

    Kirigami.Icon {
        id: navIcon
        source: nav.icon
        implicitWidth: 15
        implicitHeight: 15
        opacity: nav.active ? 1 : 0.85
        x: 8
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        anchors.left: navIcon.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: nav.label
        elide: Text.ElideRight
        color: "#c6c6c6"
        font.pixelSize: 12
        font.weight: nav.active ? Font.Medium : Font.Normal
        opacity: nav.active ? 1 : 0.95
    }

    // Count badge rides on the icon so the label keeps the full row width.
    Rectangle {
        id: badgeRect
        visible: nav.count > 0
        width: Math.max(14, badgeText.implicitWidth + 8)
        height: 14
        radius: 7
        color: "#c92a2a"
        border.width: 1.5
        border.color: t ? t.rail : "#0d0d0d"
        anchors.left: navIcon.right
        anchors.leftMargin: -7
        anchors.top: navIcon.top
        anchors.topMargin: -5
        z: 2

        Text {
            id: badgeText
            anchors.centerIn: parent
            text: nav.count > 99 ? "99+" : nav.count
            color: "#ffffff"
            font.pixelSize: 9
            font.weight: Font.Bold
        }
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: nav.clicked()
    }
}

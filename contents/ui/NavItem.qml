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
        anchors.leftMargin: 7
        anchors.right: badgeRect.visible ? badgeRect.left : parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: nav.label
        elide: Text.ElideRight
        color: "#c6c6c6"
        font.pixelSize: 13
        font.weight: nav.active ? Font.Medium : Font.Normal
        opacity: nav.active ? 1 : 0.95
    }

    Rectangle {
        id: badgeRect
        visible: nav.count > 0
        width: badgeText.implicitWidth + 10
        height: 16
        radius: 8
        color: "#33201f"
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter

        Text {
            id: badgeText
            anchors.centerIn: parent
            text: nav.count
            color: t ? t.red : "#ff8a8a"
            font.pixelSize: 11
            font.weight: Font.DemiBold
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

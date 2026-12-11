import QtQuick

// The Windows Security "Security at a glance" tile: icon, label, one state
// line in the status colour, and a muted detail line.
Rectangle {
    id: tile

    property QtObject t
    property string iconSource: ""
    property string label: ""
    property string stateText: ""
    property color stateColor: t ? t.green : "#6ccb5f"
    property string detail: ""
    property string trailing: ""

    implicitHeight: content.implicitHeight + 18
    radius: 6
    color: t ? t.card : "#101010"
    border.width: 1
    border.color: t ? "#262626" : "#262626"

    Column {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 4

        Item {
            width: content.width
            height: Math.max(16, labelText.implicitHeight)

            Image {
                id: tileIcon
                source: tile.iconSource
                sourceSize.width: 32
                sourceSize.height: 32
                width: 16
                height: 16
                anchors.top: parent.top
            }

            Text {
                id: labelText
                anchors.left: tileIcon.right
                anchors.leftMargin: 7
                anchors.right: parent.right
                anchors.verticalCenter: tileIcon.verticalCenter
                text: tile.label
                color: t ? t.text : "#ffffff"
                font.pixelSize: 12
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
            }
        }

        Text {
            text: tile.stateText
            color: tile.stateColor
            font.pixelSize: 11
            font.weight: Font.Medium
        }

        Text {
            visible: tile.detail !== ""
            text: tile.detail
            color: t ? t.dimmer : "#767676"
            font.pixelSize: 11
            lineHeight: 1.15
            width: content.width
            wrapMode: Text.Wrap
        }
    }
}

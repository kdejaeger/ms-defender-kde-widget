import QtQuick
import QtQuick.Controls as QQC2

Rectangle {
    id: chip

    property QtObject t
    property string text: ""
    property color fg: t ? t.dim : "#bdbdbd"
    property color fill: "#232323"

    implicitWidth: label.implicitWidth + 14
    implicitHeight: 18
    radius: 9
    color: chip.fill

    Text {
        id: label
        anchors.centerIn: parent
        text: chip.text
        color: chip.fg
        font.pixelSize: 11
        font.weight: Font.Medium
    }
}

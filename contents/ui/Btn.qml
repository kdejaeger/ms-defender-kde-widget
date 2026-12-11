import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: btn

    property QtObject t
    property string text: ""
    property string icon: ""
    property bool primary: false
    property bool danger: false
    property bool ghost: false
    property bool small: false
    property bool enabled: true

    signal clicked()

    readonly property color fg: {
        if (!enabled) return t ? t.dimmer : "#767676"
        if (danger) return "#ffb3b3"
        if (ghost) return t ? "#cfcfcf" : "#cfcfcf"
        return t ? t.text : "#ffffff"
    }

    implicitHeight: small ? 22 : 27
    implicitWidth: row.implicitWidth + (small ? 16 : 24)
    radius: small ? 3 : 4
    opacity: enabled ? 1 : 0.55
    color: {
        if (primary) return t ? t.accent : "#0f6cbd"
        if (danger) return t ? t.dangerBg : "#3a1c1c"
        if (ghost) return "transparent"
        return t ? t.btnBg : "#2c2c2c"
    }
    border.width: primary ? 0 : 1
    border.color: danger ? (t ? t.dangerBorder : "#562525")
                 : ghost ? "#333333"
                 : (t ? t.btnBorder : "#3a3a3a")

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Kirigami.Icon {
            visible: btn.icon !== ""
            source: btn.icon
            implicitWidth: btn.small ? 11 : 12
            implicitHeight: btn.small ? 11 : 12
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: btn.text
            color: btn.fg
            font.pixelSize: btn.small ? 10.5 : 11.5
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: btn.enabled
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true
        onClicked: btn.clicked()
    }
}

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Section heading with the icon and the optional trailing link Windows
// Security puts next to each block.
RowLayout {
    id: title

    property QtObject t
    property string text: ""
    property string icon: ""
    property string linkText: ""
    signal linkActivated()

    spacing: 6

    Kirigami.Icon {
        visible: title.icon !== ""
        source: title.icon
        implicitWidth: 13
        implicitHeight: 13
        opacity: 0.7
    }

    Text {
        text: title.text
        color: title.t ? "#e6e6e6" : "#e6e6e6"
        font.pixelSize: 12
        font.weight: Font.DemiBold
        Layout.fillWidth: true
    }

    Text {
        visible: title.linkText !== ""
        text: title.linkText
        color: title.t ? title.t.link : "#4cc2ff"
        font.pixelSize: 12
        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: title.linkActivated()
        }
    }
}

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// One line in the activity list: status icon, what happened, the details, and
// the time on the right.
Item {
    id: row

    property QtObject t
    property string icon: "dialog-information"
    property color iconColor: "transparent"
    property string title: ""
    property string detail: ""
    property string time: ""
    property bool clickable: false
    property bool showBorder: true

    signal clicked()

    implicitHeight: Math.max(34, content.implicitHeight + 12)

    Kirigami.Icon {
        id: rowIcon
        source: row.icon
        implicitWidth: 14
        implicitHeight: 14
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.topMargin: 3
    }

    ColumnLayout {
        id: content
        anchors.left: rowIcon.right
        anchors.leftMargin: 9
        anchors.right: timeLabel.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            Layout.fillWidth: true
            text: row.title
            color: "#ececec"
            font.pixelSize: 12
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            visible: row.detail !== ""
            text: row.detail
            color: "#858585"
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }

    Text {
        id: timeLabel
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 4
        text: row.time
        color: "#6f6f6f"
        font.pixelSize: 11
    }

    Rectangle {
        visible: row.showBorder
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: row.t ? row.t.lineSoft : "#171717"
    }

    MouseArea {
        anchors.fill: parent
        enabled: row.clickable
        cursorShape: row.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: row.clicked()
    }
}

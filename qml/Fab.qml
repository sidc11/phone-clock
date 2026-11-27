import QtQuick
import QtQuick.Controls

// Material 3 large floating action button.
AbstractButton {
    id: fab

    property string iconName: "add"
    property string label            // set for an "extended" FAB with text
    property bool large: true
    property color fill: Theme.primaryContainer
    property color ink: Theme.onPrimaryContainer

    implicitWidth: label !== "" ? labelRow.implicitWidth + 48 : large ? 96 : 56
    implicitHeight: label !== "" ? 72 : large ? 96 : 56
    scale: pressed ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: 120 } }

    background: Rectangle {
        radius: fab.large ? 28 : 16
        color: fab.fill
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: fab.ink
            opacity: fab.pressed ? 0.12 : 0
        }
    }
    contentItem: Item {
        Row {
            id: labelRow
            anchors.centerIn: parent
            spacing: 12
            Icon {
                name: fab.iconName
                color: fab.ink
                size: fab.label !== "" ? 30 : fab.large ? 36 : 24
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                visible: fab.label !== ""
                text: fab.label
                color: fab.ink
                font.family: Theme.font
                font.pixelSize: Theme.fs(22)
                font.weight: Font.Medium
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}

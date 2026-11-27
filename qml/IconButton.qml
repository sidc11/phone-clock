import QtQuick
import QtQuick.Controls

AbstractButton {
    id: button

    property string iconName
    property color iconColor: Theme.textDim
    property real iconSize: 24

    implicitWidth: 48
    implicitHeight: 48

    background: Rectangle {
        radius: width / 2
        color: button.pressed ? Theme.alpha(Theme.text, 0.12) : "transparent"
    }
    contentItem: Item {
        Icon {
            anchors.centerIn: parent
            name: button.iconName
            color: button.iconColor
            size: button.iconSize
        }
    }
}

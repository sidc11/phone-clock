import QtQuick
import QtQuick.Controls

BaseDialog {
    id: dialog

    width: 320

    component Tile: AbstractButton {
        id: tile
        property string iconName
        property color fill
        property color ink
        width: 128
        height: 128
        background: Rectangle {
            radius: 28
            color: tile.fill
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: tile.ink
                opacity: tile.pressed ? 0.12 : 0
            }
        }
        contentItem: Item {
            Column {
                anchors.centerIn: parent
                spacing: 10
                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: tile.iconName
                    size: 36
                    color: tile.ink
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: tile.text
                    color: tile.ink
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(20)
                    font.weight: Font.Medium
                }
            }
        }
    }

    contentItem: Column {
        spacing: 16

        Text {
            text: "Power"
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(28)
        }
        Text {
            width: parent.width
            text: "Alarms will not ring while the phone is off."
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fs(18)
            wrapMode: Text.WordWrap
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 16
            Tile {
                text: "Power off"
                iconName: "power"
                fill: Theme.error
                ink: Theme.onError
                onClicked: Hw.powerOff()
            }
            Tile {
                text: "Restart"
                iconName: "restart"
                fill: Theme.primaryContainer
                ink: Theme.onPrimaryContainer
                onClicked: Hw.reboot()
            }
        }
        PillButton {
            anchors.right: parent.right
            kind: "text"
            text: "Cancel"
            onClicked: dialog.close()
        }
    }
}

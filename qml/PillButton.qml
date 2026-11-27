import QtQuick
import QtQuick.Controls

// Material 3 button: kind = "filled" | "tonal" | "neutral" | "text" | "danger"
AbstractButton {
    id: button

    property string kind: "filled"
    property string iconName
    property real fontSize: Theme.fs(20)

    readonly property color fill: kind === "filled" ? Theme.primary
                                : kind === "tonal" ? Theme.primaryContainer
                                : kind === "danger" ? Theme.error
                                : kind === "neutral" ? Theme.surfaceHigh : "transparent"
    readonly property color ink: kind === "filled" ? Theme.onPrimary
                               : kind === "tonal" ? Theme.onPrimaryContainer
                               : kind === "danger" ? Theme.onError
                               : kind === "neutral" ? Theme.text : Theme.primary

    implicitHeight: 56
    implicitWidth: Math.max(64, row.implicitWidth + (kind === "text" ? 24 : 48))
    opacity: enabled ? 1 : 0.38

    background: Rectangle {
        radius: height / 2
        color: button.fill
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: button.ink
            opacity: button.pressed ? 0.12 : 0
        }
    }
    contentItem: Item {
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Icon {
                visible: button.iconName !== ""
                name: button.iconName
                color: button.ink
                size: 24
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: button.text
                color: button.ink
                font.family: Theme.font
                font.pixelSize: button.fontSize
                font.weight: Font.Medium
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}

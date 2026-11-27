import QtQuick
import QtQuick.Controls
import "Fmt.js" as Fmt

// Full-screen alarm alert with two very large buttons.
Popup {
    id: screen

    parent: Overlay.overlay
    x: 0
    y: 0
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    padding: 0
    modal: true
    dim: false
    closePolicy: Popup.NoAutoClose

    readonly property var t: Fmt.parts(Tick.now.getHours(), Tick.now.getMinutes(), AppSettings.values.time_format)

    background: Rectangle { color: Theme.bg }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 250 } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 200 } }

    component RoundAction: AbstractButton {
        id: action
        property string iconName
        property color fill
        property color ink
        property bool pulse: false
        width: 150
        height: 200
        contentItem: Item {
            Rectangle {     // pulsing halo
                visible: action.pulse
                anchors.centerIn: circle
                width: circle.width
                height: width
                radius: width / 2
                color: action.fill
                SequentialAnimation on scale {
                    running: action.pulse && screen.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: 1; to: 1.3; duration: 1100; easing.type: Easing.OutCubic }
                    PauseAnimation { duration: 300 }
                }
                SequentialAnimation on opacity {
                    running: action.pulse && screen.visible
                    loops: Animation.Infinite
                    NumberAnimation { from: 0.5; to: 0; duration: 1100; easing.type: Easing.OutCubic }
                    PauseAnimation { duration: 300 }
                }
            }
            Rectangle {
                id: circle
                width: 136
                height: 136
                radius: 68
                anchors.horizontalCenter: parent.horizontalCenter
                color: action.fill
                scale: action.pressed ? 0.94 : 1
                Behavior on scale { NumberAnimation { duration: 100 } }
                Icon {
                    anchors.centerIn: parent
                    name: action.iconName
                    size: 52
                    color: action.ink
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: circle.bottom
                anchors.topMargin: 14
                text: action.text
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(28)
                font.weight: Font.Medium
            }
        }
    }

    contentItem: Item {
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.1
            spacing: 6

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "alarm"
                size: 48
                color: Theme.primary
                SequentialAnimation on rotation {
                    running: screen.visible
                    loops: Animation.Infinite
                    NumberAnimation { to: 14; duration: 90 }
                    NumberAnimation { to: -14; duration: 180 }
                    NumberAnimation { to: 0; duration: 90 }
                    PauseAnimation { duration: 900 }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Ringer.label !== "" ? Ringer.label : "Alarm"
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fs(30)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: screen.t.main
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Math.min(140, screen.width * 0.34)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (screen.t.suffix ? screen.t.suffix + "  ·  " : "")
                      + Tick.now.toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM")
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fs(24)
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: parent.height * 0.1
            spacing: 40
            RoundAction {
                text: "Snooze"
                iconName: "snooze"
                fill: Theme.surfaceHighest
                ink: Theme.text
                onClicked: Ringer.snooze()
            }
            RoundAction {
                text: "Stop"
                iconName: "close"
                fill: Theme.primary
                ink: Theme.onPrimary
                pulse: true
                onClicked: Ringer.dismiss()
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24
            text: "Any button = snooze " + AppSettings.values.snooze_minutes + " min"
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fs(18)
        }
    }
}

import QtQuick
import QtQuick.Controls
import "Fmt.js" as Fmt

// Material 3 dial time picker: pick the hour on the dial, then the minute.
BaseDialog {
    id: dialog

    property string title: "Select time"
    property int hour: 7
    property int minute: 0
    property bool minuteMode: false
    readonly property bool is12: AppSettings.values.time_format === "12h"

    signal picked(int hour, int minute)

    function openWith(h, m) {
        hour = h
        minute = m
        minuteMode = false
        open()
    }

    width: Math.min(parent ? parent.width - 24 : 360, 360)

    component TimeBox: AbstractButton {
        id: box
        property bool active
        implicitWidth: 100
        implicitHeight: 84
        background: Rectangle {
            radius: 8
            color: box.active ? Theme.primaryContainer : Theme.surfaceHighest
        }
        contentItem: Text {
            text: box.text
            color: box.active ? Theme.onPrimaryContainer : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(56)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    component AmPm: AbstractButton {
        id: half
        property bool active
        implicitWidth: 60
        implicitHeight: 42
        background: Rectangle {
            color: half.active ? Theme.primaryContainer : "transparent"
            border.color: Theme.outline
            border.width: 1
            radius: 8
        }
        contentItem: Text {
            text: half.text
            color: half.active ? Theme.onPrimaryContainer : Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fs(20)
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    contentItem: Column {
        spacing: 20

        Text {
            text: dialog.title
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fs(18)
            font.weight: Font.Medium
        }

        Row {
            spacing: 6
            anchors.horizontalCenter: parent.horizontalCenter
            TimeBox {
                text: dialog.is12 ? ((dialog.hour % 12) || 12) : Fmt.pad(dialog.hour)
                active: !dialog.minuteMode
                onClicked: dialog.minuteMode = false
            }
            Text {
                text: ":"
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(56)
                height: 84
                verticalAlignment: Text.AlignVCenter
            }
            TimeBox {
                text: Fmt.pad(dialog.minute)
                active: dialog.minuteMode
                onClicked: dialog.minuteMode = true
            }
            Column {
                visible: dialog.is12
                spacing: 0
                leftPadding: 6
                AmPm {
                    text: "AM"
                    active: dialog.hour < 12
                    onClicked: if (dialog.hour >= 12) dialog.hour -= 12
                }
                AmPm {
                    text: "PM"
                    active: dialog.hour >= 12
                    onClicked: if (dialog.hour < 12) dialog.hour += 12
                }
            }
        }

        Item {
            id: dial
            width: 272
            height: 272
            anchors.horizontalCenter: parent.horizontalCenter

            readonly property real c: width / 2
            readonly property real outerR: 110
            readonly property real innerR: 70
            readonly property bool inner: !dialog.minuteMode && !dialog.is12
                                          && (dialog.hour === 0 || dialog.hour > 12)
            readonly property real angle: dialog.minuteMode ? dialog.minute * 6 : (dialog.hour % 12) * 30
            readonly property real r: inner ? innerR : outerR

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Theme.surfaceHighest
            }
            Rectangle {          // hand
                width: 2
                height: dial.r
                x: dial.c - 1
                y: dial.c - dial.r
                color: Theme.primary
                transformOrigin: Item.Bottom
                rotation: dial.angle
                antialiasing: true
            }
            Rectangle {          // selector
                width: 48
                height: 48
                radius: 24
                color: Theme.primary
                x: dial.c + dial.r * Math.sin(dial.angle * Math.PI / 180) - 24
                y: dial.c - dial.r * Math.cos(dial.angle * Math.PI / 180) - 24
            }
            Rectangle {
                width: 8
                height: 8
                radius: 4
                color: Theme.primary
                x: dial.c - 4
                y: dial.c - 4
            }
            Repeater {           // outer ring: 12, 1 ... 11 or minutes
                model: 12
                delegate: Text {
                    required property int index
                    readonly property bool sel: dialog.minuteMode
                        ? dialog.minute === index * 5
                        : !dial.inner && (dialog.hour % 12) === index
                    text: dialog.minuteMode ? Fmt.pad(index * 5) : (index === 0 ? "12" : index)
                    color: sel ? Theme.onPrimary : Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(20)
                    x: dial.c + dial.outerR * Math.sin(index * Math.PI / 6) - width / 2
                    y: dial.c - dial.outerR * Math.cos(index * Math.PI / 6) - height / 2
                }
            }
            Repeater {           // inner ring for 24-hour: 00, 13 ... 23
                model: dialog.minuteMode || dialog.is12 ? 0 : 12
                delegate: Text {
                    required property int index
                    readonly property int value: index === 0 ? 0 : index + 12
                    text: index === 0 ? "00" : value
                    color: dial.inner && dialog.hour === value ? Theme.onPrimary : Theme.textDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(18)
                    x: dial.c + dial.innerR * Math.sin(index * Math.PI / 6) - width / 2
                    y: dial.c - dial.innerR * Math.cos(index * Math.PI / 6) - height / 2
                }
            }
            MouseArea {
                anchors.fill: parent
                preventStealing: true

                function pick(mx, my) {
                    const dx = mx - dial.c, dy = dial.c - my
                    let a = Math.atan2(dx, dy) * 180 / Math.PI
                    if (a < 0) a += 360
                    if (dialog.minuteMode) {
                        dialog.minute = Math.round(a / 6) % 60
                        return
                    }
                    const idx = Math.round(a / 30) % 12
                    if (dialog.is12) {
                        dialog.hour = idx + (dialog.hour >= 12 ? 12 : 0)
                    } else {
                        const innerRing = Math.sqrt(dx * dx + dy * dy) < (dial.outerR + dial.innerR) / 2
                        dialog.hour = innerRing ? (idx === 0 ? 0 : idx + 12) : (idx === 0 ? 12 : idx)
                    }
                }
                onPressed: (mouse) => pick(mouse.x, mouse.y)
                onPositionChanged: (mouse) => pick(mouse.x, mouse.y)
                onReleased: if (!dialog.minuteMode) dialog.minuteMode = true
            }
        }

        Row {
            anchors.right: parent.right
            spacing: 8
            PillButton {
                kind: "text"
                text: "Cancel"
                onClicked: dialog.close()
            }
            PillButton {
                kind: "text"
                text: "OK"
                onClicked: {
                    dialog.picked(dialog.hour, dialog.minute)
                    dialog.close()
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import "Fmt.js" as Fmt

Rectangle {
    id: card

    required property string alarmId
    required property int hour
    required property int minute
    required property var days
    required property bool isOn
    required property string label
    required property string sound
    required property bool vibrate

    property bool expanded: false
    signal toggleExpand()
    signal editTime()
    signal editLabel()
    signal editSound()
    signal switched(bool on)

    readonly property var t: Fmt.parts(hour, minute, AppSettings.values.time_format)

    radius: 28
    color: expanded ? Theme.surfaceHigh : Theme.surface
    implicitHeight: content.implicitHeight + 32
    clip: true
    Behavior on implicitHeight { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 150 } }

    MouseArea {
        anchors.fill: parent
        onClicked: card.toggleExpand()
    }

    component OptionRow: AbstractButton {
        id: opt
        property string iconName
        property bool hasCheck: false
        property bool isChecked: false
        width: parent ? parent.width : 0
        height: 58
        background: Rectangle {
            radius: 12
            color: opt.pressed ? Theme.alpha(Theme.text, 0.08) : "transparent"
        }
        contentItem: Item {
            Icon {
                id: optIcon
                name: opt.iconName
                color: Theme.textDim
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: opt.text
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(20)
                anchors.left: optIcon.right
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
            }
            Rectangle {   // checkbox
                visible: opt.hasCheck
                width: 24
                height: 24
                radius: 4
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                color: opt.isChecked ? Theme.primary : "transparent"
                border.width: opt.isChecked ? 0 : 2
                border.color: Theme.textDim
                Icon {
                    anchors.centerIn: parent
                    visible: opt.isChecked
                    name: "check"
                    size: 16
                    color: Theme.onPrimary
                }
            }
        }
    }

    Column {
        id: content
        x: 20
        y: 16
        width: card.width - 40
        spacing: 4

        Text {
            visible: card.label !== ""
            text: card.label
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fs(18)
        }

        Item {
            width: parent.width
            height: 80
            AbstractButton {
                id: timeButton
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: timeRow.implicitWidth
                implicitHeight: 80
                onClicked: card.editTime()
                contentItem: Row {
                    id: timeRow
                    spacing: 6
                    Text {
                        text: card.t.main
                        color: card.isOn ? Theme.text : Theme.textDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(64)
                        font.weight: card.isOn ? Font.Normal : Font.Light
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        visible: card.t.suffix !== ""
                        text: card.t.suffix
                        color: Theme.textDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(26)
                        anchors.baseline: parent.children[0].baseline
                    }
                }
            }
            Switch {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: card.isOn
                onToggled: {
                    card.switched(checked)
                    checked = Qt.binding(() => card.isOn)
                }
            }
        }

        Item {
            width: parent.width
            height: 48
            Text {
                text: Fmt.summary(card.hour, card.minute, card.days, card.isOn, Tick.now)
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fs(18)
                anchors.verticalCenter: parent.verticalCenter
            }
            IconButton {
                anchors.right: parent.right
                anchors.rightMargin: -8
                anchors.verticalCenter: parent.verticalCenter
                iconName: card.expanded ? "collapse" : "expand"
                onClicked: card.toggleExpand()
            }
        }

        Column {
            visible: card.expanded
            width: parent.width
            spacing: 4

            Row {   // repeat days
                spacing: (parent.width - 7 * 44) / 6
                bottomPadding: 8
                Repeater {
                    model: 7
                    delegate: AbstractButton {
                        id: chip
                        required property int index
                        readonly property bool on: Fmt.list(card.days).indexOf(index) >= 0
                        width: 44
                        height: 44
                        onClicked: {
                            const set = Fmt.list(card.days)
                            const at = set.indexOf(index)
                            if (at >= 0) set.splice(at, 1)
                            else set.push(index)
                            Alarms.setField(card.alarmId, "days", set)
                        }
                        background: Rectangle {
                            radius: 22
                            color: chip.on ? Theme.primary : "transparent"
                            border.width: chip.on ? 0 : 1
                            border.color: Theme.outline
                        }
                        contentItem: Text {
                            text: Fmt.DAY_LETTER[chip.index]
                            color: chip.on ? Theme.onPrimary : Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fs(18)
                            font.weight: Font.Medium
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }
            }

            OptionRow {
                iconName: "label"
                text: card.label !== "" ? card.label : "Add label"
                onClicked: card.editLabel()
            }
            OptionRow {
                iconName: "music"
                text: Ringer.soundName(card.sound)
                onClicked: card.editSound()
            }
            OptionRow {
                iconName: "vibrate"
                text: "Vibrate"
                hasCheck: true
                isChecked: card.vibrate
                onClicked: Alarms.setField(card.alarmId, "vibrate", !card.vibrate)
            }
            OptionRow {
                iconName: "trash"
                text: "Delete"
                onClicked: Alarms.remove(card.alarmId)
            }
        }
    }
}

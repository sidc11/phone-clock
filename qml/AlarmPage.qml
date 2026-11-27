import QtQuick
import QtQuick.Controls
import "Fmt.js" as Fmt

Item {
    id: page

    property string expandedId: ""
    property string editId: ""
    signal openSettings()
    signal toast(string message)

    readonly property var labels: ["Wake up", "Work", "School", "Gym", "Medicine", "Meeting", "Nap", "Prayer"]

    function announce(hour, minute, days) {
        const next = Fmt.nextTime(hour, minute, days, new Date())
        if (next)
            page.toast("Alarm set for " + Fmt.until(next - new Date()) + " from now")
    }

    function closeDialogs() {
        picker.close()
        labelDialog.close()
        soundDialog.close()
    }

    function addAlarm() {
        editId = ""
        picker.title = "New alarm"
        const now = new Date()
        picker.openWith(now.getHours(), now.getMinutes())
    }

    PageHeader {
        id: header
        width: parent.width
        title: "Alarm"
        onMenu: page.openSettings()
    }

    ListView {
        id: list
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        spacing: 12
        clip: true
        bottomMargin: 110
        model: Alarms
        delegate: AlarmCard {
            width: list.width
            expanded: page.expandedId === alarmId
            onToggleExpand: page.expandedId = expanded ? "" : alarmId
            onEditTime: {
                page.editId = alarmId
                picker.title = "Edit alarm"
                picker.openWith(hour, minute)
            }
            onEditLabel: {
                page.editId = alarmId
                labelDialog.show("Label",
                    [{ value: "", text: "No label" }].concat(page.labels.map(l => ({ value: l, text: l }))),
                    label)
            }
            onEditSound: {
                page.editId = alarmId
                soundDialog.show("Alarm sound",
                    [{ value: "", text: "Default (" + Ringer.soundName("") + ")" }].concat(Ringer.sounds),
                    sound)
            }
            onSwitched: (on) => {
                Alarms.setField(alarmId, "enabled", on)
                if (on) page.announce(hour, minute, days)
            }
        }
    }

    Column {
        visible: Alarms.count === 0
        anchors.centerIn: parent
        spacing: 16
        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "alarm"
            size: 64
            color: Theme.outline
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "No alarms"
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fs(22)
        }
    }

    Fab {
        iconName: "add"
        label: "Add alarm"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        onClicked: page.addAlarm()
    }

    TimePickerDialog {
        id: picker
        onPicked: (h, m) => {
            if (page.editId === "") {
                const id = Alarms.add(h, m)
                page.expandedId = id
                page.announce(h, m, [])
            } else {
                Alarms.setField(page.editId, "hour", h)
                Alarms.setField(page.editId, "minute", m)
                Alarms.setField(page.editId, "enabled", true)
            }
        }
    }

    ChoiceDialog {
        id: labelDialog
        onChosen: (value) => Alarms.setField(page.editId, "label", value)
    }

    ChoiceDialog {
        id: soundDialog
        confirm: true
        onHighlighted: (value) => Ringer.preview(value === "" ? AppSettings.values.default_sound : value)
        onChosen: (value) => Alarms.setField(page.editId, "sound", value)
        onClosed: Ringer.stopPreview()
    }
}

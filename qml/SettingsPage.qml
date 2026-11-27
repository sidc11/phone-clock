import QtQuick
import QtQuick.Controls
import "Fmt.js" as Fmt

Rectangle {
    id: page

    signal back()
    signal power()

    readonly property var s: AppSettings.values
    color: Theme.bg

    // Text shown for the current value of a choice setting.
    function label(options, value) {
        for (const o of options)
            if (o.value === value) return o.text
        return String(value)
    }
    function choose(key, title, options) {
        choice.key = key
        choice.show(title, options, s[key])
    }
    function closeDialogs() {
        choice.close()
        datePicker.close()
        timePicker.close()
    }
    function mins(list) { return list.map(v => ({ value: v, text: v + " minutes" })) }
    function pct(list) { return list.map(v => ({ value: v, text: v + "%" })) }

    readonly property var styles: [{ value: "digital", text: "Digital" }, { value: "analog", text: "Analog" }]
    readonly property var formats: [{ value: "12h", text: "12-hour (1:30 PM)" }, { value: "24h", text: "24-hour (13:30)" }]
    readonly property var themes: [{ value: "dark", text: "Dark" }, { value: "light", text: "Light" },
                                   { value: "auto", text: "Auto (dark at night)" }]
    readonly property var accents: [
        { value: "blue", text: "Blue", swatch: "#a8c7fa" }, { value: "orange", text: "Orange", swatch: "#ffb68b" },
        { value: "green", text: "Green", swatch: "#8fd88a" }, { value: "purple", text: "Purple", swatch: "#d0bcff" },
        { value: "pink", text: "Pink", swatch: "#ffb0cb" }]
    readonly property var textSizes: [{ value: "normal", text: "Normal" }, { value: "large", text: "Large" },
                                      { value: "huge", text: "Very large" }]
    readonly property var gradual: [{ value: 0, text: "Off" }, { value: 15, text: "Over 15 seconds" },
                                    { value: 30, text: "Over 30 seconds" }, { value: 60, text: "Over 1 minute" }]
    readonly property var saver: [{ value: 0, text: "Never" }, { value: 15, text: "After 15 seconds" },
                                  { value: 30, text: "After 30 seconds" }, { value: 60, text: "After 1 minute" },
                                  { value: 120, text: "After 2 minutes" }, { value: 300, text: "After 5 minutes" }]
    readonly property var nightHours: ["21-6", "22-6", "22-7", "23-7", "0-8"].map(v => {
        const p = v.split("-").map(Number)
        return { value: v, text: Fmt.pad(p[0]) + ":00 – " + Fmt.pad(p[1]) + ":00" }
    })

    component Section: Text {
        width: parent ? parent.width : 0
        leftPadding: 24
        topPadding: 20
        bottomPadding: 4
        color: Theme.primary
        font.family: Theme.font
        font.pixelSize: Theme.fs(18)
        font.weight: Font.Medium
    }

    Item {
        id: header
        width: parent.width
        height: 64
        IconButton {
            id: backButton
            iconName: "back"
            iconColor: Theme.text
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            onClicked: page.back()
        }
        Text {
            text: "Settings"
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(26)
            anchors.left: backButton.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Flickable {
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        contentHeight: list.height + 24
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: list
            width: parent.width

            Section { text: "Clock" }
            SettingItem {
                title: "Style"
                subtitle: page.label(page.styles, page.s.clock_style)
                onClicked: page.choose("clock_style", "Style", page.styles)
            }
            SettingItem {
                title: "Time format"
                subtitle: page.label(page.formats, page.s.time_format)
                onClicked: page.choose("time_format", "Time format", page.formats)
            }
            SettingItem {
                title: "Show seconds"
                hasSwitch: true
                isOn: page.s.show_seconds
                onSwitched: (on) => AppSettings.set("show_seconds", on)
            }

            Section { text: "Appearance" }
            SettingItem {
                title: "Text size"
                subtitle: page.label(page.textSizes, page.s.text_size)
                onClicked: page.choose("text_size", "Text size", page.textSizes)
            }
            SettingItem {
                title: "Theme"
                subtitle: page.label(page.themes, page.s.theme)
                onClicked: page.choose("theme", "Theme", page.themes)
            }
            SettingItem {
                title: "Accent colour"
                subtitle: page.label(page.accents, page.s.accent)
                onClicked: page.choose("accent", "Accent colour", page.accents)
            }

            Section { text: "Alarms" }
            SettingItem {
                title: "Alarm volume"
                subtitle: page.s.alarm_volume + "%"
                hasSlider: true
                sliderFrom: 10
                sliderValue: page.s.alarm_volume
                onSliderReleased: (v) => AppSettings.set("alarm_volume", Math.round(v))
            }
            SettingItem {
                title: "Gradually increase volume"
                subtitle: page.label(page.gradual, page.s.gradual_volume)
                onClicked: page.choose("gradual_volume", "Gradually increase volume", page.gradual)
            }
            SettingItem {
                title: "Default alarm sound"
                subtitle: Ringer.soundName(page.s.default_sound)
                onClicked: {
                    choice.key = "default_sound"
                    choice.confirm = true
                    choice.show("Default alarm sound", Ringer.sounds, page.s.default_sound)
                }
            }
            SettingItem {
                title: "Silence after"
                subtitle: page.s.ring_minutes + " minutes"
                onClicked: page.choose("ring_minutes", "Silence after", page.mins([5, 10, 20, 30]))
            }
            SettingItem {
                title: "Snooze length"
                subtitle: page.s.snooze_minutes + " minutes"
                onClicked: page.choose("snooze_minutes", "Snooze length", page.mins([5, 10, 15, 20]))
            }
            SettingItem {
                title: "Test alarm"
                subtitle: "Ring now to check the sound"
                onClicked: Ringer.test()
            }

            Section { text: "Display" }
            SettingItem {
                title: "Brightness"
                subtitle: page.s.brightness_day + "%"
                hasSlider: true
                sliderFrom: 5
                sliderValue: page.s.brightness_day
                onSliderMoved: (v) => Hw.setBrightness(Math.round(v))
                onSliderReleased: (v) => AppSettings.set("brightness_day", Math.round(v))
            }
            SettingItem {
                title: "Screen saver"
                subtitle: page.label(page.saver, page.s.screensaver_after)
                onClicked: page.choose("screensaver_after", "Screen saver", page.saver)
            }
            SettingItem {
                title: "Dim at night"
                subtitle: "Screen saver uses night brightness"
                hasSwitch: true
                isOn: page.s.night_dim
                onSwitched: (on) => AppSettings.set("night_dim", on)
            }
            SettingItem {
                title: "Night brightness"
                subtitle: page.s.night_brightness + "%"
                onClicked: page.choose("night_brightness", "Night brightness", page.pct([1, 3, 5, 10, 20, 30]))
            }
            SettingItem {
                title: "Night hours"
                subtitle: page.label(page.nightHours, page.s.night_hours)
                onClicked: page.choose("night_hours", "Night hours", page.nightHours)
            }

            Section { text: "Battery"; visible: Hw.hasBattery }
            SettingItem {
                visible: Hw.hasBattery
                title: Hw.capacity + "% · " + (Hw.chargePaused ? "Charging paused" : Hw.charging ? "Charging"
                       : Hw.plugged ? "Plugged in" : "On battery")
                subtitle: "Temperature " + Hw.temperature.toFixed(1) + " °C"
                enabled: false
            }
            SettingItem {
                visible: Hw.hasBattery && !Hw.chargeControl
                title: "Charge limit"
                subtitle: "Not supported on this device"
                enabled: false
            }
            SettingItem {
                visible: Hw.chargeControl
                title: "Charge limit"
                subtitle: "Keeps the battery between " + page.s.charge_start + "% and " + page.s.charge_stop + "%"
                hasSwitch: true
                isOn: page.s.charge_limit
                onSwitched: (on) => AppSettings.set("charge_limit", on)
            }
            SettingItem {
                visible: Hw.chargeControl
                title: "Stop charging at"
                subtitle: page.s.charge_stop + "%"
                onClicked: page.choose("charge_stop", "Stop charging at", page.pct([60, 65, 70, 75, 80, 85, 90, 95, 100]))
            }
            SettingItem {
                visible: Hw.chargeControl
                title: "Resume charging at"
                subtitle: page.s.charge_start + "%"
                onClicked: page.choose("charge_start", "Resume charging at", page.pct([20, 25, 30, 35, 40, 45, 50, 60, 70]))
            }

            Section { text: "System" }
            SettingItem {
                title: "Wi-Fi"
                subtitle: "Used only to keep the time exact"
                hasSwitch: true
                isOn: page.s.wifi
                onSwitched: (on) => {
                    AppSettings.set("wifi", on)
                    Hw.setWifi(on)
                }
            }
            SettingItem {
                title: "Date"
                subtitle: Tick.now.toLocaleDateString(Qt.locale("en_GB"), "d MMMM yyyy")
                onClicked: datePicker.openWith(new Date())
            }
            SettingItem {
                title: "Time"
                subtitle: Fmt.time(Tick.now.getHours(), Tick.now.getMinutes(), page.s.time_format)
                onClicked: timePicker.openWith(Tick.now.getHours(), Tick.now.getMinutes())
            }
            SettingItem {
                title: "Restart or power off"
                onClicked: page.power()
            }
            SettingItem {
                title: "About"
                subtitle: "Phone Clock " + Hw.version
                enabled: false
            }
            SettingItem {
                visible: Hw.model !== ""
                title: "Device"
                subtitle: Hw.model
                enabled: false
            }
        }
    }

    ChoiceDialog {
        id: choice
        onHighlighted: (value) => { if (key === "default_sound") Ringer.preview(value) }
        onChosen: (value) => AppSettings.set(key, value)
        onClosed: {
            Ringer.stopPreview()
            confirm = false
        }
    }

    DatePickerDialog {
        id: datePicker
        onPicked: (y, m, d) => Hw.setDateTime(y, m, d, Tick.now.getHours(), Tick.now.getMinutes())
    }

    TimePickerDialog {
        id: timePicker
        title: "Set time"
        onPicked: (h, m) => {
            const n = new Date()
            Hw.setDateTime(n.getFullYear(), n.getMonth() + 1, n.getDate(), h, m)
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: window

    width: 411
    height: 731
    visible: true
    visibility: Hw.kiosk ? Window.FullScreen : Window.Windowed
    title: "Phone Clock"
    color: Theme.bg
    font.family: Theme.font

    Material.theme: Theme.dark ? Material.Dark : Material.Light
    Material.accent: Theme.primary
    Material.primary: Theme.primary
    Material.background: Theme.bg
    Material.foreground: Theme.text

    property int page: 0             // 0 clock (home), 1 alarm
    property bool settingsOpen: false

    readonly property var s: AppSettings.values

    // ---- brightness: day level, night level while the screen saver is up ----
    readonly property int brightness: Ringer.active ? Math.max(s.brightness_day, 60)
                                    : saver.visible && Theme.night && s.night_dim ? s.night_brightness
                                    : s.brightness_day
    onBrightnessChanged: Hw.setBrightness(brightness)
    Component.onCompleted: Hw.setBrightness(brightness)

    // Go home: clock page, nothing open.
    function home() {
        settingsOpen = false
        page = 0
        power.close()
        alarmPage.closeDialogs()
        settings.closeDialogs()
    }

    // ---- after a quiet period: back to the clock, then the screen saver ----
    Timer {
        id: idle
        interval: Math.max(1, window.s.screensaver_after) * 1000
        running: window.s.screensaver_after > 0 && !Ringer.active && !saver.visible
        onTriggered: {
            window.home()
            saver.open()
        }
    }
    Timer {
        id: backHome
        interval: 90000
        running: !Ringer.active && !saver.visible && (window.page !== 0 || window.settingsOpen)
        onTriggered: window.home()
    }

    Connections {
        target: Activity
        function onActivity() {
            idle.restart()
            backHome.restart()
        }
        function onPowerKey() {
            if (Ringer.active)
                Ringer.snooze()
            else if (power.opened)
                power.close()
            else {
                saver.close()
                power.open()
            }
        }
        function onVolumeKey() {
            if (Ringer.active)
                Ringer.snooze()
        }
    }

    Connections {
        target: Ringer
        function onActiveChanged() {
            if (Ringer.active) {
                saver.close()
                window.home()
                ring.open()
            } else {
                ring.close()
            }
        }
    }

    StackLayout {
        anchors.top: parent.top
        anchors.bottom: nav.top
        width: parent.width
        currentIndex: window.page

        ClockPage {
            onOpenSettings: window.settingsOpen = true
        }
        AlarmPage {
            id: alarmPage
            onOpenSettings: window.settingsOpen = true
            onToast: (message) => snackbar.show(message)
        }
    }

    NavBar {
        id: nav
        anchors.bottom: parent.bottom
        width: parent.width
        currentIndex: window.page
        onSelected: (index) => window.page = index
    }

    Snackbar {
        id: snackbar
        anchors.bottom: nav.top
        anchors.bottomMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 32
    }

    SettingsPage {
        id: settings
        width: parent.width
        height: parent.height
        x: window.settingsOpen ? 0 : width
        visible: x < width
        Behavior on x { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        onBack: window.settingsOpen = false
        onPower: power.open()
    }

    PowerDialog { id: power }
    ScreenSaver { id: saver }
    RingScreen { id: ring }

    // ---- used by --screenshots ----
    function snapshot(name) {
        saver.close()
        Ringer.dismiss()
        home()
        alarmPage.expandedId = ""
        AppSettings.set("theme", name === "clock-light" ? "light" : "dark")
        AppSettings.set("clock_style", name === "clock-analog" ? "analog" : "digital")
        switch (name) {
        case "alarm": page = 1; break
        case "alarm-expanded": page = 1; alarmPage.expandedId = Alarms.firstId(); break
        case "picker": page = 1; alarmPage.addAlarm(); break
        case "settings": settingsOpen = true; break
        case "ring": Ringer.test(); break
        case "saver": saver.open(); break
        case "power": power.open(); break
        }
    }
}

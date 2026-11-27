import QtQuick
import "Fmt.js" as Fmt

// The home screen: the time as large as the screen allows.
Item {
    id: page

    signal openSettings()

    readonly property var s: AppSettings.values
    readonly property date now: Tick.now
    readonly property var t: Fmt.parts(now.getHours(), now.getMinutes(), s.time_format)
    readonly property string timeText: t.main + (s.show_seconds ? ":" + Fmt.pad(now.getSeconds()) : "")

    // Size the digits from the widest possible time, so they never jump.
    TextMetrics {
        id: widest
        font.family: Theme.font
        font.pixelSize: 100
        text: (page.s.time_format === "12h" ? "12:59" : "23:59") + (page.s.show_seconds ? ":59" : "")
    }

    PillButton {
        kind: "neutral"
        text: "Settings"
        fontSize: Theme.fs(18)
        height: 52
        anchors.top: parent.top
        anchors.topMargin: 14
        anchors.right: parent.right
        anchors.rightMargin: 16
        onClicked: page.openSettings()
    }

    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -10
        width: parent.width
        spacing: 6

        Text {
            visible: page.s.clock_style !== "analog"
            anchors.horizontalCenter: parent.horizontalCenter
            text: page.timeText
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Math.floor(100 * (page.width - 40) / widest.advanceWidth)
            lineHeight: 0.9
        }
        Text {
            visible: page.s.clock_style !== "analog" && page.t.suffix !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            text: page.t.suffix
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fs(40)
        }

        AnalogClock {
            visible: page.s.clock_style === "analog"
            width: Math.min(page.width - 48, 340)
            height: width
            showSeconds: page.s.show_seconds
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Item { width: 1; height: 8 }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: page.now.toLocaleDateString(Qt.locale("en_GB"), "dddd")
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(34)
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: page.now.toLocaleDateString(Qt.locale("en_GB"), "d MMMM yyyy")
            color: Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fs(28)
        }

        Item { width: 1; height: 20 }

        Rectangle {    // next alarm or snooze
            readonly property string message: Ringer.snoozed
                ? "Snoozed until " + Fmt.time(Ringer.snoozeUntil.getHours(), Ringer.snoozeUntil.getMinutes(), page.s.time_format)
                : !isNaN(Alarms.nextAlarm.getTime())
                  ? Alarms.nextAlarm.toLocaleDateString(Qt.locale("en_GB"), "ddd") + "  "
                    + Fmt.time(Alarms.nextAlarm.getHours(), Alarms.nextAlarm.getMinutes(), page.s.time_format)
                  : ""
            visible: message !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            height: 60
            width: chip.implicitWidth + 40
            radius: 30
            color: Theme.surface
            Row {
                id: chip
                anchors.centerIn: parent
                spacing: 12
                Icon {
                    name: Ringer.snoozed ? "snooze" : "alarm"
                    color: Theme.primary
                    size: 28
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: parent.parent.message
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(24)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }

    Row {    // battery
        visible: Hw.hasBattery
        readonly property bool low: Hw.capacity <= 15 && !Hw.plugged
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        spacing: 10
        Icon {
            name: Hw.charging ? "bolt" : "battery"
            size: 26
            color: parent.low ? Theme.error : Hw.chargePaused ? Theme.primary : Theme.textDim
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: Hw.capacity + "%" + (parent.low ? "  ·  Please plug in"
                                     : Hw.chargePaused ? "  ·  Full enough, not charging"
                                     : Hw.charging ? "  ·  Charging" : "")
            color: parent.low ? Theme.error : Theme.textDim
            font.family: Theme.font
            font.pixelSize: Theme.fs(22)
            font.weight: parent.low ? Font.Bold : Font.Normal
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}

import QtQuick
import QtQuick.Controls
import "Fmt.js" as Fmt

// Bedside mode: only the time and the date, very large, on black.
// Tap anywhere to go back.
Popup {
    id: saver

    parent: Overlay.overlay
    x: 0
    y: 0
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    padding: 0
    modal: true
    dim: false
    closePolicy: Popup.NoAutoClose

    readonly property var s: AppSettings.values
    readonly property var t: Fmt.parts(Tick.now.getHours(), Tick.now.getMinutes(), s.time_format)
    readonly property color ink: Theme.night ? "#b8b8b8" : "#f2f2f2"

    // Move a few pixels every minute so the same pixels are not lit all night.
    property real driftX: 0
    property real driftY: 0
    Connections {
        target: Tick
        function onNowChanged() {
            if (Tick.now.getSeconds() === 0) {
                saver.driftX = (Math.random() - 0.5) * 24
                saver.driftY = (Math.random() - 0.5) * 80
            }
        }
    }

    TextMetrics {
        id: widest
        font.family: Theme.font
        font.pixelSize: 100
        font.weight: Font.Light
        text: saver.s.time_format === "12h" ? "12:59" : "23:59"
    }

    background: Rectangle { color: "black" }
    enter: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 800 } }
    exit: Transition { NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 200 } }

    contentItem: MouseArea {
        onClicked: saver.close()

        Column {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: saver.driftX
            anchors.verticalCenterOffset: saver.driftY
            spacing: 4
            Behavior on anchors.horizontalCenterOffset { NumberAnimation { duration: 3000; easing.type: Easing.InOutSine } }
            Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 3000; easing.type: Easing.InOutSine } }

            Text {
                visible: saver.s.clock_style !== "analog"
                anchors.horizontalCenter: parent.horizontalCenter
                text: saver.t.main
                color: saver.ink
                font.family: Theme.font
                font.weight: Font.Light
                font.pixelSize: Math.floor(100 * (saver.width - 32) / widest.advanceWidth)
                lineHeight: 0.85
            }
            AnalogClock {
                visible: saver.s.clock_style === "analog"
                width: saver.width - 48
                height: width
                anchors.horizontalCenter: parent.horizontalCenter
                showSeconds: false
                face: "black"
                hourColor: saver.ink
                minuteColor: saver.ink
                tickColor: saver.ink
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (saver.t.suffix ? saver.t.suffix + "  ·  " : "")
                      + Tick.now.toLocaleDateString(Qt.locale("en_GB"), "ddd d MMM")
                color: saver.ink
                opacity: 0.7
                font.family: Theme.font
                font.pixelSize: Theme.fs(30)
            }
            Text {
                visible: Hw.hasBattery && Hw.capacity <= 15 && !Hw.plugged
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: 24
                text: "Battery low · please plug in"
                color: Theme.error
                font.family: Theme.font
                font.pixelSize: Theme.fs(24)
            }
        }
    }
}

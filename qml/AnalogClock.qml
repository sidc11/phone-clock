import QtQuick

Item {
    id: clock

    property date time: Tick.now
    property bool showSeconds: true
    property color face: Theme.surface
    property color hourColor: Theme.primary
    property color minuteColor: Theme.text
    property color tickColor: Theme.textDim

    readonly property real r: Math.min(width, height) / 2
    readonly property real minutes: time.getMinutes() + time.getSeconds() / 60
    readonly property real hours: (time.getHours() % 12) + minutes / 60

    component Hand: Rectangle {
        property real angle
        property real length
        width: 8
        height: length
        radius: width / 2
        x: clock.width / 2 - width / 2
        y: clock.height / 2 - length + width / 2
        transformOrigin: Item.Bottom
        rotation: angle
        antialiasing: true
    }

    Rectangle {
        anchors.centerIn: parent
        width: clock.r * 2
        height: width
        radius: clock.r
        color: clock.face
    }
    Repeater {
        model: 12
        delegate: Rectangle {
            required property int index
            readonly property real a: index * Math.PI / 6
            width: index % 3 === 0 ? 10 : 6
            height: width
            radius: width / 2
            color: clock.tickColor
            opacity: index % 3 === 0 ? 0.9 : 0.5
            x: clock.width / 2 + (clock.r - 22) * Math.sin(a) - width / 2
            y: clock.height / 2 - (clock.r - 22) * Math.cos(a) - height / 2
        }
    }
    Hand {
        width: 12
        length: clock.r * 0.5
        color: clock.hourColor
        angle: clock.hours * 30
    }
    Hand {
        width: 8
        length: clock.r * 0.75
        color: clock.minuteColor
        angle: clock.minutes * 6
    }
    Hand {
        visible: clock.showSeconds
        width: 3
        length: clock.r * 0.82
        color: clock.hourColor
        angle: clock.time.getSeconds() * 6
    }
    Rectangle {
        width: 16
        height: 16
        radius: 8
        color: clock.hourColor
        anchors.centerIn: parent
    }
}

pragma Singleton
import QtQuick

// One shared clock that ticks exactly on each new second.
QtObject {
    id: tick

    property date now: new Date()

    property Timer timer: Timer {
        interval: 1000 - (Date.now() % 1000) + 5
        running: true
        repeat: true
        onTriggered: {
            tick.now = new Date()
            interval = 1000 - (Date.now() % 1000) + 5
        }
    }
}

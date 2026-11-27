import QtQuick

Rectangle {
    id: bar

    function show(message) {
        label.text = message
        opacity = 1
        hideTimer.restart()
    }

    height: 48
    radius: 4
    color: Theme.inverseSurface
    opacity: 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: 200 } }

    Text {
        id: label
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        verticalAlignment: Text.AlignVCenter
        color: Theme.inverseText
        font.family: Theme.font
        font.pixelSize: Theme.fs(18)
        elide: Text.ElideRight
    }
    Timer {
        id: hideTimer
        interval: 3500
        onTriggered: bar.opacity = 0
    }
}

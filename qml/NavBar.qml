import QtQuick
import QtQuick.Controls

// Material 3 navigation bar with large touch targets.
Rectangle {
    id: bar

    property int currentIndex: 0
    signal selected(int index)

    readonly property var items: [
        { icon: "clock", text: "Clock" },
        { icon: "alarm", text: "Alarm" }
    ]

    implicitHeight: 96
    color: Theme.surface

    Row {
        anchors.fill: parent
        Repeater {
            model: bar.items
            delegate: AbstractButton {
                id: tab
                required property var modelData
                required property int index
                readonly property bool active: bar.currentIndex === index
                width: bar.width / bar.items.length
                height: bar.height
                onClicked: bar.selected(index)

                contentItem: Item {
                    Rectangle {
                        id: pill
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 12
                        height: 40
                        width: tab.active ? 80 : 40
                        radius: 20
                        color: tab.active ? Theme.primaryContainer
                                          : (tab.pressed ? Theme.alpha(Theme.text, 0.1) : "transparent")
                        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                        Icon {
                            anchors.centerIn: parent
                            name: tab.modelData.icon
                            size: 30
                            color: tab.active ? Theme.onPrimaryContainer : Theme.textDim
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: pill.bottom
                        anchors.topMargin: 6
                        text: tab.modelData.text
                        color: tab.active ? Theme.text : Theme.textDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(18)
                        font.weight: tab.active ? Font.Bold : Font.Medium
                    }
                }
            }
        }
    }
}

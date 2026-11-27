import QtQuick
import QtQuick.Controls

// One settings row: title + value text, optional switch or slider.
AbstractButton {
    id: row

    property string title
    property string subtitle
    property bool hasSwitch: false
    property bool isOn: false
    property bool hasSlider: false
    property real sliderFrom: 0
    property real sliderTo: 100
    property real sliderValue: 0

    signal switched(bool on)
    signal sliderMoved(real value)
    signal sliderReleased(real value)

    width: parent ? parent.width : 0
    implicitHeight: hasSlider ? 116 : (subtitle !== "" ? 88 : 68)
    onClicked: if (hasSwitch) switched(!isOn)

    background: Rectangle {
        color: row.pressed && !row.hasSlider ? Theme.alpha(Theme.text, 0.08) : "transparent"
    }

    contentItem: Item {
        Column {
            anchors.left: parent.left
            anchors.leftMargin: 24
            anchors.right: toggle.visible ? toggle.left : parent.right
            anchors.rightMargin: 16
            anchors.top: row.hasSlider ? parent.top : undefined
            anchors.topMargin: 16
            anchors.verticalCenter: row.hasSlider ? undefined : parent.verticalCenter
            spacing: 2
            Text {
                text: row.title
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fs(22)
                width: parent.width
                elide: Text.ElideRight
            }
            Text {
                visible: row.subtitle !== ""
                text: row.subtitle
                color: Theme.textDim
                font.family: Theme.font
                font.pixelSize: Theme.fs(18)
                width: parent.width
                elide: Text.ElideRight
            }
        }
        Switch {
            id: toggle
            visible: row.hasSwitch
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            checked: row.isOn
            onToggled: {
                row.switched(checked)
                checked = Qt.binding(() => row.isOn)
            }
        }
        Slider {
            visible: row.hasSlider
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.bottom: parent.bottom
            from: row.sliderFrom
            to: row.sliderTo
            stepSize: 5
            snapMode: Slider.SnapAlways
            value: row.sliderValue
            onMoved: row.sliderMoved(value)
            onPressedChanged: if (!pressed) row.sliderReleased(value)
        }
    }
}

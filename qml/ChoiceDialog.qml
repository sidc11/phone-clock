import QtQuick
import QtQuick.Controls

// A list of options with radio buttons.
// confirm = false: a tap picks and closes.  confirm = true: tap selects
// (and emits highlighted, e.g. to preview a sound); OK confirms.
BaseDialog {
    id: dialog

    property string title
    property var options: []          // [{value, text, swatch?}]
    property var current
    property bool confirm: false
    property string key               // free slot for the caller
    property var selected

    signal chosen(var value)
    signal highlighted(var value)

    function show(title, options, current) {
        dialog.title = title
        dialog.options = options
        dialog.current = current
        dialog.selected = current
        open()
    }

    contentItem: Column {
        spacing: 8

        Text {
            text: dialog.title
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(28)
            bottomPadding: 8
        }

        Flickable {
            width: parent.width
            height: Math.min(contentHeight, 460)
            contentHeight: list.height
            clip: true
            Column {
                id: list
                width: parent.width
                Repeater {
                    model: dialog.options
                    delegate: AbstractButton {
                        id: row
                        required property var modelData
                        readonly property bool isSelected: dialog.selected === modelData.value
                        width: list.width
                        height: 60
                        onClicked: {
                            dialog.selected = modelData.value
                            if (dialog.confirm) {
                                dialog.highlighted(modelData.value)
                            } else {
                                dialog.chosen(modelData.value)
                                dialog.close()
                            }
                        }
                        background: Rectangle {
                            radius: 12
                            color: row.pressed ? Theme.alpha(Theme.text, 0.08) : "transparent"
                        }
                        contentItem: Row {
                            spacing: 16
                            leftPadding: 4
                            Rectangle {   // radio
                                width: 20
                                height: 20
                                radius: 10
                                anchors.verticalCenter: parent.verticalCenter
                                color: "transparent"
                                border.width: 2
                                border.color: row.isSelected ? Theme.primary : Theme.textDim
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 10
                                    height: 10
                                    radius: 5
                                    color: Theme.primary
                                    visible: row.isSelected
                                }
                            }
                            Rectangle {
                                visible: row.modelData.swatch !== undefined
                                width: 24
                                height: 24
                                radius: 12
                                color: row.modelData.swatch || "transparent"
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: row.modelData.text
                                color: Theme.text
                                font.family: Theme.font
                                font.pixelSize: Theme.fs(20)
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                }
            }
        }

        Row {
            anchors.right: parent.right
            topPadding: 8
            spacing: 8
            PillButton {
                kind: "text"
                text: "Cancel"
                onClicked: dialog.close()
            }
            PillButton {
                kind: "text"
                text: "OK"
                visible: dialog.confirm
                onClicked: {
                    dialog.chosen(dialog.selected)
                    dialog.close()
                }
            }
        }
    }
}

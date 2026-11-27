import QtQuick
import QtQuick.Controls
import "Fmt.js" as Fmt

// Day / month / year wheels.
BaseDialog {
    id: dialog

    readonly property int firstYear: 2024
    signal picked(int year, int month, int day)

    function openWith(date) {
        dayWheel.currentIndex = date.getDate() - 1
        monthWheel.currentIndex = date.getMonth()
        yearWheel.currentIndex = Math.max(0, date.getFullYear() - firstYear)
        open()
    }

    component Wheel: Tumbler {
        id: wheel
        property var labels: []
        model: labels.length
        visibleItemCount: 5
        width: 80
        height: 220
        delegate: Text {
            required property int index
            text: wheel.labels[index]
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(26)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            opacity: 1.0 - Math.abs(Tumbler.displacement) / (wheel.visibleItemCount / 2)
        }
    }

    contentItem: Column {
        spacing: 16

        Text {
            text: "Set date"
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fs(28)
        }

        Item {
            width: parent.width
            height: 220
            Rectangle {     // selection band
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 44
                radius: 12
                color: Theme.primaryContainer
                opacity: 0.6
            }
            Row {
                anchors.centerIn: parent
                spacing: 8
                Wheel {
                    id: dayWheel
                    labels: Array.from({ length: 31 }, (_, i) => String(i + 1))
                }
                Wheel {
                    id: monthWheel
                    labels: Fmt.MONTHS
                }
                Wheel {
                    id: yearWheel
                    width: 96
                    labels: Array.from({ length: 30 }, (_, i) => String(dialog.firstYear + i))
                }
            }
        }

        Row {
            anchors.right: parent.right
            spacing: 8
            PillButton {
                kind: "text"
                text: "Cancel"
                onClicked: dialog.close()
            }
            PillButton {
                kind: "text"
                text: "OK"
                onClicked: {
                    const year = dialog.firstYear + yearWheel.currentIndex
                    const month = monthWheel.currentIndex + 1
                    const last = new Date(year, month, 0).getDate()
                    dialog.picked(year, month, Math.min(dayWheel.currentIndex + 1, last))
                    dialog.close()
                }
            }
        }
    }
}

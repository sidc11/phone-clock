import QtQuick

// Page title with a clearly labelled Settings button.
Item {
    id: header

    property string title
    signal menu()

    implicitHeight: 80

    Text {
        text: header.title
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fs(30)
        anchors.left: parent.left
        anchors.leftMargin: 24
        anchors.verticalCenter: parent.verticalCenter
    }
    PillButton {
        kind: "neutral"
        text: "Settings"
        fontSize: Theme.fs(18)
        height: 52
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        onClicked: header.menu()
    }
}

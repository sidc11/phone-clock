import QtQuick
import QtQuick.Controls

// Material 3 dialog container.
Popup {
    id: dialog

    parent: Overlay.overlay
    anchors.centerIn: parent
    modal: true
    dim: true
    padding: 24
    width: Math.min(parent ? parent.width - 32 : 340, 380)

    background: Rectangle {
        radius: 28
        color: Theme.surfaceHigh
    }
    Overlay.modal: Rectangle { color: "#99000000" }

    enter: Transition {
        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 150 }
        NumberAnimation { property: "scale"; from: 0.92; to: 1; duration: 200; easing.type: Easing.OutCubic }
    }
    exit: Transition {
        NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 120 }
    }
}

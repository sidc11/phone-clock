import QtQuick
import QtQuick.Shapes

// Line icons drawn as vectors on a 24 x 24 grid, recoloured with `color`.
Item {
    id: root

    property string name
    property color color: Theme.text
    property real size: 24

    implicitWidth: size
    implicitHeight: size

    readonly property var paths: ({
        alarm: "M5 13a7 7 0 1 0 14 0a7 7 0 1 0 -14 0 M12 9.5v3.8l2.6 1.6 M3.5 6.5l3.5 -3 M20.5 6.5l-3.5 -3 M7 19.5l-1.6 2 M17 19.5l1.6 2",
        clock: "M3 12a9 9 0 1 0 18 0a9 9 0 1 0 -18 0 M12 7v5l3.2 2",
        timer: "M7 3h10 M7 21h10 M8 3v3a4 4 0 0 0 1.6 3.2L12 11l2.4 -1.8A4 4 0 0 0 16 6V3 M8 21v-3a4 4 0 0 1 1.6 -3.2L12 13l2.4 1.8A4 4 0 0 1 16 18v3",
        stopwatch: "M5 14a7 7 0 1 0 14 0a7 7 0 1 0 -14 0 M12 14v-3.5 M10 2.5h4 M12 2.5V7 M18.2 6.8l1.4 -1.4",
        dots: "M12 5.5m-1.6 0a1.6 1.6 0 1 0 3.2 0a1.6 1.6 0 1 0 -3.2 0 M12 12m-1.6 0a1.6 1.6 0 1 0 3.2 0a1.6 1.6 0 1 0 -3.2 0 M12 18.5m-1.6 0a1.6 1.6 0 1 0 3.2 0a1.6 1.6 0 1 0 -3.2 0",
        add: "M12 5v14 M5 12h14",
        back: "M19 12H5 M11 6l-6 6l6 6",
        expand: "M6 9l6 6l6 -6",
        collapse: "M6 15l6 -6l6 6",
        play: "M8 5.5v13l10.5 -6.5z",
        pause: "M8.5 5.5v13 M15.5 5.5v13",
        reset: "M4.5 12a7.5 7.5 0 1 0 2.2 -5.3 M4.5 4v4.2h4.2",
        lap: "M5 21V4 M5 4h11l-2 4l2 4H5",
        backspace: "M21 5H8.5L3 12l5.5 7H21z M11.5 9l6 6 M17.5 9l-6 6",
        snooze: "M5 4h5l-5 6h5 M12 11h7l-7 8h7",
        power: "M12 3v8 M6.6 6.6a7.5 7.5 0 1 0 10.8 0",
        restart: "M4.5 12a7.5 7.5 0 1 0 2.2 -5.3 M4.5 4v4.2h4.2",
        bolt: "M13 2.5L5 13.5h6l-1 8l8 -11h-6z",
        music: "M9 18V5.5l11 -2.5v12.5 M9 18a3 3 0 1 1 -6 0a3 3 0 1 1 6 0 M20 15.5a3 3 0 1 1 -6 0a3 3 0 1 1 6 0",
        vibrate: "M8 4h8v16H8z M4.5 8v8 M19.5 8v8 M2 10v4 M22 10v4",
        label: "M3.5 12.5V4.5a1 1 0 0 1 1 -1h8l8.5 8.5l-9 9z M8 8h.01",
        trash: "M4 7h16 M10 11v6 M14 11v6 M6 7l1 13h10l1 -13 M9 7V4h6v3",
        check: "M5 12.5l4.5 4.5L19 7.5",
        close: "M6 6l12 12 M18 6L6 18",
        battery: "M4 7h14v10H4z M18 10h2v4h-2",
        wifi: "M2.5 9a14 14 0 0 1 19 0 M5.5 12.5a9.5 9.5 0 0 1 13 0 M8.8 16a5 5 0 0 1 6.4 0 M12 19.5h.01"
    })
    readonly property var filled: ({ play: true, bolt: true, dots: true })

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.filled[root.name] ? "transparent" : root.color
            fillColor: root.filled[root.name] ? root.color : "transparent"
            strokeWidth: 2
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.paths[root.name] || "" }
        }
    }
}

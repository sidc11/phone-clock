pragma Singleton
import QtQuick

// Material 3 colour roles, switched by the theme and accent settings.
QtObject {
    id: theme

    readonly property var s: AppSettings.values
    readonly property bool night: (s.night_hours, AppSettings.isNightHour(Tick.now.getHours()))
    readonly property bool dark: s.theme === "light" ? false : s.theme === "dark" ? true : night

    readonly property var palettes: ({
        blue:   { d: ["#a8c7fa", "#062e6f", "#0842a0", "#d3e3fd"], l: ["#0b57d0", "#ffffff", "#d3e3fd", "#041e49"] },
        orange: { d: ["#ffb68b", "#522300", "#743500", "#ffdbc8"], l: ["#9a4600", "#ffffff", "#ffdbc8", "#331200"] },
        green:  { d: ["#8fd88a", "#00390a", "#0c5216", "#aaf5a4"], l: ["#2a6a28", "#ffffff", "#aaf5a4", "#002204"] },
        purple: { d: ["#d0bcff", "#381e72", "#4f378b", "#eaddff"], l: ["#6750a4", "#ffffff", "#eaddff", "#21005d"] },
        pink:   { d: ["#ffb0cb", "#5e1133", "#7b2949", "#ffd9e3"], l: ["#984061", "#ffffff", "#ffd9e3", "#3e0021"] }
    })
    readonly property var accent: (palettes[s.accent] || palettes.blue)[dark ? "d" : "l"]

    readonly property color primary: accent[0]
    readonly property color onPrimary: accent[1]
    readonly property color primaryContainer: accent[2]
    readonly property color onPrimaryContainer: accent[3]

    readonly property color bg: dark ? "#111318" : "#f9f9ff"
    readonly property color surface: dark ? "#1d2024" : "#eceef4"
    readonly property color surfaceHigh: dark ? "#282a2f" : "#e2e2e9"
    readonly property color surfaceHighest: dark ? "#33353a" : "#d9dae0"
    readonly property color text: dark ? "#e2e2e9" : "#1a1b20"
    readonly property color textDim: dark ? "#c4c6d0" : "#44474e"
    readonly property color outline: dark ? "#8e9099" : "#74777f"
    readonly property color outlineVariant: dark ? "#44474e" : "#c4c6d0"
    readonly property color error: dark ? "#ffb4ab" : "#ba1a1a"
    readonly property color onError: dark ? "#690005" : "#ffffff"
    readonly property color inverseSurface: dark ? "#e2e2e9" : "#2f3036"
    readonly property color inverseText: dark ? "#2f3036" : "#f1f0f7"

    readonly property string font: "Roboto"

    // Text size setting. "large" is the default and already roomy, made for
    // reading from across a bedside table.
    readonly property real textScale: s.text_size === "huge" ? 1.22 : s.text_size === "normal" ? 0.85 : 1.0
    function fs(px) { return Math.round(px * textScale) }

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
}

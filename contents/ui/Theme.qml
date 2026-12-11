import QtQuick

// Windows Security dark, fixed on purpose: the widget is meant to read as the
// Defender UI rather than as a themed Plasma applet.
QtObject {
    readonly property color bg: "#000000"
    readonly property color rail: "#0d0d0d"
    readonly property color line: "#242424"
    readonly property color lineSoft: "#171717"
    readonly property color card: "#101010"
    readonly property color hover: "#1c1c1c"
    readonly property color selected: "#262626"

    readonly property color text: "#ffffff"
    readonly property color dim: "#9a9a9a"
    readonly property color dimmer: "#767676"

    readonly property color green: "#6ccb5f"
    readonly property color amber: "#f0c65b"
    readonly property color red: "#ff8a8a"
    readonly property color link: "#4cc2ff"
    readonly property color accent: "#0f6cbd"

    readonly property color btnBg: "#2c2c2c"
    readonly property color btnBorder: "#3a3a3a"
    readonly property color dangerBg: "#3a1c1c"
    readonly property color dangerBorder: "#562525"
    readonly property color warnBg: "#1e1a0f"
    readonly property color warnBorder: "#37301a"

    readonly property int fH1: 19
    readonly property int fTitle: 13
    readonly property int fBody: 12
    readonly property int fSmall: 11
}

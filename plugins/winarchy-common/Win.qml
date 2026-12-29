pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import "Icons.js" as Icons

// Fluent Design tokens for every Winarchy surface.
//
// The light and dark values follow Windows 11's own (WinUI 3 theme
// resources): Mica base, layer and card fills, subtle fills for hover and
// press, hairline strokes, acrylic for transient surfaces. Light or dark is
// read from the current Omarchy theme, so the panels stay legible under any
// theme, and are exact under Winarchy 11 Light / Dark. The accent follows
// the theme's accent.
QtObject {
  id: win

  // The apps Omarchy's Browser and Terminal launchers open, for their icons.
  property string browserIcon: ""
  property string terminalIcon: ""
  readonly property var _browserIcons: ({ "chrome": "google-chrome", "chromium": "chromium", "firefox": "firefox",
                                          "brave": "brave-browser", "zen": "zen-browser", "vivaldi": "vivaldi", "edge": "microsoft-edge" })
  property Process _defaults: Process {
    running: true
    command: ["sh", "-c", "omarchy-default-browser 2>/dev/null; echo; omarchy-default-terminal 2>/dev/null"]
    stdout: StdioCollector {
      onStreamFinished: {
        var lines = String(text).split("\n").map(function(l) { return l.trim() }).filter(function(l) { return l })
        if (lines[0]) win.browserIcon = win._browserIcons[lines[0]] || lines[0]
        if (lines[1]) win.terminalIcon = lines[1]
      }
    }
  }

  // The taskbar's and Start's own choice of icon, by icon name: a picture
  // of the user's in ~/.config/winarchy/icons, else the Win11 icon theme's,
  // else, for an app whose icon Omarchy redraws in the theme's accent, the
  // app's own in full colour. Listed once; a later line wins.
  property var ownIcons: ({})
  property Process _icons: Process {
    running: true
    command: ["sh", "-c", "drawn=\"${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current/icons\"\n"
      + "for f in \"$drawn\"/*.svg; do n=${f##*/}; n=${n%.svg}\n"
      + "  for d in scalable 512x512 256x256 128x128; do for e in svg png; do\n"
      + "    p=/usr/share/icons/hicolor/$d/apps/$n.$e; [ -f \"$p\" ] && { echo \"$p\"; continue 3; }\n"
      + "  done; done\n"
      + "  p=/usr/share/pixmaps/$n.png; [ -f \"$p\" ] && echo \"$p\"\n"
      + "done\n"
      + "for p in /usr/share/icons/Win11/apps/scalable/*.svg \"${XDG_CONFIG_HOME:-$HOME/.config}\"/winarchy/icons/*.png \"${XDG_CONFIG_HOME:-$HOME/.config}\"/winarchy/icons/*.svg; do echo \"$p\"; done"]
    stdout: StdioCollector {
      onStreamFinished: {
        var set = {}
        String(text).split("\n").forEach(function(p) {
          var name = p.slice(p.lastIndexOf("/") + 1).replace(/\.(svg|png)$/, "")
          if (name && name !== "*") set[name] = "file://" + p
        })
        win.ownIcons = set
      }
    }
  }
  readonly property var iconAliases: ({
    "omarchy-browser": [browserIcon, "google-chrome", "web-browser"],
    "omarchy-terminal": [terminalIcon, "utilities-terminal"],
    "folio": ["system-file-manager"],
    "omarchy-agent-claude": ["claude-desktop"]
  })
  // The icon above for the first of these names that has one, or "".
  // Omarchy's Browser and Terminal launchers (often with a user's own
  // papercraft icons) show the app they open.
  function appIcon(names) {
    var list = []
    for (var i = 0; i < names.length; i++) {
      var n = names[i] ? String(names[i]) : ""
      if (!n) continue
      var alias = iconAliases[n]
      if (alias) for (var k = 0; k < alias.length; k++) if (alias[k]) list.push(alias[k])
      list.push(n)
    }
    for (var j = 0; j < list.length; j++) if (ownIcons[list[j]]) return ownIcons[list[j]]
    return ""
  }

  // Times and short dates as Settings > Time & language sets them (24-hour,
  // day/month/year...), else as the display language writes them.
  function formatTime(d) {
    var f = Prefs.get("timeFormat")
    var loc = Qt.locale(Commons.I18n.formatLocale)
    return f ? d.toLocaleTimeString(loc, f) : d.toLocaleTimeString(loc, Locale.ShortFormat)
  }
  function formatDate(d) {
    var f = Prefs.get("dateFormat")
    var loc = Qt.locale(Commons.I18n.formatLocale)
    return f ? d.toLocaleDateString(loc, f) : d.toLocaleDateString(loc, Locale.ShortFormat)
  }

  function luminance(c) {
    return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
  }

  readonly property bool dark: luminance(Commons.Color.background) < 0.45

  // ----------------------------------------------------------------- color
  readonly property color accent: Commons.Color.accent
  // Accent for fills (buttons, toggles): Windows uses the darker accent in
  // light mode and the lighter one in dark mode.
  readonly property color accentFill: accent
  readonly property color accentHover: Qt.rgba(accent.r, accent.g, accent.b, 0.9)
  readonly property color accentPressed: Qt.rgba(accent.r, accent.g, accent.b, 0.8)
  // Text on an accent fill.
  readonly property color onAccent: luminance(accent) > 0.5 ? "#000000" : "#FFFFFF"

  readonly property color text: dark ? "#FFFFFF" : Qt.rgba(0, 0, 0, 0.894)
  readonly property color textSecondary: dark ? Qt.rgba(1, 1, 1, 0.786) : Qt.rgba(0, 0, 0, 0.62)
  readonly property color textTertiary: dark ? Qt.rgba(1, 1, 1, 0.545) : Qt.rgba(0, 0, 0, 0.447)
  readonly property color textDisabled: dark ? Qt.rgba(1, 1, 1, 0.363) : Qt.rgba(0, 0, 0, 0.361)

  // Base surfaces.
  readonly property color mica: dark ? "#202020" : "#F3F3F3"
  readonly property color layer: dark ? Qt.rgba(58 / 255, 58 / 255, 58 / 255, 0.30) : Qt.rgba(1, 1, 1, 0.5)
  readonly property color solid: dark ? "#2C2C2C" : "#F9F9F9"
  readonly property color solidHigh: dark ? "#323232" : "#FFFFFF"
  readonly property color card: dark ? Qt.rgba(1, 1, 1, 0.051) : Qt.rgba(1, 1, 1, 0.70)
  readonly property color cardSecondary: dark ? Qt.rgba(1, 1, 1, 0.031) : Qt.rgba(246 / 255, 246 / 255, 246 / 255, 0.5)

  // Acrylic: the flyouts, Start, Quick Settings, notification centre.
  // Hyprland blurs what lies behind these layers (see hypr/winarchy.lua).
  // 0 = reduced transparency (solid), from Settings > Personalization.
  readonly property real transparency: Prefs.get("transparency") === false ? 0 : 1.0
  readonly property color acrylic: dark
    ? Qt.rgba(36 / 255, 36 / 255, 36 / 255, 1 - 0.12 * transparency)
    : Qt.rgba(243 / 255, 243 / 255, 243 / 255, 1 - 0.14 * transparency)
  readonly property color acrylicStart: dark
    ? Qt.rgba(32 / 255, 32 / 255, 32 / 255, 1 - 0.14 * transparency)
    : Qt.rgba(238 / 255, 241 / 255, 246 / 255, 1 - 0.16 * transparency)
  readonly property color flyoutFooter: dark ? Qt.rgba(0, 0, 0, 0.18) : Qt.rgba(0, 0, 0, 0.035)

  // Subtle fills: hover and press on transparent controls.
  readonly property color subtleHover: dark ? Qt.rgba(1, 1, 1, 0.061) : Qt.rgba(0, 0, 0, 0.037)
  readonly property color subtlePressed: dark ? Qt.rgba(1, 1, 1, 0.042) : Qt.rgba(0, 0, 0, 0.024)
  readonly property color subtleSelected: dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)

  // Control fills: buttons, text boxes, untoggled tiles.
  readonly property color control: dark ? Qt.rgba(1, 1, 1, 0.061) : Qt.rgba(1, 1, 1, 0.70)
  readonly property color controlHover: dark ? Qt.rgba(1, 1, 1, 0.084) : Qt.rgba(249 / 255, 249 / 255, 249 / 255, 0.5)
  readonly property color controlPressed: dark ? Qt.rgba(1, 1, 1, 0.033) : Qt.rgba(249 / 255, 249 / 255, 249 / 255, 0.3)
  readonly property color controlStrong: dark ? Qt.rgba(1, 1, 1, 0.545) : Qt.rgba(0, 0, 0, 0.447)
  readonly property color inputActive: dark ? Qt.rgba(30 / 255, 30 / 255, 30 / 255, 0.7) : "#FFFFFF"

  // Strokes.
  readonly property color stroke: dark ? Qt.rgba(1, 1, 1, 0.083) : Qt.rgba(0, 0, 0, 0.078)
  readonly property color strokeCard: dark ? Qt.rgba(0, 0, 0, 0.10) : Qt.rgba(0, 0, 0, 0.058)
  readonly property color strokeSurface: dark ? Qt.rgba(117 / 255, 117 / 255, 117 / 255, 0.40) : Qt.rgba(117 / 255, 117 / 255, 117 / 255, 0.40)
  readonly property color strokeFlyout: dark ? Qt.rgba(0, 0, 0, 0.20) : Qt.rgba(0, 0, 0, 0.058)
  readonly property color strokeControlBottom: dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.16)
  readonly property color divider: dark ? Qt.rgba(1, 1, 1, 0.083) : Qt.rgba(0, 0, 0, 0.078)

  readonly property color shadow: dark ? Qt.rgba(0, 0, 0, 0.55) : Qt.rgba(0, 0, 0, 0.22)
  readonly property color danger: dark ? "#FF99A4" : "#C42B1C"
  readonly property color closeHover: "#C42B1C"
  readonly property color success: dark ? "#6CCB5F" : "#0F7B0F"
  readonly property color caution: dark ? "#FCE100" : "#9D5D00"

  // ------------------------------------------------------------ geometry
  readonly property int radiusControl: 4
  readonly property int radiusOverlay: 8
  readonly property int radiusStart: 8
  readonly property int taskbarHeight: Style.bar.sizeHorizontal

  // The edge the taskbar is on, as the shell itself has it. Flyouts and menus
  // open away from it.
  property string barPosition: "bottom"
  readonly property bool barTop: barPosition === "top"
  property FileView _shellConfig: FileView {
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/omarchy/shell.json"
    blockLoading: true
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try { win.barPosition = String((JSON.parse(text()).bar || {}).position || "top") } catch (e) {}
    }
  }

  // The camera notch in a taskbar at the top of `screen`: { width, height } in
  // logical pixels, or null. Omarchy's platform package lists the panels that
  // have one, in panel pixels, but not always how wide it is: Apple's are
  // about 370 px on the MacBook Pro. [bar] notch-width in
  // ~/.config/omarchy/shell.toml (logical pixels) corrects it.
  readonly property int usualNotchWidth: 370
  property var _cutouts: []
  property FileView _cutoutsFile: FileView {
    path: "/usr/share/omarchy-platform/display-cutouts.json"
    blockLoading: true
    printErrors: false
    onLoaded: {
      try { win._cutouts = JSON.parse(text()).panels || [] } catch (e) { win._cutouts = [] }
    }
  }
  function notchFor(screen) {
    var monitor = screen && win.barTop ? Hyprland.monitorFor(screen) : null
    if (!monitor || !(monitor.scale > 0)) return null
    for (var i = 0; i < win._cutouts.length; i++) {
      var p = win._cutouts[i]
      if (!p || !(p.top > 0) || String(monitor.name).indexOf(p.connector) !== 0) continue
      if (p.width !== monitor.width || p.height !== monitor.height) continue
      return {
        width: Style.bar.notchWidth > 0 ? Style.bar.notchWidth : Math.ceil((p.cutoutWidth || win.usualNotchWidth) / monitor.scale),
        height: Math.ceil(p.top / monitor.scale)
      }
    }
    return null
  }

  // ---------------------------------------------------------- typography
  // Segoe UI Variable when the user has it installed (it is not shipped),
  // then Inter, then the system sans.
  readonly property string fontFamily: {
    var families = Qt.fontFamilies()
    var prefs = ["Segoe UI Variable Text", "Segoe UI Variable", "Segoe UI", "Inter Variable", "Inter", "Noto Sans", "Adwaita Sans"]
    for (var i = 0; i < prefs.length; i++) {
      if (families.indexOf(prefs[i]) >= 0) return prefs[i]
    }
    return "sans-serif"
  }
  readonly property string displayFamily: {
    var families = Qt.fontFamilies()
    if (families.indexOf("Segoe UI Variable Display") >= 0) return "Segoe UI Variable Display"
    return fontFamily
  }
  // Follows `omarchy display text size`; 1.0 at the default 12px base.
  readonly property real textScale: Math.max(0.75, Style.fontScale)
  function px(n) { return Math.round(n * textScale) }

  // Fluent type ramp (logical px at 100%).
  readonly property int caption: px(12)
  readonly property int body: px(14)
  readonly property int bodyLarge: px(18)
  readonly property int subtitle: px(20)
  readonly property int title: px(28)
  readonly property int display: px(68)

  readonly property FontLoader iconsRegular: FontLoader { source: Qt.resolvedUrl("fonts/FluentSystemIcons-Regular.ttf") }
  readonly property FontLoader iconsFilled: FontLoader { source: Qt.resolvedUrl("fonts/FluentSystemIcons-Filled.ttf") }

  function glyph(name) { return Icons.glyph(name) }
  function iconFamily(filled) { return filled ? iconsFilled.name : iconsRegular.name }

  // ---------------------------------------------------------------- motion
  // Fluent: decelerate in (0.1, 0.9, 0.2, 1), accelerate out.
  readonly property var decelerate: [0.1, 0.9, 0.2, 1.0, 1, 1]
  readonly property var accelerate: [0.7, 0.0, 1.0, 0.5, 1, 1]
  function duration(ms) { return Style.duration(ms) }
}

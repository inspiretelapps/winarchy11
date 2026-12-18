import QtQuick
import Quickshell
import Quickshell.Io
import "../../winarchy-common"
import ".."

Column {
  id: page
  property var settings: null
  property var tr: null
  width: parent ? parent.width : 0
  spacing: Win.px(4)

  SectionTitle { text: page.tr.t("Vision"); topPadding: 0 }
  SettingCard {
    icon: "text_font_size"
    title: page.tr.t("Text size")
    description: page.tr.t("Text everywhere: the shell, apps and terminals (%1 px)").arg(textSize.value)
    last: false
    Slider {
      width: Win.px(220)
      anchors.verticalCenter: parent.verticalCenter
      value: (textSize.value - 9) / 11
      onReleased: function(v) { var px = Math.round(9 + v * 11); textSize.value = px; page.settings.run(["omarchy-display-text-size", String(px)]) }
    }
  }
  Probe {
    id: textSize
    command: ["omarchy-display-text-size"]
    property int value: 12
    onDone: function(t) { var m = /Text size:\s*(\d+)/i.exec(t); if (m) value = parseInt(m[1]) }
  }
  SettingCard {
    icon: "zoom_in"
    title: page.tr.t("Magnifier")
    description: page.tr.t("Zoom in around the pointer")
    first: false
    last: false
    ToggleSwitch {
      anchors.verticalCenter: parent.verticalCenter
      checked: zoom.on
      onToggled: function(on) { zoom.on = on; page.settings.run(["hyprctl", "keyword", "cursor:zoom_factor", on ? "2" : "1"]) }
    }
  }
  Probe {
    id: zoom
    command: ["hyprctl", "getoption", "cursor:zoom_factor", "-j"]
    property bool on: false
    onDone: function(t) { try { on = Number(JSON.parse(t).float) > 1.01 } catch (e) {} }
  }
  SettingCard {
    icon: "color"
    title: page.tr.t("Transparency effects")
    description: page.tr.t("Solid menus and panels are easier to read")
    first: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("transparency") !== false; onToggled: function(on) { Prefs.set("transparency", on) } }
  }

  SectionTitle { text: page.tr.t("Motion") }
  SettingCard {
    icon: "sparkle"
    title: page.tr.t("Animation effects")
    description: page.tr.t("Animations, blur and shadows. Off also makes the desktop lighter on slow graphics.")
    ToggleSwitch {
      anchors.verticalCenter: parent.verticalCenter
      checked: anim.on
      onToggled: function(on) { anim.on = on; page.settings.run(["omarchy-toggle-animations", on ? "on" : "off"]) }
    }
  }
  Probe {
    id: anim
    command: ["hyprctl", "getoption", "animations:enabled", "-j"]
    property bool on: true
    onDone: function(t) { try { var o = JSON.parse(t); on = o.bool !== undefined ? !!o.bool : !!o.int } catch (e) {} }
  }
}

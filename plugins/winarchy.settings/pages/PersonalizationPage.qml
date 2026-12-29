import QtQuick
import Quickshell
import "../../winarchy-common"
import ".."

Column {
  id: page
  property var settings: null
  property var tr: null
  width: parent ? parent.width : 0
  spacing: Win.px(4)

  // Preview: the wallpaper with a little window and taskbar on it.
  Rectangle {
    width: parent.width
    height: Win.px(200)
    radius: Win.radiusOverlay
    color: Win.card
    border.width: 1
    border.color: Win.strokeCard
    Rectangle {
      id: shot
      x: Win.px(20); y: Win.px(20)
      width: Win.px(256); height: Win.px(160)
      radius: Win.radiusOverlay
      clip: true
      color: Win.solid
      Image { anchors.fill: parent; source: current.text ? "file://" + current.text : ""; sourceSize: Qt.size(512, 320); fillMode: Image.PreserveAspectCrop; asynchronous: true }
      Rectangle { x: parent.width * 0.2; y: parent.height * 0.2; width: parent.width * 0.5; height: parent.height * 0.5; radius: 4; color: Win.solid; border.width: 1; border.color: Win.stroke }
      Rectangle { y: Win.barTop ? 0 : parent.height - height; width: parent.width; height: Win.px(14); color: Win.acrylic }
    }
    Column {
      anchors.left: shot.right
      anchors.leftMargin: Win.px(24)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Win.px(10)
      Label { text: page.tr.t("Select a theme to apply"); strong: true }
      Row {
        spacing: Win.px(10)
        Repeater {
          model: [
            { value: "light", name: page.tr.t("Light"), bg: "#F3F3F3", fg: "#0067C0" },
            { value: "dark", name: page.tr.t("Dark"), bg: "#202020", fg: "#60CDFF" },
            { value: "auto", name: page.tr.t("Auto"), bg: "#8A8A8A", fg: "#FFFFFF" }
          ]
          delegate: Column {
            required property var modelData
            spacing: Win.px(4)
            Rectangle {
              width: Win.px(84); height: Win.px(56)
              radius: Win.radiusOverlay
              color: modelData.bg
              border.width: appearance.value === modelData.value ? 2 : 1
              border.color: appearance.value === modelData.value ? Win.accent : Win.stroke
              Rectangle { anchors.centerIn: parent; width: parent.width * 0.5; height: Win.px(6); radius: 3; color: modelData.fg }
              MouseArea { anchors.fill: parent; onClicked: { appearance.value = modelData.value; page.settings.run(["winarchy", "theme", modelData.value]) } }
            }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; font.pixelSize: Win.caption }
          }
        }
      }
    }
  }
  QtObject { id: appearance; property string value: Prefs.get("appearance") || "dark" }
  Probe { id: current; command: ["readlink", "-f", Quickshell.env("HOME") + "/.local/state/omarchy/current/background"] }

  SectionTitle { text: page.tr.t("Background") }
  Rectangle {
    width: parent.width
    height: bgFlow.implicitHeight + bgButtons.height + Win.px(44)
    radius: Win.radiusControl + 1
    color: Win.card
    border.width: 1
    border.color: Win.strokeCard
    Flow {
      id: bgFlow
      x: Win.px(16); y: Win.px(16)
      width: parent.width - Win.px(32)
      spacing: Win.px(8)
      Repeater {
        model: backgrounds.showAll ? backgrounds.files : backgrounds.files.slice(0, backgrounds.few)
        delegate: Rectangle {
          required property string modelData
          width: Win.px(128); height: Win.px(80)
          radius: Win.radiusControl
          clip: true
          color: Win.solid
          border.width: current.text === modelData ? 2 : 0
          border.color: Win.accent
          Image { anchors.fill: parent; anchors.margins: parent.border.width; source: "file://" + modelData; sourceSize: Qt.size(256, 160); fillMode: Image.PreserveAspectCrop; asynchronous: true }
          MouseArea { anchors.fill: parent; onClicked: { page.settings.run(["omarchy-theme-bg-set", modelData]); bgLater.restart() } }
        }
      }
    }
    Row {
      id: bgButtons
      anchors { left: parent.left; bottom: parent.bottom; margins: Win.px(16) }
      spacing: Win.px(8)
      Button { text: page.tr.t("Browse photos"); onClicked: page.settings.run(["omarchy-theme-bg-install"]) }
      Button {
        visible: backgrounds.files.length > backgrounds.few
        text: backgrounds.showAll ? page.tr.t("Show fewer") : page.tr.t("Show all") + " (" + backgrounds.files.length + ")"
        onClicked: backgrounds.showAll = !backgrounds.showAll
      }
    }
  }
  // The theme's own pictures first, then the Windows ones, then every other
  // theme's. Links resolve to the picture itself, so the one in use can be
  // marked, and the same picture in two themes shows once (same checksum).
  Probe {
    id: backgrounds
    readonly property int few: 24
    property bool showAll: false
    command: ["sh", "-c", "state=\"$HOME/.local/state/omarchy/current\"; own=\"$HOME/.config/omarchy/backgrounds/$(cat \"$state/theme.name\")\"; "
      + "find -L \"$state/theme/backgrounds\" \"$own\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) -size -102400k -printf '%f\\t%p\\n' 2>/dev/null | head -n 2000 "
      + "| awk -F'\\t' '{ rank = $1 !~ /--/ ? 0 : $1 ~ /^win(dows|archy)-11/ ? 1 : 2; print rank \"\\t\" $0 }' | sort -t\"$(printf '\\t')\" -k1,1n -k2,2 "
      + "| cut -f3 | tr '\\n' '\\0' | xargs -0 -r realpath -z -- | xargs -0 -r md5sum | awk '!seen[$1]++ { print substr($0, 35) }'"]
    property var files: text ? text.split("\n") : []
  }
  Timer { id: bgLater; interval: 800; onTriggered: current.refresh() }

  SectionTitle { text: page.tr.t("Colors") }
  SettingCard {
    icon: "color"
    title: page.tr.t("Transparency effects")
    description: page.tr.t("Windows and surfaces appear translucent")
    last: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("transparency") !== false; onToggled: function(on) { Prefs.set("transparency", on) } }
  }
  SettingCard {
    icon: "window"
    title: page.tr.t("Window corners")
    first: false
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: corners.text || "theme"
      options: [{ text: page.tr.t("Rounded"), value: "rounded" }, { text: page.tr.t("Square"), value: "sharp" }, { text: page.tr.t("Theme default"), value: "theme" }]
      onChosen: function(v) { page.settings.run(["omarchy-hyprland-corners", v]); cornersLater.restart() }
    }
  }
  Probe { id: corners; command: ["omarchy-hyprland-corners"] }
  Timer { id: cornersLater; interval: 600; onTriggered: corners.refresh() }

  SectionTitle { text: page.tr.t("Taskbar") }
  SettingCard {
    icon: "window"
    title: page.tr.t("Taskbar position")
    description: page.tr.t("At the top it is as low as the camera notch, and a click on the notch opens Search or Start")
    last: false
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: Win.barTop ? "top" : "bottom"
      options: [{ text: page.tr.t("Bottom"), value: "bottom" }, { text: page.tr.t("Top"), value: "top" }]
      onChosen: function(v) { page.settings.run(["winarchy", "taskbar", v]); alignLater.restart() }
    }
  }
  SettingCard {
    icon: "apps_list"
    visible: Quickshell.screens.some(function(s) { return Win.notchFor(s) !== null })
    title: page.tr.t("Start button")
    description: page.tr.t("When off, a click on the camera notch opens Start")
    first: false
    last: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("showStart") !== false; onToggled: function(on) { Prefs.set("showStart", on) } }
  }
  SettingCard {
    icon: "apps_list"
    visible: !Win.barTop
    title: page.tr.t("Taskbar alignment")
    first: false
    last: false
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: alignment.text === "left" ? "left" : "center"
      options: [{ text: page.tr.t("Center"), value: "center" }, { text: page.tr.t("Left"), value: "left" }]
      onChosen: function(v) { page.settings.run(["omarchy", "bar", "move", "winarchy.taskbar", "--section", v, "--index", "0"]); alignLater.restart() }
    }
  }
  Probe { id: alignment; command: ["sh", "-c", "jq -r '.bar.layout | to_entries[] | select(.value | map(.id) | index(\"winarchy.taskbar\")) | .key' \"$HOME/.config/omarchy/shell.json\""] }
  Timer { id: alignLater; interval: 800; onTriggered: alignment.refresh() }
  SettingCard {
    icon: "search"
    title: page.tr.t("Search")
    first: false
    last: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("showSearch") !== false; onToggled: function(on) { Prefs.set("showSearch", on) } }
  }
  SettingCard {
    icon: "tab_desktop_multiple"
    title: page.tr.t("Task view")
    first: false
    last: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("showTaskView") !== false; onToggled: function(on) { Prefs.set("showTaskView", on) } }
  }
  SettingCard {
    icon: "square_multiple"
    title: page.tr.t("Desktop indicator")
    description: page.tr.t("Numbered desktops at the left end of the taskbar, or on the right beside the hidden icons")
    first: false
    last: false
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: Prefs.get("desktopIndicator") === true ? Prefs.get("desktopIndicatorSide") : "off"
      options: [{ text: page.tr.t("Off"), value: "off" }, { text: page.tr.t("Left"), value: "left" }, { text: page.tr.t("Right"), value: "right" }]
      onChosen: function(v) { page.settings.run(["winarchy", "desktop-indicator", v]) }
    }
  }
  SettingCard {
    icon: "desktop"
    title: page.tr.t("Desktop icons")
    description: page.tr.t("Show Home, This PC and Recycle Bin on the desktop")
    first: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("showDesktopIcons") !== false; onToggled: function(on) { Prefs.set("showDesktopIcons", on) } }
  }

  SectionTitle { text: page.tr.t("Start") }
  SettingCard {
    icon: "document"
    title: page.tr.t("Show recommended files")
    description: page.tr.t("Recently opened files appear in Start")
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("showRecommended") !== false; onToggled: function(on) { Prefs.set("showRecommended", on) } }
  }

  SectionTitle { text: page.tr.t("Desktop mode") }
  SettingCard {
    icon: "window_apps"
    title: page.tr.t("Windows mode")
    description: page.tr.t("Floating windows, this taskbar and Windows shortcuts. Omarchy mode brings back tiling, the top bar, the dock and Omarchy's shortcuts, exactly as you had them.")
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Switch to Omarchy mode"); onClicked: page.settings.inTerminal("winarchy mode omarchy") }
  }
}

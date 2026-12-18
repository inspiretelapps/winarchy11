import QtQuick
import Quickshell
import "../winarchy-common"

// Search results: a categorised list on the left with the best match on
// top, and the selected result's details and actions on the right.
Item {
  id: res
  property var start: null
  readonly property real pad: Win.px(24)
  property int selected: 0
  readonly property var results: start.results
  readonly property var current: results.length > 0 ? results[Math.min(selected, results.length - 1)] : null

  // Enter never sends the query to the web on its own: the web row runs only
  // when clicked, or when the arrow keys moved onto it.
  property bool userMoved: false
  onResultsChanged: { selected = 0; userMoved = false }

  function move(d) {
    if (results.length === 0) return
    userMoved = true
    selected = (selected + d + results.length) % results.length
    list.positionViewAtIndex(selected, ListView.Contain)
  }
  function activateSelected() {
    if (current && current.kind === "web" && !userMoved) return
    start.activate(current)
  }

  function heading(i) {
    if (i === 0) return start.strings.t("bestMatch")
    var k = results[i].kind
    if (results[i - 1].kind === k && i - 1 !== 0) return ""
    return k === "app" ? start.strings.t("apps") : k === "setting" ? start.strings.t("settings")
      : k === "folder" ? start.strings.t("folders") : k === "file" ? start.strings.t("documents") : start.strings.t("web")
  }
  function typeName(r) {
    if (!r) return ""
    return r.kind === "app" ? start.strings.t("app") : r.kind === "setting" ? start.strings.t("setting")
      : r.kind === "folder" ? start.strings.t("folder") : r.kind === "file" ? start.strings.t("file") : start.strings.t("web")
  }
  function iconOf(r) {
    if (!r) return ""
    if (r.kind === "app") return start.iconFor(r.entry)
    return ""
  }
  function glyphOf(r) {
    if (!r) return ""
    if (r.kind === "setting") return r.setting.icon || "settings"
    if (r.kind === "web") return "globe"
    return ""
  }
  function subtitle(r) {
    if (!r) return ""
    if (r.kind === "file" || r.kind === "folder") return r.path.replace(start.home, "~")
    if (r.kind === "app") return r.entry.genericName || r.entry.comment || ""
    return ""
  }

  Label {
    visible: res.results.length <= 1 && res.start.query.trim().length > 0
    anchors.centerIn: parent
    text: res.start.strings.t("noResults").arg(res.start.query)
    secondary: true
  }

  ListView {
    id: list
    x: res.pad
    width: Math.round(parent.width * 0.52)
    height: parent.height - Win.px(16)
    clip: true
    model: res.results
    boundsBehavior: Flickable.StopAtBounds
    delegate: Column {
      id: rowCol
      required property var modelData
      required property int index
      width: list.width
      readonly property string head: res.heading(index)
      Label {
        visible: rowCol.head !== ""
        height: Win.px(32)
        x: Win.px(8)
        text: rowCol.head
        strong: true
        font.pixelSize: Win.caption + 1
      }
      SubtleButton {
        id: item
        width: parent.width
        height: rowCol.index === 0 ? Win.px(64) : Win.px(40)
        checked: rowCol.index === res.selected
        onClicked: res.start.activate(rowCol.modelData)
        onHoveredChanged: if (hovered) res.selected = rowCol.index
        Rectangle {
          visible: item.checked
          width: Win.px(3); height: Win.px(16); radius: 2
          color: Win.accent
          anchors.verticalCenter: parent.verticalCenter
        }
        Image {
          id: icon
          x: Win.px(12)
          anchors.verticalCenter: parent.verticalCenter
          readonly property real s: rowCol.index === 0 ? Win.px(32) : Win.px(20)
          width: s; height: s
          sourceSize: Qt.size(64, 64)
          source: res.iconOf(rowCol.modelData)
          visible: source.toString() !== ""
          asynchronous: true
        }
        FileIcon {
          anchors.centerIn: icon
          visible: rowCol.modelData.kind === "file" || rowCol.modelData.kind === "folder"
          path: rowCol.modelData.path || ""
          folder: rowCol.modelData.kind === "folder"
          size: rowCol.index === 0 ? Win.px(30) : Win.px(20)
        }
        FluentIcon {
          anchors.centerIn: icon
          visible: !icon.visible && rowCol.modelData.kind !== "file" && rowCol.modelData.kind !== "folder"
          name: res.glyphOf(rowCol.modelData)
          size: rowCol.index === 0 ? Win.px(26) : Win.px(18)
          color: rowCol.modelData.kind === "setting" ? Win.accent : Win.text
        }
        Column {
          anchors.left: icon.right
          anchors.leftMargin: Win.px(12)
          anchors.right: parent.right
          anchors.rightMargin: Win.px(8)
          anchors.verticalCenter: parent.verticalCenter
          Label {
            width: parent.width
            text: rowCol.modelData.kind === "web" ? res.start.strings.t("webRow").arg(rowCol.modelData.name) : rowCol.modelData.name
            strong: rowCol.index === 0
          }
          Label {
            visible: rowCol.index === 0
            width: parent.width
            text: res.typeName(rowCol.modelData)
            secondary: true
            font.pixelSize: Win.caption
          }
        }
      }
    }
  }

  // Details of the selected result.
  Rectangle {
    id: detail
    anchors.left: list.right
    anchors.leftMargin: Win.px(12)
    anchors.right: parent.right
    anchors.rightMargin: res.pad
    height: Math.min(parent.height - Win.px(16), Win.px(420))
    radius: Win.radiusOverlay
    color: Win.card
    border.width: 1
    border.color: Win.strokeCard
    visible: !!res.current

    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      y: Win.px(32)
      width: parent.width - Win.px(32)
      spacing: Win.px(8)
      Item {
        width: parent.width
        height: Win.px(64)
        Image {
          id: bigIcon
          anchors.centerIn: parent
          width: Win.px(64); height: Win.px(64)
          sourceSize: Qt.size(128, 128)
          source: res.iconOf(res.current)
          visible: source.toString() !== ""
        }
        FileIcon {
          anchors.centerIn: parent
          visible: !!res.current && (res.current.kind === "file" || res.current.kind === "folder")
          path: res.current && res.current.path ? res.current.path : ""
          folder: !!res.current && res.current.kind === "folder"
          size: Win.px(56)
        }
        FluentIcon {
          anchors.centerIn: parent
          visible: !bigIcon.visible && !!res.current && res.current.kind !== "file" && res.current.kind !== "folder"
          name: res.glyphOf(res.current)
          size: Win.px(48)
          color: Win.accent
        }
      }
      Label {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: res.current ? (res.current.kind === "web" ? res.current.name : res.current.name) : ""
        font.pixelSize: Win.subtitle
        wrapMode: Text.Wrap
        maximumLineCount: 2
      }
      Label {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: res.typeName(res.current)
        secondary: true
      }
      Label {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: res.subtitle(res.current)
        secondary: true
        font.pixelSize: Win.caption
        wrapMode: Text.WrapAnywhere
        maximumLineCount: 3
      }
      Item { width: 1; height: Win.px(8) }
      Divider { width: parent.width }
      Repeater {
        model: {
          var r = res.current
          if (!r) return []
          var acts = [{ text: res.start.strings.t("open"), icon: "open", go: function() { res.start.activate(r) } }]
          if (r.kind === "app") {
            var id = r.entry.id
            acts.push({ text: Prefs.isStartPinned(id) ? res.start.strings.t("unpinStart") : res.start.strings.t("pinStart"), icon: "pin", go: function() { Prefs.toggleStartPin(id) } })
            acts.push({ text: Prefs.isTaskbarPinned(id) ? res.start.strings.t("unpinTaskbar") : res.start.strings.t("pinTaskbar"), icon: "pin", go: function() { Prefs.toggleTaskbarPin(id) } })
          } else if (r.kind === "file" || r.kind === "folder") {
            acts.push({ text: res.start.strings.t("openLocation"), icon: "folder_open", go: function() { res.start.openLocation(r.path) } })
            acts.push({ text: res.start.strings.t("copyPath"), icon: "copy", go: function() { res.start.copyText(r.path) } })
          }
          return acts
        }
        delegate: MenuItem {
          required property var modelData
          width: parent.width
          text: modelData.text
          icon: modelData.icon
          onClicked: modelData.go()
        }
      }
    }
  }
}

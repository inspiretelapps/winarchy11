import QtQuick
import Quickshell
import "../winarchy-common"

// Start's home page: Pinned (six columns, three rows a page, paged with
// dots like Windows) and Recommended.
Item {
  id: page
  property var start: null

  readonly property real pad: Win.px(32)
  readonly property int columns: 6
  readonly property int rows: 3
  readonly property real cellW: Math.floor((width - 2 * pad + Win.px(8)) / columns)
  readonly property real cellH: Win.px(84)
  readonly property int perPage: columns * rows
  readonly property int pageCount: Math.max(1, Math.ceil(start.pinnedEntries.length / perPage))
  property int pinPage: 0

  // Header: Pinned ......... [All apps >]
  Label {
    id: pinnedTitle
    x: page.pad + Win.px(20)
    y: 0
    height: Win.px(28)
    text: page.start.strings.t("pinned")
    strong: true
  }
  PillButton {
    anchors.right: parent.right
    anchors.rightMargin: page.pad + Win.px(20)
    anchors.verticalCenter: pinnedTitle.verticalCenter
    text: page.start.strings.t("allApps")
    onClicked: page.start.page = "all"
  }

  // The pinned grid, one page at a time.
  Item {
    id: gridArea
    x: page.pad - Win.px(4)
    anchors.top: pinnedTitle.bottom
    anchors.topMargin: Win.px(12)
    width: page.columns * page.cellW
    height: page.rows * page.cellH
    clip: true

    WheelHandler {
      onWheel: function(e) {
        var d = e.angleDelta.y
        if (d < 0 && page.pinPage < page.pageCount - 1) page.pinPage++
        else if (d > 0 && page.pinPage > 0) page.pinPage--
      }
    }

    Grid {
      id: grid
      columns: page.columns
      y: -page.pinPage * page.rows * page.cellH
      Behavior on y { NumberAnimation { duration: Win.duration(250); easing.type: Easing.Bezier; easing.bezierCurve: Win.decelerate } }
      Repeater {
        model: page.start.pinnedEntries
        delegate: AppTile {
          required property var modelData
          required property int index
          entry: modelData
          tileIndex: index
          start: page.start
          width: page.cellW
          height: page.cellH
        }
      }
    }
  }

  // Page dots.
  Column {
    visible: page.pageCount > 1
    anchors.left: gridArea.right
    anchors.leftMargin: Win.px(4)
    anchors.verticalCenter: gridArea.verticalCenter
    spacing: Win.px(6)
    Repeater {
      model: page.pageCount
      Rectangle {
        required property int index
        width: Win.px(6); height: width; radius: width / 2
        color: index === page.pinPage ? Win.text : Win.textTertiary
        MouseArea { anchors.fill: parent; anchors.margins: -Win.px(4); onClicked: page.pinPage = parent.index }
      }
    }
  }

  // Recommended.
  Item {
    visible: Prefs.get("showRecommended")
    anchors.top: gridArea.bottom
    anchors.topMargin: Win.px(24)
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom

    Label {
      id: recTitle
      x: page.pad + Win.px(20)
      height: Win.px(28)
      text: page.start.strings.t("recommended")
      strong: true
    }

    Label {
      visible: page.start.recentFiles.length === 0
      anchors.top: recTitle.bottom
      anchors.topMargin: Win.px(24)
      anchors.horizontalCenter: parent.horizontalCenter
      text: page.start.strings.t("noRecommended")
      secondary: true
    }

    Grid {
      anchors.top: recTitle.bottom
      anchors.topMargin: Win.px(8)
      x: page.pad
      columns: 2
      columnSpacing: Win.px(8)
      rowSpacing: Win.px(2)
      Repeater {
        model: page.start.recentFiles.slice(0, 6)
        delegate: SubtleButton {
          id: rec
          required property var modelData
          width: (page.width - 2 * page.pad - Win.px(8)) / 2
          height: Win.px(56)
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: function(m) {
            if (m.button === Qt.RightButton) recMenu.popup(rec, m.x, m.y, [
              { text: page.start.strings.t("open"), icon: "open", action: function() { page.start.openPath(rec.modelData.path) } },
              { text: page.start.strings.t("openLocation"), icon: "folder_open", action: function() { page.start.openLocation(rec.modelData.path) } },
              { text: page.start.strings.t("copyPath"), icon: "copy", action: function() { page.start.copyText(rec.modelData.path) } }
            ])
            else page.start.openPath(modelData.path)
          }
          FileIcon {
            id: recIcon
            x: Win.px(16)
            anchors.verticalCenter: parent.verticalCenter
            size: Win.px(30)
            path: rec.modelData.path
            folder: rec.modelData.mime === "inode/directory"
            mime: rec.modelData.mime
          }
          Column {
            anchors.left: recIcon.right
            anchors.leftMargin: Win.px(12)
            anchors.right: parent.right
            anchors.rightMargin: Win.px(8)
            anchors.verticalCenter: parent.verticalCenter
            Label { width: parent.width; text: rec.modelData.name; font.pixelSize: Win.caption + 1 }
            Label { width: parent.width; text: page.start.ago(rec.modelData.modified); secondary: true; font.pixelSize: Win.caption }
          }
        }
      }
    }
  }

  ContextMenu { id: recMenu; menuWidth: Win.px(220) }
}

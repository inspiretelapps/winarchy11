import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../winarchy-common"

// The right end of a Windows 11 taskbar: the hidden-icons chevron, the
// network / volume / battery group that opens Quick Settings, the clock and
// date that open the notification centre (with an unread badge), and the
// Show Desktop sliver at the very edge.
BarWidget {
  id: root
  moduleName: "winarchy.tray"
  implicitWidth: row.implicitWidth
  implicitHeight: barSize

  BarLock { widget: root }

  Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  readonly property var shellRef: root.bar ? root.bar.shell : null

  function toggleOverlay(id, payload) {
    var json = JSON.stringify(payload || {})
    var shell = root.shellRef
    if (shell && typeof shell.toggle === "function" && shell.toggle(id, json)) return
    root.bar.run("omarchy-shell shell toggle " + Util.shellQuote(id) + " " + Util.shellQuote(json))
  }

  // The clock ticks on the minute.
  property date now: new Date()
  Timer {
    interval: 1000 * (60 - new Date().getSeconds()) + 50
    running: true
    repeat: true
    onTriggered: { root.now = new Date(); interval = 60000 }
  }
  readonly property var locale: Qt.locale(Commons.I18n.formatLocale)

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    spacing: Win.px(2)

    // Hidden icons
    SubtleButton {
      id: chevron
      visible: SystemTray.items.values.length > 0
      width: Win.px(28)
      height: Win.px(40)
      anchors.verticalCenter: parent.verticalCenter
      checked: hiddenIcons.visible
      onClicked: hiddenIcons.visible = !hiddenIcons.visible
      FluentIcon {
        anchors.centerIn: parent
        name: "chevron_up"
        size: Win.px(14)
        rotation: hiddenIcons.visible ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: Win.duration(150) } }
      }
    }

    // Network, volume, battery: one hover target, like Windows.
    SubtleButton {
      id: quick
      height: Win.px(40)
      width: quickRow.implicitWidth + Win.px(20)
      anchors.verticalCenter: parent.verticalCenter
      acceptedButtons: Qt.LeftButton | Qt.MiddleButton
      onClicked: function(m) {
        if (m.button === Qt.MiddleButton) Sys.toggleMute()
        else root.toggleOverlay("winarchy.quicksettings", {})
      }
      onHoveredChanged: {
        if (!root.bar) return
        if (hovered) root.bar.showTooltip(quick, root.quickTooltip())
        else root.bar.hideTooltip(quick)
      }
      WheelHandler {
        onWheel: function(e) { Sys.setVolume(Sys.volume + (e.angleDelta.y > 0 ? 0.02 : -0.02)) }
      }
      Row {
        id: quickRow
        anchors.centerIn: parent
        spacing: Win.px(10)
        // The Wi-Fi fan is wide and low, so it needs a bigger box than the speaker.
        FluentIcon { name: Sys.networkIcon; size: Win.px(Sys.networkIcon.indexOf("wifi") === 0 ? 20 : 16); anchors.verticalCenter: parent.verticalCenter }
        FluentIcon { name: Sys.volumeIcon; size: Win.px(16); anchors.verticalCenter: parent.verticalCenter }
        FluentIcon {
          visible: Sys.hasBattery
          name: Sys.batteryIcon
          size: Win.px(16)
          anchors.verticalCenter: parent.verticalCenter
        }
      }
    }

    // Clock, date and notifications.
    SubtleButton {
      id: clock
      height: Win.px(40)
      width: clockRow.implicitWidth + Win.px(20)
      anchors.verticalCenter: parent.verticalCenter
      onClicked: root.toggleOverlay("winarchy.notifcenter", {})
      onHoveredChanged: {
        if (!root.bar) return
        if (hovered) root.bar.showTooltip(clock, root.now.toLocaleDateString(root.locale, Locale.LongFormat))
        else root.bar.hideTooltip(clock)
      }
      Row {
        id: clockRow
        anchors.centerIn: parent
        spacing: Win.px(10)
        Column {
          anchors.verticalCenter: parent.verticalCenter
          Label {
            anchors.right: parent.right
            text: Win.formatTime(root.now)
            font.pixelSize: Win.caption
          }
          Label {
            anchors.right: parent.right
            text: Win.formatDate(root.now)
            font.pixelSize: Win.caption
          }
        }
        // The bell, with the unread count.
        Item {
          width: Win.px(18)
          height: Win.px(18)
          anchors.verticalCenter: parent.verticalCenter
          FluentIcon {
            anchors.centerIn: parent
            name: Sys.dnd ? "alert_snooze" : "alert"
            size: Win.px(16)
            visible: Notes.unread === 0
          }
          Rectangle {
            visible: Notes.unread > 0
            anchors.centerIn: parent
            width: Math.max(Win.px(18), badge.implicitWidth + Win.px(8))
            height: Win.px(18)
            radius: height / 2
            color: Win.accent
            Label {
              id: badge
              anchors.centerIn: parent
              text: Notes.unread > 99 ? "99+" : String(Notes.unread)
              color: Win.onAccent
              font.pixelSize: Win.px(11)
              strong: true
            }
          }
        }
      }
    }

    // Show Desktop: the thin strip at the edge.
    Item {
      width: Win.px(12)
      height: root.barSize
      property alias mouseArea: peek
      signal clicked(var mouse)
      onClicked: root.bar.run("winarchy show-desktop")
      MouseArea {
        id: peek
        anchors.fill: parent
        hoverEnabled: true
        onContainsMouseChanged: {
          if (!root.bar) return
          if (containsMouse) root.bar.showTooltip(peek, tr.t("showDesktop"))
          else root.bar.hideTooltip(peek)
        }
      }
      Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Win.px(4)
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: Win.px(16)
        color: Win.textTertiary
        opacity: peek.containsMouse ? 1 : 0
      }
    }
  }

  function quickTooltip() {
    var lines = []
    lines.push(Sys.online ? tr.t("network").arg(Sys.networkName) : tr.t("noNetwork"))
    lines.push(Sys.muted ? tr.t("muted") : tr.t("volume").arg(Math.round(Sys.volume * 100)))
    if (Sys.hasBattery) lines.push((Sys.charging ? tr.t("batteryCharging") : tr.t("battery")).arg(Sys.batteryPercent))
    return lines.join("\n")
  }

  // ------------------------------------------------------- hidden icons
  PopupWindow {
    id: hiddenIcons
    color: "transparent"
    grabFocus: true
    readonly property real pad: Win.px(16)
    readonly property int columns: Math.min(5, Math.max(1, SystemTray.items.values.length))
    implicitWidth: columns * Win.px(40) + Win.px(16) + 2 * pad
    implicitHeight: Math.ceil(SystemTray.items.values.length / columns) * Win.px(40) + Win.px(16) + 2 * pad
    anchor.item: chevron
    anchor.rect.x: chevron.width / 2 - implicitWidth / 2
    anchor.rect.y: -implicitHeight + pad - Win.px(8)
    anchor.rect.width: 1
    anchor.rect.height: 1

    Surface {
      x: hiddenIcons.pad
      y: hiddenIcons.pad
      width: parent.width - 2 * hiddenIcons.pad
      height: parent.height - 2 * hiddenIcons.pad
      elevation: 16
      Grid {
        anchors.centerIn: parent
        columns: hiddenIcons.columns
        Repeater {
          model: SystemTray.items
          delegate: SubtleButton {
            id: trayButton
            required property var modelData
            width: Win.px(40)
            height: Win.px(40)
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: function(m) {
              if (m.button === Qt.RightButton || modelData.onlyMenu) {
                if (modelData.hasMenu) {
                  var p = trayButton.mapToItem(null, m.x, m.y)
                  modelData.display(hiddenIcons, p.x, p.y)
                }
              } else if (m.button === Qt.MiddleButton) {
                modelData.secondaryActivate()
              } else {
                hiddenIcons.visible = false
                modelData.activate()
              }
            }
            onHoveredChanged: {
              if (!root.bar) return
              var tip = modelData.tooltipTitle || modelData.title || modelData.id
              if (hovered && tip) root.bar.showTooltip(trayButton, tip)
              else root.bar.hideTooltip(trayButton)
            }
            Image {
              anchors.centerIn: parent
              width: Win.px(16)
              height: Win.px(16)
              sourceSize: Qt.size(32, 32)
              source: modelData.icon
              smooth: true
            }
          }
        }
      }
    }
  }
}

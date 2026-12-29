import QtQuick
import Quickshell
import qs.Commons as Commons
import "../winarchy-common"

// Windows 11's notification centre: notifications grouped by app in one card,
// the date and a month calendar in a card beneath, both above the clock.
// Notifications come from Omarchy's own notification daemon (its history on
// disk); clearing here hides them from this list without touching the daemon.
Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property bool calendarOpen: true

  readonly property string pluginId: (root.manifest && root.manifest.id) || "winarchy.notifcenter"

  Commons.Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  function open(payloadJson) {
    Sys.refresh()
    calendar.reset()
    now.restart()
    root.nowMs = Date.now()
    root.opened = true
    Notes.markSeen()
  }
  function close() { root.opened = false }
  function dismiss() {
    root.close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  property real nowMs: Date.now()
  Timer { id: now; interval: 30000; repeat: true; running: root.opened; onTriggered: root.nowMs = Date.now() }

  function when(ts) {
    var ms = (Number(ts) || 0) * 1000
    var diff = (root.nowMs - ms) / 1000
    var locale = Qt.locale(Commons.I18n.formatLocale)
    if (diff < 60) return tr.t("now")
    if (diff < 3600) return tr.tn("minutes", Math.floor(diff / 60)).arg(Math.floor(diff / 60))
    var d = new Date(ms)
    if (d.toDateString() === new Date(root.nowMs).toDateString()) return Win.formatTime(d)
    return Win.formatDate(d) + " " + Win.formatTime(d)
  }

  function iconFor(entry) {
    var candidates = [entry.appIcon, String(entry.app || "").toLowerCase().replace(/\s+/g, "-"), String(entry.app || "").toLowerCase()]
    for (var i = 0; i < candidates.length; i++) {
      var c = candidates[i]
      if (!c) continue
      if (c.charAt(0) === "/") return "file://" + c
      if (c.indexOf("file://") === 0) return c
      var p = Win.appIcon([c]) || Quickshell.iconPath(c, true)
      if (p.length > 0) return p
    }
    var entries = DesktopEntries.applications.values
    var app = String(entry.app || "").toLowerCase()
    for (var j = 0; j < entries.length && app; j++) {
      if (String(entries[j].name).toLowerCase() === app) {
        var q = Win.appIcon([entries[j].icon]) || Quickshell.iconPath(entries[j].icon, true)
        if (q.length > 0) return q
      }
    }
    return ""
  }

  // Clicking a notification opens the app it came from, like Windows.
  function openApp(entry) {
    var app = String(entry.app || "").toLowerCase()
    var entries = DesktopEntries.applications.values
    for (var j = 0; j < entries.length && app; j++) {
      var e = entries[j]
      if (String(e.name).toLowerCase() === app || String(e.id).toLowerCase() === app) {
        root.dismiss()
        e.execute()
        return
      }
    }
  }

  readonly property real cardW: Win.px(360)
  readonly property real gap: Win.px(12)
  readonly property real calendarH: Win.px(48) + (root.calendarOpen ? calendar.implicitHeight + Win.px(16) : 0)

  Flyout {
    id: flyout
    open: root.opened
    align: "right"
    bare: true
    namespace: "winarchy-notifcenter"
    cardWidth: root.cardW
    cardHeight: 10000
    onDismissed: root.dismiss()

    Item {
      id: stack
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: root.dismiss()

      // A click in the empty space above the cards dismisses, as outside.
      MouseArea { anchors.fill: parent; onPressed: root.dismiss() }

      // ---------------------------------------------------- notifications
      Surface {
        id: notifCard
        width: parent.width
        color: Win.acrylic
        readonly property real wanted: Win.px(52) + Math.max(Win.px(120), list.contentHeight + Win.px(12))
        height: Math.min(wanted, stack.height - calCard.height - root.gap)
        // The date is next to the taskbar, the notifications beyond it.
        y: Win.barTop ? calCard.height + root.gap : calCard.y - root.gap - height
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Item {
          id: notifHead
          width: parent.width
          height: Win.px(52)
          Label {
            x: Win.px(16)
            anchors.verticalCenter: parent.verticalCenter
            text: tr.t("notifications")
            strong: true
          }
          Row {
            anchors.right: parent.right
            anchors.rightMargin: Win.px(10)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Win.px(4)
            SubtleButton {
              visible: Notes.entries.length > 0
              height: Win.px(28)
              width: clearLabel.implicitWidth + Win.px(16)
              onClicked: Notes.clearAll()
              Label { id: clearLabel; anchors.centerIn: parent; text: tr.t("clearAll"); font.pixelSize: Win.caption }
            }
            SubtleButton {
              width: Win.px(32); height: Win.px(28)
              checked: Sys.dnd
              onClicked: Sys.setDnd(!Sys.dnd)
              FluentIcon { anchors.centerIn: parent; name: Sys.dnd ? "alert_snooze" : "alert"; filled: Sys.dnd; size: Win.px(16); color: Sys.dnd ? Win.accent : Win.text }
            }
          }
        }

        Column {
          visible: Notes.entries.length === 0
          anchors.centerIn: list
          spacing: Win.px(4)
          Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Sys.dnd ? tr.t("dndOn") : tr.t("noNew")
            secondary: true
          }
          Label {
            visible: Sys.dnd
            anchors.horizontalCenter: parent.horizontalCenter
            text: tr.t("dndHint")
            secondary: true
            font.pixelSize: Win.caption
          }
        }

        ListView {
          id: list
          anchors.top: notifHead.bottom
          anchors.bottom: parent.bottom
          anchors.bottomMargin: Win.px(12)
          x: Win.px(12)
          width: parent.width - Win.px(24)
          clip: true
          spacing: Win.px(12)
          boundsBehavior: Flickable.StopAtBounds
          model: Notes.groups
          delegate: Column {
            id: group
            required property var modelData
            width: list.width
            spacing: Win.px(4)

            Item {
              width: parent.width
              height: Win.px(28)
              HoverHandler { id: groupHover }
              Image {
                id: groupIcon
                x: Win.px(4)
                anchors.verticalCenter: parent.verticalCenter
                width: Win.px(16); height: Win.px(16)
                sourceSize: Qt.size(32, 32)
                source: root.iconFor(group.modelData.items[0])
                visible: status === Image.Ready
              }
              FluentIcon {
                anchors.centerIn: groupIcon
                visible: !groupIcon.visible
                name: "alert"
                size: Win.px(14)
                color: Win.textSecondary
              }
              Label {
                anchors.left: groupIcon.right
                anchors.leftMargin: Win.px(8)
                anchors.verticalCenter: parent.verticalCenter
                text: group.modelData.app
                font.pixelSize: Win.caption
              }
              SubtleButton {
                visible: groupHover.hovered
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Win.px(24); height: Win.px(24)
                onClicked: Notes.clearApp(group.modelData.app)
                FluentIcon { anchors.centerIn: parent; name: "dismiss"; size: Win.px(12) }
              }
            }

            Repeater {
              model: group.modelData.items.slice(0, 5)
              delegate: Rectangle {
                id: card
                required property var modelData
                width: group.width
                height: cardCol.implicitHeight + Win.px(24)
                radius: Win.radiusOverlay
                color: cardMouse.containsMouse ? Qt.tint(Win.solid, Win.subtleHover) : Win.solid
                border.width: 1
                border.color: Win.stroke

                MouseArea {
                  id: cardMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  onClicked: root.openApp(card.modelData)
                }
                Column {
                  id: cardCol
                  x: Win.px(14)
                  y: Win.px(12)
                  width: parent.width - Win.px(28) - Win.px(28)
                  spacing: Win.px(2)
                  Label {
                    width: parent.width
                    text: card.modelData.summary || ""
                    strong: true
                    elide: Text.ElideRight
                  }
                  Label {
                    width: parent.width
                    visible: text !== ""
                    text: String(card.modelData.body || "").replace(/<[^>]*>/g, "")
                    secondary: true
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    font.pixelSize: Win.caption + 1
                  }
                  Label {
                    text: root.when(card.modelData.ts)
                    color: Win.textTertiary
                    font.pixelSize: Win.caption
                    topPadding: Win.px(2)
                  }
                }
                SubtleButton {
                  visible: cardMouse.containsMouse || hovered
                  anchors.right: parent.right
                  anchors.top: parent.top
                  anchors.margins: Win.px(8)
                  width: Win.px(24); height: Win.px(24)
                  onClicked: Notes.dismiss(card.modelData.key)
                  FluentIcon { anchors.centerIn: parent; name: "dismiss"; size: Win.px(12) }
                }
              }
            }
          }
        }
      }

      // --------------------------------------------------------- calendar
      Surface {
        id: calCard
        width: parent.width
        y: Win.barTop ? 0 : parent.height - height
        height: root.calendarH
        color: Win.acrylic
        clip: true
        Behavior on height { NumberAnimation { duration: Win.duration(160); easing.type: Easing.Bezier; easing.bezierCurve: Win.decelerate } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        SubtleButton {
          id: dateHead
          width: parent.width
          height: Win.px(48)
          radius: Win.radiusOverlay
          onClicked: root.calendarOpen = !root.calendarOpen
          Label {
            x: Win.px(16)
            anchors.verticalCenter: parent.verticalCenter
            text: new Date(root.nowMs).toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), "dddd, MMMM d")
            strong: true
          }
          FluentIcon {
            anchors.right: parent.right
            anchors.rightMargin: Win.px(18)
            anchors.verticalCenter: parent.verticalCenter
            name: root.calendarOpen !== Win.barTop ? "chevron_down" : "chevron_up"
            size: Win.px(12)
          }
        }
        Divider {
          visible: root.calendarOpen
          anchors.top: dateHead.bottom
          width: parent.width
        }
        Calendar {
          id: calendar
          visible: root.calendarOpen
          tr: tr
          anchors.top: dateHead.bottom
          anchors.topMargin: Win.px(8)
          x: Win.px(12)
          width: parent.width - Win.px(24)
        }
      }
    }
  }
}

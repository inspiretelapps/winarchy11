import QtQuick
import Quickshell
import qs.Commons as Commons
import "../winarchy-common"
import "../winarchy-common/Panels.js" as Panels
import "../winarchy-common/SettingsIndex.js" as SettingsIndex

// Winarchy Settings (Win + I): a real window with Windows 11's sidebar of
// categories and a page for each. Every control reads the system's actual
// state and changes it through Omarchy's own commands (or the standard Linux
// tool where Omarchy has none); nothing here is decoration.
//
// Payload: {"page": "system" | "bluetooth" | ..., "section": "..."}.
Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property string page: "system"
  property string section: ""
  property string search: ""

  readonly property string pluginId: (root.manifest && root.manifest.id) || "winarchy.settings"

  Commons.Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  function open(payloadJson) {
    var payload = {}
    try { payload = JSON.parse(payloadJson || "{}") || {} } catch (e) { payload = {} }
    if (payload.page) root.page = String(payload.page)
    root.section = String(payload.section || "")
    root.opened = true
  }
  function close() { root.opened = false }
  function dismiss() {
    root.close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  // Helpers the pages share.
  function run(argv) { Quickshell.execDetached(argv) }
  function inTerminal(command) { Quickshell.execDetached(["omarchy-launch-floating-terminal-with-presentation", command]) }
  function openPanel(id, payload) {
    Quickshell.execDetached(Panels.command(id, payload))
  }

  FloatingWindow {
    id: win
    visible: root.opened
    title: tr.t("Settings")
    implicitWidth: Win.px(1060)
    implicitHeight: Win.px(720)
    minimumSize: Qt.size(Win.px(700), Win.px(480))
    color: Win.mica
    onVisibleChanged: if (!visible && root.opened) root.dismiss()

    Item {
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: if (root.search) root.search = ""

      // ------------------------------------------------------- sidebar
      Item {
        id: sidebar
        width: Win.px(300)
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        Row {
          id: account
          x: Win.px(16)
          y: Win.px(16)
          spacing: Win.px(14)
          Avatar { size: Win.px(64) }
          Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Win.px(2)
            Label { text: userName.value; font.pixelSize: Win.body + 1; strong: true }
            Label { text: tr.t("Local account"); secondary: true; font.pixelSize: Win.caption }
          }
        }

        SearchBox {
          id: find
          x: Win.px(16)
          anchors.top: account.bottom
          anchors.topMargin: Win.px(20)
          width: parent.width - Win.px(32)
          height: Win.px(34)
          placeholder: tr.t("Find a setting")
          text: root.search
          onTextChanged: root.search = text
          onAccepted: {
            var hits = SettingsIndex.search(root.search)
            if (hits.length > 0) { root.page = hits[0].page; root.section = hits[0].section || ""; root.search = "" }
          }
        }

        ListView {
          id: nav
          anchors.top: find.bottom
          anchors.topMargin: Win.px(12)
          anchors.bottom: parent.bottom
          x: Win.px(8)
          width: parent.width - Win.px(16)
          clip: true
          spacing: Win.px(2)
          model: root.search ? SettingsIndex.search(root.search) : SettingsIndex.pages
          delegate: SubtleButton {
            id: navItem
            required property var modelData
            width: nav.width
            height: Win.px(38)
            checked: !root.search && root.page === modelData.page
            onClicked: { root.page = modelData.page; root.section = modelData.section || ""; root.search = "" }
            Rectangle {
              visible: navItem.checked
              width: Win.px(3); height: Win.px(16); radius: 2
              color: Win.accent
              anchors.verticalCenter: parent.verticalCenter
            }
            FluentIcon {
              id: navIcon
              x: Win.px(14)
              anchors.verticalCenter: parent.verticalCenter
              name: navItem.modelData.icon
              size: Win.px(16)
              color: navItem.checked ? Win.accent : Win.text
              filled: navItem.checked
            }
            Label {
              anchors.left: navIcon.right
              anchors.leftMargin: Win.px(16)
              anchors.verticalCenter: parent.verticalCenter
              text: tr.t(navItem.modelData.name)
            }
          }
        }
      }

      // ------------------------------------------------------- content
      Flickable {
        id: content
        anchors.left: sidebar.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        contentHeight: pageColumn.implicitHeight + Win.px(48)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
          id: pageColumn
          x: Win.px(24)
          y: Win.px(20)
          width: Math.min(content.width - Win.px(56), Win.px(1000))
          spacing: Win.px(4)

          Label {
            text: {
              for (var i = 0; i < SettingsIndex.pages.length; i++)
                if (SettingsIndex.pages[i].page === root.page) return tr.t(SettingsIndex.pages[i].name)
              return ""
            }
            font.pixelSize: Win.title
            font.weight: Font.DemiBold
            bottomPadding: Win.px(16)
          }

          Loader {
            width: parent.width
            active: root.opened
            source: {
              var files = { system: "SystemPage", bluetooth: "DevicesPage", network: "NetworkPage",
                            personalization: "PersonalizationPage", apps: "AppsPage", accounts: "AccountsPage",
                            time: "TimePage", accessibility: "AccessibilityPage", privacy: "PrivacyPage", update: "UpdatePage" }
              return "pages/" + (files[root.page] || "SystemPage") + ".qml"
            }
            onLoaded: { item.settings = root; item.tr = tr; content.contentY = 0 }
          }
        }
      }
    }
  }

  QtObject {
    id: userName
    property string value: {
      var u = Quickshell.env("USER") || ""
      return u.charAt(0).toUpperCase() + u.slice(1)
    }
  }
}

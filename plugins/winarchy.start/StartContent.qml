import QtQuick
import Quickshell
import qs.Commons
import "../winarchy-common"
import "../winarchy-common/Power.js" as Power

// What the Start card holds: the search box, the current page (Start, All
// apps or search results) and the account / power footer.
Item {
  id: content
  property var start: null

  readonly property real pad: Win.px(32)
  readonly property real footerHeight: Win.px(64)

  function reset() { startPage.pinPage = 0 }
  function focusSearch() { search.input.forceActiveFocus() }

  // Keys typed anywhere go to search; arrows and Enter drive the results.
  Keys.priority: Keys.BeforeItem

  SearchBox {
    id: search
    x: content.pad
    y: content.pad
    width: parent.width - 2 * content.pad
    height: Win.px(36)
    pill: false
    placeholder: content.start.strings.t("searchPlaceholder")
    text: content.start.query
    onTextChanged: if (content.start.query !== text) content.start.query = text
    onEscaped: {
      if (content.start.query) content.start.query = ""
      else if (content.start.page === "all") content.start.page = "start"
      else content.start.dismiss()
    }
    onAccepted: {
      if (content.start.page === "search") results.activateSelected()
    }
    input.Keys.onDownPressed: if (content.start.page === "search") results.move(1)
    input.Keys.onUpPressed: if (content.start.page === "search") results.move(-1)
    input.Keys.onTabPressed: if (content.start.page === "search") results.move(1)
  }

  Item {
    id: pages
    anchors.top: search.bottom
    anchors.topMargin: Win.px(20)
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: footer.top

    StartPage {
      id: startPage
      anchors.fill: parent
      start: content.start
      visible: opacity > 0
      opacity: content.start.page === "start" ? 1 : 0
      Behavior on opacity { enabled: content.start.opened; NumberAnimation { duration: Win.duration(120) } }
    }
    AllApps {
      id: allApps
      anchors.fill: parent
      start: content.start
      visible: opacity > 0
      opacity: content.start.page === "all" ? 1 : 0
      Behavior on opacity { enabled: content.start.opened; NumberAnimation { duration: Win.duration(120) } }
    }
    SearchResults {
      id: results
      anchors.fill: parent
      start: content.start
      visible: content.start.page === "search"
    }
  }

  // Account and power.
  Rectangle {
    id: footer
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: content.footerHeight
    color: Win.flyoutFooter
    bottomLeftRadius: Win.radiusStart
    bottomRightRadius: Win.radiusStart
    Divider { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right }

    SubtleButton {
      id: account
      x: content.pad + Win.px(20) - Win.px(12)
      anchors.verticalCenter: parent.verticalCenter
      height: Win.px(40)
      width: accountRow.implicitWidth + Win.px(24)
      onClicked: accountMenu.popup(account, 0, 0, [
        { text: content.start.strings.t("accountSettings"), icon: "settings", action: function() { content.start.toggleOther("winarchy.settings", { page: "accounts" }) } },
        { text: content.start.strings.t("lock"), icon: "lock_closed", action: function() { content.start.power(Power.lock) } },
        { text: content.start.strings.t("signOut"), icon: "sign_out", action: function() { content.start.power(Power.signOut) } }
      ])
      Row {
        id: accountRow
        anchors.centerIn: parent
        spacing: Win.px(12)
        Avatar { size: Win.px(32); anchors.verticalCenter: parent.verticalCenter }
        Label {
          text: userName.value
          anchors.verticalCenter: parent.verticalCenter
        }
      }
    }

    SubtleButton {
      id: powerButton
      anchors.right: parent.right
      anchors.rightMargin: content.pad + Win.px(8)
      anchors.verticalCenter: parent.verticalCenter
      width: Win.px(40)
      height: Win.px(40)
      onClicked: powerMenu.popup(powerButton, -Win.px(80), 0, [
        { text: content.start.strings.t("lock"), icon: "lock_closed", action: function() { content.start.power(Power.lock) } },
        { text: content.start.strings.t("sleep"), icon: "weather_moon", action: function() { content.start.power(Power.sleep) } },
        { text: content.start.strings.t("shutDown"), icon: "power", action: function() { content.start.power(Power.shutDown) } },
        { text: content.start.strings.t("restart"), icon: "arrow_clockwise", action: function() { content.start.power(Power.restart) } }
      ])
      FluentIcon { anchors.centerIn: parent; name: "power"; size: Win.px(16) }
    }
  }

  ContextMenu { id: accountMenu; menuWidth: Win.px(240) }
  ContextMenu { id: powerMenu; menuWidth: Win.px(180) }

  // The account's display name: the full name from the passwd entry, else
  // the login name with a capital.
  QtObject {
    id: userName
    property string value: {
      var u = Quickshell.env("USER") || ""
      return u.charAt(0).toUpperCase() + u.slice(1)
    }
  }
}

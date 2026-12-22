import QtQuick
import qs.Commons as Commons
import "../plugins/io.github.sirjul1337.lock-explorer/designs"
import "../plugins/io.github.inspiretelapps.winarchy/plugins/winarchy-common" as W

// Windows 11's lock screen, as a design for Lock Screen Explorer. First the
// wallpaper with the time and date; a key, a click or the first letter of the
// password blurs it and brings up the sign-in: picture, name, password box.
//
// Only the drawing is here. LockInput and the plugin take the password, check
// it and unlock; a design that fails to load is replaced by the plugin's own.
DesignBase {
  id: lock
  inputItem: input
  flashOnFail: false
  mediaStripAtBottom: true

  readonly property color ink: "#FFFFFF"
  property bool asked: false
  readonly property bool signIn: !snapshotMode && (asked || passwordText.length > 0 || errorState || authenticatingPassword || fido2Active)

  function ask() {
    if (inputBlocked) return
    asked = true
    forcePasswordFocus()
  }
  function leave() { if (passwordText.length === 0 && !authenticatingPassword && !errorState) asked = false }
  onScreenAwakeChanged: if (!screenAwake) leave()
  // A failure that clears itself leaves the box up for the next try.
  onErrorStateChanged: if (errorState) asked = true

  // Back to the clock when nobody types, as on Windows.
  Timer {
    id: idle
    interval: 30000
    running: lock.asked && lock.animating && lock.passwordText.length === 0 && !lock.authenticatingPassword
    onTriggered: lock.leave()
  }

  // ------------------------------------------------------------ wallpaper
  property real veil: signIn ? 1 : 0
  Behavior on veil { NumberAnimation { duration: W.Win.duration(260); easing.type: Easing.OutCubic } }

  Wallpaper {
    anchors.fill: parent
    lock: lock
    blur: 0
    dim: 0
    vignetteTop: 0.28
    vignetteMiddle: 0.04
    vignetteBottom: 0.22
  }
  // The blurred one over it, so the change is a fade and not a blur worked out
  // again for every frame.
  Wallpaper {
    anchors.fill: parent
    lock: lock
    visible: lock.veil > 0
    opacity: lock.veil
    blur: 0.9
    dim: 0
    contrast: 0
    vignetteTop: 0.3
    vignetteMiddle: 0.26
    vignetteBottom: 0.3
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onClicked: { var dark = lock.inputBlocked; lock.wakeRequested(); if (!dark) lock.ask() }
    onPositionChanged: { lock.wakeRequested(); if (lock.asked) idle.restart() }
  }

  component Words: Text {
    textFormat: Text.PlainText
    color: lock.ink
    font.family: W.Win.fontFamily
    font.pixelSize: W.Win.body
    horizontalAlignment: Text.AlignHCenter
  }

  // ---------------------------------------------------------------- clock
  Column {
    id: clock
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(lock.height * 0.085) - lock.veil * W.Win.px(60)
    opacity: 1 - lock.veil
    visible: opacity > 0
    spacing: -W.Win.px(6)

    Words {
      anchors.horizontalCenter: parent.horizontalCenter
      // The taskbar clock's format, without the AM/PM, which Windows leaves out here.
      text: lock.hideTime ? "" : W.Win.formatTime(lock.now).replace(/\s*[AaPp]\.?\s?[Mm]\.?\s*/, "")
      font.family: W.Win.displayFamily
      font.pixelSize: W.Win.px(116)
      font.weight: Font.DemiBold
      font.letterSpacing: -2
    }
    Words {
      anchors.horizontalCenter: parent.horizontalCenter
      // The locale's own order of day and month, without the year.
      readonly property string order: lock.dateLocale.dateFormat(Locale.LongFormat)
      readonly property bool regional: String(Commons.I18n.formatLocale).slice(0, 2) === String(lock.language).slice(0, 2)
      readonly property string format: {
        var f = regional ? Qt.locale(Commons.I18n.formatLocale).dateFormat(Locale.LongFormat) : order
        return f.indexOf("MMMM") >= 0 && f.indexOf("MMMM") < f.search(/(^|[^d])d{1,2}([^d]|$)/) ? "dddd, MMMM d" : "dddd, d MMMM"
      }
      text: lock.date(format)
      font.pixelSize: W.Win.px(24)
      font.weight: Font.DemiBold
    }
  }

  // -------------------------------------------------------------- sign-in
  Column {
    id: signInColumn
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(lock.height * 0.24) + (1 - lock.veil) * W.Win.px(40)
    // Faded rather than hidden: the password field in it keeps the keyboard
    // all along, so a password typed straight at the clock is not lost.
    opacity: lock.veil
    spacing: 0

    Item {
      anchors.horizontalCenter: parent.horizontalCenter
      width: W.Win.px(192); height: width
      Avatar {
        anchors.fill: parent
        visible: lock.hasAvatar
        lock: lock
        shadow: false
      }
      Rectangle {
        anchors.fill: parent
        visible: !lock.hasAvatar
        radius: width / 2
        color: "#4A4A4A"
        W.FluentIcon { anchors.centerIn: parent; name: "person"; size: parent.width * 0.5; color: "#D0D0D0" }
      }
    }

    Item { width: 1; height: W.Win.px(18) }
    Words {
      anchors.horizontalCenter: parent.horizontalCenter
      text: String(lock.fullName || "").replace(/[<>]/g, "").trim().substring(0, 60) || lock.displayName
      font.family: W.Win.displayFamily
      font.pixelSize: W.Win.px(30)
      font.weight: Font.DemiBold
    }
    Item { width: 1; height: W.Win.px(22) }

    Item {
      anchors.horizontalCenter: parent.horizontalCenter
      width: W.Win.px(296)
      height: W.Win.px(36)

      Rectangle {
        id: box
        anchors.fill: parent
        opacity: lock.authenticatingPassword || lock.errorState ? 0 : 1
        radius: W.Win.radiusControl
        color: Qt.rgba(0.12, 0.12, 0.12, 0.72)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.16)
        clip: true
        // The line under a Windows text box that has the keyboard.
        Rectangle {
          anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
          anchors.margins: 1
          height: 2
          radius: 1
          color: W.Win.accent
        }

        LockInput {
          id: input
          lock: lock
          anchors.fill: parent
          anchors.leftMargin: W.Win.px(11)
          anchors.rightMargin: buttons.width + W.Win.px(6)
          verticalAlignment: TextInput.AlignVCenter
          color: lock.ink
          font.family: W.Win.fontFamily
          font.pixelSize: lock.passwordVisible ? W.Win.body : W.Win.px(11)
          font.letterSpacing: lock.passwordVisible ? 0 : 2

          // These open the sign-in from the clock and dismiss the message
          // after a wrong password, so they are not typed then.
          Keys.forwardTo: [opener]
          onAccepted: if (lock.errorState) lock.clearFailureRequested()
        }
        Words {
          anchors.left: input.left
          anchors.verticalCenter: parent.verticalCenter
          visible: input.text.length === 0
          text: lock.fido2Active ? (lock.fido2Status || lock.tr("Waiting for your key…")) : lock.tr("Password")
          color: Qt.rgba(1, 1, 1, 0.62)
        }

        Row {
          id: buttons
          anchors.right: parent.right
          anchors.rightMargin: W.Win.px(4)
          anchors.verticalCenter: parent.verticalCenter
          BoxButton {
            visible: lock.passwordText.length > 0 && lock.showPasswordToggle && lock.allowPasswordToggle && !lock.fido2Active
            icon: lock.passwordVisible ? "eye_off" : "eye"
            onClicked: lock.togglePasswordVisible()
          }
          BoxButton { icon: "arrow_right"; onClicked: input.accepted() }
        }
      }

      // Checking: Windows' ring of dots in place of the box.
      Item {
        id: ring
        anchors.centerIn: parent
        width: W.Win.px(32); height: width
        visible: lock.authenticatingPassword
        Repeater {
          model: 5
          Item {
            id: dot
            required property int index
            anchors.fill: parent
            rotation: -index * 22
            Rectangle {
              anchors.horizontalCenter: parent.horizontalCenter
              width: W.Win.px(4); height: width; radius: width / 2
              color: lock.ink
              opacity: 1 - dot.index * 0.16
            }
          }
        }
        RotationAnimation on rotation {
          running: ring.visible && lock.animating
          from: 0; to: 360; duration: 1100; loops: Animation.Infinite
        }
      }

      Words {
        anchors.centerIn: parent
        visible: lock.errorState && !lock.authenticatingPassword
        text: lock.language.slice(0, 2) === "en" && /^Authentication failed/.test(lock.failureMessage)
          ? "The password is incorrect. Try again." : lock.failureMessage
      }
    }

    Item { width: 1; height: W.Win.px(14) }
    Item {
      anchors.horizontalCenter: parent.horizontalCenter
      width: W.Win.px(420)
      height: W.Win.px(32)
      Rectangle {
        anchors.centerIn: parent
        visible: lock.errorState && !lock.authenticatingPassword
        width: W.Win.px(120); height: parent.height
        radius: W.Win.radiusControl
        color: Qt.rgba(1, 1, 1, okMouse.containsMouse ? 0.24 : 0.16)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
        Words { anchors.centerIn: parent; text: "OK" }
        MouseArea {
          id: okMouse
          anchors.fill: parent
          enabled: lock.signIn && parent.visible
          hoverEnabled: true
          onClicked: { lock.wakeRequested(); lock.clearFailureRequested(); lock.forcePasswordFocus() }
        }
      }
      Words {
        anchors.centerIn: parent
        visible: !lock.errorState && !lock.authenticatingPassword && text.length > 0
        text: lock.capsLock && lock.showCapsBadge ? lock.tr("Caps Lock is on")
          : lock.fingerprintConfigured && lock.showAuthIcons ? lock.fingerprintHint(lock.tr("Touch the fingerprint reader")) : ""
        color: Qt.rgba(1, 1, 1, 0.86)
      }
    }

    // Sign-in options: only the ones set up on this computer.
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      visible: lock.showAuthIcons && (lock.faceConfigured || lock.fido2Configured)
      spacing: W.Win.px(8)
      BoxButton { big: true; icon: "key"; visible: lock.faceConfigured || lock.fido2Configured; chosen: !lock.fido2Active; onClicked: lock.passwordRequested() }
      BoxButton { big: true; icon: "camera"; visible: lock.faceConfigured; onClicked: lock.faceRequested() }
      BoxButton { big: true; icon: "shield"; visible: lock.fido2Configured; chosen: lock.fido2Active; onClicked: lock.fido2Requested() }
    }
  }

  Item {
    id: opener
    Keys.onPressed: function(event) {
      var opens = event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === Qt.Key_Enter
      if (lock.inputBlocked || lock.authenticatingPassword || lock.passwordText.length > 0) return
      if (lock.errorState && (opens || event.key === Qt.Key_Escape)) {
        lock.wakeRequested()
        lock.clearFailureRequested()
        event.accepted = true
      } else if (!lock.signIn && opens) {
        lock.wakeRequested()
        lock.ask()
        event.accepted = true
      } else if (lock.signIn && event.key === Qt.Key_Escape && !lock.fido2Active) {
        lock.wakeRequested()
        lock.leave()
        event.accepted = true
      } else if (lock.asked) idle.restart()
    }
  }

  component BoxButton: Rectangle {
    id: boxButton
    property string icon: ""
    property bool big: false
    property bool chosen: false
    signal clicked()
    width: W.Win.px(big ? 48 : 28)
    height: W.Win.px(big ? 36 : 28)
    radius: W.Win.radiusControl
    color: Qt.rgba(1, 1, 1, boxMouse.pressed ? 0.08 : boxMouse.containsMouse ? 0.16 : chosen ? 0.12 : 0)
    border.width: chosen ? 1 : 0
    border.color: Qt.rgba(1, 1, 1, 0.4)
    W.FluentIcon { anchors.centerIn: parent; name: boxButton.icon; size: W.Win.px(boxButton.big ? 20 : 16); color: lock.ink }
    MouseArea {
      id: boxMouse
      anchors.fill: parent
      enabled: lock.signIn && !lock.authenticatingPassword && !(lock.errorState && !boxButton.big)
      hoverEnabled: true
      onClicked: { lock.wakeRequested(); boxButton.clicked(); lock.forcePasswordFocus() }
    }
  }

  // ----------------------------------------------- bottom right: the status
  Row {
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.rightMargin: W.Win.px(28)
    // Above the plugin's own sleep and shut down buttons when those are on.
    anchors.bottomMargin: W.Win.px(lock.powerActions ? 72 : 24)
    visible: !lock.snapshotMode
    spacing: W.Win.px(18)

    Words {
      anchors.verticalCenter: parent.verticalCenter
      visible: (lock.foreignLayout || lock.layoutSwitchable) && lock.showLayoutBadge
      text: lock.keyboardLayout
      MouseArea { anchors.fill: parent; anchors.margins: -W.Win.px(6); enabled: lock.layoutSwitchable; onClicked: { lock.wakeRequested(); lock.layoutSwitchRequested() } }
    }
    W.FluentIcon { anchors.verticalCenter: parent.verticalCenter; name: W.Sys.networkIcon; size: W.Win.px(name.indexOf("wifi") === 0 ? 24 : 20); color: lock.ink }
    W.FluentIcon { anchors.verticalCenter: parent.verticalCenter; visible: W.Sys.hasBattery; name: W.Sys.batteryIcon; size: W.Win.px(20); color: lock.ink }
  }
}

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Ui

// A Fluent flyout over the desktop: Start, search, Quick Settings, the
// notification centre. A transparent layer that leaves the taskbar's
// reserved strip free (so the taskbar stays clickable), with one acrylic
// card in it that rises into place (or drops, from a taskbar at the top) and
// fades. A click outside the card or
// Escape dismisses it.
OverlayWindow {
  id: flyout

  property bool open: false
  // Where the card sits along the taskbar's edge: "center", "left" or "right".
  property string align: "center"
  property real cardWidth: 400
  property real cardHeight: 400
  property real margin: Win.px(12)
  property real radius: Win.radiusOverlay
  property color cardColor: Win.acrylic
  property bool grabsKeyboard: true
  property string namespace: "winarchy-flyout"
  property bool bare: false
  property real rise: Win.px(28)
  // Quick: there at once on opening, with only a short slide into place.
  property bool quick: false
  default property alias content: card.content
  readonly property alias card: card

  signal dismissed()

  // Stay mapped through the closing animation.
  property bool closing: false
  shown: open || closing
  onOpenChanged: {
    if (!open) { closing = true; closeTimer.restart() }
    else { closing = false; closeTimer.stop() }
  }
  Timer { id: closeTimer; interval: Win.duration(130) + 20; onTriggered: flyout.closing = false }

  exclusionMode: ExclusionMode.Normal
  // Give the keyboard back at once on closing, not after the animation.
  shownKeyboardFocus: !open ? WlrKeyboardFocus.None : grabsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
  WlrLayershell.namespace: namespace

  // OverlayWindow keeps its content hidden until the surface covers the whole
  // screen, or for 250 ms. This one stops at the taskbar, so it would always
  // wait: show it as soon as it has its width and scale on the focused screen.
  readonly property bool placed: surfaceReady && scaleReady && !!targetScreen && width === targetScreen.width
  onPlacedChanged: if (placed) Qt.callLater(function() { if (flyout.placed) flyout.revealFallbackReady = true })

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    onPressed: flyout.dismissed()
  }

  Surface {
    id: card
    width: Math.min(flyout.cardWidth, flyout.width - 2 * flyout.margin)
    height: Math.min(flyout.cardHeight, flyout.height - 2 * flyout.margin)
    radius: flyout.radius
    color: flyout.cardColor
    bare: flyout.bare
    x: flyout.align === "left" ? flyout.margin
      : flyout.align === "right" ? flyout.width - width - flyout.margin
      : Math.round((flyout.width - width) / 2)
    readonly property real restY: Win.barTop ? flyout.margin : flyout.height - height - flyout.margin
    y: restY + (flyout.open ? 0 : Win.barTop ? -flyout.rise : flyout.rise)
    opacity: flyout.open ? 1 : 0
    Behavior on y { NumberAnimation { duration: flyout.open ? Win.duration(flyout.quick ? 90 : 200) : Win.duration(120); easing.type: Easing.Bezier; easing.bezierCurve: flyout.open ? Win.decelerate : Win.accelerate } }
    Behavior on opacity { NumberAnimation { duration: flyout.open ? Win.duration(flyout.quick ? 0 : 160) : Win.duration(110) } }

    // Swallow clicks on the card so they don't dismiss.
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; z: -1; enabled: !flyout.bare }
  }
}

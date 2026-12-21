import QtQuick
import QtQuick.Shapes

// A crisp vector battery icon sized and aligned to match WifiIcon and the
// speaker icon in the Windows 11 tray. Renders the real charge level fill,
// low-battery tint, and a clear green charging state with a subtle animated
// shimmer and centered vector lightning bolt (or steady green when holding
// at a charge limit).
Item {
  id: root

  property real level: 100        // 0..100
  property bool charging: false   // actively charging (or plugged in with charging state)
  property bool holding: false    // plugged in at charge threshold (not actively charging)
  property bool full: false
  property color color: Win.text
  property color chargingColor: Win.success
  property color lowColor: Win.danger
  property color cutoutColor: Win.dark ? "#1E1E1E" : "#F3F3F3"
  property bool animated: true

  implicitWidth: Win.px(24)
  implicitHeight: Win.px(13)

  readonly property real clamped: Math.max(0, Math.min(100, root.level))
  readonly property bool isLow: !root.charging && !root.holding && root.clamped <= 15
  readonly property bool activelyCharging: root.charging && !root.holding && !root.full
  readonly property color frameColor: root.isLow ? root.lowColor : root.color
  readonly property color fillColor: (root.charging || root.holding) ? root.chargingColor : (root.isLow ? root.lowColor : root.color)

  readonly property real strokeW: Math.max(1, Math.round(height * 0.095 * 2) / 2)
  readonly property real capGap: Math.max(1, Math.round(height * 0.08))
  readonly property real capW: Math.max(1.5, Math.round(height * 0.15 * 2) / 2)
  readonly property real capH: Math.max(4, Math.round(height * 0.44))
  readonly property real bodyW: Math.max(8, width - capGap - capW)
  readonly property real innerPad: strokeW + Math.max(0.8, Math.round(height * 0.06 * 2) / 2)
  readonly property real trackW: Math.max(2, bodyW - 2 * innerPad)
  readonly property real trackH: Math.max(2, height - 2 * innerPad)

  // Battery body
  Rectangle {
    id: body
    x: 0
    y: 0
    width: root.bodyW
    height: root.height
    radius: Math.max(2, root.height * 0.24)
    color: "transparent"
    border.width: root.strokeW
    border.color: root.frameColor

    // Level fill container (clipped to rounded inner track)
    Rectangle {
      id: fillClip
      x: root.innerPad
      y: root.innerPad
      width: Math.max(Math.min(root.trackW, 2), root.trackW * (root.clamped / 100))
      height: root.trackH
      radius: Math.max(1, (root.height - 2 * root.innerPad) * 0.22)
      color: root.fillColor
      clip: true
      Behavior on width { NumberAnimation { duration: Win.duration(220); easing.type: Easing.OutCubic } }

      // Subtle traveling shimmer while actively charging
      Rectangle {
        visible: root.activelyCharging && root.animated && Win.duration(100) > 0
        width: Math.max(6, root.trackW * 0.45)
        height: parent.height
        x: -width
        opacity: 0.55
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.0) }
          GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.65) }
          GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
        }
        NumberAnimation on x {
          running: root.visible && root.activelyCharging && root.animated && Win.duration(100) > 0
          loops: Animation.Infinite
          from: -Math.max(6, root.trackW * 0.45)
          to: fillClip.width + 2
          duration: 1600
          easing.type: Easing.InOutSine
        }
      }
    }

    // Small background track tint when empty so the interior reads cleanly
    Rectangle {
      z: -1
      x: root.innerPad
      y: root.innerPad
      width: root.trackW
      height: root.trackH
      radius: Math.max(1, (root.height - 2 * root.innerPad) * 0.22)
      color: "transparent"
    }

    // Centered charging bolt with crisp cutout stroke so it never shifts
    // the battery's vertical alignment and stays legible over any fill level.
    Shape {
      visible: root.charging || root.holding
      anchors.centerIn: parent
      width: Math.round(root.height * 0.72)
      height: Math.round(root.height * 0.86)
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        fillColor: root.color
        strokeColor: root.cutoutColor
        strokeWidth: Math.max(0.8, root.height * 0.09)
        joinStyle: ShapePath.RoundJoin
        PathSvg {
          path: {
            var w = root.height * 0.72
            var h = root.height * 0.86
            // Clean lightning bolt normalized to 10x12 viewbox
            return "M " + (w * 0.58) + " " + (h * 0.05)
              + " L " + (w * 0.12) + " " + (h * 0.57)
              + " L " + (w * 0.48) + " " + (h * 0.57)
              + " L " + (w * 0.38) + " " + (h * 0.95)
              + " L " + (w * 0.88) + " " + (h * 0.42)
              + " L " + (w * 0.52) + " " + (h * 0.42)
              + " Z"
          }
        }
      }
    }
  }

  // Positive terminal cap on the right
  Rectangle {
    x: root.bodyW + root.capGap
    anchors.verticalCenter: body.verticalCenter
    width: root.capW
    height: root.capH
    topRightRadius: root.capW
    bottomRightRadius: root.capW
    color: root.frameColor
  }
}

import QtQuick
import QtQuick.Shapes

// The Windows 11 Wi-Fi fan: a dot and three arcs that are always all there,
// with the ones the signal does not reach dimmed. Drawn rather than taken from
// the Fluent font, whose weaker glyphs drop the outer arcs and look tiny.
Shape {
  id: fan
  property int bars: 4          // 1 = the dot only, 4 = full signal
  property real size: 20
  property color color: "white"
  property real weight: 1.1     // stroke, on a 20 px grid

  readonly property real u: size / 20
  readonly property real cx: 10 * u
  readonly property real cy: 15.8 * u
  readonly property color dim: Qt.rgba(color.r, color.g, color.b, color.a * 0.36)
  function ink(bar) { return bars >= bar ? color : dim }

  width: size
  height: size
  preferredRendererType: Shape.CurveRenderer

  component Arc: ShapePath {
    id: arc
    property real r: 4
    fillColor: "transparent"
    strokeWidth: fan.weight * fan.u
    capStyle: ShapePath.RoundCap
    PathAngleArc {
      centerX: fan.cx; centerY: fan.cy
      radiusX: arc.r * fan.u; radiusY: arc.r * fan.u
      startAngle: -135; sweepAngle: 90
    }
  }

  ShapePath {
    strokeWidth: -1
    strokeColor: "transparent"
    fillColor: fan.ink(1)
    PathAngleArc {
      centerX: fan.cx; centerY: fan.cy
      radiusX: 1.55 * fan.u; radiusY: 1.55 * fan.u
      startAngle: 0; sweepAngle: 360
    }
  }
  Arc { r: 4.9; strokeColor: fan.ink(2) }
  Arc { r: 8.7; strokeColor: fan.ink(3) }
  Arc { r: 12.5; strokeColor: fan.ink(4) }
}

import QtQuick
import "../winarchy-common"

// The Start button: four softly rounded panes in a blue gradient. An
// original drawing (a plain 2x2 grid), not Microsoft's logo artwork.
Item {
  id: glyph
  property real size: 22
  property bool pressed: false
  width: size
  height: size
  scale: pressed ? 0.86 : 1
  Behavior on scale { NumberAnimation { duration: Win.duration(100); easing.type: Easing.OutCubic } }

  readonly property real gap: Math.max(1, Math.round(size * 0.08))
  readonly property real pane: (size - gap) / 2

  Repeater {
    model: 4
    Rectangle {
      required property int index
      x: (index % 2) * (glyph.pane + glyph.gap)
      y: Math.floor(index / 2) * (glyph.pane + glyph.gap)
      width: glyph.pane
      height: glyph.pane
      radius: Math.max(1, glyph.size * 0.06)
      gradient: Gradient {
        orientation: Gradient.Vertical
        GradientStop { position: 0.0; color: Win.dark ? "#6CCBFF" : "#2B9BF4" }
        GradientStop { position: 1.0; color: Win.dark ? "#2F8EF0" : "#0063C9" }
      }
    }
  }
}

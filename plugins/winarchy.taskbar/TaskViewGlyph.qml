import QtQuick
import "../winarchy-common"

// Task View: a window in front of another, drawn in the taskbar's colors.
Item {
  id: glyph
  property real size: 22
  width: size
  height: size
  Rectangle {
    x: glyph.size * 0.30; y: glyph.size * 0.12
    width: glyph.size * 0.62; height: glyph.size * 0.52
    radius: glyph.size * 0.07
    color: Win.dark ? "#8A8A8A" : "#9B9B9B"
  }
  Rectangle {
    x: glyph.size * 0.08; y: glyph.size * 0.34
    width: glyph.size * 0.62; height: glyph.size * 0.52
    radius: glyph.size * 0.07
    color: Win.dark ? "#E8E8E8" : "#3B3B3B"
    border.width: Math.max(1, glyph.size * 0.05)
    border.color: Win.dark ? "#202020" : "#F3F3F3"
  }
}

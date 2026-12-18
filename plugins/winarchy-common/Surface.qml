import QtQuick
import QtQuick.Effects

// An elevated Fluent surface: rounded acrylic fill, a hairline border and a
// soft two-part shadow (ambient + key). The fill is translucent; Hyprland
// blurs the wallpaper behind the layer, which is what makes it acrylic.
Item {
  id: surface

  property color color: Win.acrylic
  property color borderColor: Win.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.09)
  property real radius: Win.radiusOverlay
  property real elevation: 32
  // Bare: draw nothing, for a flyout whose content lays out cards of its own.
  property bool bare: false
  default property alias content: body.data

  RectangularShadow {
    visible: !surface.bare
    anchors.fill: parent
    radius: surface.radius
    blur: surface.elevation
    spread: 0
    offset.y: surface.elevation / 4
    color: Win.dark ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(0, 0, 0, 0.18)
  }
  RectangularShadow {
    visible: !surface.bare
    anchors.fill: parent
    radius: surface.radius
    blur: 6
    offset.y: 1
    color: Win.dark ? Qt.rgba(0, 0, 0, 0.35) : Qt.rgba(0, 0, 0, 0.10)
  }

  Rectangle {
    id: fill
    visible: !surface.bare
    anchors.fill: parent
    radius: surface.radius
    color: surface.color
    border.width: 1
    border.color: surface.borderColor
  }

  Item {
    id: body
    anchors.fill: parent
  }
}

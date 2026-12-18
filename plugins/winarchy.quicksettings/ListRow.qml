import QtQuick
import "../winarchy-common"

// A row in a Quick Settings page list: glyph, name, detail line, and an
// expansion area below for buttons or a password field.
SubtleButton {
  id: row
  property string icon: ""
  property bool iconFilled: false
  property string title: ""
  property string detail: ""
  property bool expanded: false
  property Component extra: null
  property real extraHeight: 0

  height: Win.px(52) + (expanded ? extraHeight : 0)
  checked: expanded
  Behavior on height { NumberAnimation { duration: Win.duration(120); easing.type: Easing.OutCubic } }
  clip: true

  FluentIcon {
    id: glyph
    x: Win.px(14)
    y: Win.px(26) - height / 2
    name: row.icon
    filled: row.iconFilled
    size: Win.px(18)
  }
  Column {
    anchors.left: glyph.right
    anchors.leftMargin: Win.px(14)
    anchors.right: parent.right
    anchors.rightMargin: Win.px(12)
    y: Win.px(26) - height / 2
    Label { width: parent.width; text: row.title }
    Label { width: parent.width; visible: text !== ""; text: row.detail; secondary: true; font.pixelSize: Win.caption }
  }
  Loader {
    visible: row.expanded
    active: row.expanded && row.extra !== null
    sourceComponent: row.extra
    y: Win.px(52)
    x: Win.px(46)
    width: parent.width - Win.px(46) - Win.px(12)
    height: row.extraHeight
  }
}

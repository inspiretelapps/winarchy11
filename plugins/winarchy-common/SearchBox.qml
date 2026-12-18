import QtQuick

// Fluent text box with a search glyph: rounded, with the accent underline
// when focused, as at the top of Start.
Rectangle {
  id: box
  property alias text: input.text
  property alias input: input
  property string placeholder: ""
  property bool pill: false

  signal accepted()
  signal escaped()

  implicitHeight: Win.px(36)
  radius: pill ? height / 2 : Win.radiusControl
  color: input.activeFocus ? Win.inputActive : Win.control
  border.width: 1
  border.color: Win.stroke
  clip: true

  FluentIcon {
    id: glyph
    name: "search"
    size: Win.px(16)
    color: Win.textSecondary
    anchors.left: parent.left
    anchors.leftMargin: Win.px(14)
    anchors.verticalCenter: parent.verticalCenter
  }

  TextInput {
    id: input
    anchors.left: glyph.right
    anchors.leftMargin: Win.px(10)
    anchors.right: parent.right
    anchors.rightMargin: Win.px(12)
    anchors.verticalCenter: parent.verticalCenter
    color: Win.text
    selectionColor: Win.accent
    selectedTextColor: Win.onAccent
    font.family: Win.fontFamily
    font.pixelSize: Win.body
    clip: true
    onAccepted: box.accepted()
    Keys.onEscapePressed: box.escaped()
  }

  Label {
    anchors.fill: input
    text: box.placeholder
    secondary: true
    visible: input.text.length === 0
  }

  // Accent underline on focus.
  Rectangle {
    visible: !box.pill
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.leftMargin: 1
    anchors.rightMargin: 1
    height: input.activeFocus ? 2 : 1
    color: input.activeFocus ? Win.accent : Win.strokeControlBottom
  }
}

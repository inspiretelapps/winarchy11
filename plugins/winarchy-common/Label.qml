import QtQuick

// Plain text in the Fluent type ramp. Always plain text: callers pass app
// names, window titles and notification text that must never be read as markup.
Text {
  property bool strong: false
  property bool secondary: false

  textFormat: Text.PlainText
  color: secondary ? Win.textSecondary : Win.text
  font.family: Win.fontFamily
  font.pixelSize: Win.body
  font.weight: strong ? Font.DemiBold : Font.Normal
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
}

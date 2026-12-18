import QtQuick

// One glyph from Fluent UI System Icons: `name` is the base name from
// icon-names.txt (e.g. "wifi_3"), `filled` picks the Filled font.
Text {
  id: icon
  property string name: ""
  property bool filled: false
  property real size: 16
  // wifi_1 (full) to wifi_4 (dot only) are drawn by WifiIcon; 0 = a font glyph.
  readonly property int wifiBars: /^wifi_[1-4]$/.test(name) ? 5 - Number(name.charAt(5)) : 0

  textFormat: Text.PlainText
  text: wifiBars > 0 ? "" : Win.glyph(filled ? name + "_filled" : name) || Win.glyph(name)
  font.family: Win.iconFamily(filled && Win.glyph(name + "_filled") !== "")
  font.pixelSize: size
  color: Win.text
  renderType: Text.NativeRendering
  horizontalAlignment: Text.AlignHCenter
  verticalAlignment: Text.AlignVCenter
  width: size
  height: size

  Loader {
    active: icon.wifiBars > 0
    anchors.centerIn: parent
    sourceComponent: WifiIcon { bars: icon.wifiBars; size: icon.size; color: icon.color }
  }
}

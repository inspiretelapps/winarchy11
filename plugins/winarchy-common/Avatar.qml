import QtQuick
import QtQuick.Effects
import Quickshell

// The account picture: ~/.face when there is one, else a person glyph on a
// neutral disc, like a Windows account without a picture.
Item {
  id: avatar
  property real size: 32
  width: size
  height: size

  readonly property string face: Quickshell.env("HOME") + "/.face"

  Rectangle {
    anchors.fill: parent
    radius: width / 2
    color: Win.dark ? "#4A4A4A" : "#D6D6D6"
    FluentIcon {
      anchors.centerIn: parent
      visible: picture.status !== Image.Ready
      name: "person"
      filled: true
      size: avatar.size * 0.55
      color: Win.dark ? "#BDBDBD" : "#7A7A7A"
    }
  }

  Image {
    id: picture
    anchors.fill: parent
    source: "file://" + avatar.face
    sourceSize: Qt.size(avatar.size * 2, avatar.size * 2)
    fillMode: Image.PreserveAspectCrop
    visible: false
    asynchronous: true
  }
  Rectangle { id: mask; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
  MultiEffect {
    anchors.fill: parent
    source: picture
    visible: picture.status === Image.Ready
    maskEnabled: true
    maskSource: mask
  }
}

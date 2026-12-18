import QtQuick
import "../winarchy-common"

// One row of a Windows 11 settings page: a card with an icon, a title and a
// description on the left and its control on the right. Clickable when
// `clickable`, with a chevron.
Rectangle {
  id: card
  property string icon: ""
  property string image: ""   // an app icon in place of the glyph
  property string title: ""
  property string description: ""
  property bool clickable: false
  property bool chevron: clickable
  property bool first: true
  property bool last: true
  default property alias trailing: trail.data
  signal clicked()

  width: parent ? parent.width : 0
  height: Math.max(Win.px(68), texts.implicitHeight + Win.px(28))
  radius: Win.radiusControl + 1
  topLeftRadius: first ? radius : 0
  topRightRadius: first ? radius : 0
  bottomLeftRadius: last ? radius : 0
  bottomRightRadius: last ? radius : 0
  color: clickable && mouse.containsMouse ? (Win.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(246 / 255, 246 / 255, 246 / 255, 1)) : Win.card
  border.width: 1
  border.color: Win.strokeCard

  MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; enabled: card.clickable; onClicked: card.clicked() }

  Image {
    visible: card.image !== ""
    anchors.centerIn: glyph
    width: Win.px(24); height: Win.px(24)
    sourceSize: Qt.size(48, 48)
    source: card.image
    asynchronous: true
  }
  FluentIcon {
    id: glyph
    visible: card.icon !== "" || card.image !== ""
    opacity: card.image !== "" ? 0 : 1
    x: Win.px(18)
    anchors.verticalCenter: parent.verticalCenter
    name: card.icon
    size: Win.px(20)
  }
  Column {
    id: texts
    anchors.left: glyph.visible ? glyph.right : parent.left
    anchors.leftMargin: Win.px(18)
    anchors.right: trail.left
    anchors.rightMargin: Win.px(16)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Win.px(2)
    Label { width: parent.width; text: card.title; wrapMode: Text.Wrap }
    Label { width: parent.width; visible: text !== ""; text: card.description; secondary: true; font.pixelSize: Win.caption; wrapMode: Text.Wrap }
  }
  Row {
    id: trail
    anchors.right: arrow.visible ? arrow.left : parent.right
    anchors.rightMargin: Win.px(16)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Win.px(12)
  }
  FluentIcon {
    id: arrow
    visible: card.chevron
    anchors.right: parent.right
    anchors.rightMargin: Win.px(18)
    anchors.verticalCenter: parent.verticalCenter
    name: "chevron_right"
    size: Win.px(12)
  }
}

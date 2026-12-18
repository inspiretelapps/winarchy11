import QtQuick
import qs.Commons as Commons
import "../winarchy-common"

// The month grid of Windows 11's calendar flyout: today in an accent disc,
// days of other months dimmed, arrows to page months, the wheel too.
Item {
  id: cal
  property var tr: null
  property date shownMonth: new Date()
  readonly property var locale: Qt.locale(Commons.I18n.formatLocale)
  readonly property int firstDay: locale.firstDayOfWeek % 7   // 0 = Sunday
  property date today: new Date()

  function reset() { today = new Date(); shownMonth = new Date(today.getFullYear(), today.getMonth(), 1) }
  function page(d) { shownMonth = new Date(shownMonth.getFullYear(), shownMonth.getMonth() + d, 1) }

  readonly property var days: {
    var first = new Date(shownMonth.getFullYear(), shownMonth.getMonth(), 1)
    var offset = (first.getDay() - firstDay + 7) % 7
    var start = new Date(first.getFullYear(), first.getMonth(), 1 - offset)
    var out = []
    for (var i = 0; i < 42; i++) {
      var d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i)
      out.push({ day: d.getDate(), inMonth: d.getMonth() === shownMonth.getMonth(),
                 today: d.toDateString() === today.toDateString() })
    }
    return out
  }

  implicitHeight: head.height + Win.px(8) + weekRow.height + grid.height

  Item {
    id: head
    width: parent.width
    height: Win.px(40)
    Label {
      x: Win.px(8)
      anchors.verticalCenter: parent.verticalCenter
      text: cal.shownMonth.toLocaleDateString(cal.locale, "MMMM yyyy")
      strong: true
    }
    Row {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      SubtleButton {
        width: Win.px(32); height: Win.px(32)
        onClicked: cal.page(-1)
        FluentIcon { anchors.centerIn: parent; name: "chevron_up"; filled: true; size: Win.px(12) }
      }
      SubtleButton {
        width: Win.px(32); height: Win.px(32)
        onClicked: cal.page(1)
        FluentIcon { anchors.centerIn: parent; name: "chevron_down"; filled: true; size: Win.px(12) }
      }
    }
  }

  Row {
    id: weekRow
    anchors.top: head.bottom
    anchors.topMargin: Win.px(8)
    height: Win.px(32)
    Repeater {
      model: 7
      Label {
        required property int index
        width: cal.width / 7
        height: Win.px(32)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: cal.locale.dayName((cal.firstDay + index) % 7, Locale.ShortFormat).slice(0, 2)
        font.pixelSize: Win.caption
      }
    }
  }

  Grid {
    id: grid
    anchors.top: weekRow.bottom
    columns: 7
    Repeater {
      model: cal.days
      Item {
        required property var modelData
        width: cal.width / 7
        height: Win.px(40)
        Rectangle {
          anchors.centerIn: parent
          width: Win.px(36); height: width
          radius: width / 2
          color: parent.modelData.today ? Win.accent : (dayMouse.containsMouse ? Win.subtleHover : "transparent")
          Label {
            anchors.centerIn: parent
            text: Commons.I18n.formatNumber(parent.parent.modelData.day)
            color: parent.parent.modelData.today ? Win.onAccent : (parent.parent.modelData.inMonth ? Win.text : Win.textTertiary)
            strong: parent.parent.modelData.today
          }
          MouseArea { id: dayMouse; anchors.fill: parent; hoverEnabled: true }
        }
      }
    }
  }

  WheelHandler { onWheel: function(e) { cal.page(e.angleDelta.y > 0 ? -1 : 1) } }
}

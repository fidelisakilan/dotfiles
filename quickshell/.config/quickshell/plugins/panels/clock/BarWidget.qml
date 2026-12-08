import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Model.js" as Model

// Date/time label for the bar, in the format config.json gives it. Right click
// silences notifications.
BarWidget {
  id: root
  moduleName: "shell.clock"

  readonly property var notificationService: bar?.shell?.firstPartyServiceFor("shell.notifications")
  // The clock dims while notifications are silenced. Faded rather than
  // darkened, so it reads as dimmed on light themes too.
  readonly property bool dnd: notificationService ? notificationService.doNotDisturb === true : false

  property date displayDate: clock.date

  readonly property string activeFormat: setting("format", "ddd MMM d  h:mm:ss AP")

  // A seconds label needs the clock to tick sixty times as often, and a
  // repaint a second is a price only the formats that print seconds pay.
  readonly property bool showsSeconds: Model.clockNeedsSeconds(activeFormat)
  readonly property string displayText: formatted(displayDate)

  function refresh() {
    displayDate = new Date()
  }

  // Day and month names follow the shell's language, not the system locale,
  // which only catches up at the next login.
  readonly property var formatLocale: Qt.locale(I18n.formatLocale)

  // The ISO week goes in as a literal, so its digits are localized here the
  // way Qt localizes the rest of the format.
  function formatted(date) {
    var week = Model.isoWeekLiteral(date.getFullYear(), date.getMonth(), date.getDate())
    week = week.split("").map(function(digit) { return I18n.formatNumber(digit) }).join("")
    return date.toLocaleString(root.formatLocale, activeFormat.replace(/ww/g, week))
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight


  SystemClock {
    id: clock
    precision: root.showsSeconds ? SystemClock.Seconds : SystemClock.Minutes
    onDateChanged: root.displayDate = date
  }

  ShellIpc {
    target: "shell.clock"

    function refresh(): void { root.broadcast("refresh") }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    active: root.dnd
    activeColor: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.45)
    text: root.displayText
    hasVisualContent: text !== ""
    horizontalMargin: 8.75
    // Right turns Do Not Disturb on or off.
    onPressed: function(b) {
      var service = root.notificationService
      if (service && b === Qt.RightButton) service.setDoNotDisturb(!root.dnd)
    }
  }
}

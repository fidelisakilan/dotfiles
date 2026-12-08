// One notification, always the same shape: an icon, then a one-line title and
// a one-line description. Left click acts on it, right click dismisses it. It
// never leaves on its own.

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: toast

  property var notification: null

  signal activated()
  signal dismissed()

  readonly property bool critical: notification && notification.urgency === NotificationUrgency.Critical
  readonly property string rawSummary: notification ? String(notification.summary || "") : ""

  // A title that opens with a glyph and two spaces ("󰄀  Screenshot copied")
  // gives that glyph to the icon and keeps the rest as the title.
  readonly property var leadingGlyph: /^\s*([\uD800-\uDBFF][\uDC00-\uDFFF]|[^\s\w]) {2,}([\s\S]*)$/.exec(rawSummary)
  readonly property string summary: leadingGlyph ? leadingGlyph[2] : rawSummary

  // When it arrived, so a card with nothing else to say still has a second line.
  readonly property date arrived: new Date()

  // The body, else the app's name when it's a real one, else when it arrived.
  readonly property string description: {
    if (!notification) return ""
    var body = String(notification.body || "").replace(/\s+/g, " ").trim()
    if (body) return body
    var app = String(notification.appName || "")
    if (app && app !== "notify-send" && app !== "shell-action" && app !== summary) return app
    return "Received at " + Qt.formatTime(arrived, "HH:mm")
  }

  // The sender's picture or icon (a path or an icon-theme name); "" when it
  // isn't installed, so no placeholder is ever drawn.
  function resolveIcon(value) {
    var icon = String(value || "")
    if (!icon) return ""
    if (icon.indexOf("image://icon/") === 0) icon = icon.slice("image://icon/".length)
    else if (icon.indexOf("image://") === 0 || icon.indexOf("file://") === 0) return icon
    if (icon.charAt(0) === "/") return "file://" + icon
    return Quickshell.iconPath(icon, true)
  }
  readonly property string iconSource: notification
    ? (resolveIcon(notification.image) || resolveIcon(notification.appIcon)) : ""

  // Without a picture: the shell-glyph hint, the title's glyph, else a bell.
  readonly property string glyph: {
    var hinted = notification && notification.hints ? String(notification.hints["shell-glyph"] || "") : ""
    if (hinted) return hinted
    if (leadingGlyph) return leadingGlyph[1]
    return "\u{f009a}"
  }
  readonly property bool hintedGlyph: notification && notification.hints && !!notification.hints["shell-glyph"]

  // A picture wins unless the sender asked for a glyph.
  readonly property bool pictured: !hintedGlyph && picture.status === Image.Ready

  readonly property real padding: Style.space(12)
  readonly property real iconSize: Style.space(40)

  height: iconSize + Style.space(14) * 2

  BorderSurface {
    anchors.fill: parent
    radius: Style.cornerRadius
    color: Commons.Color.notifications.background
    borderSpec: Border.surfaceSpec("notifications", "border", Commons.Color.notifications.border,
                                   Math.max(1, Style.space(2)))
  }

  Item {
    id: iconSlot
    x: toast.padding
    anchors.verticalCenter: parent.verticalCenter
    width: toast.iconSize
    height: toast.iconSize

    Image {
      id: picture
      anchors.fill: parent
      visible: toast.pictured
      source: toast.hintedGlyph ? "" : toast.iconSource
      sourceSize.width: toast.iconSize * 2
      sourceSize.height: toast.iconSize * 2
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      smooth: true
    }

    Text {
      anchors.centerIn: parent
      visible: !toast.pictured
      text: toast.glyph
      color: toast.critical ? Commons.Color.urgent : Commons.Color.notifications.text
      font.family: Style.font.family
      font.pixelSize: Style.font.displayLarge
    }
  }

  Column {
    anchors {
      left: iconSlot.right
      leftMargin: toast.padding
      right: parent.right
      rightMargin: toast.padding
      verticalCenter: parent.verticalCenter
    }
    spacing: Style.space(3)

    Text {
      width: parent.width
      text: toast.summary
      color: toast.critical ? Commons.Color.urgent : Commons.Color.notifications.text
      font.family: Style.font.family
      font.pixelSize: Style.font.title
      font.bold: true
      textFormat: Text.PlainText
      elide: Text.ElideRight
      maximumLineCount: 1
    }

    Text {
      width: parent.width
      text: toast.description
      color: Qt.darker(Commons.Color.notifications.text, 1.15)
      font.family: Style.font.family
      font.pixelSize: Style.font.title
      textFormat: Text.PlainText
      elide: Text.ElideRight
      maximumLineCount: 1
    }
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) {
      if (mouse.button === Qt.MiddleButton) toast.dismissed()
      else toast.activated()
    }
  }
}

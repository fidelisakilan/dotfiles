// The notification daemon. Quickshell's NotificationServer owns
// org.freedesktop.Notifications; each notification is one toast in a column at
// the top right of the focused monitor, newest on top, and stays until clicked.
// No stacking, no history, no timeouts.
//
// Silencing (Do Not Disturb) hides everything except critical notifications.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.Commons
import qs.Ui

Item {
  id: service

  // Injected by the first-party service loader.
  property var shell: null

  // ------------------------------------------------------------- silencing

  property bool doNotDisturb: false

  function setDoNotDisturb(value) {
    var on = !!value
    if (on === doNotDisturb) return
    doNotDisturb = on
    silencedFile.setText(on ? "on\n" : "off\n")
  }

  FileView {
    id: silencedFile
    path: Paths.state + "/notifications-silenced"
    printErrors: false
    onLoaded: service.doNotDisturb = text().trim() === "on"
  }

  // ------------------------------------------------------------- toasts

  // At most 5 on screen; older ones wait in line and move up as the ones
  // above them are dismissed. Past 100 waiting, the oldest is dropped.
  readonly property int maxToasts: 5
  readonly property int maxQueued: 100
  property var toasts: []   // Notification objects, newest first
  readonly property var shown: toasts.slice(0, maxToasts)

  function remove(notification) {
    toasts = toasts.filter(function(n) { return n !== notification })
  }

  function handleNotification(notification) {
    if (doNotDisturb && notification.urgency !== NotificationUrgency.Critical) return
    notification.tracked = true
    notification.closed.connect(function() { service.remove(notification) })
    if (toasts.length === 0) pinScreen()
    toasts = [notification].concat(toasts)
    var overflow = toasts.slice(maxQueued)
    toasts = toasts.slice(0, maxQueued)
    for (var i = 0; i < overflow.length; i++) overflow[i].expire()
  }

  // A click: the shell's own --exec command, else the sender's default action,
  // else its app window.
  function activate(notification) {
    var argv = execArgvOf(notification)
    if (argv) {
      Util.execArgv(argv)
      notification.dismiss()
      return
    }
    var actions = notification.actions || []
    for (var i = 0; i < actions.length; i++) {
      if (actions[i].identifier === "default") {
        actions[i].invoke()
        if (notification.resident) notification.dismiss()
        return
      }
    }
    if (notification.appName) Util.execArgv(["shell-hyprland-focus-app", String(notification.appName)])
    notification.dismiss()
  }

  // shell-notification-send --exec: a JSON argv in the shell-exec-argv hint.
  function execArgvOf(notification) {
    var raw = notification.hints ? notification.hints["shell-exec-argv"] : ""
    if (!raw) return null
    try {
      var argv = JSON.parse(String(raw))
      if (!Array.isArray(argv) || argv.length === 0) return null
      for (var i = 0; i < argv.length; i++) if (typeof argv[i] !== "string") return null
      if (!argv[0] || argv[0].charAt(0) === "-") return null
      return argv
    } catch (e) {
      return null
    }
  }

  NotificationServer {
    keepOnReload: false
    imageSupported: true
    actionsSupported: true
    bodyMarkupSupported: false
    persistenceSupported: true
    onNotification: function(notification) { service.handleNotification(notification) }
  }

  // ------------------------------------------------------------- placement
  //
  // The column stays on the monitor that was focused when the first toast came.
  property string screenName: ""

  function pinScreen() {
    screenName = Hyprland.focusedMonitor ? String(Hyprland.focusedMonitor.name) : ""
  }

  readonly property var targetScreen: {
    var screens = Quickshell.screens
    for (var i = 0; i < screens.length; i++)
      if (String(screens[i].name) === screenName) return screens[i]
    return screens.length > 0 ? screens[0] : null
  }

  readonly property int topMargin: {
    var bar = shell && shell.bar ? shell.bar : null
    var thickness = Style.bar.sizeHorizontal
    if (bar) {
      if (bar.barHidden) thickness = 0
      else if (typeof bar.barSizeFor === "function") thickness = Number(bar.barSizeFor(screenName)) || thickness
      if (String(bar.position || "top") !== "top") thickness = 0
    }
    return thickness + Style.gapsOut
  }

  // Mapped only while something is on screen, so fullscreen windows keep
  // direct scanout the rest of the time. Full height and fixed width, so
  // adding or removing a toast never resizes the surface.
  PanelWindow {
    id: surface
    screen: service.targetScreen
    visible: service.toasts.length > 0
    color: "transparent"

    WlrLayershell.namespace: "shell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore

    anchors { top: true; bottom: true; right: true }
    implicitWidth: Style.space(380) + Style.gapsOut

    mask: Region { item: column }

    Column {
      id: column
      x: 0
      y: service.topMargin
      width: Style.space(380)
      spacing: Style.space(6)

      Repeater {
        // Keeps each toast's delegate (and its timer) when others come and go.
        model: ScriptModel { values: service.shown }

        Toast {
          required property var modelData
          notification: modelData
          width: column.width
          onActivated: service.activate(modelData)
          onDismissed: modelData.dismiss()
        }
      }
    }
  }

  // ------------------------------------------------------------- IPC

  function runShortcut(method) {
    if (typeof ipcHandler[method] !== "function") return false
    ipcHandler[method]()
    return true
  }

  ShellIpc {
    id: ipcHandler
    target: "notifications"

    function ping(): string { return "ok" }
    function dndState(): string { return service.doNotDisturb ? "on" : "off" }
    function isDnd(): string { return dndState() }

    function toggleDnd(): string {
      service.setDoNotDisturb(!service.doNotDisturb)
      return dndState()
    }

    // The newest notification (top of the column).
    function dismissOne(): string {
      if (service.toasts.length === 0) return "none"
      service.toasts[0].dismiss()
      return "ok"
    }

    function setDnd(value: string): string {
      var v = String(value || "").toLowerCase()
      service.setDoNotDisturb(v === "true" || v === "1" || v === "on" || v === "yes")
      return dndState()
    }
  }
}

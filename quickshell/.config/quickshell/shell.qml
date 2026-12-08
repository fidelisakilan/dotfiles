import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

import qs.Commons
import qs.Commons as Commons

import "plugins/bar"
import "services"
import "plugins/apps" as AppsPlugin
import "plugins/lock" as LockPlugin
import "plugins/menu" as MenuPlugin
import "plugins/notifications" as NotificationsPlugin
import "plugins/osd" as OsdPlugin
import "plugins/polkit" as PolkitPlugin
import "plugins/services/idle" as IdlePlugin
import "plugins/services/media" as MediaPlugin
import "plugins/services/nightlight" as NightlightPlugin

ShellRoot {
  id: shell

  // Shared service instances. Plugins receive these via property injection
  // rather than re-importing them as singletons — relative-path imports do
  // not share singleton state, which silently leaves consumers with their
  // own empty copies.
  property AppLibrary appLibrary: AppLibrary { }
  property BrightnessKeys brightnessKeys: BrightnessKeys { host: shell }

  // No popup on a successful live reload; a failed one still shows its error.
  Connections {
    target: Quickshell
    function onReloadCompleted() { Quickshell.inhibitReloadPopup() }
  }

  // Everything lives in this config directory (Paths): plugins/, bin/,
  // config.json and the runtime state/.
  readonly property string shellPath: Paths.shellDir
  readonly property string userConfigPath: Paths.config

  // Fallback so the shell can start even when config.json is missing or
  // unreadable; enough to render a usable bar.
  readonly property var builtinShellConfig: ({
    version: 1,
    idle: {
      lock: 300,
      screensaver: 150
    },
    bar: {
      position: "top",
      background: "opaque",
      layout: {
        left: [{ id: "shell.menu" }, { id: "shell.workspaces" }],
        centerBegin: [],
        center: [{ id: "shell.clock", format: "ddd d MMM h:mm AP" }],
        centerEnd: [],
        right: [{ id: "shell.audio" }]
      }
    }
  })

  property var shellConfig: builtinShellConfig

  function applyShellConfig() {
    // A valid config.json wins; otherwise the builtin fallback. No deep-merge.
    var user = null
    var userText = userConfigFile.text() || ""
    if (userText.trim()) {
      try {
        var parsed = JSON.parse(userText)
        if (Util.isPlainObject(parsed) && parsed.version === 1) user = parsed
        else if (Util.isPlainObject(parsed)) console.warn("config.json missing version: 1, using builtin")
      } catch (e) {
        console.warn("config.json parse failed, using builtin:", e)
      }
    }
    shellConfig = user || builtinShellConfig
  }

  function persistShellConfig(nextConfig) {
    var payload = JSON.parse(JSON.stringify(nextConfig))
    payload.version = 1
    shellConfig = payload
    userConfigFile.setText(JSON.stringify(payload, null, 2) + "\n")
  }

  function mutateShellConfig(mutator) {
    var copy = JSON.parse(JSON.stringify(shellConfig || builtinShellConfig))
    mutator(copy)
    persistShellConfig(copy)
  }

  readonly property var barConfig: shellConfig && Util.isPlainObject(shellConfig.bar) ? shellConfig.bar : builtinShellConfig.bar

  FileView {
    id: userConfigFile
    path: shell.userConfigPath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: shell.applyShellConfig()
    onLoadFailed: function(error) { shell.applyShellConfig() }
    onFileChanged: reload()
  }

  // Writes a widget's inline settings to its bar layout entry in config.json.
  // moduleName is the entry id; settings is the merged widget state. Returns
  // true if anything actually changed. Compute the proposed new shellConfig in
  // a local clone, and only persist if anything actually changed so reactive
  // bindings do not dirty config.json unnecessarily.
  function updateEntryInline(moduleName, settings) {
    var stripped = Util.canonicalWidgetId(moduleName)
    var copy = JSON.parse(JSON.stringify(shellConfig || builtinShellConfig))
    if (!Util.isPlainObject(copy.bar)) copy.bar = { layout: {} }
    if (!Util.isPlainObject(copy.bar.layout)) copy.bar.layout = {}

    var sections = Util.barSections
    var dirty = false
    for (var s = 0; s < sections.length; s++) {
      var arr = copy.bar.layout[sections[s]] || []
      for (var i = 0; i < arr.length; i++) {
        if (arr[i] && Util.canonicalWidgetId(arr[i].id) === stripped) {
          var next = { id: stripped }
          for (var k in settings) if (k !== "id") next[k] = settings[k]
          if (JSON.stringify(arr[i]) !== JSON.stringify(next)) {
            arr[i] = next
            dirty = true
          }
        }
      }
    }
    if (!dirty) return false
    persistShellConfig(copy)
    return true
  }

  // ------------------------------------------------------------------- bar

  // Exposed so the notifications and other surfaces can read barSize,
  // barHidden and position to anchor relative to the bar.
  property var bar: barItem

  Bar {
    id: barItem
    barConfig: shell.barConfig
    shell: shell
  }

  // -------------------------------------------------------------- services

  Item {
    id: serviceHost
    visible: false

    AppsPlugin.Apps { id: appsService; shell: shell }
    NotificationsPlugin.Service { id: notificationsService; shell: shell }
    IdlePlugin.Service { id: idleService; shell: shell }
    MediaPlugin.Service { id: mediaService; shell: shell }
    NightlightPlugin.Service { id: nightlightService; shell: shell }
  }

  LockPlugin.Service { shell: shell }
  PolkitPlugin.PolkitAgent { }

  readonly property var services: ({
    "shell.apps": appsService,
    "shell.notifications": notificationsService,
    "shell.idle": idleService,
    "shell.media": mediaService,
    "shell.nightlight": nightlightService
  })

  function serviceFor(id) {
    return services[String(id)] || null
  }

  function firstPartyServiceFor(id) {
    return serviceFor(id)
  }

  // ---------------------------------------------------------------- panels
  //
  // The menu and the OSD open with a JSON payload. Every other id names a
  // bar widget, whose panel the bar opens.

  MenuPlugin.Menu { id: menuPanel; shell: shell }
  OsdPlugin.Osd { id: osdPanel }

  readonly property var panels: ({ "shell.menu": menuPanel, "shell.osd": osdPanel })

  function isBarWidgetPanel(id) {
    return !panels[id] && !!shell.bar && !!shell.bar.widgetComponents[id]
  }

  function summon(pluginId, payloadJson) {
    var id = Util.canonicalWidgetId(pluginId)
    if (shell.isBarWidgetPanel(id)) {
      // Bar widgets take no payload; payloadJson is dropped on this path.
      var summoned = shell.bar.summonBarWidget(id)
      if (!summoned) console.warn("summon: no live bar widget for:", id)
      return summoned === true
    }
    var panel = panels[id]
    if (!panel) {
      console.warn("summon: unknown panel", id)
      return false
    }
    try { panel.open(payloadJson || "") } catch (e) {
      console.warn("panel " + id + " open() threw:", e)
    }
    return true
  }

  function hide(pluginId) {
    var id = Util.canonicalWidgetId(pluginId)
    if (shell.isBarWidgetPanel(id)) {
      var hidden = shell.bar.hideBarWidget(id)
      if (!hidden) console.warn("hide: no live bar widget for:", id)
      return hidden === true
    }
    var panel = panels[id]
    if (!panel) return false
    try { panel.close() } catch (e) {
      console.warn("panel " + id + " close() threw:", e)
    }
    return true
  }

  function isPluginOpen(pluginId) {
    var id = Util.canonicalWidgetId(pluginId)
    if (shell.isBarWidgetPanel(id)) return shell.bar.isBarWidgetOpen(id)
    var panel = panels[id]
    return !!panel && panel.opened === true
  }

  function toggle(pluginId, payloadJson) {
    return isPluginOpen(pluginId) ? hide(pluginId) : summon(pluginId, payloadJson)
  }

  function callIfLoaded(pluginId, method, arg) {
    var id = Util.canonicalWidgetId(pluginId)
    var panel = panels[id]
    if (!panel || typeof panel[method] !== "function") return "unknown"
    try {
      var result = panel[method](arg)
      return result === undefined || result === null ? "ok" : String(result)
    } catch (e) {
      console.warn("panel " + id + " " + method + "() threw:", e)
      return "error"
    }
  }

  // ------------------------------------------------------ global shortcuts
  //
  // Bindings that open a menu route or panel, or step the volume, dispatch
  // these through Hyprland, so a keypress reaches the shell without spawning
  // an IPC client or script. The list is shared with default/hypr/helpers.lua, which binds a
  // route or panel missing from it through the command instead.

  function parseShortcuts(raw) {
    var entries = []
    var lines = String(raw || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var match = /^([A-Za-z]+)\s+(\S+)\s*$/.exec(lines[i])
      if (match && ["menu", "panel", "audio", "brightness", "ipc"].indexOf(match[1]) !== -1)
        entries.push({ kind: match[1], target: match[2], name: match[1] + "." + match[2] })
    }
    return entries
  }

  // The IPC targets an ipc shortcut may name, and the service that owns each.
  readonly property var ipcShortcutServices: ({ media: "shell.media", notifications: "shell.notifications" })

  function runShortcut(entry) {
    if (entry.kind === "menu") {
      shell.toggle("shell.menu", JSON.stringify({ menu: entry.target }))
    } else if (entry.kind === "ipc") {
      // "media.next" runs the media service's own IPC handler for next.
      var dot = entry.target.indexOf(".")
      var target = entry.target.slice(0, dot)
      var method = entry.target.slice(dot + 1)
      var service = shell.serviceFor(shell.ipcShortcutServices[target] || "")
      if (!service || !service.runShortcut(method))
        Util.execArgv(["shell-ipc", target, method])
    } else if (entry.kind === "brightness") {
      if (!shell.brightnessKeys.handle(entry.target))
        Util.execArgv(["shell-brightness-display", entry.target === "raise" ? "+5%" : "5%-"])
    } else if (entry.kind === "audio") {
      var media = shell.serviceFor("shell.media")
      if (!media || !media.handleVolumeKey(entry.target))
        Util.execArgv(["shell-audio-output-volume", entry.target])
    } else {
      shell.toggle(entry.target, "{}")
    }
  }

  FileView {
    id: shortcutsFile
    path: shell.shellPath + "/shortcuts"
    watchChanges: true
    onFileChanged: reload()
  }

  Variants {
    model: shell.parseShortcuts(shortcutsFile.text())

    GlobalShortcut {
      required property var modelData

      appid: "shell"
      name: modelData.name
      description: modelData.kind === "audio" || modelData.kind === "brightness" ? (modelData.kind === "audio" ? "Volume " : "Brightness ") + modelData.target : (modelData.kind === "ipc" ? "Run " + modelData.target : "Toggle the " + modelData.target + " " + modelData.kind)
      onPressed: shell.runShortcut(modelData)
    }
  }

  // ------------------------------------------------------------ IPC socket
  //
  // shell-ipc reaches the shell here first: a qs ipc client costs ~45ms
  // to start per call, socat ~5ms. A request is target, method and arguments
  // separated by unit separators and ended by a record separator. The reply is
  // "OK" and the output, or "SKIP" when nothing ran (no such target or
  // function, or the wrong number of arguments), which shell-ipc hands to
  // qs ipc for its exact answer. The socket sits in XDG_RUNTIME_DIR, private
  // to the user like qs ipc's own. Like qs ipc, it belongs to one shell: the
  // one running this config on this display. shell-ipc derives the same
  // name from the same two values.
  readonly property string ipcSocketPath: Quickshell.env("XDG_RUNTIME_DIR") + "/shell-ipc-"
    + Qt.md5(shell.shellPath + "\n" + Quickshell.env("WAYLAND_DISPLAY")).slice(0, 16) + ".sock"

  SocketServer {
    active: true
    path: shell.ipcSocketPath

    handler: Socket {
      id: connection

      parser: SplitParser {
        splitMarker: "\u001e"
        onRead: function(data) {
          var fields = String(data).split("\u001f")
          var result = fields.length >= 2 ? IpcRegistry.call(fields[0], fields[1], fields.slice(2)) : { ran: false }
          connection.write(result.ran ? "OK\u001f" + result.output + "\u001e" : "SKIP\u001e")
          connection.flush()
          connection.connected = false
        }
      }
    }
  }

  // ---------------------------------------------------------- shell IPC

  ShellIpc {
    target: "shell"

    function ping(): string {
      return "ok"
    }

    function applyTheme(colorsB64: string, shellB64: string): string {
      var colorsRaw = ""
      var shellRaw = ""
      try { colorsRaw = Qt.atob(String(colorsB64 || "")) } catch (e) { colorsRaw = "" }
      try { shellRaw = Qt.atob(String(shellB64 || "")) } catch (e2) { shellRaw = "" }
      Commons.Color.loadColors(colorsRaw)
      Commons.Color.loadShell(shellRaw)
      Style.scheduleRefresh()
      return "ok"
    }

    function reloadConfig(): string {
      userConfigFile.reload()
      return "ok"
    }

    // Returns the effective config.json content as JSON.
    function listShellConfig(): string {
      return JSON.stringify(shell.shellConfig || {})
    }

    function debugBarGeometry(): string {
      return JSON.stringify(shell.bar && shell.bar.debugBarGeometry ? shell.bar.debugBarGeometry() : [])
    }

    function summon(id: string, payloadJson: string): string {
      return shell.summon(id, payloadJson) ? "ok" : "unknown"
    }

    function hide(id: string): void {
      shell.hide(id)
    }

    function toggle(id: string, payloadJson: string): void {
      shell.toggle(id, payloadJson)
    }

    // A bar section's panels answer to their position as well as their id, so a
    // hotkey can mean "the third panel in the right section" and keep meaning
    // it after the layout changes. Returns the id it acted on, or "unknown"
    // when the section holds no panel at that position.
    function togglePanelAt(section: string, index: string): string {
      var id = shell.bar && typeof shell.bar.panelWidgetIdAt === "function"
        ? shell.bar.panelWidgetIdAt(section, index)
        : ""
      if (!id) return "unknown"
      shell.toggle(id, "{}")
      return id
    }

    function call(id: string, method: string, arg: string): string {
      return shell.callIfLoaded(id, method, arg)
    }
  }
}

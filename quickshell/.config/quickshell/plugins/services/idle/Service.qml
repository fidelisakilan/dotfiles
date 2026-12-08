import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "IdleModel.js" as IdleModel
import qs.Commons

Item {
  id: root

  // Injected by shell-ipc (the first-party service loader).
  property var shell: null

  readonly property string home: Quickshell.env("HOME")
  readonly property string stayAwakeStateDir: Paths.state + "/indicators"
  readonly property string stayAwakeStatePath: stayAwakeStateDir + "/stay-awake"
  readonly property int defaultLockSeconds: 300
  readonly property int defaultScreensaverSeconds: 150
  readonly property var idleConfig: shell && shell.shellConfig && shell.shellConfig.idle
    ? shell.shellConfig.idle : (shell && shell.idleConfig ? shell.idleConfig : ({}))
  readonly property int lockTimeoutSeconds: secondsFromConfig(idleConfig.lock, defaultLockSeconds)
  readonly property bool lockEnabled: lockTimeoutSeconds > 0
  readonly property int screensaverTimeoutSeconds: secondsFromConfig(idleConfig.screensaver, defaultScreensaverSeconds)
  readonly property bool screensaverEnabled: screensaverTimeoutSeconds > 0
  readonly property bool idleTimersEnabled: lockEnabled || screensaverEnabled
  readonly property bool idleEnabled: stayAwakeStateLoaded && !stayAwake

  property bool stayAwake: false
  property bool stayAwakeStateLoaded: false
  property bool hasPendingStayAwakePersist: false
  property bool pendingStayAwakePersist: false
  property bool idledThisCycle: false
  property string lastEvent: "starting"
  property string lastEventAt: ""

  function secondsFromConfig(value, fallback) {
    return IdleModel.secondsFromConfig(value, fallback)
  }

  function nowIso() {
    return new Date().toISOString()
  }

  function logEvent(event, details) {
    var suffix = details === undefined || details === null || details === "" ? "" : ": " + String(details)
    root.lastEventAt = nowIso()
    root.lastEvent = event + suffix
    console.log("shell idle " + root.lastEventAt + " " + root.lastEvent)
  }

  function runProcess(process, label, command) {
    if (process.running) {
      logEvent("process-skip", label + " already running")
      return false
    }
    logEvent("process-start", label + " " + command)
    process.command = ["bash", "-lc", command]
    process.running = true
    return true
  }

  function lockSystem(reason) {
    logEvent("lock-system", reason || "requested")
    root.idledThisCycle = false
    lockAfterScreensaverTimer.stop()
    stopScreensaver("lock")
    runProcess(lockProcess, "lock", "shell-system-lock")
  }

  // Hyprland counts a window opening as activity, so the screensaver's own
  // window resets both idle monitors. The screensaver closes itself on input,
  // and the lock is timed from its start instead of by the lock monitor.
  function startScreensaver() {
    logEvent("screensaver-start", "after=" + root.screensaverTimeoutSeconds)
    if (!runProcess(screensaverProcess, "screensaver", "shell-screensaver-launch")) return
    if (root.lockEnabled && root.lockTimeoutSeconds > root.screensaverTimeoutSeconds) {
      lockAfterScreensaverTimer.interval = (root.lockTimeoutSeconds - root.screensaverTimeoutSeconds) * 1000
      lockAfterScreensaverTimer.restart()
    }
  }

  function stopScreensaver(reason) {
    logEvent("screensaver-stop", reason || "requested")
    runProcess(screensaverStopProcess, "screensaver-stop", "shell-screensaver-stop")
  }

  function handleScreensaverIdleChanged() {
    logEvent("screensaver-monitor", screensaverMonitor.isIdle ? "idle" : "active")
    if (screensaverMonitor.isIdle && root.idleEnabled && root.screensaverEnabled) startScreensaver()
  }

  function startIdleCycle() {
    if (root.idledThisCycle) {
      logEvent("idle-cycle-already-running")
      return
    }

    logEvent("idle-cycle-start", "lock=" + root.lockTimeoutSeconds)
    root.idledThisCycle = true

    if (root.lockEnabled) lockSystem("lock-timeout")
  }

  function cancelIdleCycle(reason) {
    logEvent("idle-cycle-cancel", reason || "requested")

    if (root.idledThisCycle) runProcess(wakeProcess, "wake", "shell-system-wake")
    if (reason !== "activity") {
      lockAfterScreensaverTimer.stop()
      stopScreensaver(reason)
    }

    root.idledThisCycle = false
  }

  function handleIdleChanged() {
    logEvent("idle-monitor", idleMonitor.isIdle ? "idle" : "active")
    if (!root.idleEnabled || !root.lockEnabled) return

    if (idleMonitor.isIdle) startIdleCycle()
    else if (root.idledThisCycle) cancelIdleCycle("activity")
  }

  function statusJson() {
    return JSON.stringify({
      enabled: root.idleEnabled,
      stayAwake: root.stayAwake,
      stayAwakeStateLoaded: root.stayAwakeStateLoaded,
      stayAwakeStatePath: root.stayAwakeStatePath,
      idle: idleMonitor.isIdle,
      inIdleCycle: root.idledThisCycle,
      lock: root.lockTimeoutSeconds,
      screensaver: root.screensaverTimeoutSeconds,
      processes: {
        lock: lockProcess.running,
        wake: wakeProcess.running,
        screensaver: screensaverProcess.running
      },
      lastEvent: root.lastEvent,
      lastEventAt: root.lastEventAt
    })
  }

  function persistStayAwake(value) {
    var command = value
      ? "mkdir -p \"$HOME/.config/quickshell/state/indicators\" && touch \"$HOME/.config/quickshell/state/indicators/stay-awake\""
      : "rm -f \"$HOME/.config/quickshell/state/indicators/stay-awake\""

    if (stayAwakeStateWriter.running) {
      root.pendingStayAwakePersist = !!value
      root.hasPendingStayAwakePersist = true
      return
    }

    stayAwakeStateWriter.command = ["bash", "-lc", command]
    stayAwakeStateWriter.running = true
  }

  function refreshStayAwakeState() {
    if (!stayAwakeStateProbe.running) stayAwakeStateProbe.running = true
  }

  function applyStayAwake(value, persist, reason) {
    var enabled = !!value
    var changed = !root.stayAwakeStateLoaded || root.stayAwake !== enabled

    if (persist) persistStayAwake(enabled)

    root.stayAwake = enabled
    root.stayAwakeStateLoaded = true

    if (!changed) return enabled ? "disabled" : "enabled"

    logEvent("stay-awake", (enabled ? "enabled" : "disabled") + (reason ? " " + reason : ""))
    if (enabled) cancelIdleCycle("stay-awake")
    else Qt.callLater(root.handleIdleChanged)

    return enabled ? "disabled" : "enabled"
  }

  function setIdleEnabled(value) {
    return applyStayAwake(!value, true, "ipc")
  }

  // With both timeouts at 0 the monitor stops reporting, so nothing else would end a running cycle.
  onIdleTimersEnabledChanged: if (!idleTimersEnabled) cancelIdleCycle("idle-timers-disabled")

  IdleMonitor {
    id: screensaverMonitor
    enabled: root.idleEnabled && root.screensaverEnabled
    timeout: Math.max(1, root.screensaverTimeoutSeconds)
    respectInhibitors: true
    onIsIdleChanged: root.handleScreensaverIdleChanged()
  }

  IdleMonitor {
    id: idleMonitor
    enabled: root.idleEnabled && root.lockEnabled
    timeout: Math.max(1, root.lockTimeoutSeconds)
    respectInhibitors: true
    onIsIdleChanged: root.handleIdleChanged()
  }

  Process {
    id: lockProcess
    onExited: function(exitCode, exitStatus) { root.logEvent("process-exit", "lock exitCode=" + exitCode + " status=" + exitStatus) }
  }
  // Runs as long as the screensaver window is open; closing it on input
  // means the user is back, so the pending lock is called off.
  Process {
    id: screensaverProcess
    onExited: function(exitCode, exitStatus) {
      root.logEvent("process-exit", "screensaver exitCode=" + exitCode + " status=" + exitStatus)
      lockAfterScreensaverTimer.stop()
    }
  }
  Timer {
    id: lockAfterScreensaverTimer
    repeat: false
    onTriggered: if (root.idleEnabled) root.startIdleCycle()
  }
  Process {
    id: screensaverStopProcess
    onExited: function(exitCode, exitStatus) { root.logEvent("process-exit", "screensaver-stop exitCode=" + exitCode + " status=" + exitStatus) }
  }
  Process {
    id: wakeProcess
    onExited: function(exitCode, exitStatus) { root.logEvent("process-exit", "wake exitCode=" + exitCode + " status=" + exitStatus) }
  }

  Process {
    id: stayAwakeStateProbe
    command: ["bash", "-c", "mkdir -p \"$HOME/.config/quickshell/state/indicators\"; if [[ -f $HOME/.config/quickshell/state/indicators/stay-awake ]]; then echo yes; else echo no; fi"]
    stdout: SplitParser {
      onRead: function(line) { root.applyStayAwake(String(line).trim() === "yes", false, "state-file") }
    }
    onExited: function() { stayAwakeStateDirWatcher.reload() }
  }

  Process {
    id: stayAwakeStateWriter
    onExited: function() {
      if (root.hasPendingStayAwakePersist) {
        var pending = root.pendingStayAwakePersist
        root.hasPendingStayAwakePersist = false
        root.persistStayAwake(pending)
        return
      }

      root.refreshStayAwakeState()
    }
  }

  FileView {
    id: stayAwakeStateDirWatcher
    path: root.stayAwakeStateDir
    watchChanges: true
    printErrors: false
    onFileChanged: root.refreshStayAwakeState()
  }

  Component.onCompleted: {
    logEvent("service-ready")
    refreshStayAwakeState()
  }

  ShellIpc {
    target: "idle"

    function status(): string {
      return root.statusJson()
    }

    function debug(): string {
      return root.statusJson()
    }

    function enable(): string {
      return root.setIdleEnabled(true)
    }

    function disable(): string {
      return root.setIdleEnabled(false)
    }

    function toggle(): string {
      return root.setIdleEnabled(!root.idleEnabled)
    }
  }
}

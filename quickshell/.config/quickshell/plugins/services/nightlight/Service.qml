import QtQuick
import Quickshell.Io
import "NightlightModel.js" as NightlightModel
import qs.Commons

Item {
  id: root

  // Injected by shell-ipc (the first-party service loader).
  property var shell: null

  // Keep in sync with bin/shell-toggle-nightlight, which runs wlsunset and
  // owns the schedule; the shell only asks it to switch and reads its status.
  // The night temperature is the user's choice (display panel slider); the
  // script saves it and reports it in --status. 4000 until the first read.
  property int nightTemperature: 4000
  readonly property int dayTemperature: 6500

  property bool hasPendingNightTemperature: false
  property int pendingNightTemperature: 0

  property bool stateLoaded: false
  property var temperature: null
  readonly property bool enabled: stateLoaded && NightlightModel.isNightlight(temperature)

  property bool hasPendingTemperature: false
  property int pendingTemperature: 0

  function refresh() {
    if (!statusProbe.running) statusProbe.running = true
  }

  function setNightlight(value) {
    applyTemperature(value ? nightTemperature : dayTemperature)
  }

  function toggle() {
    setNightlight(!enabled)
  }

  // Restarts wlsunset when night light is on, so the panel only calls this
  // once a drag settles.
  function setNightTemperature(temp) {
    root.nightTemperature = temp
    if (nightTemperatureProcess.running) {
      root.pendingNightTemperature = temp
      root.hasPendingNightTemperature = true
      return
    }
    nightTemperatureProcess.command = ["shell-toggle-nightlight", "temperature", String(Number(temp))]
    nightTemperatureProcess.running = true
  }

  function applyTemperature(temp) {
    root.temperature = temp
    root.stateLoaded = true

    if (applyProcess.running) {
      root.pendingTemperature = temp
      root.hasPendingTemperature = true
      return
    }

    runApply(temp)
  }

  function runApply(temp) {
    applyProcess.command = ["shell-toggle-nightlight", NightlightModel.isNightlight(temp) ? "on" : "off"]
    applyProcess.running = true
  }

  Process {
    id: statusProbe
    command: ["shell-toggle-nightlight", "--status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.temperature = NightlightModel.temperatureFromStatus(text)
        var night = NightlightModel.nightTemperatureFromStatus(text)
        if (night !== null && !nightTemperatureProcess.running && !root.hasPendingNightTemperature)
          root.nightTemperature = night
        root.stateLoaded = true
      }
    }
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.temperature = null
        root.stateLoaded = true
      }
    }
  }

  Process {
    id: applyProcess
    onExited: function() {
      if (root.hasPendingTemperature) {
        root.hasPendingTemperature = false
        root.runApply(root.pendingTemperature)
        return
      }

      root.refresh()
    }
  }

  Process {
    id: nightTemperatureProcess
    onExited: function() {
      if (root.hasPendingNightTemperature) {
        root.hasPendingNightTemperature = false
        root.setNightTemperature(root.pendingNightTemperature)
      }
    }
  }

  Component.onCompleted: refresh()

  // wlsunset switches on its own schedule, and a toggle only lasts until the
  // next switch time; polling --status keeps the indicator in step and lets
  // the script hand an expired toggle back to the schedule.
  Timer {
    interval: 60000
    running: true
    repeat: true
    onTriggered: root.refresh()
  }

  ShellIpc {
    target: "nightlight"

    function status(): string {
      return JSON.stringify({ enabled: root.enabled, temperature: root.temperature })
    }

    function refresh(): void {
      root.refresh()
    }

    function enable(): string {
      root.setNightlight(true)
      return "enabled"
    }

    function disable(): string {
      root.setNightlight(false)
      return "disabled"
    }

    function toggle(): string {
      var enabling = !root.enabled
      root.setNightlight(enabling)
      return enabling ? "enabled" : "disabled"
    }
  }
}

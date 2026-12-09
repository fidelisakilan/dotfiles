import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model

// Brightness of the focused display: DDC on an external monitor, the backlight
// on a built-in panel, both through shell-brightness-display.
Panel {
  id: root
  moduleName: "shell.display"
  ipcTarget: "shell.display"

  property int brightnessPercent: 0
  property int pendingBrightnessPercent: 0
  property bool brightnessSetQueued: false
  property bool brightnessAvailable: false

  // Carry sub-notch touchpad deltas between wheel events.
  property real wheelAccumulator: 0

  // Cursor rows: 0 the brightness slider, 1 dark mode, 2 wake lock, 3 night
  // light, 4 its warmth slider (only while night light is on). The cursor
  // stays hidden until hover or the first navigation key, like the other
  // panels.
  property bool cursorActive: false
  property int cursorRow: 0
  readonly property int firstRow: brightnessAvailable ? 0 : 1

  readonly property var nightlightService: bar?.shell?.firstPartyServiceFor("shell.nightlight")
  readonly property var idleService: bar?.shell?.firstPartyServiceFor("shell.idle")
  readonly property bool nightlightOn: nightlightService ? nightlightService.enabled : false
  readonly property bool stayAwakeOn: idleService ? idleService.stayAwake : false

  function toggleNightlight() {
    if (nightlightService) nightlightService.setNightlight(!nightlightOn)
  }

  onNightlightOnChanged: if (!nightlightOn && cursorRow === 4) cursorRow = 3

  // Night temperature in K; lower is warmer. The range matches
  // shell-toggle-nightlight. Each change restarts hyprsunset (a brief flicker),
  // so it is applied on release, or once arrow-key presses settle.
  readonly property int minNightTemperature: 2500
  readonly property int maxNightTemperature: 5500
  property int nightTemperaturePreview: 0
  readonly property int nightTemperatureShown: nightTemperaturePreview > 0
    ? nightTemperaturePreview
    : (nightlightService ? nightlightService.nightTemperature : 4000)

  function setNightTemperature(kelvin) {
    nightTemperatureDebounce.stop()
    nightTemperaturePreview = 0
    if (nightlightService)
      nightlightService.setNightTemperature(Math.max(minNightTemperature, Math.min(maxNightTemperature, Math.round(kelvin))))
  }

  // Shows the new value at once; applies it when changes stop for a moment,
  // so scrolling the slider or holding an arrow key restarts hyprsunset once.
  function previewNightTemperature(kelvin) {
    if (!nightlightService || !nightlightOn) return
    nightTemperaturePreview = Math.max(minNightTemperature, Math.min(maxNightTemperature, Math.round(kelvin)))
    nightTemperatureDebounce.restart()
  }

  function adjustNightTemperature(deltaKelvin) {
    previewNightTemperature(nightTemperatureShown + deltaKelvin)
  }

  // The slider runs warmer to the right: its value is this minus the kelvin.
  readonly property int warmthOffset: minNightTemperature + maxNightTemperature

  function toggleStayAwake() {
    if (idleService) idleService.setIdleEnabled(stayAwakeOn)
  }

  readonly property bool darkMode: Commons.Color.mode === "dark"

  // Same script as Super+Ctrl+P; the shell picks up the new mode from .theme.
  function toggleDarkMode() {
    Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/toggle-theme.sh", darkMode ? "light" : "dark"])
  }

  function activateRow() {
    if (cursorRow === 1) toggleDarkMode()
    else if (cursorRow === 2) toggleStayAwake()
    else if (cursorRow === 3) toggleNightlight()
  }

  function refresh() {
    if (!readProc.running) readProc.running = true
  }

  function setBrightness(value) {
    var percent = Model.clampBrightness(value)
    root.brightnessPercent = percent
    root.pendingBrightnessPercent = percent

    if (setBrightnessProc.running) {
      root.brightnessSetQueued = true
      return
    }

    root.brightnessSetQueued = false
    setBrightnessProc.command = ["shell-brightness-display", "--no-osd", percent + "%"]
    setBrightnessProc.running = true
  }

  function previewBrightness(value) {
    root.brightnessPercent = Model.clampBrightness(value)
    brightnessDebounce.restart()
  }

  function adjustBrightness(delta) {
    if (!root.brightnessAvailable) return
    root.setBrightness(root.brightnessPercent + delta)
  }

  function showBrightnessOsd(percent) {
    if (!bar || !bar.shell) return
    bar.shell.summon("shell.osd", JSON.stringify({
      icon: "brightness",
      message: "",
      value: String(percent),
      progressText: Commons.I18n.formatNumber(percent) + "%",
      max: "100",
      duration: ""
    }))
  }

  function brightnessName(percent) {
    return Model.brightnessName(percent, Commons.I18n.t)
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Component.onCompleted: refresh()

  onOpenedChanged: {
    if (opened) {
      refresh()
      cursorActive = false
      cursorRow = firstRow
    }
  }

  // External changes (the brightness keys, the monitor's own buttons) show
  // up while the panel is open.
  Timer {
    interval: 5000
    running: root.opened
    repeat: true
    onTriggered: root.refresh()
  }

  Process {
    id: readProc
    command: ["shell-brightness-display"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var percent = parseInt(String(text || "").trim(), 10)
        root.brightnessAvailable = isFinite(percent)
        // A set still being applied is newer than this reading.
        if (root.brightnessAvailable && !setBrightnessProc.running && !brightnessDebounce.running)
          root.brightnessPercent = Model.clampBrightness(percent)
      }
    }
  }

  Timer {
    id: nightTemperatureDebounce
    interval: 400
    repeat: false
    onTriggered: root.setNightTemperature(root.nightTemperaturePreview)
  }

  Timer {
    id: brightnessDebounce
    interval: 180
    repeat: false
    onTriggered: root.setBrightness(root.brightnessPercent)
  }

  // No read-back after a set: DDC can answer empty right after a write, and
  // the value just written is authoritative.
  Process {
    id: setBrightnessProc
    stdout: StdioCollector { waitForEnd: true }
    onRunningChanged: {
      if (running) return
      if (root.brightnessSetQueued) root.setBrightness(root.pendingBrightnessPercent)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "display"
    // Warm while night light is on, like the screen itself.
    foreground: root.nightlightOn ? Commons.Color.bar.nightlight : (root.bar ? root.bar.barForeground : Commons.Color.foreground)
    // Faded while stay-awake is on, like the clock while notifications are silenced.
    active: root.stayAwakeOn
    activeColor: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.45)
    onPressed: function(b) {
      if (b === Qt.RightButton) root.toggleStayAwake()
      else root.toggle()
    }
    onWheelMoved: function(delta) {
      if (!root.brightnessAvailable) return
      var wheel = Util.wheelSteps(root.wheelAccumulator, delta)
      root.wheelAccumulator = wheel.remainder
      if (wheel.steps === 0) return
      root.setBrightness(root.brightnessPercent + wheel.steps * 5)
      root.showBrightnessOsd(root.brightnessPercent)
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(380))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keyCatcher
      implicitHeight: panelColumn.implicitHeight
      anchors.fill: parent
      onMoveRequested: function(dx, dy) {
        if (!root.cursorActive) { root.cursorActive = true; return }
        if (dy !== 0) {
          root.cursorRow = Math.max(root.firstRow, Math.min(root.nightlightOn ? 4 : 3, root.cursorRow + dy))
        }
        else if (dx !== 0 && root.cursorRow === 0) root.adjustBrightness(dx * 5)
        else if (dx !== 0 && root.cursorRow === 4) root.adjustNightTemperature(-dx * 100)
      }
      onActivateRequested: if (root.cursorActive) root.activateRow()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: panelColumn
        width: parent.width
        spacing: Style.space(14)

        // ---------- Hero: display icon · title/status ----------
        Item {
          width: parent.width
          implicitHeight: Math.max(heroIcon.implicitHeight, heroLabels.implicitHeight)

          Text {
            id: heroIcon
            textFormat: Text.PlainText
            text: "󰍹"
            color: root.bar.foreground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.display
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
          }

          Column {
            id: heroLabels
            anchors.left: heroIcon.right
            anchors.leftMargin: Style.space(14)
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(2)

            Text {
              text: Commons.I18n.t("monitor.display")
              textFormat: Text.PlainText
              color: root.bar.foreground
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.title
              font.bold: true
              elide: Text.ElideRight
              width: parent.width
            }

            Text {
              textFormat: Text.PlainText
              text: root.brightnessAvailable
                ? root.brightnessName(brightnessSlider.dragging ? brightnessSlider.liveValue : root.brightnessPercent).toUpperCase()
                : Commons.I18n.t("monitor.fixedBrightness")
              color: Qt.darker(root.bar.foreground, 1.4)
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              font.letterSpacing: 1.2
              elide: Text.ElideRight
              width: parent.width
            }
          }
        }

        // ---------- Brightness ----------
        PanelSeparator {
          visible: root.brightnessAvailable
          foreground: root.bar.foreground
        }

        Column {
          visible: root.brightnessAvailable
          width: parent.width
          spacing: Style.space(6)

          Item {
            width: parent.width
            implicitHeight: Math.max(brightnessHeader.implicitHeight, brightnessLabel.implicitHeight)

            PanelSectionHeader {
              id: brightnessHeader
              text: Commons.I18n.t("monitor.brightness")
              foreground: root.bar.foreground
              fontFamily: root.bar.fontFamily
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
            }

            Text {
              id: brightnessLabel
              textFormat: Text.PlainText
              text: Commons.I18n.formatNumber(Math.round(brightnessSlider.dragging ? brightnessSlider.liveValue : root.brightnessPercent)) + "%"
              color: Qt.darker(root.bar.foreground, 1.4)
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              anchors.right: parent.right
              anchors.rightMargin: Style.space(6)
              anchors.verticalCenter: parent.verticalCenter
            }
          }

          CursorSurface {
            width: parent.width
            height: brightnessSlider.implicitHeight + Style.spacing.controlGap
            hasCursor: root.cursorActive && root.cursorRow === 0
            foreground: root.bar.foreground
            outline: true

            PanelSlider {
              id: brightnessSlider
              bar: root.bar
              anchors.fill: parent
              anchors.leftMargin: Style.space(6)
              anchors.rightMargin: Style.space(6)
              minimum: 1
              maximum: 100
              step: 5
              value: root.brightnessPercent
              integer: true
              onMoved: function(v) { root.previewBrightness(v) }
              onReleased: function(v) {
                brightnessDebounce.stop()
                root.setBrightness(v)
              }
            }

            HoverHandler {
              onHoveredChanged: if (hovered) { root.cursorActive = true; root.cursorRow = 0 }
            }
          }
        }

        // ---------- Toggles ----------
        PanelSeparator {
          foreground: root.bar.foreground
        }

        PanelSwitchRow {
          width: parent.width
          label: Commons.I18n.t("monitor.darkMode")
          checked: root.darkMode
          hasCursor: root.cursorActive && root.cursorRow === 1
          foreground: root.bar.foreground
          fontFamily: root.bar.fontFamily
          fill: Style.hoverFillFor(root.bar.foreground, Commons.Color.accent)
          onHovered: function(on) { if (on) { root.cursorActive = true; root.cursorRow = 1 } }
          onActivated: root.toggleDarkMode()
        }

        PanelSwitchRow {
          width: parent.width
          label: Commons.I18n.t("monitor.wakeLock")
          checked: root.stayAwakeOn
          hasCursor: root.cursorActive && root.cursorRow === 2
          foreground: root.bar.foreground
          fontFamily: root.bar.fontFamily
          fill: Style.hoverFillFor(root.bar.foreground, Commons.Color.accent)
          onHovered: function(on) { if (on) { root.cursorActive = true; root.cursorRow = 2 } }
          onActivated: root.toggleStayAwake()
        }

        PanelSwitchRow {
          width: parent.width
          label: Commons.I18n.t("monitor.nightLight")
          checked: root.nightlightOn
          hasCursor: root.cursorActive && root.cursorRow === 3
          foreground: root.bar.foreground
          fontFamily: root.bar.fontFamily
          fill: Style.hoverFillFor(root.bar.foreground, Commons.Color.accent)
          onHovered: function(on) { if (on) { root.cursorActive = true; root.cursorRow = 3 } }
          onActivated: root.toggleNightlight()
        }

        // ---------- Warmth (night light on): laid out like Brightness ----------
        PanelSeparator {
          visible: root.nightlightOn
          foreground: root.bar.foreground
        }

        Column {
          visible: root.nightlightOn
          width: parent.width
          spacing: Style.space(6)

          Item {
            width: parent.width
            implicitHeight: Math.max(warmthHeader.implicitHeight, warmthLabel.implicitHeight)

            PanelSectionHeader {
              id: warmthHeader
              text: Commons.I18n.t("monitor.warmth")
              foreground: root.bar.foreground
              fontFamily: root.bar.fontFamily
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
            }

            Text {
              id: warmthLabel
              textFormat: Text.PlainText
              text: Commons.I18n.formatNumber(warmthSlider.dragging
                ? root.warmthOffset - Math.round(warmthSlider.liveValue)
                : root.nightTemperatureShown) + "K"
              color: Qt.darker(root.bar.foreground, 1.4)
              font.family: root.bar.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              anchors.right: parent.right
              anchors.rightMargin: Style.space(6)
              anchors.verticalCenter: parent.verticalCenter
            }
          }

          CursorSurface {
            width: parent.width
            height: warmthSlider.implicitHeight + Style.spacing.controlGap
            hasCursor: root.cursorActive && root.cursorRow === 4
            foreground: root.bar.foreground
            outline: true

            PanelSlider {
              id: warmthSlider
              bar: root.bar
              anchors.fill: parent
              anchors.leftMargin: Style.space(6)
              anchors.rightMargin: Style.space(6)
              minimum: root.minNightTemperature
              maximum: root.maxNightTemperature
              step: 100
              value: root.warmthOffset - root.nightTemperatureShown
              integer: true
              onReleased: function(v) { root.previewNightTemperature(root.warmthOffset - v) }
            }

            HoverHandler {
              onHoveredChanged: if (hovered) { root.cursorActive = true; root.cursorRow = 4 }
            }
          }
        }
      }
    }
  }
}

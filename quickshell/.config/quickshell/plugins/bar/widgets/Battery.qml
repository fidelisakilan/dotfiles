import QtQuick
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Laptop battery charge: green while plugged in, red when low on battery; the
// tooltip has the time left. Hidden on machines without a battery, and when
// plugged in at 100%.
BarWidget {
  id: root
  moduleName: "shell.battery"

  readonly property var battery: UPower.displayDevice
  readonly property bool available: !!battery && battery.ready && battery.isLaptopBattery && battery.isPresent
  readonly property int percent: available ? Math.round(battery.percentage * 100) : 0
  readonly property bool charging: available && battery.state === UPowerDeviceState.Charging
  readonly property bool low: available && UPower.onBattery && percent <= setting("low", 15)
  readonly property bool full: available && !UPower.onBattery && percent >= 100

  function duration(seconds) {
    var minutes = Math.round(seconds / 60)
    var hours = Math.floor(minutes / 60)
    return hours > 0 ? hours + "h " + (minutes % 60) + "m" : minutes + "m"
  }

  function tooltip() {
    if (!available) return ""
    if (charging) return battery.timeToFull > 0 ? I18n.t("battery.untilFull").arg(duration(battery.timeToFull)) : I18n.t("battery.charging")
    if (!UPower.onBattery) return I18n.t("battery.pluggedIn")
    return battery.timeToEmpty > 0 ? I18n.t("battery.remaining").arg(duration(battery.timeToEmpty)) : I18n.t("battery.onBattery")
  }

  visible: available && !full
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.available ? String(root.percent) : ""
    foreground: UPower.onBattery ? (root.bar ? root.bar.barForeground : Commons.Color.foreground) : Commons.Color.success
    active: root.low
    tooltipText: root.tooltip()
  }
}

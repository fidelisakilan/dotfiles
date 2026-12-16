import QtQuick
import qs.Commons

// Hosts the power menu, toggled over IPC (Super+Escape, power key).
Item {
  id: root

  property var shell: null
  property var manifest: null

  ShellIpc {
    target: "shell.power"

    function toggle(): void { powerMenu.toggle() }
  }

  PowerMenu {
    id: powerMenu
  }
}

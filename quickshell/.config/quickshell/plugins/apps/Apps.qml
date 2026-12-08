import QtQuick
import qs.Commons

// Hosts the app grid: every app on one grid, toggled over IPC (Super+Space).
Item {
  id: root

  property var shell: null
  property var manifest: null

  ShellIpc {
    target: "shell.apps"

    function toggle(): void { appGrid.toggle() }
  }

  AppGrid {
    id: appGrid
    appLibrary: root.shell ? root.shell.appLibrary : null
  }
}

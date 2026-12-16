import QtQuick
import Quickshell.Io
import qs.Ui

BarWidget {
  id: root
  moduleName: "shell.menu"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  FileView {
    id: hostname
    path: "/proc/sys/kernel/hostname"
    blockLoading: true
    printErrors: false
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Per machine: Fedora logo on silver, Arch logo elsewhere.
    text: hostname.text().trim() === "silver" ? "\uf30a" : "\uf303"
    onPressed: function(button) {
      if (!root.bar) return
      if (button === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else if (button === Qt.MiddleButton) root.bar.run("shell-ipc shell.power toggle")
      else root.bar.run("shell-ipc shell.apps toggle")
    }
  }
}

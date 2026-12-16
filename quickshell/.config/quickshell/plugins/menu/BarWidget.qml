import QtQuick
import qs.Ui

BarWidget {
  id: root
  moduleName: "shell.menu"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\uf303"
    onPressed: function(button) {
      if (!root.bar) return
      if (button === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else if (button === Qt.MiddleButton) root.bar.run("shell-ipc shell.power toggle")
      else root.bar.run("shell-ipc shell.apps toggle")
    }
  }
}

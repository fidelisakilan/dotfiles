import QtQuick
import Quickshell.Io
import qs.Commons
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

  Component {
    id: fedoraLogo
    Image {
      // From the fedora-logos package.
      source: "file:///usr/share/pixmaps/fedora-logo-sprite.svg"
      sourceSize: Qt.size(64, 64)
      fillMode: Image.PreserveAspectFit
      mipmap: true
      width: Style.bar.iconCanvas
      height: Style.bar.iconCanvas
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Per machine: Fedora logo on silver, Arch logo elsewhere.
    text: "\uf303"
    iconComponent: hostname.text().trim() === "silver" ? fedoraLogo : null
    onPressed: function(button) {
      if (!root.bar) return
      if (button === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else if (button === Qt.MiddleButton) root.bar.run("shell-ipc shell.power toggle")
      else root.bar.run("shell-ipc shell.apps toggle")
    }
  }
}

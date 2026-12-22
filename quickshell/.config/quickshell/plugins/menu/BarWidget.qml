import QtQuick
import QtQuick.Shapes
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

  Component {
    id: fedoraLogo
    // The "f" of the Fedora logo without its bubble, in the bar's own color.
    Shape {
      width: implicitWidth
      height: implicitHeight
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        fillColor: button.foreground
        // The outline thickens the mark to the weight of the other icons.
        strokeColor: button.foreground
        strokeWidth: 1.2
        joinStyle: ShapePath.RoundJoin
        PathSvg { path: "m 53.42846,116.15238 c -3.51543,0 -6.620227,2.64725 -7.050263,6.11999 -0.02893,0.29069 -0.04269,0.5013 -0.0441,0.76483 -0.01517,4.69053 0.03034,9.67775 0.0014,14.19366 0,2.72309 -2.033764,4.57658 -4.580467,4.57658 -2.550936,0 -4.606925,-2.03694 -4.606925,-4.58082 0.04269,-2.79188 2.271183,-4.56 4.878211,-4.63691 h 0.02364 l 2.638778,-0.0222 v -3.7525 l -2.640189,0.018 c -4.74345,-0.0441 -8.516408,3.66995 -8.653991,8.39364 0,4.59176 3.778602,8.33861 8.359069,8.33861 4.321528,0 7.918097,-3.38032 8.310739,-7.60554 0.0568,-1.43862 0.03034,-3.33198 0.03034,-3.33198 0.0071,-0.7814 -0.01517,-0.49883 -0.0067,-2.05035 l 3.279775,-0.0222 c 2.539647,0.0194 2.514952,-3.80894 -0.02505,-3.75638 l -3.254727,0.0219 c 0,-1.9251 0.03034,-3.8421 0,-5.77109 0.0042,-1.66758 1.5875,-3.13937 3.340452,-3.13937 1.754012,0 3.607506,0.87666 3.607506,3.14325 0,0.32385 -0.0081,0.51153 -0.02611,0.63148 -0.195791,1.05127 0.523523,2.05316 1.581856,2.20486 1.058333,0.14993 2.028472,-0.61207 2.133247,-1.6757 0.06068,-0.42051 0.0635,-0.78987 0.0635,-1.16064 0,-3.99767 -3.574697,-6.90104 -7.360003,-6.90104 z" }
      }
    }
  }

  Component {
    id: archLogo
    Shape {
      width: implicitWidth
      height: implicitHeight
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        fillColor: button.foreground
        strokeWidth: -1
        PathSvg { path: "M47.5 0Q48.3 1.8 50.5 6.9Q52.7 12 53.3 13.5Q53.9 15 55.95 19.7Q58 24.4 59.25 27Q60.5 29.6 63.15 34.9Q65.8 40.2 68.55 45.3Q71.3 50.4 75.1 57.8Q78.9 65.2 83.6 73.8Q78.5 70.8 70.5 68.6Q73.4 70.2 76.15 72Q78.9 73.8 80.25 74.7Q81.6 75.6 83.95 77.5Q86.3 79.4 86.9 80Q93 91 94.9 94.8Q72 81.6 57.8 78.8Q58.4 76.6 58.4 73.8Q58.6 66.6 55.55 61.1Q52.5 55.6 48.05 55.3Q43.6 55 40.35 59.8Q37.1 64.6 36.9 71.8V72.4Q36.9 75.4 37.5 78.8Q23.2 81.6 0 94.8Q25.4 49.4 34.6 30Q39.7 34.2 48.2 37.8Q41.8 33.4 35.9 27Q39.1 20.6 47.5 0Z" }
      }
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Per machine: Fedora logo on silver, Arch logo elsewhere.
    iconComponent: hostname.text().trim() === "silver" ? fedoraLogo : archLogo
    onPressed: function(button) {
      if (!root.bar) return
      if (button === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else if (button === Qt.MiddleButton) root.bar.run("shell-ipc shell.power toggle")
      else root.bar.run("shell-ipc shell.apps toggle")
    }
  }
}

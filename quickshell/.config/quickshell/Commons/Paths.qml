pragma Singleton
import QtQuick
import Quickshell

// Where everything lives. The shell keeps its code, scripts, config, colors
// and runtime state in its own config directory.
QtObject {
  readonly property string home: Quickshell.env("HOME")
  readonly property string shellDir: String(Quickshell.shellDir).replace(/\/$/, "")
  readonly property string bin: shellDir + "/bin"
  readonly property string state: shellDir + "/state"
  readonly property string config: shellDir + "/config.json"
  readonly property string themeDir: shellDir + "/themes"
  readonly property string themeModeFile: home + "/.config/hypr/.theme"
}

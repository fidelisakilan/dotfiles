pragma Singleton
import QtQuick
import Quickshell
import "AudioNodesModel.js" as Model

// Which PipeWire nodes the audio panel leaves out: the shell's own level
// meters.
Singleton {
  id: root

  // No platform audio processing here, so nothing of the machine's is hidden.
  function platformHides(name, nodeNames) {
    return false
  }

  function isShellLevelMeter(name) {
    return Model.isShellLevelMeter(name)
  }
}

// Audio node rules the bar and the audio panel share. Plain functions, so the
// tests load this file in Node.

// The level meter the shell runs itself: Quickshell's peak monitor stream,
// named after the shell or after its stream depending on the PipeWire version.
// It is not an app using the input.
function isShellLevelMeter(name) {
  var value = String(name || "")
  return value === "quickshell" || value === "quickshell-peak-monitor"
}

function parseWpctlVolume(text) {
  var match = /^Volume:\s+([0-9]+(?:\.[0-9]+)?)(\s+\[MUTED\])?$/.exec(String(text || "").trim())
  if (!match) return null
  return { volume: parseFloat(match[1]), muted: !!match[2] }
}

if (typeof module !== "undefined") {
  module.exports = {
    isShellLevelMeter: isShellLevelMeter,
    parseWpctlVolume: parseWpctlVolume
  }
}

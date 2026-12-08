// Temperatures below the identity point count as night light. Keep in sync
// with bin/shell-toggle-nightlight, which applies the same threshold.
var IDENTITY_TEMPERATURE = 6000

// Reads `shell-toggle-nightlight --status` JSON: {"enabled":…,"temperature":4000}.
function temperatureFromStatus(output) {
  try {
    var temperature = JSON.parse(String(output === undefined || output === null ? "" : output)).temperature
    return typeof temperature === "number" ? temperature : null
  } catch (e) {
    return null
  }
}

// The saved night temperature from the same JSON, or null.
function nightTemperatureFromStatus(output) {
  try {
    var temperature = JSON.parse(String(output === undefined || output === null ? "" : output)).nightTemperature
    return typeof temperature === "number" ? temperature : null
  } catch (e) {
    return null
  }
}

function isNightlight(temperature) {
  return temperature !== null && temperature !== undefined && temperature < IDENTITY_TEMPERATURE
}

if (typeof module !== "undefined") {
  module.exports = {
    IDENTITY_TEMPERATURE: IDENTITY_TEMPERATURE,
    temperatureFromStatus: temperatureFromStatus,
    nightTemperatureFromStatus: nightTemperatureFromStatus,
    isNightlight: isNightlight
  }
}

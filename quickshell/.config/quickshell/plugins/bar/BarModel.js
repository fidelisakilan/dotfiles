// The bar's sections in the order they run along it, and tray, drawn inside
// the tray's drawer, as Util.barSections has them. The center box sits in
// the middle of the bar, holding whatever the center section does as one
// centered group; centerBegin and centerEnd hang off its two edges.
var sections = ["left", "centerBegin", "center", "centerEnd", "right", "tray"]
var centerSections = ["centerBegin", "center", "centerEnd"]

function isPlainObject(value) {
  return !!value && typeof value === "object" && !Array.isArray(value)
}

function normalizePosition(value) {
  var next = String(value || "").trim()
  return /^(top|bottom)$/.test(next) ? next : "top"
}

function entrySettings(entry) {
  if (!isPlainObject(entry)) return {}
  var copy = {}
  for (var key in entry) {
    if (key === "id") continue
    copy[key] = entry[key]
  }
  return copy
}

function entryId(entry) {
  if (typeof entry === "string") return entry
  if (isPlainObject(entry)) {
    var id = entry["id"]
    if (id !== undefined && id !== null && String(id) !== "") return String(id)
  }
  return ""
}

function moduleString(entry, key, fallback) {
  var settings = entrySettings(entry)
  var value = settings[key]
  return value === undefined || value === null ? fallback : String(value)
}

// Panel tabbing and positional hotkeys take the center as one section: the
// box and the two sections hanging off it, in the order they read.
function navigationRegions(region) {
  var name = String(region || "")
  return centerSections.indexOf(name) !== -1 ? centerSections.slice() : [name]
}

// The edge the widget at `index` of the `count` in a section grows from: the
// section's own, or for the first and last of several, `firstEdge` and
// `lastEdge` where given. By the layout's order, so a widget hiding itself
// doesn't turn its neighbour around.
function slotEdge(count, index, fixedEdge, firstEdge, lastEdge) {
  if (count < 2) return fixedEdge
  if (firstEdge && index === 0) return firstEdge
  if (lastEdge && index === count - 1) return lastEdge
  return fixedEdge
}

function expandPath(value, home) {
  var path = String(value || "")
  if (path === "") return ""
  if (path.indexOf("~/") === 0) return home + path.substring(1)
  if (path.indexOf("$HOME/") === 0) return home + path.substring(5)
  return path
}

function customModuleSafeName(name) {
  var value = String(name || "")
  return value !== "" && value.indexOf("..") === -1 && value[0] !== "/"
}

function customModuleType(entry) {
  var settings = entrySettings(entry)
  var type = String(settings.type || "")
  if (type) return type
  if (settings.exec) return "command"
  if (settings.source) return "qml"
  return ""
}

function customModulePath(entry, home, configDir) {
  var settings = entrySettings(entry)
  var name = entryId(entry)
  var source = settings.source ? expandPath(settings.source, home) : ""
  if (!source && customModuleSafeName(name))
    source = String(configDir || "") + "/bar/modules/" + String(name) + ".qml"
  return source
}

// A widget's slot can be on a bar without being drawn: the widget has hidden
// itself. Panel routing has to pick a
// drawn one — it is the only one that can anchor a popup, carry the
// open-panel mark, or be found again by switchPanelFrom — and fall back to
// an undrawn one only when nothing is on screen.
function isDrawnSlot(slot) {
  return !!slot && slot.visible === true && slot.width > 0 && slot.height > 0
}

function pickDrawnSlot(slots) {
  var placeholder = null
  var list = slots || []
  for (var i = 0; i < list.length; i++) {
    if (!list[i]) continue
    if (isDrawnSlot(list[i])) return list[i]
    if (!placeholder) placeholder = list[i]
  }
  return placeholder
}

// A bar surface is built per monitor, so a panel hotkey has several live
// copies of the same widget to route to, and the panel opens on whichever
// monitor's copy answers. Candidates are `{ slot, screenName, opened }`.
//
// An open copy wins first: hide and toggle have to reach the panel the user
// can actually see, wherever it was opened from. Otherwise the focused
// monitor's copy wins, so a summon lands where the user is working instead of
// on whichever output registered its slot first. Neither narrowing applies on
// a single monitor, or when the focused output has no bar of its own.
function pickPanelSlot(candidates, focusedScreen) {
  var rows = Array.isArray(candidates) ? candidates : []
  var pool = rows.filter(function(row) { return row && row.opened === true })
  if (pool.length === 0) pool = rows.filter(function(row) { return !!row })

  var focused = String(focusedScreen || "")
  if (focused) {
    var onFocused = pool.filter(function(row) { return row.screenName === focused })
    if (onFocused.length > 0) pool = onFocused
  }

  return pickDrawnSlot(pool.map(function(row) { return row.slot }))
}

// An entry as JSON with its keys in order, so a config written back with its
// keys sorted (shell-ipc-config does) reads as the same entry.
function entryJson(value) {
  if (Array.isArray(value)) return "[" + value.map(entryJson).join(",") + "]"
  if (isPlainObject(value))
    return "{" + Object.keys(value).sort().map(function(key) { return JSON.stringify(key) + ":" + entryJson(value[key]) }).join(",") + "}"
  var json = JSON.stringify(value)
  return json === undefined ? "null" : json
}

// Every widget on the bar, under a key it keeps wherever it moves, so that a
// widget moved to another section can be handed over rather than built again.
// `memo` holds the last layout's widgets. A new layout says nothing of which
// widget went where, so it is matched by entry: one that hasn't changed keeps its widget, and its entry
// object, so the widget hears of nothing; one whose settings changed takes a
// widget of its id the layout no longer needs, and is updated in place.
// Either looks in the entry's own section first, and there at the widget in
// the entry's place, so entries with one id don't trade widgets when one of
// them changes.
// Anything else is a new widget under a new key, as is a custom module whose
// entry changed, since it reads its entry directly and has to be rebuilt to
// pick a change up. Gives back the keys each section shows, in order, every
// key in a fixed order, and each key's entry. A widget the layout has just
// dropped keeps its entry there too, as it was, so it isn't handed empty
// settings on its way out. Maps keyed by id have no prototype, so an id like
// "constructor" is just an id.
function layoutWidgets(layout, memo) {
  var source = isPlainObject(layout) ? layout : {}
  var state = memo || {}
  var previous = state.widgets || Object.create(null)
  var planned = []
  for (var s = 0; s < sections.length; s++) {
    var list = Array.isArray(source[sections[s]]) ? source[sections[s]] : []
    for (var i = 0; i < list.length; i++)
      planned.push({ section: sections[s], index: i, id: entryId(list[i]), json: entryJson(list[i]), entry: list[i], custom: !!customModuleType(list[i]), key: "" })
  }

  var byId = Object.create(null)
  for (var old in previous) (byId[previous[old].id] || (byId[previous[old].id] = [])).push(old)
  var taken = Object.create(null)
  function take(fits) {
    planned.forEach(function(plan) {
      var keys = (plan.key ? [] : byId[plan.id] || []).filter(function(key) { return !taken[key] && fits(plan, previous[key]) })
      var inPlace = keys.filter(function(key) { return previous[key].section === plan.section && previous[key].index === plan.index })
      var key = inPlace[0] || keys[0]
      if (!key) return
      taken[key] = true
      plan.key = key
    })
  }
  take(function(plan, widget) { return widget.json === plan.json && widget.section === plan.section && widget.index === plan.index })
  take(function(plan, widget) { return widget.json === plan.json && widget.section === plan.section })
  take(function(plan, widget) { return widget.json === plan.json })
  take(function(plan, widget) { return !plan.custom && !widget.custom && widget.section === plan.section })
  take(function(plan, widget) { return !plan.custom && !widget.custom })

  var next = Object.create(null)
  var bySection = {}
  var entries = Object.create(null)
  for (var r = 0; r < sections.length; r++) bySection[sections[r]] = []
  for (var gone in previous) entries[gone] = previous[gone].entry
  planned.forEach(function(plan) {
    if (!plan.key) plan.key = plan.id + "#" + (state.serial = (state.serial || 0) + 1)
    var kept = previous[plan.key]
    var entry = kept && kept.json === plan.json ? kept.entry : plan.entry
    next[plan.key] = { id: plan.id, json: plan.json, entry: entry, custom: plan.custom, section: plan.section, index: plan.index }
    bySection[plan.section].push(plan.key)
    entries[plan.key] = entry
  })
  state.widgets = next
  return { sections: bySection, keys: Object.keys(next).sort(), entries: entries }
}

// Display cutouts (a camera notch at the top of a laptop panel) are described
// by the platform's own package, in /usr/share/shell-platform/display-cutouts.json:
//
//   { "panels": [ { "connector": "eDP", "width": 3024, "height": 1964, "top": 64 } ] }
//
// A panel matches a screen whose connector name starts with `connector` and
// whose mode is width x height physical pixels; `top` is how many physical rows
// at its top the cutout covers. Anything malformed is dropped.
function parseCutouts(text) {
  var parsed
  try {
    parsed = JSON.parse(String(text || ""))
  } catch (error) {
    return []
  }
  var panels = parsed && Array.isArray(parsed.panels) ? parsed.panels : []
  var cutouts = []
  for (var i = 0; i < panels.length; i++) {
    var panel = panels[i] || {}
    var width = Number(panel.width)
    var height = Number(panel.height)
    var top = Number(panel.top)
    if (typeof panel.connector !== "string" || panel.connector === "") continue
    if (!(width > 0) || !(height > 0) || !(top > 0) || top >= height) continue
    cutouts.push({ connector: panel.connector, width: width, height: height, top: top })
  }
  return cutouts
}

// The cutout at the top of this screen, in logical pixels, or 0. `mode` is the
// output's physical mode as Hyprland reports it ({ width, height, transform }).
// Qt's devicePixelRatio is a whole number even at a fractional scale, so the
// logical size times it rebuilds the mode only at whole scales; that stands in
// just until Hyprland's answer arrives. A mode Hyprland reports that matches no
// panel has no cutout.
function cutoutTop(cutouts, screenName, logicalWidth, logicalHeight, devicePixelRatio, mode) {
  var name = String(screenName || "")
  var logical = Number(logicalWidth)
  var logicalTall = Number(logicalHeight)
  if (!(logical > 0) || !(logicalTall > 0)) return 0
  var width = Number(mode && mode.width)
  var height = Number(mode && mode.height)
  if (width > 0 && height > 0) {
    // Turned a quarter or upside down, the cutout is on another edge.
    var transform = Number(mode.transform) || 0
    if (transform !== 0 && transform !== 4) return 0
    if ((width > height) !== (logical > logicalTall)) return 0
  } else {
    var scale = Number(devicePixelRatio) > 0 ? Number(devicePixelRatio) : 1
    width = Math.round(logical * scale)
    height = Math.round(logicalTall * scale)
  }
  var list = Array.isArray(cutouts) ? cutouts : []
  for (var i = 0; i < list.length; i++) {
    var panel = list[i]
    if (name.indexOf(panel.connector) !== 0) continue
    // Logical sizes are rounded, so a rebuilt mode can be a couple of pixels off.
    if (Math.abs(width - panel.width) <= 4 && Math.abs(height - panel.height) <= 4)
      return Math.ceil(panel.top * logical / width)
  }
  return 0
}

// The height a top bar on this screen must reach to cover its cutout, or a
// calibrated [bar] notch-height in its place. A screen without a cutout, or a
// bar on another edge, has no floor, so a calibration never reaches an
// external monitor.
function notchFloor(cutouts, position, screenName, logicalWidth, logicalHeight, devicePixelRatio, mode, calibrated) {
  if (position !== "top") return 0
  var top = cutoutTop(cutouts, screenName, logicalWidth, logicalHeight, devicePixelRatio, mode)
  if (!(top > 0)) return 0
  return Number(calibrated) > 0 ? Math.round(Number(calibrated)) : top
}

// A cutout covers the middle of a top bar, so that bar draws its center
// section beside the right one.
function centerBesideRight(cutouts, position, screenName, logicalWidth, logicalHeight, devicePixelRatio, mode) {
  return position === "top" && cutoutTop(cutouts, screenName, logicalWidth, logicalHeight, devicePixelRatio, mode) > 0
}

// Whether a top bar can't tell its floor yet: Hyprland hasn't reported the
// screen's mode, the logical size times Qt's ratio matched no panel (as at a
// fractional scale), and a described panel's connector matches the screen, so
// the mode may still bring a cutout. Such a bar waits for the mode before it
// maps rather than guess a floor. A screen no entry's connector matches never
// waits.
function cutoutPending(cutouts, position, screenName, logicalWidth, logicalHeight, devicePixelRatio, mode) {
  if (position !== "top") return false
  if (Number(mode && mode.width) > 0 && Number(mode && mode.height) > 0) return false
  var name = String(screenName || "")
  var list = Array.isArray(cutouts) ? cutouts : []
  var described = false
  for (var i = 0; i < list.length; i++) {
    if (name.indexOf(list[i].connector) === 0) described = true
  }
  return described && !(cutoutTop(cutouts, screenName, logicalWidth, logicalHeight, devicePixelRatio, mode) > 0)
}

// The bar's thickness on the screen with this name, from the sizes a bar
// publishes by screen name, or `fallback` (its configured size) for a screen
// it has none for.
function barSizeFor(sizes, screenName, fallback) {
  var name = String(screenName || "")
  var size = sizes && Object.prototype.hasOwnProperty.call(sizes, name) ? Number(sizes[name]) : 0
  return size > 0 ? size : fallback
}

if (typeof module !== "undefined") {
  module.exports = {
    barSizeFor: barSizeFor,
    centerBesideRight: centerBesideRight,
    cutoutPending: cutoutPending,
    cutoutTop: cutoutTop,
    isDrawnSlot: isDrawnSlot,
    notchFloor: notchFloor,
    parseCutouts: parseCutouts,
    pickDrawnSlot: pickDrawnSlot,
    pickPanelSlot: pickPanelSlot,
    layoutWidgets: layoutWidgets,
    navigationRegions: navigationRegions,
    slotEdge: slotEdge,
    sections: sections,
    normalizePosition: normalizePosition,
    entrySettings: entrySettings,
    entryId: entryId,
    moduleString: moduleString,
    expandPath: expandPath,
    customModuleSafeName: customModuleSafeName,
    customModuleType: customModuleType,
    customModulePath: customModulePath
  }
}

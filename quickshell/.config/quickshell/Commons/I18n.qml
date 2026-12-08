pragma Singleton
import QtQuick
import Quickshell.Io
import "Plural.js" as Plural
import "Numbers.js" as Numbers

// Display strings for the shell, from i18n/en.json. Use as
// I18n.t("common.search"), with .arg(...) for %1 holes, and
// I18n.tn(key, count).arg(I18n.formatNumber(count)) for an entry with plural
// forms.
QtObject {
  id: root

  readonly property string language: "en"
  readonly property string formatLocale: "en-US"
  readonly property string decimal: "."
  readonly property string zeroDigit: "0"
  readonly property bool rightToLeft: false

  // Reading text() makes blockLoading take effect on the first lookup.
  readonly property var strings: parseCatalog(catalogFile.text())

  // The optional fallback is what imperative callers (the JS models) pass
  // as their English text: for a key the catalog does not carry, they keep
  // sensible English instead of a raw key.
  function t(key, fallback) {
    var value = root.strings[key]
    if (value && typeof value === "object") value = value.other
    if (typeof value === "string" && value.length > 0) return value
    return fallback !== undefined ? fallback : key
  }

  // The form of a plural entry for count (Plural.js).
  function tn(key, count, fallback) {
    var value = Plural.pick(root.strings[key], "en", count)
    if (typeof value === "string" && value.length > 0) return value
    return fallback !== undefined ? fallback : key
  }

  // A number written ungrouped. Pass decimals to round; without them the
  // value is written as it is.
  function formatNumber(value, decimals) {
    return Numbers.format(value, decimals, root.decimal, root.zeroDigit)
  }

  function parseCatalog(raw) {
    try {
      var parsed = JSON.parse(raw || "{}")
      return (parsed && typeof parsed === "object" && !Array.isArray(parsed)) ? parsed : ({})
    } catch (e) {
      return ({})
    }
  }

  property FileView catalogFile: FileView {
    path: Paths.shellDir + "/i18n/en.json"
    printErrors: false
    blockLoading: true
  }
}

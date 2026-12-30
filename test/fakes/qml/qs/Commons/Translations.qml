import QtQuick
import "Plural.js" as Plural

// Fake do Commons.Translations com a mesma ordem de fallback do real
// (idioma, idioma base, en.json, chave), lendo os catálogos por XHR em vez
// de WatchedFile. Exige QML_XHR_ALLOW_FILE_READ=1 (test/qml.bats).
QtObject {
  id: root

  property var directory: ""

  readonly property string language: I18n.language
  readonly property string baseLanguage: language.split("-")[0]

  readonly property var englishStrings: read("en")
  readonly property var baseStrings: baseLanguage !== language ? read(baseLanguage) : ({})
  readonly property var languageStrings: read(language)
  readonly property var strings: {
    var merged = ({})
    var layers = [root.englishStrings, root.baseStrings, root.languageStrings]
    for (var i = 0; i < layers.length; i++)
      for (var key in layers[i]) merged[key] = layers[i][key]
    return merged
  }

  function read(code) {
    var request = new XMLHttpRequest()
    request.open("GET", String(root.directory).replace(/\/+$/, "") + "/" + code + ".json", false)
    try {
      request.send()
      return JSON.parse(request.responseText || "{}")
    } catch (e) {
      return ({})
    }
  }

  function t(key, fallback) {
    var value = root.strings[key]
    if (value && typeof value === "object") value = value.other
    if (typeof value === "string" && value.length > 0) return value
    return fallback !== undefined ? fallback : key
  }

  function tn(key, count, fallback) {
    var layers = [[root.languageStrings, root.language], [root.baseStrings, root.baseLanguage], [root.englishStrings, "en"]]
    for (var i = 0; i < layers.length; i++) {
      var value = Plural.pick(layers[i][0][key], layers[i][1], count)
      if (typeof value === "string" && value.length > 0) return value
    }
    return fallback !== undefined ? fallback : key
  }
}

import QtQuick
import QtTest
import "../fakes/qml/qs/Commons/Plural.js" as Plural

// Plurais de cada catálogo com exatamente as categorias CLDR do idioma, pelas
// regras do Omarchy (Plural.js): forma faltando cai no "other" e soa errado;
// forma sobrando nunca é usada (docs/decisoes.md D32).
TestCase {
  name: "Catalogs"

  function read(path) {
    var request = new XMLHttpRequest()
    request.open("GET", Qt.resolvedUrl(path), false)
    request.send()
    return request.responseText
  }

  function languages() {
    return read("../languages.txt").split("\n").filter(function(code) { return code !== "" })
  }

  function test_plurais_com_as_categorias_do_idioma() {
    var wrong = []
    languages().forEach(function(code) {
      var catalog = JSON.parse(read("../../i18n/" + code + ".json"))
      var expected = Plural.categories(code).join(",")
      for (var key in catalog) {
        if (typeof catalog[key] !== "object") continue
        var found = Plural.ORDER.filter(function(name) { return catalog[key][name] !== undefined }).join(",")
        if (found !== expected) wrong.push(code + " " + key + ": " + found + " (esperado " + expected + ")")
      }
    })
    compare(wrong, [])
  }
}

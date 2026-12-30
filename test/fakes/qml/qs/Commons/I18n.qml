pragma Singleton
import QtQuick
import "Numbers.js" as Numbers

// Fake do Commons.I18n: o teste escolhe o idioma em "language", em vez do
// ~/.config/omarchy/language. Só os idiomas que os testes usam.
QtObject {
  id: root

  property string language: "en"

  readonly property var registry: ({
    "en": { formatLocale: "en-US", decimal: ".", zeroDigit: "0" },
    "pt-BR": { formatLocale: "pt-BR", decimal: ",", zeroDigit: "0" },
    "fa": { formatLocale: "fa-IR", decimal: "٫", zeroDigit: "۰", direction: "rtl" }
  })
  readonly property var localeSettings: registry[language] || ({})
  readonly property string formatLocale: localeSettings.formatLocale || "en-US"
  readonly property string decimal: localeSettings.decimal || "."
  readonly property string zeroDigit: localeSettings.zeroDigit || "0"
  readonly property bool rightToLeft: localeSettings.direction === "rtl"

  function formatNumber(value, decimals) {
    return Numbers.format(value, decimals, root.decimal, root.zeroDigit)
  }
}

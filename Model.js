.pragma library

// Regras de apresentação da pílula, sem estado e sem dependência do Omarchy,
// para poderem ser testadas com o qmltestrunner.

// A fonte não tem "escudo com relógio" (PRD RF4); "refresh" sugere refazer.
var ICONS = {
  fresh: "\u{f0498}",    // md-shield
  stale: "\u{f00aa}",    // md-shield_refresh
  never: "\u{f00aa}",
  overdue: "\u{f0ecc}",  // md-shield_alert
  infected: "\u{f13da}", // md-shield_bug
  scanning: "\u{f0d9a}"  // md-shield_search
}

// Objeto JSON, ou null se o texto estiver vazio, truncado ou não for objeto.
function parseObject(text) {
  try {
    var value = JSON.parse(text)
    return value !== null && typeof value === "object" && !Array.isArray(value) ? value : null
  } catch (e) {
    return null
  }
}

function parseHistory(text) {
  return String(text || "").split("\n").map(parseObject).filter(function(scan) { return scan !== null })
}

// Canceladas e com erro não contam: não provam que o $HOME foi verificado.
function isCompletedFull(scan) {
  return scan.type === "full"
    && (scan.status === "ok" || scan.status === "infected")
    && !isNaN(new Date(scan.ended).getTime())
}

function lastFullScan(scans) {
  for (var i = scans.length - 1; i >= 0; i--)
    if (isCompletedFull(scans[i])) return scans[i]
  return null
}

function dayNumber(date) {
  return Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / 86400000
}

// Dias de calendário desde a varredura; -1 se nunca houve.
function daysSince(scan, now) {
  if (!scan) return -1
  return Math.max(0, dayNumber(now) - dayNumber(new Date(scan.ended)))
}

function threshold(value, fallback) {
  var days = Number(value)
  return isFinite(days) && days >= 0 ? days : fallback
}

// O alerta vence a varredura em andamento: só some com a revisão (RF8).
function pillState(days, running, hasAlert, warnDays, urgentDays) {
  if (hasAlert) return "infected"
  if (running) return "scanning"
  if (days < 0) return "never"
  if (days > urgentDays) return "overdue"
  return days > warnDays ? "stale" : "fresh"
}

function pillIcon(state) {
  return ICONS[state] || ICONS.fresh
}

// Uma mensagem é chave do catálogo em i18n/, argumentos para %1, %2… e,
// se tiver plural, a contagem; o QML traduz com translate() (docs/decisoes.md D29).
function message(key, args, count) {
  return { key: key, args: args || [], count: count }
}

// "Hoje" e "há N dias" são frases inteiras em cada lugar: juntar pedaços
// traduzidos quebra em idiomas com outra ordem de palavras.
var SINCE = {
  pill: { never: "pill.never", today: "pill.today", daysAgo: "pill.daysAgo" },
  hero: { never: "hero.never", today: "hero.today", daysAgo: "hero.daysAgo" },
  tooltip: { never: "tooltip.never", today: "tooltip.today", daysAgo: "tooltip.daysAgo" }
}

function sinceMessage(keys, days) {
  if (days < 0) return message(keys.never)
  if (days === 0) return message(keys.today)
  return message(keys.daysAgo, [days], days)
}

function pillText(days, running) {
  return running ? message("pill.scanning") : sinceMessage(SINCE.pill, days)
}

function heroTitle(days) {
  return sinceMessage(SINCE.hero, days)
}

function tooltip(days, running, hasAlert) {
  if (hasAlert) return message(running ? "tooltip.alertScanning" : "tooltip.alert")
  return running ? message("tooltip.scanning") : sinceMessage(SINCE.tooltip, days)
}

// strings é um Commons.Translations; numbers, o Commons.I18n, para números
// no idioma do Omarchy. Uma passada só: um %1 dentro de um caminho fica intacto.
// Vazio enquanto o painel ainda não recebeu os catálogos do BarWidget.
function translate(msg, strings, numbers) {
  if (!msg) return ""
  if (msg.text !== undefined) return msg.text
  if (!strings) return ""
  var text = msg.count === undefined ? strings.t(msg.key) : strings.tn(msg.key, msg.count)
  return text.replace(/%([1-9])/g, function(hole, index) {
    var arg = msg.args[index - 1]
    if (arg === undefined) return hole
    return typeof arg === "number" ? numbers.formatNumber(arg) : String(arg)
  })
}

// Caminho local de uma URL file://, com espaços e acentos decodificados.
function localPath(url) {
  return decodeURIComponent(String(url).replace(/^file:\/\//, ""))
}

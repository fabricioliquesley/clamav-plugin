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

function pillText(days, running) {
  if (running) return "varrendo…"
  if (days < 0) return "nunca"
  if (days === 0) return "hoje"
  return days === 1 ? "há 1 dia" : "há " + days + " dias"
}

function heroTitle(days) {
  return days < 0 ? "Nenhuma varredura completa" : "Última varredura completa " + pillText(days, false)
}

function tooltip(days, running, hasAlert) {
  if (hasAlert) return "ClamAV: ameaça detectada, revise o alerta" + (running ? " (varrendo…)" : "")
  if (running) return "ClamAV: varrendo…"
  if (days < 0) return "ClamAV: nenhuma varredura completa"
  return "ClamAV: última varredura completa " + pillText(days, false)
}

// Caminho local de uma URL file://, com espaços e acentos decodificados.
function localPath(url) {
  return decodeURIComponent(String(url).replace(/^file:\/\//, ""))
}

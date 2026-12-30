.pragma library
.import "Model.js" as Model

// Regras de apresentação do painel, sem estado (ver Model.js).

var HISTORY_ROWS = 10  // RF5
var RECENT_FOLDERS = 5

// Os textos são chaves de i18n/; o QML traduz com Model.translate() (D29).
var STATUS = {
  ok: { icon: "\u{f0565}", label: "status.ok" },             // md-shield_check
  infected: { icon: "\u{f13da}", label: "status.infected" }, // md-shield_bug
  error: { icon: "\u{f0ecc}", label: "status.error" },       // md-shield_alert
  cancelled: { icon: "\u{f099e}", label: "status.cancelled" } // md-shield_off
}

var DEPENDENCIES = {
  jq: "dependency.jq",
  clamav: "dependency.clamav",
  clamd: "dependency.clamd"
}

function recentScans(scans) {
  return scans.slice(-HISTORY_ROWS).reverse()
}

function recentFolders(scans) {
  var folders = []
  for (var i = scans.length - 1; i >= 0 && folders.length < RECENT_FOLDERS; i--)
    if (scans[i].type === "folder" && scans[i].target && folders.indexOf(scans[i].target) === -1)
      folders.push(scans[i].target)
  return folders
}

function pad(number) {
  return (number < 10 ? "0" : "") + number
}

// Mesmo formato da notificação do wrapper. Sem zero à esquerda: os números
// passam pelo formatNumber do idioma, que não preenche (docs/decisoes.md D35).
function formatDuration(seconds) {
  if (typeof seconds !== "number") return null
  if (seconds >= 3600) return Model.message("duration.hours", [Math.floor(seconds / 3600), Math.floor(seconds % 3600 / 60)])
  if (seconds >= 60) return Model.message("duration.minutes", [Math.floor(seconds / 60), seconds % 60])
  return Model.message("duration.seconds", [seconds])
}

function formatFiles(count) {
  if (typeof count !== "number") return null
  return Model.message("history.files", [count], count)
}

// Data e hora curtas no formato do idioma. localeName é o formatLocale do
// Commons.I18n: Qt.formatDateTime e Qt.locale() sem nome seguem o LANG com que
// o shell iniciou, não a troca de idioma (docs/decisoes.md D33).
var SHORT_FORMAT = 1 // Locale.ShortFormat, que não existe numa .pragma library

function formatStarted(started, localeName) {
  var date = new Date(started)
  return isNaN(date.getTime()) ? "" : date.toLocaleString(Qt.locale(localeName), SHORT_FORMAT)
}

function elapsed(started, now) {
  var seconds = Math.max(0, Math.floor((now - new Date(started)) / 1000)) || 0
  return [Math.floor(seconds / 3600), Math.floor(seconds % 3600 / 60), seconds % 60].map(pad).join(":")
}

function shortPath(path, home) {
  var text = String(path || "")
  if (text === home) return "~"
  return text.indexOf(home + "/") === 0 ? "~" + text.slice(home.length) : text
}

// O wrapper recebe o caminho sem passar por um shell, que expandiria o "~".
function expandPath(text, home) {
  var path = String(text || "").trim()
  return path === "~" || path.indexOf("~/") === 0 ? home + path.slice(1) : path
}

// Sem nenhuma exclusão, o wrapper aplica as padrão dele.
function fullScanArgs(exclusions) {
  var args = ["full"]
  String(exclusions || "").split(",").forEach(function(pattern) {
    if (pattern.trim() !== "") args.push("--exclude", pattern.trim())
  })
  return args
}

function alertSummary(text) {
  var alert = Model.parseObject(text)
  var summary = { paths: [], logs: [] }
  var scans = alert && Array.isArray(alert.scans) ? alert.scans : []
  scans.forEach(function(scan) {
    if (scan.log) summary.logs.push(scan.log)
    ;(scan.infected || []).forEach(function(file) {
      if (summary.paths.indexOf(file.path) === -1) summary.paths.push(file.path)
    })
  })
  return summary
}

function alertTitle(count) {
  if (count === 0) return Model.message("alert.threat")
  return Model.message("alert.infectedFiles", [count], count)
}

function dependencyWarnings(output) {
  return String(output || "").split("\n")
    .filter(function(name) { return DEPENDENCIES[name] !== undefined })
    .map(function(name) { return Model.message(DEPENDENCIES[name]) })
}

// O wrapper já escreve o erro no idioma do usuário (docs/decisoes.md D31).
function errorMessage(stderr, exitCode) {
  var text = String(stderr || "").trim().replace(/^clamav-scan: /, "")
  return text !== "" ? { text: text } : Model.message("panel.commandFailed", [exitCode])
}

function statusIcon(status) {
  return (STATUS[status] || STATUS.error).icon
}

function statusLabel(status, infected) {
  if (status === "infected" && infected > 0) return Model.message("status.infectedCount", [infected], infected)
  return Model.message((STATUS[status] || STATUS.error).label)
}

function moveCursor(targets, current, step) {
  if (targets.length === 0) return ""
  var index = targets.indexOf(current)
  if (index === -1) return targets[0]
  return targets[Math.max(0, Math.min(targets.length - 1, index + step))]
}

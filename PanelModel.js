.pragma library
.import "Model.js" as Model

// Regras de apresentação do painel, sem estado (ver Model.js).

var HISTORY_ROWS = 10  // RF5
var RECENT_FOLDERS = 5

var STATUS = {
  ok: { icon: "\u{f0565}", label: "sem ameaças" },     // md-shield_check
  infected: { icon: "\u{f13da}", label: "infectado" }, // md-shield_bug
  error: { icon: "\u{f0ecc}", label: "erro" },         // md-shield_alert
  cancelled: { icon: "\u{f099e}", label: "cancelada" } // md-shield_off
}

var DEPENDENCIES = {
  jq: "O jq não está instalado, e sem ele nenhuma varredura roda. Instale com: sudo pacman -S jq",
  clamav: "O ClamAV não está instalado. Instale com: sudo pacman -S clamav",
  clamd: "O clamd está parado: será usado o clamscan, bem mais lento. Ative com: sudo systemctl enable --now clamav-daemon"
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

// Mesmo formato da notificação do wrapper.
function formatDuration(seconds) {
  if (typeof seconds !== "number") return ""
  if (seconds >= 3600) return Math.floor(seconds / 3600) + "h " + pad(Math.floor(seconds % 3600 / 60)) + "min"
  if (seconds >= 60) return Math.floor(seconds / 60) + "min " + pad(seconds % 60) + "s"
  return seconds + "s"
}

// Separador de milhar fixo: toLocaleString depende do locale do sistema.
function formatFiles(count) {
  if (typeof count !== "number") return ""
  var digits = String(count).replace(/\B(?=(\d{3})+(?!\d))/g, ".")
  return digits + (count === 1 ? " arquivo" : " arquivos")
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
  if (count === 0) return "Ameaça detectada"
  return count === 1 ? "1 arquivo infectado" : count + " arquivos infectados"
}

function dependencyWarnings(output) {
  return String(output || "").split("\n")
    .filter(function(name) { return DEPENDENCIES[name] !== undefined })
    .map(function(name) { return DEPENDENCIES[name] })
}

function errorMessage(stderr, exitCode) {
  var text = String(stderr || "").trim().replace(/^clamav-scan: /, "")
  return text !== "" ? text : "O comando falhou (código " + exitCode + ")."
}

function statusIcon(status) {
  return (STATUS[status] || STATUS.error).icon
}

function statusLabel(status, infected) {
  if (status === "infected" && infected > 0) return infected + (infected === 1 ? " infectado" : " infectados")
  return (STATUS[status] || STATUS.error).label
}

function moveCursor(targets, current, step) {
  if (targets.length === 0) return ""
  var index = targets.indexOf(current)
  if (index === -1) return targets[0]
  return targets[Math.max(0, Math.min(targets.length - 1, index + step))]
}

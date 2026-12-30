import QtQuick
import QtTest
import qs.Commons as Commons
import "../../Model.js" as Model

TestCase {
  name: "Model"

  readonly property date now: new Date(2026, 11, 28, 10, 0, 0)

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../../i18n") }

  function init() {
    Commons.I18n.language = "pt-BR"
  }

  function tr(msg) {
    return Model.translate(msg, strings, Commons.I18n)
  }

  function line(fields) {
    var scan = { type: "full", status: "ok", ended: "2026-12-25T10:00:00" }
    for (var key in fields) scan[key] = fields[key]
    return JSON.stringify(scan)
  }

  function test_history_ignora_linhas_corrompidas() {
    var scans = Model.parseHistory(line({ id: "a" }) + "\n{\"id\":\"trunc\n\n42\nnull\n" + line({ id: "b" }) + "\n")
    compare(scans.map(function(scan) { return scan.id }), ["a", "b"])
  }

  function test_history_vazio() {
    compare(Model.parseHistory(""), [])
  }

  function test_objeto_json_invalido_ou_ausente_vira_null() {
    compare(Model.parseObject(""), null)
    compare(Model.parseObject("{\"id\":"), null)
    compare(Model.parseObject("[1]"), null)
    compare(Model.parseObject("{\"id\":\"x\"}").id, "x")
  }

  // Só varreduras completas concluídas contam (docs/decisoes.md D12).
  function test_ultima_completa_data() {
    return [
      { tag: "ok conta", last: { id: "z" }, expected: "z" },
      { tag: "infected conta", last: { id: "z", status: "infected" }, expected: "z" },
      { tag: "cancelled não conta", last: { id: "z", status: "cancelled" }, expected: "a" },
      { tag: "error não conta", last: { id: "z", status: "error" }, expected: "a" },
      { tag: "folder não conta", last: { id: "z", type: "folder" }, expected: "a" },
      { tag: "data inválida não conta", last: { id: "z", ended: "ontem" }, expected: "a" }
    ]
  }

  function test_ultima_completa(row) {
    var scans = Model.parseHistory(line({ id: "a" }) + "\n" + line(row.last))
    compare(Model.lastFullScan(scans).id, row.expected)
  }

  function test_sem_varredura_completa() {
    compare(Model.lastFullScan([]), null)
    compare(Model.daysSince(null, now), -1)
  }

  // Dias de calendário: "hoje" não pode descrever a noite de ontem (D13).
  function test_dias_data() {
    return [
      { tag: "mesmo dia", ended: "2026-12-28T00:05:00", expected: 0 },
      { tag: "ontem à noite", ended: "2026-12-27T23:50:00", expected: 1 },
      { tag: "sete dias", ended: "2026-12-21T18:00:00", expected: 7 },
      { tag: "relógio atrasado", ended: "2026-12-30T10:00:00", expected: 0 }
    ]
  }

  function test_dias(row) {
    compare(Model.daysSince({ ended: row.ended }, now), row.expected)
  }

  function test_estado_data() {
    return [
      { tag: "7 dias", days: 7, expected: "fresh" },
      { tag: "8 dias", days: 8, expected: "stale" },
      { tag: "14 dias", days: 14, expected: "stale" },
      { tag: "15 dias", days: 15, expected: "overdue" },
      { tag: "nunca", days: -1, expected: "never" },
      { tag: "varrendo", days: 20, running: true, expected: "scanning" },
      { tag: "alerta", days: 0, alert: true, expected: "infected" },
      { tag: "alerta durante varredura", days: 0, alert: true, running: true, expected: "infected" }
    ]
  }

  function test_estado(row) {
    compare(Model.pillState(row.days, row.running === true, row.alert === true, 7, 14), row.expected)
  }

  function test_limiares_configurados() {
    compare(Model.pillState(4, false, false, 3, 5), "stale")
    compare(Model.pillState(6, false, false, 3, 5), "overdue")
  }

  function test_limiar_invalido_usa_o_padrao() {
    compare(Model.threshold("abc", 7), 7)
    compare(Model.threshold(-1, 7), 7)
    compare(Model.threshold("10", 7), 10)
    compare(Model.threshold(0, 7), 0)
  }

  function test_texto_data() {
    return [
      { tag: "nunca", days: -1, running: false, expected: "nunca" },
      { tag: "hoje", days: 0, running: false, expected: "hoje" },
      { tag: "singular", days: 1, running: false, expected: "há 1 dia" },
      { tag: "plural", days: 12, running: false, expected: "há 12 dias" },
      { tag: "varrendo", days: 12, running: true, expected: "varrendo…" }
    ]
  }

  function test_texto(row) {
    compare(tr(Model.pillText(row.days, row.running)), row.expected)
  }

  // O estado se distingue pelo ícone, não só pela cor (RF4).
  function test_cada_estado_tem_um_icone() {
    var icons = ["fresh", "stale", "overdue", "infected", "scanning"].map(Model.pillIcon)
    for (var i = 0; i < icons.length; i++) {
      verify(icons[i] !== "")
      compare(icons.indexOf(icons[i]), i)
    }
  }

  function test_url_vira_caminho_local() {
    compare(Model.localPath("file:///home/u/Meus%20plugins/a%C3%A7%C3%A3o"), "/home/u/Meus plugins/ação")
  }

  function test_tooltip() {
    compare(tr(Model.tooltip(-1, false, false)), "ClamAV: nenhuma varredura completa")
    compare(tr(Model.tooltip(0, false, false)), "ClamAV: última varredura completa hoje")
    compare(tr(Model.tooltip(12, false, false)), "ClamAV: última varredura completa há 12 dias")
    compare(tr(Model.tooltip(12, true, false)), "ClamAV: varrendo…")
    compare(tr(Model.tooltip(0, false, true)), "ClamAV: ameaça detectada, revise o alerta")
    compare(tr(Model.tooltip(0, true, true)), "ClamAV: ameaça detectada, revise o alerta (varrendo…)")
  }

  function test_titulo_do_painel() {
    compare(tr(Model.heroTitle(-1)), "Nenhuma varredura completa")
    compare(tr(Model.heroTitle(0)), "Última varredura completa hoje")
    compare(tr(Model.heroTitle(1)), "Última varredura completa há 1 dia")
  }

  function test_textos_em_ingles() {
    Commons.I18n.language = "en"
    compare(tr(Model.pillText(1, false)), "1 day ago")
    compare(tr(Model.pillText(12, false)), "12 days ago")
    compare(tr(Model.tooltip(-1, false, false)), "ClamAV: no full scan yet")
    compare(tr(Model.heroTitle(0)), "Last full scan today")
  }

  // Sem catálogo do idioma, vale o inglês (Commons.Translations).
  function test_idioma_sem_catalogo_usa_o_ingles() {
    Commons.I18n.language = "xx"
    compare(tr(Model.pillText(-1, false)), "never")
  }

  // Números saem com os dígitos do idioma (docs/decisoes.md D33).
  function test_numeros_seguem_o_idioma() {
    Commons.I18n.language = "fa"
    verify(tr(Model.pillText(12, false)).indexOf("۱۲") >= 0)
  }

  function test_argumento_com_porcento_fica_intacto() {
    compare(tr(Model.message("hero.scanning", ["/tmp/100%1"])), "Varrendo /tmp/100%1")
  }

  function test_texto_pronto_nao_passa_pelo_catalogo() {
    compare(tr({ text: "erro do wrapper" }), "erro do wrapper")
    compare(tr(null), "")
  }
}

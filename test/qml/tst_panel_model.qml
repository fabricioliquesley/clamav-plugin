import QtQuick
import QtTest
import qs.Commons as Commons
import "../../Model.js" as Model
import "../../PanelModel.js" as PanelModel

TestCase {
  name: "PanelModel"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../../i18n") }

  function init() {
    Commons.I18n.language = "pt-BR"
  }

  function tr(msg) {
    return Model.translate(msg, strings, Commons.I18n)
  }

  function folderScan(target) {
    return { type: "folder", target: target, status: "ok" }
  }

  function test_historico_traz_as_dez_ultimas_da_mais_nova_para_a_mais_velha() {
    var scans = []
    for (var i = 0; i < 12; i++) scans.push({ id: i })
    var recent = PanelModel.recentScans(scans)
    compare(recent.length, 10)
    compare(recent[0].id, 11)
    compare(recent[9].id, 2)
  }

  function test_pastas_recentes_sao_unicas_e_no_maximo_cinco() {
    var scans = ["/a", "/b", "/c", "/d", "/e", "/f", "/b"].map(folderScan)
    scans.push({ type: "full", target: "/home/u" })
    compare(PanelModel.recentFolders(scans), ["/b", "/f", "/e", "/d", "/c"])
  }

  function test_duracao_data() {
    return [
      { tag: "segundos", seconds: 42, expected: "42s" },
      { tag: "minutos", seconds: 125, expected: "2min 5s" },
      { tag: "horas", seconds: 3720, expected: "1h 2min" },
      { tag: "desconhecida", seconds: null, expected: "" }
    ]
  }

  function test_duracao(row) {
    compare(tr(PanelModel.formatDuration(row.seconds)), row.expected)
  }

  function test_arquivos_data() {
    return [
      { tag: "um", files: 1, expected: "1 arquivo" },
      // Sem separador de milhar, como no Omarchy (docs/decisoes.md D33).
      { tag: "milhares", files: 1234567, expected: "1234567 arquivos" },
      // Regra CLDR do pt-BR: 0 e 1 levam o singular.
      { tag: "zero", files: 0, expected: "0 arquivo" },
      { tag: "desconhecido", files: null, expected: "" }
    ]
  }

  function test_arquivos(row) {
    compare(tr(PanelModel.formatFiles(row.files)), row.expected)
  }

  // Formato curto do idioma do Omarchy, não o do LANG do shell (docs/decisoes.md D33).
  function test_data_no_formato_do_idioma() {
    compare(PanelModel.formatStarted("2026-12-28T10:03:00", "pt-BR"), "28/12/2026 10:03")
    // O espaço antes de "AM" muda com a versão do CLDR no Qt (U+202F hoje).
    verify(/^12\/28\/26 10:03\sAM$/.test(PanelModel.formatStarted("2026-12-28T10:03:00", "en-US")))
    compare(PanelModel.formatStarted("2026-12-28T10:03:00", "fa-IR"), "۲۰۲۶/۱۲/۲۸ ۱۰:۰۳")
    compare(PanelModel.formatStarted("ontem", "pt-BR"), "")
    compare(PanelModel.formatStarted(undefined, "pt-BR"), "")
  }

  function test_cronometro() {
    var started = "2026-12-28T10:00:00"
    compare(PanelModel.elapsed(started, new Date(2026, 11, 28, 11, 2, 3)), "01:02:03")
    compare(PanelModel.elapsed(started, new Date(2026, 11, 28, 9, 0, 0)), "00:00:00")
    compare(PanelModel.elapsed(undefined, new Date()), "00:00:00")
  }

  function test_caminhos_com_til() {
    compare(PanelModel.shortPath("/home/u/Área de trabalho", "/home/u"), "~/Área de trabalho")
    compare(PanelModel.shortPath("/home/u", "/home/u"), "~")
    compare(PanelModel.shortPath("/home/user2", "/home/u"), "/home/user2")
    compare(PanelModel.expandPath("  ~/Downloads ", "/home/u"), "/home/u/Downloads")
    compare(PanelModel.expandPath("~", "/home/u"), "/home/u")
    compare(PanelModel.expandPath("/tmp/~x", "/home/u"), "/tmp/~x")
  }

  function test_exclusoes_viram_argumentos() {
    compare(PanelModel.fullScanArgs(".cache, .local/share/Steam ,,"),
      ["full", "--exclude", ".cache", "--exclude", ".local/share/Steam"])
    compare(PanelModel.fullScanArgs(""), ["full"])
    compare(PanelModel.fullScanArgs([".cache", "a b"]), ["full", "--exclude", ".cache", "--exclude", "a b"])
  }

  function test_alerta_junta_varreduras_sem_repetir_arquivo() {
    var alert = PanelModel.alertSummary(JSON.stringify({ scans: [
      { log: "/l/1.log", infected: [{ path: "/a" }, { path: "/b" }] },
      { log: "/l/2.log", infected: [{ path: "/b" }, { path: "/c" }] }
    ] }))
    compare(alert.paths, ["/a", "/b", "/c"])
    compare(alert.logs, ["/l/1.log", "/l/2.log"])
  }

  function test_alerta_ilegivel_vira_lista_vazia() {
    compare(PanelModel.alertSummary("{\"sca").paths, [])
    compare(PanelModel.alertSummary("{\"scans\":[{}]}").paths, [])
  }

  function test_titulo_do_alerta() {
    compare(tr(PanelModel.alertTitle(0)), "Ameaça detectada")
    compare(tr(PanelModel.alertTitle(1)), "1 arquivo infectado")
    compare(tr(PanelModel.alertTitle(3)), "3 arquivos infectados")
  }

  function test_textos_do_painel_em_ingles() {
    Commons.I18n.language = "en"
    compare(tr(PanelModel.alertTitle(3)), "3 infected files")
    compare(tr(PanelModel.formatFiles(1)), "1 file")
    compare(tr(PanelModel.formatDuration(125)), "2min 5s")
    compare(tr(PanelModel.statusLabel("ok")), "clean")
  }

  function test_avisos_de_dependencia() {
    compare(PanelModel.dependencyWarnings("").length, 0)
    var warnings = PanelModel.dependencyWarnings("jq\nclamd\n")
    compare(warnings.length, 2)
    verify(tr(warnings[0]).indexOf("jq") >= 0)
    verify(tr(warnings[1]).indexOf("clamscan") >= 0)
  }

  function test_mensagem_de_erro_do_wrapper() {
    compare(tr(PanelModel.errorMessage("clamav-scan: pasta não encontrada: '/x'\n", 2)), "pasta não encontrada: '/x'")
    compare(tr(PanelModel.errorMessage("", 1)), "O comando falhou (código 1).")
  }

  function test_cada_status_tem_nome_e_icone() {
    ["ok", "infected", "error", "cancelled"].forEach(function(status) {
      verify(tr(PanelModel.statusLabel(status)) !== "")
      verify(PanelModel.statusIcon(status) !== "")
    })
    compare(tr(PanelModel.statusLabel("infected", 2)), "2 infectados")
    compare(tr(PanelModel.statusLabel("infected", 1)), "1 infectado")
  }

  function test_cursor_percorre_so_os_alvos_visiveis() {
    compare(PanelModel.moveCursor(["full", "folder"], "full", 1), "folder")
    compare(PanelModel.moveCursor(["full", "folder"], "folder", 1), "folder")
    compare(PanelModel.moveCursor(["full", "folder"], "", 1), "full")
    compare(PanelModel.moveCursor(["cancel"], "full", 1), "cancel")
    compare(PanelModel.moveCursor([], "full", 1), "")
  }
}

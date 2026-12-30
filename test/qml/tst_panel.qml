import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "../.." as Plugin

TestCase {
  id: testCase
  name: "Panel"
  when: windowShown
  visible: true
  width: 500
  height: 900

  readonly property string stateDir: "/home/teste/.local/state/clamav-widget"
  property Item popup: null

  Item {
    id: popupArea
    anchors.fill: parent
  }

  QtObject {
    id: fakeBar
    property color barForeground: "#444444"
    property color urgent: "#555555"
    property bool vertical: false
    property string fontFamily: "monospace"
    property Item popupParent: popupArea
    property var switched: []
    function switchPanelFrom(owner, direction) { switched = [owner, direction] }
  }

  Component {
    id: widgetComponent
    Plugin.BarWidget {}
  }

  function init() {
    FakeDisk.reset()
    Quickshell.environment = { HOME: "/home/teste" }
    Commons.I18n.language = "pt-BR"
  }

  function openPanel(settings) {
    var widget = createTemporaryObject(widgetComponent, testCase, { bar: fakeBar, settings: settings || {} })
    wait(1)
    findChild(widget, "pill").pressed(Qt.LeftButton)
    verify(widget.opened)
    popup = findChild(popupArea, "popup")
    wait(1)
    FakeDisk.calls = []
    return widget
  }

  function part(name) {
    return findChild(popupArea, name)
  }

  function parts(name) {
    var found = []
    function walk(item) {
      if (item.objectName === name) found.push(item)
      for (var i = 0; i < item.children.length; i++) walk(item.children[i])
    }
    walk(popupArea)
    return found
  }

  function click(name) {
    verify(part(name).visible)
    part(name).clicked()
    wait(1)
  }

  function writeScans(scans) {
    FakeDisk.write(stateDir + "/scans.jsonl", scans.map(function(scan) { return JSON.stringify(scan) }).join("\n"))
  }

  function startScan() {
    FakeDisk.write(stateDir + "/current.json",
      JSON.stringify({ target: "/home/teste/Fotos", started: new Date(Date.now() - 65000).toISOString() }))
  }

  function test_titulo_sem_varredura_completa() {
    openPanel()
    compare(part("hero").title, "Nenhuma varredura completa")
  }

  function test_clicar_de_novo_na_pilula_fecha() {
    var widget = openPanel()
    findChild(widget, "pill").pressed(Qt.LeftButton)
    verify(!widget.opened)
  }

  function test_escape_fecha() {
    var widget = openPanel()
    keyClick(Qt.Key_Escape)
    verify(!widget.opened)
  }

  function test_tab_passa_ao_painel_vizinho() {
    var widget = openPanel()
    keyClick(Qt.Key_Tab)
    compare(fakeBar.switched, [widget, 1])
  }

  function test_varredura_completa_repassa_as_exclusoes() {
    openPanel({ exclusions: ".cache, Meus Jogos" })
    click("full")
    compare(FakeDisk.calls, [["full", "--exclude", ".cache", "--exclude", "Meus Jogos"]])
  }

  function test_varredura_completa_usa_as_exclusoes_padrao() {
    openPanel()
    click("full")
    compare(FakeDisk.calls[0].length, 9)
  }

  function test_durante_a_varredura_so_ha_cancelar() {
    openPanel()
    verify(!part("cancel").visible)
    startScan()
    verify(part("cancel").visible)
    verify(!part("full").visible)
    verify(!part("choose").visible)
    compare(part("hero").title, "Varrendo ~/Fotos")
    tryVerify(function() { return /^00:01:0[5-9]$/.test(part("hero").meta) })
    click("cancel")
    compare(FakeDisk.calls, [["cancel"]])
  }

  function test_varrer_pasta_digitada() {
    openPanel()
    click("choose")
    verify(part("folderField").activeFocus)
    part("folderField").text = "~/Minhas Fotos"
    keyClick(Qt.Key_Return)
    wait(1)
    compare(FakeDisk.calls, [["folder", "/home/teste/Minhas Fotos"]])
    verify(!part("folderField").visible)
  }

  function test_pasta_inexistente_mostra_o_erro_e_mantem_o_campo() {
    openPanel()
    FakeDisk.results = { folder: { code: 2, err: "clamav-scan: pasta não encontrada: '/x'\n" } }
    click("choose")
    part("folderField").text = "/x"
    keyClick(Qt.Key_Return)
    wait(1)
    compare(part("actionError").text, "pasta não encontrada: '/x'")
    verify(part("folderField").visible)
  }

  function test_escape_no_campo_fecha_so_o_campo() {
    var widget = openPanel()
    click("choose")
    keyClick(Qt.Key_Escape)
    verify(!part("folderField").visible)
    verify(widget.opened)
    keyClick(Qt.Key_Escape)
    verify(!widget.opened)
  }

  function test_pasta_recente_pelo_teclado() {
    writeScans([{ type: "folder", target: "/a", status: "ok" }, { type: "folder", target: "/b", status: "ok" }])
    openPanel()
    click("choose")
    compare(parts("recentFolder").length, 2)
    keyClick(Qt.Key_Down)
    keyClick(Qt.Key_Down)
    keyClick(Qt.Key_Return)
    wait(1)
    compare(FakeDisk.calls, [["folder", "/a"]])
  }

  function test_alerta_lista_no_maximo_cinco_e_some_so_com_a_revisao() {
    openPanel()
    verify(!part("alert").visible)
    var infected = [1, 2, 3, 4, 5, 6, 7].map(function(i) { return { path: "/v/" + i } })
    FakeDisk.write(stateDir + "/alert.json", JSON.stringify({ scans: [{ log: "/l", infected: infected }] }))
    verify(part("alert").visible)
    verify(part("alertTitle").text.indexOf("7 arquivos infectados") >= 0)
    compare(part("alertTitle").color, Commons.Color.urgent)
    compare(part("alertHidden").text, "e mais 2")
    click("ack")
    compare(FakeDisk.calls, [["ack"]])
    verify(part("alert").visible)
    FakeDisk.remove(stateDir + "/alert.json")
    verify(!part("alert").visible)
  }

  function test_historico() {
    openPanel()
    verify(part("emptyHistory").visible)
    writeScans([
      { type: "full", target: "/home/teste", status: "ok", started: "2026-12-28T10:03:00", duration: 125, files: 48210 },
      { type: "folder", target: "/x", status: "infected", infected: 2, started: "2026-12-28T11:00:00", duration: 3 }
    ])
    var rows = parts("historyRow")
    compare(rows.length, 2)
    compare(findChild(rows[0], "status").text, "2 infectados")
    compare(findChild(rows[0], "status").color, Commons.Color.urgent)
    compare(rows[1].details, "Completa · 28/12/2026 10:03 · 2min 5s · 48210 arquivos")
    compare(findChild(rows[1], "status").color, Commons.Color.popups.text)
    verify(!part("emptyHistory").visible)
  }

  function test_painel_no_idioma_do_omarchy() {
    Commons.I18n.language = "en"
    FakeDisk.results = { check: { out: "clamd\n" } }
    openPanel()
    compare(part("full").text, "Full scan")
    compare(part("choose").text, "Scan folder…")
    compare(part("hero").title, "No full scan yet")
    compare(part("emptyHistory").text, "No scans recorded yet.")
    verify(parts("warning")[0].text.indexOf("clamd is stopped") === 0)
    compare(part("folderField").placeholderText, "Folder path, e.g. ~/Downloads")
  }

  // Trocar o idioma no Omarchy com o painel aberto atualiza os textos (RNF-T8).
  function test_troca_de_idioma_com_o_painel_aberto() {
    writeScans([{ type: "full", target: "/home/teste", status: "infected", infected: 2, started: "2026-12-28T10:03:00", duration: 3, files: 1 }])
    openPanel()
    var row = parts("historyRow")[0]
    compare(findChild(row, "status").text, "2 infectados")
    Commons.I18n.language = "en"
    compare(findChild(row, "status").text, "2 infected")
    verify(/^Full · 12\/28\/26 10:03\sAM · 3s · 1 file$/.test(row.details))
    compare(part("cancel").text, "Cancel")
  }

  function test_avisa_dependencias_ausentes_ao_abrir() {
    FakeDisk.results = { check: { out: "jq\nclamd\n" } }
    openPanel()
    compare(parts("warning").length, 2)
  }

  function test_varredura_orfa_e_recuperada_ao_iniciar() {
    createTemporaryObject(widgetComponent, testCase, { bar: fakeBar })
    wait(1)
    compare(FakeDisk.calls, [["recover"]])
  }
}

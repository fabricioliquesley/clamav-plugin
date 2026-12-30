import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "../.." as Plugin
import "../../Model.js" as Model

TestCase {
  id: testCase
  name: "BarWidget"
  when: windowShown
  width: 200
  height: 40

  readonly property string stateDir: "/home/teste/.local/state/clamav-widget"

  QtObject {
    id: fakeBar
    property color barForeground: "#444444"
    property color urgent: "#555555"
    property bool vertical: false
    property string fontFamily: "monospace"
    property Item popupParent: null
  }

  Component {
    id: widgetComponent
    Plugin.BarWidget {}
  }

  function init() {
    FakeDisk.reset()
    Quickshell.environment = { HOME: "/home/teste" }
    Commons.Style.reduceMotion = false
    fakeBar.vertical = false
    Commons.I18n.language = "pt-BR"
  }

  function createPill(settings) {
    var widget = createTemporaryObject(widgetComponent, testCase, { bar: fakeBar, settings: settings || {} })
    verify(widget)
    wait(1) // o mkdir termina depois da criação do widget
    return { widget: widget, button: findChild(widget, "pill") }
  }

  function writeFullScan(daysAgo) {
    var ended = new Date()
    ended.setDate(ended.getDate() - daysAgo)
    FakeDisk.write(stateDir + "/scans.jsonl",
      JSON.stringify({ type: "full", status: "ok", ended: ended.toISOString() }) + "\n")
  }

  function test_sem_historico_mostra_nunca() {
    var pill = createPill()
    compare(pill.button.labelText, "nunca")
    compare(pill.button.foreground, Commons.Color.accent)
  }

  function test_cor_por_faixa_data() {
    return [
      { tag: "neutra", days: 3, text: "há 3 dias", role: "foreground" },
      { tag: "aviso", days: 10, text: "há 10 dias", role: "warning" },
      { tag: "urgente", days: 20, text: "há 20 dias", role: "urgent" }
    ]
  }

  function test_cor_por_faixa(row) {
    var colors = { foreground: fakeBar.barForeground, warning: Commons.Color.warning, urgent: fakeBar.urgent }
    writeFullScan(row.days)
    var pill = createPill()
    compare(pill.button.labelText, row.text)
    compare(pill.button.foreground, colors[row.role])
  }

  // Na primeira execução a pasta de estado ainda não existe.
  function test_primeira_varredura_aparece_sem_recarregar() {
    var pill = createPill()
    writeFullScan(0)
    compare(pill.button.labelText, "hoje")
  }

  function test_varrendo_e_volta_ao_terminar() {
    writeFullScan(3)
    var pill = createPill()
    FakeDisk.write(stateDir + "/current.json", "{\"id\":\"x\"}")
    compare(pill.button.labelText, "varrendo…")
    compare(pill.button.foreground, fakeBar.barForeground)
    FakeDisk.remove(stateDir + "/current.json")
    compare(pill.button.labelText, "há 3 dias")
  }

  function test_alerta_fica_ate_ser_revisado() {
    var pill = createPill()
    FakeDisk.write(stateDir + "/alert.json", "{\"scans\":[]}")
    writeFullScan(0)
    compare(pill.button.foreground, fakeBar.urgent)
    compare(pill.button.text, Model.pillIcon("infected"))
    FakeDisk.remove(stateDir + "/alert.json")
    compare(pill.button.foreground, fakeBar.barForeground)
  }

  // Um alerta ilegível ainda é um alerta: esconder seria pior (RF8).
  function test_alerta_corrompido_ainda_alerta() {
    var pill = createPill()
    FakeDisk.write(stateDir + "/alert.json", "{\"sca")
    compare(pill.button.foreground, fakeBar.urgent)
  }

  function test_limiares_seguem_as_configuracoes_ao_vivo() {
    writeFullScan(10)
    var pill = createPill()
    pill.widget.settings = { warnDays: 2, urgentDays: 5 }
    compare(pill.button.foreground, fakeBar.urgent)
  }

  function test_cor_acompanha_a_troca_de_tema() {
    writeFullScan(20)
    var pill = createPill()
    fakeBar.urgent = "#666666"
    compare(pill.button.foreground, fakeBar.urgent)
  }

  function test_barra_vertical_mostra_so_o_icone() {
    writeFullScan(12)
    fakeBar.vertical = true
    var pill = createPill()
    compare(pill.button.labelText, "")
    compare(pill.button.tooltipText, "ClamAV: última varredura completa há 12 dias")
  }

  function test_pulsa_so_durante_a_varredura_e_com_animacoes_ligadas() {
    var pill = createPill()
    var layer = findChild(pill.widget, "pulseLayer")
    verify(!layer.pulsing)
    FakeDisk.write(stateDir + "/current.json", "{\"id\":\"x\"}")
    verify(layer.pulsing)
    tryVerify(function() { return layer.opacity < 1 })
    Commons.Style.reduceMotion = true
    verify(!layer.pulsing)
    compare(layer.opacity, 1)
  }

  function test_respeita_xdg_state_home() {
    Quickshell.environment = { HOME: "/home/teste", XDG_STATE_HOME: "/estado" }
    var pill = createPill()
    FakeDisk.write("/estado/clamav-widget/current.json", "{\"id\":\"x\"}")
    compare(pill.button.labelText, "varrendo…")
  }

  function test_textos_no_idioma_do_omarchy() {
    Commons.I18n.language = "en"
    writeFullScan(12)
    var pill = createPill()
    compare(pill.button.labelText, "12 days ago")
    compare(pill.button.tooltipText, "ClamAV: last full scan 12 days ago")
  }

  // Trocar o idioma no Omarchy atualiza a pílula sem recarregar (RNF-T8).
  function test_troca_de_idioma_ao_vivo() {
    writeFullScan(1)
    var pill = createPill()
    compare(pill.button.labelText, "há 1 dia")
    Commons.I18n.language = "en"
    compare(pill.button.labelText, "1 day ago")
  }

  function test_tamanho_vem_do_botao() {
    var pill = createPill()
    compare(pill.widget.implicitWidth, pill.button.implicitWidth)
    compare(pill.widget.implicitHeight, pill.button.implicitHeight)
  }
}

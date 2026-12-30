#!/usr/bin/env bats
#
# Testes do QML com o qmltestrunner, sem Quickshell nem Omarchy: os módulos
# "Quickshell" e "qs" vêm de test/fakes/qml.

setup() {
	ROOT="$BATS_TEST_DIRNAME/.."
	# No Arch as ferramentas do Qt 6 ficam fora do PATH.
	PATH="$PATH:/usr/lib/qt6/bin"
	export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
	# O fake do Commons.Translations lê os catálogos de i18n/ por XHR.
	export QML_XHR_ALLOW_FILE_READ=1
}

run_qml_test() { # run_qml_test <arquivo>
	command -v qmltestrunner >/dev/null || skip "qmltestrunner não encontrado; instale qt6-declarative"
	run timeout 60 qmltestrunner -import "$ROOT/test/fakes/qml" -input "$BATS_TEST_DIRNAME/qml/$1"
	echo "$output"
	[ "$status" -eq 0 ]
}

@test "modelo da pílula: histórico, dias, limiares, textos e ícones (RF4)" {
	run_qml_test tst_model.qml
}

@test "pílula: arquivos de estado, cores do tema, alerta e barra vertical (RF4, RF8, RNF-T8, RNF-T10)" {
	run_qml_test tst_bar_widget.qml
}

@test "modelo do painel: histórico, pastas, cronômetro, exclusões e alerta (RF1, RF2, RF5, RF8)" {
	run_qml_test tst_panel_model.qml
}

@test "painel: ações, teclado, alerta, histórico e avisos (RF2, RF5, RF7, RF8, RNF4, RNF-T9)" {
	run_qml_test tst_panel.qml
}

@test "catálogos: plurais com as categorias CLDR de cada idioma (D32)" {
	run_qml_test tst_catalogs.qml
}

#!/usr/bin/env bats
#
# Conformidade estática do plugin com o Omarchy (PRD §6 e §10).

setup() {
	cd "$BATS_TEST_DIRNAME/.."
	PATH="$PATH:/usr/lib/qt6/bin"
}

@test "manifest aponta para um BarWidget existente e usa o id do projeto" {
	[ "$(jq -r .id manifest.json)" = "fls.clamav" ]
	[ "$(jq -r .schemaVersion manifest.json)" = "1" ]
	[ -f "$(jq -r .entryPoints.barWidget manifest.json)" ]
}

@test "defaults e schema do manifest concordam" {
	run jq -e '.barWidget | .defaults == (.schema | map({(.key): .defaultValue}) | add)' manifest.json
	[ "$status" -eq 0 ]
}

@test "nenhuma cor fixa no QML (RNF-T1)" {
	run grep -nE '#[0-9a-fA-F]{3,8}\b|Qt\.rgba\(|"(red|yellow|white|black|green|blue|orange|gray|grey|transparent)"' ./*.qml
	echo "$output"
	[ "$status" -eq 1 ]
}

@test "qmllint sem avisos" {
	command -v qmllint >/dev/null || skip "qmllint não encontrado; instale qt6-declarative"
	run qmllint -I test/fakes/qml ./*.qml
	echo "$output"
	[ "$status" -eq 0 ]
	[[ $output != *Warning:* ]]
}

# Linhas de texto visível no QML com literal que não é chave do catálogo nem
# nome de estado ("pill.today", "infected").
fixed_display_text() {
	grep -nE '\b(text|placeholderText|tooltipText|labelText|title|meta):' ./*.qml |
		grep -v 'i18n: ignore' |
		perl -ne 'while (/"([^"]*)"/g) { my $s = $1; if ($s =~ /[[:alpha:]]/ && $s !~ /^[a-z]+(\.[A-Za-z]+)?$/) { print; last } }'
}

# Texto visível vem de i18n/ (docs/decisoes.md D27); marca e exceção
# deliberada levam "// i18n: ignore", como no Omarchy.
@test "nenhum texto visível fixo no QML" {
	run fixed_display_text
	echo "$output"
	[ -z "$output" ]
}

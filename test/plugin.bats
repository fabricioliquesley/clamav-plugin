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

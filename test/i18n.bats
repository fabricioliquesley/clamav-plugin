#!/usr/bin/env bats
#
# Catálogos de tradução em i18n/ (docs/decisoes.md D27 a D32). O en.json é a
# origem; os outros só traduzem as chaves dele, com os mesmos placeholders.

setup() {
	cd "$BATS_TEST_DIRNAME/.."
}

# Prefixos das chaves do plugin, para achá-las no código: entre aspas no QML
# e no JS, depois de "msg " no wrapper.
readonly KEY_NAME='(pill|hero|tooltip|panel|dependency|alert|history|status|duration|notify|error)\.[A-Za-z]+'

used_keys() {
	{
		# "alert.json" é o arquivo de estado, não uma chave.
		grep -ohE "\"$KEY_NAME\"" ./*.qml ./*.js | tr -d '"' | grep -vx 'alert.json'
		grep -ohE "msg $KEY_NAME" bin/clamav-scan bin/lib/*.sh | sed 's/^msg //'
	} | sort -u
}

catalog_keys() { # catalog_keys <arquivo>
	jq -r 'keys[]' "$1" | sort -u
}

@test "existem o catálogo de origem en.json e o pt-BR.json" {
	[ -f i18n/en.json ]
	[ -f i18n/pt-BR.json ]
}

@test "todo catálogo é um objeto JSON de strings ou de formas de plural" {
	for catalog in i18n/*.json; do
		run jq -e 'type == "object" and all(.[];
			type == "string" or (type == "object" and has("other")
				and all(keys[]; IN("zero", "one", "two", "few", "many", "other"))
				and all(.[]; type == "string" and . != "")))' "$catalog"
		echo "$catalog: $output"
		[ "$status" -eq 0 ]
	done
}

@test "plurais do en.json têm exatamente one e other" {
	run jq -e 'all(.[] | objects; keys == ["one", "other"])' i18n/en.json
	[ "$status" -eq 0 ]
}

@test "nenhum catálogo tem chave que o en.json não tem" {
	for catalog in i18n/*.json; do
		run comm -23 <(catalog_keys "$catalog") <(catalog_keys i18n/en.json)
		echo "$catalog: $output"
		[ -z "$output" ]
	done
}

@test "traduções mantêm os placeholders do inglês" {
	for catalog in i18n/*.json; do
		run jq -r --slurpfile en i18n/en.json '
			def holes: [scan("%[0-9]")] | unique;
			def other: if type == "object" then .other else . end;
			to_entries[]
			| .key as $key | ($en[0][$key] | other | holes) as $expected
			# "other" leva todos; as outras formas podem omitir o número.
			| select(($expected != (.value | other | holes))
				or ((.value | if type == "object" then [.[] | holes] else [holes] end)
					| any(. - $expected != [])))
			| $key' "$catalog"
		echo "$catalog: $output"
		[ -z "$output" ]
	done
}

@test "toda chave usada no código existe no en.json" {
	run comm -23 <(used_keys) <(catalog_keys i18n/en.json)
	echo "$output"
	[ -z "$output" ]
}

@test "toda chave do en.json é usada no código" {
	run comm -13 <(used_keys) <(catalog_keys i18n/en.json)
	echo "$output"
	[ -z "$output" ]
}

# test/languages.txt: os 50 códigos de default/i18n/locales.json do Omarchy 4.6.
@test "há um catálogo para cada idioma do Omarchy e nenhum a mais" {
	run diff <(sort test/languages.txt) <(ls i18n | sed 's/\.json$//' | sort)
	echo "$output"
	[ "$status" -eq 0 ]
}

# Tradução automática revisada por teste: nenhum idioma fica parcial (D32).
@test "todo catálogo traduz todas as chaves do en.json" {
	for catalog in i18n/*.json; do
		run comm -3 <(catalog_keys "$catalog") <(catalog_keys i18n/en.json)
		echo "$catalog: $output"
		[ -z "$output" ]
	done
}

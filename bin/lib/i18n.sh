# shellcheck shell=bash
#
# Textos do clamav-scan no idioma escolhido no Omarchy (Setup > Region >
# Language), lidos dos mesmos catálogos do QML em i18n/ (docs/decisoes.md D30).
# Exige jq; sem ele, quem chama usa inglês fixo.

I18N_DIR="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../../i18n"

# Código do idioma em ~/.config/omarchy/language; ausente ou inválido é inglês,
# como no Commons.I18n do Omarchy.
current_language() {
	local file="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/language" code=""
	[[ -r $file ]] && code=$(tr -d '[:space:]' <"$file")
	if [[ $code =~ ^[a-z]{2,3}(-[A-Za-z]{2})?$ ]]; then
		echo "$code"
		return
	fi
	echo en
}

# Catálogos do mais geral ao mais específico (en, idioma base, idioma), como
# o Commons.Translations: o último que tiver a chave vence.
catalog_files() {
	local language base code
	language=$(current_language)
	base=${language%%-*}
	for code in en "$base" "$language"; do
		[[ -f $I18N_DIR/$code.json ]] && echo "$I18N_DIR/$code.json"
	done | awk '!seen[$0]++'
}

# msg <chave> [argumentos]...: o texto com %1, %2… trocados numa passada só,
# para um %1 dentro de um caminho ficar intacto. Plurais usam a forma "other":
# as notificações evitam frases que dependem de plural (D30).
msg() {
	local key=$1
	shift
	# Sem jq resta a chave; o painel já avisa que o jq falta (RNF4).
	if ! command -v jq >/dev/null; then
		echo "$key"
		return
	fi
	local -a catalogs
	mapfile -t catalogs < <(catalog_files)
	jq -rn --arg key "$key" '
		[inputs | .[$key] // empty | if type == "object" then .other else . end] | last // $key
		| gsub("%(?<n>[1-9])"; $ARGS.positional[(.n | tonumber) - 1] // "%\(.n)")
	' "${catalogs[@]}" --args "$@"
}

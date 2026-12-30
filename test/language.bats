#!/usr/bin/env bats
#
# Textos do wrapper no idioma escolhido no Omarchy, pelos catálogos de i18n/
# (docs/decisoes.md D30, D31).

load test_helper

@test "sem idioma escolhido no Omarchy, notifica em inglês" {
	rm "$XDG_CONFIG_HOME/omarchy/language"
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls notify-send) == "-a | ClamAV | Scan finished | Files scanned: 2. No threats found. Duration: "*"s." ]]
}

@test "notifica no idioma escolhido no Omarchy" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls notify-send) == "-a | ClamAV | Varredura concluída | Arquivos varridos: 2. "* ]]
}

@test "idioma sem catálogo usa o inglês" {
	set_language xx
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls notify-send) == "-a | ClamAV | Scan finished | "* ]]
}

@test "arquivo de idioma com conteúdo inválido usa o inglês" {
	set_language "../../etc/passwd"
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls notify-send) == "-a | ClamAV | Scan finished | "* ]]
}

@test "erro que o painel mostra sai no idioma do Omarchy" {
	set_language en
	run "$SCAN_BIN" folder "$HOME/sumiu"
	[ "$status" -eq 2 ]
	[ "$output" = "clamav-scan: folder not found: '$HOME/sumiu'; enter an existing directory" ]
}

@test "um %1 no caminho não é tratado como placeholder" {
	set_language en
	run "$SCAN_BIN" folder "$HOME/100%1 x"
	[ "$output" = "clamav-scan: folder not found: '$HOME/100%1 x'; enter an existing directory" ]
}

@test "a unidade recebe a pasta de configuração do usuário para achar o idioma" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls systemd-run) == *"--setenv=XDG_CONFIG_HOME=$XDG_CONFIG_HOME"* ]]
}

@test "o log bruto fica em inglês em qualquer idioma (D31)" {
	make_clean_tree "$HOME/docs"
	FAKE_CLAMD_DOWN=1 "$SCAN_BIN" folder "$HOME/docs"
	grep -q "clamd is stopped: using clamscan" "$(last_scan log)"
}

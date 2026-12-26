#!/usr/bin/env bats

load test_helper


setup_home_tree() {
	make_clean_tree "$HOME/Documentos"
	make_clean_tree "$HOME/.cache/app"
	make_clean_tree "$HOME/.local/share/Trash/files"
	make_clean_tree "$HOME/.local/share/Steam/jogo"
	make_clean_tree "$HOME/projeto/node_modules/pkg"
	make_clean_tree "$HOME/projeto/src"
}

@test "full varre o HOME como tipo full (RF1)" {
	setup_home_tree
	"$SCAN_BIN" full
	[ "$(last_scan type)" = full ]
	[ "$(last_scan target)" = "$HOME" ]
	[[ $(calls systemd-run) == *"_run | full | $HOME"* ]]
}

@test "full sem --exclude aplica as exclusões padrão (RF1)" {
	setup_home_tree
	"$SCAN_BIN" full
	[ "$(last_scan files)" = 4 ]
	[[ $(calls systemd-run) == *"--exclude | .cache | --exclude | .local/share/Trash | --exclude | .local/share/Steam | --exclude | node_modules"* ]]
}

@test "--exclude substitui as exclusões padrão (RF1)" {
	setup_home_tree
	"$SCAN_BIN" full --exclude projeto
	# Fica só fora o projeto inteiro: Documentos, .cache, Trash e Steam = 8 arquivos.
	[ "$(last_scan files)" = 8 ]
}

@test "padrão sem / casa o nome em qualquer nível" {
	setup_home_tree
	"$SCAN_BIN" full --exclude node_modules
	[ "$(last_scan files)" = 10 ]
}

@test "padrão com / é relativo ao HOME" {
	setup_home_tree
	make_clean_tree "$HOME/outro/.local/share/Steam"
	"$SCAN_BIN" full --exclude .local/share/Steam
	[ "$(last_scan files)" = 12 ]
}

@test "--exclude sem padrão sai com código 2" {
	run "$SCAN_BIN" full --exclude
	[ "$status" -eq 2 ]
	[[ $output == *"argumento inválido: '--exclude'"* ]]
	[ -z "$(calls systemd-run)" ]
}

@test "argumento desconhecido em full sai com código 2" {
	run "$SCAN_BIN" full --rapido
	[ "$status" -eq 2 ]
	[[ $output == *"argumento inválido: '--rapido'"* ]]
}

@test "exclusões não se aplicam à varredura de pasta" {
	make_clean_tree "$HOME/projeto/node_modules/pkg"
	"$SCAN_BIN" folder "$HOME/projeto"
	[ "$(last_scan files)" = 2 ]
}

@test "full não varre o próprio diretório de estado do widget" {
	export XDG_STATE_HOME="$HOME/.local/state"
	STATE="$XDG_STATE_HOME/clamav-widget"
	make_clean_tree "$HOME/Documentos"
	"$SCAN_BIN" full
	"$SCAN_BIN" full
	[ "$(last_scan files)" = 2 ]
}

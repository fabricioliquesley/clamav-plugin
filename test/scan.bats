#!/usr/bin/env bats

load test_helper

@test "folder roda o wrapper na unidade clamav-scan com o estado do usuário (RNF1)" {
	make_clean_tree "$HOME/docs"
	run "$SCAN_BIN" folder "$HOME/docs"
	[ "$status" -eq 0 ]
	[[ $(calls systemd-run) == *"--user | --unit=clamav-scan"* ]]
	[[ $(calls systemd-run) == *"--setenv=XDG_STATE_HOME=$XDG_STATE_HOME"* ]]
	[[ $(calls systemd-run) == *"_run | folder | $HOME/docs"* ]]
}

@test "varredura limpa grava linha ok no histórico (RF3)" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = ok ]
	[ "$(last_scan type)" = folder ]
	[ "$(last_scan target)" = "$HOME/docs" ]
	[ "$(last_scan engine)" = clamdscan ]
	[ "$(last_scan files)" = 2 ]
	[ "$(last_scan infected)" = 0 ]
	[ "$(last_scan duration)" -ge 0 ]
	[ -n "$(last_scan started)" ]
	[ -n "$(last_scan ended)" ]
}

@test "cada varredura gera um log bruto (RF3)" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ -f "$(last_scan log)" ]
	[[ $(last_scan log) == "$STATE/logs/"*.log ]]
}

@test "usa clamdscan com multiscan, fdpass, só infectados e lista de arquivos (RNF3)" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls clamdscan) == *"--multiscan | --fdpass | --infected | --file-list="* ]]
}

@test "ao terminar não deixa current.json" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ ! -e "$STATE/current.json" ]
}

@test "varredura limpa notifica o resumo sem urgência crítica (RNF2)" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls notify-send) == "-a | ClamAV | Varredura concluída | Arquivos varridos: 2. Nenhuma ameaça encontrada. Duração: "* ]]
}

@test "duas varreduras geram duas linhas no histórico" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ "$(wc -l <"$STATE/scans.jsonl")" -eq 2 ]
}

@test "folder com pasta inexistente sai com código 2 sem iniciar a unidade" {
	run "$SCAN_BIN" folder "$HOME/nao-existe"
	[ "$status" -eq 2 ]
	[[ $output == *"pasta não encontrada: '$HOME/nao-existe'"* ]]
	[ -z "$(calls systemd-run)" ]
}

@test "folder aceita caminho relativo e registra o caminho absoluto" {
	make_clean_tree "$HOME/docs"
	cd "$HOME"
	"$SCAN_BIN" folder docs
	[ "$(last_scan target)" = "$HOME/docs" ]
}

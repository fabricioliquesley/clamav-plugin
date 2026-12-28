#!/usr/bin/env bats

load test_helper

@test "segunda varredura com a unidade ativa é bloqueada e avisa (RF6)" {
	make_clean_tree "$HOME/docs"
	FAKE_UNIT_ACTIVE=1 run "$SCAN_BIN" folder "$HOME/docs"
	[ "$status" -eq 1 ]
	[[ $output == *"já existe uma varredura em andamento"* ]]
	[ -z "$(calls systemd-run)" ]
	[ "$(calls notify-send)" = "-a | ClamAV | ClamAV | Já existe uma varredura em andamento." ]
}

@test "verifica a unidade clamav-scan do usuário antes de iniciar (RF6)" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls systemctl) == *"--user | is-active | --quiet | clamav-scan"* ]]
}

@test "modo interno com lock ocupado sai sem tocar no histórico (RF6)" {
	make_clean_tree "$HOME/docs"
	FAKE_FLOCK_BUSY=1 run "$SCAN_BIN" _run folder "$HOME/docs"
	[ "$status" -eq 1 ]
	[[ $output == *"lock"* ]]
	[ ! -e "$STATE/scans.jsonl" ]
	[ ! -e "$STATE/current.json" ]
	[ -z "$(calls clamdscan)" ]
}

@test "modo interno pede o lock sem esperar (RF6)" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" _run folder "$HOME/docs"
	[ "$(calls flock)" = "-n | 9" ]
}

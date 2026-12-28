#!/usr/bin/env bats

load test_helper

# Estado deixado por um desligamento no meio da varredura.
leave_orphan_scan() {
	mkdir -p "$STATE"
	echo '{"id":"velha","type":"full","target":"/home/u","engine":"clamdscan","started":"2026-12-27T10:00:00-03:00"}' >"$STATE/current.json"
	touch "$STATE/velha.files"
}

@test "recover registra como erro a varredura interrompida e limpa o estado (RF3)" {
	leave_orphan_scan
	run "$SCAN_BIN" recover
	[ "$status" -eq 0 ]
	[ ! -e "$STATE/current.json" ]
	[ ! -e "$STATE/velha.files" ]
	[ "$(last_scan status)" = "error" ]
	[ "$(last_scan id)" = "velha" ]
	[ "$(last_scan started)" = "2026-12-27T10:00:00-03:00" ]
	[ "$(last_scan duration)" = "null" ]
}

@test "recover não toca numa varredura em andamento (RF6)" {
	leave_orphan_scan
	FAKE_FLOCK_BUSY=1 run "$SCAN_BIN" recover
	[ "$status" -eq 0 ]
	[ -e "$STATE/current.json" ]
	[ ! -e "$STATE/scans.jsonl" ]
}

@test "recover sem varredura pendente só cria a pasta de estado" {
	run "$SCAN_BIN" recover
	[ "$status" -eq 0 ]
	[ -d "$STATE" ]
	[ ! -e "$STATE/scans.jsonl" ]
	[ -z "$(calls flock)" ]
}

@test "recover limpa um current.json ilegível sem gravar linha inválida" {
	mkdir -p "$STATE"
	echo '{"id":' >"$STATE/current.json"
	run "$SCAN_BIN" recover
	[ "$status" -eq 0 ]
	[ ! -e "$STATE/current.json" ]
	[ ! -s "$STATE/scans.jsonl" ]
}

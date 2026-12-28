#!/usr/bin/env bats

load test_helper

@test "EICAR gera linha infected com a contagem de infectados (RF3)" {
	make_infected_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = infected ]
	[ "$(last_scan infected)" = 1 ]
	[ "$(last_scan files)" = 2 ]
}

@test "infecção grava alert.json com caminho, assinatura e log (RF8)" {
	make_infected_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	run jq -r '.scans[0].infected[0].path' "$STATE/alert.json"
	[ "$output" = "$HOME/docs/sub pasta/vírus ção.txt" ]
	run jq -r '.scans[0].infected[0].signature' "$STATE/alert.json"
	[ "$output" = "Eicar-Test-Signature" ]
	[ "$(jq -r '.scans[0].log' "$STATE/alert.json")" = "$(last_scan log)" ]
	[ "$(jq -r '.scans[0].id' "$STATE/alert.json")" = "$(last_scan id)" ]
}

@test "infecção notifica com urgência crítica e caminho do log (RNF2)" {
	make_infected_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ "$(calls notify-send)" = "-a | ClamAV | -u | critical | Ameaça detectada | 1 arquivo(s) infectado(s). Log: $(last_scan log)" ]
}

@test "varredura limpa posterior não remove o alerta (RF8)" {
	make_infected_tree "$HOME/docs"
	make_clean_tree "$HOME/limpa"
	"$SCAN_BIN" folder "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/limpa"
	[ "$(last_scan status)" = ok ]
	[ "$(jq '.scans | length' "$STATE/alert.json")" -eq 1 ]
}

@test "segunda infecção antes da revisão acumula no alerta" {
	make_infected_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ "$(jq '.scans | length' "$STATE/alert.json")" -eq 2 ]
}

@test "alert.json corrompido é recriado na próxima infecção" {
	mkdir -p "$STATE"
	echo '{quebrado' >"$STATE/alert.json"
	make_infected_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ "$(jq '.scans | length' "$STATE/alert.json")" -eq 1 ]
	[ ! -e "$STATE/current.json" ]
}

@test "nunca remove nem move o arquivo infectado (RF9)" {
	make_infected_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ -f "$HOME/docs/sub pasta/vírus ção.txt" ]
	[[ $(calls clamdscan) != *--remove* ]]
	[[ $(calls clamdscan) != *--move* ]]
}

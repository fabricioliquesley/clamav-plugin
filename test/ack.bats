#!/usr/bin/env bats

load test_helper

@test "ack remove o alerta (RF8)" {
	make_infected_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	run "$SCAN_BIN" ack
	[ "$status" -eq 0 ]
	[ ! -e "$STATE/alert.json" ]
}

@test "ack sem alerta pendente não falha" {
	run "$SCAN_BIN" ack
	[ "$status" -eq 0 ]
}

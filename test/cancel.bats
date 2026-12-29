#!/usr/bin/env bats

load test_helper

# start_slow_scan <pasta>: inicia o modo interno em segundo plano com um
# scanner que dorme e espera ele começar a varrer.
start_slow_scan() {
	rm -f "$FAKE_CALLS_DIR/clamdscan.pid"
	FAKE_SCAN_SLEEP=30 "$SCAN_BIN" _run folder "$1" 3>&- &
	SCAN_PID=$!
	local tries=0
	# make_clean_tree cria 2 arquivos, um por scanner.
	until [[ $(cat "$FAKE_CALLS_DIR/clamdscan.pid" 2>/dev/null | wc -l) -eq 2 ]]; do
		((++tries < 100)) || return 1
		sleep 0.1
	done
}

# cancel_slow_scan: pede o cancelamento como o painel e entrega o SIGTERM que
# o systemctl stop mandaria (o fake não mata nada).
cancel_slow_scan() {
	FAKE_UNIT_ACTIVE=1 "$SCAN_BIN" cancel
	kill -TERM "$SCAN_PID"
	wait "$SCAN_PID" || true
}

@test "cancel para a unidade clamav-scan (RF7)" {
	FAKE_UNIT_ACTIVE=1 run "$SCAN_BIN" cancel
	[ "$status" -eq 0 ]
	[[ $(calls systemctl) == *"--user | stop | clamav-scan"* ]]
}

@test "cancel sem varredura em andamento sai com código 1" {
	run "$SCAN_BIN" cancel
	[ "$status" -eq 1 ]
	[[ $output == *"nenhuma varredura em andamento"* ]]
	[[ $(calls systemctl) != *stop* ]]
}

@test "SIGTERM durante a varredura grava cancelled e limpa current.json (RF7)" {
	make_clean_tree "$HOME/docs"
	start_slow_scan "$HOME/docs"
	[ -f "$STATE/current.json" ]
	cancel_slow_scan
	[ "$(last_scan status)" = cancelled ]
	[ "$(last_scan files)" = null ]
	[ ! -e "$STATE/current.json" ]
}

@test "SIGTERM encerra todos os scanners em execução (RF7)" {
	make_clean_tree "$HOME/docs"
	start_slow_scan "$HOME/docs"
	kill -TERM "$SCAN_PID"
	wait "$SCAN_PID" || true
	[ "$(wc -l <"$FAKE_CALLS_DIR/clamdscan.pid")" -eq 2 ]
	local pid
	while read -r pid; do
		! kill -0 "$pid" 2>/dev/null || return 1
	done <"$FAKE_CALLS_DIR/clamdscan.pid"
}

@test "cancelamento notifica (critério: notificação em todos os status)" {
	make_clean_tree "$HOME/docs"
	start_slow_scan "$HOME/docs"
	cancel_slow_scan
	[ "$(calls notify-send)" = "-a | ClamAV | Varredura cancelada | $HOME/docs" ]
}

@test "SIGTERM sem pedido de cancelamento grava error (desligamento, D26)" {
	make_clean_tree "$HOME/docs"
	start_slow_scan "$HOME/docs"
	kill -TERM "$SCAN_PID"
	wait "$SCAN_PID" || true
	[ "$(last_scan status)" = error ]
	[ ! -e "$STATE/current.json" ]
	grep -q "interrompida pelo sistema" "$(last_scan log)"
}

@test "pedido de cancelamento antigo não vale para a próxima varredura (D26)" {
	make_clean_tree "$HOME/docs"
	start_slow_scan "$HOME/docs"
	cancel_slow_scan
	start_slow_scan "$HOME/docs"
	kill -TERM "$SCAN_PID"
	wait "$SCAN_PID" || true
	[ "$(last_scan status)" = error ]
}

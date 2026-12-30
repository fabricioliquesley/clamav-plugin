#!/usr/bin/env bats

load test_helper

@test "clamd parado usa clamscan (RNF3)" {
	make_infected_tree "$HOME/docs"
	FAKE_CLAMD_DOWN=1 "$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan engine)" = clamscan ]
	[ "$(last_scan status)" = infected ]
	[[ $(calls clamscan) == "--infected | --file-list="* ]]
	[ -z "$(calls clamdscan | grep -v -- --ping)" ]
}

@test "clamd ativo é verificado com ping antes de varrer (RNF3)" {
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls clamdscan | head -n 1) == "--ping | 1" ]]
}

@test "fallback é avisado no log e na notificação (RNF3)" {
	make_clean_tree "$HOME/docs"
	FAKE_CLAMD_DOWN=1 "$SCAN_BIN" folder "$HOME/docs"
	grep -q "clamd is stopped" "$(last_scan log)"
	[[ $(calls notify-send) == *"O clamd estava parado, então foi usado o clamscan." ]]
}

@test "current.json informa o motor em uso" {
	make_clean_tree "$HOME/docs"
	FAKE_CLAMD_DOWN=1 FAKE_SCAN_SLEEP=30 "$SCAN_BIN" _run folder "$HOME/docs" 3>&- &
	local pid=$! tries=0
	until [[ -s $FAKE_CALLS_DIR/clamscan.pid ]]; do
		((++tries < 100)) || false
		sleep 0.1
	done
	run jq -r .engine "$STATE/current.json"
	kill -TERM "$pid"
	wait "$pid" || true
	[ "$output" = clamscan ]
}

#!/usr/bin/env bats

load test_helper

# PATH com os fakes e links para tudo de /usr/bin, menos o jq.
use_path_without_jq() {
	local bin="$BATS_TEST_TMPDIR/bin-sem-jq" tool
	mkdir -p "$bin"
	for tool in /usr/bin/*; do
		[[ ${tool##*/} == jq ]] || ln -s "$tool" "$bin/${tool##*/}"
	done
	export PATH="$REPO_ROOT/test/fakes:$bin"
}

@test "jq ausente no modo público notifica e sai com código 3 (RNF4)" {
	make_clean_tree "$HOME/docs"
	use_path_without_jq
	run "$SCAN_BIN" folder "$HOME/docs"
	[ "$status" -eq 3 ]
	# Sem jq não há catálogo: o aviso fica em inglês (docs/decisoes.md D30).
	[[ $output == *"jq not found"* ]]
	[ -z "$(calls systemd-run)" ]
	[[ $(calls notify-send) == "-a | ClamAV | -u | critical | ClamAV: jq not found | "* ]]
}

@test "jq ausente no modo interno não grava histórico nem current.json (RNF4)" {
	make_clean_tree "$HOME/docs"
	use_path_without_jq
	run "$SCAN_BIN" _run folder "$HOME/docs"
	[ "$status" -eq 3 ]
	[ ! -e "$STATE/scans.jsonl" ]
	[ ! -e "$STATE/current.json" ]
}

@test "check não imprime nada quando está tudo disponível" {
	run "$SCAN_BIN" check
	[ "$status" -eq 0 ]
	[ -z "$output" ]
}

@test "check aponta o clamd parado (RNF3)" {
	FAKE_CLAMD_DOWN=1 run "$SCAN_BIN" check
	[ "$status" -eq 0 ]
	[ "$output" = "clamd" ]
}

@test "check aponta o jq ausente (RNF4)" {
	use_path_without_jq
	run "$SCAN_BIN" check
	[ "$status" -eq 0 ]
	[ "$output" = "jq" ]
}

@test "check aponta o ClamAV não instalado" {
	use_path_without_jq
	ln -s "$(PATH=/usr/bin:/bin command -v jq)" "$BATS_TEST_TMPDIR/bin-sem-jq/jq"
	rm "$BATS_TEST_TMPDIR/bin-sem-jq/clamscan" 2>/dev/null || true
	export PATH="$BATS_TEST_TMPDIR/bin-sem-jq"
	run "$SCAN_BIN" check
	[ "$output" = "clamav" ]
}

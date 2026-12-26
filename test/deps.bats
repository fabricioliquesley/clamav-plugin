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
	[[ $output == *"jq não encontrado"* ]]
	[ -z "$(calls systemd-run)" ]
	[[ $(calls notify-send) == "-a | ClamAV | -u | critical | ClamAV: jq não encontrado | "* ]]
}

@test "jq ausente no modo interno não grava histórico nem current.json (RNF4)" {
	make_clean_tree "$HOME/docs"
	use_path_without_jq
	run "$SCAN_BIN" _run folder "$HOME/docs"
	[ "$status" -eq 3 ]
	[ ! -e "$STATE/scans.jsonl" ]
	[ ! -e "$STATE/current.json" ]
}

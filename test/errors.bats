#!/usr/bin/env bats

load test_helper

@test "erro do scanner grava linha error sem contagem de arquivos (RF3)" {
	make_clean_tree "$HOME/docs"
	FAKE_SCAN_EXIT=2 "$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = error ]
	[ "$(last_scan files)" = null ]
}

@test "erro do scanner notifica a falha com o caminho do log" {
	make_clean_tree "$HOME/docs"
	FAKE_SCAN_EXIT=2 "$SCAN_BIN" folder "$HOME/docs"
	[ "$(calls notify-send)" = "-a | ClamAV | Falha na varredura | Veja o log: $(last_scan log)" ]
	[ ! -e "$STATE/current.json" ]
}

@test "alvo que sumiu antes da unidade rodar grava error sem chamar o scanner" {
	run "$SCAN_BIN" _run folder "$HOME/sumiu"
	[ "$(last_scan status)" = error ]
	[ "$(last_scan target)" = "$HOME/sumiu" ]
	[ -z "$(calls clamdscan | grep -v -- --ping)" ]
	grep -q "alvo não encontrado: $HOME/sumiu" "$(last_scan log)"
}

@test "linha truncada no histórico não corrompe a próxima linha" {
	mkdir -p "$STATE"
	printf '{"id":"truncada"' >"$STATE/scans.jsonl"
	make_clean_tree "$HOME/docs"
	"$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = ok ]
	[ "$(wc -l <"$STATE/scans.jsonl")" -eq 2 ]
}

@test "pasta sem arquivos termina ok sem chamar o scanner" {
	mkdir -p "$HOME/vazia"
	"$SCAN_BIN" folder "$HOME/vazia"
	[ "$(last_scan status)" = ok ]
	[ "$(last_scan files)" = 0 ]
	[ -z "$(calls clamdscan | grep -v -- --ping)" ]
}

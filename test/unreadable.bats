#!/usr/bin/env bats

load test_helper

# Numa pasta pessoal em uso, arquivos somem durante a varredura. O clamdscan
# sai com código 2 por causa de um único deles (docs/decisoes.md D25).

@test "arquivo que sumiu durante a varredura não a transforma em erro (RF3)" {
	make_clean_tree "$HOME/docs"
	FAKE_SCAN_VANISHED=a.txt "$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = ok ]
	[ "$(last_scan files)" = 1 ]
}

@test "arquivos não lidos aparecem na notificação e no log" {
	make_clean_tree "$HOME/docs"
	FAKE_SCAN_VANISHED=a.txt "$SCAN_BIN" folder "$HOME/docs"
	[[ $(calls notify-send) == *"Arquivos varridos: 1. "*"Arquivos que não puderam ser lidos: 1."* ]]
	grep -q "Can't access file $HOME/docs/a.txt" "$(last_scan log)"
}

@test "nenhum arquivo lido continua sendo erro" {
	make_clean_tree "$HOME/docs"
	FAKE_SCAN_VANISHED=.txt "$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = error ]
}

@test "arquivos não lidos não escondem um erro do scanner" {
	make_clean_tree "$HOME/docs"
	FAKE_SCAN_VANISHED=a.txt FAKE_SCAN_ERROR_ON=b.txt "$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = error ]
}

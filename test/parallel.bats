#!/usr/bin/env bats

load test_helper

# O clamdscan ignora --multiscan quando recebe --file-list e varre um arquivo
# por vez; o paralelismo vem de vários clientes (docs/decisoes.md D24).

make_files() { # make_files <dir> <quantidade>
	local i
	mkdir -p "$1"
	for ((i = 0; i < $2; i++)); do
		echo limpo >"$1/arquivo $i.txt"
	done
}

scanner_runs() { # scanner_runs <fake>
	calls "$1" | grep -c -- --file-list
}

@test "clamdscan roda em paralelo com metade dos núcleos (RNF3)" {
	make_files "$HOME/docs" 20
	FAKE_NPROC=8 "$SCAN_BIN" folder "$HOME/docs"
	[ "$(scanner_runs clamdscan)" -eq 4 ]
	[ "$(last_scan files)" = 20 ]
}

@test "o paralelismo fica entre 1 e 8 clientes" {
	make_files "$HOME/docs" 20
	FAKE_NPROC=1 "$SCAN_BIN" folder "$HOME/docs"
	[ "$(scanner_runs clamdscan)" -eq 1 ]
	FAKE_NPROC=64 "$SCAN_BIN" folder "$HOME/docs"
	[ "$(scanner_runs clamdscan)" -eq 9 ]
}

@test "clamscan continua único: cada processo carregaria a base inteira" {
	make_files "$HOME/docs" 20
	FAKE_CLAMD_DOWN=1 "$SCAN_BIN" folder "$HOME/docs"
	[ "$(scanner_runs clamscan)" -eq 1 ]
}

@test "infectados de clientes diferentes entram no mesmo log e alerta (RF8)" {
	make_files "$HOME/docs" 20
	printf '%s' "$EICAR" | tee "$HOME/docs/v1" "$HOME/docs/v2" "$HOME/docs/v3" >/dev/null
	"$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = infected ]
	[ "$(last_scan infected)" = 3 ]
	[ "$(jq '.scans[0].infected | length' "$STATE/alert.json")" -eq 3 ]
	[ "$(grep -c ' FOUND$' "$(last_scan log)")" -eq 3 ]
}

@test "erro em um cliente não esconde a infecção achada por outro (RF8)" {
	make_files "$HOME/docs" 1
	printf '%s' "$EICAR" >"$HOME/docs/virus"
	FAKE_SCAN_ERROR_ON="arquivo 0" "$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = infected ]
}

@test "erro em um único cliente marca a varredura como error (RF3)" {
	make_files "$HOME/docs" 8
	FAKE_SCAN_ERROR_ON="arquivo 0" "$SCAN_BIN" folder "$HOME/docs"
	[ "$(last_scan status)" = error ]
}

@test "listas e logs parciais somem ao terminar" {
	make_files "$HOME/docs" 20
	"$SCAN_BIN" folder "$HOME/docs"
	[ -z "$(find "$STATE" -name '*.files*')" ]
	[ "$(find "$STATE/logs" -type f | wc -l)" -eq 1 ]
}

#!/usr/bin/env bats

load test_helper

@test "sem argumentos mostra o uso e sai com código 2" {
	run "$SCAN_BIN"
	[ "$status" -eq 2 ]
	[[ $output == *"clamav-scan full"* ]]
	[[ $output == *"clamav-scan folder"* ]]
}

@test "--help mostra o uso e sai com sucesso" {
	run "$SCAN_BIN" --help
	[ "$status" -eq 0 ]
	[[ $output == *"clamav-scan cancel"* ]]
	[[ $output == *"clamav-scan ack"* ]]
}

@test "comando desconhecido sai com código 2" {
	run "$SCAN_BIN" varrer
	[ "$status" -eq 2 ]
}

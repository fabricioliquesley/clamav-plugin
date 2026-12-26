#!/usr/bin/env bats
#
# Integração com o ClamAV real (clamd ativo e assinatura do EICAR carregada).
# systemd e notificações continuam falsos; scanner e flock são os reais.
#
#   CLAMAV_INTEGRATION=1 bats test/integration.bats

load test_helper

setup() {
	[[ ${CLAMAV_INTEGRATION:-0} == 1 ]] || skip "defina CLAMAV_INTEGRATION=1 para rodar com o ClamAV real"
	export HOME="$BATS_TEST_TMPDIR/home"
	export XDG_STATE_HOME="$BATS_TEST_TMPDIR/state"
	export FAKE_CALLS_DIR="$BATS_TEST_TMPDIR/calls"
	STATE="$XDG_STATE_HOME/clamav-widget"
	local fakes="$BATS_TEST_TMPDIR/fakes" tool
	mkdir -p "$HOME" "$fakes"
	for tool in record-call systemd-run systemctl notify-send; do
		ln -s "$REPO_ROOT/test/fakes/$tool" "$fakes/$tool"
	done
	export PATH="$fakes:$PATH"
	EICAR_DIR=$(mktemp -d /tmp/clamav-eicar.XXXXXX)
	make_infected_tree "$EICAR_DIR"
}

teardown() {
	if [[ -n ${EICAR_DIR:-} ]]; then
		rm -rf "$EICAR_DIR"
	fi
}

@test "integração: EICAR em /tmp é detectado pelo clamdscan" {
	clamdscan --ping 1 >/dev/null || skip "clamd não está ativo"
	"$SCAN_BIN" folder "$EICAR_DIR"
	[ "$(last_scan engine)" = clamdscan ]
	[ "$(last_scan status)" = infected ]
	[ "$(last_scan infected)" = 1 ]
	[ "$(jq -r '.scans[0].infected[0].path' "$STATE/alert.json")" = "$EICAR_DIR/sub pasta/vírus ção.txt" ]
}

@test "integração: pasta limpa termina ok" {
	make_clean_tree "$HOME/limpa"
	"$SCAN_BIN" folder "$HOME/limpa"
	[ "$(last_scan status)" = ok ]
	[ "$(last_scan files)" = 2 ]
}

@test "integração: exclusões são respeitadas na varredura completa" {
	clamdscan --ping 1 >/dev/null || skip "clamd não está ativo"
	make_infected_tree "$HOME/node_modules/pkg"
	make_clean_tree "$HOME/Documentos"
	"$SCAN_BIN" full
	[ "$(last_scan status)" = ok ]
	[ "$(last_scan files)" = 2 ]
}

# Ambiente isolado para cada teste: HOME e estado em diretório temporário e
# fakes de I/O externo na frente do PATH.

REPO_ROOT=$(cd "$BATS_TEST_DIRNAME/.." && pwd)
SCAN_BIN="$REPO_ROOT/bin/clamav-scan"
EICAR='X5O!P%@AP[4\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*'

setup() {
	export HOME="$BATS_TEST_TMPDIR/home"
	export XDG_STATE_HOME="$BATS_TEST_TMPDIR/state"
	export XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/config"
	export FAKE_CALLS_DIR="$BATS_TEST_TMPDIR/calls"
	export PATH="$REPO_ROOT/test/fakes:$PATH"
	STATE="$XDG_STATE_HOME/clamav-widget"
	mkdir -p "$HOME"
	# Os testes de comportamento conferem os textos em pt-BR; test/language.bats
	# cobre os outros idiomas.
	set_language pt-BR
}

# set_language <código>: idioma escolhido no Omarchy (Setup > Region > Language).
set_language() {
	mkdir -p "$XDG_CONFIG_HOME/omarchy"
	printf '%s\n' "$1" >"$XDG_CONFIG_HOME/omarchy/language"
}

# calls <fake>: todas as chamadas registradas de um fake.
calls() {
	cat "$FAKE_CALLS_DIR/$1" 2>/dev/null || true
}

# last_scan <campo>: valor de um campo da última linha do histórico.
last_scan() {
	tail -n 1 "$STATE/scans.jsonl" | jq -r ".$1"
}

# make_infected_tree <dir>: pasta com um arquivo limpo e um EICAR com espaço e acento no nome.
make_infected_tree() {
	mkdir -p "$1/sub pasta"
	echo limpo >"$1/limpo.txt"
	printf '%s' "$EICAR" >"$1/sub pasta/vírus ção.txt"
}

make_clean_tree() {
	mkdir -p "$1"
	echo limpo >"$1/a.txt"
	echo limpo >"$1/b.txt"
}

# Plano de implementação — ClamAV Scanner (Omarchy)

Base: `docs/PRD.md` (rascunho revisado, 26/12/2026). Cada fase termina com uma verificação objetiva; só avance quando ela passar.

## 0. Preparação

| # | Tarefa | Saída |
|---|---|---|
| 0.1 | ~~Definir o `id` e o repositório~~ Feito: `id` `fls.clamav`, repositório `fabricioliquesley/clamav-plugin` | — |
| 0.2 | ~~Repositório git~~ Feito: `~/dev/personal/clamav-plugin` vinculado a `github.com/fabricioliquesley/clamav-plugin`; `README.md`, `LICENSE` (MIT) e `.gitignore` criados | — |
| 0.3 | Instalar ferramentas: `jq`, `shellcheck`, `shfmt`, `bats`, `qt6-declarative` (para `qmllint`) | `jq --version`, `shellcheck --version`, `shfmt --version`, `bats --version`, `qmllint --version` |
| 0.4 | Conferir `clamd`: `systemctl status clamav-daemon` (ou `clamd@scan`), `freshclam` atualizado, `LocalSocket` no `clamd.conf` | `clamdscan --version` responde com a versão da base |
| 0.5 | ~~Conferir a API num plugin nativo~~ Feito pelo código-fonte da v4.6.3 | `docs/omarchy-api.md` |

O passo 0.5 elimina o principal risco da seção 11 do PRD (nomes de API). Registre o que encontrar em `docs/omarchy-api.md` dentro do repositório.

---

## Fase 1 — Wrapper `bin/clamav-scan`

> **Concluída em 26/12/2026** (branch `fase-1-wrapper`). Decisões em `docs/decisoes.md`. Falta validar no Omarchy real o que os fakes cobrem: `systemd-run --user`, `systemctl --user stop` e `notify-send`.

### 1.1 Spikes (decisões antes de codar)
Rodar manualmente e registrar o resultado em `docs/decisoes.md`:

1. **`--multiscan` + `--fdpass`** em `~/Downloads` com um EICAR: confirma leitura de arquivos do usuário pelo `clamd`.
2. **Exclusões**: testar `find "$HOME" \( -path X -o -name node_modules … \) -prune -o -type f -print0` + `clamdscan --file-list`. Se funcionar com `--multiscan`, é a estratégia escolhida (não mexe no `clamd.conf` global e o mesmo método serve ao `clamscan`). Alternativa: `ExcludePath` no `clamd.conf`.
3. **Resumo do `clamdscan`**: verificar se imprime `Scanned files`. Se não imprimir, o campo `files` do JSONL fica `null` no `clamdscan` (ou é calculado pela contagem da lista do `find`).
4. **Cancelamento**: `systemctl --user stop` durante a varredura; medir se o `clamd` para de trabalhar logo depois que o `clamdscan` morre.

### 1.2 Interface de linha de comando
```
clamav-scan full   [--exclude <padrão>]...
clamav-scan folder <caminho>
clamav-scan cancel
clamav-scan ack                # "Marcar como revisado": remove alert.json
clamav-scan _run <full|folder> [args]   # interno, só dentro da unidade
```
As exclusões chegam por argumento (o QML repassa `settings.exclusions`); sem argumentos, usa o padrão do PRD. O wrapper não lê o `shell.json`.

### 1.3 Formatos de arquivo (em `~/.local/state/clamav-widget/`)
- `scans.jsonl`, uma linha por varredura:
  ```json
  {"id":"20261226T140312","type":"full","target":"/home/u","engine":"clamdscan",
   "started":"2026-12-26T14:03:12-03:00","ended":"2026-12-26T14:41:55-03:00",
   "duration":2323,"files":184233,"infected":0,"status":"ok",
   "log":"~/.local/state/clamav-widget/logs/20261226T140312.log"}
  ```
- `current.json`: `{"id","type","target","engine","started"}`; existe só durante a varredura.
- `alert.json`: `{"scans":[{"id","at","log","infected":[{"path","signature"}]}]}`; criado quando há infecção, acumula varreduras infectadas até o `ack`, nunca removido por varredura limpa (ver `docs/decisoes.md` D9).
- Escrita atômica: grava em `arquivo.tmp` e faz `mv` (o QML observa os arquivos e não pode ler meio escrito).

### 1.4 Lógica
1. Modo público: `systemctl --user is-active --quiet clamav-scan` → se ativo, `notify-send` "Já existe uma varredura em andamento" e `exit 1`. Senão, `systemd-run --user --unit=clamav-scan --collect "$0" _run …`.
2. `_run`: `exec 9>"$STATE/lock"; flock -n 9 || exit 1`; grava `current.json`; `trap on_term TERM INT`.
3. Pré-requisitos: falta `jq` → notifica e sai com código 3, sem linha no histórico (D8). `clamd` parado → usa `nice -n 19 ionice -c3 clamscan` (engine `clamscan`) e registra isso no log.
4. Executa o scanner em segundo plano (`scanner … >"$log" 2>&1 & wait $!`), para o `trap` disparar na hora do cancelamento.
5. Código de saída: `0` → `ok`, `1` → `infected`, `2` → `error`; `trap` → `cancelled`.
6. Extrai do log as linhas `FOUND` (caminho e assinatura) e o resumo; acrescenta a linha ao JSONL com `jq -c`; remove `current.json`.
7. `infected`: grava `alert.json` e `notify-send -a ClamAV -u critical`. Demais status: `notify-send -a ClamAV` com o resumo (arquivos, ameaças, duração) ou o erro.
8. `cancel`: `systemctl --user stop clamav-scan`.

### 1.5 Verificação da Fase 1
Desenvolvimento em TDD com `bats` (ver `CLAUDE.md`). Um comando roda tudo: `bats test/`.

- **Unitários** (sem ClamAV nem systemd): fakes de `clamdscan`, `clamscan`, `systemd-run`, `systemctl`, `notify-send` e `flock` em `test/fakes/`, colocados no `PATH`. `XDG_STATE_HOME` aponta para um diretório temporário. Cobrem:
  - varredura limpa → `ok`; com `FOUND` → `infected` e `alert.json`; código 2 → `error`;
  - segunda varredura com a unidade ativa → bloqueada;
  - `trap` de TERM → `cancelled` e `current.json` removido;
  - `clamd` parado → fallback `clamscan`; `jq` ausente → erro e notificação;
  - alvo inexistente, JSONL corrompido, caminhos com espaço e acento;
  - `ack` remove `alert.json`; varredura limpa não remove.
- **Integração** (marcada e documentada, exige ClamAV): EICAR (`X5O!P%@AP[4\PZX54(P^)7CC)7}$EICAR-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*`) em `/tmp/clamav-test/`, varredura real, bloqueio, cancelamento e fallback.
- `shellcheck bin/clamav-scan` e `shfmt -d bin/clamav-scan` sem saída.

---

## Fase 2 — Plugin mínimo (pílula)

> **Implementada em 28/12/2026** (branch `fase-2-pilula`), decisões D12 a D18. Onde o texto abaixo divergir (formato do `schema`, `exclusions`, ícones), valem `docs/omarchy-api.md` e `docs/decisoes.md`. Verificada no Omarchy real pelo usuário.

### 2.1 Arquivos
- `manifest.json`:
  ```json
  {
    "schemaVersion": 1,
    "id": "fls.clamav",
    "name": "ClamAV Scanner",
    "version": "0.1.0",
    "kinds": ["bar-widget"],
    "entryPoints": { "barWidget": "BarWidget.qml" },
    "barWidget": {
      "displayName": "ClamAV",
      "category": "system",
      "allowMultiple": false,
      "defaults": { "warnDays": 7, "urgentDays": 14,
                    "exclusions": [".cache", ".local/share/Trash", ".local/share/Steam", "node_modules"] },
      "schema": {
        "warnDays":   { "type": "number", "label": "Dias até destacar" },
        "urgentDays": { "type": "number", "label": "Dias até alerta" },
        "exclusions": { "type": "list",   "label": "Exclusões" }
      }
    }
  }
  ```
  `category` e os tipos do `schema` devem ser conferidos no plugin clonado (0.5) e pelo `validate`.
- `BarWidget.qml`, com `BarWidget` de `qs.Ui` como raiz.

### 2.2 Leitura de estado no QML
- `FileView` (Quickshell.Io) com `watchChanges: true` + `onFileChanged: reload()` para `scans.jsonl`, `current.json` e `alert.json`. Arquivo ausente = estado vazio, sem erro.
- Caminho do estado: `Quickshell.env("XDG_STATE_HOME")` ou `$HOME/.local/state` + `/clamav-widget`.
- Modelo derivado:
  - `lastFull`: última linha com `type == "full"` e `status` em `ok`/`infected` (varreduras canceladas ou com erro não contam);
  - `daysSince`: `floor((agora - lastFull.ended) / 86400)`, recalculado por um `Timer` de 1 h (e no `onFileChanged`);
  - `running`: `current.json` existe; `hasAlert`: `alert.json` existe.
- Caminho do wrapper: `Qt.resolvedUrl("bin/clamav-scan")` convertido em caminho local; chamadas via `bar.run(…)` com `Util.shellQuote` em cada argumento.

### 2.3 Visual (RNF-T)
- `import qs.Commons as Commons` e `import qs.Ui`.
- Cor: `hasAlert || days > urgentDays` → `bar.urgent`; `days > warnDays` → `Commons.Color.warning` (D17); "nunca" → `Commons.Color.accent` (D14); senão `bar.foreground`. Sempre por binding.
- Ícone via `BarIconButton`/`WidgetButton`: escudo normal, escudo + relógio (atrasado), escudo + alerta (infecção ou >14 dias), escudo girando/pulsando (varrendo, com `Style.duration`).
- Texto: "há X dias" / "hoje" / "nunca" / "varrendo…". Com `bar.vertical`, só ícone + "Xd"; o texto completo vai para o tooltip (`bar.showTooltip`).
- `fixedEdge` e `settings` por binding.

### 2.4 Teste local
- `ln -s ~/dev/personal/clamav-plugin ~/.config/omarchy/plugins/fls.clamav` e `omarchy plugin enable fls.clamav`.
- Se o shell não seguir o link: `scripts/sync.sh` com `rsync -a --delete` (e `inotifywait` opcional).

### 2.5 Verificação da Fase 2
- `omarchy plugin validate`, `qmllint *.qml`, `omarchy agent look plugin` sem erros.
- Pílula mostra "nunca" sem histórico; edite `scans.jsonl` à mão com datas de 3, 10 e 20 dias e confira as 3 cores.
- Rode `clamav-scan folder` pelo terminal: a pílula muda para "varrendo…" e volta sozinha.

---

## Fase 3 — Painel

> **Implementada em 28/12/2026** (branch `fase-3-painel`), decisões D19 a D23. Falta a verificação 3.3 no Omarchy real.

### 3.1 Estrutura do `Panel.qml`
Carregado por `Loader` no `BarWidget.qml`; o clique na pílula alterna `open()`/`close()` com `bar.requestPopout`/`releasePopout`; `Keys.onEscapePressed` fecha.

De cima para baixo:
1. **Banner de alerta** (só com `alert.json`): cor `urgent`, número de arquivos, lista dos caminhos (máx. 5 + "e mais N"), caminho do log, botão "Marcar como revisado" → `clamav-scan ack`.
2. **Avisos de dependência**: `jq` ausente; `clamd` parado ("será usado o clamscan, mais lento"). Verificados ao abrir o painel com `Process` (`command -v jq`, `systemctl is-active clamav-daemon`).
3. **Estado**: parado ("Última completa: há X dias") ou varrendo (alvo + cronômetro `hh:mm:ss` por `Timer` de 1 s a partir de `current.started`).
4. **Ações**: "Varredura completa" (repassa `settings.exclusions`), "Varrer pasta…" (abre o campo de texto + até 5 pastas recentes únicas do JSONL, clicáveis), "Cancelar" (visível só com `running`). Botões de ação desabilitados durante a varredura.
5. **Histórico**: últimas 10 linhas (data, tipo, alvo abreviado com `~`, duração, status). O status aparece com ícone, e `infected`/`error` usam a cor `urgent`.

### 3.2 Regras visuais
Raiz `Panel {}` com `PopupCard`/`PanelHero`, fontes `Style.font.*`, espaçamento `Style.spacing.*`, raio `Style.cornerRadius`, bordas `BorderSurface`, controles nativos herdando `[controls]`. Nenhuma cor fixa.

### 3.3 Verificação da Fase 3
- Todos os critérios funcionais da seção 10 do PRD (EICAR, bloqueio, cancelamento, persistência do alerta depois de uma varredura limpa).
- Recarregar o plugin durante uma varredura: o painel retoma o cronômetro a partir de `current.json`.
- Validar que o campo de pasta rejeita caminhos inexistentes antes de chamar o wrapper.

---

## Fase 4 — Revisão visual

| Verificação | Como |
|---|---|
| Sem cores fixas | `grep -nE '#[0-9a-fA-F]{3,8}\b|Qt\.rgba\(|"(red|yellow|white|black|green)"' *.qml` vazio |
| Troca de tema ao vivo | `omarchy theme set` em 3 temas (1 claro) com o painel aberto |
| Posições da barra | `top`, `bottom`, `left`, `right` em `shell.json` |
| Animações desligadas | nada pisca/gira; estado continua legível |
| Comparação nativa | captura lado a lado com o widget de relógio/bateria: mesma altura, fonte, ícone e hover |

Corrigir e repetir até passar.

---

## Fase 5 — Empacotamento e publicação

1. `README.md`: o que faz, dependências (`clamav`, `jq`), habilitar `clamd` e `freshclam`, instalação, configurações, como ler logs, limitações (sem progresso, sem quarentena), capturas em tema claro e escuro.
2. `version` do manifest = `1.0.0`; `git tag v1.0.0`; push e tornar o repositório público.
3. Remover o link local (`rm ~/.config/omarchy/plugins/fls.clamav`).
4. `omarchy plugin add https://github.com/fabricioliquesley/clamav-plugin --enable` e repetir o roteiro da Fase 3 com a versão instalada.
5. Opcional: testar em uma segunda máquina ou usuário limpo.

---

## Versão 1.1 — idiomas (30/12/2026)

Suporte aos 50 idiomas do Omarchy (PRD §5.2). Decisões D27 a D35 em `docs/decisoes.md`. Mesclada na `main` pelos PRs #10 a #15, uma etapa por PR:

| Etapa | PR | Entrega |
|---|---|---|
| 1 | #10 | `i18n/en.json` (origem) e `i18n/pt-BR.json`; testes de estrutura dos catálogos |
| 2 | #11 | Modelos JS devolvem mensagens; `Commons.Translations` no `BarWidget`, repassado ao painel; troca de idioma ao vivo |
| 3 | #12 | Data do histórico com `Qt.locale(Commons.I18n.formatLocale)` |
| 4 | #13 | Wrapper traduz notificações e erros por `bin/lib/i18n.sh` (`msg`), com `jq` |
| 5 | #14 | Os outros 48 catálogos, por tradução automática; plurais CLDR conferidos |
| 6 | #15 | Manifest e README em inglês; versão 1.1.0 |

Verificação pendente no Omarchy real (checklist no PR #15 e em `docs/estado-da-sessao.md`): `omarchy plugin validate`, revisão visual em `en`, `pt-BR`, `ru`, `ja` e `ar` (direita para a esquerda), 3 temas e 4 posições da barra, troca de idioma com o painel aberto. Depois, tag `v1.1.0`.

---

## Fase 6 (pós-MVP)
- Timer systemd semanal chamando `clamav-scan full` (unidade `.timer` instalada por `clamav-scan install-timer`), com opção no `schema`.
- Revisar o PRD com o que foi aprendido.

## Ordem de arquivos e estimativa

| Fase | Arquivos principais | Estimativa |
|---|---|---|
| 0 | `README.md`, `LICENSE`, `docs/omarchy-api.md` | 0,5 dia |
| 1 | `bin/clamav-scan`, `test/*.bats`, `test/fakes/`, `docs/decisoes.md` | 1,5–2 dias |
| 2 | `manifest.json`, `BarWidget.qml` | 1 dia |
| 3 | `Panel.qml` | 1,5–2 dias |
| 4 | ajustes | 0,5 dia |
| 5 | `README.md`, tag | 0,5 dia |

## Decisões pendentes
Nenhuma. A regra do "há X dias" foi confirmada pelo usuário (`docs/decisoes.md` D12).

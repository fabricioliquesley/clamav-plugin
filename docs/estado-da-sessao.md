# Estado do trabalho — retomada de sessão

Atualizado em 29/12/2026. Leia junto com `CLAUDE.md` (na raiz), `docs/PRD.md`, `docs/PLAN.md` e `docs/decisoes.md`.

## Resumo

| Fase | Situação |
|---|---|
| 0 — Preparação | concluída |
| 1 — Wrapper | na `main` (PR #1), validada no Omarchy real |
| 2 — Pílula | na `main` (PR #2), validada no Omarchy real |
| 3 — Painel | na `main` (PR #3), validada no Omarchy real (29/12/2026) |
| 4 — Revisão visual | concluída; 0.2.3 na `main` (PRs #4 a #7), validada no Omarchy real (29/12/2026) |
| 5 — Publicação da 1.0.0 | não iniciada |
| 6 — Timer semanal (pós-MVP) | não iniciada |

**Próximo passo:** usuário decidir a D14 e a D17. Depois, Fase 5 (README final, 1.0.0, tag e instalação limpa).

## Estrutura do projeto

```
clamav-plugin/
├── CLAUDE.md, README.md, LICENSE, manifest.json
├── BarWidget.qml, ScanState.qml, StateFile.qml, Model.js          # pílula
├── Panel.qml, AlertBanner.qml, FolderPicker.qml, HistoryRow.qml,
│   Wrapper.qml, PanelModel.js                                     # painel
├── bin/clamav-scan       # wrapper: toda a regra de negócio
├── test/                 # *.bats, qml/ (testes QML), fakes/
└── docs/                 # documentação e planejamento
    ├── PRD.md            # requisitos: o QUE construir
    ├── PLAN.md           # fases e verificações
    ├── decisoes.md       # D1 a D26
    ├── omarchy-api.md    # API do Omarchy conferida no código da v4.6.3
    └── estado-da-sessao.md
```

- Documento novo de projeto ou planejamento vai em `docs/`. O código do plugin fica na raiz porque o `manifest.json` aponta para ele ali.
- `PRD.md` e `PLAN.md` foram movidos da raiz para `docs/` no PR #6. Referências antigas a `PRD.md` ou `PLAN.md` na raiz estão desatualizadas.

## Repositório

- Pasta `~/dev/personal/clamav-plugin`; remoto `origin` = `https://github.com/fabricioliquesley/clamav-plugin.git` (público).
- Versão do `manifest.json`: 0.2.3. Versão mínima do Omarchy: 4.5.
- Commits com o e-mail `noreply` do GitHub. O histórico foi reescrito antes do primeiro push, e `refs/original` ainda guarda o e-mail antigo no `.git` local: **não usar `git push --mirror`**.
- Uma branch por fase, PR com merge commit (sem squash). As branches das Fases 1 a 3 já foram removidas.
- A Fase 4 continua na `fase-4-visual`, que é reaproveitada a cada PR. Antes de começar, atualize-a com `git fetch origin && git merge origin/main`.
- **Sem PR aberto.** Os PRs #6 e #7 foram mesclados em 29/12/2026. A branch `fase-4-desligamento` pode ser removida.
- Cuidado: o PR #5 foi mesclado antes de o último commit chegar ao GitHub. Antes de pedir o merge, confira se o PR já tem todos os commits enviados.
- Este arquivo fica fora dos commits de propósito.

### Como uma mudança chega ao Omarchy do usuário

Depois do merge na `main`:

```bash
omarchy plugin update fls.clamav
omarchy restart shell
```

Sem o reinício, o shell pode manter o QML antigo em memória. Foi o que impediu o painel de abrir na passagem para a 0.2.0 (detalhes em `docs/omarchy-api.md`). Mudanças só em `docs/` não exigem atualizar o plugin.

## O que está implementado

- **Wrapper (`bin/clamav-scan`):** `full`, `folder`, `cancel`, `ack`, `check` (dependências ausentes) e `recover` (encerra varredura órfã como `error`); `_run` é interno. Varre com vários clientes `clamdscan` em paralelo (D24) e tolera arquivos que não puderam ser lidos (D25).
- **Pílula:** dias desde a última varredura completa, cor e ícone por limiar, "varrendo…" com pulso.
- **Painel:** varredura completa e de pasta, cancelamento, cronômetro, alerta de infecção e as últimas 10 varreduras com duração e número de arquivos (0.2.2).
- **Configurações:** `warnDays`, `urgentDays` e `exclusions`.

## O que já foi testado

### No sandbox
- 82 testes `bats` passando, sem falhas nem pulados (29/12/2026), incluindo os 3 de integração com `clamd` real e EICAR (`CLAMAV_INTEGRATION=1 bats test/integration.bats`). Cobrem também os testes de QML com Quickshell simulado, o `qmllint` e a busca por cores fixas.
- `shellcheck` e `shfmt` limpos; `omarchy-plugin-validate` oficial aceito na Fase 3 (não está instalado no sandbox agora).
- Pílula e painel desenhados com os componentes reais do Omarchy 4.6.3, mas com janela e Quickshell simulados, em tokyo-night, gruvbox e catppuccin-latte.

### No Omarchy real, confirmado pelo usuário
- Wrapper e pílula funcionam (Fases 1 e 2).
- O painel abre ao clicar na pílula, depois de `omarchy restart shell`.
- O teste com o arquivo EICAR teve o resultado esperado.
- **Varredura completa (29/12/2026):** 786.416 arquivos em 41min 18s num `$HOME` de cerca de 145 GB. Na 0.2.0, com um cliente, passava de 1h03. A notificação de resumo chegou, a pílula mostrou "hoje" e o histórico mostrou a duração e o número de arquivos (0.2.2). CPU acima de 50% (Ryzen 7 5700X3D, 8 clientes), sem lentidão perceptível. A medição está registrada na D24.

## Pendente de teste no Omarchy real

Marque cada item só depois da confirmação do usuário. No Omarchy, o wrapper fica em `~/.config/omarchy/plugins/fls.clamav/bin/clamav-scan`.

### Painel (PLAN 3.3)
- [x] O alerta continua depois de uma varredura limpa e só some em "Marcar como revisado" (RF8). A confirmação do EICAR não detalhou este passo.
- [x] "Cancelar" encerra a varredura e grava "cancelada" no histórico (RF7).
- [x] Uma segunda varredura simultânea é recusada: com uma em andamento, rodar o wrapper com `full` no terminal (RF6).
- [x] "Varrer pasta…" com caminho inexistente mostra o erro no painel; caminho com espaço, acento e `~` funciona.
- [x] As pastas recentes aparecem e podem ser clicadas.
- [x] `omarchy restart shell` durante uma varredura: ela continua, e o cronômetro é retomado (RNF1).
- [x] Varredura interrompida por desligamento abrupto vira erro no histórico, sem prender a pílula em "varrendo…" (D19).
  - O histórico marcava "cancelada" num desligamento normal; corrigido no PR #7 (D26) e confirmado.
- [x] Teclado: setas, Enter, Tab (painel vizinho) e Escape; o campo de pasta recebe o foco.
- [x] Abrir outro painel da barra fecha este.
- [x] Avisos de `clamd` parado e de `jq` ausente (`jq` simulado por `PATH` no terminal; o aviso no painel fica coberto pelos testes de QML).
- [x] Mudar `warnDays`, `urgentDays` e `exclusions` tem efeito.
- [x] Desligamento durante a varredura grava "erro"; "Cancelar" continua gravando "cancelada" (PR #7, D26).

### Revisão visual (Fase 4)
- [x] Sem cores fixas nos QML (busca automática).
- [x] Barra em `top`, `bottom`, `left` e `right` (`omarchy bar position <posição>`): painel bem posicionado e, nas laterais, pílula só com o ícone.
- [x] Troca de tema com o painel aberto (`omarchy theme set <tema>`), em 3 temas, ao menos 1 claro: as cores mudam na hora.
- [x] Animações desligadas (`omarchy toggle animations`): a pílula não pulsa e "varrendo…" continua legível.
- [x] Altura, fonte, ícone e hover iguais aos dos widgets vizinhos.
- [x] `omarchy agent look plugin ~/.config/omarchy/plugins/fls.clamav` sem erros de QML.

### Compatibilidade
- [x] Omarchy 4.5: o mínimo foi definido lendo o código; o plugin nunca foi executado nessa versão. A versão instalada na máquina do usuário não foi registrada.

## O que falta desenvolver

1. **Decisões D14 e D17** (abaixo), antes da 1.0.0.
2. **Fase 5:** README final com capturas em tema claro e escuro, `version` 1.0.0, tag `v1.0.0` e instalação limpa pelo GitHub.
3. **Fase 6 (pós-MVP):** timer systemd semanal. Está fora do escopo do PRD §3; não começar sem o usuário pedir.

## Decisões a confirmar com o usuário

- **D14:** "nunca" na cor `accent`.
- **D17:** manter `accent` na faixa de aviso ou usar `warning`, que exigiria o Omarchy 4.6.

## Ambiente do sandbox

- **Quickshell real indisponível:** os espelhos do Arch (`geo.mirror.pkgbuild.com`, `fastly.mirror.pkgbuild.com`) aguardavam aprovação no firewall na última checagem (`sbx policy approval ls`). Por isso posição, foco e janelas só podem ser testados na máquina do usuário.
- **Base oficial do ClamAV:** `database.clamav.net` também aguardava aprovação.
- **`clamd` some ao reiniciar o sandbox:** ligar com `sudo install -d -o clamav -g clamav /run/clamav && sudo clamd`.
- **`qmllint`** fica em `/usr/lib/qt6/bin/qmllint`, fora do `PATH`; os testes `bats` o encontram sozinhos.
- **Testes mais rápidos:** os arquivos `test/*.bats` podem rodar em paralelo, um processo por arquivo.

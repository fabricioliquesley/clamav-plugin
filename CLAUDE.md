Contexto e requisitos vêm do `docs/PRD.md`. Leia-o antes de começar. Se houver
conflito com este arquivo, o PRD vence no O QUE construir; este arquivo vence
no COMO.

## Documentação

Toda a documentação e o planejamento ficam em `docs/`. Na raiz ficam só o
código do plugin, `README.md`, `LICENSE` e este arquivo.

- `docs/PRD.md`: requisitos (RF, RNF, critérios de aceite). Fonte do O QUE.
- `docs/PLAN.md`: fases, passos e verificações de cada fase.
- `docs/decisoes.md`: decisões técnicas numeradas (D1, D2…). Registre ali
  cada decisão nova e cite o número no código (`docs/decisoes.md D24`).
- `docs/omarchy-api.md`: API do Omarchy conferida no código-fonte.
- `docs/estado-da-sessao.md`: resumo para retomar o trabalho entre sessões.
  Fica fora dos commits de propósito; atualize-o ao fim de cada sessão.

Documento novo de projeto ou planejamento vai em `docs/`.

## Projeto

ClamAV Scanner (`fls.clamav`): plugin de widget de barra para o Omarchy 4
(Quattro), em Arch Linux. Dispara varreduras do ClamAV, acompanha em segundo
plano, registra o histórico e mostra há quantos dias não há varredura completa.

- `BarWidget.qml`: pílula da barra. Carrega `Panel.qml` internamente.
- `Panel.qml`: painel com botões, estado, histórico e banner de alerta.
- `bin/clamav-scan`: wrapper em bash (`full | folder <caminho> | cancel`; `_run`
  é interno). Toda a lógica de varredura, lock, registro e notificação mora
  aqui, nunca no QML. `bin/lib/i18n.sh` (carregado com `source`) traduz os
  textos do wrapper.
- `i18n/<código>.json`: textos visíveis nos 50 idiomas do Omarchy; `en.json`
  é a origem (versão 1.1, ver "Idiomas" abaixo).
- `manifest.json`: `schemaVersion: 1`, `id: fls.clamav`, `kinds: ["bar-widget"]`,
  `entryPoints.barWidget`, bloco `barWidget` com `defaults` e `schema`.
- O QML só apresenta estado e dispara o wrapper. Sem regra de negócio no QML.
- Dependência extra única: `jq` (RNF4). Não adicione outras.
- Fora do escopo (PRD §3): agendamento/timer systemd, quarentena ou remoção
  automática, porcentagem de progresso, botões em notificações, tela de
  configuração própria. Não implemente.

## Fluxo de trabalho (XP)

- Trabalhe com autonomia. Decida, registre a decisão na descrição do PR e siga.
  Pergunte só se o PRD for ambíguo em uma regra de negócio e um palpite errado
  sair caro.
- Siga as fases do PRD §9 em ordem. Não comece o QML antes de o wrapper estar
  completo e testado no terminal com o EICAR (Fase 1).
- Passos pequenos: um comportamento, um teste, um commit.
- TDD no wrapper: teste falhando, código mais simples que passa, depois
  refatore com os testes verdes.
- Design simples e YAGNI: construa só o que o PRD pede.
- Refatoração em commits separados dos de comportamento.
- Nunca ignore, desabilite ou apague um teste que falha para ficar verde.
- Mantenha o estado funcional em todo commit. Trabalhe em branch e abra PRs
  pequenos.
- Antes de encerrar, rode `shellcheck bin/clamav-scan bin/lib/i18n.sh`,
  `shfmt -d bin/clamav-scan bin/lib/i18n.sh`, `bats test/`,
  `qmllint -I test/fakes/qml *.qml` e `omarchy plugin validate .`, e mostre a
  saída. No sandbox, `qmllint` e `qmltestrunner` ficam em `/usr/lib/qt6/bin`, e
  o `omarchy` não existe: a validação e a revisão visual ficam com o usuário.
- Mudança grande (nova versão, recurso novo): discuta a abordagem com o usuário
  e registre as decisões em `docs/decisoes.md` antes de implementar.

## Commits (Conventional Commits)

Formato: `<tipo>(<escopo opcional>): <descrição>`

- Tipos: `feat`, `fix`, `refactor`, `test`, `docs`, `build`, `ci`, `chore`,
  `perf`, `style`, `revert`.
- Escopos sugeridos: `wrapper`, `lock`, `cancel`, `exclusions`, `notify`,
  `history`, `manifest`, `widget`, `panel`, `theme`, `alert`, `i18n`, `docs`.
- Descrição no imperativo, minúscula, sem ponto final, até 72 caracteres, dizendo
  o PORQUÊ quando não for óbvio.
- Mudança incompatível: `!` após o escopo e rodapé `BREAKING CHANGE: ...`.
- Referencie RF/RNF/critério no corpo ou rodapé (ex.: `Refs: RF6, RNF1`).
- Um commit = uma mudança lógica. Comportamento e refatoração nunca juntos.
- Exemplos:
  - `test(lock): bloqueia segunda varredura simultânea (RF6)`
  - `feat(wrapper): registra varredura cancelada via trap (RF7)`
  - `fix(exclusions): aplica exclusões antes de chamar clamdscan (RNF3)`
  - `refactor(wrapper): extrai gravação de linha no JSONL`
  - `feat(theme): usa Commons.Color.accent na faixa de 7 a 14 dias (RF4)`

## Regras de domínio (invariantes do PRD)

- Uma varredura por vez. Defesa dupla: `systemctl --user is-active clamav-scan`
  no modo público e `flock` no modo interno `_run` (RF6).
- A varredura roda em `systemd-run --user --unit=clamav-scan`, fora do processo
  do shell. O wrapper roda dentro da unidade; lock e registro final acontecem
  lá (RNF1).
- Cancelar = `systemctl --user stop clamav-scan`; um `trap` no modo interno
  registra `cancelled` e limpa `current.json` (RF7).
- Motor: `clamdscan --multiscan --fdpass`. Com `clamd` parado, avisar e oferecer
  fallback para `nice -n 19 ionice -c3 clamscan`. `nice`/`ionice` não reduzem a
  carga do `clamdscan` (RNF3).
- `clamdscan` ignora `--exclude-dir`. Aplique as exclusões via `ExcludePath` ou
  filtrando caminhos antes de enviar. A estratégia é decidida na Fase 1;
  registre-a no PR.
- Nunca use `--remove` nem quarentena. Infectados são só listados (RF9).
- Nunca exiba porcentagem de progresso (RNF5).
- Cada varredura grava uma linha JSONL (início, fim, alvo, tipo, duração,
  arquivos varridos, infectados, status `ok`/`infected`/`error`/`cancelled`) e
  um log bruto (RF3).
- Infecção grava `alert.json` e notifica com `-u critical` e caminho do log. O
  alerta só some em "Marcar como revisado"; uma varredura limpa não o remove
  (RF8).
- Notificação é disparada pelo wrapper com `notify-send -a "ClamAV"`, nunca
  pelo QML (RNF2).
- `clamd` parado: use o fallback `clamscan` e avise na notificação. `jq` ausente:
  notifique e saia com código 3, sem linha no JSONL (sem `jq` não há JSON);
  o painel avisa (ver `docs/decisoes.md`).
- Estado em `~/.local/state/clamav-widget/` (`scans.jsonl`, `logs/<timestamp>.log`,
  `current.json`, `alert.json`). Configuração só pela entrada do widget em
  `shell.json` (`barWidget.defaults`/`schema`): limiares de cor (7 e 14 dias) e
  exclusões.

## Idiomas (versão 1.1, D27 a D35)

- Nenhum texto visível fixo no QML, no JS nem nas notificações: tudo vem de
  `i18n/`. Texto novo entra primeiro no `en.json`, com prefixo existente
  (`pill.`, `hero.`, `tooltip.`, `panel.`, `dependency.`, `alert.`, `history.`,
  `status.`, `duration.`, `notify.`, `error.`), depois nos outros 49 catálogos.
  Os testes listam os catálogos que ficaram sem a chave.
- Escreva a chave por extenso no código (`"panel.cancel"`, `msg notify.done`),
  nunca montada por concatenação: os testes acham as chaves usadas por busca.
- Frase inteira por chave, com `%1`, `%2`; nunca cole pedaços traduzidos.
  Contagem é plural (objeto com categorias CLDR); o `en.json` tem só `one` e
  `other`, e os outros idiomas, as categorias do `Plural.js` do Omarchy.
- QML: os modelos JS devolvem mensagens (`Model.message(chave, args, contagem)`)
  e o QML as resolve com `Model.translate(msg, strings, Commons.I18n)` dentro de
  bindings. O `Commons.Translations` é criado uma vez no `BarWidget` e repassado
  ao painel e aos filhos pela propriedade `strings`.
- Números por `Commons.I18n.formatNumber` (sem separador de milhar); datas por
  `Qt.locale(Commons.I18n.formatLocale)`, nunca `Qt.formatDateTime`.
- Wrapper: `msg <chave> [args]` (`bin/lib/i18n.sh`) para notificações e erros
  que o painel mostra. Ficam em inglês o log bruto, o `--help` e erros de uso, e
  o aviso de `jq` ausente. Notificações sem plural ("Arquivos varridos: %1").
- Exceção deliberada no QML (marca, como `"ClamAV"`): comentário
  `// i18n: ignore` na linha.
- Só `en` e `pt-BR` foram revisados por pessoa; os outros catálogos são
  tradução automática que segue o "Translator brief" de `docs/i18n.md` do
  Omarchy (`pt` é português europeu).

## Tema do Omarchy (QML)

- Nenhuma cor fixa: proibidos hex, cores nomeadas e `Qt.rgba` constante. Barra:
  `bar.foreground`, `bar.background`, `bar.urgent`. Painel:
  `Commons.Color.popups.*`, `Commons.Color.accent`, `Commons.Color.urgent`;
  faixa de aviso da pílula: `Commons.Color.warning` (Omarchy 4.6+, D17)
  (RNF-T1).
- Import qualificado obrigatório: `import qs.Commons as Commons` e uso como
  `Commons.Color.<token>`. Sem o prefixo quebra no Omarchy 4.5+ (RNF-T2).
- Use componentes nativos de `qs.Ui`: `BarWidget`, `WidgetButton`/`BarIconButton`,
  `Panel`, `PopupCard`, `PanelHero`, `BorderSurface`/`Border.*`. Confirme os
  nomes exatos no código de um plugin nativo (`omarchy plugin clone omarchy.clock
  --edit`); a API mudou entre 4.0 e 4.6 (RNF-T3).
- Tipografia por `bar.fontFamily` e `Style.font.*`; espaçamento e forma por
  `Style.spacing.*`, `Style.cornerRadius`, `Style.space(px)`. Sem px fixos
  (RNF-T4, RNF-T5).
- Animações com `Style.duration(ms)` e `Style.easeOut` (RNF-T7).
- Cores e `settings` sempre por binding, nunca lidas uma vez, para acompanhar
  `omarchy theme set` (RNF-T8).
- Painel usa `bar.requestPopout(owner)`/`bar.releasePopout(owner)`; Escape fecha
  (RNF-T9).
- Barra vertical: forma compacta (ícone, ou ícone + "12d"), texto completo no
  tooltip via `bar.showTooltip`; respeite `fixedEdge` por binding (RNF-T10).
- O estado também se distingue pelo ícone, não só pela cor (RF4). Funcione em
  temas claros e escuros (RNF-T11).
- `moduleName` é injetado pelo shell; não o defina.
- Verificação de cor: a busca por `#[0-9a-fA-F]{3,8}`, `Qt.rgba(` e cores
  nomeadas nos QML deve retornar vazio.

## Estilo de código

- Bash: `#!/usr/bin/env bash`, `set -euo pipefail`, variáveis sempre entre aspas,
  `[[ ]]`, `local` em funções. `shellcheck` limpo e `shfmt` aplicado.
- Funções de 4 a 20 linhas, uma coisa por função. Divida se passar disso.
- Arquivos abaixo de 500 linhas. Se o wrapper crescer, extraia partes com
  `source`.
- Nomes específicos e únicos. Evite `data`, `handler`, `utils`, `tmp`.
- Retornos antecipados em vez de `if` aninhado. No máximo 2 níveis de
  indentação.
- Sem duplicação. Extraia lógica compartilhada.
- Mensagens de erro dizem o que falhou, o valor ofensivo e o que fazer. Erros
  vão para stderr com código de saída diferente de zero.
- JSON sempre via `jq`, nunca com `echo`/`sed`. Caminhos com espaço e acento
  funcionam.
- QML: `qmllint` limpo; propriedades tipadas; bindings em vez de atribuições
  imperativas.

## Comentários

- Preserve comentários existentes ao refatorar.
- Escreva o PORQUÊ, não o QUÊ.
- Cite requisito (`RF6`, `RNF3`) quando uma linha existe por causa de uma
  restrição específica.
- O wrapper tem um cabeçalho com uso e exemplos de cada modo.

## Testes

- Um comando roda tudo: `bats test/`. Documente no README.
- Toda função nova tem teste. Correção de bug começa por um teste de regressão.
- Teste comportamento, não implementação.
- Isole I/O externo (`clamdscan`, `clamscan`, `systemd-run`, `systemctl`,
  `notify-send`, `flock`) com fakes nomeados em `test/fakes/` colocados no
  `PATH`, não stubs inline. Testes unitários não exigem ClamAV nem systemd.
- Teste de integração com o arquivo EICAR em `/tmp` fica marcado e documentado
  (comando para rodá-lo).
- Caminhos de falha também têm teste: `clamd` parado, `jq` ausente, segunda
  varredura simultânea, cancelamento, alvo inexistente, JSONL corrompido.
- Os testes do wrapper rodam em pt-BR (`set_language` em `test/test_helper.bash`);
  outros idiomas ficam em `test/language.bats`. Os testes de QML escolhem o
  idioma em `Commons.I18n.language` (fake em `test/fakes/qml/qs/Commons/`, com o
  `Plural.js` e o `Numbers.js` reais do Omarchy).
- Os critérios de aceite do PRD §10 são a definição de pronto; mapeie cada um a
  um teste ou a um passo manual documentado (revisão visual, temas, posições da
  barra).
- Revisão visual: `omarchy agent look plugin`, pelo menos 3 temas (ao menos 1
  claro) e as 4 posições da barra.

## Desenvolvimento e distribuição

- Desenvolva em `~/dev/personal/clamav-plugin`, fora de
  `~/.config/omarchy/plugins/`.
- Teste local por link simbólico para `~/.config/omarchy/plugins/fls.clamav/`
  (o nome da pasta é o `id`). Se o shell não seguir links, use script de sync.
- Antes de instalar via GitHub, remova o link local: mesmo `id` substitui sem
  aviso.
- Antes de publicar: `omarchy plugin validate <pasta>`, `qmllint`,
  `omarchy-shell shell rescanPlugins` e `omarchy plugin list --json`.
- Versão estável: tag semver (`v1.0.0`) igual ao `version` do manifest.
- Plugins de terceiros entram desabilitados: `omarchy plugin enable fls.clamav`.

## Logs

- Logs brutos por varredura em `logs/<timestamp>.log`. Nunca registre segredos
  nem dados pessoais além dos caminhos varridos.
- Saída de CLI voltada ao usuário em texto simples.

## Git e PRs

- Branch por fase do PRD; PR pequeno com descrição de decisões e critérios de
  aceite cobertos.
- Nunca commite segredos, `.env`, logs de varredura nem estado local.
- Atualize o README quando comportamento, comandos ou setup mudarem: instalação,
  dependências (`clamav`/`clamd`, `jq`), configurações do `schema`, requisitos
  de `clamd.conf` (`MaxThreads`, `ExcludePath`) e limitações conhecidas.
- Licença MIT.

## Ações destrutivas (exigem aprovação)

Pergunte antes de: apagar arquivos ou dados do usuário, `rm -rf`, force-push,
reescrever histórico compartilhado, editar `/etc/clamav/clamd.conf` ou qualquer
configuração de sistema, ou qualquer ação irreversível fora do repositório. O
restante: prossiga.

Nunca remova nem mova arquivos varridos, mesmo infectados (RF9).

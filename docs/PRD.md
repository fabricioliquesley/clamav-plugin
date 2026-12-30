# PRD — ClamAV Scanner (plugin de shell para Omarchy 4 / Quattro)

Status: Rascunho revisado | Data: 26/12/2026 | Licença: MIT | Id: `fls.clamav` | Autor: fabricioliquesley

## 1. Contexto e problema
O ClamAV já está instalado no Arch Linux + Omarchy (Quattro), mas é usado só pelo terminal. O usuário não tem controle sobre quando foi feita a última verificação e acha o fluxo por terminal ruim.

## 2. Objetivo
Um widget na barra do Omarchy que permita disparar varreduras, acompanhá-las em segundo plano, registrar o histórico e avisar ao final, deixando sempre visível há quantos dias não há varredura completa. O widget deve ser visualmente indistinguível dos widgets nativos, seguindo o tema ativo do Omarchy.

## 3. Escopo
Dentro: varredura completa do usuário, varredura de pasta específica, registro, execução em segundo plano, notificações, alerta de infecção no painel, aderência total ao tema do Omarchy.
Fora (MVP): agendamento (timer systemd), quarentena/remoção automática, porcentagem de progresso, botões em notificações, tela de configuração própria (as configurações usam o mecanismo nativo do Omarchy, ver seção 7).

## 4. Requisitos funcionais
- RF1: Varredura completa de `$HOME`, com exclusões configuráveis (padrão: `.cache`, lixeira, Steam, `node_modules`). Ver RNF3 sobre como as exclusões são aplicadas com `clamdscan`.
- RF2: Varredura de pasta específica, via campo de texto no painel, com lista das últimas pastas varridas.
- RF3: Registro de cada varredura em JSONL (início, fim, alvo, tipo, duração, arquivos varridos, infectados, status `ok`/`infected`/`error`/`cancelled`) e log bruto por varredura.
- RF4: Pílula na barra com "há X dias", "nunca" ou "varrendo…". Cores (limiares configuráveis), sempre a partir dos papéis do tema, nunca de cores fixas:
  - até 7 dias: `bar.foreground` (neutra);
  - de 7 a 14 dias: `Commons.Color.warning` (Omarchy 4.6+, ver `docs/decisoes.md` D17);
  - acima de 14 dias: `bar.urgent`;
  - varrendo: `bar.foreground` com animação discreta (ver RNF-T7).
  "Nunca" usa `Commons.Color.accent` (D14). Além da cor, o estado deve ser distinguível pelo ícone (ex.: escudo normal / escudo com relógio / escudo com alerta).
- RF5: Painel com botões "Varredura completa", "Varrer pasta…", "Cancelar" (só durante a varredura), estado (cronômetro e alvo, sem porcentagem) e os últimos 10 registros.
- RF6: Apenas uma varredura por vez (lock); a segunda tentativa mostra aviso.
- RF7: Cancelamento encerra a unidade e registra `cancelled`.
- RF8: Infecção detectada gera banner de alerta no painel e indicador na pílula, ambos em `bar.urgent` / `Commons.Color.urgent` e com ícone de alerta. Persiste até o clique em "Marcar como revisado"; uma varredura limpa posterior não o remove.
- RF9: Infectados são só listados, sem `--remove` nem quarentena.

## 5. Requisitos não funcionais
- RNF1: Rodar em segundo plano via `systemd-run --user` com unidade de nome fixo (`--unit=clamav-scan`), fora do processo do shell (sobrevive a recarregamentos). O próprio wrapper roda dentro da unidade (ver seção 8), de modo que o lock e o registro final acontecem dentro dela.
- RNF2: Notificação via `notify-send -a "ClamAV"` com ícone padrão, disparada pelo wrapper, não pelo QML (o visual vem do daemon de notificações do Omarchy). Sucesso: normal, com resumo (arquivos, ameaças, duração). Infecção: `-u critical`, com caminho do log. Sem botões de ação.
- RNF3: Motor `clamdscan --multiscan --fdpass`, que exige o `clamd` ativo. Se estiver parado, o plugin avisa e oferece fallback para `clamscan`. Observações:
  - com `clamdscan`, quem faz a varredura é o `clamd` (serviço de sistema); `nice`/`ionice` aplicados ao `clamdscan` não reduzem a carga. A carga é limitada por `MaxThreads` no `clamd.conf`. `nice -n 19` e `ionice -c3` continuam valendo no fallback `clamscan`;
  - o `clamdscan` ignora `--exclude-dir`; as exclusões do RF1 precisam ser aplicadas via `ExcludePath` no `clamd.conf` (global) ou filtrando os caminhos antes de enviar ao scanner. Decidir na Fase 1;
  - confirmar na Fase 1 que `--multiscan` e `--fdpass` funcionam juntos em diretórios do `$HOME` (o `clamd` roda como usuário `clamav`).
- RNF4: Dependência extra única: `jq`. Se faltar, o painel avisa.
- RNF5: Sem porcentagem falsa de progresso.

### 5.1 Conformidade visual com o tema (RNF-T)
- RNF-T1: Nenhuma cor fixa no QML: proibidos literais hex, cores nomeadas e `Qt.rgba` constante. Na barra usar `bar.foreground`, `bar.background`, `bar.urgent`; no painel usar `Commons.Color.popups.*`, `Commons.Color.accent`, `Commons.Color.urgent`; na faixa de aviso da pílula, `Commons.Color.warning`.
- RNF-T2: Import qualificado obrigatório: `import qs.Commons as Commons` e acesso via `Commons.Color.<token>` (o Qt 6.12 tem um tipo `Color` próprio que sobrepõe o do Omarchy; sem o prefixo o plugin quebra no Omarchy 4.5+).
- RNF-T3: Usar componentes nativos de `qs.Ui`: `BarWidget` como base da pílula; `WidgetButton`/`BarIconButton` para o ícone (fonte, hover, tooltip, press e tamanho de ícone da barra); no painel, raiz `Panel {}` com `PopupCard`, `PanelHero` e bordas via `BorderSurface`/`Border.*`. Nomes exatos a confirmar com `omarchy plugin clone omarchy.clock --edit`.
- RNF-T4: Tipografia: `bar.fontFamily` e a escala `Style.font.*` (`caption`, `bodySmall`, `body`, `subtitle`, `title`, `heading`). Nenhum tamanho de fonte em pixels fixos.
- RNF-T5: Espaçamento e forma: `Style.spacing.*` (`panelPadding`, `panelGap`, `rowGap`, `controlGap`, `controlHeight`, `popupRowHeight`, `controlPaddingX/Y`), `Style.cornerRadius`, `Style.space(px)`.
- RNF-T6: Botões e campo de texto seguem os estados de `[controls]` do tema (`normal`, `hover-cursor`, `focus`, `selected`), de preferência herdados dos componentes nativos.
- RNF-T7: Animações usam `Style.duration(ms)` (retorna 0 quando o usuário desliga animações) e `Style.easeOut`.
- RNF-T8: Troca de tema ao vivo: cores e `settings` sempre por binding, nunca lidas uma única vez. O widget e o painel devem mudar imediatamente após `omarchy theme set`.
- RNF-T9: Popout coordenado: usar `bar.requestPopout(owner)` / `bar.releasePopout(owner)` para que só um painel fique aberto por vez.
- RNF-T10: Barra vertical (`bar.vertical`, 28 px): forma compacta só com ícone (ou ícone + "12d"); texto completo no tooltip via `bar.showTooltip`. Respeitar `fixedEdge` por binding.
- RNF-T11: Funcionar em temas claros e escuros (`mode` no `colors.toml`), mantendo contraste legível.

### 5.2 Idiomas (RNF-I, versão 1.1)
- RNF-I1: Pílula, tooltip, painel, notificações e erros mostrados no painel seguem o idioma escolhido no Omarchy (Setup > Region > Language), nos 50 idiomas que ele oferece, com fallback para o inglês (`docs/decisoes.md` D27 a D35).
- RNF-I2: A troca de idioma atualiza a pílula e o painel aberto sem reiniciar o shell, como a troca de tema (RNF-T8).
- RNF-I3: Datas e números no formato do idioma do Omarchy, não do `LANG` com que o shell iniciou.
- RNF-I4: Ficam em inglês: log bruto, `--help` e erros de uso do wrapper, aviso de `jq` ausente e o manifest (o Omarchy não traduz manifests).

## 6. Requisitos de conformidade com o Omarchy
- Plugin de terceiros em repositório git no GitHub com `manifest.json` na raiz.
- Manifest: `schemaVersion: 1`, `id`, `name`, `version`, `kinds: ["bar-widget"]`, `entryPoints.barWidget: "BarWidget.qml"`, bloco `barWidget` (`displayName`, `category`, `allowMultiple: false`, `defaults`, `schema`).
- `Panel.qml` carregado internamente pelo `BarWidget.qml` (sem kind próprio); Escape fecha o painel.
- `id` do manifest (regras do `PluginRegistry.qml`):
  - obrigatório, junto com `name`, `version`, `kinds` e `entryPoints`;
  - sem formato fixo; são rejeitados ids vazios, `.`, com `/`, com `..`, com caracteres de controle ou `__proto__`/`constructor`/`prototype`;
  - não pode começar com `omarchy.` nem repetir o id de um plugin nativo;
  - define a pasta de instalação (`~/.config/omarchy/plugins/<id>/`);
  - ids repetidos entre plugins de terceiros não geram erro: o último lido substitui o anterior;
  - convenção adotada (não exigida): `<usuario>.<nome>`, como o `omarchy plugin clone` faz, para evitar colisões.
- `moduleName` é injetado pelo shell no widget; o plugin não o define.
- Plugins de terceiros entram desabilitados; habilitar com `omarchy plugin enable fls.clamav` (ou `--enable` na instalação).
- Checagens antes de publicar: `omarchy plugin validate <pasta>`, `qmllint` nos QML, `omarchy agent look plugin` (desenha o widget com o tema atual e lista erros de QML), `omarchy-shell shell rescanPlugins` seguido de `omarchy plugin list --json`.

### 6.1 Desenvolvimento e distribuição
- Desenvolvimento em pasta própria, fora de `~/.config/omarchy/plugins/` (`~/dev/personal/clamav-plugin`), versionada com git.
- Teste local: link simbólico da pasta de desenvolvimento para `~/.config/omarchy/plugins/fls.clamav/` (o nome da pasta deve ser o `id`), aproveitando o recarregamento ao salvar. Confirmar na Fase 2 que o shell segue links simbólicos; se não seguir, copiar a pasta com um script de sync.
- Antes de instalar via GitHub, remover o link local: com o mesmo `id`, um plugin substituiria o outro sem aviso.
- Versão estável: tag git semver (`v1.0.0`) igual ao campo `version` do manifest.
- Instalação final: `omarchy plugin add https://github.com/fabricioliquesley/clamav-plugin --enable`.

## 7. Arquitetura
```
clamav-plugin/
├── manifest.json        # inclui barWidget.defaults e barWidget.schema
├── BarWidget.qml
├── Panel.qml
├── bin/clamav-scan      # bash: flock, systemd-run, nice, ionice, clamdscan, notify-send, jq
├── README.md
└── LICENSE
```
| Item | Local |
|---|---|
| Histórico | `~/.local/state/clamav-widget/scans.jsonl` |
| Logs brutos | `~/.local/state/clamav-widget/logs/<timestamp>.log` |
| Varredura atual | `~/.local/state/clamav-widget/current.json` |
| Alerta pendente | `~/.local/state/clamav-widget/alert.json` |
| Configuração | entrada do widget em `~/.config/omarchy/shell.json` (via `barWidget.defaults`/`schema`) |

Configurações expostas pelo `schema`: limiares de cor (padrão 7 e 14 dias) e lista de exclusões. O QML recebe os valores pela propriedade `settings`; o wrapper os recebe como argumentos (ou lê com `jq` do `shell.json`).

## 8. Fluxo do wrapper (`clamav-scan full | folder <caminho> | cancel`)
1. Modo público (`full`/`folder`): se a unidade `clamav-scan` já estiver ativa (`systemctl --user is-active`), sai com erro. Senão, dispara `systemd-run --user --unit=clamav-scan` executando o próprio wrapper no modo interno (`clamav-scan _run …`).
2. Modo interno (`_run`), dentro da unidade: obtém `flock` (segunda defesa contra concorrência) e grava `current.json`.
3. Verifica `clamd` e `jq`; se faltar, registra `error` e notifica.
4. Executa `clamdscan --multiscan --fdpass` (ou `nice -n 19 ionice -c3 clamscan` no fallback), sem `--remove`.
5. Ao terminar, lê o resumo, acrescenta linha ao JSONL e limpa `current.json`.
6. Se houve infecção: grava `alert.json` e envia notificação crítica. Senão: notificação normal com resumo.
7. `cancel`: `systemctl --user stop clamav-scan`; um `trap` no modo interno registra `cancelled` e limpa `current.json`.

## 9. Fases
1. Wrapper completo, testado no terminal com arquivo EICAR em `/tmp`. Decidir a estratégia de exclusões e validar `--multiscan --fdpass` e o cancelamento.
2. Plugin mínimo: manifest e pílula lendo o JSONL, com componentes nativos e cores do tema; link simbólico para teste local; `omarchy plugin validate`.
3. Painel: botões, estado, cancelamento, histórico, banner de alerta e "Marcar como revisado".
4. Revisão visual: troca de temas (claro e escuro), as 4 posições da barra, `omarchy agent look plugin`.
5. Empacotamento: README, MIT, repositório no GitHub, tag de versão, instalação via `omarchy plugin add`.
6. Fase 2: timer systemd semanal.

## 10. Critérios de aceite
- Varredura completa e de pasta rodam sem travar o shell e continuam após recarregar o plugin.
- Cada varredura gera linha no JSONL e log bruto.
- Notificação aparece ao final em todos os status.
- O EICAR gera alerta persistente no painel e na pílula até ser revisado.
- Segunda varredura simultânea é bloqueada; cancelar registra `cancelled`.
- A pílula muda de cor nos limiares de 7 e 14 dias (`foreground` → `warning` → `urgent`).
- `omarchy plugin validate` e `qmllint` passam sem erros.
- Busca nos QML por `#[0-9a-fA-F]{3,8}`, `Qt.rgba(` e cores nomeadas não retorna nada.
- Widget e painel acompanham `omarchy theme set` sem recarregar, em pelo menos 3 temas (ao menos 1 claro).
- O widget funciona nas posições `top`, `bottom`, `left` e `right`, com forma compacta na vertical.
- O painel fecha com Escape e não fica aberto junto com outro popout.
- Instalação limpa via `omarchy plugin add <url do GitHub> --enable` funciona em uma máquina sem o link local.
- (1.1) Com o idioma trocado em Setup > Region > Language, pílula e painel aberto mudam na hora; a notificação seguinte sai no novo idioma.
- (1.1) Há um catálogo completo em `i18n/` para cada idioma do Omarchy, com os plurais certos (testes em `test/i18n.bats` e `test/qml/tst_catalogs.qml`).

## 11. Riscos e pontos em aberto
- O schema do manifest pode exigir campos extras; confirmar na validação.
- Nomes exatos de componentes e tokens (`Panel`, `PopupCard`, `WidgetButton`, `Commons.Color.popups.*`) devem ser confirmados no código de um plugin nativo da versão instalada; a API mudou entre 4.0 e 4.6.
- `Commons.Color.warning` só existe a partir do Omarchy 4.6, que por isso é a versão mínima (D17).
- `clamdscan` não fornece progresso em tempo real.
- Parar o `clamdscan` pode não interromper imediatamente a varredura já em andamento no `clamd`.
- Exclusões via `ExcludePath` afetam o `clamd` globalmente.
- O shell pode não seguir links simbólicos em `~/.config/omarchy/plugins/`.
- Falsos positivos: mitigado por não remover arquivos automaticamente.

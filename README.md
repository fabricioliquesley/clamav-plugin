# ClamAV Scanner para Omarchy

Widget de barra para o [Omarchy](https://omarchy.org) 4 (Quattro) que dispara varreduras do [ClamAV](https://www.clamav.net), roda tudo em segundo plano, guarda o histórico e mostra há quantos dias não é feita uma varredura completa.

| Tema escuro | Tema claro |
|---|---|
| ![Pílula e painel num tema escuro](docs/img/painel-escuro.png) | ![Pílula e painel num tema claro](docs/img/painel-claro.png) |

## Recursos

- Pílula na barra com "há X dias", "nunca" ou "varrendo…", nas cores do tema ativo: neutra, depois `warning` (7+ dias), depois `urgent` (14+ dias). "Nunca" usa `accent`. Os limiares são configuráveis.
- Painel com varredura completa do `$HOME`, varredura de pasta específica, cancelamento, cronômetro e as últimas 10 varreduras, com duração e número de arquivos.
- Varreduras em uma unidade `systemd --user`: continuam mesmo se o shell recarregar, e só uma roda por vez.
- Notificação ao final; se houver infecção, notificação crítica e alerta no painel até você marcar como revisado.
- Nenhum arquivo é removido ou movido: os infectados são apenas listados.
- Visual 100% do tema do Omarchy (cores, fontes, espaçamentos e ícones), em barra horizontal ou vertical, temas claros ou escuros.

## Requisitos

- Omarchy 4.6 ou mais novo
- `clamav` com o `clamd` ativo e a base atualizada pelo `freshclam`
- `jq`

```bash
sudo pacman -S clamav jq
sudo freshclam
sudo systemctl enable --now clamav-freshclam clamav-daemon
```

Sem o `clamd` ativo, o plugin usa o `clamscan`, que é bem mais lento, e o painel avisa. Com o `clamd`, a carga da varredura é controlada por `MaxThreads` em `/etc/clamav/clamd.conf`, não pela prioridade do processo. O plugin varre com metade dos núcleos do processador, no máximo 8 arquivos por vez; um `MaxThreads` menor que isso reduz a carga.

O `clamav-freshclam` atualiza a base de assinaturas sozinho. Confira com `systemctl status clamav-freshclam`.

## Instalação

```bash
omarchy plugin add https://github.com/fabricioliquesley/clamav-plugin --enable
```

Plugins de terceiros entram desabilitados; o `--enable` já os habilita. Sem ele, rode `omarchy plugin enable fls.clamav`.

Para atualizar, reinicie também o shell; sem isso, ele pode continuar rodando a versão anterior do plugin:

```bash
omarchy plugin update fls.clamav
omarchy restart shell
```

Uma varredura em andamento não é interrompida pelo reinício.

## Painel

Clique na pílula para abrir. Pelo teclado: setas escolhem, Enter aciona, Tab passa ao painel vizinho e Escape fecha.

"Varrer pasta…" aceita caminhos com `~` e lista as últimas 5 pastas varridas.

## Logs e alertas

Cada varredura grava uma linha no histórico e um log bruto do ClamAV em `~/.local/state/clamav-widget/logs/`, com o nome do momento em que começou. A notificação de infecção traz o caminho do log.

Para listar os arquivos infectados de todas as varreduras:

```bash
grep -h ' FOUND$' ~/.local/state/clamav-widget/logs/*.log
```

Cada linha traz o caminho do arquivo e o nome da assinatura. O plugin não remove nem move nada: avalie cada arquivo e apague-o você mesmo se for o caso. Depois, clique em "Marcar como revisado" no painel. Uma varredura limpa não apaga o alerta.

O histórico é JSONL, uma varredura por linha:

```bash
jq . ~/.local/state/clamav-widget/scans.jsonl | less
```

Os status são `ok`, `infected`, `error` e `cancelled`. Em `error`, o fim do log diz o motivo.

## Uso pelo terminal

O widget chama o wrapper `bin/clamav-scan`, que também pode ser usado direto:

```bash
bin/clamav-scan full                          # $HOME com as exclusões padrão
bin/clamav-scan full --exclude .cache --exclude .local/share/Steam
bin/clamav-scan folder ~/Downloads
bin/clamav-scan cancel                        # cancela a varredura em andamento
bin/clamav-scan ack                           # marca o alerta de infecção como revisado
bin/clamav-scan check                         # lista dependências ausentes
```

A varredura roda na unidade `clamav-scan` do `systemd --user` e termina com uma notificação. Acompanhe com `systemctl --user status clamav-scan`.

Exclusões: padrões sem `/` casam o nome em qualquer nível (`node_modules`); com `/` são relativos ao `$HOME` (`.local/share/Steam`). Sem `--exclude`, valem `.cache`, `.local/share/Trash`, `.local/share/Steam` e `node_modules`. As exclusões não se aplicam à varredura de pasta.

Códigos de saída: `0` sucesso, `1` já existe varredura em andamento (ou nada para cancelar), `2` uso incorreto, `3` falta o `jq`.

## Configurações

Ficam na entrada do widget em `~/.config/omarchy/shell.json`:

| Chave | Padrão | Efeito |
|---|---|---|
| `warnDays` | 7 | acima disso, a pílula usa a cor `warning` |
| `urgentDays` | 14 | acima disso, a pílula usa a cor `urgent` |
| `exclusions` | `.cache, .local/share/Trash, .local/share/Steam, node_modules` | exclusões da varredura completa pelo painel, separadas por vírgula; vazio usa o padrão |

Exemplo: `omarchy bar set fls.clamav warnDays 5 --json`.

## Limitações conhecidas

- Sem porcentagem de progresso: o ClamAV não informa quanto falta.
- Sem quarentena nem remoção: trate os arquivos infectados manualmente.
- Arquivos com quebra de linha no nome não são varridos.
- Arquivos que somem durante a varredura ou que você não pode ler são pulados: a notificação diz quantos e o log diz quais.
- O número de arquivos é o total enviado ao scanner menos os não lidos; em varreduras canceladas ou com erro ele fica em branco.
- Desligar o computador ou encerrar a sessão durante uma varredura a registra como erro, não como cancelada; o log diz que ela foi interrompida pelo sistema.

## Desinstalação

```bash
omarchy plugin remove fls.clamav
rm -r ~/.local/state/clamav-widget   # opcional: histórico e logs
```

## Desenvolvimento

O plugin é testado a partir de um link simbólico para a pasta de plugins do Omarchy:

```bash
ln -s ~/dev/personal/clamav-plugin ~/.config/omarchy/plugins/fls.clamav
omarchy-shell shell rescanPlugins
omarchy plugin enable fls.clamav
```

O shell não vigia arquivos através do link e mantém em memória o QML já carregado: depois de editar, rode `omarchy restart shell`.

Antes de instalar pelo GitHub, remova o link (`rm ~/.config/omarchy/plugins/fls.clamav`): dois plugins com o mesmo id se sobrescrevem.

Testes (requer `bats`, `jq` e `qt6-declarative`; os unitários usam fakes em `test/fakes/` e não precisam de ClamAV, systemd nem Omarchy). Sem o `qt6-declarative`, os testes de QML são pulados:

```bash
bats test/
```

Integração com o ClamAV real (`clamd` ativo; cria um arquivo EICAR em `/tmp`):

```bash
CLAMAV_INTEGRATION=1 bats test/integration.bats
```

Checagens antes de publicar:

```bash
shellcheck bin/clamav-scan
shfmt -d bin/clamav-scan
qmllint -I test/fakes/qml *.qml
omarchy plugin validate .
```

As convenções do projeto (TDD, commits, regras de tema) estão em [`CLAUDE.md`](CLAUDE.md).

## Dados

| Item | Local |
|---|---|
| Histórico | `~/.local/state/clamav-widget/scans.jsonl` |
| Varredura em andamento | `~/.local/state/clamav-widget/current.json` |
| Alerta de infecção pendente | `~/.local/state/clamav-widget/alert.json` |
| Logs brutos | `~/.local/state/clamav-widget/logs/` |
| Configuração | entrada do widget em `~/.config/omarchy/shell.json` |

## Licença

[MIT](LICENSE)

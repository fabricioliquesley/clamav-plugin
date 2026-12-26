# ClamAV Scanner para Omarchy

Widget de barra para o [Omarchy](https://omarchy.org) 4 (Quattro) que dispara varreduras do [ClamAV](https://www.clamav.net), roda tudo em segundo plano, guarda o histórico e mostra há quantos dias não é feita uma varredura completa.

> **Status: em desenvolvimento.** Ainda não há versão estável. O escopo está em [`PRD.md`](PRD.md) e o andamento em [`PLAN.md`](PLAN.md).

## Recursos planejados

- Pílula na barra com "há X dias", "nunca" ou "varrendo…", nas cores do tema ativo: neutra, depois `accent` (7+ dias), depois `urgent` (14+ dias). Os limiares são configuráveis.
- Painel com varredura completa do `$HOME`, varredura de pasta específica, cancelamento, cronômetro e as últimas 10 varreduras.
- Varreduras em uma unidade `systemd --user`: continuam mesmo se o shell recarregar, e só uma roda por vez.
- Notificação ao final; se houver infecção, notificação crítica e alerta no painel até você marcar como revisado.
- Nenhum arquivo é removido ou movido: os infectados são apenas listados.
- Visual 100% do tema do Omarchy (cores, fontes, espaçamentos e ícones), em barra horizontal ou vertical, temas claros ou escuros.

## Requisitos

- Omarchy 4 (Quattro)
- `clamav` com o `clamd` ativo e a base atualizada pelo `freshclam`
- `jq`

```bash
sudo pacman -S clamav jq
sudo freshclam
sudo systemctl enable --now clamav-freshclam clamav-daemon
```

Sem o `clamd` ativo, o plugin usa o `clamscan`, que é bem mais lento. Com o `clamd`, a carga da varredura é controlada por `MaxThreads` em `/etc/clamav/clamd.conf`, não pela prioridade do processo.

## Limitações conhecidas

- Sem porcentagem de progresso: o ClamAV não informa quanto falta.
- Cancelar pode levar alguns segundos para o `clamd` parar de trabalhar.
- Sem quarentena nem remoção: trate os arquivos infectados manualmente.

## Instalação

Quando houver uma versão estável:

```bash
omarchy plugin add https://github.com/fabricioliquesley/clamav-plugin --enable
```

## Desenvolvimento

O plugin é testado a partir de um link simbólico para a pasta de plugins do Omarchy, que recarrega ao salvar:

```bash
ln -s ~/dev/personal/clamav-plugin ~/.config/omarchy/plugins/fls.clamav
omarchy plugin enable fls.clamav
```

Antes de instalar pelo GitHub, remova o link (`rm ~/.config/omarchy/plugins/fls.clamav`): dois plugins com o mesmo id se sobrescrevem.

Testes (requer `bats`; os unitários não precisam de ClamAV nem systemd):

```bash
bats test/
```

Checagens antes de publicar:

```bash
shellcheck bin/clamav-scan
shfmt -d bin/clamav-scan
qmllint *.qml
omarchy plugin validate .
```

As convenções do projeto (TDD, commits, regras de tema) estão em [`CLAUDE.md`](CLAUDE.md).

## Dados

| Item | Local |
|---|---|
| Histórico | `~/.local/state/clamav-widget/scans.jsonl` |
| Logs brutos | `~/.local/state/clamav-widget/logs/` |
| Configuração | entrada do widget em `~/.config/omarchy/shell.json` |

## Licença

[MIT](LICENSE)

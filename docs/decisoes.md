# Decisões técnicas

Registro das decisões tomadas durante o desenvolvimento, com o motivo e a evidência.

## Fase 1 — testes iniciais com o ClamAV (26/12/2026)

Ambiente: ClamAV 1.5.5, `clamd` com `User clamav`, assinatura local só do EICAR (a base oficial não estava disponível no sandbox). Diretório de teste com permissão `700`, nomes com espaço e acento.

### D1. `--multiscan --fdpass` funciona com pastas privadas do usuário
`clamdscan --multiscan --fdpass <pasta 700>` encontrou os 3 EICAR. Sem `--fdpass`, o `clamd` não lê a pasta e só reporta erros. **Decisão:** manter `--fdpass` sempre.

### D2. Exclusões: lista de arquivos gerada pelo `find` + `--file-list`
O `clamdscan` ignora `--exclude-dir`. Testado: `find <alvo> \( <exclusões> \) -prune -o -type f -print > lista` e depois `clamdscan --multiscan --fdpass --file-list=lista`. Os arquivos excluídos não foram varridos; nomes com espaço e acento funcionaram. O mesmo `--file-list` funciona no `clamscan`.

**Decisão:** usar esse método nos dois motores. Não editamos o `clamd.conf` (`ExcludePath` seria global e exigiria `sudo`).

Regra dos padrões de exclusão: sem `/` casam o nome em qualquer nível (`node_modules`, `.cache`); com `/` são relativos à raiz da varredura (`.local/share/Steam`). Exclusões valem só para a varredura completa; na de pasta, o usuário escolheu exatamente o que varrer.

Limitação: arquivos com quebra de linha no nome não cabem em uma lista por linha e são ignorados.

### D3. Quantidade de arquivos varridos = linhas da lista
O resumo do `clamdscan` não tem `Scanned files` (só `Infected files`, `Time` e datas). **Decisão:** `files` no JSONL é a contagem da lista do `find`, igual para os dois motores. Em `cancelled` e `error` fica `null`, porque não se sabe quantos foram de fato varridos.

### D4. Saída só com infectados
Com `--file-list`, o `clamdscan` imprime uma linha `OK` por arquivo, o que geraria logs enormes numa varredura completa. **Decisão:** usar `--infected`; o log bruto mantém as linhas `FOUND`, erros e o resumo.

### D5. Cancelamento interrompe o `clamd` na hora
Medido pelo tempo de CPU do `clamd`: 100 ticks/s durante a varredura, 0 ticks/s meio segundo após matar o `clamdscan`. Com `--fdpass`, o cliente envia arquivo por arquivo, então parar o cliente para o trabalho. O risco "cancelar pode não interromper o `clamd`" (PRD §11) não se confirmou com `--file-list`.

### D6. Detecção do `clamd` com `clamdscan --ping 1`
Ativo: `PONG`, código 0. Parado: código 21. **Decisão:** `--ping 1` antes de varrer; se falhar, usar `nice -n 19 ionice -c3 clamscan` automaticamente. "Oferecer o fallback" (RNF3) vira: a varredura acontece com `clamscan` e a notificação avisa que o `clamd` estava parado. Não há como perguntar ao usuário, porque notificações não têm botões (PRD §3).

### D7. Paralelismo do `--multiscan` com `--fdpass`
Durante o teste, o `clamd` usou cerca de 1 núcleo (100 ticks/s) mesmo com `--multiscan`. Com `--fdpass`, a varredura pode estar sendo feita um arquivo por vez. Não bloqueia o MVP; medir numa varredura completa real no Omarchy e registrar aqui.

## Fase 1 — wrapper

### D8. `jq` ausente: notifica e sai, sem linha no histórico
Todo JSON é escrito via `jq` (`CLAUDE.md`); sem ele não dá para gravar a linha `error`. **Decisão:** o wrapper notifica com instrução de instalação e sai com código 3. O painel mostra o aviso (Fase 3).

### D9. `alert.json` acumula varreduras infectadas
Formato: `{"scans":[{"id","at","log","infected":[{"path","signature"}]}]}`. Uma segunda varredura infectada antes do "Marcar como revisado" acrescenta uma entrada, em vez de sobrescrever a anterior. Varreduras limpas não mexem no arquivo (RF8). `clamav-scan ack` remove o arquivo.

### D10. Sem comando `status`
O QML lê `current.json`, `scans.jsonl` e `alert.json` diretamente. Um comando `status` seria código sem uso (YAGNI).

### D11. Ambiente da unidade systemd
A unidade criada por `systemd-run --user` não herda o ambiente do shell. O wrapper passa `XDG_STATE_HOME` com `--setenv` para que a unidade grave no mesmo diretório que o QML lê.

## Fase 2 — pílula (28/12/2026)

### D12. "Há X dias" conta só varreduras completas `ok` ou `infected`
Canceladas, com erro e de pasta não provam que o `$HOME` foi verificado. Uma varredura de pasta não conta nem quando o alvo é o próprio `$HOME`. `infected` conta porque a varredura leu tudo até o fim; a ameaça aparece no alerta do painel (RF8), não no contador. Confirmada pelo usuário em 29/12/2026.

### D13. Dias de calendário, não blocos de 24 horas
Uma varredura às 23h50 de ontem vira "há 1 dia" à meia-noite. Com blocos de 24 horas, a pílula diria "hoje" sobre a noite anterior. "Até 7" e "até 14" incluem o próprio limiar.

### D14. "Nunca" usa `accent`
O PRD não define a cor. Pede atenção sem começar em vermelho numa instalação nova. Confirmada pelo usuário em 29/12/2026; com a D17, "nunca" passa a ter cor própria, diferente da faixa de aviso.

### D15. Ícones por estado
A Nerd Font não tem "escudo com relógio" (RF4). Usados: escudo (em dia), escudo com seta de refazer (7+ dias e nunca), escudo com exclamação (14+), escudo com inseto (infecção), escudo com lupa (varrendo).

### D16. Cor neutra é `bar.barForeground`
O PRD cita `bar.foreground`. Os widgets nativos usam `barForeground`, que se ajusta à barra transparente; com `foreground` a pílula destoaria deles.

### D17. A faixa de 7 a 14 dias usa `warning`; mínimo passa a ser o Omarchy 4.6
O PRD escolheu `accent` porque o tema não tinha papel de aviso. A 4.6 criou `Commons.Color.warning` (amarelo do tema), mais claro como aviso do que `accent`, que em alguns temas parece só destaque. A 4.5 não tem `warning`. **Decisão do usuário (29/12/2026):** usar `warning` e exigir o Omarchy 4.6. O manifest não tem campo de versão mínima; ela fica no README. Até a 0.2.3 a faixa usava `accent` e o mínimo era a 4.5.

### D18. `exclusions` fica fora do manifest até a Fase 3
Só o botão "Varredura completa" do painel usa as exclusões. Declarar antes seria uma configuração sem efeito.

## Fase 3 — painel (28/12/2026)

### D19. `recover` encerra varreduras órfãs
Um desligamento abrupto deixa `current.json` para trás, e a pílula ficaria em "varrendo…". Ao iniciar, o widget chama `clamav-scan recover`: se o lock está livre, ninguém está varrendo, e a varredura vira uma linha `error` com `duration` `null`. `ended` é o momento da recuperação, não o da interrupção, que não se conhece.

### D20. `check` lista as dependências ausentes
Imprime `jq`, `clamav` ou `clamd`, um por linha. O teste do `clamd` é o mesmo `--ping` que escolhe o motor (D6), para o aviso nunca divergir do que a varredura faz.

### D21. O painel chama o wrapper sem shell
Os argumentos vão direto ao processo (`Wrapper.qml`), não por `bar.run()`, que usa `bash -lc`. Caminhos com espaço ou aspas não precisam de escape, e a mensagem de erro do wrapper aparece no painel.

### D22. `exclusions` é texto separado por vírgulas
O `schema` do Omarchy não tem tipo lista. Vazio aplica as exclusões padrão do wrapper; não há como varrer sem nenhuma exclusão pelo painel.

### D23. Botões somem em vez de desabilitar
Durante a varredura só existe "Cancelar". O `Button` nativo não tem visual de desabilitado.

## Fase 4 — revisão (28/12/2026)

### D24. Vários `clamdscan` em paralelo (resolve a D7)
Com `--file-list`, o `clamdscan` ignora `--multiscan` e varre um arquivo por vez. Medido no sandbox (16 núcleos, base só com o EICAR, 400 arquivos, 293 MB, conteúdo inédito em cada rodada):

| Forma | Tempo |
|---|---|
| 1 cliente com `--file-list` (antes) | 16,3 s |
| 4 clientes | 4,9 s |
| 8 clientes | 3,4 s |
| pasta direto com `--multiscan` | 3,0 s |

Passar a pasta direto perderia as exclusões (D2). **Decisão:** dividir a lista entre metade dos núcleos, de 1 a 8 clientes. O `MaxThreads` do `clamd` continua sendo o teto. Cada cliente tem o próprio log, reunido no fim: no mesmo arquivo, linhas `FOUND` poderiam se misturar. O `clamscan` continua único, porque cada processo carrega a base inteira.

Confirmado no Omarchy real (Ryzen 7 5700X3D, 8 núcleos e 16 threads, portanto 8 clientes; `$HOME` de cerca de 145 GB): 786.416 arquivos em 41min 18s, contra mais de 1h03 com um cliente. A CPU passou de 50% de uso, como esperado com 8 clientes em 16 threads, e o computador não ficou lento.

### D25. Arquivo não lido não derruba a varredura
O `clamdscan` sai com código 2 se um único arquivo da lista sumiu ou não pode ser lido, o que é quase certo numa varredura longa do `$HOME`. Antes, a varredura inteira virava `error` e a pílula não era atualizada. **Decisão:** se todos os erros de um cliente ("Total errors") são de arquivo não lido, ele conta como concluído; a notificação informa quantos e o log diz quais. Verificado matando o `clamd` no meio: as mensagens são outras, e o resultado continua `error`. Se nenhum arquivo foi lido, também é `error`.

### D26. Desligamento grava `error`, não `cancelled` (complementa a D19)
Num desligamento normal ou no fim da sessão, o systemd para a unidade com SIGTERM, o mesmo sinal do "Cancelar". O `trap` gravava `cancelled`, e o histórico dizia que o usuário cancelou uma varredura que ele não cancelou (visto no Omarchy real). A D19 só cobre a queda brusca, em que nenhum sinal chega. **Decisão:** `cancel` cria `cancel-requested` no diretório de estado antes do `systemctl stop`. Ao receber o sinal, a varredura grava `cancelled` se a marca existe e `error` se não existe, com o motivo no log. Cada varredura apaga a marca ao começar, para que uma marca antiga não valha para a seguinte.

## Versão 1.1 — idiomas (30/12/2026)

Decisões combinadas com o usuário em 30/12/2026, antes da implementação.

### D27. Traduções pelo `Commons.Translations` do Omarchy
O Omarchy oferece aos plugins de terceiros `Commons.Translations` (`shell/Commons/Translations.qml`): catálogos JSON planos em `i18n/<código>.json`, fallback `pt-BR` → `pt` → `en` → chave, troca de idioma sem reiniciar e plurais CLDR com `tn()`. **Decisão:** usar esse mecanismo, sem solução própria no QML. Conferido no repositório do Omarchy: `Translations.qml`, `I18n.qml` e `Plural.js` são idênticos do 4.6.0 ao 4.6.3, então a versão mínima continua 4.6 (D17).

### D28. O inglês é o idioma de origem
O `en.json` é o último fallback do mecanismo, então precisa ser o catálogo completo e correto. O português atual vira `pt-BR.json`.

### D29. Os modelos JS devolvem chave e argumentos; o QML traduz
`Model.js` e `PanelModel.js` deixam de montar texto (`"há 3 dias"`, `" arquivos"`) e devolvem chave mais argumentos. Os modelos continuam puros e testáveis sem catálogo, e a tradução fica na apresentação. Preferido ao padrão interno do Omarchy de passar uma função `tr` aos modelos.

### D30. O wrapper traduz as notificações com o mesmo catálogo, via `jq`
O `omarchy-i18n` só lê o catálogo do Omarchy. O wrapper lê `~/.config/omarchy/language` e busca a chave em `i18n/<código>.json`, com o mesmo fallback do QML, usando o `jq`, que já é dependência (RNF4). O aviso de `jq` ausente fica em inglês fixo, porque sem `jq` não há catálogo. Notificações evitam plural: frases como "Arquivos varridos: %1" em vez de depender do `plural.jq` interno do Omarchy. A função `msg` fica em `bin/lib/i18n.sh`; a unidade systemd recebe `XDG_CONFIG_HOME` para achar o arquivo de idioma. Limitação: os números das notificações saem com dígitos latinos (no persa, o painel usa dígitos persas), porque o separador e os dígitos de cada idioma estão no `locales.json` do Omarchy, que o wrapper não lê.

### D31. Log bruto e mensagens de uso ficam em inglês
Segue a orientação do Omarchy para plugins ("leave log and diagnostic output in English"). O que o usuário vê na barra, no painel e nas notificações é traduzido. Os erros do wrapper também, porque o painel mostra o stderr da ação (D21): pasta não encontrada, varredura em andamento, lock ocupado. Ficam em inglês o log bruto, o uso (`usage: ...`) e o aviso de `jq` ausente (D30).

### D32. Os 50 idiomas do Omarchy, com tradução automática
`en` e `pt-BR` são revisados à mão. Os outros 48 catálogos são gerados por tradução automática seguindo o "Translator brief" do Omarchy (marcas, comandos, caminhos e placeholders intactos; `pt` é português europeu). Testes conferem chaves, placeholders e formas de plural. O README avisa que essas traduções são automáticas e aceitam correções.

### D33. Datas e números pelo idioma do Omarchy
Datas com `Qt.locale(Commons.I18n.formatLocale)`, não `Qt.formatDateTime` nem `Qt.locale()` sem argumento, que seguem o `LANG` de quando o shell iniciou. Números com `Commons.I18n.formatNumber`, sem agrupamento de milhar (padrão do Omarchy), substituindo o separador `.` fixo de `PanelModel.formatFiles`.

### D34. O manifest fica em inglês
O Omarchy ainda não traduz nome, descrição nem rótulos do `schema` de plugins. Inglês é o idioma mais neutro para quem instala.

### D35. Durações sem zero à esquerda
As durações do histórico e da notificação passam de "2min 05s" para "2min 5s". Cada número vai para o catálogo como argumento e sai com os dígitos do idioma (`formatNumber`), que não preenche com zero. O formato fica no catálogo (`duration.*`), e cada idioma pode reordenar ou trocar as abreviações. O cronômetro do painel ("00:02:05") continua com dígitos latinos: é um relógio, não uma frase, e preencher com dígitos de outro sistema exigiria código próprio só para o persa.

# API do Omarchy usada pelo plugin

Conferida no código do Omarchy **v4.6.3** (`github.com/basecamp/omarchy`, pasta `shell/`), com comparação em v4.0.6, v4.5.0 e v4.6.0. Substitui a tarefa 0.5 do plano (`omarchy plugin clone omarchy.clock`).

**Versão mínima: Omarchy 4.6**, por causa de `Commons.Color.warning` (`docs/decisoes.md` D17). Antes era a 4.5: `BarIconButton.labelText` não existe na 4.0.6.

## Barra

- `BarWidget` (`qs.Ui`): raiz da pílula. O shell injeta `bar`, `moduleName`, `settings`, `fixedEdge`. Oferece `vertical`, `barSize` e `setting(nome, padrão)`.
- `BarIconButton`: `text` é o ícone, `labelText` o texto à esquerda dele, mais `tooltipText`, `foreground`, `pressable` e o sinal `pressed(button)`. Ele mesmo chama `bar.showTooltip`.
- O widget precisa repassar `implicitWidth`/`implicitHeight` do botão; com zero, a barra não reserva espaço.
- Plugins de terceiros recebem um `PluginBarApi`, não a barra real: `foreground`, `barForeground`, `background`, `urgent`, `fontFamily`, `position`, `vertical`, `barSize`, `run(comando)`, `showTooltip`, `requestPopout`, `releasePopout`, `switchPanelFrom`, `moduleWidgets`.
- `barForeground` é a cor que os widgets nativos usam na barra: acompanha a barra transparente. `foreground` é a cor do tema.
- `bar.run()` executa com `bash -lc`; use `Util.shellQuote` em cada argumento, ou `Util.execArgv([...])`.

## Painel (Fase 3)

Modelo: `shell/plugins/panels/clock/`.

- `BarWidget.qml` carrega `Panel.qml` com `Loader` e injeta `bar`, `settings`, `anchorItem` (o botão) e `hostWidget` (o widget).
- A raiz do widget expõe `opened`, `open()`, `close()`, `popoutSwitchClosing` e `closeForPopoutSwitch()`.
- `Panel` (raiz) → `KeyboardPanel` (`anchorItem`, `owner: hostWidget`, `bar`, `open`, `focusTarget`, `contentWidth`/`contentHeight` com `fittedContent*`) → `content: PanelKeyCatcher` (`onCloseRequested` trata o Escape; `blocked` enquanto um campo de texto tem o foco).
- Conteúdo: `PanelHero`, `PanelSectionHeader`, `PanelSeparator`, `PanelActionButton`, `Button`, `TextField`.
- Os painéis nativos atuais usam `KeyboardPanel`; `PopupCard` (citado no PRD) é a peça de nível mais baixo.

## Cores

`Commons.Color`: `foreground`, `background`, `accent`, `urgent`, `muted`, `popups.{background,text,border}`.

`Commons.Color.warning` (amarelo do tema) existe na 4.6, mas não na 4.5. A pílula o usa na faixa de aviso (D17).

## Manifest

- `schema` é uma **lista** de `{key, type, label, min, max, step, defaultValue, description, options}`. Tipos usados pelos nativos: `integer`, `boolean`, `string`, `enum`, `path`. Não há tipo lista.
- `defaults` **não é mesclado** em `settings`; o QML precisa do próprio padrão em `setting(nome, padrão)`.
- `category` dos nativos: `System`, `Time`, `Network`, `Status`, `Media`, `Files`…
- `defaultSection`: `left`, `centerBegin`, `center`, `centerEnd`, `tray` ou `right`.
- `omarchy plugin validate` recusa qualquer link simbólico dentro da pasta (exceto em `.git`).

## Link simbólico de desenvolvimento

- O registro lista `~/.config/omarchy/plugins/*/`, que **segue** links: o plugin é encontrado.
- O recarregamento ao salvar usa `inotifywait -r`, que **não** segue links: depois de editar, rode `omarchy restart shell`.
- `rescanPlugins` e `reloadPlugins` (usado pelo `omarchy plugin update`) não garantem código novo: a limpeza do cache depende de `Qt.clearComponentCache`, ausente no Qt 6.10. Visto na atualização 0.1.0 → 0.2.0: o painel só abriu depois do `omarchy restart shell`.
- Valide a pasta do projeto, não o link: o `validate` recusa o próprio link.

## Quickshell `FileView`

- Só vigia um arquivo ausente se a pasta dele já existir quando o caminho é definido; por isso `ScanState.qml` cria a pasta antes.
- `reload()` pode se juntar a uma leitura em andamento e devolver conteúdo de um arquivo já apagado. A 4.6 tem `Commons.WatchedFile` para isso; `StateFile.qml` repete o padrão para funcionar na 4.5.

## Idiomas (versão 1.1)

Conferido no código da v4.6.3; `Translations.qml`, `I18n.qml` e `Plural.js` são idênticos desde a v4.6.0 (D27). Guia oficial: `docs/i18n.md` e a seção "Translations" de `default/agents/skills/omarchy-make-plugin/SKILL.md` no repositório do Omarchy.

- **Idioma escolhido:** um código (`pt-BR`, `da`, `ar`…) em `~/.config/omarchy/language`, gravado por `omarchy-language`. Ausente ou fora de `^[a-z]{2,3}(-[A-Za-z]{2})?$` vale inglês. A lista dos 50 está em `$OMARCHY_PATH/default/i18n/locales.json` (cópia dos códigos em `test/languages.txt`).
- **`Commons.Translations`** (tipo, não singleton), para plugins de terceiros: `Commons.Translations { directory: Qt.resolvedUrl("i18n") }` lê `i18n/<código>.json` (JSON plano). Fallback por chave: idioma, idioma base (`pt-BR` → `pt`), `en.json`, a própria chave. `t(chave)` e `tn(chave, contagem)`; os arquivos são vigiados, e bindings que chamam `t()` se atualizam na troca de idioma.
- **Plural:** valor objeto com categorias CLDR (`zero`, `one`, `two`, `few`, `many`, `other`); `other` é obrigatório e leva todos os placeholders. As categorias de cada idioma vêm de `Plural.categories(código)` em `shell/Commons/Plural.js` (o pt-BR usa `one` para 0 e 1 e `many` para milhões exatos).
- **`Commons.I18n`** (singleton): `language`, `formatLocale` (ex.: `pt-BR`, `fa-IR`), `rightToLeft`, `formatNumber(valor, casas)` (separador decimal e dígitos do idioma, sem agrupar milhares). O `t()` dele é o catálogo do próprio Omarchy: não usar para textos do plugin.
- **Datas:** `Qt.locale(Commons.I18n.formatLocale)`. `Qt.formatDateTime` e `Qt.locale()` sem nome seguem o `LANG` com que o shell iniciou, não a troca de idioma. Em `.pragma library` não existe o enum `Locale`: `Locale.ShortFormat` é `1`.
- **Direita para a esquerda:** árabe, hebraico, persa e urdu. `KeyboardPanel` e `PopupCard` já espelham o layout; posições por `x` explícito precisam seguir `LayoutMirroring.enabled`.
- **Bash:** `omarchy-i18n` só lê o `cli.json` do próprio Omarchy; não serve para o catálogo do plugin. Por isso o wrapper tem a própria `msg` (D30).
- **Manifest:** nome, descrição e `schema` de plugins não são traduzidos pelo Omarchy (D34).
- Para consultar um arquivo do Omarchy numa versão sem clonar o repositório: `gh api "repos/basecamp/omarchy/contents/<caminho>?ref=v4.6.0" --jq .sha` (ou `.content`, em base64).

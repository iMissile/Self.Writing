# ZED
- [Zed](https://zed.dev/) is a high-performance, multiplayer code editor from the creators of Atom and Tree-sitter. It's also open source.
- [LLM Providers](https://zed.dev/docs/ai/llm-providers#llm-providers). Настройки модели надо делать в окне чата с агентом.

# AI IDE
- [Windsurf AI IDE](https://codeium.com/windsurf)

# C++
- [15 лучших бесплатных IDE C++ (редактор и компилятор) для Windows (2024 г.)](https://www.guru99.com/ru/best-cpp-ide-editor-free.html)
- Онлайн компилятор (какой найдете), например: https://www.onlinegdb.com/

# RStudio

## RStudio fonts
- COOL! [Ligature fonts for R](https://benjaminlmoore.wordpress.com/2017/07/19/ligature-fonts-for-r/)
	- [Monospaced Programming Fonts with Ligatures](https://www.hanselman.com/blog/MonospacedProgrammingFontsWithLigatures.aspx)
	- [Hasklig - a code font with monospaced ligatures](https://github.com/i-tu/Hasklig) (in my opinion a nicer base font) which is more conservative with the ligatures it introduces.
	- [tonsky/FiraCode. Monospaced font with programming ligatures](https://github.com/tonsky/FiraCode)
	- [FiraCode RStudio instructions](https://github.com/tonsky/FiraCode/wiki/RStudio-instructions)
	- [Add editor font support to RStudio Server #2534 {Closed}](https://github.com/rstudio/rstudio/issues/2534)
- [JetBrains Mono. A typeface for developers_](https://www.jetbrains.com/lp/mono/)
- [JetBrains Mono — a new typeface made for developers](https://blog.jetbrains.com/blog/2020/01/15/jetbrains-mono-a-new-font-made-for-developers/)


## Other
- [How to get unsaved script tabs](https://stackoverflow.com/questions/35223435/how-to-get-unsaved-script-tabs)

# AI IDE
- [Windsurf](https://windsurf.com/editor)
- [Cursor]()
- [Ghostex](https://ghostex.dev/) · [GitHub](https://github.com/maddada/Ghostex) — native ADE (Rust + GPUI, без Electron/Tauri); чат/CLI агентов, редактор, браузер, worktrees, remote, phone; MIT; macOS / Windows / Linux / iOS / Android
- [TernaryCode](https://ilhamnadhif.github.io/ternarycode/) — компактное native-окно для проектов и coding-агентов (Claude Code, Codex, OpenCode, Antigravity CLI); Inbox по запросам разрешений; MIT; macOS / Windows / Linux
- [Crude](https://opencrude.github.io/) — ADE для терминала: Jia + дочерние агенты в Git worktrees, LSP (completion/hover/rename), memory сессий, Local History, hunk staging, attach по SSH; ядро живёт после закрытия окна; Apache 2.0; Linux x86-64 / Windows x64 (macOS — из исходников)

## ADE vs coding-агенты (каталог кандидатов, 24.11.2026)

Два разных класса — не путать:

1. **ADE (Agent Development Environment)** — клиенты/среды *управления* агентами: запускают Codex, Claude Code, OpenCode, Gemini CLI, Pi и др. в одном интерфейсе. Сюда: Ghostex, Crude, TernaryCode, Jean, Vibe Kanban, MonoCode, Codeg, ccgui, Sheprd, Construct.
2. **Coding-агенты** — самостоятельные движки: сами правят код, вызывают tools, выполняют команды. Сюда: Codewhale, Goose, Codex CLI, opencode-rust, Agent Code, Crab Code, **Pi**, **Mistral Vibe** (не путать с Vibe Kanban).

Для нескольких проектов и агентов приоритетнее **ADE с параллельными сессиями, Git worktrees, visual diff, управлением разрешениями и сохранением контекста**. «Красивый терминал» уже недостаточен. Особенно интересны native Rust/GPUI, а не Electron-оболочки.

Оговорка: оценка ниже — качественная пригодность по *заявленной* функциональности репозиториев/сайтов, **не** независимые тесты производительности или стабильности на моей машине. Статус всех строк — `[кандидат]`, пока нет личной пробы.

### 1. ADE — GUI / среды управления агентами

| Проект | Стек / лицензия | Заметка |
|---|---|---|
| [**Ghostex**](https://ghostex.dev/) ([repo](https://github.com/maddada/Ghostex)) | Rust + GPUI, MIT | Первый кандидат на замену TernaryCode: нативный UI, много агентов/проектов, worktrees, diff-review, терминал/редактор/браузер, remote, телефон; Codex / Claude Code / OpenCode / Pi и др. |
| [**Crude**](https://opencrude.github.io/) | ADE (терминал), Apache-2.0 | Агентная IDE в терминале: Jia планирует, агенты правят в worktrees; LSP на весь проект; memory + Local History; approve команд; core живёт после закрытия окна / SSH attach; Linux + Windows |
| [**TernaryCode**](https://ilhamnadhif.github.io/ternarycode/) | Rust + egui, MIT | Минимальный native-клиент поверх существующих CLI; Inbox разрешений; без lock-in аккаунтов |
| [**Jean**](https://github.com/coollabsio/jean) | Tauri 2 + Rust, Apache-2.0 | Параллельная работа по репо: worktree на задачу, review, GitHub, remote Linux; **Windows у авторов пока не полностью протестирован** |
| [**Vibe Kanban**](https://github.com/BloopAI/vibe-kanban) | Rust backend + Web UI, Apache-2.0 | Диспетчер задач: kanban, агенты в изолированных worktrees, visual diff/комменты, PR, браузер; скорее оркестратор, чем замена терминала. **Не** путать с [Mistral Vibe](https://mistral.ai/products/vibe/) |
| [**MonoCode**](https://github.com/hardbeat920/monocode) | Tauri; эксп. Rust+GPUI, MIT | Компактная GUI-оболочка над CLI: сессии, панели, редактор/Git; интересен эксперимент с fully-native Rust UI |
| [**Codeg**](https://github.com/xintaofei/codeg) | Tauri + Rust server, Apache-2.0 | Мультиагентная среда: объединённые сессии, делегирование, ACP, HTTP/WebSocket-сервер — для экспериментов с оркестрацией |
| [**Desktop CC GUI (ccgui)**](https://github.com/zhukunpenglinyutong/desktop-cc-gui) | Tauri + Rust, MIT | Унифицированный чат для многих CLI-движков: адаптеры протоколов, stream tool calls, история, Git-панель, редактор |
| [**Sheprd**](https://github.com/sheprd-labs/sheprd) | Rust / GPUI | Терминальные процессы живут после закрытия окна; SSH, worktrees — экспериментальнее |
| [**Construct**](https://github.com/construct-worlds/construct) | Rust TUI + daemon | Daemon-backed сессии, межагентное взаимодействие, восстановление после разрыва SSH — тоже экспериментальнее |
| [**OpenCode Rune**](https://github.com/anomalyco/opencode-rune) | Rust (desktop + crates) | Десктопный клиент OpenCode (Rune) и встраиваемые Rust-крейты сессий Rune от `anomalyco` |

### 2. Coding-агенты (замены / родственники OpenCode)

| Проект | Реализация | Сильная сторона (по заявке) |
|---|---|---|
| [**Codewhale**](https://github.com/codewhale-hq/Codewhale) | Rust, MIT | Мультипровайдер, TUI, MCP, субагенты, роли с разными моделями, headless для CI |
| [**Pi**](https://pi.dev/) (`@earendil-works/pi-coding-agent`) | минимальный agent harness | Адаптируемый harness: extensions/skills/prompt templates/themes; 15+ провайдеров; дерево сессий; interactive / print·JSON / RPC / SDK; субагенты и plan mode — через расширения, не в ядре. Ghostex уже перечисляет Pi как движок |
| [**Mistral Vibe**](https://mistral.ai/products/vibe/) | продукт Mistral (бывш. Le Chat) | Coding-агент + chat: long-horizon задачи, CLI / VS Code·JetBrains·Zed через ACP, remote agents + teleport в CLI, MCP/connectors; планы Free/Pro/Team/Enterprise. **Не** Vibe Kanban |
| [**Goose**](https://github.com/aaif-goose/goose) | Rust, Apache-2.0 | Универсальная агентная платформа: MCP, desktop + CLI + ACP |
| [**Codex CLI**](https://github.com/openai/codex) | Rust, Apache-2.0 | Зрелый терминальный агент OpenAI |
| [**opencode-rust**](https://vakandi.github.io/opencode-rust/) ([repo](https://github.com/vakandi/opencode-rust)) | Rust, MIT | Нативный порт OpenCode без Docker (`opr` / `opencode`): TUI, run, HTTP, Web, ACP; история в SQLite, 22 встроенных tool + MCP, LSP |
| [**Agent Code**](https://github.com/avala-ai/agent-code) | Rust, MIT | Fullscreen TUI, несколько провайдеров, ACP, headless |
| [**Crab Code**](https://github.com/lingcoder/crab-code) | Rust, MIT | Модель работы близка к Claude Code: tools и разрешения |

Codewhale — сильный кандидат именно как *движок*: роли на разных моделях + headless, а не только оболочка над чужим CLI. Pi — если нужен *свой* тонкий harness с пакетами, а не sealed product. Mistral Vibe — если ок закрытый продукт Mistral с ACP/CLI, а не OSS-движок.

### 3. Что брать под задачу

| Нужно | Предпочтительный выбор |
|---|---|
| Нативный Rust GUI для нескольких агентов | **Ghostex** |
| ADE в терминале (LSP + worktrees + SSH core) | **Crude** |
| Минимальный клиент над несколькими CLI | **TernaryCode / MonoCode** |
| Диспетчер задач, worktrees и PR | **Vibe Kanban** |
| Полноценная среда параллельной разработки | **Jean** |
| Оркестрация и серверный режим | **Codeg** |
| Сохранение терминальных сессий через daemon | **Sheprd / Construct** |
| Замена собственно OpenCode на Rust | **Codewhale** |
| Минимальный свой harness (расширения вместо baked-in фич) | **Pi** |
| Закрытый coding-агент вендора + ACP в IDE | **Mistral Vibe** |
| Редактор + внешние агенты через ACP | [**Zed**](https://zed.dev/docs/ai/agents) (см. блок `# ZED` выше) |

Zed — полноценный Rust-редактор с ACP (Codex, Claude, OpenCode, Pi и др.): брать, если нужен не только диспетчер агентов, но и качественный editor.

### 4. Короткий список на практику (Windows 10 + macOS ARM)

**Ghostex, Crude, Jean, Vibe Kanban, MonoCode, Codewhale, Pi, Mistral Vibe.**

Критерии при пробе:
- реальные независимые процессы агентов;
- продолжение сессии после перезапуска GUI;
- передача задач младшим моделям / субагентам;
- отсутствие Git-конфликтов при параллельных worktrees;
- MCP/ACP без сюрпризов;
- стабильность на Windows без обязательного WSL.

Если TernaryCode уже зашёл — сначала сравнить с **Ghostex** и **MonoCode**. Для десятков параллельных задач на Git-репо отдельно смотреть **Vibe Kanban** или **Jean**: это разные архитектурные подходы, а не варианты оформления одного терминала.

# Cursor
## Terminal hanging
- [Cursor Terminal Hanging](https://forum.cursor.com/t/cursor-terminal-hanging/137595).
Try enabling the Legacy Terminal Tool:
	Go to: Cursor Settings > Chat > Inline Editing & Terminal
	Enable “Legacy Terminal Tool”
	Restart Cursor
	Test terminal commands again
- [{BUG} Terminal tool gets stuck after exit code](https://forum.cursor.com/t/bug-terminal-tool-gets-stuck-after-exit-code/57651/51)
- [Cursor agent mode - when running terminal commands often hangs up the terminal, requirin](https://forum.cursor.com/t/cursor-agent-mode-when-running-terminal-commands-often-hangs-up-the-terminal-requiring-a-click-to-pop-it-out-in-order-to-continue-commands/59969/32)
- Открываем настройки терминала: `Ctrl+,`, `@feature:terminal`
- Добавляем в терминал нужные шрифты: 
```
Откройте настройки (Ctrl+,)
Найдите "Terminal › Integrated: Font Family"
Установите значение: 'Cascadia Code PL', 'FiraCode Nerd Font', Consolas, 'Courier New', monospace
```
Включил smooth scrolling и все заработало.
- [It would be great to have a “Data Wrangler” extension for Cursor](https://forum.cursor.com/t/it-would-be-great-to-have-a-data-wrangler-extension-for-cursor/110307/5)
As an aside the downloading of the VSIX and then > Extension: Install VSIX in Cursor worked for me and now I have Data Wrangler!
```
	I think I did something longer but works also. I followed the steps of this Stack Overflow post and en up with this Power Shell script:
	Invoke-WebRequest -Uri "``https://marketplace.visualstudio.com/_apis/public/gallery/publishers/ms-toolsai/vsextensions/datawrangler/1.24.0/vspackage``" -OutFile "datawrangler-1.24.0.vsix"
	After that in cursor with the command (Ctrl + Shift + P) Install from VSIX I can select and install the extension. Hope it works for y’all.
````

- Отключаем серую зону в правом сайдбаре агентов ( пустой сайдбар списка агентов справа (под multi-agent), а не весь Agents Window). Как убрать:
	1. Ctrl+E — переключить Agent layout → Editor
	2. Или иконка раскладки слева от шестерёнки (квадрат с боковой панелью) → выбрать Editor
	3. Или Cursor Settings → Editor / Layout → Editor
  После этого серая колонка справа должна пропасть, чат останется как обычная панель.

## Proxy (модели через SOCKS5 / HTTP)
Официально Cursor документирует HTTP-прокси; SOCKS5 через `http.proxy` иногда работает, но для AI-трафика чаще стабильнее HTTP (mixed-порт клиента или конвертер).

### Где посмотреть в интерфейсе
1. **Диагностика сети:** шестерёнка Cursor Settings (не VS Code Settings) → слева **Network** → **Run Diagnostics**; при обрывах стрима — **HTTP Compatibility Mode = HTTP/1.1**.
2. **Значения прокси:** `Ctrl+Shift+P` → **Preferences: Open User Settings (JSON)** — ключи `http.proxy`, `http.proxySupport`, `cursor.general.disableHttp2`. Либо `Ctrl+,` → поиск `proxy`.
3. Файл на диске: `%APPDATA%\Cursor\User\settings.json`.

### 1) Прямой SOCKS5 (например `127.0.0.1:1080`)
```json
{
  "http.proxy": "socks5://127.0.0.1:1080",
  "http.proxySupport": "override",
  "http.proxyStrictSSL": false,
  "cursor.general.disableHttp2": true
}
```
- С логином: `"socks5://user:pass@127.0.0.1:1080"`.
- Полностью закрыть Cursor и запустить снова (Reload Window недостаточно).
- **Cursor Settings → Network → Run Diagnostics**; при обрывах стрима — **HTTP Compatibility Mode = HTTP/1.1**.

### 2) Предпочтительно: HTTP/mixed-порт того же клиента
У Clash / V2RayN / sing-box обычно есть mixed/HTTP-порт (часто `7890`, `10809`), а SOCKS — `1080`:
```json
{
  "http.proxy": "http://127.0.0.1:<HTTP_PORT>",
  "http.proxySupport": "override",
  "http.proxyStrictSSL": false,
  "cursor.general.disableHttp2": true
}
```

### 3) Только SOCKS — локальный SOCKS→HTTP
`gost` / Privoxy / mixed-port слушает, например, `http://127.0.0.1:8080` и форвардит на `socks5://127.0.0.1:1080`. В Cursor: `"http.proxy": "http://127.0.0.1:8080"`.

Замечания:
- `http.proxySupport: "override"` — Cursor использует только `http.proxy`, не системный прокси ОС.
- В новых версиях процесс `always-local-singleton` иногда игнорирует app-level proxy; тогда нужен TUN/system proxy на уровне ОС.
- Env (`HTTPS_PROXY`, `ALL_PROXY`) задавать до запуска Cursor; при `override` решающим обычно остаётся `http.proxy` в settings.
- [Network troubleshooting](https://cursor.com/help/troubleshooting/network), [Enterprise network configuration](https://cursor.com/docs/enterprise/network-configuration)

## Rules & Skills
- [Agent Skills](https://cursor.com/docs/skills)
- [Как использовать навыки Cursor: полное руководство](https://www.kimi.ai/ru/resources/cursor-skills)
- Каталог архива скиллов: `Agent_skills/`
- Организация сложных задач (Generic; субагенты, выбор модели, проверка): `Agent_skills/Generic/complex-tasks/AGENTS.md`
- Живое для всех чатов Cursor: always-apply правило `~\.cursor\plugins\local\complex-tasks\rules\complex-tasks.mdc` + skill `~\.cursor\skills\complex-tasks\` (`/complex-tasks`). После установки — Reload Window. Codex: `~\.codex\AGENTS.md`.

# VScode
## VScode web
- [Visual Studio Code for the Web](https://code.visualstudio.com/docs/setup/vscode-web)
Visual Studio Code for the Web provides a free, zero-install Microsoft Visual Studio Code experience running entirely in your browser, allowing you to quickly and safely browse source code repositories and make lightweight code changes. To get started, go to https://vscode.dev in your browser.

## Common
- COOL! [VSCode Customization: Supercharge Your IDE](https://dev.to/iashin/vscode-customization-supercharge-your-ide-43fn)
- [GitHub and Visual Studio Code](https://vscode.github.com/)
- [REMOTE PAIR PROGRAMMING IN R USING VISUAL STUDIO CODE AND LIVE SHARE](https://ivelasq.rbind.io/blog/vscode-live-share/)
- [janisdd/vscode-edit-csv](https://github.com/janisdd/vscode-edit-csv). vs code extension to edit csv files with an excel like table ui
- [VScode: Changing the Display Language](https://code.visualstudio.com/docs/getstarted/locales). Press Ctrl+Shift+P to bring up the Command Palette then start typing "display" to filter and display the Configure Display Language command.
- [Debugging in VSCode](https://code.visualstudio.com/docs/editor/debugging)
- [How to separate changed files from untracked files in vscode?](https://stackoverflow.com/questions/52410100/how-to-separate-changed-files-from-untracked-files-in-vscode). Git: Improved untracked files management
You can now manage untracked files separately by using the Git: Untracked Changes setting.
Choose the `separate` option, if you'd like to see untracked files in a separate group in the Source Control view.
Choose `hidden` if you'd like to never see them.
- [How can I see local history changes in Visual Studio Code?](https://stackoverflow.com/questions/46446901/how-can-i-see-local-history-changes-in-visual-studio-code)
- [How do I turn on text wrapping by default in VS Code](https://stackoverflow.com/questions/38561881/how-do-i-turn-on-text-wrapping-by-default-in-vs-code)
For version 1.81.1, the path is `File -> Preferences -> Settings`. Search for word wrap on the search bar and select On from the dropdown.
- [Send code selection to debug console #14494 {Closed}](https://github.com/microsoft/vscode-python/issues/14494).
You can actually customize your own shortcut to send selection to the debug console! Open the command palette (View > Command Palette...) and run "Preferences: Open Keyboard Shortcuts". Then look for "Evaluate in Debug Console" and add a short cut for it. For example, I added `Alt + D` for mine:
- [How to Remove Trailing Whitespace in VS Code](https://www.codexcafe.com/blog/remove-trailing-whitespace/)
- Настраиваем удобный дебаг кода в терминале. В shortcuts вешаю `Alt + D` на `Debug: Evaluate in Debug Console`

## Terminal issues
Изучая вывод json в консоль VsCode под Windows выяснилось, что консолька PowerShell то работает под кодировкой cp866.
Выяснил командой `[Console]::OutputEncoding`
Вывод можно переключить на Unicode командой `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8`.
В Windows Terminal это проходит, в VsCode имеем проблему, не вводятся заглавные буквы.
[Uppercase console issue #100067 {Closed}](https://github.com/microsoft/vscode/issues/100067)

Как решил проблему
1. Configure VS Code to Use an External Terminal
	- Open VS Code.
	- Go to File > Preferences > Settings (or press Ctrl + ,).
	- Search for `terminal.integrated.defaultProfile.windows`.
	- Set the default terminal to one of the following:
		* Windows Terminal (if installed)
		* PowerShell
		* Command Prompt
2. Make the Change Encoding Permanent
	- Open Your PowerShell Profile `notepad $PROFILE`
	- Add the Encoding Command `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8`
	- Save and Restart

## Themes
- Решаем проблему невидимости курсора мыши при светлых темах. Путем настройки windows. [How to fix mouse cursor disappearing in Visual Studio & Visual Studio Code](https://camerondwyer.com/2017/09/19/how-to-fix-mouse-cursor-disappearing-in-visual-studio-visual-studio-code/)

## Remote sesson
- [Remote Development using SSH](https://code.visualstudio.com/docs/remote/ssh)
- [Remote - SSH. Microsoft](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-ssh)

## Fonts
- [Fira code. VS Code Instructions](https://github.com/tonsky/FiraCode/wiki/VS-Code-Instructions)
- [Iosevka](https://github.com/be5invis/Iosevka). Versatile typeface for code, from code.

## Extensions
- [Data Wrangler](https://code.visualstudio.com/docs/datascience/data-wrangler) is a code-centric data viewing and cleaning tool that is integrated into VS Code and VS Code Jupyter Notebooks.
- [Project Manager](https://marketplace.visualstudio.com/items?itemName=alefragnani.project-manager). Easily switch between projects
- [Resolving extension issues with bisect](https://code.visualstudio.com/blogs/2021/02/16/extension-bisect) "Just like git-bisect, but for VS Code extensions."

## Julia VScode
- [Julia for VSCode](https://www.julia-vscode.org/)
- [Using GDB & VSCode to debug Julia code on Windows](https://vchuravy.dev/notes/2021/09/vscode-gdb/)

## Python VScode
- [Getting Started with Python in VS Code](https://code.visualstudio.com/docs/python/python-tutorial)
	- install the Python extension for VS Code from the Visual Studio Marketplace. [Python extension for Visual Studio Code](https://marketplace.visualstudio.com/items?itemName=ms-python.python)

## R VScode & Positron
- [VS Code Remote Development](https://code.visualstudio.com/docs/remote/remote-overview)
- [Positron has experimental support for Remote SSH sessions.](https://positron.posit.co/remote-ssh.html)
- [Settings, Keybindings, and Extensions for Positron](https://christophertkenny.com/posts/2024-06-29-positron-settings/) by Christopher T. Kenny, June 29, 2024
My initial keybindings, settings, and extensions for Positron, Posit’s new IDE built on “Code - OSS” (aka Visual Studio Code aka VS Code).

## Kun Ren
- Base. [R Extension for Visual Studio Code](https://github.com/REditorSupport/vscode-R)
	- [Option to lunch a Shiny app in the browser by default #1195 {Closed}](https://github.com/REditorSupport/vscode-R/issues/1195)
	- [R Session Watcher: Shiny apps in webviewer without local storage #154 {Closed}](https://github.com/REditorSupport/vscode-R/issues/154)
- [Kun Ren - Using R in VS Code](https://www.youtube.com/watch?v=9xXBDU2z_8Y)
- [My recommendations of VS Code extensions for R](https://renkun.me/2022/03/06/my-recommendations-of-vs-code-extensions-for-r/). 2022-03-06
- [Writing R in VSCode: A Fresh Start](https://renkun.me/2019/12/11/writing-r-in-vscode-a-fresh-start/). 2019-12-11. This article will be updated to reflect the latest languageserver features.

Настраиваем просто по инструкциям к плагинам:
- [R Extension for Visual Studio Code](https://marketplace.visualstudio.com/items?itemName=REditorSupport.r)
- [R Debugger](https://marketplace.visualstudio.com/items?itemName=RDebugger.r-debugger)
- [Changing R version in VS Code](https://stackoverflow.com/questions/72707869/changing-r-version-in-vs-code)
- [Quarto](https://marketplace.visualstudio.com/items?itemName=quarto.quarto)

## Другие
- [VSCode vs RStudio — Worth the Switch?](https://towardsdatascience.com/vscode-vs-rstudio-worth-the-switch-7a4415fc3275)
- [Using R in VS Code](https://schiff.co.nz/blog/r-and-vscode/). Some things I learned while trying out R in VS Code
- [VSCode Snippets for R and R Markdown](https://github.com/SidhuK/r-snippets)
- [YAML Intelligence](https://quarto.org/docs/tools/vscode.html#yaml-intelligence)
- [VS Code setup for R](https://gist.github.com/strengejacke/82e8d7b869bd9f961d12b4091c145b88) gist различных настроек и пояснения.
- Analytics Vidhya. [A fresh start for R in VSCode](https://medium.com/analytics-vidhya/a-fresh-start-for-r-in-vscode-ec61ed108cf6). Setting up Visual Studio Code for R development
- [How to integrate Python and R in Visual Studio Code](https://towardsdatascience.com/how-to-integrate-python-and-r-in-visual-studio-code-496a47c90422)
- COOL! [R in 2021 with VSCode](https://datamares.netlify.app/en/post/r-vscode/)
- [Writing R in VSCode: A Fresh Start](https://renkun.me/2019/12/11/writing-r-in-vscode-a-fresh-start/)
	- [VSCode](https://code.visualstudio.com/Download): Visual Studio Code
	- [languageserver](): An implementation of the Language Server Protocol for R. `install.packages("languageserver")`
	- [VSCode R Extension](https://marketplace.visualstudio.com/items?itemName=Ikuyadeu.r): An implementation of the Language Server Protocol for R by Yuki Ueda. 
	Правая кнопка на extension позволяет перейти в режим редактирования настроек.
	- [R LSP Client for VSCode](https://marketplace.visualstudio.com/items?itemName=REditorSupport.r-lsp): R LSP Client for Visual Studio Code
	- [Python](https://www.python.org/downloads/)
	- [Radian](https://github.com/randy3k/radian): A 21st century R console.
		- [Add support for Windows UTF-8 version of R #269 {Closed}](https://github.com/randy3k/radian/issues/269)
	- [ManuelHentschel/vscDebugger](https://github.com/ManuelHentschel/vscDebugger/) R Debugger Protocol. Ставим из zip файла 
	`install.packages(path_to_source, repos = NULL, type="source")`
	- In Windows, please go to VSCode settings, and set up the following entries:
```
{
  "r.bracketedPaste": true,
  "r.rterm.windows": "C:\\Users\\<USER>\\AppData\\Local\\Programs\\Python\\Python39\\Scripts\\radian.exe",
  "r.rpath.windows": "C:\\Program Files\\R\\R-4.0.5\\bin\\R.exe",
  "r.lsp.debug": true,
  "r.lsp.diagnostics": true,
  "r.rterm.option": [
        "--no-save",
        "--no-restore",
        "--r-binary=C:\\Program Files\\R\\R-4.0.5\\bin\\R.exe"
    ],
}
```
Finally, you need to change your VSCode settings to enable R within the editor. For that press Ctrl + Shift + P and type in **“Preferences: Open Settings (JSON)” and press Enter. This will open the settings.json of your editor**. Add the following code to the JSON file, adjust the respective path to your setup and save the file.
[Settings File Locations](https://vscode.readthedocs.io/en/latest/getstarted/settings/)
Depending on your platform, the user settings file is located here:

Windows %APPDATA%\Code\User\settings.json
Mac $HOME/Library/Application Support/Code/User/settings.json
Linux $HOME/.config/Code/User/settings.json
The workspace setting file is located under the .vscode folder in your project.

Под виндой не находит R, ищем решение дальше
- [Setting Up Visual Studio code to work with R - “win32 can't use R”](https://stackoverflow.com/questions/65823681/setting-up-visual-studio-code-to-work-with-r-win32-cant-use-r)

```
Extensions > R
In the settings for "R", scroll down to R > Rpath: Windows
```
- Настраиваем контроль длины строки кода (lintr), кладем в корневую директорию проекта. [Here](https://renkun.me/2019/12/11/writing-r-in-vscode-a-fresh-start/). 
You may take a look at https://github.com/jimhester/lintr#project-configuration Briefly, you could create a `~/.lintr` file with the following content:
`linters: with_defaults(line_length_linter(120))`
Remember to leave a new line at the bottom of the file.
- [REditorSupport/vscode-R](https://github.com/REditorSupport/vscode-R/releases/tag/v2.2.0)
- [Debugging R in VSCode](https://renkun.me/2020/09/13/debugging-r-in-vscode/)

- [GitHub and Visual Studio Code](https://vscode.github.com/)
- [Visual Studio Code Docs](https://code.visualstudio.com/docs)
- [REMOTE PAIR PROGRAMMING IN R USING VISUAL STUDIO CODE AND LIVE SHARE](https://ivelasq.rbind.io/blog/vscode-live-share/)
- [REditorSupport/vscode-R v2.3.0](https://github.com/REditorSupport/vscode-R/releases/tag/v2.3.0)

## Настройка под RMarkdown
- [R Markdown Notebook in VS code](https://yingqijing.medium.com/r-markdown-notebook-in-vs-code-3adb5a61417a)

## Vscode & AI
- [Настройка MiniMax для работы в VScode](https://platform.minimax.io/docs/token-plan/claude-code)
- [We Tested MiniMax M2.7 Against Claude Opus 4.6](https://blog.kilo.ai/p/we-tested-minimax-m27-against-claude)
# Positron
- COOL! [Fun with Positron](https://www.andrewheiss.com/blog/2024/07/08/fun-with-positron/)
Combine the best of RStudio and Visual Studio Code in Posit’s new Positron IDE
- [Positron](https://github.com/posit-dev/positron), a next-generation data science IDE
- [R code formatting #5534 {Closed}](https://github.com/posit-dev/positron/issues/5534)

## Data Connections (DuckDB) — экспериментальный превью (2026.07+)
- Включить: Settings (Ctrl+,) → поиск "Data Connections" → **Data Connections: Enabled**, либо в `settings.json`: `"dataConnections.enabled": true`
- Перезагрузить окно: Ctrl+Shift+P → **Developer: Reload Window**
- В сайдбаре появится панель **Data Connections** → Add Connection (+) → **DuckDB** → указать `.duckdb` файл (абсолютный / относительный к воркспейсу / `~/`) → опционально **Read Only** → имя → Save
- Двойной клик по таблице/вью — открыть в Data Explorer; меню «···» → **Connect With** — код подключения Python/R
- Для Connect With нужен пакет `duckdb` в активном окружении: `uv add duckdb` (или `pip install duckdb`)
- Пока только read-only, свой SQL выполнять нельзя
- [Data Connections discussion #14571](https://github.com/posit-dev/positron/discussions/14571)

## Настройка debug в Positron
Positron already includes the **Python Debugger** extension, but you still need `debugpy` installed in the *same Python environment* that Quarto uses to run your `.qmd`.[^1]

### 1) Install `debugpy` into Quarto’s Python

1) In Positron, select the Python interpreter you use for Quarto/Jupyter (Status bar → interpreter picker).[^1]
2) Open a terminal in Positron (it should activate that interpreter), then run:
```bash
python -m pip install --upgrade debugpy
```

This is the standard installation method for `debugpy`.[^1]

Notes:

- If you use Conda/Mamba, you can also install via conda-forge/anaconda channels, but `pip` is fine for most setups.[^2][^1]
- The key requirement is that the environment that executes Quarto’s Python chunks can `import debugpy`.[^1]


### 2) Add a debug “server” cell in your `.qmd`

Put this in an early Python chunk and execute it once per fresh kernel/session:

```python
import debugpy
debugpy.listen(5678)
debugpy.wait_for_client()  # pause until Positron attaches
```

This pattern (listen + wait + then attach from the IDE) is how Quarto+Jupyter workflows typically get a reliable debugger connection.[^3][^1]

When you want to stop later, you can insert:

```python
debugpy.breakpoint()
```

Calling `debugpy.breakpoint()` is a supported way to trigger a breakpoint from code.[^1]

### 3) Configure “Remote Attach” in Positron (`launch.json`)

Create `.vscode/launch.json` in your project folder with an attach config like:

```json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "Python Debugger: Remote Attach (Quarto)",
      "type": "debugpy",
      "request": "attach",
      "connect": { "host": "localhost", "port": 5678 },
      "pathMappings": [
        { "localRoot": "${workspaceFolder}", "remoteRoot": "." }
      ]
    }
  ]
}
```

VS Code-style debug configurations live in `launch.json`, and `type: "debugpy"` + `request: "attach"` is the standard attach mechanism.[^3][^1]

Then go to **Run and Debug** → pick your config → Start; your `.qmd` will resume past `wait_for_client()`.[^3]

### 4) Common gotchas (Quarto + kernels)

- If it “hangs”, it’s usually paused at `debugpy.wait_for_client()`—attach once, then remove/disable that line when you’re done.[^1]
- If you get `ModuleNotFoundError: debugpy`, you installed into a different interpreter than the one Quarto is using; re-select the interpreter and reinstall there.[^1]

## extensions
- Расширение [pastum](https://marketplace.visualstudio.com/items?itemName=atsyplenkov.pastum). Pastum: paste as ... dataframe
	- [Сайт разработчика](https://pastum.anatolii.nz/). This VS Code extension allows you to quickly transform any text table from your clipboard into a dataframe object in your favorite language — R , Python , Julia  or JavaScript
	- [HTML Table to DataFrame Tool](https://web-apps.thecoatlessprofessor.com/data/html-table-to-dataframe-tool.html)
- [Visual Studio Code - is there a Compare feature like that plugin for Notepad ++?](https://stackoverflow.com/questions/30139597/visual-studio-code-is-there-a-compare-feature-like-that-plugin-for-notepad)
- COOL! [Quarto Wizard](https://github.com/mcanouil/quarto-wizard) is a Visual Studio Code extension that assists you in managing Quarto projects.
- [Use agent mode in VS Code](https://code.visualstudio.com/docs/copilot/chat/chat-agent-mode)
- Это оказалось для мака! [How to install the Work with Apps Visual Studio Code extension](https://help.openai.com/en/articles/10128592-how-to-install-the-work-with-apps-visual-studio-code-extension)


# Zed
- [Configuring Zed](https://zed.dev/docs/configuring-zed). К вопросу о `soft_wrap`

## 20.09.2021
- Проблема с юникодными строками в Windows. Возможно, надо задавать явно параметр `encoding` в `source` в `setting.json`
```
// R path for Linux
"r.rterm.linux": "/mnt/Storage/home/xx/miniconda3/envs/tools/bin/radian“,

// R command line options (i.e: --vanilla)
"r.rterm.option": [--no-save --no-restore],

// An optional encoding to pass to R when executing the file, i.e. 'source(FILE, encoding=ENCODING)'
"r.source.encoding": "UTF-8",
```
Для поиска по настройкам жмем `Ctrl+Shift+P`.

## 19.10.2021
- [How not to be lost with VSCode when coming from RStudio?](https://statnmap.com/2021-10-09-how-not-to-be-lost-with-vscode-when-coming-from-rstudio/)

## 13.09.2021
- Получил такое сообщение при запуске VScode: "The R language server extension has been integrated into vscode-R. You need to disable or uninstall REditorSupport.r-lsp and reload window to use the new version.". Видимо, надо отключить [https://github.com/REditorSupport/vscode-r-lsp](R LSP Client for Visual Studio Code)

# JetBrains DataSpell
- Настройка окружения для R. [Setup your environment](https://www.jetbrains.com/help/dataspell/setup-r-environment.html).
Сначала надо поставить плагин для R. [Manage plugins](https://www.jetbrains.com/help/dataspell/managing-plugins.html)
- [R plugin support](https://www.jetbrains.com/help/dataspell/r-plugin-support.html)

# IDE LLM Agents
- [Dirac] для работы с Deepseek
- [DeepSeek V4 for Copilot Chat](https://marketplace.visualstudio.com/items?itemName=Vizards.deepseek-v4-for-copilot)
- Positron
	- [Add DeepSeek authentication provider {13898}](https://github.com/posit-dev/positron/pull/13898)
	- [# Assistant: support DeepSeek as a provider {13652}](https://github.com/posit-dev/positron/issues/13652)
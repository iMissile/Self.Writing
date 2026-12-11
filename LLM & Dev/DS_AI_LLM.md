# 11.12.2026
## Nano Banana 3: promptable visual perception
- [Promptable Visual Perception with Nano Banana 3](https://aistudio.google.com/learn/visual-perception-with-nano-banana-3) (Google DeepMind, AI Studio Learn) — image-generation модель `gemini-nano-banana-3` сама выдаёт 2D-сегментацию (semantic / instance / referring), метрическую глубину и нормали поверхностей как пиксельно выровненные RGB-карты; из них детерминированно декодируются маски, depth и normals. Управление естественным языком, без отдельных специализированных декодеров.
- Как работает: в промпте задаётся RGB-контракт (цвета на чёрном для масок, RGB→метрика для глубины, XYZ→RGB для нормалей), вызов с `mime_type="image/png"` (lossless обязательно), затем постобработка. API: Gemini Interactions API, `response_format` с `image_size` 1K/2K, `thinking_level` minimal/medium/high.
- Промпт меняет трактовку 3D-геометрии: убрать объект из-под переднего плана, нормали зеркала как плоскости vs. отражённой сцены, глубина «через стекло» vs. до стекла, картина как плоскость vs. нарисованная сцена.
- Заявлено zero-shot SOTA на части бенчмарков: сегментация (DIS-VD, RefCOCOg, Cityscapes, PBench, SA-Co/Gold), нормали (MPI Sintel), глубина почти везде уступает специалистам (Depth Pro 2, UniDepth, MoGe-3). Метрическая глубина без выравнивания заметно слабее (например, KITTI, NYUv2) — оценки вендора, не проверял.
- Ограничения по самой статье: дрейф от цветовой легенды и остатки текстуры, «летающие пиксели» на силуэтах, медленнее и дороже специалистов — годится для офлайн-разметки, creative/3D-пайплайнов и long-tail запросов, не для real-time.
- Связка для аудита/разметки: одна модель вместо набора vision-моделей; но для доказательной базы (аудитор) нужна проверка на своих данных, а не ссылка на бенчмарк.
- Ссылки из статьи: Vision Banana (arXiv:2604.20329), Python Cookbook «Promptable Visual Perception», Visual Perception Studio в AI Studio.

# 06.12.2026
## Dyad
- [Dyad](https://www.dyad.sh/) — локальный open-source AI app builder (десктоп): Lovable / v0 / Bolt / Replit, но на своей машине. Свои ключи и модели (OpenAI, Anthropic, Google, Ollama, LM Studio), код свой (Next.js), Supabase или Neon, деплой в GitHub и Vercel, MCP. Без регистрации; Pro/Max — кредиты. Репозиторий: [dyad-sh/dyad](https://github.com/dyad-sh/dyad) (Apache 2.0 вне `src/pro`; `src/pro` — Functional Source License). Windows, macOS, Linux. Автор Will Chen.

# 03.12.2026
## Skills
- [AI Skills for Real Engineers](https://www.aihero.dev/skills) — набор agent skills Matt Pocock (aihero.dev): идея→ship (`/grill-me`, `/to-prd`, `/to-issues`, `/tdd`, `/triage` и др.), установка `npx skills@latest add mattpocock/skills` или плагин Claude Code `mattpocock-skills`. Исходники: [mattpocock/skills](https://github.com/mattpocock/skills). Локальный гайд по установке тройки grill: `useful_rules/grill-with-docs_Codex_OpenCode_Antigravity.md`.

# 30.11.2026
## ChatGPT / Codex — custom agents (subagents)
- [Subagents / App custom agents](https://learn.chatgpt.com/docs/agent-configuration/subagents?surface=app#app-custom-agents)

## ChatGPT Desktop: отключение автозапуска в Windows

[disable-chatgpt-autostart.ps1](ChatGPT_tweaks/disable-chatgpt-autostart.ps1) отключает для текущего пользователя StartupTask Store-приложения `OpenAI.Codex`: ищет его записи в `HKCU` и устанавливает `State = 0` и `LastDisabledTime`. Права администратора не нужны. После этого ChatGPT можно запускать вручную после подключения VPN. После обновления или переустановки приложения настройку стоит проверить повторно.

Из корня репозитория выполнить в PowerShell:

```powershell
& '.\LLM & Dev\ChatGPT_tweaks\disable-chatgpt-autostart.ps1'
```

Это отключение автозапуска, а не исправление самого VPN или падения приложения. Скрипт распространяется по [лицензии MIT](ChatGPT_tweaks/LICENSE.astrill-chatgpt-fix); автор Theudos Gao, [исходный проект astrill-chatgpt-fix](https://github.com/mondalafighting/astrill-chatgpt-fix/blob/main/disable-chatgpt-autostart.ps1).

# 08.11.2026
## GitHub: public clone vs private `Repository not found`
На машине без сохранённого PAT:
- `git clone https://github.com/i-shutov/flowbridge.git` и `whereisit-ai` — ок (public)
- `git clone https://github.com/i-shutov/wolfram-server.git` → `remote: Repository not found` (private / нет доступа; GitHub так маскирует отказ)

Публичные репо клонируются без логина. Для private нужен PAT той учётки, у которой есть доступ (password = `ghp_...`, не пароль сайта). См. `LLM & Dev/git.md` → «GitHub: HTTPS + PAT на Windows».

Установка GitHub CLI, если нет `gh`:
```powershell
winget install --id GitHub.cli
```
Новый PowerShell → `gh --version` → `gh auth login` (или paste PAT). Chocolatey: `choco install gh`.

PAT, свеченный в чат, сразу отозвать и выпустить новый.

## GitLab MCP в OpenCode Desktop V2 на Windows

GitLab Duo в списке провайдеров подключает модели, а для доступа к проектам, issues и merge requests используется отдельный GitLab MCP-сервер. Проверено в OpenCode Desktop 2.0.26: после настройки подключение заработало.

1. В **Settings → Extensions → MCPs** показаны настроенные серверы; надпись **Manage in opencode.json** означает, что сервер добавляется через файл конфигурации.
2. Открыть или создать в Блокноте `%USERPROFILE%\.config\opencode\opencode.json`. Для нового файла вставить:

   ```json
   {
     "$schema": "https://opencode.ai/config.json",
     "mcp": {
       "servers": {
         "gitlab": {
           "type": "remote",
           "url": "https://gitlab.com/api/v4/mcp"
         }
       }
     }
   }
   ```

   При сохранении в Блокноте выбрать тип **Все файлы**, чтобы не получить расширение `.txt`. Если конфигурация уже существует, добавить сервер в `mcp.servers`, сохранив остальные настройки; не перезаписывать файл целиком. Для GitLab Self-Managed заменить `gitlab.com` на адрес своего сервера.
3. Перезапустить OpenCode Desktop, открыть **Settings → Extensions → MCPs**, выбрать `gitlab` и авторизоваться в браузере через OAuth. Токен в конфигурационный файл записывать не нужно.
4. После подключения можно, например, попросить OpenCode показать открытые merge requests проекта. Доступ ограничен правами пользователя GitLab. MCP должен быть разрешён для группы на GitLab.com или для инстанса Self-Managed.

Источники: [OpenCode V2: MCP servers](https://opencode.ai/v2/docs/mcp-servers), [GitLab MCP server](https://docs.gitlab.com/user/model_context_protocol/mcp_server/).

## GitLab plugin for OpenAI (ChatGPT / Codex)
Источник: [GitLab plugin for OpenAI](https://docs.gitlab.com/integration/openai/)
- Tier: Free, Premium, Ultimate
- Offering: GitLab.com, GitLab Self-Managed
- Status: **Beta**

Плагин связывает GitLab с ChatGPT и Codex: из чата можно смотреть project / file / merge request / issue / pipeline и запрашивать разрешённые действия. Доступ только к тем проектам и группам, к которым есть доступ у подключённого пользователя GitLab (OAuth от его имени).

### Related topics (с той же страницы docs)
- [Connecting GitLab to ChatGPT and Codex](https://help.openai.com/en/articles/20001486-connecting-gitlab-to-chatgpt-and-codex) — обзор, что читает/пишет плагин, setup для GitLab.com
- [Setting up the GitLab Self-Managed app template](https://help.openai.com/en/articles/20001487-setting-up-the-gitlab-self-managed-app-template-for-chatgpt-and-codex) — workspace admin публикует app из шаблона; OAuth scopes: `api`, `write_repository`, `openid`
- [Review GitLab merge requests with Codex](https://learn.chatgpt.com/docs/third-party/gitlab) — code review в MR через `@codex review` (beta, Codex cloud)

### GitLab.com — подключение
1. ChatGPT → Plugin directory → GitLab → Install Plugin → Connect
2. Авторизовать ChatGPT в GitLab
3. Дальше в ChatGPT / Codex запрашивать инспекцию или действие

### Self-Managed / Dedicated
Сначала admin workspace публикует app из Self-Managed template (hostname + OAuth Application ID/Secret). Потом члены workspace ставят плагин и коннектятся к этому app. Availability / actions / approvals — в настройках workspace (Configure actions, Configure approvals; в Enterprise/Edu ещё Role access).

Старый GitLab Issues app с индивидуальным sync больше не доступен — нужен текущий GitLab plugin (данные по API под prompt).

# 07.11.2026
## Grok Bot — local-exec root
Ошибка `Path is outside the allowed local-exec root`: `Read` / `CopyToBox` / `CopyFromBox` только внутри `C:\Users\…`; `Shell` этим не ограничен. Allow / Always allow не расширяет корень. Junction на другой диск не помогает.

Staff (Cursor forum):
- https://forum.cursor.com/t/grok-bot-copytobox-read-refuse-d-paths-outside-the-allowed-local-exec-root-while-shell-works/176555
- https://forum.cursor.com/t/copyfrombox-and-read-refuse-paths-outside-user-profile-after-0-57-1-outside-the-allowed-local-exec-root/172349

Обход: для путей вне профиля сразу Shell (`Get-Content`, `Copy-Item`); для бокса — сначала в профиль, потом CopyToBox. Отказ Read ≠ запрет Shell.

# 08.10.2026
## Claude Code — учёт расхода (ccusage)
Ставить ничего не нужно, утилита запускается напрямую из npm. Нужен только Node.js; если `node -v` ничего не выводит, установите его с [nodejs.org](https://nodejs.org). Запускать на том компьютере, где вы работаете в Claude Code:

```bash
npx ccusage@latest            # разбивка по дням
npx ccusage@latest monthly    # итог по месяцам
npx ccusage@latest session    # по отдельным сессиям
npx ccusage@latest blocks     # по 5-часовым окнам лимита
```

Можно добавить `--breakdown`, тогда появится разбивка по моделям (Opus/Sonnet/Fable).

Исходники лежат на GitHub: [ryoppippi/ccusage](https://github.com/ryoppippi/ccusage). Это сторонний открытый проект, не от Anthropic.

Утилита читает локальные логи Claude Code (`~/.claude/projects`), поэтому учитывает только работу в терминале или IDE на этой машине. Чат в claude.ai и облачные сессии в эти логи не попадают.

Пришлите вывод `monthly --breakdown`, и я посчитаю, что выгоднее для вас.

# 23.09.2026
## Jev
- [Introducing System One Models & Jev](https://typesafe.ai/blog/introducing-system-one-models-and-jev)
- [Jev Explained: Typesafe AI's Non-Autoregressive System-1 Model](https://www.mindstudio.ai/blog/jev-system-one-model-launch)
- [Building a Harness with Jev](https://www.langchain.com/blog/building-a-harness-with-jev)
- [12 Jev Use Cases Tested: Where This Decision-Only AI Actually Fits](https://www.mindstudio.ai/blog/jev-use-cases-automation)
- [Тест Jev в качестве реранкера против LLM на классификации товаров по справочнику из 78 тысяч кодов](https://habr.com/ru/articles/1084672/)
- [Jev: как устроен его API решений и что на нём уже строят](https://habr.com/ru/articles/1084030/)
## Dev
- [Migrating the GitHub Copilot runtime to Rust, using Copilot](https://github.blog/ai-and-ml/generative-ai/migrating-the-github-copilot-runtime-to-rust-using-copilot/)
# 10.09.2026
## AI
- [Как Claude запоминает ваш проект](https://code.claude.com/docs/ru/memory)
- [AI Newsletter: You probably don’t want to fine-tune](https://opensource.posit.co/blog/2026-09-04_ai-newsletter/). You’re usually better off doing plain old prompt engineering
# 26.08.2026
## AI
- [DeepSeek Harness developer preview](https://deepseek.com/harness/en/)
- [The AI-Native SDLC playbook](https://claude.com/blog/the-ai-native-sdlc-playbook). How to transform your software development lifecycle with AI—stage by stage.
- [A deep dive into Grok Bot](https://flaviocopes.com/grok-bot/) by [Flavio Copes](https://flaviocopes.com/about/), Aug 22, 2026
- [LLM Wiki Карпатого: ИИ-агент, который сам ведёт вашу базу знаний](https://aibot.direct/blog/karpathy-llm-wiki)
- COOL! [Harness Engineering for Self-Improvement](https://lilianweng.github.io/posts/2026-07-04-harness/)
- [Harness engineering: leveraging Codex in an agent-first world](https://openai.com/index/harness-engineering/) By Ryan Lopopolo, Member of the Technical Staff
- [Harness engineering for coding agent users](https://martinfowler.com/articles/harness-engineering.html)
# 26.01.2026
## LLM
- [Внутри vLLM: Анатомия системы инференса LLM с высокой пропускной способностью](https://habr.com/ru/articles/957748/)
- [Что такое vLLM и зачем он нужен: серверный движок для инференса LLM](https://serverflow.ru/blog/stati/chto-takoe-vllm-i-zachem-on-nuzhen-servernyy-dvizhok-dlya-inferensa-llm/)
# 24.11.2025
## LLM
- [Тревога в мире LLM](https://telegra.ph/Trevoga-v-mire-LLM-11-10)
- COOL! [Defeating Nondeterminism in LLM Inference](https://thinkingmachines.ai/blog/defeating-nondeterminism-in-llm-inference/)
- COOL! [On-Policy Distillation](https://thinkingmachines.ai/blog/on-policy-distillation/).
- [TOON](https://toonformat.dev/) Token-Oriented Object Notation
A compact, human-readable encoding of the JSON data model for LLM prompts.
- [Tokenization Experiment: Format Comparison](https://www.curiouslychase.com/playground/format-tokenization-exploration?mode=preset&size=small-simple&structure=uniform-flat)

# 23.10.2025
- [Cursor bug](https://forum.cursor.com/t/cursor-agent-mode-when-running-terminal-commands-often-hangs-up-the-terminal-requiring-a-click-to-pop-it-out-in-order-to-continue-commands/59969). Cursor agent mode - when running terminal commands often hangs up the terminal, requiring a click to pop it out in order to continue commands

# 07.10.2025
- [Giga-Embeddings](https://huggingface.co/ai-sage/Giga-Embeddings-instruct) топит всех на ruMTEB (http://mteb-leaderboard.hf.space/?benchmark_name=MTEB%28rus%2C+v1%29) с результатом 74.1 и при этом не жертвует качеством при работе с английским. Заточена под RAG-системы — даёт точный семантический поиск и не галлюцинирует. Это делает её идеальной для FAQ ботов и поиска по документации, но и для других задач, вроде дедупликации и кластеризации, она тоже подходит. А открытая лицензия и 3B параметров позволяют быстро интегрировать модель в прод.

# 30.09.2025
## LLM
- COOL! [LLM Context Management: How to Improve Performance and Lower Costs](https://eval.16x.engineer/blog/llm-context-management-guide)

# 23.09.2025
- [LLM.int8(): 8-bit Matrix Multiplication for Transformers at Scale](https://arxiv.org/pdf/2208.07339)
- [Quantization Deep Dive, или Введение в современную квантизацию](https://habr.com/ru/companies/yandex/articles/800945/)


# 18.09.2025
## LLM
- [How to Install LM Studio - A Graphical Application for Running Large Language Models (LLMs)](https://docs.vultr.com/how-to-install-lm-studio-a-graphical-application-for-running-large-language-models-llms)
- [How I Install LM Studio 0.3.2 on Ubuntu Studio 24.04 Linux](https://dimensionquest.net/2024/09/how-i-install-lm-studio-0.3.2-on-ubuntu-studio-24.04-linux/)
- [masgari/ollama-cli](https://github.com/masgari/ollama-cli. A simple CLI tool for interacting with multiple remote Ollama servers, no Ollama installation required)

## Claude
- [Claude Code Model Configuration](https://support.claude.com/en/articles/11940350-claude-code-model-configuration)
- [Claude API Pricing Calculator](https://invertedstone.com/calculators/claude-pricing)
- [Models & pricing. Choosing the right model](https://docs.claude.com/en/docs/about-claude/models/choosing-a-model)
- [Models overivew](https://docs.claude.com/en/docs/about-claude/models/overview)
- [Claude desktop app silently downloads a 13 GB file on every launch — and you can't stop it](https://www.reddit.com/r/ClaudeAI/comments/1rlc71n/claude_desktop_app_silently_downloads_a_13_gb/). It's a sandbox
- [Работаем с Claude Code на десктопе из России](https://habr.com/ru/companies/ruvds/articles/1020062/)
- [Почему я ухожу из Timeweb Cloud: 46 часов простоя в Амстердаме за два месяца — по данным самого хостера](https://habr.com/ru/articles/1053872/)
- Проверяем доступность Claude с VPS
```
  # Проверка доступа в интернет с сервера
  curl -I https://claude.ai
  curl -I https://google.com
  # Проверка DNS
  nslookup claude.ai
  nslookup google.com
```

## Grok
- [Models and Pricing](https://docs.x.ai/docs/models)

# 17.09.2025
## Antropic API
- Временный USA WireGuard VPN. [Create Free VPN WireGuard USA 6](https://www.vpnjantit.com/create-free-account)
- [How to get your Anthropic API key (3 steps)](https://www.merge.dev/blog/anthropic-api-key)
	Step 1: Create an account. 
	Sign up for an account [here](https://console.anthropic.com/login). Нынче это [Platform console](https://platform.claude.com/dashboard)
	Step 2: Generate an API Key 
	After creating an account, click your Profile in the top right corner and select API Keys

- [How to get your Claude API key: A step-by-step guide](https://pickaxe.co/post/how-to-get-your-claude-api-key-a-step-by-step-guide)

# 15.09.2025
## LLM
- [Structured data extraction from unstructured content using LLM schemas](https://simonw.substack.com/p/structured-data-extraction-from-unstructured)
- [От слов к векторам: как эмбеддинги помогают моделям понимать нас - Блоги Epsilon Metrics] https://blogs.epsilonmetrics.ru/kak-embeddingi-pomogayut-llm-ponyat-nas/)
- [The lethal trifecta for AI agents: private data, untrusted content, and external communication](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/)

# 10.09.2025
## Vector database
- COOL [An Introduction to Vector Databases](https://qdrant.tech/articles/what-is-a-vector-database/). С диаграммами и схемами.
- Qdrant bulk upload
	- [Bulk Upload Vectors to a Qdrant Collection](https://qdrant.tech/documentation/database-tutorials/bulk-upload/)
	- [Uploading a large dataset to Qdrant - Data Loader slowing down](https://community.n8n.io/t/uploading-a-large-dataset-to-qdrant-data-loader-slowing-down/166481/2)

# 08.09.2025
## LLM
- [What makes Claude Code so damn good (and how to recreate that magic in your agent)!?](https://minusx.ai/blog/decoding-claude-code/)


# 11.08.2025
## R & LLM
- [Deep Dive into ellmer: Part 1](https://www.howardbaik.com/posts/deep-dive-into-ellmer-part1/)
I parsed through the source code of ellmer so you don’t have to


# 23.06.2025
## Визуализация нейронных сеток
- COOL! [netron](https://github.com/lutzroeder/netron): Visualizer for neural network, deep learning and machine learning models
- Keras
	- [Keras Visualizer](https://github.com/mahyar-amiri/keras-visualizer)
	- [Model plotting utilities](https://keras.io/api/utils/model_plotting_utils/)
- [torchview](https://github.com/mert-kurttutan/torchview): visualize pytorch models
Для пайторча - torchviz и torchviz2, но они рисуют излишне детализированное представление (ок для дебага, не ок для презентации)

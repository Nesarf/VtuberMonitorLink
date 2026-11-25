# Vtuber's Monitor Link — 设计草案 v0.1

> 目标：把现有「本机私有脚本」升级为可分发的产品。
> 交付形态：**本地网页（localhost UI）**，`.exe` 发布到 GitHub。
> 核心诉求（sensei 原话）：让用户自定义**用哪个浏览器**、**爬哪些网站**、**是否登录已有账号（按站点标为必需/可选）**。

---

## 1. 总体架构

```
 VtuberMonitorLink.exe （启动器）
        │
        ├─ 起本地服务  http://127.0.0.1:<port>
        ├─ 自动打开默认浏览器到该地址
        │
        └─ 后端（Node）
             ├─ Web UI       配置 + 报告查看
             ├─ 抓取层        Playwright（浏览器内核可换）
             ├─ 分析层        直连 LLM API（兼容 OpenAI 格式）
             ├─ 调度层        手动 / 定时（周更 / 14 天）
             └─ 存储          config.json / reports\ / feeds\
```

**为什么是本地网页而不是 GUI 对话框**：配置项多（浏览器路径、十几条来源、每站登录要求、LLM 参数），网页表单最合适；且报告本身是 Markdown，网页里看最舒服。

---

## 2. 三个「用户可配置」的落点

### 2.1 浏览器（可换）

| 模式 | 说明 |
|---|---|
| `bundled` | 随包分发的 Chromium（Playwright 自带），开箱即用 |
| `system` | 用系统已装的 **Chrome / Edge / Opera / Brave / Vivaldi**，自动探测安装路径供选择 |
| `custom` | 用户手填可执行文件路径 |

规则：`bundled` 用于纯渲染；**要复用登录态时优先 `system`**（读用户自己浏览器的 profile）。

### 2.2 网站（来源适配器，可勾选）

每条来源是一个声明式适配器：

```yaml
- id: reddit-VirtualYoutubers
  name: Reddit r/VirtualYoutubers
  category: community          # news | community | wiki | live | resource
  fetch: rss                   # rss | mediawiki-api | browser | search-only
  url: https://www.reddit.com/r/VirtualYoutubers/.rss
  login: none                  # none | optional | required
  rate_limit: { gap_seconds: 35, retries: 1 }   # 实测：主动间隔比连击重试有效
  default_enabled: true
```

**内置适配器（全部来自现有实战验证）**

| 分类 | 来源 | 抓取方式 | 登录 |
|---|---|---|---|
| 社区 | Reddit：r/VirtualYoutubers、r/Hololive、r/Nijisanji、r/VShojo | `rss` | none |
| 百科 | Fandom「Virtual YouTuber Wiki」 | `mediawiki-api`（recentchanges）| none |
| 百科 | 萌娘百科（hololive / 虚拟UP主 等条目）| `browser`（`web_fetch` 会被 Cloudflare 403）| none |
| 直播 | Twitch「vtuber」标签目录 | `browser` | **optional**（登录后有「正在关注」）|
| 社交 | X / Twitter（官方与爆料账号）| `browser` | **required**（否则只有登录墙）|
| 视频 | YouTube（官方频道公告） | `search-only` / `browser` | optional |
| 新闻 | ANN / KAI-YOU / 4Gamers / KAORI Nusantara / MoguraVR / 電撃オンライン | `browser` | none |
| 官方 | ANYCOLOR / hololive / Brave group / VSPO / Cover 官方 NEWS | `browser`（纯 HTTP 只返回 JS 骨架）| none |
| 资源 | Fanbox / Ci-en / BOOTH / DLsite | `search-only` | optional |

### 2.3 登录（按站点标注）

- `none`：公开数据，不涉及登录。
- `optional`：登录更全（Twitch 关注列表、YouTube 订阅）。
- `required`：**不登录拿不到**（X 推文正文）→ UI 上标红，并在「开始运行」前做**前置检查**，未满足则明确告知哪几条来源会被跳过。

**登录方式（UI 内引导）**：
1. 用系统浏览器打开目标站 → 用户自己登录；
2. 工具读取该浏览器的 profile（`--persist` 式）；
3. **绝不打包、绝不上传任何 cookie**；配置里只存「浏览器路径 + profile 目录」。

> 已知约束（实战踩过）：浏览器**开着**时 profile 被锁，无法复用登录态 → UI 需提示「跑批前请关闭浏览器」，或改用 CDP 连接已开实例。

---

## 3. LLM 分析层

- 配置项：`provider` / `base_url` / `api_key` / `model` / `reasoning_effort`
- 兼容 OpenAI 格式（DeepSeek、OpenAI、本地 vLLM/Ollama 皆可）
- key 本地保存（建议做基础混淆 + UI 提示风险）
- **前置检查**：跑之前先做一次极小的连通性/余额探测（现有脚本踩过 `QUOTA: Insufficient Balance` 导致 28 秒即失败的坑）

---

## 4. 输出与查看

- 每次运行落 `reports\<YYYY-MM-DD>.md`（+ 可选 HTML）
- Web UI 内：历史列表 + 渲染查看 + 搜索
- 保留两级节奏：**常规扫描**（默认周更）与**通贩/付费内容扫描**（默认 14 天）

---

## 5. 打包与分发

| 方案 | 产物 | 优劣 |
|---|---|---|
| **A. 便携文件夹**（推荐） | `VtuberMonitorLink\`（launcher.exe + app + node + playwright browsers）→ zip 发 Releases | 最稳、离线可用；体积 ~200–400 MB |
| B. 单文件 exe + 首次运行下载内核 | 一个 `.exe` | 体积小；但首启需联网、易受代理/墙影响 |
| C. 单文件 exe（纯 Node，无浏览器） | 只支持 `rss`/`mediawiki-api`/`search-only` 类来源 | 最小、最通用；但丢掉 SPA/登录类来源 |

**倾向 A + 可选 B**：默认给便携包（开箱即用），另提供一个「只含 Node、首次运行自动装浏览器」的轻量 exe。

---

## 6. 与现有资产的关系

- 现有 `daily-sweep.ps1` 的**预抓取逻辑、重试/间隔策略、提示词**可直接迁移为适配器 + 分析模板；
- `tools\browser-fetch\browser-fetch.js`（含 v3 的看门狗/退出修复）→ 迁成抓取层的一个 executor；
- `SOURCES.md` → 适配器清单的初始数据；
- 所有本机硬编码路径（工作区根、`dsh.cmd`、Opera 安装路径）→ 全部改为配置文件项；
- **不再依赖 DSH headless**：分析层改为直连 LLM API。

---

## 7. 已定决策（2026-09-11，sensei 拍板）

| 问题 | 决定 |
|---|---|
| **UI 语言** | **中英双语**（i18n，默认跟随系统语言）|
| **第一版范围** | **监测 + 报告**（通知推送 / 导出 PDF / 多期对比 → 留到后续版本）|
| **前端技术栈** | **React + Vite** |
| **定时方式** | **内置调度器**（不依赖 Windows 计划任务，天然跨平台）|
| **后端** | Node（与 Playwright 同栈）+ 本机 HTTP 服务（仅监听 127.0.0.1）|

### 由此确定的目录结构

```
VtuberMonitorLink/
├─ package.json          根：workspaces + 启动脚本
├─ README.md             中英双语说明
├─ DESIGN.md             本设计文档
├─ .gitignore
├─ server/               Node 后端
│  ├─ src/index.js       本机 HTTP 服务 + REST API
│  ├─ src/config.js      配置读写（config.json）
│  ├─ src/sources.js     来源适配器（内置清单 + 用户自定义）
│  ├─ src/fetchers/      rss / mediawiki / browser / search
│  ├─ src/analyze.js     LLM 分析（直连 API）
│  ├─ src/scheduler.js   内置调度器
│  └─ src/reports.js     报告存储
└─ web/                  React + Vite 前端（中英双语）
   └─ src/pages/         浏览器 / 来源 / 登录 / LLM / 调度 / 报告
```

### 首版验收标准（Definition of Done）

1. 双击启动 → 本地网页打开 → 能改「浏览器 / 来源勾选 / 登录要求 / LLM 参数 / 调度周期」并保存；
2. 「立即运行」能跑通：抓取 → LLM 分析 → 落报告 → UI 内可读；
3. 内置调度器能按配置的周期自动跑；
4. 全程不依赖 DSH；配置里所有路径可自定义；
5. `npm run dev` 可开发调试，`npm run build` 产出可分发产物。

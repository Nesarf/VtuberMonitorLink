# 每次运行拉取哪些网站（来源清单 · 2026-09-11 校对版）

> 分两类：**A 确定性预抓取**（脚本里写死的 URL，每次运行必拉，拿不到就是 FAIL）
> 与 **B/C 智能体检索**（由 headless 智能体用 `web_search` 尽力覆盖，命中取决于搜索引擎返回）。

---

## A. 确定性预抓取 — `daily-sweep.ps1` 第 0 步，每次运行都执行

| # | 来源 | 实际 URL | 抓取方式 | 落盘 |
|---|---|---|---|---|
| 1 | Reddit r/VirtualYoutubers | `https://www.reddit.com/r/VirtualYoutubers/.rss` | Invoke-WebRequest（伪装 UA） | `reddit-VirtualYoutubers.xml` |
| 2 | Reddit r/Hololive | `https://www.reddit.com/r/Hololive/.rss` | 同上 | `reddit-Hololive.xml` |
| 3 | Reddit r/Nijisanji | `https://www.reddit.com/r/Nijisanji/.rss` | 同上 | `reddit-Nijisanji.xml` |
| 4 | Reddit r/VShojo | `https://www.reddit.com/r/VShojo/.rss` | 同上 | `reddit-VShojo.xml` |
| 5 | Fandom「Virtual YouTuber Wiki」 | `https://virtualyoutuber.fandom.com/api.php?action=query&list=recentchanges&rclimit=50&rcprop=title\|timestamp\|user\|comment&format=json` | Invoke-WebRequest（MediaWiki API） | `fandom-recentchanges.json` |
| 6 | Twitch「vtuber」标签直播目录 | `https://www.twitch.tv/directory/all/tags/vtuber` | Opera 无头渲染（browser-fetch.js，优先登录态） | `twitch-vtuber.txt` |

**为什么这 6 条必须预抓（web_fetch 拿不到）：**

| 来源 | 纯 HTTP 的问题 |
|---|---|
| Reddit | `.json` → 403 Blocked；浏览器 → Reddit 网络安防拦（"You've been blocked by network security"）；只有 `.rss` 通 |
| Fandom | `Special:RecentChanges` → Cloudflare 机器人验证页；MediaWiki API 直通 |
| Twitch | 目录页是 SPA 空壳（HTML 里无 streamer 数据、无内嵌 JSON），必须浏览器渲染 |

**Reddit 限流对策（2026-09-11 改进）**：限流按 IP（约 1 请求/30s）→ **主动拉开请求间隔**，而不是「连击+重试」：
每条 RSS 之间固定间隔 **35s**，失败最多补 1 次（再隔 35s），整段 6 分钟兜底。
实测 4/4 命中（**try 1/1/1/2**），耗时 2 分 25 秒；旧策略「3 次重试 + 25s 退避」为 try 1/2/3/3 且偶发全挂。

---

## B. 智能体检索 — headless 阶段用 `web_search`（尽力覆盖）

任务提示词点名要求的来源方向：

- **Twitter / X**（官方账号与爆料账号）
- **YouTube**（官方频道公告与社区帖）
- **Twitch**（VTuber 直播动态）
- **萌娘百科**（中文 VTuber / 事务所 / 角色条目，作背景与考据来源；见下方 API 限制）
- **Anime News Network (ANN)**
- **KAI-YOU**
- **4Gamers**
- **KAORI Nusantara**
- 并且**强制先读 A 段的预抓文件**（提示词明确写着「不要声称 Reddit/Fandom 不可达」）

> `web_search` 是**服务端**搜索：实际命中哪些站点由搜索引擎返回决定，提示词只约束方向与优先级。
> 萌娘百科自 2026-09-11 起**已纳入检索范围**；它不能被当作**唯一**来源（贴吧 / bilibili 同样不列为主要来源）。

**萌娘百科的 API 限制（2026-09-11 实测）**

| 端点 | 结果 |
|---|---|
| `https://zh.moegirl.org.cn/` | 200（524 KB，主站可直连） |
| `https://mzh.moegirl.org.cn/` | 200（移动版） |
| `https://moegirl.uk/` | 403（旧域名已封） |
| `api.php?action=query&meta=siteinfo&format=json` | 200（2828 B） |
| `api.php?action=query&list=recentchanges&…&format=json` | `action-notallowed` / "Unauthorized API call" |

→ 结论：**萌娘百科无法像 Fandom 那样用 MediaWiki API 做确定性预抓**（recentchanges 需授权），
只能由智能体经 `web_search` 覆盖。

---

## C. 通贩 / 付费内容扫描 — 每 14 天一次的第二次运行（`web_search`）

- **Pixiv FANBOX**（Fanbox）
- **Ci-en**
- **BOOTH**
- **DLsite**

关注点：资源页开闭、限时通贩、新作发布、付费内容争议、抖内相关事件。

---

## D. 校对与验收结论

### D.1 预抓取（A 段）实测记录

| 轮次 | 结果 |
|---|---|
| 2026-09-11 05:10 | 6/6 成功（Reddit try 1/2/3/3；Fandom 8958 B；Twitch 6773 B）|
| 2026-09-11 05:27 | **5/6**（Reddit VShojo 三条重试全挂 —— 限流）|
| **2026-09-11 05:36（最终验收）** | **6/6 成功**（Reddit try 1/2/3/3，含 VShojo；Fandom 8709 B；**Twitch 吃到登录态**，含「正在关注」）|
| 2026-09-11 05:30 | ⚠️ 该轮扫描 `exit=1`：`dsh: QUOTA: Insufficient Balance`（与来源无关，是 LLM 余额）|

### D.2 萌娘百科验收（2026-09-11 05:36 轮）

日报引用萌娘百科 **12 次**，且**有实质作用**：

1. `web_fetch` 对萌娘百科返回 **Cloudflare 403**；
2. 智能体**自主发现并调用** `tools\browser-fetch\browser-fetch.js`（Opera 无头渲染）**成功绕过**，取到 hololive / 虚拟UP主 条目正文；
3. 据此**更正了上一轮的一处事实错误**：天音かなた 毕业 LIVE 由「2026-12-27」改为 **2025-12-27**（与电撃オンライン双重核对）。

### D.3 智能体自主复用工具（重要行为）

验收轮日志显示，智能体不只用预抓文件，还**主动调用 `browser-fetch.js`** 渲染了
**ANYCOLOR / hololive production / Brave group / ぶいすぽっ！ / Cover 官方 NEWS 页**
（理由：`web_fetch` 对这些 JS 站点只返回骨架）。
即「来源清单 → 提示词 → 工具 → 智能体自主复用」链路已打通。

### D.4 其他结论

- 未进预抓但**已验证可用**的备选源：X/Twitter（Opera 登录态可渲染推文正文）、pixiv 主站、nico 百科、dic.pixiv.net（需人工过 Cloudflare）。
- 猫猫云代理（`127.0.0.1:10090`）为**可选加速**：对日本来源提速 2.5–6.7×，非必需。
- **耗时**：预抓取 ≈2 分 24 秒 + 智能体扫描 8 分 25 秒 ≈ **总 11 分钟**（含登录态 Twitch、萌娘百科渲染、官方页渲染与交叉核对；早期无预抓版本 12 分钟）。
- **前置条件 1**：跑批需要 LLM 配额，余额不足会 28 秒即 `exit=1`。
- **前置条件 2**：`--persist` 要求 Opera 处于**关闭**状态，否则配置目录被锁，脚本自动回退为无登录渲染。

---

## E. 依赖与硬编码（打包发布前须知）

当前脚本写死了以下**本机专属路径**，通用 `.exe` 版需抽象成配置：

| 项 | 当前值 | 性质 |
|---|---|---|
| DSH 启动器 | `D:\LetMeGo\.dsh-new\dsh.cmd`（npm 装的 `@deepseek-ai/dsh`，转调 `node_modules\@deepseek-ai\dsh\lib\bin.js`） | **强依赖**（智能体由 DSH headless 提供）。旧版记的 `%APPDATA%\DSH Desktop\host-commands\desktop\bin\dsh.cmd` 已随 DSH Desktop 卸载而消失，2026-11-25 实测该目录整棵不存在；`daily-sweep.ps1` 里的 `$dsh` 早已指向新路径 | <!-- sanitize-allow: this table's whole subject is which machine paths the pipeline hard-codes, so naming them is the content, not a leak -->
| 工作目录 | `sweep/`（相对仓库根；并入 VML 之前是一台机器上的绝对路径） | 已随并入取消硬编码 |
| Opera 可执行文件 | `C:\Users\Administrator\AppData\Local\Programs\Opera\opera.exe` | **强依赖**（渲染 SPA + 登录态） | <!-- sanitize-allow: Opera's default per-user install location, no private name in it -->
| Opera 用户配置 | `…\AppData\Roaming\Opera Software\Opera Stable` | 登录态来源 |
| 猫猫云代理 | `127.0.0.1:10090` / 控制 API `127.0.0.1:9790` | 可选 |
| PowerShell | 需 **7.x**（脚本用 PS7 语法） | **强依赖** |
| Node.js + playwright-core | `node` 在 PATH；`playwright-core` 1.63.0 | **强依赖** |

# 全球 Vtuber 情报库（Vtuber Intel Base）

> 建立者：见 `LICENSE` 的 contributors 一栏
> 建立时间：2026-09-07
> 用途：sensei 的全球 Vtuber 动向情报底子 + 持续监测入口，用于在局势动荡时第一时间向 sensei 预警，供其 Vtuber 朋友尽早应对。

---

## 一句话现状（截至 2026-09-07）

**2026 年全球 Vtuber 圈的主旋律是「收缩 / 洗牌」**：Cover（hololive 母公司）是财务面最紧张的大箱——HoloEarth 停服认列约 32 亿日元损失、FY2026 净利 -45.7%、男团 Holostars 砍半毕业、女团单点毕业（天音彼方、紫咲シオン）；ANYCOLOR（にじさんじ母公司）营收仍高增（+35.7%）但前瞻有减益隐忧；VShojo 已于 2025-07 因善款挪用丑闻倒闭；东南亚中小事务所（ASPIRA、MAHA5 ID）停运。目前是**预警级别**，尚未演变为头部女团的批量性收缩或大箱倒闭。

---

## 目录结构

| 文件 | 内容 |
| --- | --- |
| `01-history-origins.md` | Vtuber 起源与早期史（2016–2017） |
| `02-agencies.md` | 全球主要大箱档案（hololive / にじさんじ / VShojo / 774 / VSPO / Brave 等） |
| `03-global-expansion.md` | 全球扩张史（2020–2026：EN / ID / CN / 韩等） |
| `04-indies.md` | 重要个人势档案 + 真个人势/已企业化甄别 |
| `05-situation.md` | 当前全球局势快照（滚动更新） |
| `06-watchlist.md` | 监控来源清单 + 「动荡」触发定义 + 监控节奏 |
| `07-monitoring-log.md` | 逐次扫描日志（时间线，持续追加） |

---

## 监测协议（我怎么帮你盯）

**节奏**（受「会话回合」驱动，非 24/7 常驻——见下方「边界说明」）：
- **每次扫描**：检索官方公告（hololive/COVER/ANYCOLOR/VShojo）+ Reddit r/VirtualYoutubers + 主流媒体（ANN、Kai-You、4Gamers、KAORI）+ Wiki RecentChanges，重点捕捉「动荡」信号。
- **触发即升级**：命中以下任一 → 立即核验一手来源 → 追加进 `07-monitoring-log.md` 并标【高】→ 汇报 sensei。

**「动荡」触发定义（详见 `06-watchlist.md`）**：
1. 批量毕业/终止契约（同箱 48h≥2 人 或 30 天≥3 人）
2. 单一终止契约/解约（非正常毕业措辞）
3. 事务所结构变动（合并/收购/退市/事业部解散/箱整体解散）
4. 重大丑闻（法律诉讼、资金挪用、歧视骚扰等，媒体+社区+官方三者命中其二）
5. 平台政策变化（YouTube/Twitch/bilibili 对 VTuber 有实质影响）
6. 破纪录/里程碑
7. 人事健康与意外（讣告等——敏感，仅记录官方/家属口径）

---

## 给 sensei 的实操建议（可转告 Vtuber 朋友）

当前「收缩期」下，按风险从高到低：
1. **男团 / 中小箱 / 依赖事务所分成者**——风险最高，紧盯所在事务所财务与成员异动。
2. **hololive 女团 / にじさんじ 主力**——目前单点正常毕业 + 公司减益，属预警级；关注是否被纳入「瘦身」范围、分成是否收紧。
3. **个人势（真·独立）**——反而相对抗风险（不依赖事务所），但需留意平台政策与打赏/订阅变现变化。

---

## 定时自动化（每周二 23:30）

已搭建「定时自动搜集」机制，链路为：

**Windows 计划任务 → `daily-sweep.ps1` → `dsh --profile headless`（一次性智能体）→ 写入 `daily\YYYY-MM-DD.md`**

- 计划任务 `DSH-Vtuber-Daily-Sweep`：**每周二 23:30** 执行（任务名里的 Daily 是历史遗留，实际为每周）。跑 **pwsh 7**（`C:\Program Files\PowerShell\7\pwsh.exe`）<!-- sanitize-allow: PowerShell 7's standard install path, the same on every Windows box -->，条件「用户已登录时运行」，并带 `StartWhenAvailable`（错过则开机补跑）、失败重试 2 次、限时 2 小时。
- `daily-sweep.ps1`：扫描脚本。日志用 `StreamWriter + AutoFlush` 流式落盘（中途被掐断也留半截），每条运行记 `START` / `END exit=N`。
- `register-task.cmd`：计划任务注册入口。**需右键「以管理员身份运行」一次**（注册计划任务需要管理员权限，DSH 以非提权运行无法自行注册）。
- **预抓取环节**（跑智能体前先抓 web_fetch 覆盖不到的源，落 `feeds\YYYY-MM-DD\`，供智能体读取）：
  - **Reddit**：走 `.rss`（`.json` 被 403、浏览器被 Reddit 安防拦）；限流按 IP（约 1 请求/30s），策略为**每条间隔 35s 主动避让** + 失败补 1 次、整段 6 分钟兜底（实测 4/4 命中，try 1/1/1/2）
  - **Fandom**：走 MediaWiki API（`Special:RecentChanges` 被 Cloudflare 拦，API 直通）
  - **Twitch**：`browser-fetch.js` 渲染 `twitch.tv/directory/all/tags/vtuber`（SPA，必须浏览器；优先登录态）
- 产出：`daily\YYYY-MM-DD.md`（情报日报，多平台来源，区分已确认/传闻，附来源 URL）。
- 每 14 天自动追加一次：`merch\YYYY-MM-DD.md`（Fanbox / Ci-en / Booth / DLsite 等资源/抖内/通贩平台动态），由 `merch\_last-merch-sweep.txt` 记录上次扫描日期。
- 来源纪律：不限于萌娘百科/贴吧/bilibili，须覆盖 Twitter/X、Fandom、Reddit、YouTube、Twitch 及 ANN/Kai-You/4Gamers/KAORI 等新闻站。
- **实测（2026-09-11 05:10–05:18）**：预抓取 2 分 25 秒 + 智能体扫描 4 分 44 秒 ≈ **总 7 分钟**（早期无预抓的版本要 12 分钟）。预抓 6/6 成功（Reddit 四条靠重试兜住，try 1/2/3/3）；日报实际引用了 Reddit/Twitch/Fandom 内容（关键词命中 33/19/13 次），不再出现「Reddit/Fandom 不可达」声明。
- 备用代理（猫猫云）——**已获 sensei 授权：遇到必须用特定地区节点才能抓取时，可自主调用**。操作手册：
  - 内核：**mihomo（Clash.Meta）**，进程 `mihomo-windows-386`。HTTP 代理 **`http://127.0.0.1:10090`**（系统代理已指向它）。
  - 控制 API：**`http://127.0.0.1:9790`**——`GET /proxies` 列节点、`PUT /proxies/{组}` 切节点、`GET /rules` 看分流。主分流组名是「猫猫云」（URL 编码 `%E7%8C%AB%E7%8C%AB%E4%BA%91`），最终规则 `Match → 猫猫云`。
  - 切节点示例：用 HttpClient + UTF-8 StringContent `PUT /proxies/%E7%8C%AB%E7%8C%AB%E4%BA%91`，body `{"name":"<节点名>"}`（勿用 PS 5.1 的 Invoke-RestMethod，其 JSON 会按 Latin-1 解码导致中文/emoji 乱码）。
  - 节点现状（2026-09-07 全量 102 节点实测）：**未发现挂羊头节点**，日本/香港/美国/新加坡/台湾等出口均与标称一致；默认节点 `1.0x 日本 JP-13` = 东京（216.195.201.134，Eons Data Communications）。PH 节点失联。
  - 用途边界：代理只对我手动 `Invoke-WebRequest -Proxy http://127.0.0.1:10090` 抓具体页面有效；`web_search`（DeepSeek 服务端）与 dsh `web_fetch`（undici 不读代理）不走本地代理。
- 浏览器渲染工具 `tools\browser-fetch\`（Opera 无头，playwright-core 驱动）：补 `web_fetch` 不渲染 JS 的短板。用法 `node browser-fetch.js <url> [--persist] [--proxy ...] [--mode text|html] [--out ...] [--hard ms]`。v3 修复了「SPA 页面导致 node 永不退出」的 bug（补关 browser + 硬性看门狗，默认 90s）。已登录态：X / Twitch / pixiv / fandom / nico百科。已知限制：dic.pixiv.net 与 Fandom 的 `Special:` 页有 Cloudflare 机器人验证；Reddit 浏览器被网络安防拦（改走 `.rss`）。

## 边界说明（诚实声明）

- 我是**回合驱动**的：每次「唤醒」（sensei 发消息，或自动续跑回合）才执行一次扫描；我不含内部定时器。**每周二 23:30 的定时触发，由上面的 Windows 计划任务完成**（需先以管理员身份运行一次 `register-task.cmd` 完成注册）。
- 本库所有内容来自公开网络检索，重大事件请以官方一手公告为准；二手媒体（尤其 CBR 等标题党风险高）已尽量回溯一手来源。

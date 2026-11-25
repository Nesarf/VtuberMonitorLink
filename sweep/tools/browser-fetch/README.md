# browser-fetch（Opera 无头渲染）

用 Opera（Chromium 内核）无头渲染网页并输出正文，补 dsh `web_fetch` 不渲染 JS 的短板。

## 用法

```
node browser-fetch.js <url> [--persist] [--proxy http://127.0.0.1:10090] [--mode text|html] [--wait ms] [--out file] [--headed]
```

- 默认输出渲染后的 `body.innerText`；`--mode html` 输出完整 HTML；`--out` 写文件（UTF-8）。
- `--persist` 复用 Opera 真实配置（含登录态 cookie），用于需登录的站。
- `--proxy` 可走猫猫云（127.0.0.1:10090）抓特定地区内容。
- 默认 headless，`--headed` 开窗口调试。

## 登录态（--persist）可用范围

- 可用：**X（twitter/x.com）**：已登录（账号以本机保存的会话为准），可抓推文正文。
- 可用：**pixiv 主站（www.pixiv.net）**：已登录，可抓插画/标签页。
- 不可用：**dic.pixiv.net（pixiv 百科）**：Cloudflare「安全验证」墙，无头模式被拦（即使登录态也进不去）。

## 依赖

- `playwright-core`（已装 1.63.0），驱动 Opera：`C:\Users\Administrator\AppData\Local\Programs\Opera\opera.exe` <!-- sanitize-allow: Opera's default per-user install location -->
- 装依赖时 npm cache 指向 `E:\DaShaoHuo\cache\npm`（disk-guard 规则，勿写 C 盘）。 <!-- sanitize-allow: the machine's cache drive, named because the rule here is "never write C:" -->

## 已知限制

- 无 `--persist` 时是全新会话，x.com 会显示登录墙；加 `--persist` 后可用已登录状态抓正文。
- 部分站点（dic.pixiv.net、部分 wiki）有 Cloudflare 机器人验证，无头模式会被拦，属已知限制。
- 普通 JS 页面（新闻站、YouTube、umamusume.jp、pixiv 主站等）正常（实测 umamusume 新闻页渲染出 17K+ 字符正文）。

#!/usr/bin/env node
// browser-fetch.js — render a URL with Opera (headless Chromium) and dump rendered content.
//   --persist : reuse Opera's real profile (logged-in cookies: X / Twitch / pixiv / fandom ...).
//   --proxy   : route through a proxy (e.g. http://127.0.0.1:10090).
// Usage:
//   node browser-fetch.js <url> [--persist] [--proxy http://127.0.0.1:10090] [--mode text|html] [--wait ms] [--out file] [--headed] [--hard ms]
//
// v3 (2026-09-11) 修复：SPA 页面（Reddit/Twitch）会让收尾的 close() 卡住，导致 node 永不退出。
//   - 非 --persist 分支同时关闭 context 与 browser（v2 只关了 context）
//   - 收尾用 6 秒上限的 Promise.race，最后强制 process.exit(0)
//   - 新增硬性看门狗 --hard（默认 90s），无论如何到点退出

const { chromium } = require('playwright-core');
const fs = require('fs');

const OPERA = 'C:\\Users\\Administrator\\AppData\\Local\\Programs\\Opera\\opera.exe';
const OPERA_PROFILE = 'C:\\Users\\Administrator\\AppData\\Roaming\\Opera Software\\Opera Stable';
const UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36';

function parseArgv(argv) {
  const o = { url: null, proxy: null, mode: 'text', wait: 3000, out: null, headless: true, persist: false, profile: null, hardMs: 90000 };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--proxy') o.proxy = argv[++i];
    else if (a === '--mode') o.mode = argv[++i];
    else if (a === '--wait') o.wait = parseInt(argv[++i], 10) || 3000;
    else if (a === '--out') o.out = argv[++i];
    else if (a === '--headed') o.headless = false;
    else if (a === '--persist') o.persist = true;
    else if (a === '--profile') o.profile = argv[++i];
    else if (a === '--hard') o.hardMs = parseInt(argv[++i], 10) || 90000;
    else if (a === '--help') { help(); process.exit(0); }
    else if (!o.url && /^https?:/i.test(a)) o.url = a;
  }
  return o;
}

function help() {
  console.log('Usage: node browser-fetch.js <url> [--persist] [--proxy <proxy>] [--mode text|html] [--wait ms] [--out file] [--headed] [--hard ms]');
}

(async () => {
  const o = parseArgv(process.argv.slice(2));
  if (!o.url) { help(); process.exit(1); }

  const watchdog = setTimeout(() => {
    console.error('HARD-TIMEOUT ' + o.hardMs + 'ms - force exit');
    process.exit(3);
  }, o.hardMs);

  const launchOpts = {
    executablePath: OPERA,
    headless: o.headless,
    args: ['--no-sandbox', '--disable-gpu', '--disable-dev-shm-usage', '--disable-background-networking']
  };

  let browser = null, context = null, page = null;
  if (o.persist) {
    context = await chromium.launchPersistentContext(o.profile || OPERA_PROFILE, {
      ...launchOpts,
      viewport: { width: 1280, height: 900 },
      proxy: o.proxy ? { server: o.proxy } : undefined
    });
    page = context.pages()[0] || await context.newPage();
  } else {
    browser = await chromium.launch(launchOpts);
    const ctxOpts = { userAgent: UA, viewport: { width: 1280, height: 900 } };
    if (o.proxy) ctxOpts.proxy = { server: o.proxy };
    context = await browser.newContext(ctxOpts);
    page = await context.newPage();
  }

  try {
    await page.goto(o.url, { waitUntil: 'domcontentloaded', timeout: 45000 }).catch(() => {});
    await page.waitForTimeout(o.wait);
    let result;
    if (o.mode === 'html') result = await page.content();
    else result = await page.evaluate(() => (document.body ? document.body.innerText : ''));
    if (o.out) {
      fs.writeFileSync(o.out, result, 'utf8');
      console.error('saved ' + result.length + ' chars -> ' + o.out);
    } else {
      console.log(result);
    }
  } finally {
    await Promise.race([
      (async () => {
        try { await context.close(); } catch (e) {}
        if (browser) { try { await browser.close(); } catch (e) {} }
      })(),
      new Promise((r) => setTimeout(r, 6000))
    ]);
    clearTimeout(watchdog);
    process.exit(0);
  }
})().catch((e) => { console.error('ERR: ' + e.message); process.exit(1); });

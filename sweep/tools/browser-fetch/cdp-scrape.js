#!/usr/bin/env node
// cdp-scrape.js — connect to a running Opera via CDP, poll until a Cloudflare
// challenge clears, then dump the rendered page text.
// Usage: node cdp-scrape.js <port> <out-file> [maxWaitMs]

const { chromium } = require('playwright-core');
const fs = require('fs');

const port = process.argv[2] || '9222';
const out = process.argv[3];
const maxWait = parseInt(process.argv[4] || '180000', 10);

const CHALLENGE = ['安全验证', '自动程序', '正在验证', 'Cloudflare'];

(async () => {
  const browser = await chromium.connectOverCDP('http://127.0.0.1:' + port);
  const context = browser.contexts()[0];
  let page = context.pages().find((p) => p.url().includes('dic.pixiv.net')) || context.pages()[0] || await context.newPage();

  const start = Date.now();
  let text = '';
  let cleared = false;
  let reloaded = false;
  while (Date.now() - start < maxWait) {
    text = await page.evaluate(() => (document.body ? document.body.innerText : '')).catch(() => '');
    const blocked = CHALLENGE.some((m) => text.includes(m));
    if (text && text.length > 300 && !blocked) { cleared = true; break; }
    // 若一直卡在验证，且已超过 10 秒，重载一次以捡取 cf_clearance（用户可能在别的标签页过了验证）
    if (!reloaded && Date.now() - start > 10000) {
      await page.reload({ waitUntil: 'domcontentloaded', timeout: 30000 }).catch(() => {});
      reloaded = true;
    }
    await page.waitForTimeout(2500);
  }

  await page.waitForTimeout(1200);
  text = await page.evaluate(() => (document.body ? document.body.innerText : ''));
  if (out) fs.writeFileSync(out, text, 'utf8');
  else console.log(text);

  console.error((cleared ? 'OK scraped' : 'TIMEOUT (still challenged)') + ' ' + text.length + ' chars @ ' + page.url());
  await browser.close();
  process.exit(cleared ? 0 : 1);
})().catch((e) => { console.error('ERR: ' + e.message); process.exit(1); });

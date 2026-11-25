#!/usr/bin/env node
// cdp-fetch.js — connect to a running Opera via CDP, navigate to a URL, dump text.
// Usage: node cdp-fetch.js <port> <url> <out-file> [waitMs]

const { chromium } = require('playwright-core');
const fs = require('fs');

const [,, port, url, out, waitMs] = process.argv;

(async () => {
  const browser = await chromium.connectOverCDP('http://127.0.0.1:' + (port || '9222'));
  const context = browser.contexts()[0];
  const page = context.pages().find((p) => p.url().includes('dic.pixiv.net')) || context.pages()[0] || await context.newPage();
  await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 45000 }).catch(() => {});
  await page.waitForTimeout(parseInt(waitMs || '4000', 10));
  const text = await page.evaluate(() => (document.body ? document.body.innerText : ''));
  if (out) fs.writeFileSync(out, text, 'utf8');
  else console.log(text);
  console.error('got ' + text.length + ' chars @ ' + page.url());
  await browser.close();
  process.exit(0);
})().catch((e) => { console.error('ERR: ' + e.message); process.exit(1); });

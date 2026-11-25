#!/usr/bin/env node
// cdp-kv-scrape.js — scrape Project KV related articles from dic.pixiv.net search results.
// Usage: node cdp-kv-scrape.js <port> <outDir>

const { chromium } = require('playwright-core');
const fs = require('fs');
const path = require('path');

const port = process.argv[2] || '9222';
const outDir = process.argv[3] || '.';
const KW = ['KV', 'こはね', 'かおる', 'こいと', 'れい', '湯の岡', 'Dynamis', 'アストラエ', 'isakusan', 'Mx2j', 'プロジェクト', 'Project'];

(async () => {
  const browser = await chromium.connectOverCDP('http://127.0.0.1:' + port);
  const context = browser.contexts()[0];
  const page = context.pages().find((p) => p.url().includes('dic.pixiv.net')) || context.pages()[0] || await context.newPage();

  await page.goto('https://dic.pixiv.net/search?query=%E3%83%97%E3%83%AD%E3%82%B8%E3%82%A7%E3%82%AF%E3%83%88KV', { waitUntil: 'domcontentloaded', timeout: 45000 }).catch(() => {});
  await page.waitForTimeout(3000);

  const links = await page.$$eval('a', (as) =>
    as.map((a) => ({ title: (a.innerText || '').trim(), href: a.href }))
      .filter((x) => x.href && x.href.includes('/a/') && x.title)
  );
  const seen = new Set();
  const targets = [];
  for (const l of links) {
    if (seen.has(l.href)) continue;
    seen.add(l.href);
    if (KW.some((k) => l.title.includes(k) || l.href.includes(k))) targets.push(l);
  }
  console.error('targets: ' + targets.length);

  const out = [];
  for (const t of targets) {
    await page.goto(t.href, { waitUntil: 'domcontentloaded', timeout: 45000 }).catch(() => {});
    await page.waitForTimeout(2200);
    const text = await page.evaluate(() => (document.body ? document.body.innerText : '')).catch(() => '');
    const safe = t.title.replace(/[\\/:*?"<>|\s]+/g, '_').slice(0, 60);
    const fp = path.join(outDir, 'kv-' + safe + '.txt');
    fs.writeFileSync(fp, text, 'utf8');
    out.push(t.title + ' -> ' + text.length + ' chars');
    console.error('saved ' + safe);
  }
  console.log(out.join('\n'));
  await browser.close();
})().catch((e) => { console.error('ERR: ' + e.message); process.exit(1); });

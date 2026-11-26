# browser-fetch (Opera headless rendering)

Renders a page in Opera, which is Chromium underneath, and prints the text. It exists to cover the one
thing a plain fetch does not do: run the JavaScript.

## Use

```
node browser-fetch.js <url> [--persist] [--proxy http://127.0.0.1:10090] [--mode text|html] [--wait ms] [--out file] [--headed]
```

- The default output is the rendered `body.innerText`; `--mode html` gives the full HTML, and `--out`
  writes it to a file as UTF-8.
- `--persist` reuses the real Opera profile, including its session cookies, for sites that need one.
- `--proxy` sends the request through the local proxy when a source only answers from one region.
- Headless by default; `--headed` opens a window for debugging.

## Sites a saved session works on (--persist)

- Works: **X (twitter/x.com)**. Signed in - which account is whichever session the machine holds - and
  post text comes back.
- Works: **the pixiv main site (www.pixiv.net)**. Signed in; illustrations and tag pages come back.
- Does not work: **dic.pixiv.net**, the pixiv encyclopaedia. Cloudflare's verification wall stops the
  headless browser, and a session does not get past it either.

## Dependencies

- `playwright-core`, pinned at 1.63.0, driving Opera at
  `C:\Users\Administrator\AppData\Local\Programs\Opera\opera.exe` <!-- sanitize-allow: Opera's default per-user install location -->
- Installing the dependency needs the npm cache pointed away from the system drive, per the machine's
  disk rule. <!-- sanitize-allow: the rule being quoted here is "never write C:", which is why the path is named -->

## Known limits

- Without `--persist` the browser is a fresh profile, so x.com answers a login wall. With it, the saved
  session is used and post text comes back.
- Some sites - `dic.pixiv.net` and parts of Fandom's wiki - answer a Cloudflare bot check, and the
  headless browser is stopped by it. That is a known limitation rather than a defect.
- Ordinary JavaScript pages render fine: news sites, YouTube, umamusume.jp, the pixiv main site. The
  umamusume news page was measured at 17K characters of body text.

# What each run fetches (source list, checked 2026-09-11)

Two kinds of source. **A** is deterministic prefetch: the URLs are written into the script, every run
fetches them, and a miss is a failure. **B** and **C** are agent search: a headless agent covers them
with `web_search`, and what it actually reaches depends on what the engine returns.

---

## A. Deterministic prefetch - step 0 of `daily-sweep.ps1`, every run

| # | Source | URL | How | Lands as |
|---|---|---|---|---|
| 1 | Reddit r/VirtualYoutubers | `https://www.reddit.com/r/VirtualYoutubers/.rss` | Invoke-WebRequest with a browser user agent | `reddit-VirtualYoutubers.xml` |
| 2 | Reddit r/Hololive | `https://www.reddit.com/r/Hololive/.rss` | same | `reddit-Hololive.xml` |
| 3 | Reddit r/Nijisanji | `https://www.reddit.com/r/Nijisanji/.rss` | same | `reddit-Nijisanji.xml` |
| 4 | Reddit r/VShojo | `https://www.reddit.com/r/VShojo/.rss` | same | `reddit-VShojo.xml` |
| 5 | Fandom "Virtual YouTuber Wiki" | `https://virtualyoutuber.fandom.com/api.php?action=query&list=recentchanges&rclimit=50&rcprop=title\|timestamp\|user\|comment&format=json` | Invoke-WebRequest against the MediaWiki API | `fandom-recentchanges.json` |
| 6 | Twitch, the vtuber tag directory | `https://www.twitch.tv/directory/all/tags/vtuber` | Opera headless through the browser tool, saved session preferred | `twitch-vtuber.txt` |

**Why these six have to be prefetched** - a plain fetch does not reach them:

| Source | What breaks over plain HTTP |
|---|---|
| Reddit | `.json` answers 403 Blocked; the browser is stopped by Reddit's network security; only `.rss` passes |
| Fandom | `Special:RecentChanges` sits behind a Cloudflare bot check; the MediaWiki API does not |
| Twitch | The directory is an empty single-page shell - no streamer data in the HTML, no embedded JSON - so it has to be rendered |

**Reddit rate limit, revised 2026-09-11.** The limit is per IP at roughly one request per 30 seconds,
so the strategy is to space the requests out rather than to burst and retry: a fixed 35 seconds
between feeds, one retry per feed after another 35 seconds, and a six-minute ceiling on the whole
stage. Measured 4 of 4 delivered, on retries 1, 1, 1 and 2, in 2 m 25 s. The earlier "three retries
with a 25 s backoff" gave retries 1, 2, 3 and 3, and occasionally lost the whole stage.

---

## B. Agent search - the headless stage, `web_search`, best effort

The prompt names these directions:

- **Twitter / X** - official accounts and accounts that leak
- **YouTube** - channel announcements and community posts
- **Twitch** - who is live
- **Moegirlpedia** - the Chinese-language encyclopaedia of VTubers, agencies and characters, used for
  background and corroboration; see the API limits below
- **Anime News Network**
- **KAI-YOU**
- **4Gamers**
- **KAORI Nusantara**
- and it is told to **read the prefetched files from section A first**; the prompt states outright
  that claiming Reddit or Fandom is unreachable is a failure

> `web_search` runs on the model provider's side. Which sites are actually reached is the engine's
> answer, so the prompt constrains direction and priority rather than coverage. Moegirlpedia has been
> in scope since 2026-09-11; it is not the only source, and Tieba and bilibili are not primary ones.

**Moegirlpedia's API limits, measured 2026-09-11**

| Endpoint | Result |
|---|---|
| `https://zh.moegirl.org.cn/` | 200, 524 KB, the main site answers directly |
| `https://mzh.moegirl.org.cn/` | 200, the mobile site |
| `https://moegirl.uk/` | 403, the old domain is closed |
| `api.php?action=query&meta=siteinfo&format=json` | 200, 2828 B |
| `api.php?action=query&list=recentchanges&...&format=json` | `action-notallowed`, "Unauthorized API call" |

The conclusion: Moegirlpedia cannot be prefetched the way Fandom is, because its recent-changes feed
needs authorisation. It is covered by the agent's search, and only that way.

---

## C. The commerce sweep - a second run every 14 days, `web_search`

- **Pixiv FANBOX**
- **Ci-en**
- **BOOTH**
- **DLsite**

What it looks for: a resource page opening or closing, a limited run, a new release, a dispute over
paid content, and anything touching donations.

---

## D. Verification records

### D.1 Prefetch runs, measured

| Round | Result |
|---|---|
| 2026-09-11 05:10 | 6 of 6, Reddit on retries 1, 2, 3 and 3; Fandom 8958 B; Twitch 6773 B |
| 2026-09-11 05:27 | 5 of 6 - all three retries of the VShojo feed lost, which is the rate limit |
| **2026-09-11 05:36, the acceptance run** | **6 of 6**, Reddit on retries 1, 2, 3 and 3 including VShojo; Fandom 8709 B; **Twitch through the saved session**, carrying the followed-channels list |
| 2026-09-11 05:30 | Note: that scan exited 1 with `dsh: QUOTA: Insufficient Balance` - nothing to do with the sources, the model account was out |

### D.2 Moegirlpedia, acceptance round of 05:36

The report cited Moegirlpedia **twelve times**, and it mattered rather than padding:

1. `web_fetch` gets a Cloudflare 403 from Moegirlpedia;
2. the agent **found and called the browser tool on its own** and rendered the page headless, reaching
   the hololive and virtual-uploader articles;
3. on that basis it **corrected a factual error from the previous round** - the date of Amane Kanata's
   graduation live moved from 2026-12-27 to **2025-12-27**, cross-checked against Dengeki Online.

### D.3 The agent reusing its own tools

The acceptance log shows the agent doing more than reading the prefetched files: it called the browser
tool to render the official news pages of ANYCOLOR, hololive production, Brave group, VSPI and Cover,
because a plain fetch against those JavaScript sites returns a skeleton. The chain from source list to
prompt to tool to the agent reaching for the tool on its own is working.

### D.4 Other findings

- Verified but not prefetched, available if needed: X/Twitter (the saved Opera session renders post
  text), the pixiv main site, Niconico Pedia, and `dic.pixiv.net` behind a manual Cloudflare pass.
- The local proxy is optional acceleration, worth 2.5 to 6.7 times on Japanese sources. Nothing
  requires it.
- **Timing**: prefetch about 2 m 24 s plus an 8 m 25 s agent scan, roughly eleven minutes in total for
  a round that includes the saved Twitch session, Moegirlpedia rendering, official-page rendering and
  cross-checking; the version without prefetch took twelve.
- **Precondition one**: a run needs model quota. An empty account exits 1 within 28 seconds.
- **Precondition two**: `--persist` needs Opera to be **closed**, otherwise the profile directory is
  locked and the script falls back to rendering without a session.

---

## E. Dependencies and hard-coded paths

The script hard-codes the following machine-specific paths. A general-purpose build has to lift them
into configuration.

| Item | Current value | Nature |
|---|---|---|
| DSH launcher | `D:\LetMeGo\.dsh-new\dsh.cmd`, the npm-installed `@deepseek-ai/dsh`, forwarding to `node_modules\@deepseek-ai\dsh\lib\bin.js` | **Required** - the agent comes from DSH headless. An earlier revision recorded `%APPDATA%\DSH Desktop\host-commands\desktop\bin\dsh.cmd`; that whole directory is gone with the DSH Desktop uninstall, checked 2026-11-25, and `$dsh` in `daily-sweep.ps1` had already moved | <!-- sanitize-allow: this table's whole subject is which machine paths the pipeline hard-codes, so naming them is the content, not a leak -->
| Working directory | `sweep/`, relative to the repository root; it was an absolute path on one machine before the merge | **Resolved by the merge** |
| Opera executable | `C:\Users\Administrator\AppData\Local\Programs\Opera\opera.exe` | **Required** - rendering single-page apps and carrying a session | <!-- sanitize-allow: Opera's default per-user install location, no private name in it -->
| Opera profile | `...\AppData\Roaming\Opera Software\Opera Stable` | Where the session lives |
| Local proxy | `127.0.0.1:10090`, control API `127.0.0.1:9790` | Optional |
| PowerShell | 7.x, because the script uses PS7 syntax | **Required** |
| Node.js and playwright-core | `node` on PATH, `playwright-core` 1.63.0 | **Required** |

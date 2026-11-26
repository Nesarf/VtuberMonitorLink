# Vtuber's Monitor Link - design draft v0.1

> The goal: turn the machine-private script into something distributable.
> Delivery, as this draft assumed it: a **local web page** shipped as an `.exe` on GitHub.
> The operator's core requirement, in his words: the user chooses **which browser** to use, **which
> sites** to crawl, and **whether to sign in to an existing account**, per site, marked required or
> optional.

This is the draft as written on 2026-09-11. What actually shipped is a portable extract-and-run zip
that carries its own runtime, not a single `.exe`; the reason is recorded in the repository's
`docs/RELEASE.md`. Everything else here describes the application that was then built.

---

## 1. Shape

```
 VtuberMonitorLink.exe (launcher)
        |
        +- starts a local service on http://127.0.0.1:<port>
        +- opens the default browser at that address
        |
        +- backend (Node)
             +- web UI       configuration and report reading
             +- fetch layer  Playwright, engine interchangeable
             +- analysis     direct LLM API, OpenAI-compatible
             +- scheduling   manual, or periodic (weekly, 14-day)
             +- storage      config.json, reports/, feeds/
```

**Why a local web page rather than a GUI dialog**: the configuration surface is wide - a browser path,
a dozen sources, a login requirement per site, model parameters - and a form in a browser is the right
shape for that. The reports themselves are Markdown, which reads best in a browser.

---

## 2. The three things the user configures

### 2.1 The browser (swappable)

| Mode | Meaning |
|---|---|
| `bundled` | The Chromium Playwright ships with, working out of the box |
| `system` | An installed **Chrome, Edge, Opera, Brave or Vivaldi**, with the install path detected and offered |
| `custom` | A path the user types |

The rule: `bundled` for pure rendering; **`system` whenever a saved session has to be reused**, because
the profile that holds the session belongs to the user's own browser.

### 2.2 The sites (source adapters, ticked per site)

Every source is a declarative adapter:

```yaml
- id: reddit-VirtualYoutubers
  name: Reddit r/VirtualYoutubers
  category: community          # news | community | wiki | live | resource
  fetch: rss                   # rss | mediawiki-api | browser | search-only
  url: https://www.reddit.com/r/VirtualYoutubers/.rss
  login: none                  # none | optional | required
  rate_limit: { gap_seconds: 35, retries: 1 }   # measured: spacing beats burst-and-retry
  default_enabled: true
```

**Built-in adapters, every one of them coming from a source already exercised**

| Category | Source | How | Login |
|---|---|---|---|
| Community | Reddit: r/VirtualYoutubers, r/Hololive, r/Nijisanji, r/VShojo | `rss` | none |
| Wiki | Fandom "Virtual YouTuber Wiki" | `mediawiki-api` on recentchanges | none |
| Wiki | Moegirlpedia, articles such as hololive and the virtual-uploader list | `browser`, because a plain fetch gets a Cloudflare 403 | none |
| Live | The Twitch vtuber tag directory | `browser` | **optional**, a session adds the followed-channels list |
| Social | X / Twitter, official and leak accounts | `browser` | **required**, otherwise a login wall |
| Video | YouTube channel announcements | `search-only` or `browser` | optional |
| News | ANN, KAI-YOU, 4Gamers, KAORI Nusantara, MoguraVR, Dengeki Online | `browser` | none |
| Official | ANYCOLOR, hololive, Brave group, VSPO and Cover news pages | `browser`, because plain HTTP returns only the JavaScript skeleton | none |
| Commerce | Fanbox, Ci-en, BOOTH, DLsite | `search-only` | optional |

### 2.3 Login (declared per site)

- `none`: public data, no session involved.
- `optional`: a session gives more - the Twitch follow list, YouTube subscriptions.
- `required`: without it the source yields nothing, as with X post text. The UI marks these, and a
  pre-flight check before a run names exactly which sources will be skipped when the requirement is
  not met.

**How the session is obtained**, guided by the UI:

1. open the target site in the system browser and let the user sign in;
2. the tool reads that browser's profile, the `--persist` approach;
3. **nothing is packaged and nothing is uploaded** - no cookie ever leaves the machine, and the
   configuration stores only the browser path and the profile directory.

> A constraint learned the hard way: a profile is locked while the browser is running, so it cannot be
> reused mid-session. The UI says so and asks the user to close the browser before a run, or the tool
> connects to the running instance over CDP instead.

---

## 3. The analysis layer

- Settings: `provider`, `base_url`, `api_key`, `model`, `reasoning_effort`
- OpenAI-compatible, so DeepSeek, OpenAI, or a local vLLM or Ollama all work
- The key stays local, with basic obfuscation and a plain warning in the UI
- **Pre-flight**: probe connectivity and balance before a run, because the script this replaces learned
  what an empty account does - it exits 1 within 28 seconds and the run is wasted

---

## 4. Output

- Each run writes `reports/<YYYY-MM-DD>.md`, optionally with HTML beside it
- In the UI: history, rendered reading, search
- Two cadences, kept separate: the ordinary scan, weekly by default, and the commerce and paid-content
  scan, every 14 days by default

---

## 5. Packaging

| Option | Artifact | Trade |
|---|---|---|
| **A. Portable folder**, recommended | `VtuberMonitorLink/` holding the launcher, the app, Node and the Playwright browsers, zipped and attached to Releases | Most reliable and works offline; 200-400 MB |
| B. One exe that downloads the engine on first run | a single `.exe` | Small; the first launch needs the network and is exposed to whatever sits on it |
| C. One exe, Node only, no browser | only `rss`, `mediawiki-api` and `search-only` sources | Smallest and most portable; loses every single-page app and every source behind a session |

**A, with B as an option.** The default is the portable package, which works out of the box; a lighter
exe that fetches a browser on first run can be offered beside it.

---

## 6. What this inherits

- The prefetch logic, the retry and spacing strategy, and the prompt in `daily-sweep.ps1` carry over
  directly as adapters and an analysis template.
- `tools/browser-fetch/browser-fetch.js`, including the v3 watchdog and exit fix, becomes one executor
  in the fetch layer.
- `SOURCES.md` is the seed data for the adapter list.
- Every machine-hard-coded path - the workspace root, `dsh.cmd`, the Opera install - becomes a
  configuration entry.
- **The dependency on a headless agent goes away**: the analysis layer talks to the model API itself.

---

## 7. Decisions taken 2026-09-11

| Question | Decision |
|---|---|
| **UI language** | **Chinese and English**, following the system language by default |
| **First release scope** | **Monitoring and reporting**; notification push, PDF export and period-over-period comparison wait |
| **Front end** | **React with Vite** |
| **Scheduling** | **Built into the application**, not delegated to a Windows scheduled task, which is also what makes it portable across platforms |
| **Backend** | Node, the same stack as Playwright, behind a local HTTP service bound to 127.0.0.1 only |

### The layout those decisions imply

```
VtuberMonitorLink/
  package.json          root: workspaces and the start scripts
  README.md             the bilingual readme
  DESIGN.md             this document
  .gitignore
  server/               the Node backend
    src/index.js        local HTTP service and REST API
    src/config.js       configuration read and write (config.json)
    src/sources.js      source adapters, built in and user-defined
    src/fetchers/       rss, mediawiki, browser, search
    src/analyze.js      LLM analysis against the API directly
    src/scheduler.js    the built-in scheduler
    src/reports.js      report storage
  web/                  React and Vite, bilingual
    src/pages/          browser, sources, login, LLM, schedule, reports
```

### Definition of done for v1

1. Double-click, a local page opens, and the browser choice, the source ticks, the login requirements,
   the model parameters and the schedule can all be changed and saved.
2. Run now works end to end: fetch, analyse, write a report, read it in the UI.
3. The built-in scheduler runs on the configured cadence.
4. Nothing depends on a headless agent, and every path in the configuration is the user's.
5. `npm run dev` develops, `npm run build` produces something distributable.

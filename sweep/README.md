# VTuber intel base

> Established: 2026-09-07
> Attribution: see the contributors line in `LICENSE`
> Purpose: a standing base of what the global VTuber scene is doing, plus the entry point that keeps
> watching it, so a downturn reaches the operator early enough that the VTubers he knows can act on it.

---

## The scene as of 2026-09-07

**The 2026 story is contraction and reshuffle.** Cover (hololive's parent) is the most financially
stretched of the large agencies: it booked roughly 3.2 billion yen of loss on shutting HoloEarth down,
FY2026 net profit fell 45.7%, the male branch Holostars was cut in half by graduations, and the female
branch lost individual talents (Amane Kanata, Murasaki Shion). ANYCOLOR (Nijisanji's parent) is still
growing revenue fast at +35.7% but carries a forward-looking margin concern. VShojo closed in 2025-07
after a donation-misappropriation scandal. Smaller South-East Asian agencies (ASPIRA, MAHA5 ID) stopped
operating. This reads as a **warning level**, short of the batch contraction or agency collapse that
would make it an emergency.

---

## Contents

| File | What it holds |
| --- | --- |
| `01-history-origins.md` | Origins and early history, 2016-2017 |
| `02-agencies.md` | Profiles of the major agencies (hololive, Nijisanji, VShojo, 774, VSPO, Brave and others) |
| `03-global-expansion.md` | The expansion story, 2020-2026: EN, ID, CN, KR |
| `04-indies.md` | Profiles of the independents, and how to tell a real independent from a talent who is already corporate |
| `05-situation.md` | A snapshot of the current situation, rolled forward |
| `06-watchlist.md` | The source list, the definition of "unrest", and the cadence |
| `07-monitoring-log.md` | The scan-by-scan log, append-only |

The nine documents under `research/` are the source material and keep the language they were written
in. They are the record of what was known at the time, so they are not translated and not rewritten.

---

## Monitoring protocol

**Cadence** is turn-driven rather than 24/7 - see the boundary note at the end.

- **Each scan** reads official announcements (hololive, COVER, ANYCOLOR, VShojo), Reddit
  r/VirtualYoutubers, the trade press (ANN, Kai-You, 4Gamers, KAORI) and wiki recent-changes feeds,
  looking specifically for the unrest signals below.
- **A signal escalates immediately**: verify against a first-party source, append to
  `07-monitoring-log.md` marked high, and report.

**What counts as unrest** (the full definition is in `06-watchlist.md`):

1. Batch graduations or terminations - two in the same agency within 48 hours, or three within 30 days
2. A single termination or contract dissolution worded as something other than a normal graduation
3. Structural change at an agency - merger, acquisition, delisting, division closure, agency-wide shutdown
4. A serious scandal - litigation, misappropriated funds, harassment - with two of the three of press,
   community and official statement agreeing
5. A platform policy change with real effect on VTubers (YouTube, Twitch, bilibili)
6. A record or a milestone
7. Health and accidents, including obituaries - recorded only from official or family statements

---

## What the operator can pass on

Under the current contraction, ordered by exposure:

1. **Male branches, small agencies, and anyone whose income runs through an agency split** carry the
   most risk. Watch the agency's finances and its roster changes.
2. **hololive's female branch and Nijisanji's main roster** are at warning level: ordinary individual
   graduations plus a company-wide margin squeeze. The question is whether they land inside a
   cost-cutting scope, and whether the split tightens.
3. **Real independents** are relatively insulated because no agency sits between them and their
   audience, but platform policy and the shape of donation and subscription income still reach them.

---

## The scheduled run (Tuesdays 23:30)

**Windows Task Scheduler -> `daily-sweep.ps1` -> a headless agent -> one dated report.**

- The task is `DSH-Vtuber-Daily-Sweep`, **Tuesdays at 23:30** (the "Daily" in the name is historical;
  the trigger is weekly). It runs pwsh 7 (`C:\Program Files\PowerShell\7\pwsh.exe`)<!-- sanitize-allow: PowerShell 7's standard install path, the same on every Windows box -->, only
  when the user is logged on, with `StartWhenAvailable` so a missed run catches up after boot, two
  retries on failure, and a two-hour limit.
- `daily-sweep.ps1` is the scan. It writes its log through `StreamWriter` with `AutoFlush` so a run
  that is killed mid-flight still leaves a partial record, and every run writes `START` and
  `END exit=N`.
- `register-task.cmd` is the registration entry point. It has to be run **once, elevated**: creating a
  scheduled task needs administrator rights, and a non-elevated process cannot register one for itself.
- **The prefetch stage** runs before the agent and covers the sources a plain fetch cannot reach,
  writing into `feeds/<date>/` for the agent to read:
  - **Reddit** through `.rss` - `.json` answers 403 and the browser is stopped by Reddit's own
    defences. The limit is per IP at roughly one request per 30 seconds, so the script waits 35
    seconds between feeds, retries each feed once, and gives the whole stage a six-minute ceiling.
  - **Fandom** through the MediaWiki API; `Special:RecentChanges` sits behind Cloudflare, the API
    does not.
  - **Twitch** by rendering `twitch.tv/directory/all/tags/vtuber` with the browser tool, because the
    directory is a single-page app; a saved session is preferred.
- Output lands in `runs/` as one dated report per run: multi-platform, with confirmed facts separated
  from rumour and every claim carrying its source URL.
- Every 14 days an extra report covers the paid and commerce platforms (Fanbox, Ci-en, Booth, DLsite).
  `_last-merch-sweep.txt` remembers the date of the last one.
- Source discipline: Moegirlpedia, Tieba and bilibili alone are not enough. The sweep is expected to
  cover X, Fandom, Reddit, YouTube, Twitch and the trade press.
- **Measured 2026-09-11, 05:10-05:18**: prefetch 2 m 25 s plus the agent's scan 4 m 44 s, about seven
  minutes in total; the earlier version without prefetch took twelve. Prefetch succeeded 6 of 6, with
  the four Reddit feeds landing on retries. The report that came out quoted Reddit, Twitch and Fandom
  material, so the old "Reddit and Fandom unreachable" line is gone.
- **The proxy is available for the cases that need a particular region.** The rule the operator set is
  that a source which only answers from one region may be reached through it:
  - The core is mihomo (Clash.Meta), process `mihomo-windows-386`. Its HTTP proxy listens on
    `http://127.0.0.1:10090`, which the system proxy points at. It is not running all the time; check
    before relying on it.
  - The control API is `http://127.0.0.1:9790`: `GET /proxies` lists nodes, `PUT /proxies/<group>`
    selects one, `GET /rules` shows the routing. The main group name and the final rule both exist;
    the group name is non-ASCII, so percent-encode it.
  - To switch a node, send the JSON body `{"name":"<node>"}` as UTF-8. Windows PowerShell 5.1's
    `Invoke-RestMethod` decodes JSON as Latin-1 and corrupts any non-ASCII name, so it is the wrong
    tool for this call.
  - Node survey, 2026-09-07, all 102 nodes: no node misrepresented its exit location. Japan, Hong
    Kong, the United States, Singapore and Taiwan all matched their labels; the default node resolved
    to Tokyo. The Philippines node was down.
  - What the proxy does not cover: `web_search` runs on the model provider's side, and the agent's own
    fetch layer does not read the system proxy. Only an explicit `-Proxy` on a direct request uses it.
- `tools/browser-fetch/` renders pages a plain fetch cannot: Opera headless, driven by
  `playwright-core`. Invocation is `node browser-fetch.js <url> [--persist] [--proxy ...]
  [--mode text|html] [--out ...] [--hard ms]`. v3 fixed a bug where a single-page app left node
  running forever, by closing the browser and arming a hard watchdog, 90 seconds by default. Saved
  sessions exist for X, Twitch, pixiv, Fandom and Niconico. Known limits: `dic.pixiv.net` and Fandom's
  `Special:` pages answer a Cloudflare bot check, and Reddit blocks the browser outright, which is why
  it goes through `.rss`.

## Boundaries

- A scan happens when this directory is driven: there is no timer inside it. The Tuesday 23:30 trigger
  belongs to the Windows scheduled task described above, and that task has to be registered once with
  `register-task.cmd` from an elevated prompt.
- Everything here comes from public sources. For anything that matters, a first-party announcement
  outranks this record; where a secondary outlet was the origin, the first-party source has been
  traced back wherever it could be.

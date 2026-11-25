# VTuber intel sweep — invoked by Windows Task Scheduler every Tuesday 23:30 (pwsh 7).
#   Every run:    broad multi-platform VTuber news -> daily\YYYY-MM-DD.md
#   Every 14 days: merch/paid-content platforms (Fanbox/Ci-en/Booth/DLsite) -> merch\YYYY-MM-DD.md
#
# v3.1 (2026-09-11)：
#  预抓取环节（dsh web_search/web_fetch 覆盖不到的源），落 feeds\<date>\ 供智能体读取：
#   - Reddit  : .rss（.json 被 403、浏览器被 Reddit 安防拦）；限流按 IP（约 1 请求/30s），
#               故每条之间固定间隔 35s（主动避让），失败最多补 1 次，整段 6 分钟兜底
#   - Fandom  : MediaWiki API（Special:RecentChanges 被 Cloudflare 拦，API 直通）
#   - Twitch  : Opera 渲染「vtuber」标签直播目录（SPA，必须浏览器；优先登录态）
#  来源清单见同目录 SOURCES.md
#  日志 StreamWriter + AutoFlush 流式落盘；每条记 START/END exit；通贩 marker 仅成功才写。
$ErrorActionPreference = 'Continue'

$dsh      = 'D:\LetMeGo\.dsh-new\dsh.cmd'
$baseDir  = 'E:\~Sayori~Sleeping~\vtuber-monitor'
$dailyDir = Join-Path $baseDir 'daily'
$merchDir = Join-Path $baseDir 'merch'
$bf       = Join-Path $baseDir 'tools\browser-fetch\browser-fetch.js'
$date     = Get-Date -Format 'yyyy-MM-dd'
$feedDir  = Join-Path $baseDir ('feeds\' + $date)
New-Item -ItemType Directory -Force -Path $dailyDir, $merchDir, $feedDir | Out-Null
Set-Location $baseDir

# 跑一次 headless 任务，输出流式写入日志，返回 exit code
function Invoke-Sweep {
    param([string]$Task, [string]$LogFile)
    $sw = [System.IO.StreamWriter]::new($LogFile, $true, [System.Text.UTF8Encoding]::new($false))
    $sw.AutoFlush = $true
    $sw.WriteLine((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  START')
    $code = 1
    try {
        & $dsh --profile headless $Task 2>&1 | ForEach-Object { $sw.WriteLine([string]$_) }
        $code = $LASTEXITCODE
    } catch {
        $sw.WriteLine('EXCEPTION: ' + $_.Exception.Message)
    }
    $sw.WriteLine((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  END  exit=' + $code)
    $sw.Close()
    return $code
}

# ---------- 0) 预抓取 ----------
$preLog = Join-Path $feedDir '_prefetch.log'
function Write-Pre([string]$m) { Add-Content -Path $preLog -Value ((Get-Date -Format 'HH:mm:ss') + '  ' + $m) -Encoding utf8 }
$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36'

# Reddit：.rss（.json 被 403、浏览器被 Reddit 安防拦）。
# 限流按 IP（约 1 请求/30s），故策略是「主动拉开请求间隔」而不是「连击+重试」：
# 每条之间固定间隔 35s，失败最多补 1 次（再隔 35s），整段 6 分钟兜底。
$redditFeeds = [ordered]@{
    'reddit-VirtualYoutubers' = 'https://www.reddit.com/r/VirtualYoutubers/.rss'
    'reddit-Hololive'         = 'https://www.reddit.com/r/Hololive/.rss'
    'reddit-Nijisanji'        = 'https://www.reddit.com/r/Nijisanji/.rss'
    'reddit-VShojo'           = 'https://www.reddit.com/r/VShojo/.rss'
}
$redditGap      = 35                        # 请求间隔（规避 Reddit 按 IP 的限流桶）
$redditDeadline = (Get-Date).AddMinutes(6)  # 兜底总时限
$firstReq = $true
foreach ($k in $redditFeeds.Keys) {
    if ((Get-Date) -ge $redditDeadline) { Write-Pre ('SKIP ' + $k + '  (reddit deadline)'); continue }
    if (-not $firstReq) { Start-Sleep -Seconds $redditGap }
    $firstReq = $false
    $got = $false
    for ($try = 1; $try -le 2 -and -not $got; $try++) {
        try {
            $r = Invoke-WebRequest $redditFeeds[$k] -UseBasicParsing -UserAgent $ua -TimeoutSec 25 -ErrorAction Stop
            Set-Content -Path (Join-Path $feedDir ($k + '.xml')) -Value $r.Content -Encoding utf8
            Write-Pre ('OK   ' + $k + ' (' + $r.Content.Length + ' B, try ' + $try + ')')
            $got = $true
        } catch {
            if ($try -lt 2) { Start-Sleep -Seconds $redditGap }
        }
    }
    if (-not $got) { Write-Pre ('FAIL ' + $k + ' (2 tries)') }
}

# Fandom：MediaWiki API（最近更改，50 条）
try {
    $api = 'https://virtualyoutuber.fandom.com/api.php?action=query&list=recentchanges&rclimit=50&rcprop=title|timestamp|user|comment&format=json'
    $r = Invoke-WebRequest $api -UseBasicParsing -UserAgent $ua -TimeoutSec 25 -ErrorAction Stop
    Set-Content -Path (Join-Path $feedDir 'fandom-recentchanges.json') -Value $r.Content -Encoding utf8
    Write-Pre ('OK   fandom-recentchanges API (' + $r.Content.Length + ' B)')
} catch {
    Write-Pre ('FAIL fandom-recentchanges API — ' + $_.Exception.Message)
}

# Twitch：Opera 渲染 SPA 目录（优先登录态，失败回退）
$twitchUrl  = 'https://www.twitch.tv/directory/all/tags/vtuber'
$twitchFile = Join-Path $feedDir 'twitch-vtuber.txt'
$twitchOk   = $false
foreach ($flag in @('--persist', '')) {
    $nodeArgs = @($bf, $twitchUrl, '--wait', '8000', '--out', $twitchFile)
    if ($flag) { $nodeArgs += $flag }
    & node @nodeArgs 2>&1 | Out-Null
    if ((Test-Path $twitchFile) -and ((Get-Item $twitchFile).Length -gt 300) -and $LASTEXITCODE -eq 0) { $twitchOk = $true; break }
}
Write-Pre (($(if ($twitchOk) { 'OK   ' } else { 'FAIL ' })) + 'twitch-vtuber')

# ---------- 1) 每日广泛扫描 ----------
$targetFile = Join-Path $dailyDir ($date + '.md')
$logFile    = Join-Path $dailyDir ('_sweep-' + $date + '.log')

$task = "先读取目录「$feedDir」下已为你预抓取的情报（reddit-*.xml 为 Reddit 各子版 RSS、twitch-vtuber.txt 为 Twitch「vtuber」标签下的直播目录、fandom-recentchanges.json 为 Fandom Virtual YouTuber Wiki 的最近更改 API 结果）——这些源本机 web_fetch 抓不到，故已预抓，请务必把它们纳入情报来源，不要声称『Reddit/Fandom 不可达』。随后：你是Vtuber情报监测助手。请用 web_search 检索今天全球Vtuber最新动向，重点关注大箱（hololive/Cover、Nijisanji/AnyColor、VShojo、Brave group/VSPO）和有影响力的个人势；重点捕捉批量毕业、解约或终止契约、事务所重组或倒闭、重大丑闻、平台政策变动、破纪录事件。情报来源必须覆盖多平台：除上述预抓数据外，用 web_search 覆盖 Twitter/X（官方账号与爆料账号）、YouTube（官方频道公告）、Twitch（VTuber 直播动态）、萌娘百科（中文 VTuber/事务所/角色条目，可作背景与考据来源）、以及 ANN、Kai-You、4Gamers、KAORI Nusantara 等新闻站；不得只依赖中文站（萌娘百科/贴吧/bilibili 不可作为唯一来源）。严格区分已确认事实与传闻未证实，每条附来源URL。把结果写成结构化中文Markdown，写入文件 $targetFile（若已存在则先读取原内容再追加新小节，否则新建），开头写生成日期 $date。最后只回复DONE。"

$null = Invoke-Sweep -Task $task -LogFile $logFile

# ---------- 2) 每 14 天的通贩/付费内容扫描 ----------
$marker = Join-Path $merchDir '_last-merch-sweep.txt'
$due    = $true
if (Test-Path $marker) {
    $last = (Get-Content -Path $marker -Raw -Encoding utf8).Trim()
    if ($last -match '^\d{4}-\d{2}-\d{2}$') {
        $due = ((Get-Date) -ge (Get-Date -Date $last).AddDays(14))
    }
}

if ($due) {
    $merchFile = Join-Path $merchDir ($date + '.md')
    $merchLog  = Join-Path $merchDir ('_merch-' + $date + '.log')
    $merchTask = "你是Vtuber情报监测助手。请用 web_search 检索近14天 Vtuber 在资源/抖内/通贩平台的动态，重点平台：Fanbox、Ci-en、Booth、DLsite，以及 Pixiv FANBOX 相关。关注：新开或关闭的资源页、限时通贩、新作发布、付费内容争议、抖内相关事件。严格区分已确认事实与传闻未证实，每条附来源URL。把结果写成结构化中文Markdown，写入文件 $merchFile，开头写生成日期 $date。最后只回复DONE。"
    $mcode = Invoke-Sweep -Task $merchTask -LogFile $merchLog
    if ($mcode -eq 0) {
        $date | Set-Content -Path $marker -Encoding utf8
    }
}

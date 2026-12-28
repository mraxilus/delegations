## Hold each workflow's `permissions` block to scopes its own steps use.
##   Block is whole grant rather than addition to default.
##     Scope left out of it is set to `none`, not left alone.
##     So workflow naming one scope silently loses every other.
##     Loss shows as `403` on runner rather than as anything readable here.
##   Example: `watch.yml` reads run it is pointed at.
##     So its block names `actions: read` beside `contents` and `issues`.
##     Those two alone revoke it.
##
##   Check is deliberately narrow.
##     It reads what steps call, not what they might.
##     It reports only scope that some step demonstrably uses and block leaves out.
##   Workflow declaring no block at all is left alone.
##     It takes repository default, which is somebody's decision rather than drift.
##   Workflow may hand `gh` token other than run token, stored secret or one minted in step.
##     Such workflow reaches by that token's grant, which no block here sets.
##     So its `gh` marks are skipped.
##   `draft.yml` hands such token, since run token cannot convert pull request to draft.
##   Weekly window: workflow passing `--recent` runs on `cron` whose interval is `DAYS_RECENT`
##       (CURATOR.md, duty 9).
##     Both name one window.
##     Interval is read for two shapes alone, one weekday (7) and every day (1).
##       Other shape reads as 0 and fails, so new shape is taught here first.
##   Weekly day: each workflow of one weekday runs on `WEEKDAY_WEEKLY`, as Architect asked.
##     Usage of delegates resets on Thursday at 09:00 UTC, and GitHub starts these runs up to 20
##         hours late.
##     So run of Wednesday morning ends before reset, and delegate after it reads fresh results.
##     Cost: day stands as digit alone, so `WED` and `03` are findings.
##     Cost: schedule is read as `cron:` with five fields on its line, `*` for date and month, and
##         one weekday; every other form goes unread, as flow mapping or list of days.
##     Cost: hour goes unread, so run set after 13:00 UTC on Wednesday can end after reset.
##   Merge gate: branch protection requires job `summarize`, since names of matrix jobs vary.
##     So job that gate reads no verdict of is red check that blocks no merge.
##     Gate that lacks line of `LINES_GATE` lets failed job through, whatever it lists.
##       Without `if: always()`, GitHub skips gate once needed job fails, and skipped check passes.
##     Job that continues on error reads as success, so gate would never see its failure.
##     Cost: `needs` takes one name to line, so list between brackets is finding for each job.
##     Cost: lines of gate are held as written, so gate worded otherwise asks for change here.
##   Limit of time: each job names `timeout-minutes`, since GitHub stops job without it after 6 h.
##     Mirror of packages that stalled held one job so long, and its pull request with it.
##     Limit on step bounds that step alone, so it is no limit of job.
##     Job that calls workflow takes no limit, and jobs of that workflow name their own.
##     Workflow that speaks of jobs, and whose jobs this reader cannot read, is finding too.
##     Cost: limit written as expression or in quotes is finding, since only plain number is read.
##   Actions: `uses:` of third party names exact commit, since tag or branch can move to
##       other code (row 39 of #1525).
##     Two others pass: action of this tree, and action of account `actions`.
##       GitHub owns `actions` and runner that runs it, so commit there guards against no new party.
##       Cost: taken account of GitHub's own staff could still move such tag.
##     Every other form is finding, `docker://` among them.
##   Marks of `gh` read lines that run alone (`textRun`).
##     `uses:` line names action, never endpoint, and comment runs nothing.
##     So path of local action, as `./.github/actions/setup-nim`, never reads as Actions API call.
##     Checkout mark reads whole text, since checkout stands on its `uses:` line.
##   Cost: marks below are text, so step reaching same endpoint by other spelling goes unseen.
##   That is floor, never ceiling -- check catches what it names and claims nothing else.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
import ./findings


const  #  Spell lines of workflow that rules on token and on merge gate read.
  DIRECTORY_WORKFLOW* = ".github/workflows/"  ## Name directory every workflow lives in.
  KEY_PERMISSIONS = "permissions:"
    ## Spell line opening grant, at column zero; job-level block is indented and left to its job.
  MARK_CHECKOUT = "actions/checkout"
    ## Mark step that takes run token by default, whatever `GH_TOKEN` env says.
  MARKS_SCOPE = [
    ("actions", "/actions/"),
    ("actions", "gh run "),
    ("issues", "gh issue "),
    ("pull-requests", "gh pr "),
    ("contents", MARK_CHECKOUT),
  ]
    ## Pair text step uses scope by with scope it then needs.
    ##   Endpoint path is what `gh api` spells; `gh run`, `gh issue` and `gh pr` are same reach
    ##     through subcommand.
    ##   Scope missing here goes unchecked, so step reaching new scope adds its mark here first.
  MARKS_TOKEN_RUN = ["${{ github.token }}", "secrets.GITHUB_TOKEN"]
    ## List each text that hands run token to step.
  KEY_TOKEN = "GH_TOKEN: ${{"
    ## Spell text that hands `gh` some token; which one, `MARKS_TOKEN_RUN` tells.
  DIRECTORY_ACTION* = ".github/actions/"  ## Name directory every action of this tree lives in.
  KEYS_USES = ["uses:", "- uses:"]  ## Spell key that names action, first in its step or not.
  OWNERS_TRUSTED = ["./", "actions/"]
    ## List openings of actions that name no commit: this tree, and GitHub's own.
  CHARACTERS_COMMIT = {'0'..'9', 'a'..'f'}  ## List digits of commit, as git writes it.
  COUNT_DIGITS_COMMIT = 40  ## Count digits of whole commit.
  KEY_CRON = "cron:"  ## Spell key that opens schedule of workflow.
  WEEKDAY_WEEKLY = "3"  ## Spell Wednesday, day of each weekly run, as `cron` counts from Sunday.
  PATH_CHECK = DIRECTORY_WORKFLOW & "check.yml"  ## Name workflow that holds merge gate.
  KEY_JOBS = "jobs:"  ## Spell line opening jobs of workflow, at column zero.
  WORD_JOBS = "jobs"  ## Spell word that each workflow with jobs holds, however it lays them out.
  KEY_CONTINUE = "continue-on-error:"  ## Spell key that turns failure of job or step into success.
  KEY_LIMIT = "timeout-minutes:"  ## Spell key that bounds time of job or step.
  MINUTES_LIMIT_DEFAULT = 360  ## Count minutes after which GitHub stops job that names no limit.
  JOB_GATE = "summarize"  ## Name job that branch protection requires for jobs whose names vary.
  JOBS_REQUIRED = ["check-commits", "check-scope"]
    ## List jobs that branch protection requires by name (CURATOR.md, repository settings).
  LINES_GATE = [
    "if: always()",
    "VERDICTS: >-",
    "case \"$VERDICTS\" in",
    "*failure*|*cancelled*) exit 1 ;;",
  ]
    ## List lines by which gate runs after failed job, reads each verdict, and fails on it.


func isTokenRunUsed(workflow: string): bool =
  ## Decide whether some step of workflow holds run token, by text of `MARKS_TOKEN_RUN`.
  for mark in MARKS_TOKEN_RUN:
    if mark in workflow: return true


func isTokenOtherHanded*(workflow: string): bool =
  ## Decide whether `gh` holds token other than run token in each step, so block binds no `gh` mark.
  KEY_TOKEN in workflow and not workflow.isTokenRunUsed


func scopesPermission*(workflow: string): Option[seq[string]] =
  ## Read scopes workflow's own top-level `permissions` block names; `none` when it has none.
  ##   Absent block and empty block differ.
  ##     Absent takes repository default, empty grants nothing, and only first is left alone.
  var
    scopes: seq[string]
    is_inside = false
  for line in workflow.splitLines:
    if line.startsWith(KEY_PERMISSIONS):
      is_inside = true
      continue
    if not is_inside: continue
    if line.len > 0 and line[0] notin {' ', '\t'}: break
    let s = line.strip
    if s.len == 0 or s.startsWith("#"): continue
    let named = s.split(':')[0].strip
    if named.len > 0 and named notin scopes: scopes.add named
  if is_inside: some(scopes) else: none(seq[string])


func textRun(workflow: string): string =
  ## Keep lines of workflow that run, dropping each comment and each `uses:` line.
  for line in workflow.splitLines:
    let s = line.strip
    if s.startsWith('#') or s.startsWith("uses:") or s.startsWith("- uses:"): continue
    result.add line & "\n"


func checkScopes*(path, workflow: string): seq[Finding] =
  ## Report scope workflow's steps use that its own `permissions` block leaves out.
  let granted = workflow.scopesPermission
  if granted.isNone: return
  let
    is_token_other = workflow.isTokenOtherHanded
    text_run = workflow.textRun
  var reported: seq[string]
  for (scope, mark) in MARKS_SCOPE:
    let text = if mark == MARK_CHECKOUT: workflow else: text_run
    if mark notin text or scope in granted.get or scope in reported: continue
    if mark != MARK_CHECKOUT and is_token_other: continue  # `gh` reaches by its own token
    reported.add scope
    result.add finding(
      path,
      0,
      Check.ScopesWorkflow,
      "Steps use `" & mark & "`, so `permissions` must grant `" & scope &
        "`; block is whole grant and scope left out is `none`; got `" &
        granted.get.join(", ") & "`.",
    )


func checkActions*(path, workflow: string): seq[Finding] =
  ## Report each action of third party that names tag or branch in place of exact commit.
  let lines: seq[string] = workflow.splitLines
  for i, line in lines:
    let s = line.strip
    for key in KEYS_USES:
      if not s.startsWith(key): continue
      let
        target = s[key.len .. ^1].split(" #")[0].strip(chars = Whitespace + {'"', '\''})
        commit = target.split('@', maxsplit = 1)[^1]
      if OWNERS_TRUSTED.anyIt(target.startsWith(it)): continue
      if commit.len == COUNT_DIGITS_COMMIT and commit.allIt(it in CHARACTERS_COMMIT): continue
      result.add finding(
        path,
        i + 1,
        Check.CommitAction,
        "Action of third party names exact commit, since tag can move to other code; got `" &
          target & "`.",
        help = "read action at commit of its release, then write that commit, version in comment",
      )


func schedules(workflow: string): seq[tuple[line: int, fields: seq[string]]] =
  ## Read fields of each `cron` of workflow, with line that holds it, comments dropped.
  let lines: seq[string] = workflow.splitLines
  for i, line in lines:
    let
      text = line.split('#')[0]
      at = text.find(KEY_CRON)
    if at < 0: continue
    let fields = text[at + KEY_CRON.len .. ^1].strip(chars = {' ', '\'', '"'}).splitWhitespace
    result.add (line: i + 1, fields: fields)


func isWeekly(fields: openArray[string]): bool =
  ## Decide whether fields of `cron` name one weekday, on each date of each month.
  fields.len == 5 and fields[2] == "*" and fields[3] == "*" and
    not fields[4].anyIt(it in {',', '-', '/', '*'})


func daysCron*(workflow: string): int =
  ## Read days between runs of workflow's first `cron`: 7 for one weekday, 1 for every day, else 0.
  let schedules = workflow.schedules
  if schedules.len == 0: return 0
  let fields = schedules[0].fields
  if fields.isWeekly: 7
  elif fields.len == 5 and fields[2..4].allIt(it == "*"): 1
  else: 0


func checkWindow*(path, workflow: string; days: int): seq[Finding] =
  ## Report workflow passing `--recent` whose `cron` interval is not `DAYS_RECENT`.
  if "--recent" notin workflow: return
  let read = workflow.daysCron
  if read != days:
    result.add finding(
      path,
      0,
      Check.WindowRecent,
      "Schedule and `DAYS_RECENT` name one window (CURATOR.md, duty 9); got `" & $read &
        "` days against `" & $days & "`.",
      help = "change both together",
    )


func checkWeekday*(path, workflow: string): seq[Finding] =
  ## Report each `cron` that names one weekday other than `WEEKDAY_WEEKLY`.
  for schedule in workflow.schedules:
    if not schedule.fields.isWeekly or schedule.fields[4] == WEEKDAY_WEEKLY: continue
    result.add finding(
      path,
      schedule.line,
      Check.DayWeekly,
      "Weekly workflow runs on Wednesday, `" & WEEKDAY_WEEKLY & "`; got `" &
        schedule.fields[4] & "`.",
      help = "write `" & WEEKDAY_WEEKLY & "`, so run ends before usage resets on Thursday",
    )


func jobs(workflow: string): seq[tuple[line: int, name, text: string]] =
  ## Read each job of workflow with its line and its text, comments dropped.
  ##   Indent of first job is that of each job, as YAML has it.
  var
    is_inside = false
    indent = 0
  let lines: seq[string] = workflow.splitLines
  for i, line in lines:
    let
      at = line.find(" #")
      s = (if at < 0: line else: line[0..<at]).strip(leading = false)
      depth = s.len - s.strip(trailing = false).len
    if s.len == 0 or s[depth] == '#': continue
    if depth == 0:
      is_inside = s == KEY_JOBS
      indent = 0
      continue
    if not is_inside: continue
    if indent == 0: indent = depth
    if depth == indent: result.add (i + 1, s.strip(chars = {' ', ':', '"', '\''}), "")
    elif result.len > 0: result[^1].text.add s & "\n"


func checkLimits*(path, workflow: string): seq[Finding] =
  ## Report each job that names no limit of time below that which GitHub sets by default.
  ##   Workflow that names jobs in layout that `jobs` cannot read is one finding, never silence.
  let jobs = workflow.jobs
  if jobs.len == 0 and workflow.splitLines.anyIt(WORD_JOBS in it.split('#')[0]):
    result.add finding(
      path,
      0,
      Check.LimitJob,
      "Check of limits reads no job of workflow; got none below `" & KEY_JOBS & "`.",
      help = "open jobs with `" & KEY_JOBS & "` alone on its line, at column zero",
    )
  for (line, name, text) in jobs:
    # Read keys of job itself, which stand at indent of its first, and never those of its steps.
    let
      indent = text.len - text.strip(trailing = false).len
      keys = text.splitLines.filterIt(it.len - it.strip(trailing = false).len == indent)
        .mapIt(it.strip)
      limits = keys.filterIt(it.startsWith(KEY_LIMIT)).mapIt(it[KEY_LIMIT.len .. ^1].strip)
    if keys.anyIt(it.startsWith(KEYS_USES[0])): continue  # Called workflow bounds its own jobs.
    if limits.len == 1 and limits[0].len in 1..3 and limits[0].allIt(it in Digits) and
      limits[0].parseInt in 1..<MINUTES_LIMIT_DEFAULT: continue
    result.add finding(
      path,
      line,
      Check.LimitJob,
      "Job names its limit of time, since GitHub stops one without it after " &
        $MINUTES_LIMIT_DEFAULT & " minutes; got `" & limits.join(", ") & "` for `" & name & "`.",
      help = "write `" & KEY_LIMIT & "` in job, well above its slowest run",
    )


func checkGate*(path, workflow: string): seq[Finding] =
  ## Report each way that failure of job would pass merge gate of its workflow.
  ##   Job that gate does not wait for, or whose verdict it never reads.
  ##     Job of `JOBS_REQUIRED` blocks merge by its own name, so gate leaves it out.
  ##   Job that continues on error, and gate that lacks line of `LINES_GATE`.
  ##   Workflow of gate with jobs and no gate read, so layout this reader misses is no silence.
  template report(said, echoed, hint: string) =
    ## Add finding of gate, which echoes job or line it names.
    result.add finding(
      path, 0, Check.GateWorkflow, said & "; got `" & echoed & "`.", help = hint
    )

  let
    jobs = workflow.jobs
    gates = jobs.filterIt(it.name == JOB_GATE)
  if gates.len == 0:
    if path == PATH_CHECK and KEY_JOBS in workflow:
      report(
        "Workflow holds no job `" & JOB_GATE & "`, which branch protection requires",
        jobs.mapIt(it.name).join(", "),
        "keep that job, at indent of each other job",
      )
    return

  # Hold gate to lines by which it fails, then each other job to gate.
  let lines = gates[0].text.splitLines.mapIt(it.strip)
  for line in LINES_GATE:
    if line in lines: continue
    report("Gate `" & JOB_GATE & "` lacks line by which failed job blocks merge", line, "add it")
  for (_, name, text) in jobs:
    if KEY_CONTINUE in text:
      report("Job continues on error, so its failure blocks no merge", name, "drop `" &
        KEY_CONTINUE & "`")
    if name == JOB_GATE or name in JOBS_REQUIRED: continue
    let verdict = name & "=${{ needs." & name & ".result }}"
    if "- " & name in lines and verdict in lines: continue
    report(
      "Gate `" & JOB_GATE & "` lists each other job in `needs` and in `VERDICTS`, or its " &
        "failure blocks no merge",
      name,
      "name job in both, or have Architect require it by name",
    )

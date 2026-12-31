## Replicate grant `permissions` block makes, and drive report step of `watch.yml` as runner does.
##   Scope left out of block is `none`, never left alone.
##   Report step runs its own `run` block under `bash -e`, as runner hands it over.
##   Step of `posts.yml` that reads role line runs so too, over post of each length.
##   Pattern that `nim.yml` and `npm.yml` look for runs over lines in form that koch prints.
##     `test_packages_node.nim` holds koch to that form for tools behind.
##     Fake `gh` and fake `sleep` stand first on `PATH`, so no call reaches GitHub.
##     Suite moves time itself, so no wait passes (Article IX.12).
##   Cost: drive needs `bash` and `jq`, and skips where either lacks or where fake cannot run.

{.experimental: "strictFuncs".}

import std/[json, options, os, osproc, sequtils, strtabs, strutils, tempfiles, unittest]
import ../../src/[checks, findings, packages_node, workflows]


const READS_RUNS = """
name: watch

permissions:
  contents: read
  issues: write

jobs:
  red:
    steps:
      - run: gh api "repos/$REPO/actions/runs/$RUN_ID"
"""
  ## Hold workflow reading runs and granting no `actions`, so read gets 403.
  ##   Block naming any scope sets `actions` to `none` rather than leaving it alone.

const  #  Locate report step of `watch.yml`, and hold fakes that drive it.
  DIRECTORY_WORKFLOWS = currentSourcePath().parentDir / "../../../../.github/workflows"
    ## Locate workflows of repository.
  PATH_WATCH = DIRECTORY_WORKFLOWS / "watch.yml"
  SCRIPT_GH = """#!/usr/bin/env bash
[ "${1:-}" = --probe ] && exit 0
state="$FAKE_STATE"
count=$(( $(cat "$state/count" 2>/dev/null || echo 0) + 1 ))
echo "$count" > "$state/count"
printf '%s %s\n' "$1" "${2:-}" >> "$state/calls"
fail=0
[ "${FAKE_FAIL_ALWAYS:-0}" = 1 ] && fail=1
[ "$count" = "${FAKE_FAIL_AT:-0}" ] && fail=1
refuse() {
  echo "GraphQL: Something went wrong while executing your query." >&2
  exit 1
}
case "$1 $2" in
  "api repos/"*)
    [ "$fail" = 1 ] && refuse
    if [[ "$2" == */jobs ]]; then
      echo '- `build`'
    else
      conclusion="${FAKE_CONCLUSION:-failure}"
      printf '{"conclusion": "%s", "html_url": "u", "run_number": 7,' "$conclusion"
      printf ' "head_sha": "0123456789", "display_title": "t", "name": "check"}\n'
    fi
    ;;
  "issue list")
    [ "$fail" = 1 ] && refuse
    filter=""
    while [ $# -gt 0 ]; do [ "$1" = --jq ] && filter="$2"; shift; done
    [ -f "$state/issues.json" ] || echo "[]" > "$state/issues.json"
    jq -r "$filter" "$state/issues.json"
    ;;
  "issue create" | "issue comment")
    [ "$fail" = 1 ] && [ "${FAKE_FAIL_LANDS:-0}" != 1 ] && refuse
    if [ "$2" = create ]; then
      body=""
      while [ $# -gt 0 ]; do [ "$1" = --body ] && body="$2"; shift; done
      printf '%s' "$body" > "$state/body"
      [ -f "$state/issues.json" ] || echo "[]" > "$state/issues.json"
      jq --arg body "$body" '. + [{number: 41, body: $body}]' "$state/issues.json" \
        > "$state/issues.next"
      mv "$state/issues.next" "$state/issues.json"
      echo create >> "$state/reports"
    else
      echo "comment $3" >> "$state/reports"
    fi
    [ "$fail" = 1 ] && refuse
    echo "https://github.com/o/r/issues/41"
    ;;
  *)
    echo "fake gh: no answer for: $*" >&2
    exit 2
    ;;
esac
"""
    ## Answer each call of report step from files of `FAKE_STATE`, and fail where suite asks.
    ##   Open issues are JSON, and list answers with `--jq` filter of step itself.
    ##   Failed call prints start of what GitHub printed on 2026-11-25, and exits 1.
    ##   Issue call that lands acts before it fails, as call whose reply is lost does.
  SCRIPT_SLEEP = "#!/usr/bin/env bash\necho \"$1\" >> \"$FAKE_STATE/sleeps\"\n"
    ## Record each wait, and wait for nothing.
  COUNT_CALLS = 4  ## Count `gh` calls of report that fails nowhere: run, jobs, issues, report.
  MARKER_CHECK = "<!-- watch:red:check -->"  ## Mark issue of `check`, whose run fake reads.
  MARKER_LEDGER = "<!-- watch:red:ledger -->"  ## Mark issue of `ledger`, which `check` never finds.
  PATH_POSTS = DIRECTORY_WORKFLOWS / "posts.yml"
    ## Locate workflow that answers post with no role line.
  SCRIPT_SED = """#!/usr/bin/env bash
"$FAKE_SED" "$@" || exit
while printf '\n'; do :; done
exit 4
"""
    ## Write what `sed` writes, then blank lines until reader closes, then exit 4 as `sed` did.
  LINE_ROLE = "**Role:** curator"  ## Open post with role line.
  LENGTHS_POST = [0, 12_963, 60_000]  ## Count characters after role line: none, case, near cap.

type  #  Define what one drive of report step leaves behind.
  Trace = object
    code: int
    body, output: string
    calls, reports, sleeps: seq[string]


func scriptReport(workflow: string): string =
  ## Cut `run` block of report step from workflow, dedented as runner hands it to `bash -e`.
  ##   Workflow holds one block scalar, so first `run: |` opens report step.
  var
    lines: seq[string]
    indent = -1
  for line in workflow.splitLines:
    let depth = line.len - line.strip(trailing = false).len
    if indent < 0:
      if line.strip == "run: |": indent = depth
      continue
    if line.strip.len > 0 and depth <= indent: break
    lines.add line
  lines.join("\n").dedent


proc readEntries(path: string): seq[string] =
  ## Read each line that fake wrote to file, or none where it wrote none.
  if not fileExists(path): return
  readFile(path).splitLines.filterIt(it.len > 0)


proc isDrivable(): bool =
  ## Tell whether machine drives report step: `bash` and `jq` stand, and fake runs.
  ##   Gap: Windows runs no fake by its first line, and runner of `watch` is Linux alone.
  if hostOS == "windows" or findExe("bash").len == 0 or findExe("jq").len == 0: return false
  let bin = createTempDir("watch_probe_", "")
  defer: removeDir(bin)
  writeFile(bin / "gh", SCRIPT_GH)
  setFilePermissions(bin / "gh", {fpUserRead, fpUserWrite, fpUserExec})
  execCmdEx(quoteShellCommand([bin / "gh", "--probe"])).exitCode == 0


proc drive(
  script: string,
  fail_at = 0,
  conclusion = "failure",
  marker_standing = "",
  should_fail_always = false,
  should_land = false,
): Trace =
  ## Run report step under `bash -e`, as runner does, with fake `gh` and `sleep` first on `PATH`.
  ##   `fail_at` names call that fails, counted from 1 over every attempt, and 0 fails none.
  ##   `marker_standing` opens issue 41 with that marker first, and empty opens none.
  ##   `should_land` lets failed issue call act first, as call whose reply is lost does.

  # Lay out fakes, step and issue that stands, in directory of their own.
  let
    state = createTempDir("watch_", "")
    bin = state / "bin"
  createDir(bin)
  for (name, script_fake) in [("gh", SCRIPT_GH), ("sleep", SCRIPT_SLEEP)]:
    writeFile(bin / name, script_fake)
    setFilePermissions(bin / name, {fpUserRead, fpUserWrite, fpUserExec})
  writeFile(state / "step.sh", script)
  if marker_standing.len > 0:
    writeFile(state / "issues.json", $(%*[{"number": 41, "body": marker_standing & "\n"}]))

  # Hand step environment of runner, and fakes their orders.
  let environment = newStringTable(modeCaseSensitive)
  for key, value in envPairs(): environment[key] = value
  environment["PATH"] = bin & PathSep & getEnv("PATH")
  environment["FAKE_STATE"] = state
  environment["FAKE_FAIL_AT"] = $fail_at
  environment["FAKE_FAIL_ALWAYS"] = $ord(should_fail_always)
  environment["FAKE_FAIL_LANDS"] = $ord(should_land)
  environment["FAKE_CONCLUSION"] = conclusion
  environment["GH_TOKEN"] = "fake"
  environment["REPO"] = "o/r"
  environment["RUN_ID"] = "5"

  # Run step, then read back what it left.
  let (output, code) =
    execCmdEx(quoteShellCommand(["bash", "-e", state / "step.sh"]), env = environment)
  checkpoint(output)
  result = Trace(
    code: code,
    body: if fileExists(state / "body"): readFile(state / "body") else: "",
    output: output,
    calls: readEntries(state / "calls"),
    reports: readEntries(state / "reports"),
    sleeps: readEntries(state / "sleeps"),
  )
  removeDir(state)


proc drivePost(script, body: string): tuple[code: int, reports: seq[string]] =
  ## Run role-line step of `posts.yml` on post, with fake `gh` and `sed` first on `PATH`.
  ##   Fake `sed` outlives its reader, as `sed` of runner did on long post.

  # Lay out fakes and step in directory of their own.
  let
    state = createTempDir("posts_", "")
    bin = state / "bin"
  createDir(bin)
  for (name, script_fake) in [("gh", SCRIPT_GH), ("sed", SCRIPT_SED)]:
    writeFile(bin / name, script_fake)
    setFilePermissions(bin / name, {fpUserRead, fpUserWrite, fpUserExec})
  writeFile(state / "step.sh", script)

  # Hand step environment of runner, with post as event carries it.
  let environment = newStringTable(modeCaseSensitive)
  for key, value in envPairs(): environment[key] = value
  environment["FAKE_SED"] = findExe("sed")
  environment["PATH"] = bin & PathSep & getEnv("PATH")
  environment["FAKE_STATE"] = state
  environment["BODY"] = body
  environment["KIND"] = "issue_comment"
  environment["GH_TOKEN"] = "fake"
  environment["REPO"] = "o/r"
  environment["NUMBER"] = "41"

  # Run step, then read back each comment it made.
  let (output, code) =
    execCmdEx(quoteShellCommand(["bash", "-e", state / "step.sh"]), env = environment)
  checkpoint(output)
  result = (code, readEntries(state / "reports"))
  removeDir(state)


template whereDrivable(body: untyped) =
  ## Run body where machine drives report step, and skip it elsewhere (Article IX.9).
  if not isDrivable(): skip()
  else: body



suite "Workflows":
  test "a scope the block leaves out is none, so using it is a finding":
    let found = checkScopes(".github/workflows/watch.yml", READS_RUNS)
    check found.len == 1
    check found[0].path == ".github/workflows/watch.yml"
    check "actions" in found[0].brief
    check found.anyIt(it.rule == "koch.workflow-scopes")
    # Message names what it read, so reader is not left guessing which scopes were granted.
    check "contents, issues" in found[0].brief


  test "granting it clears the finding, and nothing else changes":
    let granted = READS_RUNS.replace("permissions:\n", "permissions:\n  actions: read\n")
    check checkScopes(".github/workflows/watch.yml", granted).len == 0


  test "each scope is reported once, however many steps reach for it":
    let twice = READS_RUNS & "      - run: gh run view \"$RUN_ID\"\n"
    check checkScopes("w.yml", twice).len == 1  # two marks, one scope, one finding


  test "a workflow declaring no block is left alone, since that is a decision":
    # Absent block takes repository default; empty block grants nothing. Only first
    #   is somebody's choice rather than drift, so only second is read.
    const blockless = "name: check\n\njobs:\n  a:\n    steps:\n      - run: gh issue list\n"
    check blockless.scopesPermission.isNone
    check checkScopes("check.yml", blockless).len == 0
    const empty = "name: c\n\npermissions:\n\njobs:\n  a:\n    steps:\n      - run: gh issue x\n"
    check empty.scopesPermission == some(newSeq[string]())
    check checkScopes("check.yml", empty).len == 1  # empty block grants nothing at all


  test "the block ends where indenting does, so later keys are not read as scopes":
    const after = """
permissions:
  contents: read

jobs:
  a:
    steps:
      - run: gh issue list
"""
    check after.scopesPermission == some(@["contents"])  # `jobs` and `a` are not scopes
    check checkScopes("w.yml", after).len == 1  # `gh issue` still wants `issues`


  test "a job-level block is left to its job, since only column zero is the whole grant":
    const nested = "name: x\n\njobs:\n  a:\n    permissions:\n      issues: write\n"
    check nested.scopesPermission.isNone


  test "listing pull requests wants `pull-requests`, which no other mark reaches":
    # `gh pr` is its own reach: `issues` does not cover it.
    #   So block granting only that loses it to `none`, and workflow listing pull requests gets 403.
    const listing = """
name: sweep

permissions:
  actions: read
  issues: write

jobs:
  a:
    steps:
      - run: gh pr list --state open --json number,isDraft
"""
    let found = checkScopes(".github/workflows/sweep.yml", listing)
    check found.len == 1
    check "pull-requests" in found[0].brief
    check "actions, issues" in found[0].brief  # names what was granted
    let granted = listing.replace("  issues: write\n", "  issues: write\n  pull-requests: read\n")
    check checkScopes(".github/workflows/sweep.yml", granted).len == 0


  test "a step that runs `gh` as a stored secret reaches by that secret, not the block":
    # Run token cannot convert pull request to draft, so `draft.yml` hands `gh` stored secret.
    #   Block then grants nothing, and that is right rather than drift.
    const secret = """
name: draft

permissions: {}

jobs:
  a:
    steps:
      - env:
          GH_TOKEN: ${{ secrets.ADMIN_TOKEN }}
        run: gh pr ready "$NUMBER" --undo
"""
    check secret.isTokenOtherHanded
    check checkScopes("draft.yml", secret).len == 0
    let run_token = secret.replace("secrets.ADMIN_TOKEN", "github.token")
    check not run_token.isTokenOtherHanded
    check checkScopes("draft.yml", run_token).len == 1  # same step with run token wants grant
    # Run token spelled as secret is still run token, so block still binds.
    check not secret.replace("secrets.ADMIN_TOKEN", "secrets.GITHUB_TOKEN").isTokenOtherHanded


  test "a token minted in a step is not the run token either, so the block binds no `gh` mark":
    # `draft.yml` mints token of GitHub App in step, since fine-grained token is refused too.
    const minted = """
name: draft

permissions: {}

jobs:
  a:
    steps:
      - id: token
        uses: actions/create-github-app-token@v2
      - env:
          GH_TOKEN: ${{ steps.token.outputs.token }}
        run: gh pr ready "$NUMBER" --undo
"""
    check minted.isTokenOtherHanded
    check checkScopes("draft.yml", minted).len == 0


  test "a `uses:` line and a comment call nothing, so neither wants a scope of `gh`":
    # Case: `uses: ./.github/actions/setup-nim` in `check.yml` read as call of Actions API.
    #   So it wanted `actions` (branch `curator/nim-cache`, 2026-12-17).
    #   `uses:` line names action, never endpoint, and comment runs nothing.
    const local = """
name: check

permissions:
  contents: read

jobs:
  a:
    steps:
      - uses: actions/checkout@v7
      # Install compiler through `.github/actions/setup-nim`; `gh run view` shows its log.
      - if: matrix.kind == 'version'
        uses: ./.github/actions/setup-nim
      - uses: owner/actions/step@v1
"""
    check checkScopes("check.yml", local).len == 0
    # Same mark on line that runs still wants its scope.
    let calling = local & "      - run: gh api \"repos/$REPO/actions/runs/$RUN_ID\"\n"
    check checkScopes("check.yml", calling).len == 1
    check "actions" in checkScopes("check.yml", calling)[0].brief
    # Checkout stands on its `uses:` line, so block dropping `contents` is still finding.
    let bare = local.replace("  contents: read\n", "  issues: write\n")
    check checkScopes("check.yml", bare).len == 1
    check "`contents`" in checkScopes("check.yml", bare)[0].brief


  test "weekly schedule and DAYS_RECENT name one window":
    # Window is named twice, as cron and as constant, so change of one alone is finding.
    const weekly =
      "on:\n  schedule:\n    - cron: '0 6 * * 3'\njobs:\n  a:\n    run: koch --recent\n"
    check weekly.daysCron == 7
    check checkWindow("check.yml", weekly, 7).len == 0
    check "got `7` days against `1`" in checkWindow("check.yml", weekly, 1)[0].brief
    check checkWindow("check.yml", weekly, 1).anyIt(it.rule == "koch.recent-window")
    check weekly.replace("* * 3", "* * *").daysCron == 1
    check weekly.replace("* * 3", "* * 1-5").daysCron == 0  # shape untaught reads as 0
    check weekly.replace("* * 3", "1 * *").daysCron == 0  # monthly run is no daily one
    check weekly.replace("* * 3", "* * * 4").daysCron == 0  # six fields are no schedule
    check checkWindow("ledger.yml", weekly.replace("--recent", ""), 1).len == 0  # no window


  test "each weekly schedule names Wednesday, as digit alone":
    # Usage of delegates resets on Thursday, so each weekly run ends before it (#1697).
    # Domain is small, so each value of field is enumerated, seventh day as second Sunday.
    func workflow(crons: openArray[string]): string =
      ## Build workflow with each schedule of `crons`, in order.
      result = "on:\n  schedule:\n"
      for cron in crons: result.add "    - cron: '" & cron & "'\n"
    for day in 0..7:
      let found = checkWeekday("nim.yml", workflow(["17 5 * * " & $day]))
      check found.len == ord(day != 3)
      for f in found: check (f.rule, f.line) == ("koch.weekly-day", 3)
    check "got `WED`" in checkWeekday("nim.yml", workflow(["17 5 * * WED"]))[0].brief
    # Schedule after first one is read too, and at its own line.
    check checkWeekday("a.yml", workflow(["0 6 * * 3", "0 6 * * 1"])).mapIt(it.line) == @[4]
    check checkWeekday("a.yml", "    - cron: \"0 6 * * 3\"\n").len == 0  # either quote
    # Each other form names no one weekday of each week, so it goes unread.
    for days in ["* * *", "* * 1-5", "* * 1,4", "1 * 1", "* 1 1", "* * 1 4"]:
      check checkWeekday("a.yml", workflow(["0 6 " & days])).len == 0
    check checkWeekday("a.yml", "# Old day was `cron: '0 6 * * 1'`.\n").len == 0
    # Comment after schedule leaves its fields as they are.
    check checkWeekday("a.yml", "    - cron: '0 6 * * 1'  # Monday.\n").len == 1
    check "    - cron: '0 6 * * 1'  # Monday.\n".daysCron == 7



suite "Limit of time":
  const text_jobs = """
name: x

jobs:
  # Comment of job.
  first:
    runs-on: x
    timeout-minutes: 10
    steps:
      - run: a

  second:
    timeout-minutes: 45  # Slowest run took 15 min.
    runs-on: x

env:
  other: x
"""
    ## Hold workflow of two jobs, each with limit of its own, and one key after them.


  func unlimited(workflow: string): seq[tuple[line: int, echoed: string]] =
    ## Read line of each finding on limits, with what it echoes.
    for f in checkLimits("x.yml", workflow):
      doAssert f.rule == "koch.job-limit"
      result.add (f.line, f.message.split("got ")[^1])


  test "each job names limit, and job that names none is finding at its line":
    check unlimited(text_jobs).len == 0
    check unlimited(text_jobs.replace("  ", "    ")).len == 0  # Four spaces to level.
    check unlimited(text_jobs.replace("    timeout-minutes: 10\n", "")) == @[(5, "`` for `first`.")]
    check unlimited(text_jobs.replace("    timeout-minutes: 45", "    # x")) ==
      @[(11, "`` for `second`.")]
    check unlimited("name: x\n").len == 0  # No job.
    check unlimited("jobs:\n  a:\n").len == 1  # Job with no key.


  test "limit of step bounds no job, and limit is whole number below default of GitHub":
    let step = text_jobs.replace("    timeout-minutes: 10\n", "")
      .replace("      - run: a\n", "      - run: a\n        timeout-minutes: 10\n")
    check unlimited(step) == @[(5, "`` for `first`.")]
    # Domain: each end of range, and form that holds no number.
    for good in ["1", "359"]:
      check unlimited(text_jobs.replace(" 10\n", " " & good & "\n")).len == 0
    for bad in ["0", "360", "1000", "99999999999999999999", "-5", "1.5", "${{ inputs.limit }}", ""]:
      check unlimited(text_jobs.replace(" 10\n", " " & bad & "\n")) ==
        @[(5, "`" & bad & "` for `first`.")]
    let twice = text_jobs.replace(" 10\n", " 10\n    timeout-minutes: 20\n")
    check unlimited(twice) == @[(5, "`10, 20` for `first`.")]  # GitHub refuses key named twice.


  test "workflow whose jobs this reader cannot read is finding, and never silence":
    # Domain: each form of key `jobs` that YAML takes beside one that tree uses.
    for text in ["\"jobs\":\n  a:\n    runs-on: x\n", "jobs :\n  a:\n    runs-on: x\n",
      "jobs: {a: {runs-on: x}}\n", "  jobs:\n    a:\n      runs-on: x\n"]:
      let found = checkLimits("x.yml", text)
      check found.mapIt((it.rule, it.line)) == @[("koch.job-limit", 0)]
      for f in found: check "reads no job" in f.brief
    check checkLimits("x.yml", "name: x  # Holds no jobs.\n").len == 0  # Comment names no job.


  test "job that calls workflow takes no limit, and step that uses action is no such job":
    let called = "jobs:\n  a:\n    uses: ./.github/workflows/b.yml\n"
    check unlimited(called).len == 0
    check unlimited("jobs:\n  a:\n    steps:\n      - uses: actions/checkout@v7\n").len == 1



suite "Watch":
  test "one failed call of GitHub at any place delays the report, and never loses it":
    # Case: run 45649185975 stopped on "GraphQL: Something went wrong" on 2026-11-25 (#1401).
    #   So red run of `head` opened no issue.
    # Domain is small, so each call that can fail is enumerated, with and without issue standing.
    #   Issue call that lands and still fails repeats on retry: cost of retry of whole report.
    whereDrivable:
      let script = readFile(PATH_WATCH).scriptReport
      for marker_standing in ["", MARKER_CHECK]:
        for fail_at in 1..COUNT_CALLS:
          for should_land in [false, true]:
            let trace = drive(
              script,
              fail_at = fail_at,
              marker_standing = marker_standing,
              should_land = should_land
            )
            check trace.code == 0
            check trace.sleeps == @["30"]  # one retry, after first wait of backoff
            check trace.reports.countIt(it == "create") == ord(marker_standing.len == 0)
            check trace.reports.len == 1 + ord(should_land and fail_at == COUNT_CALLS)


  test "an error that lasts fails the job after three attempts, 30 s and then 60 s apart":
    whereDrivable:
      let trace = drive(readFile(PATH_WATCH).scriptReport, should_fail_always = true)
      check trace.code != 0
      check trace.sleeps == @["30", "60"]  # backoff doubles each wait, as `GUIDE.md` waits
      check trace.calls.len == 3  # each attempt fails at its first call, read of run
      check trace.reports.len == 0


  test "a run that is not red reports nothing, and waits for nothing":
    whereDrivable:
      let script = readFile(PATH_WATCH).scriptReport
      for conclusion in ["success", "skipped"]:
        let trace = drive(script, conclusion = conclusion)
        check trace.code == 0
        check trace.reports.len == 0
        check trace.sleeps.len == 0


  test "a run that something stopped is red too, as one whose job passed its limit of time":
    # Case: run 51070587340 concluded `cancelled` once its `drive` passed 30 min on 2026-12-22.
    whereDrivable:
      let workflow = readFile(PATH_WATCH)
      for conclusion in ["failure", "cancelled", "timed_out", "startup_failure"]:
        let trace = drive(workflow.scriptReport, conclusion = conclusion)
        check trace.code == 0
        check trace.reports == @["create"]
      # Condition of job stands outside step, so its text is held here: it lets those runs in.
      for quiet in ["success", "skipped"]:
        check "github.event.workflow_run.conclusion != '" & quiet & "'" in workflow
      check "workflow_run.conclusion ==" notin workflow


  test "a report finds the open issue of its own workflow, and never that of another":
    # Filter of step itself picks issue, so issue that failed try opened is found by its marker.
    whereDrivable:
      let
        script = readFile(PATH_WATCH).scriptReport
        fresh = drive(script)
      check fresh.code == 0
      check fresh.reports == @["create"]
      check fresh.body.startsWith(MARKER_CHECK)  # next red run of `check` finds it by this
      check fresh.calls.len == COUNT_CALLS
      check fresh.sleeps.len == 0
      check drive(script, marker_standing = MARKER_CHECK).reports == @["comment 41"]
      # Red `ledger` never hides red `check`, so issue of other workflow takes no comment.
      check drive(script, marker_standing = MARKER_LEDGER).reports == @["create"]



suite "Posts":
  test "a post that opens with its role line passes at each length, and one with none fails":
    # Case as found (#1526): `sed` of step wrote into pipe that `awk` closed, and exited 4.
    #   Comment of 12,963 characters lost that race on runner; none lost it here in 100 runs.
    #   So fake `sed` writes until its reader closes, then exits 4, and race is lost each time.
    whereDrivable:
      let script = readFile(PATH_POSTS).scriptReport
      for length in LENGTHS_POST:
        let body = LINE_ROLE & "\n\n" & 'x'.repeat(length)
        check drivePost(script, body) == (0, newSeq[string]())  # no comment answers it
      for body in ["Text alone.", "\n  \n" & 'x'.repeat(LENGTHS_POST[^1])]:
        check drivePost(script, body) == (0, @["comment 41"])  # one comment answers it
      check drivePost(script, "<!-- mark -->\n" & LINE_ROLE).reports.len == 0  # comment first



suite "Identifiers":
  test "workflow finds each finding by its identifier, and takes crash of koch for none":
    # Workflow once looked for words of closing sentence, which XIII.2 leaves to reader.
    #   Domain: rule of each finding of subcommand that workflow runs, other lines of koch, and
    #       crash.
    proc isFound(pattern, line: string): bool =
      ## Decide whether workflow finds line, by `grep` of its step.
      execCmdEx("grep -Eq " & quoteShell(pattern), input = line & "\n").exitCode == 0

    whereDrivable:
      for (name, rules) in [
        ("nim.yml", @[Check.PinChecker, Check.ReleaseChecker, Check.SeriesNewer]),
        ("npm.yml", @[Check.PackageAdvised]),
      ]:
        let
          workflow = readFile(DIRECTORY_WORKFLOWS / name)
          pattern = workflow.split("identified='")[1].split("'")[0]
        for rule in rules:
          check pattern.isFound(finding("a/b", 0, rule, "Pin lags; got `1` against `2`.").toLine)
          check pattern.isFound(finding("a/b", 7, rule, "Pin lags; got `1` against `2`.").toLine)
        for other in [
          "1 finding in 1 file: 1 manual.",
          NOTE_BEHIND & ": Dev dependencies behind latest release:",
          "Latest release of Nim 2.4 that nim-lang.org serves: `2.4.4`.",
          "/home/runner/koch.nim(836) koch", "Error: unhandled exception: koch: x [OSError]",
        ]:
          checkpoint name & ": " & other
          check not pattern.isFound(other)


  test "issue of npm leaves out lines of tools behind, by identifier above them":
    whereDrivable:
      let
        program = readFile(DIRECTORY_WORKFLOWS / "npm.yml").split("finding=\"$(awk '")[1]
          .split("'")[0]
        kept = [
          "Advisories that npm names in `a`:", "  `lodash`, high:", "1 finding in 1 file: 1 manual."
        ]
        behind = [NOTE_BEHIND & ": Tools behind:", "  `a`: locks `1` against `2`.",
          "  `b`: locks `1` against `3`."].join("\n")
        text = [behind, kept[0], kept[1], behind, kept[2]].join("\n") & "\n"
      check execCmdEx("awk " & quoteShell(program), input = text).output.strip.splitLines == @kept


suite "Merge gate":
  const
    path_check = ".github/workflows/check.yml"  ## Name workflow that holds merge gate.
    text_gate = """
name: check

jobs:
  # Comment of job.
  list-projects:
    outputs:
      drive: x
  test:
    needs: list-projects
  test-windows:
    runs-on: windows-latest
  check-scope:
    steps:
      - run: nim r koch check-scope
  check-commits:
    steps:
      - run: nim r koch check-commits

  summarize:
    needs:
      - list-projects
      - test
      - test-windows
    if: always()
    steps:
      - env:
          VERDICTS: >-
            list-projects=${{ needs.list-projects.result }}
            test=${{ needs.test.result }}
            test-windows=${{ needs.test-windows.result }}
        run: |
          case "$VERDICTS" in
            *failure*|*cancelled*) exit 1 ;;
          esac

env:
  other-key: x
"""
      ## Hold smallest workflow whose gate stands for each job, with one key after its jobs.


  func gated(workflow: string): seq[string] =
    ## Read what each finding of gate echoes, each under rule of gate.
    for f in checkGate(path_check, workflow):
      doAssert f.rule == "koch.workflow-gate"
      result.add f.message.split("got `")[^1].split("`")[0]


  test "gate that waits for each job and reads each verdict is clean, in each layout":
    check gated(text_gate).len == 0
    check gated(text_gate.replace("jobs:\n", "jobs:  # All.\n")).len == 0
    check gated(text_gate.replace("  test:\n", "  \"test\":  # Suites.\n")).len == 0
    check gated(text_gate.replace("      - test\n", "      - test  # Suites.\n")).len == 0
    check gated(text_gate.replace("  ", "    ")).len == 0  # Four spaces to level.


  test "job that gate does not wait for, or whose verdict it never reads, is finding":
    const
      need = "      - test\n"
      verdict = "            test=${{ needs.test.result }}\n"
      added = "  check-new:\n    runs-on: x\n  check-old:\n    runs-on: x\n  test:\n"
    for text in [text_gate, text_gate.replace("  ", "    ")]:  # Each indent.
      let deep = text != text_gate
      for lost in [need, verdict]:
        let line = if deep: lost.replace("  ", "    ") else: lost
        check line in text
        check gated(text.replace(line, "")) == @["test"]
    check gated(text_gate.replace("  test:\n", added)) == @["check-new", "check-old"]


  test "gate that would pass failed job is finding, and so is job that continues on error":
    # Domain: each line by which gate fails, dropped; key on job; and gate that no reader finds.
    for line in [
      "if: always()", "VERDICTS: >-", "case \"$VERDICTS\" in", "*failure*|*cancelled*) exit 1 ;;"
    ]:
      check line in text_gate
      check gated(text_gate.replace(line, "x")) == @[line]
    check gated(text_gate.replace("  test:\n", "  test:\n    continue-on-error: true\n")) ==
      @["test"]
    check gated(text_gate.replace("  summarize:", "  summary:")).len == 1
    check checkGate("other.yml", text_gate.replace("  summarize:", "  summary:")).len == 0


  test "action of third party names exact commit, and that of GitHub or of this tree may not":
    const commit = "ffdfa74c59695df1548c2048caf44dc1c60220a3"
    proc used(target: string): seq[string] =
      ## Read what each finding echoes, for step that uses target in each layout of step.
      for step in ["      - uses: " & target & "\n", "        uses: " & target & "\n"]:
        for f in checkActions(".github/actions/x/action.yml", "runs:\n  steps:\n" & step):
          doAssert f.rule == "koch.action-commit" and f.line == 3
          result.add f.brief.split("got `")[^1].split("`")[0]
    check used("a/b@" & commit).len == 0
    check used("a/b@" & commit & "  # v2.5.2").len == 0  # version stays readable beside it
    check used("\"a/b/c@" & commit & "\"").len == 0  # quoted, and in folder of repository
    for loose in ["a/b@v2", "a/b@main", "a/b", "a/b@" & commit[0 .. 6], "a/b@" & commit & "0",
      "docker://a/b:3", "a/b@" & commit.replace('f', 'F')]:
      check used(loose) == @[loose, loose]  # tag, branch, nothing, short, long, image, case
    check used("actions/checkout@v7").len == 0  # GitHub's own, whose runner runs all of it
    check used("./.github/actions/setup-nim").len == 0  # read on this tree
    check used("actions-other/checkout@v7").len == 2  # account is whole word
    check used("a/actions/b@v2").len == 2  # account opens target
    check used("a/b@v2  # " & commit).len == 2  # comment pins nothing
    let several = "- uses: actions/checkout@v7\n- uses: a/b@v2\n- uses: a/c@v3\n"
    check checkActions("x.yml", several).mapIt(it.line) == @[2, 3]  # each step is read
    check checkActions("x.yml", "# uses: a/b@v2\n").len == 0  # comment runs nothing

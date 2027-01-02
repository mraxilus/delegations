## Drive every check of repository from one compiled program, as Nim's own `koch` does.
##   Build once with `nim c koch`, then `./koch <subcommand>`.
##   Or `nim r koch <subcommand>`, which rebuilds when sources changed, then runs (Article IX.6).
##     Warm run costs ~0.1 s.
##   `USAGE` names every subcommand and option with its effect, and `./koch` alone prints it.
##     Command line that koch refuses prints usage, then reason (`command.nim`), which stays on
##         screen so.
##     `checker.nim` holds usage, dispatch and CURATOR.md table to one subcommand set, so no fourth
##     copy lives here.
##
##   Subcommand names action and its object.
##     `check` runs every check pull request runs but `check-role`.
##     Each `check-<object>` runs one of them.
##     Other subcommands act (`test`, `drive`, `fix`, `fetch-*`, `stamp`) or print (`list-*`).
##     CI job running subcommand carries subcommand's name, so red job names command to run locally.
##   Subcommand of one project is that project's own, in its `tools/build.nim`.
##     Koch names subcommand and selects projects carrying it, and holds none of what it does.
##     `check-types` runs project's `types`, `drive` its `drive`, `head` its `head`, and
##         `list-packages` its `system`, and with `--windows` its `system-windows` too.
##     Koch learns which projects carry `drive`, `head` and those two by reading that build script's
##         own dispatch.
##     Koch learns which carry `types` by node manifest beside its lock.
##     Koch never learns them from list.
##   `head` is no `check-` subcommand, and `check` never runs it.
##     Its verdict varies with outside reference rather than with code.
##     So `head.yml` runs it daily, and merge waits on none.
##     `releases` is none either, for same reason: it asks nim-lang.org, and `nim.yml` runs it.
##     `merges` is none either: it asks origin for heads, and delegate runs it (`merges.nim`).
##   `check-types` runs on checker's compiler and `drive` on project's own.
##     Each runs on that compiler because type check compiles no project code and drive does.
##       Drive builds page through JS backend.
##     So `drive` is planned like `test`, through `list-projects --drive`, and reaches CI as matrix.
##     Program for Windows reaches CI so too, through `--windows`, and `check` never runs it.
##   `check-package` runs on checker's compiler, whatever project pins (`package.nim`).
##   Subcommand taking projects reads first of these that applies:
##     Named one.
##     `--recent` window.
##     `--all`.
##     Those whose code changed against base.
##   Subcommand refuses option or argument it does not read, with usage and exit 2.
##     So typo never passes as input nothing reads.
##     Exit: 0 clean, 1 findings, 2 usage error.
##   Each subcommand that reports prints each finding and note through renderer of crier (STYLE.md
##       §3).
##     Terminal form, with text of its line from disk, where stdout is terminal, else one line each.
##     `--form` forces either, and koch of merge takes it too.
##     Color shows at terminal alone (`output`).
##       `NO_COLOR` set to any text drops it, and so does `TERM` of `dumb` (`isColored` of crier).
##     Rewrite of `fix` prints as row (STYLE.md §3).
##       One line each in pipe, grouped by file and rule at terminal.
##   `check-role` reads pull request rather than tree.
##     So runner hands it two inputs through env:
##       `ROLE_BODY` from event payload.
##       `ROLE_LABELS` from API as JSON array of label names.
##     So `check` leaves it out: local run has no pull request to read.
##
##   `check` runs suites only of projects whose code changed (CURATOR.md duty 11).
##     It does so since static pass is cheap next to suites that compile and test
##         (`curator/overseer/PROVENANCE.md`, Figures).
##     Push run on `main` and weekly run do same against their own base.
##       So nothing runs suites of every project.
##       `check-package` alone compiles every project, since sibling breaks one that never changed.
##     Matrix runs each on its own pin, as `check` does locally.
##       `compilers.nim` of knoller serves each changed project's pin from PATH, cache or fetch.
##         So which compiler PATH holds decides nothing.
##   `check` judges clean checkout lacking base as merged with it, as runner judges merge ref
##       (`merge.nim`).
##     It judges by koch of that merge, in second tree under git dir.
##     Drift, branch name and mark read checkout itself.
##     Detached HEAD, as second tree holds, records no mark.
##
##   Each subcommand first points git at `.githooks` (`setPathHooks` of `tree.nim`).
##     So each harness running koch gets git hooks.
##     `setPathHooks` reads first, prints nothing, and fails no subcommand.
##   Rejected: subcommand of its own for it.
##     It reaches only harness following instruction, and adds subcommand to table, usage text and
##         dispatch.
##
##   Rejected: make (second toolchain, recipe tabs, untested glue).
##   Rejected: NimScript tasks, for these costs:
##     Compiler VM subset.
##     Script loaded on every compile.
##     Task names shadow compiler commands.
##     Untestable.
##   Chosen: compiled program, as Nim's repository builds with `koch`.
##   Rejected: subcommand and object as two words (`koch check files`).
##     It puts second dispatch inside first and makes project argument third.
##     Hyphen keeps one word per subcommand.
##   Cost: root file outside any project.
##     Every check it drives is library module under `curator/overseer/src`, tested there.
##     This file holds dispatch only.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, options, os, sequtils, sets, strutils, tables, terminal, times]
import ./curator/overseer/src/[
  asks,
  assets,
  base,
  command,
  commits,
  costs,
  domains,
  downloads,
  findings,
  findings_log,
  fixes,
  groups,
  homes,
  hooks,
  importers,
  lags,
  merge,
  merges,
  overseer,
  package,
  packages_node,
  plan,
  projects,
  releases,
  role,
  schemas,
  scope,
  sections_kept,
  symbols,
  tree,
]
import ./curator/crier/src/crier
import ./curator/knoller/src/knoller
import ./curator/knower/src/knower


const USAGE = """
Usage: koch <subcommand> [project | file...] [options]

Subcommands:
  check          every check of pull request but check-role; quick first, stopping on own finding
  check-files    static checks over every file git lists; compiles nothing
  check-package  each project alone beside rest of tree, as importer of repository compiles it
  check-costs    what probes of changed projects and their importers cost machine, against base
  check-types    npm ci, then project's own `types` subcommand, where node manifest sits
  check-scope    branch name, and every changed path inside branch's folder
  check-commits  commits since base: subject, scope, test before fix, body, record apart, merges
  check-drift    each charter section and checker path base changed since branch forked
  check-schemas  each folder of protobuf schemas branch changed, against version base shipped
  check-role     pull request's role line, label, title and form of body, from ROLE_* env
  claims         commit rows of log of claims that wait outside tree to log of branch
  figures        figures of each log of claims, by marker, then by fields named as `kind,effort`
  roll           roll rows of log of project that can change no more into its prior; keys named stay
  hook           answer one hook event named as argument, from its JSON or refs on stdin
  test           fetch deps, suites of project on its own pin, then needless conversions
  drive          fetch deps, project's own `drive` on own pin, then judge font faces of pages
  head           fetch deps, then project's own `head` subcommand, on project's own pin
  merges         merge pull requests named, each into result of those before; exit 1 on conflict
  releases       ask nim-lang.org for later Nim releases; exit 1 on finding, 2 on failure
  advisories     ask npm for advisories of each node lock; exit 1 on one, 2 on failure
  count-costs    what each probe in tests/probes.nim of project costs machine, by valgrind
  fix            apply in place each fix checks name, refusing all where path is out of scope
  fetch-deps     check out what each atlas.lock pins, and confirm checkouts match
  fetch-assets   fetch named files into store, print each path; none named prints table
  build-home     home page of project from table of its README, or page of domain or repository
  name-pages     title of each page of project as its path, and that path as links above heading
  list-importers projects that import project, one per line; exit 2 where tree holds no such one
  list-packages  OS packages koch and projects need, one per line
  list-projects  projects to compile, as JSON for CI matrix
  stamp          print rules stamp; --write sets every Rules row to it

Options:
  --root:<dir>     repository root (default .)
  --branch:<name>  branch to check (default env BRANCH, else current branch)
  --base:<ref>     ref to compare with (default env BASE, else origin/main)
  --beside:<dir>   tree whose projects count-costs builds with, in place of those lock pins
  --all            every project, not only those whose code changed
  --recent         projects whose code merged within last week
  --drive          list-projects keeps projects carrying `drive` subcommand
  --head           list-projects keeps projects carrying `head` subcommand
  --costs          list-projects and list-packages keep projects carrying tests/probes.nim
  --windows        list-projects keeps projects carrying `system-windows` subcommand, and
                   list-packages of project adds what that subcommand prints
  --node           list-projects keeps projects carrying node manifest beside its lock
  --newer          releases finds each newer series Nim serves, rather than lag of checker
  --write          stamp writes every Rules row rather than printing
  --dry-run        fix prints each change it would make, writes none, exits 1 where any
  --form:<form>    finding form, `terminal` or `line` (default terminal at terminal, else line)
"""
  ## Hold text `./koch` prints alone and on usage error; `checker.nim` reads subcommands and options
  ##     here.


proc refused(command, reason: string): int =
  ## Print usage, then why command line is refused; exit code 2.
  ##   Usage is longer than screen, so reason stands last.
  let named = if command.len == 0: "koch" else: "koch " & command
  stderr.write USAGE
  stderr.writeLine "\n" & named & ": " & reason & "."
  2


template takeOnly(options: Options, flags: set[Flag], has_project = false) =
  ## Return exit code 2 from subcommand whose command line gives it what it does not read.
  ##   Template, since it returns from its caller.
  let unread = options.unread(flags, has_project)
  if unread.len > 0:
    return options.command.refused("subcommand reads no " & unread.mapIt("`" & it & "`").join(", "))


proc branchOrDefault(options: Options): string =
  ## Read branch from option, else env `BRANCH`, else current git branch.
  if options.branch.len > 0: return options.branch
  if existsEnv("BRANCH"): return getEnv("BRANCH")
  fieldsGit(options.root, ["rev-parse", "--abbrev-ref", "HEAD"])[0].strip


proc baseOrDefault(options: Options): string =
  ## Read base from option, else as `baseNamed` gives it.
  options.base.baseNamed


proc jobsPlanned(options: Options, tree: Tree): seq[Job] =
  ## Read jobs one run asks for: named project, else window, else every project, else changed.
  if options.project.len > 0:
    tree.jobsFor([options.project.strip(chars = {'/'})])
  elif options.is_recent: recentFor(options.root, tree, DAYS_RECENT)
  elif options.is_all: tree.jobsAll
  else: tree.jobs(pathsPlanned(options.root, options.baseOrDefault))


proc directoriesScoped(options: Options, tree: Tree, tip = "HEAD"): seq[string] =
  ## Read project directories one-job check drives: named one, else those one change asks for.
  ##   Directories rather than jobs, since type check runs on checker's compiler and so needs no
  ##       pin.
  ##   Project pinning none is still type-checked.
  ##   `--recent` scopes to window rather than to base commit, exactly as `list-projects` does on
  ##       schedule.
  ##   `--all` drops scoping.
  if options.project.len > 0: @[options.project.strip(chars = {'/'})]
  elif options.is_recent: recentFor(options.root, tree, DAYS_RECENT).mapIt(it.directory)
  elif options.is_all: tree.directoriesProject
  else:
    let directories = tree.directoriesProject
    projectsTest(
      directories,
      pathsPlanned(options.root, options.baseOrDefault, tip),
      tree.importersByPath(directories),
    )


proc branch(checkout: string): string =
  ## Read branch checked out in checkout.
  fieldsGit(checkout, ["rev-parse", "--abbrev-ref", "HEAD"])[0].strip


proc refuse(found: seq[Finding], code: int): int =
  ## Print findings to stderr for hook host, each in line form, and return code.
  ##   Help stands last in each (ruling 7197275206 of #1002).
  ##   Zero findings return 0.
  if found.len == 0: return 0
  for f in found: stderr.write f.toLine & "\n"
  code


proc addContext(event, context: string) =
  ## Print context that hook host hands model at event; empty context prints nothing.
  if context.len == 0: return
  echo %*{"hookSpecificOutput": {"hookEventName": event, "additionalContext": context}}


proc runHook(root, event, input: string): int =
  ## Answer one hook event from its stdin facts; dispatch over event name.
  ##   `path`, `edit` and `bash` read checkout call acts in, never root alone.
  ##     Subagent works in worktree of its own, on branch of its own (GUIDE.md, Work for subagents).
  ##     Call acting in other repository is that repository's, so these three pass it unread.
  ##   `path` and `edit` read checkout and path of file write names through `fileWritten`.
  ##     Both events and suite call `fileWritten`.
  ##     File outside every checkout reads as none, so both events pass it.
  ##   `path` judges through `checkPathEditMoved`, which suite calls too.
  ##     Name line of moved lock passes, as `check-scope` does, against base koch compares with.
  ##       I.e. env `BASE`, else `origin/main`.
  ##   `bash` and `body` name sign-off beside call that marks pull request ready (`contextReady`).
  ##     Coordinator marks none.
  ##   `agent` refuses call of subagent that no block serves, before it runs (#1501).
  ##     Unread transcript passes call, since `stop` still holds it after it ran.
  ##   Branch `coordinator` of root names coordinator (#1525, row 27 of its corrections).
  ##     Each hook then holds act that coordinator does not do, and refuses no other role for it.
  let
    branch_root = root.branch
    is_coordinator = branch_root == COORDINATOR
  case event
  of "path", "bash", "body", "edit", "stop", "agent", "send", "relay", "page":
    let
      data = input.parseJson
      tool = data{"tool_name"}.getStr
      directory = data{"cwd"}.getStr(root)
    case event
    of "path":
      if tool notin TOOLS_EDIT: return 0
      let written = fileWritten(root, directory, data{"tool_input"})
      if written.isNone: return 0
      if is_coordinator: return refuse(checkPathCoordinator(written.get.path), 2)
      let
        (checkout, path) = written.get
        base = baseNamed()
      refuse(checkPathEditMoved(checkout, checkout.branch, path, base, tool, data{"tool_input"}), 2)
    of "bash":
      let
        command = data{"tool_input", "command"}.getStr
        terms = termsBranch(root, branch_root)
      var found: seq[Finding]
      # Coordinator runs no git that writes, so its refusal stands in place of those of branch.
      #   It needs no checkout, so git outside every checkout is refused too.
      if is_coordinator: found = checkBashCoordinator(command)
      else: found = checkBashCheckouts(root, directory, command)
      # Post through `gh api` speaks for delegate, so role line reads root's branch, as `body` does.
      #   Coordinator posts as itself, and opens, merges, closes and relabels nothing it may not.
      #   Its posts of `gh issue` and `gh pr` take rules of post too.
      found.add checkPosts(branch_root, command, directory, terms)
      if is_coordinator: found.add checkPostsCoordinator(command, directory, terms)
      found.add checkInstallers(command)
      found.add checkDownloads(root, data)
      if found.len == 0 and not is_coordinator:
        addContext("PreToolUse", contextReady(tool, data{"tool_input"}))
      refuse(found, 2)
    of "agent":
      if is_coordinator: return refuse(checkAgentCoordinator(data{"tool_input"}), 2)
      let transcript =
        try: readFile(data{"transcript_path"}.getStr)
        except IOError: return 0
      refuse(
        checkAgent(transcript, data{"tool_use_id"}.getStr, data{"tool_input"}, readKinds(root)), 2
      )
    of "send":
      # Wake of `/poll` binds each role; message and session bind coordinator alone (#1525).
      var found = checkWake(tool, data{"tool_input"}, getTime())
      if is_coordinator: found.add checkSendCoordinator(tool, data{"tool_input"})
      refuse(found, 2)
    of "page":
      # Page is known by its title in list of artifacts, so call that publishes it is read (#2008).
      #   File that hook cannot read leaves links unread, and tool then refuses it by itself.
      let
        call = data{"tool_input"}
        path = call.pathIndex
        text =
          try: (if path.len > 0: readFile(path) else: call{"content"}.getStr)
          except IOError: ""
      refuse(checkPublished(root.readTree, tool, call, text), 2)
    of "relay":
      # Coordinator takes card and block from transcript, so their form is read as it arrives
      #     (row 65 of #1525).
      if is_coordinator:
        addContext("PostToolUse", contextTaken(checkFormTaken(textsSaid(data{"tool_response"}))))
      0
    of "body":
      # Act of coordinator reads before post, since merge, close and label carry no body.
      var found =
        if is_coordinator: checkToolCoordinator(tool, data{"tool_input"}) else: @[]
      if isPost(tool, data{"tool_input", "body"} != nil):
        found.add checkBody(
          tool,
          branch_root,
          data{"tool_input", "title"}.getStr,
          data{"tool_input", "body"}.getStr,
          data{"tool_input", "labels"}.getElems.mapIt(it.getStr),
          data{"tool_input", "method"}.getStr == "create",
          termsBranch(root, branch_root),
        )
      else: found.add checkTitlePull(tool, data{"tool_input", "title"}.getStr)
      if found.len == 0 and not is_coordinator:
        addContext("PreToolUse", contextReady(tool, data{"tool_input"}))
      refuse(found, 2)
    of "edit":
      let written = fileWritten(root, directory, data{"tool_input"})
      if written.isNone: return 0
      let
        (checkout, path) = written.get
        tree = checkout.readTree
      var found = tree.auditTree(only = path)
      found.add findingsPruned(checkout, tree)
      # Held finding blocks no push, so it is named apart, for its project (duty 3).
      #   Base unread leaves no line owned, and `koch check` still reads it before push.
      let owned =
        try: linesOwned(checkout, tree, "origin/" & MAIN)
        except IOError: initTable[string, HashSet[int]]()
      let
        (held, own) = splitHeld(checkout.branch, found.filterIt(it.path == path), owned)
        named = contextFindings(path, held, own)
        skill = contextEdit(path)
      addContext("PostToolUse", [named, skill].filterIt(it.len > 0).join("\n"))
      0
    else:
      # Prose may write each term of glossary of project of branch (#1149).
      # Merge commit names its pull request, so group of earlier sign-off may drop once main
      #     holds it.
      #   First-parent subjects are main's own, and failure of git reads as none.
      # Finding in text of message never blocks it (#1300).
      #   Log of conversation keeps it for next turn, reply to refusal too (`verdictStop`).
      #     Reply to refusal passes, so blocked turn cannot loop.
      #   Turn of skill `refresh` reads each file whole (`findingsRefresh`).
      #   Blocks of subagents hold at end of every model turn, for kinds root names now.
      #   Checkout turn wrote holds no work `koch check` did not pass (`findingsUnchecked`).
      #     Coordinator makes no commit and runs no check, so its turn is asked for none.
      let
        path_transcript = data{"transcript_path"}.getStr
        transcript = readFile(path_transcript)
        turn = transcript.parseTurn(is_coordinator)
        kinds = readKinds(root)
        terms = termsBranch(root, branch_root)
        is_reply = data{"stop_hook_active"}.getBool
        subjects =
          if not (turn.isSignoffEarlier and turn.text.isSignoff): @[]
          else:
            try: fieldsGit(root, ["log", "--first-parent", "-z", "--format=%s", "origin/" & MAIN])
            except IOError: @[]
        unforwarded =  # Message that next turn goes on with is no end of work of coordinator yet.
          if is_reply or not is_coordinator or turn.is_unfinished: @[]
          else: root.asksWaiting(transcript).open.checkForwarded
        untracked =  # Turn with no list of groups skips this read.
          if is_reply or not is_coordinator or turn.is_unfinished: @[]
          else: root.groupsUntracked(turn.groupsListed)
        landed =  # Part of group lands through merge of other pull request (row 67 of #1525).
          if is_coordinator or not turn.text.isSignoff: @[]
          else: root.pullsLanded(turn.pullsDropped(subjects))
        reason = verdictStop(
          turn,
          branch_root,
          pathFindings(data{"session_id"}.getStr),
          $now().utc,
          kinds,
          subjects,
          terms,
          is_reply,
          if is_reply: @[] else: findingsRefresh(root, branch_root, turn),
          if is_reply or is_coordinator: @[] else: findingsUnchecked(root, turn.calls),
          if is_coordinator: root.readTree.directoriesProject else: @[],
          landed,
          path_transcript.readUsages(turn.subagents.agentsReflected(kinds)),
          unforwarded,
          untracked,
        )
      # Rows of reflection reach log of claims only at stop that passes (`logStop`, #1380).
      #   Reply to refusal passes, and reads refused turn too, so reflection written again stands.
      #   Each ruling of Architect on decision of sign-off adds row too (#1435).
      #   Key skips row whose key log holds, and failed write blocks no turn.
      let logged = logStop(
        root, branch_root, pathWaiting(), turn.subagents, reason, is_reply = is_reply,
        picks = turn.picks
      )
      # Reflection that logged rows takes gap of each form over window of all delegates (#1515).
      #   Next prompt gives it once (`takeNotice`); gap of delegate alone is never printed.
      noticeStop(root, data{"session_id"}.getStr, turn.subagents, logged, is_reply = is_reply)
      # Log that holds new rows commits alone, by its path, where guards allow (`commitClaims`).
      discard commitClaims(root, branch_root)
      if reason.len == 0: return 0
      echo %*{"decision": "block", "reason": reason}
      0
  of "prompt":
    # Line names skill of moment message holds.
    #   Log names findings of last message and kinds last messages repeat (#1300).
    #   Notice of last reflection gives gap of each form once (#1515).
    #   Coordinator takes numbers of its next acts, and each open act (#1525D30).
    #     Transcript that cannot be read gives none.
    #   Coordinator takes each request that waits for it, from GitHub (row 76 of #1525).
    #   Line, log, notice, numbers and requests each add context, and never block message.
    let
      data = input.parseJson
      session = data{"session_id"}.getStr
      at = now().utc.format("HH:mm")  # Time of message, from which coordinator counts mark 🆕.
      transcript =  # Empty for other role, whose turn takes neither numbers nor requests.
        if not is_coordinator: ""
        else:
          try: readFile(data{"transcript_path"}.getStr)
          except IOError: ""
      numbers =
        if transcript.len == 0: "" else: transcript.contextActs(now().utc.format("yyyy-MM-dd"))
      requests =
        if transcript.len == 0: ""
        else:
          let (open, failure) = root.asksWaiting(transcript)
          contextAsks(open, failure)
      context = [
        contextPrompt(data{"prompt"}.getStr, is_coordinator, at),
        numbers,
        requests,
        session.readReminders,
        session.takeNotice,
        data{"transcript_path"}.getStr.noticeUsage(data{"prompt"}.getStr, readKinds(root)),
      ]
        .filterIt(it.len > 0)
        .join("\n")
    addContext("UserPromptSubmit", context)
    0
  of "start":
    var
      drift: seq[Finding]
      notices: seq[string]
    try:
      root.fetchMain
      drift = checkBase(readDrift(root, "origin/" & MAIN))
    except CatchableError: discard
    # Commits of lock that lag `main` read what fetch brought, or what checkout held before.
    try: notices = noticesLag(readLags(root, "origin/" & MAIN), "origin/" & MAIN)
    except CatchableError: discard
    # Nim pins that lag pin of checker read checkout as it stands; read that fails names none.
    try: notices.add noticesPin(readPins(root))
    except CatchableError: discard
    # Past figures of each kind come from logs of tree; log that reads no row names its fault.
    #   Gap of each form follows them, then spread of each kind (#1179, #1515).
    let
      tables = root.tablesTree
      rates = tables.rates & tables.forms & tables.spread
    # Record branch works on is read where it exists; new project has none until it writes one.
    #   File of role is read same way, in `readPrompt`, where suite reaches it. Checkout detached
    #   at commit of `main` reads as curator root, after fetch above moves `main` on (#1246).
    #   Log of conversation gives findings and kinds after compaction too (#1300).
    #     It does so since summary can drop them.
    #   Harness without hooks sends no input, so reads none.
    let
      is_detached_main = root.isDetachedMain
      record = pathRecord(branch_root, is_detached_main)
      reminders =
        try: readReminders(input.parseJson{"session_id"}.getStr)
        except JsonParsingError, ValueError: ""
    echo contextStart(
      branch_root,
      readPrompt(root, branch_root, is_detached_main),
      readFile(root / "CONTRIBUTOR.md"),
      "## Carry the checklist in the open",
      if record.len > 0 and fileExists(root / record): readFile(root / record) else: "",
      drift,
      notices,
      rates,
      is_detached_main,
    )
    if reminders.len > 0: echo reminders
    0
  of "push":
    # Branch `coordinator` takes no push, and refusal names `/refresh` (row 27 of #1525).
    #   Each other branch takes check of mark and of rows that wait, below.
    if is_coordinator: return refuse(findingsCommitBranch(branch_root), 1)
    let
      mark = root.fileMark
      recorded = if fileExists(mark): readFile(mark) else: ""
    var found: seq[Finding]
    for line in input.splitLines:
      let fields = line.splitWhitespace
      if fields.len < 2 or fields[1].allCharsInSet({'0'}): continue
      found.add findingsPush(
        root, recorded, fieldsGit(root, ["rev-parse", fields[1] & "^{tree}"])[0]
      )
      # Commit made after check of same content carries message and paths check never read.
      #   Commit that push sends and branch it lands on are judged, since HEAD can hold other one.
      const branches = "refs/heads/"
      if found.len > 0 or fields.len < 3 or not fields[2].startsWith(branches): continue
      let
        (sent, landing) = (fields[1], fields[2][branches.len .. ^1])
        base = baseNamed()
      found.add checkScope(
        landing, pathsChanged(root, base, sent), pathsMoved(root, base, sent)
      )
      found.add checkHistory(landing, commitsBranch(root, base, sent))
    # Rows that wait outside tree ride in push of work branch of their project (#1491).
    #   So that push waits for `koch claims`.
    let waiting = pathWaiting()
    found.add checkWaitingPush((if fileExists(waiting): readFile(waiting) else: ""), waiting, input)
    refuse(found, 1)
  of "msg":
    let
      earlier = subjects(root, baseNamed())
      staged = fieldsGit(root, ["diff", "--cached", "-z", "--name-only"])
    # Branch of commit is one rebase rewrites where head is detached for reword (#1253).
    #   Branch `coordinator` takes refusal that names `/refresh` there (`findingsCommitBranch`).
    refuse(checkMessage(root.branchCommitting, input, earlier, staged, root.namesProject), 1)
  else:
    stderr.write "koch hook: unknown event `" & event & "`.\n"
    2


proc output(options: Options, file = stdout): tuple[form: Form, is_colored: bool] =
  ## Read form each finding prints in on file, and whether it takes color.
  ##   Form is one `--form` names, else terminal form where file is terminal (STYLE.md §3).
  ##   Color shows at terminal alone.
  ##     `NO_COLOR` set to any text drops it, and so does `TERM` of `dumb` (`isColored` of crier).
  let
    is_terminal = file.isatty
    forced =
      if options.form == FORM_TERMINAL: some(Form.Terminal)
      elif options.form == FORM_LINE: some(Form.Line)
      else: none(Form)
    form = formOutput(is_terminal, forced)
  (form, form == Form.Terminal and isColored(is_terminal, getEnv("NO_COLOR"), getEnv("TERM")))


proc sourcesRead(root: string, found: openArray[Finding]): Table[string, string] =
  ## Read text of each file finding names at its line, from disk under root.
  ##   So terminal form shows that line.
  ##   Path naming no file reads none.
  for f in found:
    if f.line > 0 and f.path.len > 0 and f.path notin result and fileExists(root / f.path):
      result[f.path] = readFile(root / f.path)


proc report(found: seq[Finding], options: Options) =
  ## Print findings, then count, through renderer in form options ask (`findings.report`).
  let (form, is_colored) = options.output
  found.report(form, is_colored, options.root.sourcesRead(found))


proc warn(found: seq[Finding], options: Options) =
  ## Print each finding as note, through renderer in form options ask, with no count.
  ##   Terminal form takes blank line after last.
  let
    (form, is_colored) = options.output
    lines =
      found.rendered(form, is_colored, options.root.sourcesRead(found), group = GroupNotice.Note)
  for line in lines: echo line
  if form == Form.Terminal and found.len > 0: echo ""


proc reportHeld(held: seq[Finding], options: Options) =
  ## Print findings branch holds for their projects (CURATOR.md, duty 3).
  ##   Each project clears them in its next pull request.
  ##   Nothing where none is held.
  if held.len == 0: return
  echo "Held for their projects (CURATOR.md, duty 3, and the skill /enact); each clears them " &
    "in its next pull request:"
  held.report(options)


proc jobsImporters(
  options: Options, tree: Tree, base: string, jobs: openArray[Job], tip = "HEAD"
): seq[Job] =
  ## Read importers whose probes read what branch changed in projects of jobs (`importers.nim`).
  tree.jobsFor(tree.importersReached(
    pathsPlanned(options.root, base, tip), jobs.mapIt(it.directory)))


proc jobsCounted(options: Options, tree: Tree, jobs: openArray[Job]): seq[Job] =
  ## Keep jobs of projects that carry probes, here or at base, as `check-costs` counts them.
  ##   Project whose branch drops its probes stays, since each one it drops is finding.
  ##   Project with none stays where importer of it has some, since those are counted too.
  let (now, before) = jobsProbes(options.root, options.baseOrDefault, jobs)
  for job in jobs:
    if job in now or job in before or
        options.jobsImporters(tree, options.baseOrDefault, [job]).len > 0: result.add job


proc ownAfterHeld(options: Options, tree: Tree, found: openArray[Finding]): seq[Finding] =
  ## Read findings branch must fix, once those it holds for their projects are printed.
  ##   Runner splits as hook does, so check that reddens project lands once rest is clean.
  let (held, own) = splitHeld(
    options.branchOrDefault, found, linesOwned(options.root, tree, options.baseOrDefault)
  )
  held.reportHeld(options)
  own


proc ownAfterImporters(
  options: Options, tree: Tree, base: string, jobs: openArray[Job], tip = "HEAD"
): seq[Finding] =
  ## Compare costs with base, print what importers would pay, and read findings branch must fix.
  ##   Rise in importer fails nothing here, so importer that lags holds no project back (#2310D1).
  let compared = runCosts(
    getAppFilename(), options.root, base, jobs, commitsBranch(options.root, base),
    options.jobsImporters(tree, base, jobs, tip))
  if compared.importers.len > 0:
    echo "Importers that this branch makes dearer; they fail nothing here:"
    compared.importers.report(options)
  compared.own


proc reportUnread(unread: openArray[RowUnread]) =
  ## Print each `Pruned` row shallow clone cannot read, which passes unread (#1273); nothing
  ##   where none is.
  if unread.len == 0: return
  echo "Rows of `Pruned` that this shallow clone cannot read, so they pass unread; " &
    "`git fetch --unshallow origin` reads them:"
  for row in unread: echo "  " & row.path & ": `" & row.named & "`"


proc checkInPlace(options: Options; branch, base: string): int =
  ## Run every check of `koch check` on checkout itself, then record mark where all pass; exit
  ##   code. `judgeCheckout` of `merge.nim` calls it for checkout it judges in place.
  ##   Static checks run first, since they are cheap next to types, suites and drive.
  ##     Types, suites and drive compile and test.
  ##   Each check of paths reads edit not committed too, through commit that holds it (`tip`), so
  ##       run plans suite of each project that content it marks changes.
  ##   Any finding among static checks stops run before types, suites and drive.
  ##     Those run again once finding is fixed.
  ##   Cost: suite failure shows only after static pass is clean.
  ##   Cost: this order, and call of `recordMark` after green run, hold by hand
  ##       (`curator/overseer/PROVENANCE.md`, Merge with base).
  ##     They hold so since no suite runs subcommand `check` of koch.
  ##     Both were read on 2026-11-15, and run that day as `nim r koch check` in place on branch
  ##         holding `origin/main`.
  let
    judged = options.root.contentJudged  # Content as run found it, for mark.
    tip = if judged.isSome: commitWorking(options.root, judged.get) else: "HEAD"
    tree = options.root.readTree
  var
    found = tree.auditTree
    rows_unread: seq[RowUnread]
  found.add findingsPruned(options.root, tree, base, rows_unread)
  rows_unread.reportUnread
  found.add checkScope(
    branch, pathsChanged(options.root, base, tip), pathsMoved(options.root, base, tip)
  )
  found.add checkHistory(branch, commitsBranch(options.root, base))
  found.add checkMerges(readMerges(options.root, base))
  found.add checkBase(readDrift(options.root, base))
  found.add checkSchemas(options.root, base, tip)

  # Finding inside project blocks only branch of role owning it (duty 3).
  #   Finding on line branch changed blocks that branch wherever finding lies; rest blocks here.
  let lines = linesOwned(options.root, tree, base)
  var (held, own) = splitHeld(branch, found, lines)
  held.reportHeld(options)
  # Commit of lock that lags `main` is named, and fails nothing (D2 of #927); start prints same.
  for line in noticesLag(readLags(options.root, "origin/" & MAIN), "origin/" & MAIN): echo line
  # Nim pin that lags pin of checker is named, and fails nothing (GUIDE.md, Toolchain); start too.
  for line in noticesPin(readPins(options.root)): echo line
  if own.len > 0:
    own.report(options)
    echo "Types, suites and drive not run; fix findings above, then run again."
    return 1

  # Compile and test, then ask semantic pass, which runs once restore stands (D1 of #558).
  #   Project that no longer builds beside rest fails its own branch alone (D1 of #1939).
  (held, found) = splitHeld(branch, checkPackage(options.root, tree.directoriesProject), lines)
  held.reportHeld(options)
  found.add runJobsType(options.root, tree, options.directoriesScoped(tree, tip))
  let jobs = tree.jobs(pathsPlanned(options.root, base, tip))
  found.add runJobsCi(options.root, tree, jobs)
  found.add options.ownAfterImporters(tree, base, jobs, tip)
  let (converted, unread) = checkConversions(options.root, tree, jobs.mapIt(it.directory))
  found.add converted
  unread.warn(options)

  # Green run records content it judged for `pre-push` hook, so commit of it needs no second run.
  if found.len == 0: options.root.recordMark(base, judged)
  found.report(options)
  if found.len == 0: 0 else: 1


proc run(options: Options): int =
  ## Execute command, print findings, return exit code.
  var found: seq[Finding]
  case options.command
  of "check":
    # Clean checkout lacking base is judged as merged with it, as runner judges merge ref
    #     (`judgeCheckout`).
    #   Koch of that merge judges it.
    #   Any other checkout is judged in place.
    #   Drift, branch name and mark read this checkout.
    #   Cost: fetch here, and proc giving `checkInPlace` branch and base, hold by hand
    #       (`curator/overseer/PROVENANCE.md`, Merge with base).
    #     They hold so since no suite runs this arm.
    options.takeOnly({Root, Branch, Base, FormFinding})
    let (branch, base) = (options.branchOrDefault, options.baseOrDefault)
    # Base runner compares with is fetched fresh; koch of merge is handed commit, fetching none.
    if base == "origin/" & MAIN: options.root.fetchMain
    var toolchains = initToolchains()
    let (form, is_colored) = options.output
    return judgeCheckout(
      options.root,
      base,
      branch,
      toolchains,
      proc(): int = options.checkInPlace(branch, base),
      options.form,
      form,
      is_colored,
    )
  of "check-files":
    options.takeOnly({Root, Branch, Base, FormFinding})
    let tree = options.root.readTree
    var rows_unread: seq[RowUnread]
    found = tree.auditTree
    found.add findingsPruned(options.root, tree, options.baseOrDefault, rows_unread)
    rows_unread.reportUnread
    found = options.ownAfterHeld(tree, found)
  of "check-package":
    options.takeOnly({Root, Branch, Base, FormFinding})
    let tree = options.root.readTree
    found = options.ownAfterHeld(tree, checkPackage(options.root, tree.directoriesProject))
  of "check-types":
    options.takeOnly({Root, Base, All, Recent, FormFinding}, has_project = true)
    let tree = options.root.readTree
    found = runJobsType(options.root, tree, options.directoriesScoped(tree))
  of "check-costs":
    options.takeOnly({Root, Base, All, FormFinding}, has_project = true)
    let
      tree = options.root.readTree
      base = options.baseOrDefault
      jobs = options.jobsPlanned(tree)
    found = options.ownAfterImporters(tree, base, jobs)
  of "count-costs":
    # Fails with reason alone on stderr, since `check-costs` runs it for each side and reads both.
    options.takeOnly({Root, Beside}, has_project = true)
    let counted = countCosts(options.root, options.project.strip(chars = {'/'}), options.beside)
    if counted.failure.len > 0:
      stderr.writeLine counted.failure
      return 1
    for line in counted.baseline.toLines: echo line
    return 0
  of "check-scope":
    options.takeOnly({Root, Branch, Base, FormFinding})
    let base = options.baseOrDefault
    found = checkScope(
      options.branchOrDefault,
      pathsChanged(options.root, base),
      pathsMoved(options.root, base),
    )
  of "check-commits":
    options.takeOnly({Root, Branch, Base, FormFinding})
    let commits = commitsBranch(options.root, options.baseOrDefault)
    found = checkHistory(options.branchOrDefault, commits)
    found.add checkMerges(readMerges(options.root, options.baseOrDefault))
  of "check-drift":
    options.takeOnly({Root, Base, FormFinding})
    found = checkBase(readDrift(options.root, options.baseOrDefault))
  of "check-schemas":
    options.takeOnly({Root, Base, FormFinding})
    found = checkSchemas(options.root, options.baseOrDefault)
  of "check-role":
    # Pull request's own facts, which runner alone holds:
    #   They come through environment, never interpolated into script, as branch and event kind
    #       already do.
    options.takeOnly({Root, Branch, FormFinding})
    let
      named = getEnv("ROLE_LABELS").strip
      labels =
        if named.len == 0: newSeq[string]()
        else: named.parseJson.getElems.mapIt(it.getStr)
    found = checkRole(options.branchOrDefault, getEnv("ROLE_BODY"), labels)
    found.add checkTitle(
      options.branchOrDefault, getEnv("ROLE_TITLE"), options.root.namesProject
    )
    found.add checkBodyPull(getEnv("ROLE_BODY"))
  of "claims":
    # Rows of checkout outside grammar wait outside tree, as root curator's and rest branch's do.
    #   They wait there since hook never writes in checkout that commits nothing.
    #   Work branch of their project takes them into its log, in commit of its own (`commitWaiting`,
    #       #1491).
    #   Other checkout exits 1 only where rows wait (`commitWaiting`, #1117).
    options.takeOnly({Root})
    let (code, line) = commitWaiting(options.root, options.root.branch, pathWaiting())
    if code == 0: echo line else: stderr.writeLine line
    return code
  of "figures":
    # Logs of each project join, as #964 asks; argument names fields of groups, as `kind,effort`.
    options.takeOnly({Root}, has_project = true)
    var lines: seq[string]
    # Row or field that reads no way, and root that holds no repository, each name fault.
    try: lines = linesTree(options.root, options.project, has_tables = true)
    except CatchableError as error:
      stderr.writeLine error.msg
      return 1
    for line in lines: echo line
    return 0
  of "roll":
    # Role rolls log of project of its branch alone (`D2 a` of #1049).
    #   Each argument is prefix of key whose rows stay, as delegate of study that still reads them.
    options.takeOnly({Root}, has_project = true)
    let prefixes = (if options.project.len > 0: @[options.project] else: @[]) & options.rest
    try:
      let (rolled, path) = rollLog(options.root, options.root.branch, prefixes)
      echo $rolled & " row(s) rolled into prior of `" & path & "`."
    except CatchableError as error:
      stderr.writeLine error.msg
      return 1
    return 0
  of "hook":
    # Event name arrives as argument; facts arrive on stdin in event's own protocol.
    #   Answer leaves in that protocol too:
    #     Exit 2 with stderr refuses tool before it runs.
    #     JSON on stdout feeds context or blocks stop.
    #     Exit 1 refuses git hook.
    options.takeOnly({Root}, has_project = true)
    return runHook(options.root, options.project, stdin.readAll)
  of "test":
    options.takeOnly({Root, Base, All, Recent, FormFinding}, has_project = true)
    let
      tree = options.root.readTree
      jobs = options.jobsPlanned(tree)
    found = runJobs(options.root, jobs)
    let (converted, unread) = checkConversions(options.root, tree, jobs.mapIt(it.directory))
    found.add converted
    unread.warn(options)
  of "drive":
    options.takeOnly({Root, Base, All, Recent, FormFinding}, has_project = true)
    let tree = options.root.readTree
    found = runJobsDriven(options.root, tree, options.jobsPlanned(tree))
  of "head":
    options.takeOnly({Root, Base, All, Recent, FormFinding}, has_project = true)
    let tree = options.root.readTree
    found = runJobsHead(options.root, tree, options.jobsPlanned(tree))
  of "merges":
    # Heads come from origin, so answer moves with no commit here, and `check` never runs
    #     subcommand.
    #   Merges and lines are `merges.nim`'s, over real git in suite.
    #   Failure exits 2, so exit 1 is conflict alone.
    options.takeOnly({Root, Base}, has_project = true)
    if options.project.len == 0:
      return options.command.refused("subcommand takes number of each pull request; got none")
    let base = options.baseOrDefault
    try:
      if base == "origin/" & MAIN: options.root.fetchMain
      let
        heads = options.root.readHeads(@[options.project] & options.rest)
        commit = fieldsGit(options.root, ["rev-parse", "--verify", base & "^{commit}"])[0].strip
        trials = options.root.tryMerges(commit, heads)
      for line in linesTrials(base, commit, trials): echo line
      return (if trials.allIt(it.isMerging): 0 else: 1)
    except IOError as error:
      stderr.writeLine "koch merges: " & error.msg
      return 2
  of "releases":
    # Asks reach nim-lang.org, whose answer moves with no commit here.
    #   So `nim.yml` runs subcommand weekly and `check` never does.
    #   Search and lines are `releases.nim`'s, offline in suite.
    #   Failure of search exits 2, as usage error does, so `nim.yml` reads exit 1 as finding alone.
    #   `--newer` finds each newer series rather than lag, for second issue of `nim.yml`.
    options.takeOnly({Root, Newer, FormFinding})
    let (lines, named, failure) =
      checkReleases(readPins(options.root), askRelease, as_newer = options.is_newer)
    for line in lines: echo line
    if failure.len > 0:
      stderr.write "koch releases: " & failure & "\n"
      return 2
    found = named
  of "advisories":
    # Asks reach npm registry, whose answer moves with no commit here.
    #   So `npm.yml` runs subcommand weekly and `check` never does.
    #   Search and lines are `packages_node.nim`'s, offline in suite.
    #   Failure of search exits 2, so `npm.yml` reads exit 1 as advisory alone.
    options.takeOnly({Root, Base, All, Recent, FormFinding}, has_project = true)
    let
      tree = options.root.readTree
      directories = tree.directoriesNode(options.directoriesScoped(tree))
    let failure_named = failureNamed(options.project, directories)
    if failure_named.len > 0:
      stderr.write "koch advisories: " & failure_named & "\n"
      return 2
    let (lines, named, failure) =
      checkAdvisories(readLocked(options.root, directories), askAudit, askLatest)
    for line in lines: echo line
    if failure.len > 0:
      stderr.write "koch advisories: " & failure & "\n"
      return 2
    found = named
  of "fix":
    # Fixers, file selection and scope refusal live in `fixes.nim`; koch writes and prints.
    #   Named files or directories come first, else projects `--recent`, `--all` or change
    #       selects.
    #     Fix reads them as every subcommand taking projects reads them.
    #   Run prints in form of knoller (`linesFix`, ruling D2 of #1139):
    #     At terminal, rows of rewrites, block of each other finding, then table and sentence.
    #     In pipe, `path:line: <rule-id> (<article>) fixed` for each rewrite, each other finding,
    #         then sentence.
    #   Dry run writes nothing, prints `to fix` for `fixed`, and exits 1 where any change would
    #       apply.
    #   File fix leaves as written, i.e. locked nimble file or fence it cannot read, prints with
    #       reason.
    #   Refusal of scope writes nothing and reports no rewrite:
    #     Line saying so stands where rows would.
    #     Each finding of scope prints beside findings left.
    #     One sentence counts them, last, as knoller counts.
    #   Each fence prints as note naming each rule broken inside it, so lines no fixer reads stay
    #       in view.
    #   Each file knoller's fixers do not settle prints as `path: unsettled: <message>`.
    #     It prints with no article, since fault is tool's.
    #     Sentence counts it.
    #     Knoller prints and counts it same way.
    #   Exit code ignores notes, and is 1 for unsettled file, as knoller's is (`codeFix`).
    #   Files are written before any line prints, whole or not at all (`writeFiles` of knoller).
    #     So line that says `fixed` is true, and run that system refuses prints reason alone.
    #   Suite holds each line and code (`test_fixes.nim`).
    #     This subcommand only writes, echoes lines, and returns code, which `test_hooks.nim`
    #         drives.
    #   Compiler and disk under root give what fixers read across project (`fixes.readFacts`).
    #   Names of each project entries name, and renames they ask, are read once (`fixes.renames`).
    #     One read serves semantic pass and fixers alike.
    #   Semantic pass then runs on files holding candidate text cannot settle (`symbols.nim`).
    #   Parser of each project's pin proves each needless group (`fixes.fixProven`).
    #     Run that proved nothing prints one note saying why.
    options.takeOnly({Root, Branch, Base, All, Recent, DryRun, FormFinding}, has_project = true)
    let
      tree = options.root.readTree
      named = (if options.project.len > 0: @[options.project] else: @[]) & options.rest
      (entries, unknown) = tree.entriesNamed(
        if named.len > 0: named else: options.directoriesScoped(tree)
      )
    if unknown.len > 0:
      unknown.report(options)
      return 1
    let
      locked = tree.nimblesLocked
      (uses, pures, libraries) = readFacts(options.root, entries, locked)
      names = tree.namesEntries(entries, libraries)
      renamed = tree.renames(entries, locked, names)
      answers = resolve(options.root, tree, tree.queriesSemantic(entries, locked, renamed))
      (fix, failures) = fixProven(
        options.branchOrDefault,
        tree,
        entries,
        locked,
        initContext(tree, entries, answers, locked, uses, pures, names, renamed),
        proversPin(initToolchains()),
      )
      (written, fixed, refused, left, warned, _) = fix
      (form, is_colored) = options.output
      sources = options.root.sourcesRead(left & warned)
    if not options.is_dry_run:
      let refusal = writeFiles(written.mapIt((options.root / it.path, it.content)))
      if refusal.len > 0:
        stderr.writeLine "koch fix: " & refusal
        return 2
    for line in linesFix(
      fixed, left, warned, failures, form, not options.is_dry_run, is_colored, sources, refused
    ):
      echo line
    return codeFix(fixed, warned, refused, not options.is_dry_run)
  of "fetch-deps":
    options.takeOnly({Root, Base, All, Recent, FormFinding}, has_project = true)
    let tree = options.root.readTree
    found = restoreJobs(options.root, options.jobsPlanned(tree))
  of "fetch-assets":
    # Fetched file is repository's, never one project's.
    #   Two targets pinning one file would hold two copies of one digest.
    #   Store holds digest; caller names which files it wants.
    #     So what is shared is bytes rather than choice.
    options.takeOnly({FormFinding}, has_project = true)
    let root = rootStore(getEnv(KEY_ASSETS))
    var wanted = options.rest
    if options.project.len > 0: wanted.insert(options.project, 0)
    # Naming no file asks for declaration rather than for bytes.
    #   Consumer checking whether name is declared reads published rows, never this module's source.
    if wanted.len == 0:
      stdout.write declaration()
      return 0
    for file in wanted:
      let path = serveAsset(root, file)
      if path.len == 0:
        found.add(if file.digestDeclared.len == 0: unknown(file) else: unfetched(file))
      else: echo path
    if found.len == 0: return 0
  of "build-home":
    # Second argument names file of rows that repository never holds, outside tree.
    options.takeOnly({Root, FormFinding}, has_project = true)
    if options.rest.len > 1:
      return options.command.refused(
        "subcommand takes project and one file; got `" & options.rest[1] & "`"
      )
    let extra = options.rest.mapIt(if it.fileExists: readFile(it).pages(it) else: @[])
    if options.rest.len == 1 and extra[0].len == 0:
      return options.command.refused(
        "file holds rows of published pages; got `" & options.rest[0] & "` with none"
      )
    let
      store = rootStore(getEnv(KEY_ASSETS))
      stamped = fieldsGit(options.root, ["log", "-1", "--format=%h%x00%cs"])
      built = buildHome(
        options.root.readTree,
        options.root,
        options.project.strip(chars = {'/'}),
        extra.concat,
        stamped[0],
        stamped[1].strip,
        proc(file: string): string = serveAsset(store, file, stderr),
      )
    found = built.found
    if found.len == 0:
      echo built.path
      return 0
  of "name-pages":
    # Second argument names file of rows that repository never holds, as `build-home` takes it.
    options.takeOnly({Root}, has_project = true)
    let
      tree = options.root.readTree
      directory = options.project.strip(chars = {'/'})
      extra = options.rest.mapIt(if it.fileExists: readFile(it).pages(it) else: @[])
      pages = tree.pagesProject(directory) & extra.concat
    if options.rest.len == 1 and extra[0].len == 0:
      return options.command.refused(
        "file holds rows of published pages; got `" & options.rest[0] & "` with none"
      )
    if options.rest.len > 1 or pages.len == 0:
      return options.command.refused(
        "subcommand takes project whose README.md names its pages, and one file of rows; got `" &
          options.project & "`"
      )
    stdout.write directory.names(pages, tree.above(directory))
    return 0
  of "list-importers":
    # Name whom change of project asks, so that nobody keeps list by hand (#2000).
    options.takeOnly({Root}, has_project = true)
    let
      tree = options.root.readTree
      directory = options.project.strip(chars = {'/'})
    if directory notin tree.directoriesProject:
      return options.command.refused(
        "subcommand takes one project of tree; got `" & directory & "`"
      )
    for importer in tree.importers(directory): echo importer
    return 0
  of "list-packages":
    # Named project answers for that project, which is what runner asks per matrix job.
    #   Named none answers for machine: koch's own packages and every project's, unscoped.
    #     It does so since question is what must be installed rather than what one change touched.
    #   `--costs` answers for `check-costs`: koch's own, and those of each project that it counts.
    #   Build script that fails is named on stderr, and exit is 1 (#934).
    #     It is named on stderr since action that installs reads stdout as list of packages.
    #     Exit is 1 so step that installs goes red rather than suite that needs package.
    options.takeOnly(options.flagsPackages, has_project = true)
    let
      tree = options.root.readTree
      (named, failed) =
        if options.project.len > 0:
          let directory = options.project.strip(chars = {'/'})
          packagesProject(options.root, tree, directory, options.is_windows)
        elif options.is_costs:
          # Importer fails no run here, so its script that fails is named, and exit stays 0.
          let
            jobs = options.jobsPlanned(tree)
            own = systemRepository(
              options.root, tree, options.jobsCounted(tree, jobs).mapIt(it.directory))
            others = systemRepository(
              options.root, tree,
              options.jobsImporters(tree, options.baseOrDefault, jobs).mapIt(it.directory))
          for found in others.failed: stderr.write found.toLine & "\n"
          ((own.packages & others.packages).deduplicate, own.failed)
        else: systemRepository(options.root, tree, tree.directoriesProject)
    let (form, is_colored) = options.output(stderr)
    for package in named: echo package
    for line in failed.rendered(form, is_colored): stderr.write line & "\n"
    return if failed.len > 0: 1 else: 0
  of "list-projects":
    options.takeOnly(
      {Root, Base, All, Recent, Drive, Head, Costs, Node, Windows}, has_project = true
    )
    let tree = options.root.readTree
    var jobs = options.jobsPlanned(tree)
    if options.is_drive: jobs = tree.drivenOnly(jobs)
    if options.is_head: jobs = tree.carryingOnly(jobs, SUBCOMMAND_HEAD)
    if options.is_costs: jobs = options.jobsCounted(tree, jobs)
    if options.is_windows: jobs = tree.carryingOnly(jobs, SUBCOMMAND_SYSTEM_WINDOWS)
    if options.is_node: jobs = jobs.filterIt(tree.directoriesNode([it.directory]).len > 0)
    echo render(jobs)
    return 0
  of "stamp":
    # Printing serves record written by hand; writing serves duty 1, where every record
    #   moves at once.
    options.takeOnly({Root, Write})
    let tree = options.root.readTree
    if options.is_write:
      let (paths, refusal) = writeRowsRules(options.root, tree)
      if refusal.len > 0:
        stderr.writeLine "koch stamp: " & refusal
        return 2
      for path in paths: echo path
    else: echo tree.stampRules
    return 0
  else:
    stderr.write USAGE
    return 2
  found.report(options)
  if found.len == 0: 0 else: 1


proc main(): int =
  ## Parse options, point git at hooks of checkout, and run.
  ##   `./koch` alone prints usage, and usage error exits 2 with its reason below usage.
  let (options, failure) = commandLineParams().parseOptions
  if failure.len > 0: return options.command.refused(failure)
  if options.command.len == 0:
    stderr.write USAGE
    return 2
  options.root.setPathHooks
  options.run


when isMainModule:
  quit main()

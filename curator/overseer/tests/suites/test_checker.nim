## Replicate rules checker holds itself to, from `checker.nim` header.
##   Each fixture is one fault written down:
##     Dead routine.
##     Module without suite.
##     Subcommand set drifting.
##     Usage text leaving out option parser takes.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/[checker, findings, markdown, toolchain]


const KOCH = """
proc parseOptions(): Option[Options] =
  for kind, key, value in getopt():
    case key
    of "root": options.root = value
    of "all": options.is_all = true
    else: return none(Options)

proc run(options: Options): int =
  case options.command
  of "tree":
    found = auditTree(tree)
  of "ci":
    found = runJobs(root)
  else:
    stderr.write USAGE
"""
  ## Hold checker shape: option parser cases over labels before dispatch cases over subcommands.



suite "Checker":
  test "exported routines are collected, and operators are left alone":
    check routinesExported("func isPin*(s: string): bool =\n").len == 1
    check routinesExported("proc render*(f: Finding): string =\n") == @["render"]
    check routinesExported("func hidden(s: string): bool =\n").len == 0  # unexported
    # Indentation does not disqualify.
    #   `when` block indents routines that are still top-level.
    #   Nim rejects export at any depth that is not.
    check routinesExported("  func guarded*(): int =\n").len == 1
    # Operator is spelled where used, never named, so counting identifiers cannot find it.
    check routinesExported("func `<`*(a, b: Finding): bool =\n").len == 0


  test "line opening inside multi-line string is data, never routine, and fixer leaves it":
    # Case held: module patching generated code quoted Nim runtime of FlatBuffers in `"""`.
    #   `proc Finish*` inside one read as routine exported and named by nothing (#761).
    #   Domain is each routine keyword, on line opening inside multi-line string literal.
    for keyword in ["func", "proc", "iterator", "template", "macro", "converter", "method"]:
      let
        quoted = "const EDIT = \"\"\"\n" & keyword & " Finish*(this) =\n  discard\n\"\"\"\n"
        calls = "let x = Finish(1)\nlet y = Finish(2)\n"
      check routinesExported(quoted & "func real*(): int = 1\n") == @["real"]
      check checkExportsDead(["m.nim", "n.nim"], [quoted, "let x = 1\n"], []).len == 0
      # Two calls outnumber one declaration.
      #   So fixer reading quoted line as declaration drops its `*`, and so rewrites data.
      check fixExportsDead("m.nim", quoted & calls, ["Finish"]).source == quoted & calls


  test "exported routine of every keyword is collected, `method` among them, and fixed alike":
    # Case held: `ROUTINES` of `checker.nim` lacked `method`.
    #   So exported `method` nothing names was never dead, and its `*` never dropped (#557).
    #   Domain is each keyword opening routine.
    for keyword in ["func", "proc", "iterator", "template", "macro", "converter", "method"]:
      let source = keyword & " area*(s: Shape): float = 1.0\n"
      check routinesExported(source) == @["area"]  # collected
      check checkExportsDead(["m.nim"], [source], []).len == 1  # dead where nothing names it
      check fixExportsDead("m.nim", source & "let x = area(s)\n", ["area"]).source ==
        keyword & " area(s: Shape): float = 1.0\nlet x = area(s)\n"  # `*` drops where called


  test "routine no other module and no suite names is dead, however it is called":
    let dead = "func gone*(): int = 1\n"
    check checkExportsDead(["m.nim"], [dead], []).len == 1
    # Own module's call is no reason to export: `*` marks intentional export alone.
    check checkExportsDead(["m.nim"], [dead & "let x = gone()\n"], []).len == 1
    # Call written either way counts, which is why identifier runs are scanned, not words.
    check checkExportsDead(["m.nim", "n.nim"], [dead, "let x = gone()\n"], []).len == 0
    check checkExportsDead(["m.nim", "n.nim"], [dead, "let x = tree.gone\n"], []).len == 0
    # Suite alone naming it keeps it: pure rules are covered by calling them directly.
    check checkExportsDead(["m.nim"], [dead], ["check gone() == 1\n"]).len == 0
    let found = checkExportsDead(["m.nim"], [dead], [])
    check found[0].path == "m.nim"
    check found[0].brief.endsWith("got `gone`; help: drop its `*`, or delete it")
    check found.anyIt(it.rule == "koch.dead-export")


  test "dead export drops its `*` where own module calls it, and stays where nothing does":
    let
      used = "func gone*(): int = 1\nfunc gone*(x: int): int = x  # Overload.\nlet y = gone()\n"
      unused = "func idle*(): int = 1  # `idle` named in comment alone.\n"
      dead = exportsDead(["m.nim", "n.nim"], [used, unused], [])
    check dead == @[("m.nim", "gone"), ("m.nim", "gone"), ("n.nim", "idle")]
    let fix = fixExportsDead("m.nim", used, ["gone"])
    check fix.source == used.replace("gone*", "gone")  # every overload, call kept
    check fix.fixed.len == 2 and fix.fixed[0].line == 1
    check fix.fixed[0].message == "koch.dead-export (CURATOR.md, Checks reference)"
      # rewrite named by id of its check, as koch fix names each rewrite (#1139)
    check checkExportsDead(["m.nim", "n.nim"], [fix.source, unused], []).len == 1  # `idle` alone
    check fixExportsDead("m.nim", fix.source, ["gone"]).fixed.len == 0  # second fix: nothing
    check fixExportsDead("n.nim", unused, ["idle"]).source == unused  # delete is choice: stays


  test "every check module carries suite named after it":
    let paired = ["curator/overseer/src/form.nim", "curator/overseer/tests/suites/test_form.nim"]
    check checkSuites(paired).len == 0
    let alone = ["curator/overseer/src/form.nim"]
    check checkSuites(alone).len == 1
    check checkSuites(alone)[0].brief.endsWith(
      "check module needs suite; help: write `curator/overseer/tests/suites/test_form.nim`",
    )
    check checkSuites(alone).anyIt(it.rule == "koch.check-suite")
    check checkSuites(["koch.nim", "README.md"]).len == 0  # rule covers check modules only
    check moduleCheck("curator/overseer/src/form.nim") == "form"
    check moduleCheck("curator/teacher/src/teacher.nim").len == 0  # others group otherwise


  test "subcommands are read from dispatch, never from option parser above it":
    check KOCH.subcommandsDispatch == @["ci", "tree"]  # `root` and `all` are options
    check subcommandsDispatch("proc run() = discard\n").len == 0


  test "one parser reads build script too, since both build scripts hold one shape":
    # Koch learns which subcommands project carries by reading its build script (`plan.nim`,
    #     `directoriesSubcommand`).
    #   So line opening dispatch is given rather than fixed.
    #   Project cases over its first argument where koch cases over parsed options.
    const script = """
when isMainModule:
  case paramStr(1)
  of "web": web()
  of "drive": drive()
  else:
    stderr.write USAGE
"""
    check script.subcommandsDispatch(CASE_SCRIPT) == @["drive", "web"]
    check script.subcommandsDispatch.len == 0  # koch's own opening matches nothing here
    check KOCH.subcommandsDispatch(CASE_SCRIPT).len == 0  # and neither way round
    check subcommandsDispatch("", CASE_SCRIPT).len == 0  # project carrying no build script at all


  test "usage text and checks table must name what dispatch names":
    let
      usage = "Usage: koch <subcommand>\n\nSubcommands:\n" &
        "  ci    every check\n  tree  files\n\nOptions:\n"
      table = "## Checks reference\n\n| Command | Reads |\n|---|---|\n| `ci` | x |\n" &
        "| `tree` | y |\n"
    check (KOCH & usage).subcommandsUsage == @["ci", "tree"]  # first word of each indented line
    check checkSubcommands(KOCH & usage, table).len == 0  # three statements, one set
    let short = "Usage: koch <subcommand>\n\nSubcommands:\n  ci    every check\n\nOptions:\n"
    check checkSubcommands(KOCH & short, table).len == 1  # usage short
    check checkSubcommands(KOCH & short, table)[0].rule == "koch.usage-subcommands"
    let stale = table & "| `audit` | retired |\n"
    check checkSubcommands(KOCH & usage, stale).len == 1  # table keeps row for retired subcommand
    check checkSubcommands(KOCH & usage, stale)[0].path == PATH_CURATOR
    check checkSubcommands(KOCH & usage, stale)[0].rule == "koch.subcommands-table"


  test "usage text must print every option parser takes, and no other":
    let usage =
      "Usage: koch <subcommand>\n\nOptions:\n  --root:<dir>  root\n  --all  every\n\"\"\"\n"
    check KOCH.labelsOption == @["all", "root"]  # parser's branches, never dispatch's
    check (KOCH & usage).optionsUsage == @["all", "root"]
    check checkOptions(KOCH & usage).len == 0  # two statements, one set
    let short = "Usage: koch <subcommand>\n\nOptions:\n  --root:<dir>  root\n\"\"\"\n"
    check checkOptions(KOCH & short).len == 1  # option parsed and never printed
    check checkOptions(KOCH & short)[0].path == PATH_KOCH
    check checkOptions(KOCH & short)[0].rule == "koch.usage-options"
    let retired = "Usage: koch <subcommand>\n  --root:<dir> --all --gone\n\"\"\"\n"
    check checkOptions(KOCH & retired).len == 1  # option printed and never parsed
    # Text after usage block is not usage: header prose names options too.
    check (KOCH & usage & "## `--later` is prose\n").optionsUsage == @["all", "root"]
    let hyphened = "Usage: koch <subcommand>\n  --dry-run  print\n\"\"\"\n"
    check hyphened.optionsUsage == @["dry-run"]  # hyphen inside name is name


  test "knoller, crier and knower, which checker imports by path, are held to dead-export rule":
    check isExporting("curator/overseer/src/layout.nim")  # check module
    check isExporting(PATH_KOCH)  # checker
    check isExporting("curator/knoller/src/knoller.nim")  # umbrella of knoller
    check isExporting("curator/knoller/src/knoller/tokens.nim")  # module of knoller
    check isExporting("curator/crier/src/crier.nim")  # umbrella of crier
    check isExporting("curator/crier/src/crier/report.nim")  # module of crier
    check isExporting("curator/knower/src/knower/claims_log.nim")  # module of knower
    check not isExporting("curator/knoller/tests/suites/test_tokens.nim")  # suite exports none
    check not isExporting("curator/crier/tests/suites/test_report.nim")  # nor crier's
    check not isExporting("curator/teacher/src/teacher.nim")  # other project
    check not isExporting(DIRECTORY_TALLIER & "/src/tallier/guards.nim")  # package of projects
    check not isExporting("curator/crierx/src/x.nim")  # folder sharing prefix is no project
    check isCalling("curator/overseer/tests/suites/test_layout.nim")  # overseer's suite calls
    check isCalling("curator/knoller/tests/suites/test_tokens.nim")  # knoller's suite calls
    check isCalling("curator/crier/tests/suites/test_report.nim")  # crier's suite calls
    check isCalling("curator/knower/tests/suites/test_claims_log.nim")  # knower's suite calls
    check not isCalling(DIRECTORY_TALLIER & "/tests/suites/test_guards.nim")  # calls tallier alone
    check not isCalling("curator/knoller/src/knoller/tokens.nim")  # module is no suite
    check not isCalling("curator/crier/src/crier/report.nim")  # nor is crier's


  test "only checks-reference table is read, since document tables others":
    # Repository map rows open with backticked paths and would otherwise read as verbs.
    let document = "## Repository map\n\n| Path | Who |\n|---|---|\n| `koch.nim` | curator |\n" &
      "\n## Checks reference\n\n| Command | Reads |\n|---|---|\n| `tree` | files |\n"
    check document.subcommandsTable == @["tree"]
    # Header row survives, since only `|---|` rule is dropped.
    #   Backtick filter is what separates subcommand rows from it.
    check document.section("## Checks reference").rowsTable.len == 2
    check document.section("## Absent").len == 0


  test "section reads past heading inside fence, and matches its heading whole":
    # Case as found: `GUIDE.md`, Glossary process, fences format.
    #   `## Standards` and `## Language` of that format ended section there.
    #   So reader kept 13 of its 67 lines and lost rules of file below fence.
    let
      guide = "## Glossary process\n\nFormat:\n\n```md\n# <project>\n\n## Standards\n\n" &
        "## Language\n```\n\nRules of the file.\n\n## Output contract\n\nSign off.\n"
      glossary = guide.section("## Glossary process")
    check "Rules of the file." in glossary  # read past fence
    check "## Language" in glossary  # example stays text of section
    check "Sign off." notin glossary  # heading outside fence ends it
    check "Sign off." in guide.section("## Output contract")
    # Domain: fence indented or left open, heading longer than one asked for, and line ends.
    check "Pin." in "## A\n\n  ```\n## B\n  ```\n\nPin.\n".section("## A")  # indented fence
    check "Pin." in "## A\n\n```\n## B\n\nPin.\n".section("## A")  # open fence runs to end
    check "## Toolchain notes\n\nPin.\n".section("## Toolchain").len == 0  # whole heading
    check "## Toolchain\r\n\r\nPin.\r\n".section("## Toolchain").strip == "Pin."  # CRLF
    check "## A\n\n### Deeper\n\nPin.\n## B\n".section("## A").strip == "### Deeper\n\nPin."


  test "mention of koch run as command names subcommand koch dispatches":
    # Fixture builds each mention from `MARK_KOCH`, so this file writes none it would report.
    let run = "`nim r " & MARK_KOCH & "tree`"
    check run.subcommandsMentioned == @[(1, "tree")]  # compile-and-run form
    check ("x\n./" & MARK_KOCH & "ci --all").subcommandsMentioned == @[(2, "ci")]  # built form
    check ("`" & MARK_KOCH & "tree <project>`").subcommandsMentioned == @[(1, "tree")]  # code span
    check ("nim r --hints:off " & MARK_KOCH & "ci").subcommandsMentioned == @[(1, "ci")]  # options
    # Prose naming koch itself is no command, nor is placeholder.
    check "Nim's own `koch` holds dispatch; koch reads it.".subcommandsMentioned.len == 0
    check ("`" & MARK_KOCH & "<subcommand>`").subcommandsMentioned.len == 0  # placeholder
    check ("nim r x " & MARK_KOCH & "ci").subcommandsMentioned.len == 0  # word between is no option
    let stale = checkMentions("GUIDE.md", "a\n" & run.replace("tree", "gone"), ["ci", "tree"])
    check stale.len == 1  # subcommand koch does not dispatch
    check stale[0].path == "GUIDE.md" and stale[0].line == 2
    check stale[0].brief.endsWith("got `gone`; help: write one `./koch` lists")
    check stale.anyIt(it.rule == "koch.subcommand-mention")
    check checkMentions("GUIDE.md", run, ["ci", "tree"]).len == 0  # dispatched subcommand passes

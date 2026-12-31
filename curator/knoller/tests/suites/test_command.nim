## Replicate command line of `command.nim` header.
##   I.e. what `knoller [--dry-run] [--nim:path] path...` reads, writes, prints and exits with.
##   Command line is driven through `outcome` on text alone.
##   Command line is driven through `outcomeProven` too, with parser stubbed (`stubs.nim`).
##   Compiler of each file (`groupByCompiler`) is driven over real files.
##     Parser is real where it is cheap: `--nim` and `nim` on `PATH`.
##   Prover of pin is stubbed, since serving pin may fetch.
##     `test_compilers.nim` holds real prover of pin.

{.experimental: "strictFuncs".}

import std/[
  algorithm, importutils, options, os, osproc, sequtils, sets, strutils, tables, tempfiles,
  unittest,
]
import ../../../crier/src/crier
import ../../src/knoller/[
  command, compilers, edits, markers, proofs, purity, reports, rewrites, rules, symbols,
]
from ../../src/knoller/chain import ASKS_MAX
from ../../src/knoller/command {.all.} import
  filesNamed, joined, locked, nimblesNearest, Part, resolveMarkers, resolvePures, USAGE
import ./[folders, stubs]


const  #  Hold sources and files of project that command runs over.
  DIRTY = "let X = a+b ## Add.\nproc f(a: int; b: string) = discard\n  ## Run.\n"
    ## Hold Nim source breaking spacing, doc gap and separators, and lacking `strictFuncs`.
  CLEAN = "{.experimental: \"strictFuncs\".}\n\nlet X = a + b  ## Add.\n"
    ## Hold Nim source fix leaves.
  README = currentSourcePath().parentDir.parentDir.parentDir / "README.md"
    ## Record listing every rule id output cites.
  SUITES =
      "{.experimental: \"strictFuncs\".}\n\nimport std/unittest\n" &
      "suite \"A\":\n  test \"a\":\n    check true\n  test \"b\":\n    check true\n"
    ## Hold suites of test file, each run of blank lines short.
  STUB = "discard \"\"\"\naction: run\ncmd: \"nim c -r $file\"\n\"\"\"\ninclude \"suites.nim\"\n"
    ## Hold Testament stub whose `cmd` holds `-r`.
  UMBRELLA = "{.experimental: \"strictFuncs\".}\n\nimport ./p/a\n"
    ## Hold library umbrella lacking profiler import.
  GROUPED = "{.experimental: \"strictFuncs\".}\n\nlet S = @(x) + @(x[0])  ## Join.\n"
    ## Quote Nim source holding group parser proves needless, and group it refuses.
  NIM = getCurrentCompilerExe()  ## Locate compiler building suite, at pin, whose parser answers.
  COMMIT = "27763495bcfe265507ca98aedc1c7064bf1e0e4d"  ## Name full commit of Nim, as pin names it.
  UNSERVED = "Parser proved no removal, since no compiler serves pin; got `"
    ## Open warning of pin no compiler serves, as `proversPin` writes it.
  UNSETTLED =
    "File still changes after 3 rounds of fixers, so fix leaves it as written; got `3` rounds."
    ## Spell message of file fixers do not settle, as `chain.nim` writes it.
  HEAD_EXPENSIVE = "## Run.\n\n{.experimental: \"strictFuncs\".}\n\n"  ## Open each module below.
  PACKAGE_EXPENSIVE = [
    ("p/p.nimble", "version = \"0.1.0\"\n"),
    ("p/a.nim", HEAD_EXPENSIVE & "func helper(x: int): int = x + 1\n  ## Add one.\n\n" &
      "proc twice*(x: int): int = x * 2\n  ## Scale.\n\nfunc scalar*(): int = 1\n  ## Set.\n\n" &
      "const ANTISCALAR* = 2  ## Tag.\n"),
    ("p/b.nim", HEAD_EXPENSIVE & "import ./a {.all.}\n\nlet ONE* = helper(0)  ## Set.\n"),
  ]
    ## Lay out package breaking each expensive rule alone, as PGA library breaks it.
    ##   Package holds:
    ##     Private symbol sibling reaches.
    ##     `proc` compiler proves pure.
    ##     Glued `anti` words of package decide.
  TREE_MARKERS = [
    ("top.nim", "{.experimental: \"strictFuncs\".}\n\nlet one* = 1  ## Set.\n"),
    ("p/a.nim", "{.experimental: \"strictFuncs\".}\n\nfunc helper(x: int): int = x + 1\n"),
    ("p/b.nim", "{.experimental: \"strictFuncs\".}\n\nimport ./a {.all.}\n\necho helper(1)\n"),
  ]
    ## Lay out root of no nimble file, holding module beside folder `p`.
    ##   Layout is as PGA library at `7ef9f4db` holds `pga.nim` beside `pga/`.
    ##   Each folder is project, and root project lists `p` too.


proc writeStubs(directory: string, meeting: openArray[string] = []): string =
  ## Write stub `nim` and `nimsuggest` of POSIX under directory, and read path of its `nim`. Each
  ##     adds its tool and folder to `calls` there, and answers as compiler finding nothing:
  ##   `nimsuggest` closes each command with mark of tester mode, and `nim` writes nothing.
  ##   Call `meeting` names, as tool, folder and last argument, waits until each call it names
  ##       runs at once.
  ##     Then it writes them to `met`, which ends each wait after.
  ##   Other call waits on none.
  ##     So pool of two threads reaches calls named whatever order its jobs take.
  ##     So two other calls meeting write nothing.
  ##   Bound of 30 s is budget that ends run that never meets, since nothing else ends it.
  ##     So machine that takes 30 s between two starts fails run that did meet.
  const
    head = "#!/bin/sh\nd='$D'\necho \"${0##*/} $PWD\" >> \"$d/calls\"\n"
    meets = "for last do :; done\ncall=\"${0##*/} $PWD $last\"\n" &
        "if grep -qxF \"$call\" \"$d/meeting\" 2>/dev/null; then\n" &
        "  echo \"$call\" > \"$d/running.$$\"\n  i=0\n" &
        "  while [ ! -e \"$d/met\" ] && [ $i -lt 300 ]; do\n" &
        "    cat \"$d\"/running.* > \"$d/seen.$$\" 2>/dev/null\n" &
        "    grep -vxFf \"$d/seen.$$\" \"$d/meeting\" >/dev/null || " &
        "mv -f \"$d/seen.$$\" \"$d/met\"\n" &
        "    sleep 0.1\n    i=$((i + 1))\n  done\n  rm -f \"$d/running.$$\" \"$d/seen.$$\"\nfi\n"
    answer = "if [ \"${0##*/}\" = nimsuggest ]; then\n  echo '!EOF!'\n" &
        "  while read -r line; do\n    [ \"$line\" = quit ] && break\n    echo '!EOF!'\n" &
        "  done\nfi\n"
  if meeting.len > 0: writeFile(directory / "meeting", meeting.join("\n") & "\n")
  for tool in ["nim", "nimsuggest"]:
    let path = directory / tool
    writeFile(path, (head & meets & answer).replace("$D", directory))
    setFilePermissions(path, {fpUserRead, fpUserWrite, fpUserExec})
  directory / "nim"


proc calls(directory, tool: string): int =
  ## Count calls of tool that stubs under directory logged (`writeStubs`); none where none ran.
  if not fileExists(directory / "calls"): return 0
  readFile(directory / "calls").splitLines.countIt(it.startsWith(tool & " "))


proc outcomeEvery(
  files: openArray[(string, string)],
  locked: openArray[string],
  is_dry_run: bool,
  directory: string,
  prover: Prover,
): Outcome =
  ## Fix every file again each round of asking.
  ##   It is reference that loop of `outcomeProven`, fixing files that asked alone, is held equal
  ##       to (Article IX.2).
  var
    proofs = Proofs()
    failure = ""
  result = outcome(files, locked, is_dry_run, directory, proofs)
  for ask in 1..ASKS_MAX:
    if result.asked.len == 0: break
    if failure.len > 0:
      for source in result.asked: proofs.answers[source] = @[]
    else: failure = proofs.answered(result.asked, prover)
    result = outcome(files, locked, is_dry_run, directory, proofs, failure)


func shown(path, directory, source, nimble: string): seq[string] =
  ## Print check of one file path names from directory, beside nimble file nearest it, path read
  ##     as `<path>`.
  let outcome = outcome(
    [(path, source)], [], is_dry_run = true, directory, nimbles = {path: nimble}.toTable
  )
  outcome.lines.mapIt(it.replace(path, "<path>"))


func isNaming(line: string, rule: Rule): bool =
  ## Decide whether line of output names rule: rewrite, change due, finding or warning of it.
  (": " & rule.id & " ") in line or (": " & rule.id & ":") in line



suite "Internal: Command Line":
  test "path is required, and option other than `--dry-run` is usage error":
    check parseOptions(["a.nim"]).get.paths == @["a.nim"]  # path alone fixes
    check parseOptions(["--dry-run", "a.nim", "src"]).get.is_dry_run  # two paths
    check parseOptions([]).isNone  # `initOptParser` reads command line of this binary: no path
    check parseOptions(["--dry-run"]).isNone  # option alone names no path
    check parseOptions(["--width=80", "a.nim"]).isNone  # no style option
    check parseOptions(["--dry-run=no", "a.nim"]).isNone  # option takes no value
    check parseOptions(["a.nim"]).get.nim.len == 0  # none named: pin above each file decides
    check parseOptions(["--nim:/p/bin/nim", "a.nim"]).get.nim == "/p/bin/nim"
    check parseOptions(["a.nim"]).get.form.isNone  # terminal picks form
    check parseOptions(["--form:line", "a.nim"]).get.form == some(Form.Line)
    check parseOptions(["--form:terminal", "a.nim"]).get.form == some(Form.Terminal)
    check parseOptions(["--form:json", "a.nim"]).isNone  # two forms alone (STYLE.md §3)
    check parseOptions(["--nim", "a.nim"]).isNone  # compiler option names compiler


  test "help asks for usage alone, with or without path":
    # Case as found (#1980): `knoller --help` printed usage as error and exited 2.
    # Domain: each spelling, alone, beside path, before option run takes not and after one, and
    #     with value.
    for option in ["--help", "-h"]:
      check parseOptions([option]).get.is_help  # no path needed
      check parseOptions(["a.nim", option]).get.is_help
      check parseOptions([option, "--bogus"]).get.is_help  # nothing after it is read
      check parseOptions(["--bogus", option]).isNone  # fault before it is still told
      check parseOptions([option & ":no"]).isNone
    check not parseOptions(["a.nim"]).get.is_help
    # Case of review of #2040: `--bogus --help` was told that it names no path too.
    check refusals(["--help:no"]) == @["Option takes no value; got `no` for `--help`."]
    check refusals(["--bogus", "-h"]) == @["Knoller takes no such option; got `--bogus`."]


  test "usage error says which option run takes not, and why":
    # Case as found (review of knoller on #1549, 2026-12-24): `knoller --nim a.nim`.
    #   Run printed usage alone, so no line said that option lacks its value.
    # Domain: each option with value it takes, with none and with one it takes not, unknown
    #     option of each length and kind, and no path.
    for (arguments, wanted) in {
      "--nim a.nim": @["Option takes path of compiler after `:`; got `` for `--nim`."],
      "--form a.nim": @["Option takes `terminal` or `line` after `:`; got `` for `--form`."],
      "--form:json a.nim":
        @["Option takes `terminal` or `line` after `:`; got `json` for `--form`."],
      "--dry-run:no a.nim": @["Option takes no value; got `no` for `--dry-run`."],
      "--full=yes a.nim": @["Option takes no value; got `yes` for `--full`."],
      "--width=80 a.nim": @["Knoller takes no such option; got `--width`."],
      "--check a.nim": @["Run that writes nothing takes `--dry-run`; got `--check`."],
      "-c a.nim": @["Knoller takes no such option; got `-c`."],
      "--c a.nim": @["Knoller takes no such option; got `--c`."],  # dashes as typed
      "-- a.nim": @["Knoller takes no such option; got `--`."],
      "--rules a.nim": @["Option takes ids of rules after `:`; got `` for `--rules`."],
      "a.nim --skip": @["Option takes ids of rules after `:`; got `` for `--skip`."],
      "--dry-run": @["Run names no path of file or directory."],
      "--nim --bogus": @[
        "Option takes path of compiler after `:`; got `` for `--nim`.",
        "Knoller takes no such option; got `--bogus`.",
        "Run names no path of file or directory.",
      ],  # each one, in order given
      "--dry-run --full --nim:/p/nim --form:line --form:terminal --rules:tab --skip:fence a.nim":
        newSeq[string](),
      "--rules:nope a.nim": newSeq[string](),  # id is `idsUnknown`'s
    }:
      let arguments = arguments.splitWhitespace
      check refusals(arguments) == wanted
      check wanted.len == 0 or parseOptions(arguments).isNone  # no refused line runs


  test "each file run names is read once, and run that names no Nim file is refused":
    # Cases as found (review of knoller on #1549, 2026-12-24):
    #   `knoller . b.nim` took two plans of one rename, and wrote `my_valuee` for `myValue`.
    #   `knoller --check x.txt` printed `0 findings.` and exited 0, having read nothing.
    # Domain: file named twice in same form, in two forms and beside its directory; file of other
    #     extension alone and beside Nim file.
    let
      root = createTempDir("knoller_", "_named")
      before = getCurrentDir()
    defer: removeDir(root)
    root.writeTree([("a.nim", "x\n"), ("b.nim", "x\n"), ("sub/c.nims", "x\n"), ("x.txt", "x\n")])
    root.trackTree
    setCurrentDir(root)
    defer: setCurrentDir(before)
    check filesNamed(["b.nim", "b.nim"]) == (@["b.nim"], "")
    check filesNamed(["b.nim", "./b.nim", root / "b.nim", "sub/../b.nim"]) == (@["b.nim"], "")
    let listed = [".", "b.nim"].filesNamed
    check listed.refusal.len == 0
    check listed.files.mapIt(it.extractFilename) == @["a.nim", "b.nim", "c.nims"]
    check filesNamed(["b.nim", "."]).files[0] == "b.nim"  # first path names it
    check filesNamed(["b.nim", "."]).files.len == 3
    check filesNamed(["x.txt", "b.nim"]) == (@["b.nim"], "")  # passed over
    check filesNamed(["x.txt"]) == (newSeq[string](), "No path names Nim file; got `x.txt`.")
    check filesNamed(["x.txt", "sub/../x.txt", "./x.txt"]).refusal ==
        "No path names Nim file; got `x.txt` and 2 more."  # one line, however many paths
    check filesNamed(["absent.nim"]).refusal ==
        "Path names no file or directory; got `absent.nim`."


  test "file that link names too is read at path of its own, never at path of link":
    # Cases as found (review of #1680, 2026-12-24), each read at link that came first:
    #   `a/test_a.nim` links to test file of package `z`, so `knoller --check .` took it for file
    #       of no package, printed `0 findings.` and exited 0.
    #   `a.nim` links to `x.txt`, so `knoller --check x.txt a.nim` read `x.txt` by no rule.
    #   `a_link.nim` links to `z.nim`, so rename of declaration in `z.nim` was refused.
    #   `co` links to checkout, so `a/test_a.nim` hid target that run named through `co`.
    # Domain:
    #   Link before its target and after it; link to file, to folder and to link.
    #   Link whose target run names not, or is no Nim file; two links to one such target.
    #   Target that run names through link above its checkout.
    when defined(windows):
      # Gap: `expandFilename` resolves no link there, and link asks right there.
      #   So link reads as file of its own there (`PROVENANCE.md`, Command line).
      skip()
    else:
      let
        root = createTempDir("knoller_", "_links")
        outside = createTempDir("knoller_", "_target")
        before = getCurrentDir()
      defer:
        removeDir(root)
        removeDir(outside)
      root.writeTree([("d/m.nim", "x\n"), ("x.txt", "x\n")])
      outside.writeTree([("o.nim", "x\n")])
      for (target, link) in {
        "m.nim": "d/a.nim",  # sorts before its target
        "a.nim": "d/b.nim",  # link to link
        "m.nim": "d/z.nim",  # sorts after its target
        "d": "c",  # link to folder
        ".": "co",  # link to checkout
        "x.txt": "t.nim",  # target no rule reads
        outside / "o.nim": "o.nim",  # target no listing holds
        outside / "o.nim": "p.nim",
      }: createSymlink(target, root / link)
      root.trackTree
      setCurrentDir(root)
      defer: setCurrentDir(before)
      check ".".listed == (@["./d/m.nim", "./o.nim", "./t.nim"], "")
      check "d".listed == (@["d/m.nim"], "")
      check "c".listed == (@["c/m.nim"], "")  # listing alone keeps path as named
      check filesNamed(["."]) == (@["./d/m.nim", "./o.nim", "./t.nim"], "")
      for paths in [
        @["c", "d"], @["d", "c"], @["c/m.nim", "d"], @["d/a.nim", "c/b.nim", "d/m.nim"],
      ]:
        check paths.filesNamed == (@["d/m.nim"], "")
      for paths in [
        @["d/a.nim", "co/d/m.nim"], @["co/d/m.nim", "d/a.nim"], @["c/m.nim", "co/d"],
        @["c/a.nim", "co/co/d/m.nim"],
      ]:
        check paths.filesNamed.files.mapIt(it.replace("co/", "")) == @["d/m.nim"]
      check filesNamed(["co/d", "d"]) == (@["d/m.nim"], "")
      check filesNamed(["d/a.nim"]) == (@["d/a.nim"], "")  # link alone names it
      check filesNamed(["d/b.nim", "d/a.nim"]) == (@["d/b.nim"], "")  # first of two links
      check filesNamed(["x.txt", "t.nim"]) == (@["t.nim"], "")


  test "rename that writes file through link writes it where run names its target":
    # Case as found (second review of #1680, 2026-12-24): `one/use.nim` links to `../two/use.nim`,
    #     and run of both packages reads it at `two`.
    #   Rename of declaration in `one` was refused, as though run left `use.nim` alone.
    # Domain: link of other package that run reads at its target, and that run reads not.
    when defined(windows):
      skip()  # Gap: link asks right there.
    else:
      let root = createTempDir("knoller_", "_across")
      defer: removeDir(root)
      root.writeTree([
        ("one/one.nimble", "version = \"0.1.0\"\n"),
        ("one/nim.cfg", "--path:\".\"\n"),
        ("one/a.nim", "func my_thing*(x: int): int = x\n"),
        ("two/two.nimble", "version = \"0.1.0\"\n"),
        ("two/nim.cfg", "--path:\"../one\"\n"),
        ("two/use.nim", "import a\n\necho my_thing(1)\n"),
      ])
      createSymlink("../two/use.nim", root / "one" / "use.nim")
      root.trackTree
      let files = ["one/a.nim", "two/use.nim"].mapIt((it, readFile(root / it)))
      var
        toolchains = initToolchains()
        listings = Listings()
      let both = files.planRenames([], NIM, root, toolchains, listings, rules = {Rule.CaseName})
      check both.mapIt(it.refusal) == @[""]
      check both[0].edits.keys.toSeq.sorted == @["one/a.nim", "two/use.nim"]  # as run names them
      let alone =
        files[0..0].planRenames([], NIM, root, toolchains, listings, rules = {Rule.CaseName})
      check alone.mapIt(it.refusal) ==
          @["it would write `use.nim`, which this run leaves alone"]


  test "nimble file whose copy lock beside it holds is passed over, however path names it":
    # Cases as found (reviews of #1680, 2026-12-24):
    #   `knoller p.nimble` rewrote file that `atlas.lock` holds, and `knoller ./p.nimble` passed it
    #       over.
    #   `knoller l.nimble`, link to that file, rewrote it too.
    #   Run that named that file alone printed `0 findings.` and exited 0, having read nothing.
    # Domain:
    #   Path in each form, from directory of lock and from above it.
    #   Link to such file, and link beside lock that holds its name.
    #   Nimble file that lock beside it holds not, or that has no lock beside it; Nim file there.
    let
      root = createTempDir("knoller_", "_locked")
      before = getCurrentDir()
    defer: removeDir(root)
    root.writeTree([
      ("p.nimble", "x\n"),
      ("other.nimble", "x\n"),
      ("a.nim", "x\n"),
      ("atlas.lock", "{\"nimbleFile\": {\"filename\": \"p.nimble\", \"content\": [\"x\"]}}\n"),
      ("sub/q.nimble", "x\n"),
      ("sub/atlas.lock", "{\"nimbleFile\": {\"filename\": \"q.nimble\", \"content\": [\"x\"]}}\n"),
      ("free/p.nimble", "x\n"),
    ])
    setCurrentDir(root)
    defer: setCurrentDir(before)
    for path in [
      "p.nimble", "./p.nimble", "sub/../p.nimble", root / "p.nimble", "sub/q.nimble",
      "sub" / "q.nimble",
    ]:
      check [path].locked == @[path]
    check ["other.nimble", "a.nim", "free/p.nimble"].locked.len == 0
    when not defined(windows):  # asks right there, and resolves no link
      createSymlink("p.nimble", root / "l.nimble")
      for folder in ["far", "near"]: createDir(root / folder)
      createSymlink("../sub/q.nimble", root / "far" / "q.nimble")  # lock beside target
      createSymlink("../free/p.nimble", root / "near" / "p.nimble")
      check ["l.nimble", "far/q.nimble"].locked == @["l.nimble", "far/q.nimble"]
      check ["near/p.nimble"].locked.len == 0  # no lock beside either
      writeFile(root / "near" / "atlas.lock", readFile(root / "atlas.lock"))
      check ["near/p.nimble"].locked == @["near/p.nimble"]  # lock beside link
    check filesNamed(["p.nimble"]).refusal ==
        "Lock holds each file that paths name, so run reads none; got `p.nimble`."
    check filesNamed(["p.nimble", "sub/q.nimble", "p.nimble"]).refusal ==
        "Lock holds each file that paths name, so run reads none; got `p.nimble` and 1 more."
    check filesNamed(["p.nimble", "a.nim"]) == (@["p.nimble", "a.nim"], "")  # `main` passes it over


  test "run takes fast rules alone, every rule under `--full`, and each rule it names or skips":
    # Ruling 7253963358 of #1017:
    #   Run of no option takes fast rules alone, and flag takes every rule.
    #   Run names rules to take and skip by id.
    #   Id naming no rule is usage error.
    let
      fast = rulesTaken([], [], is_full = false)
      full = rulesTaken([], [], is_full = true)
    check parseOptions(["a.nim"]).get.rules == fast  # no option
    check parseOptions(["--full", "a.nim"]).get.rules == full
    check parseOptions(["--rules:name-case,tab", "a.nim"]).get.rules == {Rule.CaseName, Rule.Tab}
    check parseOptions(["--rules:tab", "--rules:fence", "a.nim"]).get.rules ==
        {Rule.Tab, Rule.Fence}  # option repeats
    check parseOptions(["--full", "--rules:tab", "a.nim"]).get.rules == full  # beside every rule
    check parseOptions(["--skip:missing-doc", "a.nim"]).get.rules == fast - {Rule.DocMissing}
    check parseOptions(["--full", "--skip:marker-used,func-pure", "a.nim"]).get.rules ==
        full - {Rule.UsedMarker, Rule.PureFunc}
    for arguments in [
      @["--rules:nope", "a.nim"],  # id naming no rule
      @["--skip:tab,nope", "a.nim"],
      @["--rules:", "a.nim"],  # value is next argument: id `a.nim`, and no path
      @["a.nim", "--rules:"],  # list naming no id, as last argument
      @["--rules:tab,", "a.nim"],  # empty id
      @["--full:yes", "a.nim"],  # flag takes no value
      @["--rules:tab", "--skip:tab", "a.nim"],  # rule named and skipped
      @["--full"],  # option alone names no path
    ]:
      check parseOptions(arguments).isNone
    check idsUnknown(["--rules:tab,nope", "--skip:also", "--full", "a.nim"]) == @["nope", "also"]
    check idsUnknown(["--rules:tab", "a.nim"]).len == 0
    check idsUnknown(["--rules:tab,", "a.nim"]) == @[""]  # empty id among others
    check idsUnknown(["--rules", "--skip", "a.nim"]).len == 0  # no value: `refusals` says so
    for option in ["--full", "--rules:", "--skip:", "experimental"]: check option in USAGE


  test "rule run both names and skips is usage error, and its line names that rule":
    # Case: `--rules:tab --skip:tab` printed usage alone, so no line said which rule (critic
    #     of #1017).
    # Domain: every rule, named and skipped in either order, and named twice.
    #   Rule only named and rule only skipped stand beside it.
    # Id naming no rule is `idsUnknown`'s alone.
    for rule in Rule:
      let other = if rule == Rule.Tab: Rule.Fence else: Rule.Tab
      check idsNamedAndSkipped(["--rules:" & rule.id, "--skip:" & rule.id, "a.nim"]) == @[rule.id]
      check idsNamedAndSkipped([
        "--skip:" & rule.id & "," & other.id, "--rules:" & rule.id, "--rules:" & rule.id, "a.nim"
      ]) == @[rule.id]  # skipped first, named twice, other skipped alone
      check idsNamedAndSkipped(["--rules:" & rule.id & "," & other.id, "--skip:" & rule.id]) ==
          @[rule.id]  # other named alone
      check idsNamedAndSkipped(["--rules:" & rule.id, "--skip:" & other.id, "a.nim"]).len == 0
      check idsNamedAndSkipped(["--full", "--skip:" & rule.id, "a.nim"]).len == 0
    check idsNamedAndSkipped(["--rules:tab,fence", "--skip:fence,tab", "a.nim"]) ==
        @["tab", "fence"]  # in order run names them
    check idsNamedAndSkipped(["--rules:nope", "--skip:nope", "a.nim"]).len == 0


  test "dialect follows extension, and other file has none":
    check "a.nim".dialect == some(Dialect.Module)
    check "a.nims".dialect == some(Dialect.Script)
    check "a.nimble".dialect == some(Dialect.Package)
    check "a.md".dialect.isNone and "nim.cfg".dialect.isNone


  test "fix writes changed file alone, and prints each rewrite by rule id, then sentence":
    let outcome = outcome([("a.nim", DIRTY), ("b.nim", CLEAN)], [], is_dry_run = false)
    check outcome.written.len == 1 and outcome.written[0][0] == "a.nim"  # clean file unwritten
    check outcome.lines == @[
      "a.nim: strictfuncs fixed",  # whole file: path alone
      "a.nim:1: expression-spacing fixed",
      "a.nim:1: trailing-comment fixed",
      "a.nim:2: definition-blank-lines fixed",
      "a.nim:2: parameter-separators fixed",
      "5 findings in 1 file: 5 fixed.",
    ]  # sorted by path, line, then rule id; sentence closes run, as in terminal form (#1139)
    check outcome.code == 0  # nothing left
    let again = outcome([outcome.written[0]], [], is_dry_run = false)
    check again.written.len == 0 and again.lines == @["0 findings."]  # second run writes nothing


  test "dry run writes nothing, reports each change due, and exits 1 where any":
    let outcome = outcome([("a.nim", DIRTY)], [], is_dry_run = true)
    check outcome.written.len == 0
    check outcome.lines[^1] == "5 findings in 1 file: 5 auto."
    check outcome.lines[0] == "a.nim: strictfuncs to fix"
    check outcome.code == 1
    check outcome([("b.nim", CLEAN)], [], is_dry_run = true).code == 0  # nothing due


  test "finding fix leaves prints by rule id with its message, and exits 1":
    let
      crossing = "let A = 1+2\nvar M = f(\n  #!fix off\n  1,  0,\n)\n#!fix on\n"
      outcome = outcome([("a.nims", crossing)], [], is_dry_run = false)
    check outcome.written.len == 0  # fence it cannot read leaves file as written
    check outcome.lines[0].startsWith("a.nims:2: fence: ")
    check "message=\"fence closes outside bracket" in outcome.lines[0]
    check outcome.lines[^1] == "1 finding in 1 file: 1 manual."  # sentence counts finding left
    check outcome.code == 1


  test "finding left keeps its column only where fix keeps its line up to its span":
    # Case: `h` of `p/src/kept.nim:4` in `test_packages.nim` printed column 3 of `  h = …`, which
    #     fix wrote.
    #   It printed that column under `let h = …` as given, so marker stood off its rune.
    # Domain: line fix rewrites before span, and line fix extends after it.
    const help = " help=\"rename it to the case of its kind\""
    check outcome([("a.nims", "let g = 1\nlet h = 2\n")], [], is_dry_run = true).lines.filterIt(
      "name-case" in it
    ) == @[
      "a.nims:1: name-case: actual=\"g\" expect=\"G\" message=\"global is " &
        "`SCREAMING_SNAKE_CASE`\"" & help,
      "a.nims:2: name-case: actual=\"h\" expect=\"H\" message=\"global is " &
        "`SCREAMING_SNAKE_CASE`\"" & help,
    ]  # joined under one `let`, so no column
    check outcome([("a.nims", "const g = 1\n")], [], is_dry_run = true).lines.filterIt(
      "name-case" in it
    ) == @[
      "a.nims:1:7: name-case: actual=\"g\" expect=\"G\" message=\"global is " &
        "`SCREAMING_SNAKE_CASE`\"" & help,
    ]  # doc written after `g` keeps line up to it


  test "file fixers do not settle prints by path alone with no rule, before findings, and exits 1":
    # Domain: unsettled file alone, and beside file that settles, under fix and `--dry-run`. No
    #     source of suite leaves chain unsettled, so part stands for what `part` gives.
    privateAccess(Part)
    let
      alone = [Part(path: "b.nim", unsettled: UNSETTLED)]
      tab = initReport("b.nim", 2, Rule.Tab, "Line holds tab.")
      beside = [
        Part(path: "b.nim", unsettled: UNSETTLED, left: @[tab]),
        Part(path: "a.nim", fixed: @[initReport("a.nim", 1, Rule.SpacingExpression)]),
      ]
    for is_dry_run in [false, true]:
      let
        outcome = if is_dry_run: " to fix" else: " fixed"
        word = if is_dry_run: "auto" else: "fixed"
      check alone.joined(is_dry_run, []).lines ==
          @["b.nim: unsettled: " & UNSETTLED, "0 findings; 1 file unsettled."]
      check alone.joined(is_dry_run, []).code == 1  # unsettled file alone fails run
      check beside.joined(is_dry_run, []).lines == @[
        "a.nim:1: expression-spacing" & outcome,
        "b.nim: unsettled: " & UNSETTLED,
        "b.nim:2: tab: message=\"line holds tab\"",
        "2 findings in 2 files: 1 " & word & ", 1 manual; 1 file unsettled.",
      ]  # after rewrites, before findings left; sentence counts it, as in terminal form
      check beside.joined(is_dry_run, []).code == 1


  test "terminal form prints rows of `auto` first, then unsettled file, blocks, table, sentence":
    # Case:
    #   Terminal form printed one line for each rewrite and closed on count alone (#1127).
    #   Line form closed on `3 to fix.`, which left out each finding of `manual` and `note` (#1139).
    # Domain: fix and `--dry-run`, each group, and run of no finding.
    privateAccess(Part)
    let
      tab = initReport("b.nim", 2, Rule.Tab, "Line holds tab.")
      debug = initReport("b.nim", 1, Rule.OutputDebug, "Code leaves no debug output; got `x`.")
      parts = [
        Part(path: "b.nim", source: "x\nlet\tb = 2\n", unsettled: UNSETTLED, left: @[tab],
             held: @[debug]),
        Part(path: "a.nim", fixed: @[
          initReport("a.nim", 3, Rule.SpacingExpression),
          initReport("a.nim", 1, Rule.SpacingExpression),
          initReport("a.nim", 2, Rule.DocMissing),
        ]),
      ]
    for is_dry_run in [false, true]:
      let
        word = if is_dry_run: "auto" else: "fixed"
        lines = parts.joined(is_dry_run, [], Form.Terminal).lines
      check lines[0 .. 2] == @[
        "a.nim  :1, 3  expression-spacing  2 " & word,
        "       :2     missing-doc         1 " & word,
        "b.nim: unsettled: " & UNSETTLED,
      ]  # rows of file in order of first line, then unsettled file
      check lines[3] == "" and lines[4].startsWith("b.nim:2  tab\n")  # manual block
      check lines[5] == "" and lines[6].startsWith("b.nim:1  debug-output note\n")  # then note
      check lines[7] == "" and lines[8].endsWith("auto  manual  note")
      check lines[^1] == "5 findings in 2 files: 3 " & word & ", 1 manual, 1 note; 1 file " &
        "unsettled."  # sentence counts unsettled file
      let alone = [Part(path: "b.nim", unsettled: UNSETTLED)].joined(is_dry_run, [], Form.Terminal)
      check alone.lines == @["b.nim: unsettled: " & UNSETTLED, "", "0 findings; 1 file unsettled."]
      check alone.code == 1  # so `0 findings.` never stands beside exit 1
      check parts.joined(is_dry_run, []).lines[^1] == lines[^1]  # line form: sentence, no table
    check joined([], true, [], Form.Terminal).lines == @["0 findings."]  # clean run
    check parts.joined(true, [], Form.Terminal, is_colored = true).lines[0].startsWith(
      "\e[1ma.nim\e[0m  \e[1m:1, 3\e[0m  \e[2mexpression-spacing\e[0m")


  test "finding and note print through renderer: line form, unless caller picks terminal":
    # Domain: finding left and warning of one file, in each form, colored and not (STYLE.md §3).
    privateAccess(Part)
    let
      tab = initReport("b.nim", 2, Rule.Tab, "Line holds tab.")
      held = initReport(
        "b.nim", 1, Rule.FenceHeld, "Fence keeps its lines as written; got lines `1` to `2`."
      )
      parts = [Part(path: "b.nim", source: "#!fix off\nlet\tb = 2\n", left: @[tab], held: @[held])]
    check parts.joined(true, []).lines == @[
      "b.nim:2: tab: message=\"line holds tab\"",
      "b.nim:1: fence-held note: actual=\"lines `1` to `2`\" message=\"fence keeps its lines " &
        "as written\"",
      "2 findings in 1 file: 1 manual, 1 note.",
    ]  # pipe or log: one line each, then sentence of terminal form (#1139)
    check parts.joined(true, [], Form.Terminal).lines == @[
      "",
      "b.nim:2  tab\n\n  line holds tab\n\n     2 │ let␉b = 2",
      "",
      "b.nim:1  fence-held note\n\n  fence keeps its lines as written\n\n" &
        "     1 │ #!fix off\n\n  actual  lines `1` to `2`",
      "",
      "            auto  manual  note",
      "tab            ·       1     ·",
      "fence-held     ·       ·     1",
      "─".repeat(30),
      "total          0       1     1",
      "",
      "2 findings in 1 file: 1 manual, 1 note.",
    ]  # terminal: blank line before each finding, and before table and sentence (#1127)
    check not parts.joined(true, [], Form.Terminal).lines.anyIt("\e[" in it)  # no color unasked
    check parts.joined(true, [], Form.Terminal, is_colored = true).lines.anyIt(
      "\e[1mb.nim:2\e[0m" in it
    )  # location bold, in default color


  test "finding left prints at its line in file as given, as each rewrite does":
    let
      source = "let A = 1  ## Set.\nlet B = not x == y  ## Keep.\n"
      outcome = outcome([("a.nim", source)], [], is_dry_run = true)
    check outcome.lines.len == 5
    check outcome.lines[0..2] == @[
      "a.nim: missing-doc to fix", "a.nim: strictfuncs to fix", "a.nim:1: single-bindings to fix",
    ]  # keyword line that bindings share is new, so its doc traces to no line as given
    check outcome.lines[3].startsWith("a.nim:2: not-over-binary: ")  # fix moves it to 5


  test "check exits 1 on each finding fixers leave, fence or none, and fence counts it":
    # Case held (#557):
    #   `knoller --check` ran idiom checks of static pass on file holding fence alone.
    #     It did so in `chain.nim`, in `checkFenceHeld` against `checkFormatting`.
    #   It ran checks of form, articles, entry block, names and waits never.
    #   So it exited 0 on each source below.
    # Domain: each rule of knoller static pass of `curator/overseer` reads that fixers can leave, as
    #     left.
    #   Rule fixers always clear (trailing whitespace, banners, `strictFuncs`, stub keys) is none.
    #   Fixed wait reads where caller says drive code alone, which command line never says (#886).
    #     So `test_chain.nim` holds it (#886).
    let module = "{.experimental: \"strictFuncs\".}\n\n"
    for (path, source, rule) in [
      ("a.nim", module & "const TEXT = \"" & "word ".repeat(24) & "\"\n", Rule.LineWidth),
      ("a.nim", module & "discard 1  # Tab\there.\n", Rule.Tab),  # tab outside string
      ("a.nim", module & "discard 1\r# Lone CR.\n", Rule.LineEnding),
      ("a.nims", "", Rule.FileEnding),  # empty file
      ("a.nim", module & "# The end.\n", Rule.ArticleInComment),  # capital article stays
      ("a.nim", module & "when isMainModule:\n  var count {.global.} = 0\n", Rule.BlockEntry),
      ("a.nim", module & "func f(): int =\n  return result\n", Rule.ReturnResult),
      ("a.nim", module & "proc getX() = discard\n", Rule.VerbAction),
      ("a.nim", module & "type Space = enum\n  base, Anti\n", Rule.CaseMember),
      ("a.nim", module & "{.push inline.}\nproc f() = discard\n{.pop.}\n", Rule.PushForeign),
      ("tests/test_a.nim", module & "include \"suites.nim\"\n", Rule.HeaderStub),
      ("tests/suites/test_a.nim", module & "echo x\n", Rule.OutputDebug),
      ("a.nim", module & "proc f(ctx: int) = discard\n", Rule.Abbreviation),
      ("a.nim", module & "proc f(quiet: bool) = discard\n", Rule.NameBoolean),
      ("a.nim", module & "const LUT_GRADE = 1\n", Rule.TableLookup),
      ("a.nim", module & "type basis_digits = int\n", Rule.CaseName),
      ("a.nim", module & "type Pair[Key, V] = object\n", Rule.LetterPlaceholder),
      ("a.nim", module & "var 𝐧 = 2\n", Rule.Notation),
      ("a.nim", module & "type Algebra = int\nconst ALGEBRA = 1\n", Rule.WordGlobal),
      ("a.nim", module & "func f() {.used.} = discard\n", Rule.ConsumerUsed),
      ("tests/suites/test_a.nim", module & "import std/random\n", Rule.SeedRandom),
      ("a.nim", module & "import ./[\n  b,  # Why.\n  a,\n]\n", Rule.ImportBracket),  # comment
      ("a.nim", module & "import ./a\n\nimport std/os\n", Rule.RankImport),  # blank line apart
      ("a.nim", module & "const A = 1\nconst B = \"\"\"\ntext\n\"\"\"\n", Rule.BindingsSingle),
    ]:
      let outcome =
        outcome([(path, source)], [], is_dry_run = true, nimbles = {path: "a.nimble"}.toTable)
      check outcome.code == 1  # violation fails run
      check outcome.lines.anyIt(it.startsWith(path) and (" " & rule.id & ": ") in it)
    let fenced = outcome([("a.nims", "#!fix off\nlet a = 1 \n#!fix on\n")], [], is_dry_run = true)
    check fenced.lines.anyIt("inside them trailing-whitespace breaks once at line 2" in it)
    check fenced.code == 1  # fence keeps line from fixer, never from finding


  test "command line keeps each join of package whose file declares `formatValue`":
    let
      module = "{.experimental: \"strictFuncs\".}\n\nlet m = &\"y is {y}, from \" & $x  ## Text.\n"
      format = "{.experimental: \"strictFuncs\".}\n\nproc formatValue*(result: var string; " &
        "value: int; specifier: string) =\n  ## Write value.\n  result.add $value\n"
      due = "a/a.nim:3: interpolation-braces to fix"
    for (files, nimbles, is_due) in [
      (@[("a/a.nim", module)], @{"a/a.nim": "a/a.nimble"}, true),
      (@[("a/a.nim", module), ("a/b.nim", format)],
        @{"a/a.nim": "a/a.nimble", "a/b.nim": "a/a.nimble"}, false),  # one package
      (@[("a/a.nim", module), ("b/b.nim", format)],
        @{"a/a.nim": "a/a.nimble", "b/b.nim": "b/b.nimble"}, true),  # other package
    ]:
      let outcome = outcome(files, [], is_dry_run = true, nimbles = nimbles.toTable)
      check outcome.lines.anyIt(it.startsWith(due)) == is_due
      check outcome.lines.anyIt(it.startsWith("a/a.nim:3:") and "interpolation-braces: " in it) ==
        not is_due


  test "command line reads no file as drive code, so fixed wait passes under `tests` or `tools`":
    # Case held (#886): command line read each file under directory `tests` or `tools` as drive
    #     code.
    #   It did so at any depth.
    #   Drive code under `tests` or `tools` is layout of this repository.
    #   So command line reported fixed wait of drive in any repository.
    # Domain: each directory, at root of package and below it, and neither.
    let module = "{.experimental: \"strictFuncs\".}\n\nsleep(1)\n"
    for path in ["tests/suites/test_a.nim", "tools/build.nim", "src/tools/a.nim", "a.nim"]:
      let outcome =
        outcome([(path, module)], [], is_dry_run = true, nimbles = {path: "a.nimble"}.toTable)
      check not outcome.lines.anyIt(Rule.WaitFixed.id in it)  # fixed wait unread
      check outcome.code == 0


  test "check reads no glossary, so acronym in name of another repository passes":
    # Domain: acronym in camel and Pascal names, in each dialect, beside use of `parseJson`.
    #   Acronyms stand as library of `replications` spells them.
    # V.9 needs glossary, which belongs to repository (D2 of #572).
    let source =
        "import std/json\n\nfunc toJSON*(text: string): JsonNode = parseJson(text)\n" &
        "  ## Parse.\n\ntype GLContext* = object  ## Define context.\n"
    for path in ["a.nim", "a.nims", "a.nimble"]:
      let
        given = if path.endsWith(".nim"): "{.experimental: \"strictFuncs\".}\n\n" & source
          else: source
        outcome = outcome([(path, given)], [], is_dry_run = true)
      check outcome.lines == @["0 findings."] and outcome.code == 0


  test "command line sets no mode of articles, so it drops word reading as article anywhere":
    # Mode of articles is caller's policy (`chain.nim`), and command line holds none.
    #   So `a` of lojban, which joins two names as `or`, goes as English article does.
    let outcome = outcome([("a.nims", "# la .alis. a la .bob. cu klama\n")], [], is_dry_run = true)
    check outcome.lines == @["a.nims:1: article-in-comment to fix", "1 finding in 1 file: 1 auto."]
    check outcome.code == 1  # change due fails check
    let fixed = outcome([("a.nims", "# la .alis. a la .bob. cu klama\n")], [], is_dry_run = false)
    check fixed.written == @[("a.nims", "# la .alis. la .bob. cu klama\n")]  # fix writes word away


  test "each fence prints as note naming what breaks inside it, and changes no exit code":
    let
      fenced = "let A = 1  ## Set.\n#!fix off\nlet B = 1+2  ## Add.\n#!fix on\n"
      outcome = outcome([("a.nims", fenced)], [], is_dry_run = true)
    check outcome.lines == @[
      "a.nims:2: fence-held note: actual=\"lines `2` to `4`\" message=\"fence keeps its " &
        "lines as written, and inside them definition-blank-lines breaks once at line 3 and " &
        "expression-spacing once at line 3\"",
      "1 finding in 1 file: 1 note.",
    ]  # sentence counts note, which asks no fix
    check outcome.code == 0  # break inside fence alone fails nothing
    let written = outcome([("a.nims", fenced)], [], is_dry_run = false)
    check written.written.len == 0 and written.code == 0  # nothing written


  test "rule run skips writes no fix and prints no line, and rule it takes alone fixes alone":
    # Domain: each rule `DIRTY` breaks, skipped alone and taken alone.
    # Text fix writes is checked again by every rule, so fix of rule skipped is still due there.
    # Signature wrapping lays out signature with commas between parameters.
    #   So it settles separators in passing.
    let broken = [
      Rule.StrictFuncs, Rule.SpacingExpression, Rule.CommentTrailing, Rule.LinesBlankDefinition,
      Rule.SeparatorsParameter,
    ]
    for rule in broken:
      let
        skipped = outcome([("a.nim", DIRTY)], [], is_dry_run = false, rules = RULES_EVERY - {rule})
        alone = outcome([("a.nim", DIRTY)], [], is_dry_run = false, rules = {rule})
        due = outcome(skipped.written, [], is_dry_run = true).lines.anyIt(it.isNaming(rule))
      check not skipped.lines.anyIt(it.isNaming(rule))
      for other in broken:
        if other != rule: check skipped.lines.anyIt(it.isNaming(other))  # every other rule fixes
      check due == (rule != Rule.SeparatorsParameter)  # still due, but where wrapping settles it
      check alone.lines[0 ..< ^1].allIt(it.isNaming(rule)) and alone.lines.len > 1
      let left = outcome(alone.written, [], is_dry_run = true).lines
      for other in broken:
        check left.anyIt(it.isNaming(other)) == (other != rule)  # each other rule still due
    let fenced = "let A = 1  ## Set.\n#!fix off\nlet B = 1+2  ## Add.\n#!fix on\n"
    check outcome(
      [("a.nims", fenced)], [], is_dry_run = true, rules = RULES_EVERY - {Rule.SpacingExpression}
    ).lines[0].endsWith(
      "inside them definition-blank-lines breaks once at line 3\"",
    )  # fence counts rules run takes alone
    check outcome(
      [("a.nims", fenced)], [], is_dry_run = true, rules = RULES_EVERY - {Rule.FenceHeld}
    ).lines == @["0 findings."]


  test "fact of rule run skips writes nothing and prints nothing, as pass that asks none":
    # Domain: answer of conversion, use of private symbol, pure routine and planned rename.
    #   Each is handed in for source that breaks its rule alone, under every rule and with each
    #       skipped.
    const pragma = "{.experimental: \"strictFuncs\".}\n\n"
    var
      answer = Answer(path: "a.nim")
      uses = Uses()
    answer.symbols[(3, 30)] = Symbol(kind: "skType")
    answer.symbols[(3, 28)] = Symbol(kind: "skParam")
    uses.privates[(3, 6)] = UsePrivate(siblings: @["b.nim"])
    let
      converting = pragma & "func twice(x: int): float = x.float * 2\n  ## Scale.\n"
      marking = pragma & "const LIMIT = 3  ## Limit.\n"
      purifying = pragma & "proc twice*(x: int): int = x * 2\n  ## Scale.\n"
      renaming = pragma & "func twice(Count: int): int = Count * 2\n  ## Scale.\n"
      rename = Rename(
        path: "a.nim", line: 3, column: 11, name: "Count", renamed: "count", rule: Rule.CaseName
      )
      planned = Plan(
        rename: rename,
        edits: {"a.nim": @[Edit(first: 44, after: 49, text: "count"),
                           Edit(first: 63, after: 68, text: "count")]}.toTable,
        lines: @[("a.nim", 3), ("a.nim", 3)],
      )
      skipped = {Rule.Conversion, Rule.UsedMarker, Rule.PureFunc, Rule.CaseName}
    for rules in [RULES_EVERY, RULES_EVERY - skipped]:
      for (rule, outcome) in [
        (
          Rule.Conversion,
          outcome(
            [("a.nim", converting)], [], false, answers = {"a.nim": answer}.toTable, rules = rules
          ),
        ),
        (
          Rule.UsedMarker,
          outcome([("a.nim", marking)], [], false, uses = {"a.nim": uses}.toTable, rules = rules),
        ),
        (
          Rule.PureFunc,
          outcome(
            [("a.nim", purifying)],
            [],
            false,
            pures = {"a.nim": Pures(sites: @[(3, 0)])}.toTable,
            rules = rules,
          ),
        ),
        (
          Rule.CaseName,
          outcome([("a.nim", renaming)], [], false, plans = [planned], rules = rules),
        ),
      ]:
        check outcome.lines.anyIt(it.isNaming(rule)) == (rule in rules)
        check (outcome.written.len == 1) == (rule in rules)  # source breaks no other rule


  test "path reads whole from directory it is named from, `.` and `..` resolved":
    check toAbsolute("suites.nim", "/p/tests") == "/p/tests/suites.nim"
    check toAbsolute("tests/suites.nim", "/p") == "/p/tests/suites.nim"
    check toAbsolute("../tests/./a.nim", "/p/src") == "/p/tests/a.nim"
    check toAbsolute("/q/a.nim", "/p") == "/q/a.nim"  # absolute path stays


  test "same file reports alike however path names it: test file, stub and umbrella":
    for (source, rule, inside, outside) in [
      (SUITES, "test-blank-lines", ("suites.nim", "/p/tests"), ("tests/suites.nim", "/p")),
      (STUB, "stub-keys", ("test_p.nim", "/p/tests"), ("p/tests/test_p.nim", "/")),
      (UMBRELLA, "profiler-import", ("p.nim", "/p/src"), ("../src/p.nim", "/p/tests")),
    ]:
      let lines = shown(inside[0], inside[1], source, "/p/p.nimble")
      check lines.anyIt(rule in it)  # rule reads path whole, from inside its directory too
      check lines == shown(outside[0], outside[1], source, "/p/p.nimble")


  test "nimble file nearest each file, read from disk, decides its tests, stubs and umbrella":
    # Case held (#886):
    #   Command line read umbrella as `<folder>/src/<folder>.nim` of path.
    #     So package at root of clone whose folder bears other name had none.
    #   It read directory `tests` anywhere in path, so stub needed no package.
    # Domain:
    #   Package at root of clone, and package nested inside it.
    #   Directory of two nimble files, and tree with none above.
    let
      root = createTempDir("knoller_", "_clone")  # folder named apart from package
      bare = createTempDir("knoller_", "_bare")
    defer:
      removeDir(root)
      removeDir(bare)
    root.writeTree([
      ("foo.nimble", "version = \"0.1.0\"\n"),
      ("src/foo.nim", UMBRELLA),
      ("inner/inner.nimble", "version = \"0.1.0\"\n"),
      ("inner/tests/test_a.nim", STUB),
      ("pair/a.nimble", "version = \"0.1.0\"\n"),
      ("pair/b.nimble", "version = \"0.1.0\"\n"),
      ("pair/tests/test_a.nim", STUB),
    ])
    bare.writeTree([("tests/test_a.nim", STUB)])
    let
      paths = ["src/foo.nim", "inner/tests/test_a.nim", "pair/tests/test_a.nim"]
      nimbles = paths.nimblesNearest(root)
    check nimbles == {
      "src/foo.nim": slashed(root / "foo.nimble"),
      "inner/tests/test_a.nim": slashed(root / "inner" / "inner.nimble"),
    }.toTable  # directory of two nimble files names no package, as nimble refuses it
    let lines = outcome(
      paths.mapIt((it, readFile(root / it))), [], is_dry_run = true, root, nimbles = nimbles
    ).lines
    check "src/foo.nim: profiler-import to fix" in lines  # umbrella of package at root of clone
    check "inner/tests/test_a.nim:3: stub-keys to fix" in lines  # stub of nearest package
    check not lines.anyIt(it.startsWith("pair/") and "stub-keys" in it)  # no package, no stub
    let
      alone = ["tests/test_a.nim"]
      outside = outcome(
        [(alone[0], STUB)], [], is_dry_run = true, bare, nimbles = alone.nimblesNearest(bare)
      )
    check alone.nimblesNearest(bare).len == 0  # no nimble file above
    check not outside.lines.anyIt("stub-keys" in it)  # so no stub rule


  test "command line built from this source reads nimble file above each file it is run on":
    # `main` reads nimble file nearest each file from disk and hands it to `outcome`.
    #   So run built from this source drives that wiring (Article IX.6).
    # Domain:
    #   Package `foo` at root of clone named `clone`.
    #   Umbrella that its nimble file names.
    #   Drive code none names.
    let
      root = createTempDir("knoller_", "_built")
      clone = root / "clone"  # folder named apart from package
      binary = root / "knoller".addFileExt(ExeExt)
      source = currentSourcePath().parentDir.parentDir.parentDir / "src" / "knoller.nim"
      head = "## Run.\n\n{.experimental: \"strictFuncs\".}\n\nimport std/os\n\n"
    defer: removeDir(root)
    clone.writeTree([
      ("foo.nimble", "version = \"0.1.0\"\nsrcDir = \"src\"\n"),
      ("src/foo.nim", head & "export os\n"),  # umbrella lacking profiler import
      ("tools/build.nim", head & "sleep(10)\n"),
    ])
    clone.trackTree
    let build = @[NIM, "c", "--hints:off", "--nimcache:" & root / "cache", "-o:" & binary, source]
    check execCmdEx(build.mapIt(it.quoteShell).join(" ")).exitCode == 0  # one command rebuilds
    let
      run = @[binary, "--dry-run", "--nim:" & NIM, "src", "tools"]
      (output, code) = execCmdEx(run.mapIt(it.quoteShell).join(" "), workingDir = clone)
    check output.splitLines.filterIt(it.len > 0) == @[
      "src/foo.nim: profiler-import to fix",  # umbrella of `foo.nimble`, whatever folder holds it
      "1 finding in 1 file: 1 auto.",
    ]  # and no fixed wait under `tools`, since no caller names drive code
    check code == 1  # change due under `--dry-run`


  test "command line built from this source asks compiler for expensive rule under `--full` alone":
    # Ruling 7253963358 of #1017: plain run takes fast rules alone.
    #   So `main` runs no pass of rule run skips.
    #   Run built from this source drives that wiring (Article IX.6).
    # Domain:
    #   Each expensive rule, as PGA library breaks it:
    #     Private symbol sibling reaches.
    #     `proc` compiler proves pure.
    #     Glued `anti` words of package decide.
    #   Id naming no rule.
    let
      root = createTempDir("knoller_", "_classes")
      binary = root / "knoller".addFileExt(ExeExt)
      source = currentSourcePath().parentDir.parentDir.parentDir / "src" / "knoller.nim"
      expensive = [Rule.UsedMarker, Rule.PureFunc, Rule.CutName]
    defer: removeDir(root)
    root.writeTree(PACKAGE_EXPENSIVE)
    root.trackTree
    let build = @[NIM, "c", "--hints:off", "--nimcache:" & root / "cache", "-o:" & binary, source]
    check execCmdEx(build.mapIt(it.quoteShell).join(" ")).exitCode == 0  # one command rebuilds

    proc ran(options: openArray[string]): tuple[lines: seq[string], code: int] =
      ## Run built command line on project `p` with options, and read its lines and exit code.
      let
        run = @[binary, "--dry-run", "--nim:" & NIM] & @options & @["p"]
        (output, code) = execCmdEx(run.mapIt(it.quoteShell).join(" "), workingDir = root)
      (output.splitLines.filterIt(it.len > 0), code)

    # Run with no option, under `--full`, by each option naming rules, and with id naming none.
    let
      standard = ran([])
      full = ran(["--full"])
    for rule in expensive:
      check not standard.lines.anyIt(it.isNaming(rule))  # pass of rule never runs
      check full.lines.anyIt(it.isNaming(rule))
    check standard.lines == @["0 findings."] and standard.code == 0
    check ran(["--rules:func-pure"]).lines ==
        @["p/a.nim:8: func-pure to fix", "1 finding in 1 file: 1 auto."]
    check ran(["--full", "--skip:name-cut"]).lines.filterIt(it.isNaming(Rule.CutName)).len == 0
    let unknown = ran(["--rules:func-pure,nope"])
    check unknown.code == 2  # usage error
    check unknown.lines[0] == "Rule id names no rule of knoller; got `nope`."
    let both = ran(["--rules:func-pure,tab", "--skip:tab"])
    check both.code == 2  # usage error
    check both.lines[0] == "Run both names and skips rule; got `tab`."

    # Refused run says why above usage, and exits 2.
    const
      breach = "## Do.\n\n{.experimental: \"strictFuncs\".}\n\n" &
          "func f*(myValue: int): int = myValue\n  ## Do.\n"
      nimble_locked = "version = \"0.1.0\"\nconst myName = 1\n"
    root.writeTree([
      ("p/x.txt", "x\n"),
      ("q/atlas.lock", "{\"nimbleFile\": {\"filename\": \"q.nimble\", \"content\": []}}\n"),
      ("q/b.nim", breach),
      ("q/q.nimble", nimble_locked),
    ])
    check execCmd("git -C " & root.quoteShell & " add -A q") == 0
    for (arguments, wanted) in {
      "--nim p": "Option takes path of compiler after `:`; got `` for `--nim`.",
      "--dry-run p/p.txt": "Path names no file or directory; got `p/p.txt`.",
      "--dry-run p/x.txt": "No path names Nim file; got `p/x.txt`.",
      "q/q.nimble": "Lock holds each file that paths name, so run reads none; got `q/q.nimble`.",
    }:
      let (output, code) = execCmdEx(
        (@[binary] & arguments.splitWhitespace).mapIt(it.quoteShell).join(" "), workingDir = root
      )
      check output.splitLines[0] == wanted
      check output.splitLines[1].startsWith("Usage: knoller")
      check code == 2

    # Help is no error, so it goes to stdout alone.
    let help = execCmdEx(binary.quoteShell & " --help", options = {})
    check help.output.splitLines == USAGE.splitLines and help.exitCode == 0

    # File named in two forms takes each edit of rename once, and locked nimble file takes none.
    #   Read twice, module took each edit twice, which wrote `my_valuee`.
    let
      run = @[binary, "--rules:name-case", "--nim:" & NIM, "q", "./q/b.nim"]
      (output, code) = execCmdEx(run.mapIt(it.quoteShell).join(" "), workingDir = root)
    check output.splitLines.filterIt(it.len > 0) == @[
      "q/b.nim:5: name-case fixed", "q/b.nim:5: name-case fixed", "2 findings in 1 file: 2 fixed.",
    ]
    check code == 0
    check readFile(root / "q" / "b.nim") == breach.replace("myValue", "my_value")
    check readFile(root / "q" / "q.nimble") == nimble_locked

    # File index holds and work tree lacks stops neither run nor pass asking compiler.
    root.writeTree([("p/gone.nim", "let gone* = 1  ## Set.\n")])
    check execCmd("git -C " & root.quoteShell & " add -A p") == 0
    removeFile(root / "p" / "gone.nim")
    check ran(["--full"]) == full


  test "run of fast rules calls no compiler where no fast rule asks, and full run calls it":
    # Ruling 7253963358 of #1017: plain run takes fast rules alone, so run is fast.
    # Cost is count of calls, never span of time (Article VII.10).
    #   Stub compiler and stub `nimsuggest` that `--nim` names log each call.
    # Domain: package breaking each expensive rule alone, under each option.
    #   Package asks no fast rule of compiler.
    # `part` drops each fact of rule run skips, so output alone would pass pass that ran.
    when defined(windows):
      # Gap: stub toolchain is `sh` script, which Windows runs nowhere, so count is read on POSIX
      #     alone.
      skip()
    else:
      let
        root = createTempDir("knoller_", "_calls")
        binary = root / "knoller"
        source = currentSourcePath().parentDir.parentDir.parentDir / "src" / "knoller.nim"
        log = root / "calls.log"
      defer: removeDir(root)
      root.writeTree(PACKAGE_EXPENSIVE)
      createDir(root / "stub")
      for tool in ["nim", "nimsuggest"]:
        let stub = "#!/bin/sh\necho \"" & tool & " $*\" >> " & log.quoteShell & "\nexit 1\n"
        writeFile(root / "stub" / tool, stub)
        inclFilePermissions(root / "stub" / tool, {fpUserExec})
      root.trackTree("p")
      let build = @[NIM, "c", "--hints:off", "--nimcache:" & root / "cache", "-o:" & binary, source]
      check execCmdEx(build.mapIt(it.quoteShell).join(" ")).exitCode == 0  # one command rebuilds

      proc calls(options: openArray[string]): seq[string] =
        ## Run built command line on project `p` with stub toolchain, and read each call it logs.
        removeFile(log)
        let run = @[binary, "--dry-run", "--nim:" & root / "stub" / "nim"] & @options & @["p"]
        discard execCmdEx(run.mapIt(it.quoteShell).join(" "), workingDir = root)
        if fileExists(log): readFile(log).splitLines.filterIt(it.len > 0) else: @[]

      # Count calls of each run: none for fast rules, some for each expensive rule it takes.
      check calls([]).len == 0  # no pass of expensive rule runs
      check calls(["--skip:missing-doc"]).len == 0
      check calls(["--full"]).len > 0
      for rule in [Rule.UsedMarker, Rule.PureFunc, Rule.CutName]:
        check calls(["--rules:" & rule.id]).len > 0  # each pass calls once named
      check calls(["--full", "--skip:marker-used,func-pure,name-cut"]).len == 0


  test "run whose file system refuses writes none, says so, and exits 2":
    # Case held (2026-12-31): fix of file of 4,092 bytes took 4,594, on disk with no block free.
    #   Run kept first 4,096, said `422 findings in 1 file: 422 fixed.`, and exited 0.
    # Limit on size of file stands in for full disk, since system refuses bytes past either.
    # Run built from this source drives that wiring (Article IX.6).
    when defined(windows): skip()  # Gap: shell of Windows holds no limit on size of file.
    else:
      let
        root = createTempDir("knoller_", "_refused")
        binary = root / "knoller"
        source = currentSourcePath().parentDir.parentDir.parentDir / "src" / "knoller.nim"
        head = "## Run.\n\n{.experimental: \"strictFuncs\".}\n"
        breach = "\n\nfunc add(a:int,b:int):int =\n  ## Add.\n  a+b\n"
        small = head & breach
        grown = head & breach.repeat(82)  # Under 4,096 bytes, and past them once each space stands.
      defer: removeDir(root)
      root.writeTree([("a.nim", small), ("b.nim", grown)])
      let build = @[NIM, "c", "--hints:off", "--nimcache:" & root / "cache", "-o:" & binary, source]
      check execCmdEx(build.mapIt(it.quoteShell).join(" ")).exitCode == 0  # one command rebuilds

      # Shell counts limit in blocks of 512 bytes, and signal of that limit would end run.
      let
        run = "./knoller --form:line --nim:" & NIM.quoteShell & " a.nim b.nim"
        limited = "trap '' XFSZ; ulimit -f 8; exec " & run
        (refusal, code) = execCmdEx("sh -c " & limited.quoteShell, workingDir = root)
      check refusal.startsWith("System refuses file, so run writes none (")
      check refusal.endsWith("; got `b.nim`.\n")
      check code == 2
      check grown.len < 4096
      check readFile(root / "a.nim") == small and readFile(root / "b.nim") == grown
      let (output, _) = execCmdEx(run, workingDir = root)
      check output.splitLines[^2].endsWith(" fixed.")
      check readFile(root / "b.nim").len > 4096


  test "rename of rule run skips is never planned, so it asks semantic pass nothing":
    # Domain: glued `anti` that words of package decide, under each set of rules that skips cut.
    #   Rename planned, refused or not, would stand as plan.
    let
      source = "func basis*(): int = 2\n\nconst ANTISCALAR* = 2\nfunc scalar*(): int = 1\n"
      files = [("a.nim", source)]
    var
      toolchains = initToolchains()
      listings = Listings()
    for rules in [RULES_EVERY - {Rule.CutName}, {Rule.Abbreviation}]:
      check files.planRenames([], "", "/", toolchains, listings, rules = rules).len == 0


  test "directory names Nim files git lists under it, sorted; one naming none says why":
    check listing("src", "b.nim\0a.md\0a.nim\0", 0) == (@["src/a.nim", "src/b.nim"], "")
    let outside = listing("/q", "fatal: not a git repository\n", 128)
    check outside.files.len == 0
    check outside.refusal.startsWith("Directory lies outside git work tree")
    check outside.refusal.endsWith("got `/q`.")
    let bare = listing("docs", "a.md\0", 0)
    check bare.files.len == 0
    check bare.refusal.startsWith("Directory holds no Nim file that git lists")


  test "directory lists Nim files git writes on stdout alone, whatever it writes on stderr":
    # Case held (`command.nim`, #557): `listed` ran git through `execCmdEx`, which joins stderr to
    #     stdout.
    #   So text git wrote on stderr, as warning, stuck to first path.
    # Trace of git stands in for warning, since both reach stderr alone.
    # Domain is any text on stderr, with exit code still deciding refusal.
    let
      root = createTempDir("knoller_", "_listed")
      outside = createTempDir("knoller_", "_outside")
    defer:
      removeDir(root)
      removeDir(outside)
    root.writeTree([("b.nim", "x\n"), ("a.nim", "x\n"), ("c.md", "x\n")])
    root.trackTree
    putEnv("GIT_TRACE", "1")
    defer: delEnv("GIT_TRACE")
    check root.listed == (@[slashed(root / "a.nim"), slashed(root / "b.nim")], "")  # no trace
    check outside.listed.refusal.startsWith("Directory lies outside git work tree")


  test "directory reads no Nim file git ignores or does not track yet":
    # Case held: record (`PROVENANCE.md`, Git) says listing leaves out:
    #   Checkout of dependency `.gitignore` names.
    #   File not added yet.
    # Domain: each kind of Nim file on disk that index lacks, beside one it holds.
    let root = createTempDir("knoller_", "_ignored")
    defer: removeDir(root)
    root.writeTree([
      (".gitignore", "dependencies/\n"),
      ("a.nim", "x\n"),
      ("dependencies/d/d.nim", "x\n"),
    ])
    root.trackTree
    root.writeTree([("u.nim", "x\n")])  # untracked: written after add
    check root.listed == (@[slashed(root / "a.nim")], "")


  test "directory reads no Nim file index holds and work tree lacks":
    # Case as found (review of knoller on #1549, 2026-12-24): `git add a.nim b.nim`, then
    #     `rm a.nim`, then `knoller --check .`.
    #   Run raised `IOError` (cannot open: `./a.nim`) and exited 1, as though findings stood.
    # Domain: files deleted, beside one kept; link whose target is deleted; directory whose every
    #     Nim file is deleted.
    let root = createTempDir("knoller_", "_deleted")
    defer: removeDir(root)
    root.writeTree([("a.nim", "x\n"), ("b.nim", "x\n"), ("c.nim", "x\n"), ("d/e.nim", "x\n")])
    when not defined(windows): createSymlink(root / "a.nim", root / "link.nim")  # asks right there
    root.trackTree
    removeFile(root / "a.nim")
    removeFile(root / "c.nim")
    check root.listed == (@[slashed(root / "b.nim"), slashed(root / "d/e.nim")], "")
    removeFile(root / "d" / "e.nim")  # deleted in subdirectory too
    check root.listed == (@[slashed(root / "b.nim")], "")
    removeFile(root / "b.nim")
    check root.listed.files.len == 0
    check root.listed.refusal.startsWith("Directory holds no Nim file that git lists")


  test "checkout git converts to CRLF reads as LF, and fix writes CRLF back":
    # Git for Windows checks out CRLF by default (`core.autocrlf=true`).
    #   So every line of every file read as trailing whitespace there, and fix rewrote its line
    #       endings.
    # Domain: each setting and attribute that decides whether commit turns CRLF back into LF.
    let records = [
      ("i/lf    w/crlf  attr/                 \ta.nim", "true\n", true),
      ("i/lf    w/crlf  attr/                 \ta.nim", "input", true),
      ("i/lf    w/crlf  attr/                 \ta.nim", "", false),  # commit keeps CRLF
      ("i/lf    w/crlf  attr/text=auto        \ta.nim", "", true),
      ("i/lf    w/crlf  attr/text eol=crlf    \ta.nim", "false", true),
      ("i/lf    w/crlf  attr/-text            \ta.nim", "true", false),  # binary
      ("i/crlf  w/crlf  attr/                 \ta.nim", "true", false),  # CRLF committed
      ("i/      w/crlf  attr/                 \ta.nim", "true", true),  # not added yet
      ("i/lf    w/mixed attr/                 \ta.nim", "true", true),
      ("i/lf    w/lf    attr/                 \ta.nim", "true", false),
    ]
    for (record, autocrlf, is_converted) in records:
      check record.isConverted(autocrlf) == is_converted
    check "a\r\nb\r\n".judged(true) == "a\nb\n" and "a\r\nb\r\n".judged(false) == "a\r\nb\r\n"
    check "a\nb\n".restored("", true) == "a\r\nb\r\n"
    check "a\nb\n".restored("", false) == "a\nb\n"

    # Real checkout: git converts file committed with LF, and keeps file committed with CRLF.
    let
      root = createTempDir("knoller_", "_eol")
      outside = createTempDir("knoller_", "_outside")
      git = "git -c user.name=T -c user.email=t@example.invalid -c commit.gpgsign=false -C " &
        root.quoteShell & " "
    defer:
      removeDir(root)
      removeDir(outside)
    root.writeTree([("a.nim", "let a = 1\n"), ("b.nim", "let b = 2\r\n")])
    outside.writeTree([("c.nim", "let c = 3\r\n")])
    check execCmd(git & "init -q") == 0
    check execCmd(git & "config core.autocrlf false") == 0
    check execCmd(git & "add -A") == 0
    check execCmd(git & "commit -q -m init") == 0
    check execCmd(git & "config core.autocrlf true") == 0
    removeFile(root / "a.nim")
    removeFile(root / "b.nim")
    check execCmd(git & "checkout -- .") == 0
    check readFile(root / "a.nim") == "let a = 1\r\n"  # checkout wrote CRLF
    let converted = converted([root / "a.nim", root / "b.nim", outside / "c.nim"])
    check root / "a.nim" in converted
    check root / "b.nim" notin converted  # commit keeps its CRLF, so finding stays
    check outside / "c.nim" notin converted  # git knows nothing of it


  test "byte order mark stays first in file, and no rule reads it":
    # Case held: `tests/stdlib/tbase64.nim` of Nim 2.4.4.
    #   Fix wrote pragma before mark, so Nim read mark as letter of `discard` after it.
    # Domain: mark at start alone, beside each line end checkout writes.
    const mark = "\xEF\xBB\xBF"
    for (given, is_converted) in [("discard 1\n", false), ("discard 1\r\n", true)]:
      let text = (mark & given).judged(is_converted)
      check text == "discard 1\n"
      check text.restored(mark & given, is_converted) == mark & given
      check given.judged(is_converted).restored(given, is_converted) == given
    let inside = "let a = \"" & mark & "\"\n"
    check inside.judged(false) == inside


  test "locked nimble file and file of no dialect are passed over":
    let outcome = outcome(
      [("p/p.nimble", "version = \"0.1.0\" \n"), ("README.md", "x \n")],
      ["p/p.nimble"],
      is_dry_run = false,
    )
    check outcome.written.len == 0 and outcome.lines == @["0 findings."] and outcome.code == 0


  test "README lists every rule id output cites, in order of `Rule` that note of fence takes":
    let rows = readFile(README).splitLines.filterIt(it.startsWith("| `"))
    check rows.mapIt(it.split('`')[1]) == Rule.mapIt(it.id)


  test "conversion semantic pass settles is fixed first, and pass that resolves none warns":
    const source =
      "{.experimental: \"strictFuncs\".}\n\nfunc twice(x: int): float = x.float * 2\n  ## Scale.\n"
    var answer = Answer(path: "a.nim")
    answer.symbols[(3, 30)] = Symbol(kind: "skType")
    answer.symbols[(3, 28)] = Symbol(kind: "skParam")
    let
      answers = {"a.nim": answer}.toTable
      fixed = outcome([("a.nim", source)], [], is_dry_run = false, answers = answers)
      due = outcome([("a.nim", source)], [], is_dry_run = true, answers = answers)
    check fixed.written == @[("a.nim", source.replace("x.float", "float(x)"))]
    check fixed.lines == @["a.nim:3: type-conversion fixed", "1 finding in 1 file: 1 fixed."]
    check due.written.len == 0 and due.code == 1
    check due.lines == @["a.nim:3: type-conversion to fix", "1 finding in 1 file: 1 auto."]
    let unread = outcome(
      [("a.nim", source)],
      [],
      is_dry_run = true,
      answers = {"a.nim": Answer(path: "a.nim", reason: "no compiler serves pin 0.0.1")}.toTable,
    )
    check unread.lines == @[
      "a.nim: type-conversion note: actual=\"no compiler serves pin 0.0.1\" " &
        "message=\"semantic pass resolved no name, so each type conversion stays as written\"",
      "1 finding in 1 file: 1 note.",
    ]
    check unread.code == 0  # note changes no exit code


  test "pass of markers or of pure routines that resolves none warns, and changes no exit code":
    # Case of review of record of rules 7 and 11: each warning of `part` stood with no test.
    const source =
      "{.experimental: \"strictFuncs\".}\n\nfunc twice(x: int): int = x * 2\n  ## Scale.\n"
    let failed = outcome(
      [("a.nim", source)],
      [],
      is_dry_run = true,
      uses = {"a.nim": Uses(reason: "no nimsuggest serves pin")}.toTable,
      pures = {"a.nim": Pures(reason: "source checks clean in no configuration")}.toTable,
    )
    check "a.nim: marker-used note: actual=\"no nimsuggest serves pin\" message=\"semantic " &
      "pass resolved no use, so each private symbol and `{.all.}` stays as written\"" in
      failed.lines
    check "a.nim: func-pure note: actual=\"source checks clean in no configuration\" " &
      "message=\"compiler proved no routine pure, so each `proc` stays as written\"" in
      failed.lines
    check failed.code == 0


  test "file holding conversion candidate is resolved in its project, and none other is asked":
    let root = createTempDir("knoller_", "_answers")
    defer: removeDir(root)
    root.writeTree([
      ("p/p.nimble", "version = \"0.1.0\"\nsrcDir = \"src\"\n"),
      ("p/src/a.nim", "let\n  x = 3\n  y = x.float\n"),
      ("p/src/b.nim", "let z = 1\n"),
    ])
    root.trackTree
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      files = [("p/src/a.nim", readFile(root / "p/src/a.nim")),
               ("p/src/b.nim", readFile(root / "p/src/b.nim"))]
      answers = files.resolveConversions(NIM, root, toolchains, listings)
    check answers.len == 1  # `b.nim` holds no candidate
    check answers["p/src/a.nim"].reason.len == 0
    check answers["p/src/a.nim"].symbols[(3, 8)].kind == "skType"
    let outcome = outcome(files, [], is_dry_run = true, directory = root, answers = answers)
    check "p/src/a.nim:3: type-conversion to fix" in outcome.lines


  test "private symbol and `{.all.}` resolve in project of file, and run fixes each it reports":
    # Domain:
    #   Symbol sibling reaches and own module never uses.
    #   `{.all.}` reaching nothing.
    #   `{.all.}` reaching symbol template declares, which pass cannot read, so compile keeps it.
    let root = createTempDir("knoller_", "_markers")
    defer: removeDir(root)
    const pragma = "{.experimental: \"strictFuncs\".}\n\n"
    root.writeTree([
      ("p/p.nimble", "version = \"0.1.0\"\n"),
      ("p/a.nim", pragma & "func helper(x: int): int = x + 1\n\nfunc other*(x: int): int = x\n" &
        "\ntemplate declare() =\n  func hidden(x: int): int = x\n\ndeclare()\n"),
      ("p/b.nim", pragma & "import ./a {.all.}\n\necho helper(1)\n"),
      ("p/c.nim", pragma & "import ./a {.all.}\n\necho other(1)\n"),
      ("p/d.nim", pragma & "import ./a {.all.}\n\necho hidden(1)\n"),
    ])
    root.trackTree
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      files = ["p/a.nim", "p/b.nim", "p/c.nim", "p/d.nim"].mapIt((it, readFile(root / it)))
      uses = files.resolveMarkers(NIM, root, toolchains, listings)
      checked = outcome(files, [], is_dry_run = true, directory = root, uses = uses)
      fixed = outcome(files, [], is_dry_run = false, directory = root, uses = uses)
    check "p/a.nim:3: marker-used to fix" in checked.lines
    check "p/c.nim:3: marker-used to fix" in checked.lines
    check checked.lines.filterIt("marker-used" in it).len == 2  # `b.nim` and `d.nim` reach
    var texts = initTable[string, string]()
    for (path, text) in fixed.written: texts[path] = text
    check "func helper(x: int): int {.used.} = x + 1  # Used in `b.nim`." in texts["p/a.nim"]
    check texts["p/c.nim"].contains("import ./a\n")


  test "private symbol its own module uses inside interpolated string takes no marker (Q2)":
    # Case (ruling of rule 7): `BANDS` of `design/rig.nim:77` of `dance_ontology`.
    #   `design/floors.nim` reaches it, and `rig.nim` uses it inside `&"…{BANDS[…]}…"` alone.
    #   Pass lists no use there, as strformat parses braces from text.
    #   Compiler counts it, so it hints none.
    let root = createTempDir("knoller_", "_interpolated")
    defer: removeDir(root)
    const pragma = "{.experimental: \"strictFuncs\".}\n\n"
    root.writeTree([
      ("p/p.nimble", "version = \"0.1.0\"\n"),
      ("p/rig.nim", pragma & "import std/strformat\n\nconst BANDS = [\"low\", \"high\"]\n\n" &
        "func label*(k: int): string = &\"band {BANDS[k]}\"\n\nconst LONE = 3\n"),
      ("p/floors.nim", pragma & "from ./rig {.all.} import BANDS, LONE\n\necho BANDS[0], LONE\n"),
    ])
    root.trackTree
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      files = ["p/rig.nim", "p/floors.nim"].mapIt((it, readFile(root / it)))
      uses = files.resolveMarkers(NIM, root, toolchains, listings)
      lines = outcome(files, [], is_dry_run = true, directory = root, uses = uses).lines
    check lines.filterIt("marker-used" in it) == @["p/rig.nim:9: marker-used to fix"]  # `LONE`


  test "`proc` compiler proves resolves in project of file, and run fixes it, included or not":
    let root = createTempDir("knoller_", "_pures")
    defer: removeDir(root)
    const pragma = "{.experimental: \"strictFuncs\".}\n\n"
    root.writeTree([
      ("p/p.nimble", "version = \"0.1.0\"\n"),
      ("p/a.nim", pragma & "proc twice*(x: int): int = x * 2\n\nproc shout*(x: int) = echo x\n"),
      ("p/tests/test_b.nim", pragma & "type Cell = object\n  x: int\n\ninclude \"suites.nim\"\n"),
      ("p/tests/suites.nim", "proc read(c: Cell): int = c.x\n\necho read(Cell(x: 1))\n"),
      ("p/c.nim", pragma & "import std/json\n\nfunc size*(n: JsonNode): int = n.len\n"),
    ])
    root.trackTree
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      files = ["p/a.nim", "p/tests/suites.nim", "p/c.nim"].mapIt((it, readFile(root / it)))
      pures = files.resolvePures(NIM, root, toolchains, listings)
      checked = outcome(files, [], is_dry_run = true, directory = root, pures = pures)
    check pures["p/a.nim"].sites == @[(3, 0)]  # `shout` names output, so stays
    check pures["p/tests/suites.nim"].sites == @[(1, 0)]  # `Cell` stands in its includer
    check "p/a.nim:3: func-pure to fix" in checked.lines
    check "p/tests/suites.nim:1: func-pure to fix" in checked.lines
    check pures["p/c.nim"].pointing == @[(5, 0)]  # no `proc` stands there, and `func` points
    check "p/c.nim:5: func-pure to fix" in checked.lines
    let fixed = outcome(files, [], is_dry_run = false, directory = root, pures = pures)
    check fixed.written.anyIt(it[0] == "p/a.nim" and "func twice*(x: int): int = x * 2" in it[1])


  test "command line passes no define, so file under `tests` compiles as any other does":
    # Case held (#886): semantic pass compiled each file under directory `tests` with `-d:testing`.
    #   `-d:testing` is define stubs of this repository pass.
    #   So command line read stubs of any repository as this one's.
    # Domain: name declared under define alone, under `tests` and outside it.
    let
      root = createTempDir("knoller_", "_defines")
      source = "when defined(testing):\n  let x = 3\nlet y = x.float\n"
      files = [("p/tests/a.nim", source), ("p/src/a.nim", source)]
    defer: removeDir(root)
    root.writeTree(@[("p/p.nimble", "version = \"0.1.0\"\n")] & @files)
    root.trackTree
    var
      toolchains = initToolchains()
      listings = Listings()
    let answers = files.resolveConversions(NIM, root, toolchains, listings)
    for (path, _) in files:
      check "undeclared" in answers[path].reason  # `x` stands under define none passes


  test "each pass reads listing of project that run read first, so git lists each project once":
    # Case (#1128): passes of `knoller --check --full pga.nim pga tests` started 26 calls of git on
    #     PGA library at `7ef9f4db`.
    #   They did so since each pass listed each project again.
    # Domain: each pass that lists, in order of `main`, over two projects whose file asks each.
    #   Compiler named stands nowhere, so passes list, and start no compiler.
    let
      root = createTempDir("knoller_", "_listings")
      traces = createTempDir("knoller_", "_traces")
      source = "func scaled*(buf: int): float = buf.float * 2\n  ## Scale.\n"
      files = [("p/a.nim", source), ("q/a.nim", source)]
      nim = root / "absent" / "nim"
    defer:
      removeDir(root)
      removeDir(traces)
    root.writeTree(@[("p/p.nimble", "version = \"0.1.0\"\n")] & @files &
        @[("q/q.nimble", "version = \"0.1.0\"\n")])
    root.trackTree
    putEnv("GIT_TRACE", traces / "trace.log")
    defer: delEnv("GIT_TRACE")
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      answers = files.resolveConversions(nim, root, toolchains, listings)
      uses = files.resolveMarkers(nim, root, toolchains, listings)
      pures = files.resolvePures(nim, root, toolchains, listings)
      plans = files.planRenames([], nim, root, toolchains, listings)
      listed = readFile(traces / "trace.log").splitLines.filterIt(" ls-files -z" in it)
    check answers.len == 2 and answers.values.toSeq.allIt("no nimsuggest" in it.reason)
    check uses.len == 2 and pures.len == 0  # no `{.all.}`, and no `proc`
    check plans.len == 2 and plans.allIt(it.refusal == "declaring file does not compile on its pin")
    check listed.len == 2  # one for each project, whatever passes read it


  test "marker pass asks each call once, where two projects ask it alike":
    # Case (#1128): on PGA library at `7ef9f4db`, root project and `pga/` each asked:
    #   Hints of `pga/algebra.nim` and `pga/cayleys.nim`, byte for byte.
    #   `nimsuggest` of `pga/operators.nim` and `pga/cayleys.nim` each in its own folder, which
    #       answered alike.
    # Case of critic of #1128: `config.nims` in folder above both shared run, though script reads
    #     folder it runs in.
    # Case of critic of its fixes: `nim.cfg` of `p` with relative `--nimblePath` shared run.
    #   It did so though compiler reads that path from folder run starts in.
    # Domain:
    #   No configuration file.
    #   `nim.cfg` and `config.nims` in folder above both, and in folder of entry.
    #   `<entry>.nims`, `<entry>.nim.cfg` and `<entry>.nimcfg` beside entry.
    # Run is shared where no configuration file stands, and else stays its own.
    when defined(windows):
      # Gap: stub compiler is `sh` script, which Windows runs nowhere.
      #   So count of calls is proven on POSIX alone.
      skip()
    else:
      for (configuration, runs) in [
        ("", 1), ("nim.cfg", 2), ("config.nims", 2), ("p/nim.cfg", 2), ("p/config.nims", 2),
        ("p/b.nims", 2), ("p/b.nim.cfg", 2), ("p/b.nimcfg", 2),
      ]:
        let
          root = createTempDir("knoller_", "_alike")
          stubs = createTempDir("knoller_", "_stubs")
        root.writeTree(TREE_MARKERS)
        if configuration.len > 0: root.writeTree([(configuration, "\n")])
        root.trackTree
        var
          toolchains = initToolchains()
          listings = Listings()
        let uses = TREE_MARKERS.resolveMarkers(stubs.writeStubs, root, toolchains, listings)
        check stubs.calls("nimsuggest") == runs  # one where no configuration tells folders apart
        check stubs.calls("nim") == 3  # hints of `p/a.nim` once, and its importer confirmed once
        check uses["p/b.nim"].imports.values.toSeq == @[false]  # stub answers no use
        removeDir(root)
        removeDir(stubs)


  test "marker pass runs calls of every project at once, and hints beside `nimsuggest`":
    # Case (#1128): on PGA library at `7ef9f4db`, pass ran four steps in turn.
    #   Steps were `nimsuggest` then hints of root project, then of `pga/`.
    #   Each step waited on its slowest call, so fourth core waited.
    # Domain:
    #   `nimsuggest` of two projects, whose runs stay their own.
    #   Hints of their module beside `nimsuggest` of each project.
    # Stub names calls that must meet (critic of #1128).
    #   It does so since any two calls meeting passed suite whatever calls pool took at once.
    when defined(windows):
      # Gap: stub compiler is `sh` script, which Windows runs nowhere.
      #   So calls at once are proven on POSIX alone.
      skip()
    else:
      let root = createTempDir("knoller_", "_once")
      defer: removeDir(root)
      root.writeTree(@TREE_MARKERS & @[("p/config.nims", "\n")])
      root.trackTree
      let
        entry = root / "p" / "b.nim"
        projects = ["nimsuggest " & root & " " & entry, "nimsuggest " & root / "p" & " " & entry]
        hints = "nim " & root / "p" & " -"  # text of module through stdin, in its folder
      for meeting in [projects, [hints, projects[0]], [hints, projects[1]]]:
        let stubs = createTempDir("knoller_", "_stubs")
        var
          toolchains = initToolchains()
          listings = Listings()
        discard TREE_MARKERS.resolveMarkers(stubs.writeStubs(meeting), root, toolchains, listings)
        check stubs.calls("nimsuggest") == 2  # `config.nims` of `p` keeps both runs
        check fileExists(stubs / "met") == (countProcessors() > 1)  # pool of one runs in turn
        removeDir(stubs)


  test "rename whose new name stands in declaring file asks no compiler, and reads as pass does":
    # Case (#1128):
    #   Three cut renames of `antiscalar` on PGA library at `7ef9f4db` each asked one `nimsuggest`,
    #       of 0.9 to 2.7 s.
    #   Each was refused since `scalarAnti` stands in its declaring file.
    # Domain:
    #   Declaring file first of its scope to name old name, so text refuses.
    #   File before it naming old name, so pass decides, and asks each file naming it.
    when defined(windows):
      # Gap: stub compiler is `sh` script, which Windows runs nowhere.
      #   So count of calls is proven on POSIX alone.
      skip()
    else:
      const declaring =
          "{.experimental: \"strictFuncs\".}\n\nfunc scaled*(buf: int): int =\n  ## Scale.\n" &
          "  let buffer = 2\n  buf * buffer\n"
      for (before, runs, refusal, is_clash) in [
        ("", 0, "`buffer` already stands in `b.nim`", true),  # as real compiler reads it
        ("let buf* = 1  ## Set.\n", 2, "declaration resolves to no symbol", false),  # stub
      ]:
        let
          root = createTempDir("knoller_", "_clash")
          stubs = createTempDir("knoller_", "_stubs")
        root.writeTree([("p/p.nimble", "version = \"0.1.0\"\n"), ("p/b.nim", declaring)])
        if before.len > 0: root.writeTree([("p/a.nim", before)])
        root.trackTree
        var
          toolchains = initToolchains()
          listings = Listings()
        let plans =
          [("p/b.nim", declaring)].planRenames([], stubs.writeStubs, root, toolchains, listings)
        check stubs.calls("nimsuggest") == runs
        check plans.len == 1 and plans[0].rename.name == "buf"
        check plans[0].refusal == refusal and plans[0].is_clash == is_clash
        removeDir(root)
        removeDir(stubs)


  test "rename whose new name stands in declaring file is refused by text before toolchain is":
    # Case of critic of fixes of #1128 (S1), where no toolchain served pin of declaring file.
    #   Knoller gave reason of toolchain and expected new name.
    #   `koch fix` gave clash.
    #   Ruling D1 of #1128: both refuse by text first.
    #   Domain: folder of two nimble files, whose pin no toolchain is trusted for.
    #     So neither network nor compiler is asked.
    const declaring =
        "{.experimental: \"strictFuncs\".}\n\nfunc scaled*(buf: int): int =\n  ## Scale.\n" &
        "  let buffer = 2\n  buf * buffer\n"
    let root = createTempDir("knoller_", "_pins")
    root.writeTree([
      ("p/p.nimble", "version = \"0.1.0\"\n"),
      ("p/q.nimble", "version = \"0.1.0\"\n"),
      ("p/b.nim", declaring),
    ])
    root.trackTree
    var
      toolchains = initToolchains()
      listings = Listings()
    let plans = [("p/b.nim", declaring)].planRenames([], NIM, root, toolchains, listings)
    check plans.len == 1 and plans[0].rename.name == "buf"
    check plans[0].refusal == "`buffer` already stands in `b.nim`" and plans[0].is_clash
    removeDir(root)


  test "renames that pass decides ask it at once, each run beside each other":
    # Case (#1128): on PGA library at `7ef9f4db`, planner asked each rename in turn, on one core.
    #   I.e. one `nimsuggest` after another.
    # Domain: two renames in two files, each asking one run, which stub names by its entry.
    #   So run of each rename must meet run of other.
    when defined(windows):
      # Gap: stub compiler is `sh` script, which Windows runs nowhere.
      #   So runs at once are proven on POSIX alone.
      skip()
    else:
      let
        root = createTempDir("knoller_", "_renames")
        stubs = createTempDir("knoller_", "_stubs")
        files = [
          ("p/a.nim", "func scaled*(buf: int): int = buf * 2\n  ## Scale.\n"),
          ("p/b.nim", "func doubled*(ctx: int): int = ctx * 2\n  ## Scale.\n"),
        ]
        meeting = files.mapIt("nimsuggest " & root / "p" & " " & root / it[0])
      defer:
        removeDir(root)
        removeDir(stubs)
      root.writeTree(@[("p/p.nimble", "version = \"0.1.0\"\n")] & @files)
      root.trackTree
      var
        toolchains = initToolchains()
        listings = Listings()
      let plans = files.planRenames([], stubs.writeStubs(meeting), root, toolchains, listings)
      check plans.mapIt(it.rename.name) == @["buf", "ctx"]  # in order of files
      check stubs.calls("nimsuggest") == 2
      check fileExists(stubs / "met") == (countProcessors() > 1)  # pool of one thread runs in turn


  test "rename planned is written first, and rename refused folds into finding where declared":
    const source =
      "{.experimental: \"strictFuncs\".}\n\nfunc twice(Count: int): int = Count * 2\n  ## Scale.\n"
    let
      rename = Rename(
        path: "a.nim", line: 3, column: 11, name: "Count", renamed: "count", rule: Rule.CaseName
      )
      planned = Plan(
        rename: rename,
        edits: {"a.nim": @[Edit(first: 44, after: 49, text: "count"),
                           Edit(first: 63, after: 68, text: "count")]}.toTable,
        lines: @[("a.nim", 3), ("a.nim", 3)],
      )
      fixed = outcome([("a.nim", source)], [], is_dry_run = false, plans = [planned])
      refused = outcome(
        [("a.nim", source)],
        [],
        is_dry_run = true,
        plans = [Plan(rename: rename, refusal: "declaring file does not compile on its pin")],
      )
    check fixed.written == @[("a.nim", source.replace("Count", "count"))]
    check fixed.lines == @[
      "a.nim:3: name-case fixed", "a.nim:3: name-case fixed", "2 findings in 1 file: 2 fixed."
    ]
    check refused.lines == @[
      "a.nim:3:12: name-case: actual=\"Count\" expect=\"count\" message=\"parameter is " &
        "`snake_case`\" help=\"rename by hand, since declaring file does not compile on its pin\"",
      "1 finding in 1 file: 1 manual.",
    ]  # reason of refusal is help of finding of check, so problem prints once (#1127)
    check refused.code == 1
    let lone = outcome(
      [("a.nim", source)],
      [],
      is_dry_run = true,
      plans = [Plan(rename: Rename(path: "a.nim", line: 1, name: "x", renamed: "y",
                                   rule: Rule.CaseName), refusal: "it is fenced")],
    )
    check lone.lines[0] == "a.nim:1: name-case: actual=\"x\" expect=\"y\" message=\"name takes " &
      "rename to `y`, which fix refuses\" help=\"rename by hand, since it is fenced\""
      # refusal no finding answers stands as finding of its own, never note


  test "rename whose new name clashes asks for another name, and its finding expects no name":
    # Case held (critic of #1127): `antiscalar` at `pga/algebra.nim:190` of PGA library at
    #     `7ef9f4db`.
    #   It printed `expect scalar_anti` and help naming `scalar_anti`.
    #   It did so though file holds `scalarAnti`, which Nim reads as new name.
    #   So finding asked for rename fix refused.
    #   Domain:
    #     New name standing in other spelling and in same, and shadowing global.
    #     Refusal folded into finding, and standing alone.
    const head =
      "{.experimental: \"strictFuncs\".}\n\nfunc twice(Line_count: int): int = Line_count * 2\n" &
      "  ## Scale.\n"
    let
      rename = Rename(
        path: "a.nim",
        line: 3,
        column: 11,
        name: "Line_count",
        renamed: "line_count",
        rule: Rule.CaseName,
      )
      parameter =
        Symbol(kind: "skParam", name: "a.twice.Line_count", file: "/r/a.nim", line: 3, column: 11)
    var answers = initTable[string, Answer]()
    answers["a.nim"] = Answer(path: "a.nim")
    for site in [(3, 11), (3, 35)]: answers["a.nim"].symbols[site] = parameter
    answers["a.nim"].globals["line_count"] = @[]
    var shadowing = answers
    shadowing["a.nim"].globals["line_count"] = @[Symbol(kind: "skProc", name: "b.lineCount")]
    for (source, answered, reason) in [
      (head & "\nlet lineCount = 1  ## Count.\n", answers,
        "Nim reads `line_count` as `lineCount`, which already stands in `a.nim`"),
      (head & "\nlet line_count = 1  ## Count.\n", answers,
        "`line_count` already stands in `a.nim`"),
      (head, shadowing, "`line_count` would shadow `b.lineCount`"),
    ]:
      let plan = planRename(rename, [("a.nim", source)], answered, initTable[string, seq[int]]())
      check plan.refusal == reason
      let
        help = "help=\"rename by hand to another name, since " & reason & "\""
        folded = outcome([("a.nim", source)], [], is_dry_run = true, plans = [plan])
      check "a.nim:3:12: name-case: actual=\"Line_count\" message=\"parameter is `snake_case`\" " &
        help in folded.lines  # value refused is expected nowhere
      var lone = plan
      lone.rename.line = 1  # no finding answers it
      check "a.nim:1: name-case: actual=\"Line_count\" message=\"name takes rename to " &
        "`line_count`, which fix refuses\" " & help in
        outcome([("a.nim", source)], [], is_dry_run = true, plans = [lone]).lines


  test "rename refused for its new name itself asks for another, and its finding expects no name":
    # Case of critic of fixes of #1137 (#1138):
    #   New name that is keyword, `result`, acronym or routine of entry block was refused.
    #   Yet finding expected it, so it asked for rename fix refused.
    # Domain: each of four, in folder of two nimble files, so no compiler runs.
    #   Text refuses keyword and `result` before pass.
    #   Case rename refuses acronym and routine of entry block.
    const
      head = "{.experimental: \"strictFuncs\".}\n\n"
      local = "a.nim:5:7: name-case: actual=\""
    for (source, finding, reason) in [
      (head & "proc p() =\n  ## Run.\n  let Type = 1\n  discard Type\n",
       local & "Type\" message=\"local is `snake_case`\"", "`type` is keyword"),
      (head & "proc p() =\n  ## Run.\n  let Result = 1\n  discard Result\n",
       local & "Result\" message=\"local is `snake_case`\"",
       "`result` names implicit result of routine"),
      (head & "proc do_x_y*() = discard\n  ## Run.\n",
       "a.nim:3:6: name-case: actual=\"do_x_y\" message=\"routine is `lowerCamelCase`\"",
       "`doXY` reads `XY` as acronym"),
      (head & "when isMainModule:\n  let MAIN = 1\n  echo MAIN\n",
       "a.nim:4:7: name-case: actual=\"MAIN\" message=\"local is `snake_case`\"",
       "`main` names routine of entry block"),
    ]:
      let root = createTempDir("knoller_", "_refused")
      root.writeTree([
        ("p.nimble", "version = \"0.1.0\"\n"),
        ("q.nimble", "version = \"0.1.0\"\n"),
        ("a.nim", source),
      ])
      root.trackTree
      var
        toolchains = initToolchains()
        listings = Listings()
      let
        plans = [("a.nim", source)].planRenames([], NIM, root, toolchains, listings)
        lines = outcome([("a.nim", source)], [], is_dry_run = true, root, plans = plans).lines
      check plans.mapIt((it.refusal, it.is_clash)) == @[(reason, true)]
      check finding & " help=\"rename by hand to another name, since " & reason & "\"" in lines
        # value refused is expected nowhere
      removeDir(root)


  test "rename refused folds only into finding whose actual value names it, of its line and rule":
    # Case of critic of #1127: fold matched path, line and rule alone.
    #   So refusal of one name gave its reason to each name of its rule on its line.
    # Domain: two names on one line:
    #   One refused beside one no plan reaches.
    #   Each refused with reason of its own.
    const source = "{.experimental: \"strictFuncs\".}\n\nfunc twice(Count, Other: int): int =" &
      " Count * Other\n  ## Scale.\n"
    let
      count = Plan(
        rename: Rename(path: "a.nim", line: 3, column: 11, name: "Count", renamed: "count",
                       rule: Rule.CaseName),
        refusal: "declaring file does not compile on its pin",
      )
      other = Plan(
        rename: Rename(path: "a.nim", line: 3, column: 18, name: "Other", renamed: "other",
                       rule: Rule.CaseName),
        refusal: "`a.nim:3` is fenced",
      )
      head = "a.nim:3:12: name-case: actual=\"Count\" expect=\"count\" message=\"parameter is " &
        "`snake_case`\" help=\"rename by hand, since "
      beside = "a.nim:3:19: name-case: actual=\"Other\" expect=\"other\" message=\"parameter " &
        "is `snake_case`\" help=\""
    let alone = outcome([("a.nim", source)], [], is_dry_run = true, plans = [count]).lines
    check alone == @[
      head & "declaring file does not compile on its pin\"",
      beside & "rename it to the case of its kind\"",
      "2 findings in 1 file: 2 manual.",
    ]  # name no plan reaches keeps help of its check
    let both = outcome([("a.nim", source)], [], is_dry_run = true, plans = [count, other]).lines
    check both == @[
      head & "declaring file does not compile on its pin\"",
      beside & "rename by hand, since `a.nim:3` is fenced\"",
      "2 findings in 1 file: 2 manual.",
    ]  # each name keeps reason of its own refusal, and prints once


  test "rename reads project of declaring file, and writes only files named (D2 a of #558)":
    let root = createTempDir("knoller_", "_plans")
    defer: removeDir(root)
    root.writeTree([
      ("p/p.nimble", "version = \"0.1.0\"\nsrcDir = \"src\"\n"),
      ("p/src/a.nim", "func Count_up*(n: int): int = n + 1\n"),
      ("p/src/b.nim", "import ./a\necho Count_up(1)\n"),
    ])
    root.trackTree
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      a = ("p/src/a.nim", readFile(root / "p/src/a.nim"))
      b = ("p/src/b.nim", readFile(root / "p/src/b.nim"))
      alone = [a].planRenames([], NIM, root, toolchains, listings)
      both = [a, b].planRenames([], NIM, root, toolchains, listings)
    check alone.len == 1
    check alone[0].refusal == "it would write `src/b.nim`, which this run leaves alone"
    check both.len == 1 and both[0].refusal.len == 0
    let outcome = outcome([a, b], [], is_dry_run = false, directory = root, plans = both)
    check outcome.written.mapIt(it[0]) == @["p/src/a.nim", "p/src/b.nim"]
    check outcome.written.allIt("countUp" in it[1] and "Count_up" notin it[1])


  test "output agrees whatever order files of package come in":
    # Domain: each order of three modules, where rules of one read what other declares.
    #   `a.nim` gives constant and alias, `c.nim` gives `formatValue`, and `b.nim` meets each.
    const pragma = "{.experimental: \"strictFuncs\".}\n\n"
    let
      files = [
        ("p/a.nim", pragma & "const IS_RIGID* = true  ## Set.\n\n" &
          "template vector*(t: typedesc[Grade]): Grade = Grade(1)\n  ## Alias vector.\n"),
        ("p/b.nim", pragma & "import std/strformat\n\nproc run*(rank: int): Grade =\n" &
          "  ## Run.\n  if IS_RIGID: discard\n  let text = &\"Rank `{rank}` \" & $rank\n" &
          "  Grade(1)\n"),
        ("p/c.nim", pragma & "proc formatValue*(r: var string; g: Grade; s: string) = discard\n" &
          "  ## Write.\n"),
      ]
      nimbles = files.mapIt((it[0], "p/p.nimble")).toTable
      wanted = files.outcome([], is_dry_run = false, nimbles = nimbles)
    check wanted.lines.anyIt("when-static fixed" in it)  # constant of `a.nim`
    check wanted.lines.anyIt("landmark-alias fixed" in it)  # alias of `a.nim`
    check not wanted.lines.anyIt("interpolation-braces fixed" in it)  # `formatValue` of `c.nim`
    check files[0..1].outcome([], is_dry_run = false, nimbles = nimbles).lines.anyIt(
      "interpolation-braces fixed" in it
    )  # which joins string once `c.nim` is absent
    var
      ordered = files
      count = 1
    while ordered.nextPermutation:
      inc count
      let outcome = ordered.outcome([], is_dry_run = false, nimbles = nimbles)
      check outcome.lines == wanted.lines and outcome.code == wanted.code
      check outcome.written.sorted == wanted.written.sorted
    check count == 6  # every order of three


  test "parentheses go where parser proves it, after one more run, and second run writes none":
    let unanswered = outcome([("a.nim", GROUPED)], [], is_dry_run = false)
    check unanswered.written.len == 0 and unanswered.asked == @[GROUPED]  # waits for parser
    let outcome = outcomeProven([("a.nim", GROUPED)], [], false, "/", proverStub)
    check outcome.written == @[("a.nim", GROUPED.replace("@(x) +", "@x +"))]
    check outcome.lines == @["a.nim:3: needless-parentheses fixed", "1 finding in 1 file: 1 fixed."]
    check outcome.asked.len == 0 and outcome.code == 0
    let again = outcomeProven(outcome.written, [], false, "/", proverStub)
    check again.written.len == 0 and again.lines == @["0 findings."]  # second run writes nothing


  test "where no compiler answers, nothing goes, one note says why, and exit code holds":
    for prover in [proverFailing, proverCompiler("/nonexistent/nim")]:
      let outcome = outcomeProven([("a.nim", GROUPED), ("b.nim", CLEAN)], [], true, "/", prover)
      check outcome.written.len == 0 and outcome.code == 0  # nothing due, nothing left
      check outcome.lines.len == 2 and outcome.lines[^1] == "1 finding: 1 note."  # names no file
      check outcome.lines[0].startsWith("needless-parentheses note: ")  # one line, before sentence
    let dirty = outcomeProven(
      [("a.nim", DIRTY & "let S = @(x) + 1  ## Set.\n")], [], true, "/", proverFailing
    )
    check dirty.code == 1 and dirty.lines[^1] == "7 findings in 1 file: 6 auto, 1 note."
      # other rules still due
    check dirty.lines[^2] ==
      "needless-parentheses note: actual=\"x\" message=\"compiler ran no probe\""


  test "compiler `--nim` names proves every file, whatever pin nimble file above names":
    let root = createTempDir("knoller_", "_named")
    defer: removeDir(root)
    root.writeTree([("p/p.nimble", "requires \"nim == 0.0.1\"\n"), ("p/a.nim", GROUPED)])
    var pins: seq[string]
    let provers = proc (pin: string): Prover =
      pins.add pin
      proverFailure("Prover of pin ran; got `" & pin & "`.")
    let batches = groupByCompiler(["p/a.nim"], NIM, root, provers)
    check batches.mapIt(it.paths) == @[@["p/a.nim"]]
    let outcome = outcomeProven([("p/a.nim", GROUPED)], [], false, root, batches)
    check pins.len == 0  # pin is never resolved, so never fetched
    check outcome.written == @[("p/a.nim", GROUPED.replace("@(x) +", "@x +"))]  # real parser
    check outcome.lines ==
        @["p/a.nim:3: needless-parentheses fixed", "1 finding in 1 file: 1 fixed."]


  test "pin of nearest nimble file wins over `nim` on PATH, and each pin takes prover of its own":
    let root = createTempDir("knoller_", "_pins")
    defer: removeDir(root)
    let
      paths = ["p/src/a.nim", "q/b.nim", "p/src/deep/c.nim", "r/d.nim"]
      sources = ["a", "b", "c", "d"].mapIt(GROUPED.replace("@(x) + @(x[0])", "@(" & it & ") + 1"))
      nimbles = [
        ("p/p.nimble", "requires \"nim == 9.9.1\"\n"),
        ("q/q.nimble", "requires \"nim#" & COMMIT & "\"\n"),
      ]
    root.writeTree(@nimbles & zip(paths, sources))
    var asked: seq[(string, seq[string])]
    let provers = proc (pin: string): Prover =
      result = proc (sources: seq[string]): Proving =
        asked.add (pin, sources)
        proverStub(sources)
    let path = getEnv("PATH")
    putEnv("PATH", NIM.parentDir & PathSep & path)  # `nim` on PATH is one building suite
    defer: putEnv("PATH", path)
    let batches = groupByCompiler(paths, "", root, provers)
    check batches.mapIt(it.paths) ==
        @[@["p/src/a.nim", "p/src/deep/c.nim"], @["q/b.nim"], @["r/d.nim"]]  # nearest decides
    let outcome = outcomeProven(zip(paths, sources), [], true, root, batches)
    check asked.mapIt(it[0]) == @["9.9.1", COMMIT]  # one run for each pin, `nim#` read too
    check asked[0][1].allIt("@(a)" in it or "@(c)" in it)  # pin's own files alone
    check asked[1][1].allIt("@(b)" in it)
    check outcome.lines == @[
      "p/src/a.nim:3: needless-parentheses to fix",
      "p/src/deep/c.nim:3: needless-parentheses to fix",
      "q/b.nim:3: needless-parentheses to fix",
      "r/d.nim:3: needless-parentheses to fix",  # no nimble above: parser of `nim` on PATH
      "4 findings in 4 files: 4 auto.",
    ]


  test "pin no compiler serves warns once, naming pin, and removes nothing in its files":
    let root = createTempDir("knoller_", "_unserved")
    defer: removeDir(root)
    let
      paths = ["p/a.nim", "p/b.nim"]
      sources = [GROUPED, GROUPED.replace("@(x) + @(x[0])", "@(y) + @(y[0])")]
    root.writeTree(@[("p/p.nimble", "requires \"nim == 0.0.1\"\n")] & zip(paths, sources))
    let
      provers = proc (pin: string): Prover = proverFailure(UNSERVED & pin & "`.")
      batches = groupByCompiler(paths, "", root, provers)
      outcome = outcomeProven(zip(paths, sources), [], true, root, batches)
    check outcome.written.len == 0 and outcome.code == 0  # exit code holds
    check outcome.lines == @[
      "needless-parentheses note: actual=\"0.0.1\" message=\"parser proved no removal, " &
        "since no compiler serves pin\"",
      "1 finding: 1 note.",
    ]  # note names no file


  test "directory holding two nimble files trusts no pin: one note, and nothing goes":
    let root = createTempDir("knoller_", "_twice")
    defer: removeDir(root)
    let
      paths = ["p/a.nim", "p/sub/b.nim"]
      sources = [GROUPED, GROUPED.replace("@(x) + @(x[0])", "@(y) + @(y[0])")]
      nimbles = [
        ("p/a.nimble", "requires \"nim == 2.2.4\"\n"),
        ("p/b.nimble", "requires \"nim == 2.2.6\"\n"),
      ]
    root.writeTree(@nimbles & zip(paths, sources))
    var pins: seq[string]
    let provers = proc (pin: string): Prover =
      pins.add pin
      proverFailure("Prover of pin ran; got `" & pin & "`.")
    let outcome =
      outcomeProven(zip(paths, sources), [], true, root, groupByCompiler(paths, "", root, provers))
    check pins.len == 0  # neither pin is trusted, as nimble refuses such directory
    check outcome.written.len == 0 and outcome.code == 0
    check outcome.lines == @[
      "needless-parentheses note: actual=" & quoted(root / "p") & " message=\"parser proved " &
        "no removal, since directory holds several nimble files, so no pin is trusted\"",
      "1 finding: 1 note.",
    ]  # path quoted as line form quotes it, so each `\` of path on Windows reads escaped


  test "nimble file of no exact pin, and file with no nimble file above, take `nim` on PATH":
    let root = createTempDir("knoller_", "_path")
    defer: removeDir(root)
    let
      paths = ["p/a.nim", "r/b.nim"]
      sources = [GROUPED, GROUPED.replace("@(x) + @(x[0])", "@(y) + @(y[0])")]
    root.writeTree(@[("p/p.nimble", "requires \"nim >= 2.0\"\n")] & zip(paths, sources))
    var pins: seq[string]
    let provers = proc (pin: string): Prover =
      pins.add pin
      proverFailure("Prover of pin ran; got `" & pin & "`.")
    let path = getEnv("PATH")
    putEnv("PATH", NIM.parentDir & PathSep & path)  # `nim` on PATH is one building suite
    defer: putEnv("PATH", path)
    let batches = groupByCompiler(paths, "", root, provers)
    check batches.mapIt(it.paths) == @[@paths]  # one batch: `nim` on PATH
    let outcome = outcomeProven(zip(paths, sources), [], true, root, batches)
    check pins.len == 0  # range names no pin
    check outcome.lines == @[
      "p/a.nim:3: needless-parentheses to fix",
      "r/b.nim:3: needless-parentheses to fix",
      "2 findings in 2 files: 2 auto.",
    ]  # real parser proves `@(x)` and `@(y)`, and keeps `@(x[0])` and `@(y[0])`


  test "fix of files that asked alone gives same outcome as fix of every file, each round":
    # Several files:
    #   Some asking parser over two rounds.
    #   One asking through its fence alone.
    #   Some asking nothing.
    let
      files = [
        ("a.nim", GROUPED),
        ("b.nim", CLEAN),
        ("c.nim", DIRTY),
        ("d.nims", "let a = 1\n#!fix off\nlet b = @(x) + 1\n#!fix on\n"),
        ("e.nim", GROUPED.replace("@(x) + @(x[0])", "@(y) + @(y[0])") & "let t = a+b\n"),
        ("p/p.nimble", "version = \"0.1.0\" \n"),
        ("README.md", "x \n"),
      ]
      asking = files.filterIt(outcome([it], ["p/p.nimble"], is_dry_run = true).asked.len > 0)
    check asking.mapIt(it[0]) == @["a.nim", "d.nims", "e.nim"]  # some files ask, some do not
    for is_dry_run in [false, true]:
      var calls = 0
      let
        counted = proc (sources: seq[string]): Proving =
          inc calls
          proverStub(sources)
        failing_later = proc (): Prover =
          var count = 0
          result = proc (sources: seq[string]): Proving =
            inc count
            if count == 1: proverStub(sources) else: proverFailing(sources)
      let pairs: array[3, (Prover, Prover)] = [
        (counted, counted),
        (proverFailing, proverFailing),
        (failing_later(), failing_later()),
      ]
      for (fast, every) in pairs:
        let
          proven = outcomeProven(files, ["p/p.nimble"], is_dry_run, "/", fast)
          reference = outcomeEvery(files, ["p/p.nimble"], is_dry_run, "/", every)
        check proven.written == reference.written
        check proven.lines == reference.lines
        check proven.code == reference.code
        check proven.asked == reference.asked
      check calls >= 4  # askers asked again in second round, under both runs

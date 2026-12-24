## Replicate planning of `plans.nim`: one run for each backend under each configuration.
##   Each run has cache of its own.
##   Command is built as testament builds it.

{.experimental: "strictFuncs".}

import std/[os, sequtils, sets, strutils, tempfiles, unittest]
import ../../src/assayer/[headers, plans]


const  #  Name programs and files that each plan of suite takes.
  COMPILER = "/opt/nim/bin/nim"  ## Name compiler every run of suite takes.
  COMPILER_SPACED = "/opt/my nim/bin/nim"  ## Name compiler whose path shell must read quoted.
  NODE = "/usr/bin/node"  ## Name Node.js every JavaScript run of suite takes.
  ROOT = "/work"  ## Name working directory every run of suite resolves against.
  FILE = "tests/test_k.nim"  ## Name test file every run of suite plans, relative to `ROOT`.
  COUNT_MATRIX_MAX = 3  ## Bound configurations matrix holds, in law over every combination.
  FILLS_TESTAMENT = [
    "target", "c", "options", "", "file", "f.nim", "filedir", "tests", "nim", "nim",
  ]
    ## Pair each name `prepareTestCmd` of testament fills with value, as `strutils.%` takes them.
  TEMPLATES_NAMED = [
    "nim c $file", "nim c $fIlE", "nim c $_file", "nim c $file_", "nim c $f__ile",
    "nim c ${FileDir}", "nim c $file.nim", "nim c $file-x", "nim c $flags", "nim c $fi le",
    "nim c ${ file}", "nim c ${fi le}", "nim c $ x", "nim c $FILE\xC3\xA9", "nim c $\xC3\xA9",
    "nim c ${file\xC3\xA9}", "nim c $$file", "nim c $$",
  ]
    ## List templates whose `$` names law reads, each filled or refused alike by both readers.
  TEMPLATES_PLACED = [
    "nim c $options $file", "nim c ${Options} $file", "nim c $OPT_IONS $file",
    "nim c $$options $options $file",
  ]
    ## List templates naming `$options`, in each spelling testament fills.
  TEMPLATES_UNPLACED = [
    "nim c $file", "nim check $file", "nim c options $file", "nim c $$options $file",
  ]
    ## List templates naming no `$options`, though two hold its word.


func headerWith(targets: set[Target], count: int): Header =
  ## Construct header of backends and of `count` configurations, `-d:k=0` onward.
  Header(command: "nim c $options $file", matrix: toSeq(0..<count).mapIt("-d:k=" & $it),
      targets: targets)


func toTargets(subset: int): set[Target] =
  ## Read backends whose bit subset sets, in order of `Target`.
  for target in Target:
    if (subset and (1 shl ord(target))) != 0: result.incl target


func isFilledByTestament(command: string): bool =
  ## Decide whether `strutils.%` fills each `$` name of command, as testament fills its template.
  try:
    discard command % FILLS_TESTAMENT
    true
  except ValueError: false



suite "Plans":
  test "each backend runs under each configuration, configuration by configuration":
    for subset in 1 ..< 1 shl (ord(Target.high) + 1):
      for count in 1..COUNT_MATRIX_MAX:
        let
          targets = subset.toTargets
          runs = planRuns(FILE, headerWith(targets, count), COMPILER, NODE, ROOT)
        check runs.len == targets.card * count  # one run for each pair
        var k = 0
        for place in 0..<count:
          for target in targets:
            check runs[k].configuration == "-d:k=" & $place  # configuration outer
            check runs[k].target == target  # backend inner, in order of `Target`
            inc k


  test "no two runs of one file share cache, in every combination of backends and matrix":
    for subset in 1 ..< 1 shl (ord(Target.high) + 1):
      for count in 1..COUNT_MATRIX_MAX:
        let runs = planRuns(FILE, headerWith(subset.toTargets, count), COMPILER, NODE, ROOT)
        check runs.mapIt(it.executable.parentDir).toHashSet.card == runs.len  # distinct
        for run in runs:
          check run.executable.startsWith(ROOT / DIRECTORY_RUNS / "tests/test_k/")  # its path


  test "command replaces leading `nim` and each name, options of run before configuration":
    let
      run = planRuns(FILE, headerWith({Target.C}, 1), COMPILER, NODE, ROOT)[0]
      directory = directoryRun(FILE, ROOT, Target.C, 0)
    check run.executable == directory / "test_k".addFileExt(ExeExt)  # inside its cache
    check run.command == COMPILER & " c --nimCache:" & directory & " --out:" & run.executable &
        " -d:k=0 " & FILE  # configuration speaks last
    check run.execution == @[run.executable]  # program alone
    check run.rerun == COMPILER & " c -d:k=0 " & FILE  # no cache or program of run, spaces joined
    check run.pathLog == directory / FILE_LOG  # log beside program
    check run.refusal == ""  # run can start


  test "template names target, file, its directory and compiler, quoted for shell":
    let
      header = Header(command: "$nim $target $options $filedir $file", targets: {Target.C})
      run = planRuns("my tests/test_k.nim", header, COMPILER_SPACED, NODE, ROOT)[0]
    check run.command.startsWith(COMPILER_SPACED.quoteShell & " c ")  # `$nim`, then `$target`
    check run.command.endsWith(" " & ROOT / "my tests" & " " & "my tests/test_k.nim".quoteShell)
    check planRuns(FILE, Header(command: "nim c $file"), COMPILER_SPACED, NODE, ROOT)[0].command ==
        COMPILER_SPACED.quoteShell & " c " & FILE  # leading `nim` quoted too


  test "JavaScript run takes default option of testament and runs under Node.js":
    let run = planRuns(FILE, headerWith({Target.JavaScript}, 1), COMPILER, NODE, ROOT)[0]
    check run.command.startsWith(COMPILER & " c -d:nodejs --nimCache:")  # default option first
    check run.executable.endsWith("test_k.js")  # script, not program
    check run.execution == @[NODE, "--unhandled-rejections=strict", run.executable]  # as testament
    check planRuns(FILE, headerWith({Target.JavaScript}, 1), COMPILER, "", ROOT)[0].refusal ==
        "no Node.js on PATH for a JavaScript run"  # refused before compile


  test "backend configuration names moves run, last one winning, unknown one moving none":
    check targetIn("-d:a -b:js", Target.C) == Target.JavaScript  # short form
    check targetIn("--backend:cpp", Target.C) == Target.CPlusPlus  # long form
    check targetIn("--backend=js -b=c", Target.CPlusPlus) == Target.C  # last wins, `=` read
    check targetIn("-b:wasm", Target.C) == Target.C  # unknown moves none
    check targetIn("-d:backend:js", Target.C) == Target.C  # define is no backend
    let run = planRuns(FILE, Header(matrix: @["-b:js"]), COMPILER, NODE, ROOT)[0]
    check run.target == Target.JavaScript and run.execution[0] == NODE  # moved run executes so


  test "template naming what testament fills nothing for refuses, naming it":
    check nameUnfilled("nim c $options $file") == ""  # names testament fills
    check nameUnfilled("$nim ${target} $$HOME $filedir") == ""  # braces and escaped dollar
    check nameUnfilled("nim c $flags $file") == "$flags"  # first name nothing fills
    check nameUnfilled("nim c $1 $file") == "$1"  # no place by number
    check nameUnfilled("nim c ${opts") == "${opts"  # brace never closed
    check nameUnfilled("nim c $") == "$"  # lone dollar
    let header = Header(command: "nim c $flags $file")
    check refusalTemplate(header) ==
        "header command names `$flags`, which testament does not fill"
    check refusalTemplate(Header()) == ""  # default of testament fills
    let runs = planRuns(FILE, header, COMPILER, NODE, ROOT)
    check runs.len == 1 and runs[0].refusal == refusalTemplate(header)


  test "template name reads as testament reads it, with case and underscores ignored":
    # Hold case as found in review of whole project, 2026-12-24 (#1525, row 41).
    #   Each refused, though `prepareTestCmd` of testament fills each.
    for command in ["nim $Target $FILE", "nim c $file_dir", "nim c ${Options} $file"]:
      check command.isFilledByTestament  # testament fills it
      check nameUnfilled(command) == ""  # so template fills, and file runs

    # Hold each spelling of each name testament fills, bare and in braces.
    for place in countup(0, FILLS_TESTAMENT.high, 2):
      let
        name = FILLS_TESTAMENT[place]
        spellings = [name, name.toUpperAscii, name.capitalizeAscii, name[0] & "_" & name[1 .. ^1]]
      for spelling in spellings:
        for command in ["$" & spelling, "${" & spelling & "}"]:
          check command.isFilledByTestament  # testament fills it
          check nameUnfilled(command) == ""  # so template fills it too


  test "template refuses exactly where testament refuses, and no run plans empty command":
    # Hold case as found in review of pull request 1633, 2026-12-24.
    #   Name ran on to byte above 127, which `strutils.%` reads as name and assayer did not.
    #   So `%` raised, refusal was empty, and run planned empty command.
    let command_found = "nim c $FILE\xC3\xA9"
    check not command_found.isFilledByTestament  # testament refuses it
    check nameUnfilled(command_found) == "$FILE\xC3\xA9"  # so template refuses it, named whole

    # Hold law in both directions over names, their edges, and names `%` reads no further.
    #   Places by number, unclosed brace and lone `$` stay out, as convention of assayer refuses
    #     them though testament fills or keeps them (`PROVENANCE.md`, Plans).
    #   Plan takes `reject`, since every other action refuses template naming no `$options`.
    for command in TEMPLATES_NAMED:
      check (nameUnfilled(command) == "") == command.isFilledByTestament  # one verdict
      let
        header = Header(action: Action.Reject, command: command)
        run = planRuns(FILE, header, COMPILER, NODE, ROOT)[0]
      check (run.command.len > 0) == (run.refusal.len == 0)  # never empty and unrefused


  test "template naming no `$options` refuses, except where compile rejects":
    # Hold case as found in review of whole project, 2026-12-24 (#1525, row 41).
    #   `cmd: "nim c $file"` compiled beside test file, so run found no program and failed.
    check planRuns(FILE, Header(command: "nim c $file"), COMPILER, NODE, ROOT)[0].refusal ==
        "header command names no `$options`, which gives each run its cache and program"

    # Hold law over every action and each template: refused only where verdict needs place.
    for action in Action:
      for command in TEMPLATES_PLACED:
        let header = Header(action: action, command: command)
        check planRuns(FILE, header, COMPILER, NODE, ROOT)[0].refusal == ""  # placed, not refused
      for command in TEMPLATES_UNPLACED:
        let header = Header(action: action, command: command)
        check (planRuns(FILE, header, COMPILER, NODE, ROOT)[0].refusal == "") ==
            (action == Action.Reject)  # rejection writes neither cache nor program


  test "rerun joins runs of spaces outside quotes, and keeps those inside":
    check spacesJoined("nim c  --hints:on   tests/a.nim ") == "nim c --hints:on tests/a.nim"
    check spacesJoined("nim c -d:m=\"a  b\"  x") == "nim c -d:m=\"a  b\" x"  # quoted kept
    check spacesJoined("nim c '-d:a  b'  x") == "nim c '-d:a  b' x"  # single quotes too


  test "directory of run reads as path of file, backend and place, counted from one":
    check directoryRun(FILE, ROOT, Target.C, 0) == ROOT / DIRECTORY_RUNS / "tests/test_k/c_1"
    check directoryRun(FILE, ROOT, Target.JavaScript, 2) ==
        ROOT / DIRECTORY_RUNS / "tests/test_k/js_3"  # third configuration
    let outside = directoryRun("/elsewhere/test_k.nim", ROOT, Target.C, 0)
    check outside.startsWith(ROOT / DIRECTORY_RUNS / "test_k_")  # name and hash, never `..`
    check outside.endsWith("/c_1") and ".." notin outside


  test "two paths naming one file share directory, and two files of one name part":
    check toAbsolute("tests/../tests/test_k.nim", ROOT) == ROOT / FILE  # normalized
    check toAbsolute(ROOT / FILE, "/elsewhere") == ROOT / FILE  # absolute stays
    check directoryRun("./" & FILE, ROOT, Target.C, 0) == directoryRun(FILE, ROOT, Target.C, 0)
    check directoryRun(FILE, ROOT, Target.C, 0) != directoryRun("other/test_k.nim", ROOT,
        Target.C, 0)  # same name, other directory
    check directoryRun(FILE, ROOT, Target.C, 0) != directoryRun(FILE, ROOT, Target.C, 1)  # place


  test "link to file reads as path of its own, and `..` after linked directory reads past link":
    # Hold both costs of Command line in `PROVENANCE.md`: path decides, and link never does.
    let directory = createTempDir("assayer_", "")
    defer: removeDir(directory)
    createDir(directory / "other" / "sub")
    writeFile(directory / "test_k.nim", "discard 1")
    writeFile(directory / "other" / "test_k.nim", "discard 2")
    createSymlink(directory / "test_k.nim", directory / "test_l.nim")
    createSymlink(directory / "other" / "sub", directory / "linked")

    # Read link to file as second file, with directory of its own.
    check toAbsolute("test_l.nim", directory) != toAbsolute("test_k.nim", directory)  # own path
    check directoryRun("test_l.nim", directory, Target.C, 0) !=
        directoryRun("test_k.nim", directory, Target.C, 0)  # own directory, so no cache shared

    # Read `..` after linked directory as path beside link, though file system reads past it.
    #   Path joins by `&`, since `/` of `std/os` drops `..` by text before file system reads it.
    let beyond = "linked" & DirSep & ".." & DirSep & "test_k.nim"
    check toAbsolute(beyond, directory) == toAbsolute("test_k.nim", directory)  # one path
    check readFile(directory & DirSep & beyond) != readFile(directory / "test_k.nim")  # two files

## Replicate Article IX.6 for project runner: real testament, real exit codes.

{.experimental: "strictFuncs".}

import std/[json, os, sequtils, strutils, tables, tempfiles, unittest]
from ../../../knoller/src/knoller/pools import mapParallel
import ../../src/[findings, projects]
import ./fixtures


const  #  Locate tree, fix header of fixture tests, and count runs beside each other.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir.parentDir.parentDir
    ## Locate root of repository.
  HEADER = "discard \"\"\"\naction: run\ncmd: \"nim c --hints:off $options $file\"\n\"\"\"\n"
    ## Hold testament header of fixture tests.
  COUNT_RUNS = 200  ## Count short runs, since fault of threads shows in some alone.
  COUNT_ROUNDS = 20  ## Count rounds of three runs, for same reason.
  COUNT_POLLS = 1200  ## Count looks for mark of file beside, 50 ms apart, before file gives up.



suite "Article IX":
  test "IX.6 processes run in directory and report exit code":
    let root = createTempDir("delegations_", "_run")
    defer: removeDir(root)
    check runIn(root, "true", []) == 0  # success
    check runIn(root, "false", []) == 1  # failure


  test "runs side by side each stay in own directory, and hold own output and exit code":
    # Runs end within few milliseconds, so threads start and close programs at once.
    let root = createTempDir("delegations_", "_captured")
    defer: removeDir(root)
    let directories = (0..<COUNT_RUNS).mapIt(root / "run " & $it)
    for directory in directories: createDir(directory)
    proc captured(directory: string): tuple[output: string, code: int] =
      ## Run script that names its directory on one stream and leaves by its digit on other.
      runCaptured(directory, "sh", ["-c", "pwd; echo \"$0\" >&2; exit \"$0\"", $(directory[^1])])
    let runs = directories.mapParallel(captured, threads = 8)
    for k, directory in directories:
      let digit = $(k mod 10)
      check runs[k] == (directory & "\n" & digit & "\n", digit.parseInt)


  test "run that ends is answered while other run beside it goes on":
    # First run waits for file that third one makes, and third starts once second is answered.
    #   So answer that waits for both runs leaves first waiting, until its patience of 2 s ends.
    const scripts = [
      "i=0; while [ ! -e made ] && [ $i -lt 40 ]; do sleep 0.05; i=$((i+1)); done; [ -e made ]",
      "true", "touch made",
    ]
    proc captured(job: (string, int)): tuple[output: string, code: int] =
      ## Run script of number in directory.
      runCaptured(job[0], "sh", ["-c", scripts[job[1]]])
    for _ in 1..COUNT_ROUNDS:
      let root = createTempDir("delegations_", "_beside")
      defer: removeDir(root)
      let runs = (0..scripts.high).mapIt((root, it)).mapParallel(captured, threads = 2)
      check runs.mapIt(it.code) == [0, 0, 0]


  test "run that is held reads no input, so program that asks for it ends":
    # `timeout` ends run that waits, since suite would otherwise wait with it.
    let root = createTempDir("delegations_", "_input")
    defer: removeDir(root)
    check runCaptured(root, "timeout", ["5", "cat"]) == ("", 0)


  test "declared packages are read as lines, and only bare names count":
    # `system` subcommand's contract is one bare name per line.
    #   Only other thing reaching that stream is compiler complaining.
    #     Complaint always spells position before its message.
    #   So line carrying whitespace is dropped rather than installed.
    let root = createTempDir("delegations_", "_lines")
    defer: removeDir(root)
    check linesIn(root, "printf", ["curl\ncoreutils\n"]).lines == @["curl", "coreutils"]
    check linesIn(root, "printf", ["curl\n\n\ncoreutils\n"]).lines == @["curl", "coreutils"]
    check linesIn(root, "printf", ["b.nim(3, 5) Warning: x\ncurl\n"]).lines == @["curl"]
    check linesIn(root, "printf", [""]).lines.len == 0  # printing nothing declares none
    check linesIn(root, "false", []) ==
      (lines: newSeq[string](), code: 1, failure: "")  # subcommand that failed contributes nothing
    check linesIn(root, "sh", ["-c", "echo curl; echo a >&2; echo b >&2; exit 2"]) ==
      (lines: newSeq[string](), code: 2, failure: "b")  # exit and last line of stderr, kept


  test "build script that fails is finding naming it, and each other one still declares (#934)":
    # Case as found (#934): build script of lojban_tagger imported package through
    #     `tools/lists.nim`.
    #   So it failed to compile before Atlas restored any.
    #   `koch list-packages` printed nothing and exited 0.
    #   Stub stopped later at `protoc: not found`.
    #   Domain: build script that prints, and build script compiler refuses.
    #     Domain also holds subcommand that exits other than 0, and subcommand that prints nothing.
    let root = createTempDir("delegations_", "_system")
    defer: removeDir(root)
    const subcommand = "import std/os\nif paramStr(1) == \"" & SUBCOMMAND_SYSTEM & "\": "
    root.writeInto("contributor/ronri/prints/" & FILE_SCRIPT, subcommand & "echo \"curl\"\n")
    root.writeInto(
      "contributor/ronri/imports/" & FILE_SCRIPT,
      "import lists_absent\n" & subcommand & "echo \"git\"\n",
    )
    root.writeInto("contributor/ronri/refuses/" & FILE_SCRIPT, subcommand & "quit(3)\n")
    root.writeInto("contributor/ronri/quiet/" & FILE_SCRIPT, subcommand & "discard\n")
    let (packages, failed) = packagesSystem(
      root,
      ["prints", "imports", "refuses", "quiet"].mapIt(Target(directory: "contributor/ronri/" & it)),
    )
    check packages == @["curl"]  # each build script that runs declares its own
    check failed.mapIt(it.path) == @[
      "contributor/ronri/imports/" & FILE_SCRIPT, "contributor/ronri/refuses/" & FILE_SCRIPT,
    ]  # build script that runs and prints nothing fails nothing
    check "got exit `1`" in failed[0].brief  # compiler refused build script
    check failed.anyIt(it.rule == "koch.system-packages")
    check "lists_absent" in failed[0].brief  # last line of its stderr, which says why
    check "got exit `1`" in failed[1].brief  # `nim r` gives 1 for each code of subcommand but 0
    check dirExists(root / "contributor/ronri/prints/nimcache/tools")  # its own folder, as found


  test "IX.6 testament drives each project and reports failures":
    let root = createTempDir("delegations_", "_projects")
    defer: removeDir(root)
    root.writeInto("contributor/ronri/pass/tests/tok.nim", HEADER & "doAssert 1 == 1\n")
    # Failing project holds most bytes, so it starts first while it stands last among targets.
    #   Result that went to project of its turn, and not its own, then names wrong one.
    root.writeInto("contributor/ronri/fail/tests/tbad.nim", HEADER & "doAssert 1 == 2  # Long.\n")
    # Empty `bin` names compiler on PATH, which is what CI already installs per job.
    let
      pass = Target(directory: "contributor/ronri/pass")
      fail = Target(directory: "contributor/ronri/fail")
      found = runTests(root, [pass, fail])
    check found.len == 1  # one finding: passing project clean
    check found[0].path == "contributor/ronri/fail/tests/tbad.nim"  # failing file named
    check found[0].brief.endsWith("got exit `1`")  # testament exits 1 on failure
    check found.anyIt(it.rule == "koch.testament")
    # Several files run at once, and their findings still keep order of targets.
    root.writeInto("contributor/ronri/last/tests/tbad.nim", HEADER & "doAssert 1 == 2\n")
    let last = Target(directory: "contributor/ronri/last")
    check runTests(root, [last, pass, fail]).mapIt(it.path) ==
      ["contributor/ronri/last/tests/tbad.nim", "contributor/ronri/fail/tests/tbad.nim"]
    check runTests(root, [fail]).mapIt(it.path) == [found[0].path]  # one alone
    check runTests(root, [pass]).len == 0
    check runTests(root, [Target(directory: "contributor/ronri/bare")]).len == 0  # no test file


  test "IX.6 test files of one project run at once, after one that builds what they link":
    # Each file leaves mark and looks for mark of other one, for 60 s at most.
    #   Files at once leave their marks, so each meets other where both start within that time.
    #     Two files start within one compile of small file, which takes about 2 s.
    #   File in turn takes its mark away as it ends, so neither meets other.
    let root = createTempDir("delegations_", "_beside")
    defer: removeDir(root)
    let (building, first) = toSeq(LUT_FIRST_BY_PROJECT.pairs)[0]
    proc writePair(directory, opening, ending: string; polls: int) =
      ## Write two test files that look for each other.
      for (name, other) in [("one", "two"), ("two", "one")]:
        let source = HEADER & "import std/os\n" & opening & """
writeFile("NAME.mark", "")
var is_met = false
for _ in 1..POLLS:
  is_met = fileExists("OTHER.mark")
  if is_met: break
  sleep(50)
""" & ending & "\n"
        root.writeInto(
          directory & "/tests/test_" & name & ".nim",
          source.multiReplace(("NAME", name), ("OTHER", other), ("POLLS", $polls)),
        )
    const at_once = "contributor/ronri/beside"
    at_once.writePair("", "doAssert is_met", COUNT_POLLS)
    check runTests(root, [Target(directory: at_once)]).len == 0

    # Row that names no file of project leaves its files in turn.
    building.writePair("", "removeFile(\"NAME.mark\")\ndoAssert not is_met", 20)
    check runTests(root, [Target(directory: building)]).len == 0

    # File of row ends before two others start, which still run at once.
    building.writePair("doAssert fileExists(\"built\")\n", "doAssert is_met", COUNT_POLLS)
    #   It takes longer than either compile, so file that never waited finds nothing built.
    root.writeInto(
      building & "/" & first, HEADER & "import std/os\nsleep(5000)\nwriteFile(\"built\", \"\")\n"
    )
    check runTests(root, [Target(directory: building)]).len == 0

    # File of row that fails is named itself, and never one that ran after it.
    root.writeInto(building & "/" & first, HEADER & "doAssert false\n")
    check runTests(root, [Target(directory: building)]).mapIt(it.path) == [building & "/" & first]


  test "each row of files that run first names test file of tree":
    for directory, file in LUT_FIRST_BY_PROJECT:
      checkpoint directory
      check fileExists(ROOT / directory / file)


  test "IX.6 drives of several projects run at once, but one that reads clock runs alone":
    # Each drive leaves mark, looks for mark of each other one, and writes how many it met.
    #   Drives at once meet, since each waits for other ones, for 60 s at most.
    #   Drive by itself takes its mark away as it ends, and meets none in second that it looks.
    let root = createTempDir("delegations_", "_drives")
    defer: removeDir(root)
    const
      besides = ["contributor/ronri/one", "contributor/ronri/three", "contributor/ronri/two"]
      alone = DRIVES_ALONE[0]
    proc writeDrive(directory: string; count_met, polls, code: int) =
      ## Write build script whose `drive` looks for marks of others in root.
      root.writeInto(directory & "/" & FILE_SCRIPT, """
import std/[os, sequtils]
let own = "../../../NAME.mark"
writeFile(own, "")
var met = 0
for _ in 1..POLLS:
  met = toSeq(walkFiles("../../../*.mark")).len - 1
  if met == COUNT: break
  sleep(50)
writeFile("met.txt", $met)
sleep(500)  # Other one looks once more before mark goes.
removeFile(own)
quit(CODE)
""".multiReplace(
        ("NAME", directory.lastPathPart),
        ("POLLS", $polls),
        ("COUNT", $count_met),
        ("CODE", $code),
      ))
    for directory in besides: directory.writeDrive(besides.high, COUNT_POLLS, 0)
    alone.writeDrive(-1, 20, 0)  # No count is met, so it looks all of its second.
    let targets = (@[alone] & @besides).mapIt(Target(directory: it))
    check root.runDrives(targets).len == 0
    for directory in besides: check readFile(root / directory / "met.txt") == $besides.high
    check readFile(root / alone / "met.txt") == "0"

    # Each drive that fails is named itself, and one that passes is not.
    for k, directory in besides:  # One look alone, since this half asks for no meeting.
      directory.writeDrive(1, 1, if k == 1: 3 else: 0)
    alone.writeDrive(-1, 1, 3)
    let failed = root.runDrives(targets)
    check failed.mapIt(it.path) == [besides[1] & "/" & FILE_SCRIPT, alone & "/" & FILE_SCRIPT]
    for each in failed: check "got exit `1`" in each.brief  # `nim r` gives 1 for each failure


  test "IX.6 each drive beside others builds in caches of its own, and one alone in those given":
    # Case as found: page of each project is `tools/page.nim`, so Nim gives all one cache.
    #   Two drives at once then mixed their objects there, and 20 of 28 rounds failed to link.
    #   Each drive builds koch too, which has one cache in its checkout.
    let root = createTempDir("delegations_", "_caches")
    defer: removeDir(root)
    const directories = ["contributor/ronri/one", "contributor/ronri/two"]
    for directory in directories:
      root.writeInto(directory & "/tools/page.nim", "discard\n")
      root.writeInto(directory & "/" & FILE_SCRIPT, """
import std/[os, osproc, sequtils, strutils]
writeFile("caches.txt", ["XDG_CACHE_HOME", "KOCH_CACHE_DIR"].mapIt(getEnv(it)).join("\n"))
writeFile("browsers.txt", getEnv("PLAYWRIGHT_BROWSERS_PATH"))
quit(execCmd("nim c --hints:off --compileOnly tools/page.nim"))
""")
    # Machine of runner names no folder of browsers, and this one can, so test takes that name away.
    let
      variables = ["XDG_CACHE_HOME", "KOCH_CACHE_DIR", "PLAYWRIGHT_BROWSERS_PATH"]
      before = variables.mapIt((it, existsEnv(it), getEnv(it)))
    defer:
      for (name, is_set, value) in before:
        if is_set: putEnv(name, value) else: delEnv(name)
    for name in variables: delEnv(name)
    putEnv("XDG_CACHE_HOME", root / "given")
    check root.runDrives(directories.mapIt(Target(directory: it))).len == 0
    for directory in directories:
      let own = root / directory / "nimcache" / "drive"
      check readFile(root / directory / "caches.txt").splitLines == [own, own / "koch"]
      check fileExists(own / "nim" / "page_d" / "page.json")  # Nim itself built there.
      check readFile(root / directory / "browsers.txt") == root / "given" / "ms-playwright"

    # Drive by itself meets no other one, so it keeps warm caches of machine.
    check root.runDrives([Target(directory: directories[0])]).len == 0
    check readFile(root / directories[0] / "caches.txt").splitLines == [root / "given", ""]


  test "IX.6 program that still writes as its drive ends costs no verdict of any drive":
    # Case as found by review: child of browser wrote to temporary folder as koch removed it.
    #   Removal raised, so finding of drive that failed beside it went too.
    # Child writes by `true`, since `: >` ends `dash` where its folder is gone (#2269).
    #   Nobody then answered `stop`, and this test waited for it until `timeout`.
    let
      root = createTempDir("delegations_", "_leaves")
      temporary = getTempDir()
    defer: removeDir(root)
    const
      leaves = "contributor/ronri/leaves"
      fails = "contributor/ronri/fails"
      rounds = 100
        # Bound rounds until child writes while koch removes its folder.
        #   Held to one core, later round does so in some 8%, and 20 of them failed 3 of 40 runs.
    root.writeInto(leaves & "/" & FILE_SCRIPT, """
import std/[os, osproc]
const LOOP = "i=0; until [ -e stop ] || [ $i -ge 1000000 ]; do i=$((i+1)); " &
  "true > \"$TMPDIR/$((i % 1000))\"; done; : > stopped"
discard startProcess("/bin/sh", args = ["-c", LOOP])
sleep(50)  # Child writes before drive ends, and goes on past it.
""")
    root.writeInto(fails & "/" & FILE_SCRIPT, "quit(3)\n")
    putEnv("TMPDIR", root)  # So folder that stays goes with root.
    defer: putEnv("TMPDIR", temporary)
    for _ in 1..rounds:
      if toSeq(walkDirs(root / "koch_*_run")).len > 0: break
      try:
        check root.runDrives([leaves, fails].mapIt(Target(directory: it))).mapIt(it.path) ==
          [fails & "/" & FILE_SCRIPT]
      finally:  # Writer stops where check fails too, and holds few names and steps in any case.
        const stop = ": > stop; until [ -e stopped ]; do :; done; rm stop stopped"
        check runIn(root / leaves, "timeout", ["60", "sh", "-c", stop]) == 0
    check toSeq(walkDirs(root / "koch_*_run")).len > 0  # Folder did stay, so child wrote in time.


  test "each project whose drive runs alone stands in tree and has drive":
    for directory in DRIVES_ALONE:
      checkpoint directory
      check "of \"drive\"" in readFile(ROOT / directory / FILE_SCRIPT)


  test "IX.6 test files at once each write temporary files to folder of their own":
    # Both files write one name, and read it once each saw mark of other one.
    #   In one folder, name holds text of last writer, so one file at least reads wrong text.
    let root = createTempDir("delegations_", "_temporary")
    defer: removeDir(root)
    const directory = "contributor/ronri/names"
    for (name, other) in [("one", "two"), ("two", "one")]:
      root.writeInto(directory & "/tests/test_" & name & ".nim", HEADER & """
import std/os
writeFile(getTempDir() / "fixed.txt", "NAME")
writeFile("NAME.folder", getTempDir())
for _ in 1..POLLS:
  if fileExists("OTHER.folder"): break
  sleep(50)
doAssert fileExists("OTHER.folder")
doAssert readFile(getTempDir() / "fixed.txt") == "NAME"
""".multiReplace(("NAME", name), ("OTHER", other), ("POLLS", $COUNT_POLLS)))
    check runTests(root, [Target(directory: directory)]).len == 0
    let folders = ["one", "two"].mapIt(readFile(root / directory / it & ".folder"))
    check folders[0] != folders[1]
    check folders.allIt(not dirExists(it))  # folder of file that passed goes


  test "IX.6 project's own subcommand runs through its build script, and its exit becomes finding":
    # `head` stands for every subcommand koch reaches.
    #   Build script is compiled in project directory, with verb as its one argument.
    #   Exit other than 0 is named against build script.
    let root = createTempDir("delegations_", "_verb")
    defer: removeDir(root)
    root.writeInto(
      "contributor/ronri/lags/" & FILE_SCRIPT,
      "import std/os\n" &
      "case paramStr(1)\n" &
      "of \"" & SUBCOMMAND_HEAD & "\": quit(\"pin `a` lags reference `b`\", 1)\n" &
      "else: quit(2)\n",
    )
    let found = runHead(root, [Target(directory: "contributor/ronri/lags")])
    check found.len == 1  # reference moved
    check found[0].path == "contributor/ronri/lags/" & FILE_SCRIPT
    check found[0].brief.endsWith("got exit `1`")  # subcommand's own code, unchanged
    check found.anyIt(it.rule == "koch.project-subcommand")
    check dirExists(root / "contributor/ronri/lags/nimcache/tools")  # shared with no checkout
    check runHead(root, newSeq[Target]()).len == 0  # no project carries subcommand


  test "IX.6 named toolchain is what runs, never whatever PATH holds":
    # Pin resolution hands each project its own compiler.
    #   Runner must use it rather than falling back, or two projects on two pins would silently
    #       share one.
    check pathNim("") == findExe("nim")  # empty names PATH, as CI installs per job
    check pathNim("/c/2.2.6/bin") == "/c/2.2.6/bin" / "nim"
    check pathTool("/c/2.2.6/bin", "testament") == "/c/2.2.6/bin" / "testament"
    check pathTool("", "atlas") == "atlas"  # bare name, resolved through PATH
    # Absent tool falls back to PATH rather than raising.
    #   Tools Nim's own `koch` builds move between versions.
    #   PATH tool still works while announcing its own mismatch.
    check toolIn("/c/2.2.6/bin", "atlas") == "atlas"  # nothing at that path
    check toolIn("", "atlas") == "atlas"


  test "IX.6 toolchain leads child's PATH, since tools resolve each other through it":
    let root = createTempDir("delegations_", "_env")
    defer: removeDir(root)
    # Atlas reads `nim` from PATH rather than from beside itself.
    #   So naming binary alone leaves it reading whatever machine happens to hold.
    let bin = root / "bin"
    createDir(bin)
    writeFile(bin / "sh", "")  # any entry; PATH is read, not this file
    check runIn(root, "sh", ["-c", "case \"$PATH\" in " & bin & ":*) exit 0;; esac; exit 1"],
      bin) == 0  # toolchain leads
    check runIn(root, "sh", ["-c", "test -n \"$PATH\""]) == 0  # empty bin inherits

## Replicate Article IX.6 for project runner: real testament, real exit codes.

{.experimental: "strictFuncs".}

import std/[json, os, sequtils, strutils, tempfiles, unittest]
import ../../src/[findings, font_stacks, projects]
import ./fixtures


const HEADER = "discard \"\"\"\naction: run\ncmd: \"nim c --hints:off $options $file\"\n\"\"\"\n"
  ## Hold testament header of fixture tests.



suite "Article IX":
  test "IX.6 processes run in directory and report exit code":
    let root = createTempDir("delegations_", "_run")
    defer: removeDir(root)
    check runIn(root, "true", []) == 0  # success
    check runIn(root, "false", []) == 1  # failure


  test "declared packages are read as lines, and only bare names count":
    # `system` verb's contract is one bare name per line.
    #   Only other thing reaching that stream is compiler complaining.
    #     Complaint always spells position before its message.
    #   So line carrying whitespace is dropped rather than installed.
    let root = createTempDir("delegations_", "_lines")
    defer: removeDir(root)
    check linesIn(root, "printf", ["curl\ncoreutils\n"]).lines == @["curl", "coreutils"]
    check linesIn(root, "printf", ["curl\n\n\ncoreutils\n"]).lines == @["curl", "coreutils"]
    check linesIn(root, "printf", ["b.nim(3, 5) Warning: x\ncurl\n"]).lines == @["curl"]
    check linesIn(root, "printf", [""]).lines.len == 0  # verb printing nothing declares nothing
    check linesIn(root, "false", []) ==
      (lines: newSeq[string](), code: 1, failure: "")  # verb that failed contributes nothing
    check linesIn(root, "sh", ["-c", "echo curl; echo a >&2; echo b >&2; exit 2"]) ==
      (lines: newSeq[string](), code: 2, failure: "b")  # exit and last line of stderr, kept


  test "driver that fails is finding naming it, and each other driver still declares (#934)":
    # Case as found (#934): driver of lojban_tagger imported package through `tools/lists.nim`.
    #   So it failed to compile before Atlas restored any.
    #   `koch list-packages` printed nothing and exited 0.
    #   Stub stopped later at `protoc: not found`.
    #   Domain: driver that prints, and driver compiler refuses.
    #     Domain also holds verb that exits other than 0, and verb that prints nothing.
    let root = createTempDir("delegations_", "_system")
    defer: removeDir(root)
    const verb = "import std/os\nif paramStr(1) == \"" & VERB_SYSTEM & "\": "
    root.writeInto("contributor/ronri/prints/" & FILE_DRIVER, verb & "echo \"curl\"\n")
    root.writeInto(
      "contributor/ronri/imports/" & FILE_DRIVER, "import lists_absent\n" & verb & "echo \"git\"\n"
    )
    root.writeInto("contributor/ronri/refuses/" & FILE_DRIVER, verb & "quit(3)\n")
    root.writeInto("contributor/ronri/quiet/" & FILE_DRIVER, verb & "discard\n")
    let (packages, failed) = packagesSystem(
      root,
      ["prints", "imports", "refuses", "quiet"].mapIt(Target(directory: "contributor/ronri/" & it)),
    )
    check packages == @["curl"]  # each driver that runs declares its own
    check failed.mapIt(it.path) == @[
      "contributor/ronri/imports/" & FILE_DRIVER, "contributor/ronri/refuses/" & FILE_DRIVER,
    ]  # driver that runs and prints nothing fails nothing
    check "got exit `1`" in failed[0].brief  # compiler refused driver
    check failed.anyIt(it.rule == "koch.system-packages")
    check "lists_absent" in failed[0].brief  # last line of its stderr, which says why
    check "got exit `1`" in failed[1].brief  # `nim r` gives 1 for each code of verb but 0


  test "IX.6 testament drives each project and reports failures":
    let root = createTempDir("delegations_", "_projects")
    defer: removeDir(root)
    root.writeInto("contributor/ronri/pass/tests/tok.nim", HEADER & "doAssert 1 == 1\n")
    root.writeInto("contributor/ronri/fail/tests/tbad.nim", HEADER & "doAssert 1 == 2\n")
    # Empty `bin` names compiler on PATH, which is what CI already installs per job.
    let
      pass = Target(directory: "contributor/ronri/pass")
      fail = Target(directory: "contributor/ronri/fail")
      found = runTests(root, [pass, fail])
    check found.len == 1  # one finding: passing project clean
    check found[0].path == "contributor/ronri/fail/tests"  # failing named
    check found[0].brief.endsWith("got exit `1`")  # testament exits 1 on failure
    check found.anyIt(it.rule == "koch.testament")


  test "IX.6 project's own verb runs through its driver, and its exit becomes finding":
    # `head` stands for every verb koch reaches.
    #   Driver is compiled in project directory, with verb as its one argument.
    #   Exit other than 0 is named against driver.
    let root = createTempDir("delegations_", "_verb")
    defer: removeDir(root)
    root.writeInto(
      "contributor/ronri/lags/" & FILE_DRIVER,
      "import std/os\n" &
      "case paramStr(1)\n" &
      "of \"" & VERB_HEAD & "\": quit(\"pin `a` lags reference `b`\", 1)\n" &
      "else: quit(2)\n",
    )
    let found = runHead(root, [Target(directory: "contributor/ronri/lags")])
    check found.len == 1  # reference moved
    check found[0].path == "contributor/ronri/lags/" & FILE_DRIVER
    check found[0].brief.endsWith("got exit `1`")  # verb's own code, unchanged
    check found.anyIt(it.rule == "koch.project-verb")
    check runHead(root, newSeq[Target]()).len == 0  # no project carries verb


  test "drive writes control page before verb, then judges what verb leaves (font_stacks.nim)":
    # Driver reads control page, so it fails where page stands nowhere yet. Plan file picks what
    #   verb leaves, so one driver, compiled once, serves every case.
    let root = createTempDir("delegations_", "_drive")
    defer: removeDir(root)
    let directory = "contributor/ronri/pages"
    root.writeInto(directory & "/" & FILE_DRIVER, """
import std/[os, strutils]
if paramStr(1) != "drive": quit(2)
let plan = readFile("plan.txt").strip
discard readFile("build" / "font-faces" / "control.html")
if plan == "fail": quit(1)
if plan != "none":
  writeFile("build" / "font-faces" / "written.json", readFile("written_" & plan & ".json"))
""")
    proc writeWritten(name: string; skipped, dropped: openArray[int] = []) =
      ## Write control page as collector leaves it, each place in run of its own, but `skipped`:
      ##   ASCII digit of numeral's value, then numeral, but digit of each numeral in `dropped`.
      var runs = newJArray()
      for index, (codepoint, place) in NUMERALS_CONTROL:
        if codepoint in skipped: continue
        let codepoints = if codepoint in dropped: @[codepoint] else: @[ord('1') + index, codepoint]
        runs.add %*{"element": place, "stack": "serif", "weight": 400, "codepoints": codepoints}
      root.writeInto(directory & "/written_" & name & ".json",
        $(%*{"control": {"runs": runs, "declared": [], "refused": []}}))
    writeWritten("all", [])
    writeWritten("skip", [0x4E09])
    writeWritten("drop", dropped = [0x4E09])
    let pages = Target(directory: directory)

    root.writeInto(directory & "/plan.txt", "none")
    let missing = runDriven(root, [pages], [directory])
    check missing.len == 1  # verb wrote no file
    check missing[0].path == directory / DIRECTORY_FONT_FACES / FILE_WRITTEN
    check fileExists(root / directory / DIRECTORY_FONT_FACES / FILE_CONTROL)
    root.writeInto(directory & "/plan.txt", "all")
    check runDriven(root, [pages], [directory]).len == 0  # each string collected whole
    check fileExists(root / directory / DIRECTORY_FONT_FACES / FILE_FOUND)
    root.writeInto(directory & "/plan.txt", "skip")
    let skipped = runDriven(root, [pages], [directory])
    check skipped.len == 1
    check "`U+4E09` in `::before` uncollected" in skipped[0].brief
    root.writeInto(directory & "/plan.txt", "drop")
    let dropped = runDriven(root, [pages], [directory])
    check dropped.len == 1  # digit beside numeral, which `found.json` never holds (#822)
    check "`U+0033` in `::before` unwritten" in dropped[0].brief
    root.writeInto(directory & "/plan.txt", "fail")
    let failed = runDriven(root, [pages], [directory])
    check failed.len == 1  # verb's own exit, and no verdict over file it left before
    check failed[0].path == directory & "/" & FILE_DRIVER


  test "drive of project with no page runs verb alone, and judges no font face":
    # Verb of `tsicrepu` hears recordings, so no `written.json` can stand (#1588).
    let root = createTempDir("delegations_", "_drive_bare")
    defer: removeDir(root)
    let
      directory = "contributor/ronri/bare"
      bare = Target(directory: directory)
      other = "contributor/ronri/pages"  # project with pages beside it
    root.writeInto(directory & "/" & FILE_DRIVER, """
import std/[os, strutils]
if paramStr(1) != "drive": quit(2)
writeFile("ran.txt", "")
quit(readFile("exit.txt").strip.parseInt)
""")
    root.writeInto(directory & "/exit.txt", "0")
    check runDriven(root, [bare], [other]).len == 0  # no page, so no file is asked for
    check fileExists(root / directory / "ran.txt")  # verb itself ran
    check not dirExists(root / directory / DIRECTORY_FONT_FACES)  # nothing reads control page
    check runDriven(root, [bare], [directory]).mapIt(it.rule) == @["koch.written-font-faces"]
    root.writeInto(directory & "/exit.txt", "3")
    let failed = runDriven(root, [bare], [other])
    check failed.len == 1  # verb's own exit still counts
    check failed[0].path == directory & "/" & FILE_DRIVER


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

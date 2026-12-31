discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Verify that finding of each wrong argument marks it, and says what to write in its place.
##   Last test runs terminal program itself, since finding is worth nothing where nobody prints it.
##     Cost: it compiles that program, on small sheet.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[
  options, os, osproc, sequtils, streams, strformat, strutils, tempfiles, unicode, unittest
]

import crier

import ../app/[
  options as asked,
  refusals,
  settings_terminal,
]
import ./command_lines


const  #  Locate terminal program, and write what findings of few arguments say.
  PATH_TERMINAL = currentSourcePath().parentDir.parentDir / "app" / "terminal.nim"
  FINDINGS = [
    (
      "lac",
      "<command line>:1:1: works.argument: actual=\"lac\" " &
      "message=\"program takes options alone\" help=\"write `--work:lace`\"",
    ),
    (
      "--colour",
      "<command line>:1:1: works.option-name: actual=\"--colour\" " &
      "expect=\"--work, --fault, --rounds, --texts, --picture, --form, " &
      "--settings, " &
      "--help\" " &
      "message=\"no option has this name\" help=\"leave it out\"",
    ),
    (
      "--rounds:0",
      "<command line>:1:10: works.option-value: actual=\"0\" expect=\"1 to 100000\" " &
      "message=\"option takes other values\" " &
      "help=\"leave `--rounds` out to run 60 rounds\"",
    ),
    (
      "--picture:yes",
      "<command line>:1:11: works.option-value: actual=\"yes\" " &
      "message=\"option takes no value\" help=\"write `--picture`\"",
    ),
    ("--settings",
      "<command line>:1:11: works.option-value: actual=\"\" expect=\"<file>\" " &
      "message=\"option takes other values\" help=\"leave `--settings` out to read no file\""),
  ]
    ## Hold line of finding for each reason, whole, so that no part of it can go unseen.
  PROPOSALS = [
    ("-work:lace", "--work:lace"),  # Dash, value and letters that person meant stay.
    ("work=lace", "--work:lace"),
    ("--Work:lace", "--work:lace"),
    ("--wrok:lace", "--work:lace"),  # Two letters changed places.
    ("--work:lcae", "--work:lace"),
    ("--wrko:nothing", "--work:<name>"),  # Option takes no such value.
    ("-h", "--help"),  # Letters that open name stand for it.
    ("help", "--help"),
    ("texts", "--work:texts"),  # Word with no dash is value first.
    ("--work:lxe", ""),  # Two letters differ, which is over half of three.
    ("--work:attrxyzor", ""),  # Three letters differ, which is one too many in any name.
    ("--work:lace,julia", ""),
    ("--colour", ""),
  ]
    ## Hold argument that each wrong one leads to, empty where finding names none.


func proposed(notice: Notice): string =
  ## Read argument that help of finding says to write, empty where it names none.
  if not notice.help.startsWith("write `"): return ""
  notice.help["write `".len..^2]


proc ran(program: string, arguments: openArray[string]): tuple[output, errors: string, code: int] =
  ## Run program, and give what it printed on each stream, and its exit code.
  let process = startProcess(program, args = arguments, options = {})  # Streams apart.
  defer: process.close
  result.output = process.outputStream.readAll
  result.errors = process.errorStream.readAll
  result.code = process.waitForExit



suite "Refusals":
  test "marker of finding stands under part of command line that is wrong":
    for line in linesRandom():
      let arguments = line.mapIt(it.argument)
      for refusal in arguments.readAsk.refused:
        let notice = refusal.toNotice(arguments)
        checkpoint "Finding `" & notice.brief & "` of `" & arguments.join(" ") & "`."
        check notice.source == some(arguments.join(" "))
        check notice.source.get.runeSubStr(notice.column - 1, notice.span) == refusal.actual
        check notice.actual == some(refusal.actual)


  test "program takes each argument that finding says to write":
    var count = 0
    for argument in ARGUMENTS_WRONG:
      let proposed = readAsk([argument]).refused[0].toNotice([argument]).proposed
      if proposed.len == 0 or '<' in proposed: continue  # Option whose value person gives.
      inc count
      checkpoint "Finding of `" & argument & "` says to write `" & proposed & "`."
      check readAsk([proposed]).refused.len == 0
    check count > 5


  test "finding says what is wrong, what is right, and what to write":
    for (argument, expected) in FINDINGS:
      let refused = readAsk([argument]).refused
      check refused.len == 1
      check refused[0].toNotice([argument]).render(crier.Form.Line) == expected


  test "finding quotes line of settings that nobody can read, and names file that is not there":
    let
      unread = Unread(line: 4, words: "An amount is a number, as 2.5.", source: "  (turn x)")
      notice = unread.toNotice("my.nif")
    check notice.render(crier.Form.Line) == "my.nif:4: works.settings: " &
      "message=\"an amount is a number, as 2.5\" help=\"mend it, or save file from page once more\""
    check notice.source == some("  (turn x)")
    check Unread(words: "No file stands there.").toNotice("my.nif").render(crier.Form.Line) ==
      "my.nif: works.settings: message=\"no file stands there\" help=\"name file that page saved\""


  test "finding proposes what person most likely meant":
    for (argument, expected) in PROPOSALS:
      let refused = readAsk([argument]).refused
      checkpoint "Argument `" & argument & "`."
      check refused.len == 1
      check refused[0].toNotice([argument]).proposed == expected


  test "person forces either form of finding, and stream decides where they do not":
    check none(Layout).toForm.isNone
    check some(Layout.Line).toForm == some(crier.Form.Line)
    check some(Layout.Terminal).toForm == some(crier.Form.Terminal)


  test "name that lacks one letter leads to option that person meant":
    for flag in [Flag.Works, Flag.Fault]:
      for name in flag.names:
        for at in 0..<name.len:
          let
            argument = flag.spelled(name[0..<at] & name[at+1..^1])
            refused = readAsk([argument]).refused
          check refused.len == 1
          check refused[0].toNotice([argument]).proposed == flag.spelled(name)
    for flag in Flag:
      let argument = flag.spelled("lace")[0..^6] & "s"  # Letter too many.
      check readAsk([argument]).refused[0].toNotice([argument]).proposed == flag.spelled


  test "terminal program prints finding for each wrong argument, and runs nothing":
    let folder = createTempDir("teacher_refusals_", "")
    defer: removeDir(folder)
    let
      program = folder / "works"
      (output, code) = execCmdEx("nim c --hints:off -d:works.side=128 " &
        &"--nimcache:{folder}/cache -o:{program} {PATH_TERMINAL}")
      wrong = ["--work:lac", "--rounds:3", "--colour"]
    doAssert code == 0, &"Terminal program should compile; got `{output}`."

    # Read findings as pipe takes them, then as person forces them.
    let piped = program.ran(wrong)
    check piped.code == 2
    check piped.output.len == 0
    let lines = piped.errors.strip.splitLines
    check lines.len == 3  # Both findings, and line that names help.
    for at, refusal in wrong.readAsk.refused:
      check lines[at] == refusal.toNotice(wrong).render(crier.Form.Line)
    check "help: write `--work:lace`" in program.ran(@wrong & "--form:terminal").errors

    # Name file of settings that nobody can read, and then one that program runs.
    let path_settings = folder / "teacher.nif.txt"
    writeFile(path_settings, "(teacher 1\n  (turn 9)\n)\n")
    let settings_broken = program.ran(["--settings:" & path_settings])
    check settings_broken.code == 2 and settings_broken.output.len == 0
    check settings_broken.errors.startsWith(path_settings & ":2: works.settings: ")
    check settings_broken.errors.strip.endsWith("Refused: line 2 of `" & path_settings & "`.")
    writeFile(path_settings, "(teacher 1 (picture lace) (copied on) (blurred on))")
    let settings_right = program.ran(["--settings:" & path_settings, "--rounds:3", "--fault:grown"])
    check settings_right.code == 0 and "Copied, Grown:\nLace " in settings_right.output
    check "Lean" notin settings_right.output
    check settings_right.errors == "Left out, since page alone has them: blurred.\n"

    # Run program with right arguments, so refusal is not all that it does.
    let right = program.ran(["--work:lace", "--rounds:3"])
    check right.code == 0
    check "Lace       Lean" in right.output
    check "This build counts no blocks." in right.output
    check program.ran(["--help"]) == (usage(), "", 0)

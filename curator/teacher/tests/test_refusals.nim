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
]
import ./command_lines


const PATH_TERMINAL = currentSourcePath().parentDir.parentDir / "app" / "terminal.nim"
  ## Locate terminal program.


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


  test "name that lacks one letter leads to option that person meant":
    for setting in [Setting.Works, Setting.Fault]:
      for name in setting.names:
        for at in 0..<name.len:
          let
            argument = setting.spelled(name[0..<at] & name[at+1..^1])
            refused = readAsk([argument]).refused
          check refused.len == 1
          check refused[0].toNotice([argument]).proposed == setting.spelled(name)
    for setting in Setting:
      let argument = setting.spelled("lace")[0..^6] & "s"  # Letter too many.
      check readAsk([argument]).refused[0].toNotice([argument]).proposed == setting.spelled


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

    # Run program with right arguments, so refusal is not all that it does.
    let right = program.ran(["--work:lace", "--rounds:3"])
    check right.code == 0
    check "Lace       Lean" in right.output
    check "This build counts no blocks." in right.output
    check program.ran(["--help"]) == (usage(), "", 0)

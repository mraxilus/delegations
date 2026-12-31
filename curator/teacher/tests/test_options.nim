discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Verify that terminal program takes each right option, and refuses each wrong argument once.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils, unicode, unittest]

import ../app/options as asked
import ../src/works
import ./command_lines

const WIDTH_TERMINAL = 80  ## Count runes that narrow terminal shows in one line.



suite "Options":
  test "each right value is taken, in any case":
    for flag, argument in argumentsRight():
      checkpoint "Argument `" & argument & "`."
      let (ask, refused) = readAsk([argument])
      check refused.len == 0

      func isGiven(value: string): bool = cmpIgnoreCase(flag.spelled(value), argument) == 0
        ## Tell whether argument gives value.

      case flag
      of Flag.Works:
        for work in Work: check (work in ask.works) == isGiven($work)
      of Flag.Fault:
        for fault in FAULTS_WORK:
          check (fault in ask.faults) == (isGiven($fault) or isGiven("all"))
        check ask.is_each == isGiven("each")
      of Flag.Report: check ask.layout.isSome and isGiven($ask.layout.get)
      of Flag.Rounds: check isGiven($ask.rounds)
      of Flag.Texts: check isGiven($ask.texts)
      of Flag.Picture: check ask.has_picture
      of Flag.Kept: check isGiven(ask.path_settings)  # File of settings.
      of Flag.Help: check ask.has_help


  test "each count at either end is taken":
    for argument in ["--rounds:1", "--rounds:100000", "--texts:100", "--texts:33333"]:
      check readAsk([argument]).refused.len == 0


  test "empty command line runs every work with no fault":
    let (ask, refused) = readAsk([])
    check refused.len == 0
    check ask.works == {Work.low..Work.high}
    check ask.faults == {}
    check ask.stacks == @[Faults({})]
    check ask.texts == TEXTS_LIVE
    check ask.rounds == 60
    check not ask.has_picture
    check ask.path_settings.len == 0
    check ask.layout.isNone
    check not ask.has_help


  test "later option of one name wins":
    let (ask, refused) = readAsk(["--work:lace", "--rounds:7", "--work:texts", "--rounds:9"])
    check refused.len == 0
    check ask.works == {Work.Texts}
    check ask.rounds == 9


  test "faults add up, and `each` runs each other fault on top of them":
    let (ask, refused) = readAsk(["--fault:copied", "--fault:overrun", "--fault:copied"])
    check refused.len == 0
    check ask.faults == {Fault.Copied, Fault.Overrun}
    check ask.stacks == @[ask.faults]
    let runs = readAsk(["--fault:copied", "--fault:each", "--fault:overrun"]).ask.stacks
    check runs[0] == ask.faults
    check runs.len == 1 + (FAULTS_WORK - ask.faults).card
    for i, fault in toSeq(FAULTS_WORK - ask.faults): check runs[i+1] == ask.faults + {fault}
    check readAsk(["--fault:all", "--fault:each"]).ask.stacks == @[FAULTS_WORK]


  test "each wrong argument is refused once, in order, and right ones beside it are taken":
    for line in linesRandom():
      let
        arguments = line.mapIt(it.argument)
        (ask, refused) = arguments.readAsk
        (ask_right, refused_right) = line.filterIt(it.is_right).mapIt(it.argument).readAsk
      checkpoint "Command line `" & arguments.join(" ") & "`."
      check refused_right.len == 0
      check refused.mapIt(it.argument) == toSeq(0..<line.len).filterIt(not line[it].is_right)
      check ask == ask_right


  test "refusal holds part of argument that is wrong":
    for argument in ARGUMENTS_WRONG:
      let (_, refused) = readAsk([argument])
      checkpoint "Argument `" & argument & "`."
      check refused.len == 1
      check argument.runeSubStr(refused[0].column, refused[0].actual.runeLen) == refused[0].actual
      check refused[0].flag.isSome == (refused[0].reason == Reason.Value)


  test "usage names each option and each value, in lines that narrow terminal shows whole":
    let words = strutils.splitWhitespace(usage()).mapIt(it.strip(chars = {',', ';'}))
    for flag in Flag:
      check flag.spelled in words
      for name in flag.names: check name in words
    for line in usage().splitLines: check line.runeLen <= WIDTH_TERMINAL

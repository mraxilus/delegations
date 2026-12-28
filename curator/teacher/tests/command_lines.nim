## Hold command lines that suites of options and of their findings both read.
##   Right values come from table of options itself, so new option is tested once it stands there.

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils]

import ../app/options as asked


const  #  Fix samples, and arguments that no option takes.
  LINES_RANDOM = 2_000  ## Count random command lines.
  ARGUMENTS_MAX = 6  ## Bound arguments of one command line.
  ARGUMENTS_WRONG* = [
    "", "-", "--", "lace", "la ce", "-w", "-work:lace", "--colour", "--Work:lace", "--work",
    "--work:", "--work:lac", "--work:lace ", "--fault:laidout", "--rounds:0", "--rounds:100001",
    "--rounds:9x", "--rounds:99999999999999999999", "--texts:99", "--texts:33334", "--picture:yes",
    "--help:me", "--form:both", "𝟎", "--work:κέντημα", "--κέντημα:lace", "--fault:\t",
    "--fault:lean", "--fault:copied,built",
  ]
    ## Hold arguments that program refuses: each kind of mistake, and letters of more bytes.


randomize(0)


iterator argumentsRight*(): (Setting, string) =
  ## Yield each value of each option as person writes it; ends of range stand for counts.
  for setting in Setting:
    for name in setting.names:
      yield (setting, setting.spelled(name))
      yield (setting, setting.spelled(name.toUpperAscii))
    if setting.counts.isSome:
      yield (setting, setting.spelled($setting.counts.get.a))
      yield (setting, setting.spelled($setting.counts.get.b))
    if OPTIONS[setting].value.len == 0: yield (setting, setting.spelled)


iterator linesRandom*(): seq[tuple[argument: string, is_right: bool]] =
  ## Yield command lines whose arguments are right or wrong at random, empty line among them.
  let right = argumentsRight.toSeq
  for _ in 0..<LINES_RANDOM:
    var line: seq[tuple[argument: string, is_right: bool]]
    for _ in 0..<rand(ARGUMENTS_MAX):
      let is_right = rand(1) == 0
      line.add ((if is_right: right.sample[1] else: ARGUMENTS_WRONG.sample), is_right)
    yield line

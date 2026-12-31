## Hold reader of file of settings to its table: each value, each line refused, and what it never
##     names.
##   `test_suggester.nim` holds that `suggester` takes these values, and after which variable.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils, unittest]

import ../../app/settings
import ../../src/rictadni/suggestions as asked


const  #  Name file of suite, and what no file gives.
  PATH = "settings.nif"  ## Name file, which opens each problem.
  NAMES_REFUSED = [
    "credential", "key_api", "RICTADNI_API_KEY", "endpoint", "workspace", "index", "page", "path",
  ]
    ## Hold names of what sends text or credential to other place, or reads other file.


func toFile(lines: varargs[string]): string = "(rictadni 1\n" & lines.join("\n") & "\n)\n"
  ## Write file of settings with these lines, first of them on line 2.


func values(text: string): array[Setting, Option[string]] =
  ## Read values of file that has no problem.
  let kept = text.readKept(PATH)
  doAssert kept.problems.len == 0, "File should read whole; got `" & kept.problems.join & "`."
  kept.values



suite "Internal: Settings":
  test "each value of each setting reads back alone, and others stay without value":
    var pairs: seq[(Setting, string, string)]  # Setting, its text in file, and its value.
    for service in asked.Service: pairs.add (Setting.Service, $service, $service)
    for effort in asked.Effort: pairs.add (Setting.Effort, $effort, $effort)
    for port in [1, 80, PORT_SERVED_DEFAULT, PORT_MAX]: pairs.add (Setting.Port, $port, $port)
    for model in ["claude-opus-5-5", "anthropic/claude-opus-5.5", "a b", "x".repeat(200)]:
      pairs.add (Setting.Model, "\"" & model & "\"", model)
    for (setting, text, value) in pairs:
      checkpoint $setting & " " & text
      var expected: array[Setting, Option[string]]
      expected[setting] = some(value)
      check toFile("(" & $setting & " " & text & ")").values == expected


  test "file reads its settings in any order, with comment beside each and key among them":
    let expected = [some("chat"), some("a"), some("low"), some("9000")]
    check toFile("(port 9000)  # mine #", "# above #", "(effort low)", "(model \"a\")",
        "(service chat)").values == expected
    check toFile("(service chat)(model \"a\")(effort low)(port 9000)",
        "(key \"Alt+E\" (effort high))").values == expected  # key acts on page alone


  test "file that lacks setting, or leaves its model empty, gives it no value":
    let nothing = default(array[Setting, Option[string]])
    check toFile().values == nothing
    check toFile("(model \"\")").values == nothing  # so model is that of service


  test "file names no credential, no endpoint, no workspace and no path":
    for name in NAMES_REFUSED:
      checkpoint name
      let kept = toFile("(effort low)", "(" & name & " \"x\")").readKept(PATH)
      check kept.problems.len == 1 and kept.problems[0].startsWith(PATH & ":3: ")
      check kept.values.allIt(it.isNone)  # so no run goes on with half of file


  test "each line that reader cannot take is named by its place and as it stands, in order":
    let kept = toFile("(effort huge)", "(port 0)", "  (port 65536)", "(service)", "(model a b)",
        "(effort flip)", "(port +1)", "(model \"" & "x".repeat(201) & "\")").readKept(PATH)
    check kept.problems.len == 8
    for k, problem in kept.problems: check problem.startsWith(PATH & ":" & $(k + 2) & ": ")
    check kept.problems[0] == PATH & ":2: This takes one of these: low, medium, high, xhigh, " &
        "max. Line is `(effort huge)`."
    check kept.problems[2].endsWith("Line is `(port 65536)`.")


  test "text with no list of rictadni, or with one that nobody closed, is refused":
    for text in ["", "\n", "effort low", "(teacher 1 (effort low))", "(rictadni 1 (effort low)"]:
      checkpoint text
      let kept = text.readKept(PATH)
      check kept.problems.len == 1 and kept.problems[0].startsWith(PATH & ":")
      check kept.values.allIt(it.isNone)

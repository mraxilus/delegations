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


func values(text: string): array[Action, Option[string]] =
  ## Read values of file that has no problem.
  let kept = text.readKept(PATH)
  doAssert kept.problems.len == 0, "File should read whole; got `" & kept.problems.join & "`."
  kept.values



func initValues(service, model, effort, port: string): array[Action, Option[string]] =
  ## Hold value of each setting that `suggester` reads, and none of any other.
  result[Action.Service] = some(service)
  result[Action.Model] = some(model)
  result[Action.Effort] = some(effort)
  result[Action.Port] = some(port)



suite "Internal: Settings":
  test "each value of each setting reads back alone, and others stay without value":
    var pairs: seq[(Action, string, string)]  # Setting, its text in file, and its value.
    for service in asked.Service: pairs.add (Action.Service, $service, $service)
    for effort in asked.Effort: pairs.add (Action.Effort, $effort, $effort)
    for port in [1, 80, PORT_SERVED_DEFAULT, PORT_MAX]: pairs.add (Action.Port, $port, $port)
    for model in ["claude-opus-5-5", "anthropic/claude-opus-5.5", "a b", "x".repeat(200)]:
      pairs.add (Action.Model, "\"" & model & "\"", model)
    for (setting, text, value) in pairs:
      checkpoint $setting & " " & text
      var expected: array[Action, Option[string]]
      expected[setting] = some(value)
      check toFile("(" & $setting & " " & text & ")").values == expected


  test "file reads its settings in any order, with comment beside each and key among them":
    let expected = initValues("chat", "a", "low", "9000")
    check toFile("(port 9000)  # mine #", "# above #", "(effort low)", "(model \"a\")",
        "(service chat)").values == expected
    check toFile("(service chat)(model \"a\")(effort low)(port 9000)",
        "(key \"Alt+E\" (effort high))").values == expected  # key acts on page alone


  test "`suggester` reads file that page gives, though page has settings and keys of its own":
    var expected: array[Action, Option[string]]
    (expected[Action.Times], expected[Action.Lines]) = (some("off"), some("wrap"))
    check TEXT_FIRST.values == expected  # so its own first values still count
    let written = TEXT_FIRST.withSettings(ROOT, initSettings[Action](),
        initSettings[Action]().ran(Action.Effort, [initThing("low")]).state)
    expected[Action.Effort] = some("low")
    check written.values == expected


  test "file holds each setting and no act, since act has no value to keep":
    for action in Action:
      checkpoint $action
      let kept = toFile("(" & $action & (if action.described.kind == Kind.Text: " \"a\")"
        else: ")")).readKept(PATH)
      if action == Action.Model: check kept.problems.len == 0
      else: check kept.problems.len == 1  # setting lacks value there, and act has none


  test "file that lacks setting, or leaves its model empty, gives it no value":
    let nothing = default(array[Action, Option[string]])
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
        "max. Line holds `(effort huge)`."
    check kept.problems[2].endsWith("Line holds `(port 65536)`.")


  test "line that file holds and no setting takes stops reader, so none is lost in silence":
    for (text, line) in [
      (toFile("(effort low)  # mine", "(port 80)  # and mine"), 2),  # comment ends at next `#`
      (toFile("(effort low)", "port 80"), 3),  # no brackets
      (toFile("(effort low)") & "(port 80)\n", 4),  # after list of rictadni
      (toFile("(effort low)", "(effort high)"), 3),  # twice, so one of them counts for nothing
      ("(rictadni 12345678901 (effort low))", 1),  # edition past what reader counts
    ]:
      checkpoint text
      let kept = text.readKept(PATH)
      check kept.problems.len > 0
      if kept.problems.len > 0: check kept.problems[0].startsWith(PATH & ":" & $line & ": ")
      check kept.values.allIt(it.isNone)


  test "report quotes node of known setting alone, so it shows no key that person put in file":
    const secret = "sk-ant-secret"
    for text in [
      toFile("(key_api \"" & secret & "\")"), "RICTADNI_API_KEY=" & secret, secret,
      toFile("(effort huge) (key_api \"" & secret & "\")"), "(rictadni 1 (effort low) " & secret,
    ]:
      let problems = text.readKept(PATH).problems
      check problems.len > 0
      check secret notin problems.join("\n")
    check toFile("(key_api 1) (effort huge)").readKept(PATH).problems == [
      PATH & ":2: No action is called `key_api`. Line holds `(effort huge)`.",
      PATH & ":2: This takes one of these: low, medium, high, xhigh, max. Line holds " &
          "`(effort huge)`.",
    ]


  test "report shows no control byte, no long name and no long list, whatever file holds":
    let hostile = toFile("(\e]0;x\a\e[31mred 1)", "(" & "x".repeat(100_000) & " 1)").readKept(PATH)
    check hostile.problems.len == 2
    for problem in hostile.problems:
      check problem.allCharsInSet({' '..'~'} + {'\x80'..'\xFF'})
      check problem.len < 500
    let many = ("(rictadni 1 " & "(".repeat(60_000)).readKept(PATH)  # ends, where each was quoted
    check many.problems.len == 21
    check many.problems[^1] == PATH & ": 119981 more problems."


  test "line keeps its number and its text under each form of line end":
    for ending in ["\n", "\r\n"]:
      check readKept(["(rictadni 1", "(effort huge)", ")"].join(ending), PATH).problems == [PATH &
          ":2: This takes one of these: low, medium, high, xhigh, max. Line holds `(effort huge)`."]


  test "example of `README.md` reads whole, with each value that it shows":
    const readme = staticRead("../../README.md")
    let
      first = readme.find("(rictadni 1\n")
      text = readme[first ..< readme.find("```", first)]
    check text.values == initValues("openrouter", "anthropic/claude-opus-5.5", "high", "9000")


  test "text with no list of rictadni, or with one that nobody closed, is refused":
    for text in ["", "\n", "effort low", "(teacher 1 (effort low))", "(rictadni 1 (effort low)"]:
      checkpoint text
      let kept = text.readKept(PATH)
      check kept.problems.len == 1 and kept.problems[0].startsWith(PATH & ":")
      check kept.values.allIt(it.isNone)

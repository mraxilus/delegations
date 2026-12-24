## Replicate header reading of `headers.nim`: four keys, as testament reads them, refusing others.

{.experimental: "strictFuncs".}

import std/[options, strutils, unittest]
import ../../src/assayer/headers


const  #  Spell parts of header that suite builds.
  QUOTES = "\"\"\""  ## Spell triple quote closing header, and opening it after `discard `.
  OPENING = "discard " & QUOTES  ## Spell line opening header.
  KEYS_GIVEN = [
    ("action", "compile"),
    ("cmd", "\"nim c $options $file\""),
    ("matrix", "\"-d:a; -d:b\""),
    ("targets", "\"js\""),
  ]
    ## Pair each key header may give with value other than its default.


func headed(lines: varargs[string]): string =
  ## Write source whose header holds lines, then one line of code.
  OPENING & "\n" & lines.join("\n") & "\n" & QUOTES & "\necho 1\n"



suite "Headers":
  test "header is text between opening and next triple quote, and none asks for nothing":
    check textHeader(headed("action: run")) == ("\naction: run\n", "")  # text kept whole
    check textHeader("echo 1\n") == ("", "")  # no header
    check textHeader("  " & OPENING & "\n" & QUOTES & "\n") == ("", "")  # indented opening is code
    check textHeader(OPENING & "\nmatrix: '''-d:a'''\n" & QUOTES) == ("\nmatrix: " & QUOTES &
        "-d:a" & QUOTES & "\n", "")  # `'''` reads as triple quote


  test "header opening past its last line, twice, or never closed is refusal":
    let
      past = "\n".repeat(LINE_OPENING_MAX) & OPENING & "\n" & QUOTES & "\n"
      last = "\n".repeat(LINE_OPENING_MAX - 1) & OPENING & "\n" & QUOTES & "\n"
    check past.textHeader.refusal == "header opens on line 11, past line 10"  # line 11
    check last.textHeader.refusal == ""  # line 10 is last line header may open on
    check textHeader(headed("action: run") & OPENING & "\n" & QUOTES).refusal ==
        "header opens twice, again on line 5"  # second opening anywhere
    check textHeader(OPENING & "\naction: run\n").refusal ==
        "header opens on line 1 and never closes"  # no closing quote


  test "absent key takes default of testament, and given key its value, in every combination":
    for subset in 0 ..< 1 shl KEYS_GIVEN.len:
      var lines: seq[string]
      for k, (key, value) in KEYS_GIVEN:
        if (subset and (1 shl k)) != 0: lines.add key & ": " & value
      let
        header = headed(lines).header
        is_given = proc(k: int): bool = (subset and (1 shl k)) != 0
      check header.refusal == ""  # every combination reads
      check header.action == (if is_given(0): Action.Compile else: Action.Run)  # `action`
      check header.command == (if is_given(1): "nim c $options $file" else: COMMAND_DEFAULT)
      check header.matrix == (if is_given(2): @["-d:a", "-d:b"] else: @[""])  # `matrix`
      check header.targets == (if is_given(3): {Target.JavaScript} else: {Target.C})  # `targets`


  test "file opening no header asks for defaults alone":
    let header = "echo 1\n".header
    check header == Header()  # defaults
    check header.matrix == @[""] and header.targets == {Target.C}  # one run, C backend


  test "key normalizes, `target` is alias, and each word of targets adds backend":
    check headed("Action: Reject").header.action == Action.Reject  # case and value normalized
    check headed("tar_gets: \"c js\"").header.targets == {Target.C, Target.JavaScript}
    check headed("target: \"c++ objc\"").header.targets ==
        {Target.CPlusPlus, Target.ObjectiveC}  # alias, and `c++` names C++
    check headed("targets: \"c\"", "target: \"js\"").header.targets ==
        {Target.C, Target.JavaScript}  # both keys add
    check headed("targets: \"\"").header.targets == {Target.C}  # empty value asks default


  test "matrix splits at semicolon, each configuration stripped, empty one kept":
    check headed("matrix: \" -d:a ;-d:b \"").header.matrix == @["-d:a", "-d:b"]  # stripped
    check headed("matrix: \"-d:a;\"").header.matrix == @["-d:a", ""]  # empty kept, as testament
    check headed("matrix: \"\"").header.matrix == @[""]  # one configuration of no options


  test "empty command takes default of testament, under each action":
    # Hold case as found in review of pull request 1649, 2026-12-24.
    #   Empty text stood as command, though `getCmd` of testament takes its default there.
    #   So `compile` passed with nothing compiled, and `reject` failed where testament passes.
    for action in Action:
      let header = headed("action: " & $action, "cmd: \"\"").header
      check header.command == COMMAND_DEFAULT and header.action == action  # as absent key
      check header.refusal == ""  # empty command refuses nothing


  test "key outside four, key given twice, and value testament lacks are refusals":
    check headed("exitcode: 1").header.refusal == "header key `exitcode` is not read; " &
        "assayer reads `action`, `cmd`, `matrix` and `targets`"  # testament honours it
    check headed("output: \"1\"").header.refusal.startsWith("header key `output` is not read")
    check headed("cmd: \"a\"", "CMD: \"b\"").header.refusal ==
        "header gives key `CMD` twice"  # normalized alike
    check headed("action: build").header.refusal ==
        "header action `build` is none of `compile`, `reject` and `run`"
    check headed("targets: \"c wasm\"").header.refusal ==
        "header target `wasm` is none of `c`, `cpp`, `c++`, `objc` and `js`"
    check headed("[section]").header.refusal ==
        "header opens section `[section]`, which testament refuses"  # ends as `reInvalidSpec`
    check headed("--define: x").header.refusal ==
        "header holds option `--define`, which testament refuses"  # ends as `reInvalidSpec`
    check headed("action: : run").header.refusal.startsWith("header does not parse: ")


  test "word names backend as testament names it, case aside, and other word names none":
    check toTarget("c") == some(Target.C)  # C
    check toTarget("cpp") == some(Target.CPlusPlus) and toTarget("c++") == some(Target.CPlusPlus)
    check toTarget("objc") == some(Target.ObjectiveC)  # Objective-C
    check toTarget("JS") == some(Target.JavaScript)  # normalized
    check toTarget("wasm").isNone and toTarget("").isNone  # neither names backend
    for target in Target: check toTarget($target) == some(target)  # round trip of command word


  test "stub shapes of this repository read whole":
    let
      teacher = headed(
        "action: run",
        "cmd: \"nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file\"",
        "matrix: \"-d:teacher.modulus=4\"",
      ).header  # `curator/teacher/tests/test_modulus_4.nim`
      browser = headed(
        "action: run",
        "matrix: \"-d:nimUnittestAbortOnError:on -d:visualiser.history_capacity=4\"",
        "targets: \"js\"",
      ).header  # `contributor/ronri/pga_visualiser/tests/test_4d_browser.nim`
    check teacher.refusal == "" and teacher.matrix == @["-d:teacher.modulus=4"]  # one configuration
    check teacher.command.startsWith("nim c --hints:off")  # command as written
    check browser.command == COMMAND_DEFAULT and browser.targets == {Target.JavaScript}

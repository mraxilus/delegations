## Replicate parser of command line of koch, as subcommands of `koch.nim` read it.
##   Usage of `koch.nim` names each option, and `test_checker.nim` holds usage to dispatch.

{.experimental: "strictFuncs".}

import std/[strutils, unittest]
import ../../src/[command, domains]


const  #  Name each option by what it takes.
  FLAGS_TEXT = {Root, Branch, Base, Beside, FormFinding}  ## List each option that takes text.
  TEXT = "line"  ## Give text that each of them takes, `--form` among them.


func toArgument(flag: Flag): string =
  ## Spell option as command line gives it, with its text where it takes any.
  "--" & $flag & (if flag in FLAGS_TEXT: ":" & TEXT else: "")



suite "Options":
  test "each option sets itself alone":
    for flag in Flag:
      let (options, failure) = ["check", flag.toArgument].parseOptions
      checkpoint $flag
      check failure == "" and options.command == "check" and options.given == {flag}


  test "options stand in any order, and beside each other":
    var arguments = @["check"]
    for flag in Flag: arguments.insert(flag.toArgument, if flag.ord mod 2 == 0: 0 else: 1)
    let (options, failure) = arguments.parseOptions
    check failure == "" and options.command == "check" and options.given == {Flag.low..Flag.high}
    check options.root == TEXT and options.branch == TEXT and options.base == TEXT
    check options.beside == TEXT


  test "root alone has default, which reads as unset":
    let (options, failure) = ["check", "--root:."].parseOptions
    check failure == "" and options.root == "." and options.given == {}


  test "form takes its two names, and no name leaves it unset":
    for form in [FORM_TERMINAL, FORM_LINE]:
      check ["check", "--form:" & form].parseOptions.options.form == form
    check ["check", "--form:"].parseOptions == ["check"].parseOptions



suite "Refusals":
  test "argument that koch does not take is named, as typed":
    # Case: `koch check-files --recnt` printed usage alone, so typo stood unnamed in 50 lines.
    #   Domain: option by two dashes and by one, form by other name, and argument past first.
    for (arguments, named) in [
      (@["check-files", "--recnt"], "`--recnt`"), (@["check-files", "-r"], "`-r`"),
      (@["--recnt", "check-files"], "`--recnt`"),
      (@["check", "--form:json"], "`json` for `--form`"),
      (@["test", "curator/crier", "curator/knower"], "`curator/knower` for `test`"),
    ]:
      checkpoint arguments.join(" ")
      check named in arguments.parseOptions.failure


  test "subcommand of list takes each argument past first":
    for subcommand in ["fetch-assets", "fix", "merges", "roll"]:
      let (options, failure) = [subcommand, "a", "b", "c"].parseOptions
      check failure == "" and options.project == "a" and options.rest == @["b", "c"]


  test "no argument at all is no failure, since usage alone answers it":
    check newSeq[string]().parseOptions.failure == ""
    check newSeq[string]().parseOptions.options.command == ""


  test "subcommand names each option and argument that it does not read, and nothing else":
    # Domain: each set of one option against each set of one flag, then argument beside them.
    for flag in Flag:
      let options = ["check", flag.toArgument].parseOptions.options
      for read in Flag:
        check options.unread({read}) == (if flag == read: @[] else: @["--" & $flag])
      check options.unread({Flag.low..Flag.high}) == newSeq[string]()
    let options = ["fix", "a", "b", "--all"].parseOptions.options
    check options.unread({}) == @["--all", "a", "b"]
    check options.unread({}, has_project = true) == @["--all"]
    check options.unread({All}) == @["a", "b"]


  test "`list-packages` reads options of plan only beside `--costs`, and with no project":
    for (arguments, unread) in {
      @["--root:x", "--form:line"]: @[],
      @["--all"]: @["--all"],
      @["--base:x"]: @["--base"],
      @["--costs", "--all", "--base:x"]: @[],
      @["--costs", "--recent"]: @["--recent"],
      @["contributor/common/tallier"]: @[],
      @["contributor/common/tallier", "--costs"]: @["--costs"],
      @["contributor/common/tallier", "--windows"]: @[],
      @["--windows"]: @["--windows"],  # No one build for Windows serves whole machine.
    }:
      checkpoint arguments.join(" ")
      let options = (@["list-packages"] & arguments).parseOptions.options
      check options.unread(options.flagsPackages, has_project = true) == unread

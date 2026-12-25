## Replicate naming of checks of koch in `checks.nim` header.
##   Id is `koch.` and slug of name, one for each check, apart from every id of knoller
##       (D4 of #1002).

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]
import ../../../knoller/src/knoller
import ../../src/[checks, toolchain]


const  #  Read calls that build finding from tokens of module.
  WORD_FINDING = "finding"  ## Name routine that builds finding.
  FLOOR_CALLS = 200  ## Count calls at least, so that law over them is no empty one.


func callsFinding(source: string): seq[seq[string]] =
  ## Read arguments of each call that builds finding, each as its tokens joined.
  ##   Tokens tell call from comment, and bracket or comma of code from one inside text.
  ##   Form `finding path, 0, text` and form `(path, 0, text).finding` are unread; overseer holds
  ##       none.
  let tokens = source.tokens
  for i in 1 ..< tokens.high:
    let is_call = tokens[i].spelling(source) == WORD_FINDING and
      tokens[i+1].spelling(source) == "(" and tokens[i+1].first == tokens[i].after and
      tokens[i-1].spelling(source) != "func"
    if not is_call: continue

    var
      arguments = @[""]
      depth = 0
    for token in tokens[i+2 .. ^1]:
      if token.kind == KindToken.Close and depth == 0: break
      if token.kind == KindToken.Open: inc depth
      elif token.kind == KindToken.Close: dec depth
      if token.kind == KindToken.Comma and depth == 0: arguments.add ""
      elif token.kind != KindToken.Comment: arguments[^1].add token.spelling(source)
    result.add arguments


func isRule(argument: string): bool =
  ## Decide whether argument of call names rule: check, its id, or parameter `rule` by name.
  let member = argument.split('.', 1)
  argument == "check.id" or (argument.startsWith("rule=") and argument != "rule=\"\"") or
    (member.len == 2 and member[0] == "Check" and member[1].allCharsInSet(Letters))



suite "Checks":
  test "id is `koch.` and slug of name, as example of #1002 names it":
    check Check.WidthSubject.id == "koch.commit-subject-width"  # example of #1002
    check Check.Signoff.id == "koch.sign-off"  # hyphen of name stays one
    check Check.Acronym.id == "koch.acronym"  # one word stays


  test "every check has id of its own, and no id of knoller equals one":
    var ids: seq[string]
    for check in Check: ids.add check.id
    check ids.deduplicate.len == ids.len  # no two checks share id
    check ids.allIt(it.startsWith("koch.") and it.len > "koch.".len and it[^1] != '-')
    for rule in Rule: check rule.id notin ids  # prefix keeps tools apart


  test "each id stands in suite, so one test of each check holds what tool reads (D3 of #1002)":
    # Checks of log of claims run in knower, so its suites hold their ids.
    let root = currentSourcePath.parentDir / "../../../.."
    var text = ""
    for directory in [currentSourcePath.parentDir, root / DIRECTORY_KNOWER / "tests/suites"]:
      for kind, path in walkDir(directory):
        if path.endsWith(".nim") and path != currentSourcePath: text.add readFile(path)
    for member in Check: check ("\"" & member.id & "\"") in text


  test "each finding that module of overseer builds names its rule, fault of tool aside":
    # Case as found at `3eb7fcc`: 13 findings of two modules named none (#1549, fault 7).
    #   Read is of text, since call with no rule compiles.
    #   `warnUnsettled` alone names none, since its fault is tool's.
    let folder = currentSourcePath.parentDir / "../../src"
    var
      count = 0
      bare: seq[string]
    for path in walkFiles(folder / "*.nim"):
      for arguments in path.readFile.callsFinding:
        inc count
        if not arguments.anyIt(it.isRule):
          bare.add path.extractFilename & ": " & arguments.join(", ")
    check bare == @["fixes.nim: path, 0, fix.unsettled"]
    check count >= FLOOR_CALLS


  test "word `rule` or `Check` in text, comment or path of call names no rule":
    # Domain: each place of call where word of rule can stand and name none.
    for call in [
      "finding(rule, 0, \"Cited rule is absent (\" & rule & \"); got `Check.Drift`.\")",
      "finding(path, 0, Check.Drift.id & \" (duty 9)\")", "finding(path, 0, text)  # Check.Drift,",
      "finding(path, 0, text, help = \"rule=x, Check.Drift,\")",
      "finding(path, 0, text, rule = \"\")",
    ]:
      let read = ("result.add " & call).callsFinding
      check read.len == 1 and not read[0].anyIt(it.isRule)
    for call in [
      "finding(path, 0, Check.Drift, \"a, (b\")", "finding(path, 0, text, rule = Rule.Case.id)",
      "finding(path, 0, text, is_scope, check.id)",
    ]:
      let read = ("result.add " & call).callsFinding
      check read.len == 1 and read[0].anyIt(it.isRule)
    for text in [
      "func finding(path: string)", "echo \"1 finding(s)\"", "result.add finding (a, b)",
      "discard  # finding(a)", "discard finding", "discard findings(a)",
    ]:
      check text.callsFinding.len == 0

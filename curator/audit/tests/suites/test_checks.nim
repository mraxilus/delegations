## Replicate naming of checks of koch in `checks.nim` header.
##   Id is `koch.` and slug of name, one for each check, apart from every id of knoller
##       (D4 of #1002).

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]
import ../../../knoller/src/knoller
import ../../src/[checks, toolchain]


const  #  Read calls that build finding from text of module.
  CALL_FINDING = "finding("  ## Open call that builds finding.
  MARKS_RULE = ["Check.", "rule", "check.id"]  ## List texts by which call names its rule.
  FLOOR_CALLS = 200  ## Count calls at least, so that law over them is no empty one.


func callsFinding(source: string): seq[string] =
  ## Read arguments of each call that builds finding, its whitespace folded to one space.
  ##   Word before call tells it from declaration, from comment and from `1 finding(s)` of text.
  var at = source.find(CALL_FINDING)
  while at >= 0:
    let
      head = source[0 ..< at].rsplit('\n', 1)[^1]  # Line of call, up to it.
      is_call = not head.endsWith("func ") and '#' notin head and
        not source.continuesWith("s)", at + CALL_FINDING.len) and
        (head.len == 0 or head[^1] notin Letters)
    if is_call:
      var
        depth = 0
        is_quoted = false
      for i in at + CALL_FINDING.high ..< source.len:
        if source[i] == '"' and source[i-1] != '\\': is_quoted = not is_quoted
        if is_quoted: continue
        if source[i] == '(': inc depth
        elif source[i] == ')': dec depth
        if depth == 0:
          result.add source[at + CALL_FINDING.len ..< i].splitWhitespace.join(" ")
          break
    at = source.find(CALL_FINDING, at + 1)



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


  test "each finding that module of audit builds names its rule, fault of tool aside":
    # Case as found at `3eb7fcc`: 13 findings of two modules named none (#1549, fault 7).
    #   Read is of text, since call with no rule compiles.
    #   `warnUnsettled` alone names none, since its fault is tool's.
    let folder = currentSourcePath.parentDir / "../../src"
    var
      count = 0
      bare: seq[string]
    for path in walkFiles(folder / "*.nim"):
      for text in path.readFile.callsFinding:
        inc count
        if not MARKS_RULE.anyIt(it in text): bare.add path.extractFilename & ": " & text
    check bare == @["fixes.nim: path, 0, fix.unsettled"]
    check count >= FLOOR_CALLS

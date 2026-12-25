## Replicate naming of rules in `rules.nim` header: id is slug of name, one for each rule.
##   Message of check names its rule's article nowhere, since caller cites it.
##   Case held: message citing article in its text, read where check runs.
##     `blanks.nim:237`, `declarations.nim:278` and `chain.nim:292` held such message.
##     Domain is every string literal of every module under `src/`, read as tokens.
##     So message no suite drives yet is read too.
##   Replicate class of each rule too, and rules each run takes from it (#1017).

{.experimental: "strictFuncs".}

import std/[options, os, sequtils, strutils, unittest]
import ../../src/knoller/[blanks, chain, declarations, fences, reports, rules, tokens]


const  #  Locate modules, and bound what walk over them reads.
  DIRECTORY_SOURCE = currentSourcePath().parentDir.parentDir.parentDir / "src"
    ## Locate package sources whose every string literal names no article.
  LITERALS_MIN = 3_000
    ## Bound string literals of modules from below; they hold 4,057 on 2026-12-24.


func isCiting(text: string): bool =
  ## Decide whether text cites article of charter: `§`, or `(` opening Roman numeral and `.`.
  if "§" in text: return true
  for k, c in text:
    if c != '(': continue
    var i = k + 1
    while i < text.len and text[i] in {'I', 'V', 'X'}: inc i
    if i > k + 1 and i < text.len and text[i] == '.': return true



suite "Internal: Rules":
  test "id is slug of name: lowercase words joined by hyphen":
    check Rule.SpacingExpression.id == "expression-spacing"  # space becomes hyphen
    check Rule.SubjectTarget.id == "to-target-subject-first"  # bracket run folds into one
    check Rule.StrictFuncs.id == "strictfuncs"  # case folds
    check Rule.Fence.id == "fence"  # one word stays
    check Rule.FenceHeld.id == "fence-held"


  test "slug reads any name as id of rule reads it, so caller names checks of its own so":
    check slug("commit subject width") == "commit-subject-width"
    check slug("  Sign-off rows!") == "sign-off-rows"  # case, edges and runs fold
    check slug("").len == 0


  test "every rule has id of its own, so output names one rule":
    var ids: seq[string]
    for rule in Rule: ids.add rule.id
    check ids.deduplicate.len == ids.len  # no two rules share id
    check ids.allIt(it.len > 0 and it[0] != '-' and it[^1] != '-')  # hyphen joins, never ends


  test "message citing article reads as citation, and one citing none reads as none":
    for found in [
      "Suite takes three blank lines before it (X.2); got `0`.",  # `blanks.nim:237`
      "Parameter states its type only where default does not fix it (X.12); got " &
      "`n: int = 1`.",  # `declarations.nim:278`
      "Fence keeps its lines as written, and inside them expression-spacing breaks once at " &
      "line 3 (X.1); got lines `2` to `4`.",  # `chain.nim:292`
      "Module carries `strictFuncs` before its imports (STYLE.md §2); got none.",
    ]:
      check found.isCiting  # each as found
    check not "Suite takes three blank lines before it; got `0`.".isCiting
    check not "Group `(a)` and Roman `IV` cite nothing; got `(1.5)`.".isCiting


  test "message of check names no article, since caller cites one for each rule":
    let
      suites = "import std/unittest\nsuite \"A\":\n  test \"a\":\n    check true\n"
      defaults = "proc f(n: int = 1) = discard\n"
      fenced = "let A = 1  ## Set.\n" & FENCE_OFF & "\nlet B = 1+2  ## Add.\n" & FENCE_ON & "\n"
      found =
          checkBlanks("tests/test_a.nim", suites, "a.nimble") & checkDefaults("a.nim", defaults) &
          checkFenceHeld("a.nims", fenced, Dialect.Script)
    check found.mapIt(it.rule) == @[Rule.LinesBlankTest, Rule.DefaultLiteral, Rule.FenceHeld]
    check found.mapIt(it.brief) == @[
      "suite takes three blank lines before it; got `0`; expect `3`; help: put three blank " &
        "lines before the suite",  # `blanks.nim:237`
      # `declarations.nim:278`
      "parameter states its type only where default does not fix it; got `n: int = 1`; expect " &
        "`n = 1`; help: drop the type of the parameter, since its default fixes it",
      "fence keeps its lines as written, and inside them definition-blank-lines breaks once at " &
      "line 3 and expression-spacing once at line 3; got lines `2` to `4`",  # `chain.nim:292`
    ]
    var
      cited: seq[string]
      count = 0
    for path in walkDirRec(DIRECTORY_SOURCE):
      if not path.endsWith(".nim"): continue
      let source = readFile(path)
      for t in source.tokens:
        if t.kind != KindToken.Text: continue
        inc count
        if t.spelling(source).isCiting: cited.add path.extractFilename & ":" & $(t.line + 1)
    check cited == newSeq[string]()  # every string literal of every module
    check count >= LITERALS_MIN  # walk read modules, so check above is not vacuous



suite "Internal: Rule Classes":
  test "rule whose pass costs seconds on PGA library is expensive, and each other rule is fast":
    # Classes read times of each pass on PGA library at `7ef9f4db` (`PROVENANCE.md`, Classes of
    #     rules).
    #   Markers, pure routines and cut renames each take seconds on PGA library at `7ef9f4db`.
    #     So each takes more than 1 s, which bounds run.
    #   Sentence lines takes no time there beyond spread of run, so it is fast.
    #   Case over every rule builds table, so compiler holds one class for each rule; test pins
    #       which class.
    var classed: array[Class, seq[Rule]]
    for rule in Rule: classed[LUT_CLASS_BY_RULE[rule]].add rule
    check classed[Class.Expensive] == @[Rule.UsedMarker, Rule.PureFunc, Rule.CutName]
    check classed[Class.Experimental].len == 0  # no rule waits for its projects
    check classed[Class.Fast].len + 3 == Rule.high.ord + 1  # each other rule is fast


  test "run takes fast rules alone, every rule but experimental under full, and named rule":
    # Domain: every rule, under table that gives each class rules, so experimental rule runs.
    var
      classes: array[Rule, Class]
      fast: set[Rule]
    for rule in Rule:
      classes[rule] = Class(rule.ord mod 3)
      if LUT_CLASS_BY_RULE[rule] == Class.Fast: fast.incl rule
    let full = rulesTaken([], [], is_full = true, classes)
    for rule in Rule:
      let class = classes[rule]
      check (rule in rulesTaken([], [], is_full = false, classes)) == (class == Class.Fast)
      check (rule in full) == (class != Class.Experimental)  # experimental runs where named
      check rulesTaken([rule], [], is_full = false, classes) == {rule}  # named rule alone
      check rulesTaken([rule], [], is_full = true, classes) == full + {rule}
      check rulesTaken([], [rule], is_full = true, classes) == full - {rule}
      check rule notin rulesTaken([], [rule], is_full = false, classes)
    check rulesTaken([], [], is_full = false) == fast  # table of rules by default
    check RULES_EVERY.card == Rule.high.ord + 1  # every rule, experimental too


  test "library caller takes every rule but experimental one (ruling 7258512260 of #1130)":
    # Case: each library caller took every rule, experimental too.
    #   So experimental rule would gate push before it moves to fast or expensive class.
    #   Domain: every rule, under:
    #     Table that gives each class rules.
    #     Table of knoller, which holds none experimental.
    var classes: array[Rule, Class]
    for rule in Rule: classes[rule] = Class(rule.ord mod 3)
    for rule in Rule:
      check (rule in rulesLibrary(classes)) == (classes[rule] != Class.Experimental)
    check rulesLibrary(classes) == rulesTaken([], [], is_full = true, classes)  # as `--full`
    check RULES_LIBRARY == rulesLibrary(LUT_CLASS_BY_RULE)  # constant reads table of knoller


  test "id parses back to its rule, and text naming no rule parses to none":
    for rule in Rule: check parseRule(rule.id) == some(rule)  # round trip, every rule
    check parseRule("expression spacing").isNone  # name of rule is no id
    check parseRule("Expression-Spacing").isNone  # id is lowercase, as output prints it
    check parseRule("").isNone and parseRule("spacing").isNone

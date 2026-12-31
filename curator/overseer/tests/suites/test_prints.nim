## Replicate terms of `prints.nim` header, which Architect ruled (#2123).

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/[findings, kinds, layout, prints]
import ./fixtures


const  #  Name project of fixtures, and its print file.
  PROJECT = "contributor/ronri/alpha"
  PRINT = PROJECT & "/prints/housing.3mf"


func print(size: int): Entry = Entry(path: PRINT, kind: PRINT.classify, size: size)
  ## Construct entry of print file, as tree gives it: its size, and no content.


func rules(tree: Tree): seq[string] = tree.checkPrints.mapIt(it.rule)
  ## List rule of each finding.



suite "Internal: Prints":
  test "print file passes with its program and with suite that names it":
    let
      program = entry(PROJECT & "/design/housing.nim", "echo 1\n")
      suite_named = entry(PROJECT & "/tests/test_prints.nim", "const PRINT = \"housing.3mf\"\n")
    check @[print(350_000), program, suite_named].rules.len == 0
    # Domain: each term broken alone, and two together.
    check @[print(350_000), suite_named].rules == @["koch.print-program"]
    check @[print(350_000), program].rules == @["koch.print-suite"]
    check @[print(350_000)].rules == @["koch.print-program", "koch.print-suite"]
    check @[print(1_000_000), program, suite_named].rules.len == 0  # both sides of limit
    check @[print(1_000_001), program, suite_named].rules == @["koch.print-size"]


  test "program is Nim file of same project and same name, outside its suites":
    let suite_named = entry(PROJECT & "/tests/test_prints.nim", "const PRINT = \"housing.3mf\"\n")
    for (path, is_program) in [
      (PROJECT & "/housing.nim", true), (PROJECT & "/tests/housing.nim", false),
      (PROJECT & "/src/housings.nim", false), (PROJECT & "/housing.md", false),
      ("contributor/ronri/alphabet/housing.nim", false), ("curator/knoller/housing.nim", false),
    ]:
      checkpoint path
      check (@[print(1), entry(path, "echo 1\n"), suite_named].rules.len == 0) == is_program


  test "suite counts where test of same project names file":
    let program = entry(PROJECT & "/housing.nim", "echo 1\n")
    for (path, content, is_suite) in [
      (PROJECT & "/tests/suites/test_a.nim", "readFile(\"prints/housing.3mf\")\n", true),
      (PROJECT & "/tests/test_a.nim", "readFile(\"prints/band.3mf\")\n", false),
      (PROJECT & "/src/a.nim", "readFile(\"prints/housing.3mf\")\n", false),
      ("contributor/ronri/beta/tests/test_a.nim", "readFile(\"housing.3mf\")\n", false),
    ]:
      checkpoint path
      check (@[print(1), program, entry(path, content)].rules.len == 0) == is_suite


  test "file of other kind and print file in no project ask nothing here":
    check @[entry(PROJECT & "/housing.nim", "echo 1\n")].rules.len == 0
    for path in ["housing.3mf", "contributor/ronri/housing.3mf"]:  # layout reports each
      check @[Entry(path: path, kind: path.classify, size: 2_000_000)].rules.len == 0


  test "finding names file, limit and what to add":
    let found = @[print(1_000_001)].checkPrints
    check found.mapIt(it.path) == @[PRINT, PRINT, PRINT]
    check found[0].brief.startsWith("print file over its size; got `1000001`")
    check "`housing.nim`" in found[1].brief and "`housing.3mf`" in found[2].brief

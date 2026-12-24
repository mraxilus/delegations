## Replicate names of package that rules of one file take from caller (`packages.nim`).
##   Names are read as command line reads them (rules 8, 9 and 15 of #443):
##     Modules of run by nimble file of their package.
##     Library each package builds on by `--path` of its `nim.cfg`.
##     Rename of name cut through semantic pass, joined with case rename of same declaration.

{.experimental: "strictFuncs".}

import std/[os, osproc, sequtils, strutils, tables, tempfiles, unittest]
import ../../src/knoller/[command, compilers, packages, rules]
from ../../src/knoller/command {.all.} import modulesLibrary, nimblesNearest, pathConfigured


const  #  Hold modules of package, one of which uses other.
  NIM = getCurrentCompilerExe()  ## Locate compiler building suite, whose semantic pass answers.
  ALGEBRA =
    "{.experimental: \"strictFuncs\".}\n\n" &
    "type Chiral*[T] = object  ## Pair of sides.\n" &
    "  left*, right*: T  ## Side.\n\n" &
    "template vector*[G: Grade | GradeAnti](t: typedesc[G]): G = G(1)\n" &
    "  ## Alias grade of vectors.\n"
    ## Declare wrapper (V.7) and alias (V.8) in module of package.
  USES =
    "{.experimental: \"strictFuncs\".}\n\n" &
    "let LEFT_NAME* = Grade(1)  ## Name.\n"
    ## Hold module using landmark index bare, whose global opens with axis value.


proc writeTree(root: string, files: openArray[(string, string)]) =
  ## Write each file under root, path then text, creating its directory.
  for (path, text) in files:
    createDir((root / path).parentDir)
    writeFile(root / path, text)



suite "Internal: Package Names":
  test "names come from modules of run, by nimble file of package, and reach its files alone":
    let
      files = [("p/src/algebra.nim", ALGEBRA), ("p/src/uses.nim", USES), ("q/src/uses.nim", USES)]
      nimbles = {"p/src/algebra.nim": "p/p.nimble", "p/src/uses.nim": "p/p.nimble",
                 "q/src/uses.nim": "q/q.nimble"}.toTable
      outcome = outcome(files, [], is_check = false, nimbles = nimbles)
      written = outcome.written.toTable
    check "Grade.vector" in written["p/src/uses.nim"]  # alias of package
    check "q/src/uses.nim" notin written  # other package declares no alias
    check "p/src/uses.nim:3: landmark-alias fixed" in outcome.lines
    check "p/src/uses.nim:3:5: name-cut: actual=\"LEFT_NAME\" expect=\"NAME_LEFT\" message=\"" &
      "name opens with head, axis value `left` last\" help=\"rename it to put its words in the " &
      "order of the cut\"" in outcome.lines  # rename needs semantic pass, which no plan gave
    check not outcome.lines.anyIt("q/src/uses.nim" in it and "name-cut" in it)  # no wrapper
    let names = namesPackage([ALGEBRA, USES])
    check names.axes == @["left", "right"]
    check names.landmarks.mapIt((it.name, it.index, it.aliases)) ==
      @[("Grade", "1", @["vector"]), ("GradeAnti", "1", @["vector"])]  # body of no `when`
    check "chiral" in names.words and "name" in names.words


  test "what fixers leave reports by check of chain, and fence names rule of package names":
    # Domain:
    #   Alias that would widen its line past `LINE_MAX`.
    #   Generic `to<Target>` of compound argument.
    #   Bare index inside fence.
    # Each stays as written, and reports as left or in warning of its fence.
    let
      kept =
        "{.experimental: \"strictFuncs\".}\n\n" &
        "let g = " & 'x'.repeat(81) & " + Grade(1)\n" &  # 100 runes, and alias gives 104
        "let h = (a + b).toX[int]\n" &
        "#!fix off\nlet f = Grade(1)\n#!fix on\n"
      files = [("p/src/algebra.nim", ALGEBRA), ("p/src/kept.nim", kept)]
      nimbles = {"p/src/algebra.nim": "p/p.nimble", "p/src/kept.nim": "p/p.nimble"}.toTable
      lines = outcome(files, [], is_check = true, nimbles = nimbles).lines
    check "p/src/kept.nim:3: landmark-alias: actual=\"Grade(1)\" expect=\"Grade.vector\" " &
      "message=\"landmark index stands as its alias, `Grade.vector`\" help=\"write the landmark " &
      "index by the alias of its type\"" in lines  # fix joins `let`, so line keeps no column
    check "p/src/kept.nim:4: conversion-prefix: actual=\"(a + b).toX\" message=\"conversion " &
      "of compound argument is prefix call, as `toMultivector(a + b)`\" help=\"write the " &
      "conversion as a prefix call\"" in lines  # call of bracket, so fix writes no value
    check lines.anyIt(it.startsWith("p/src/kept.nim:5: fence-held note:") and
      "landmark-alias" in it)


  test "library package builds on gives aliases, by `--path` of `nim.cfg` beside nimble file":
    check pathConfigured("--path:\"dependencies/x\"") == "dependencies/x"
    check pathConfigured("--path:lib") == "lib"
    check pathConfigured("  -p:lib") == "lib"
    check pathConfigured("path = \"lib\"") == "lib"
    check pathConfigured("--define:\"pga.dimensions=4\"") == ""
    check pathConfigured("--paths:lib") == ""
    let root = createTempDir("knoller_", "_library")
    defer: removeDir(root)
    root.writeTree([
      ("p/p.nimble", "version = \"0.1.0\"\n"),
      ("p/nim.cfg", "--path:\"lib\"\n--path:\"missing\"\n--path:\"$nim\"\n--define:\"x\"\n"),
      ("p/lib/algebra.nim", ALGEBRA),
      ("p/src/uses.nim", USES),
    ])
    let
      nimbles = nimblesNearest(["p/src/uses.nim"], root)
      libraries = nimbles.modulesLibrary
    check toSeq(libraries.values) == @[@[ALGEBRA]]  # missing directory and variable read none
    let outcome = outcome(
      [("p/src/uses.nim", USES)], [], false, root, nimbles = nimbles, libraries = libraries
    )
    check outcome.written.len == 1 and "Grade.vector" in outcome.written[0][1]
    check not outcome.lines.anyIt("name-cut" in it)  # wrapper of library is no axis value


  test "cut rename goes through semantic pass, joins case rename, and refusal folds into finding":
    # Case held (rule 8 of #443): `𝐦_grade`, `left_name` and `antiscalar`.
    #   Lines are of PGA library at `3d9696e`:
    #     392 of `tests/suites.nim`.
    #     45 of `pga/emitters.nim`.
    #     173 of `tests/suites.nim`.
    #   `scalar_anti` reads as template `scalarAnti`, so its rename is refused.
    #   Case of critic of #1127 (`pga/algebra.nim:190` at `7ef9f4db`):
    #     Help named `scalar_anti`, which file does not hold, and finding expected it.
    #     So finding asked for rename fix refused.
    let root = createTempDir("knoller_", "_cuts")
    defer: removeDir(root)
    const source =
      "{.experimental: \"strictFuncs\".}\n\n" &
      "type Chiral*[T] = object  ## Pair of sides.\n" &
      "  left*, right*: T  ## Side.\n\n" &
      "template scalarAnti*(t: typedesc[int]): int = 1\n  ## Antiscalar.\n\n" &
      "proc f*(left_name: string, rightName: int): string =\n" &
      "  ## Join.\n" &
      "  let 𝐦_grade = left_name & $rightName\n" &
      "  let antiscalar = int.scalarAnti\n" &
      "  𝐦_grade & $antiscalar\n"
    root.writeTree([("p/p.nimble", "version = \"0.1.0\"\nsrcDir = \"src\"\n"),
                    ("p/src/a.nim", source)])
    check execCmd("git -C " & root.quoteShell & " init -q") == 0
    check execCmd("git -C " & root.quoteShell & " add -A") == 0
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      files = [("p/src/a.nim", source)]
      nimbles = nimblesNearest(["p/src/a.nim"], root)
      plans = files.planRenames([], NIM, root, toolchains, listings, nimbles)
    check plans.mapIt((it.rename.name, it.rename.renamed, it.rename.rule, it.refusal.len > 0)) ==
      @[("rightName", "name_right", Rule.CaseName, false),  # case and cut: one new name
        ("left_name", "name_left", Rule.CutName, false),
        ("𝐦_grade", "grade_𝐦", Rule.CutName, false),  # notation keeps its letters
        ("antiscalar", "scalar_anti", Rule.CutName, true)]
    let outcome = outcome(files, [], false, root, plans = plans, nimbles = nimbles)
    check outcome.written.len == 1
    let written = outcome.written[0][1]
    for name in ["name_left", "name_right", "grade_𝐦", "antiscalar"]: check name in written
    for name in ["left_name", "rightName", "𝐦_grade", "scalar_anti"]: check name notin written
    check "p/src/a.nim:11: name-cut fixed" in outcome.lines  # each use of `𝐦_grade`
    check "p/src/a.nim:9: name-case fixed" in outcome.lines
    check "p/src/a.nim:12: name-cut: actual=\"antiscalar\" message=\"name puts `anti` after " &
      "word it qualifies, as `scalarAnti`\" help=\"rename by hand to another name, since Nim " &
      "reads `scalar_anti` as `scalarAnti`, which already stands in `src/a.nim`\"" in
      outcome.lines  # spelling file holds, and no value expected, since fix refused that name
    check outcome.lines.countIt(it.startsWith("p/src/a.nim:12:")) == 1  # refusal folds in


  test "rename through compiler keeps each overload, pair and template of package apart":
    # Cases as found (K2 and K7 of #1549), through real pass: file built before fix, and failed
    #     after it.
    let root = createTempDir("knoller_", "_overloads")
    defer: removeDir(root)
    const
      declaring =
          "{.experimental: \"strictFuncs\".}\n\n" &
          "type\n  Base* = object of RootObj  ## Base.\n    tmp*: int  ## Count.\n" &
          "  Id* = object  ## Id.\n    fuzz*: int  ## Fuzz.\n\n" &
          "template fill*(id: var Id, fuzz: int) =\n  ## Fill.\n  id.fuzz = fuzz\n\n\n" &
          "proc pick*(s: string, keepEnd = false): string\n\n\n" &
          "proc pick*(n: int, keepEnd = false): string = $n\n  ## Pick number.\n\n\n" &
          "proc pick*(s: string, keepEnd = false): string = s\n  ## Pick text.\n"
      calling =
          "{.experimental: \"strictFuncs\".}\n\nimport ./a\n\n" &
          "type Heir = object of Base  ## Heir.\n\n" &
          "let fuzz = 5  ## Fuzz.\n\n\n" &
          "proc make(): Id = fill(result, fuzz)\n  ## Make.\n\n\n" &
          "echo pick(\"a\", keepEnd = true), pick(1, keepEnd = true)\necho make().fuzz\n" &
          "echo Heir(tmp: 1).tmp\n"
      files = [("p/a.nim", declaring), ("p/b.nim", calling)]
    root.writeTree(@[("p/p.nimble", "version = \"0.1.0\"\n")] & @files)
    check execCmd("git -C " & root.quoteShell & " init -q") == 0
    check execCmd("git -C " & root.quoteShell & " add -A") == 0
    var
      toolchains = initToolchains()
      listings = Listings()
    let plans = files.planRenames([], NIM, root, toolchains, listings)
    check plans.filterIt(it.refusal.len > 0).mapIt((it.rename.name, it.refusal)) == @[
      ("tmp", "`b.nim:16` names it through `Heir`, which declares none"),
      ("fuzz", "template `fill` puts argument for `fuzz` as name at `a.nim:11`"),
    ]
    check plans.countIt(it.rename.name == "keepEnd" and it.refusal.len == 0) == 3
    let outcome = outcome(files, [], false, root, plans = plans, rules = {Rule.CaseName})
    check outcome.written == @[
      ("p/a.nim", declaring.replace("keepEnd", "keep_end")),
      ("p/b.nim", calling.replace("keepEnd", "keep_end")),
    ]


  test "rename through compiler reads nested routine and file that other includes":
    # Cases as found by review of #1716, through real pass.
    #   First: argument of nested `copyFile` named parameter of `os.copyFile` after fix, with no
    #       error, so program copied file.
    #   Second: included file kept old name, and build failed.
    const
      nested =
          "import std/os\n\nproc plan*(): bool =\n" &
          "  proc copyFile(source, dest: string) = discard\n" &
          "  copyFile(source = \"a\", dest = \"b\")\n  fileExists(\"b\")\n"
      including = "import ./z\nlet total = fuzz + 1\ninclude ./part\n"
      files = [
        ("p/a.nim", nested),
        ("p/b.nim", including),
        ("p/part.nim", "echo fuzz\n"),
        ("p/z.nim", "let fuzz* = 5\n"),
      ]
    let root = createTempDir("knoller_", "_nested")
    defer: removeDir(root)
    root.writeTree(@[("p/p.nimble", "version = \"0.1.0\"\n")] & @files)
    check execCmd("git -C " & root.quoteShell & " init -q") == 0
    check execCmd("git -C " & root.quoteShell & " add -A") == 0
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      rules = {Rule.Abbreviation, Rule.CaseName}
      plans = files.planRenames([], NIM, root, toolchains, listings, rules = rules)
      written = outcome(files, [], false, root, plans = plans, rules = rules).written.toTable
    check written.getOrDefault("p/a.nim") == nested.replace("dest", "destination")
    check written.getOrDefault("p/part.nim") == "echo FUZZ\n"
    check written.getOrDefault("p/z.nim") == "let FUZZ* = 5\n"
    check "FUZZ + 1" in written.getOrDefault("p/b.nim")


  test "local that template of other file takes as argument keeps its name":
    # Domain: local renamed by cut, which reaches its own file alone, and template beside it.
    #   Text refuses it, so no compiler runs.
    const
      declaring =
          "{.experimental: \"strictFuncs\".}\n\n" &
          "type Chiral*[T] = object  ## Pair of sides.\n  left*, right*: T  ## Side.\n\n" &
          "template fill*(id: untyped, left_name: int) = id.left_name = left_name\n  ## Fill.\n"
      calling =
          "{.experimental: \"strictFuncs\".}\n\nimport ./a\n\n" &
          "proc make*(id: var Id) =\n  ## Make.\n  let left_name = 1\n  id.fill left_name\n"
      files = [("p/a.nim", declaring), ("p/b.nim", calling)]
    let root = createTempDir("knoller_", "_locals")
    defer: removeDir(root)
    root.writeTree(@[("p/p.nimble", "version = \"0.1.0\"\n")] & @files)
    check execCmd("git -C " & root.quoteShell & " init -q") == 0
    check execCmd("git -C " & root.quoteShell & " add -A") == 0
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      nimbles = nimblesNearest(["p/a.nim", "p/b.nim"], root)
      plans = files.planRenames([], NIM, root, toolchains, listings, nimbles)
    check plans.mapIt((it.rename.path, it.rename.is_local, it.refusal)) == @[
      ("p/a.nim", false, "template `fill` puts argument for `left_name` as name at `a.nim:6`"),
      ("p/b.nim", true, "template `fill` puts argument for `left_name` as name at `a.nim:6`"),
    ]


  test "planner that refuses composed rename writes neither its case part nor its cut":
    # Cost of record: one refusal leaves both case rename and cut of one declaration.
    #   It does so since `composed` joins them into one rename.
    #   `name_right` reads as template `nameRight` here.
    let root = createTempDir("knoller_", "_composed")
    defer: removeDir(root)
    const source =
      "{.experimental: \"strictFuncs\".}\n\n" &
      "type Chiral*[T] = object  ## Pair of sides.\n" &
      "  left*, right*: T  ## Side.\n\n" &
      "template nameRight*(): int = 1\n  ## Right name.\n\n\n" &
      "proc f*(rightName: int): int =\n" &
      "  ## Add.\n" &
      "  rightName + nameRight()\n"
    root.writeTree([("p/p.nimble", "version = \"0.1.0\"\nsrcDir = \"src\"\n"),
                    ("p/src/a.nim", source)])
    check execCmd("git -C " & root.quoteShell & " init -q") == 0
    check execCmd("git -C " & root.quoteShell & " add -A") == 0
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      files = [("p/src/a.nim", source)]
      nimbles = nimblesNearest(["p/src/a.nim"], root)
      plans = files.planRenames([], NIM, root, toolchains, listings, nimbles)
    check plans.mapIt((it.rename.name, it.rename.renamed, it.rename.rule, it.refusal.len > 0)) ==
      @[("rightName", "name_right", Rule.CaseName, true)]
    let outcome = outcome(files, [], false, root, plans = plans, nimbles = nimbles)
    check outcome.written.len == 0
    const help = "help=\"rename by hand to another name, since Nim reads `name_right` as " &
      "`nameRight`, which already stands in `src/a.nim`\""
    check "p/src/a.nim:10:9: name-case: actual=\"rightName\" expect=\"right_name\" " &
      "message=\"parameter is `snake_case`\" " & help in outcome.lines  # case alone, as check
    check "p/src/a.nim:10:9: name-cut: actual=\"rightName\" message=\"name opens with head, " &
      "axis value `right` last\" " & help in outcome.lines  # both settle; refused name not expected
    check outcome.lines.countIt(it.startsWith("p/src/a.nim:10:")) == 2  # no note beside them


  test "case and cut renames refused for new name itself ask for another, and expect no name":
    # Case of critic of fixes of #1137 (#1138):
    #   New name of each reading as acronym was refused, yet each finding expected it.
    # Domain: routine breaking case and cut, each refused before semantic pass.
    #   So each folds into its finding.
    let root = createTempDir("knoller_", "_acronym")
    defer: removeDir(root)
    const source =
      "{.experimental: \"strictFuncs\".}\n\n" &
      "type Chiral*[T] = object  ## Pair of sides.\n" &
      "  left*, right*: T  ## Side.\n\n" &
      "proc left_a_b_c*() = discard\n  ## Do.\n"
    root.writeTree([("p/p.nimble", "version = \"0.1.0\"\nsrcDir = \"src\"\n"),
                    ("p/src/a.nim", source)])
    check execCmd("git -C " & root.quoteShell & " init -q") == 0
    check execCmd("git -C " & root.quoteShell & " add -A") == 0
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      files = [("p/src/a.nim", source)]
      nimbles = nimblesNearest(["p/src/a.nim"], root)
      plans = files.planRenames([], NIM, root, toolchains, listings, nimbles)
    check plans.mapIt((it.rename.renamed, it.is_clash)) == @[("leftABC", true), ("aBCLeft", true)]
    let lines = outcome(files, [], true, root, plans = plans, nimbles = nimbles).lines
    const help = " help=\"rename by hand to another name, since "
    check "p/src/a.nim:6:6: name-case: actual=\"left_a_b_c\" message=\"routine is " &
      "`lowerCamelCase`\"" & help & "`leftABC` reads `ABC` as acronym\"" in lines
    check "p/src/a.nim:6:6: name-cut: actual=\"left_a_b_c\" message=\"name opens with head, " &
      "axis value `left` last\"" & help & "`aBCLeft` reads `BC` as acronym\"" in lines
      # later refusal wins, and neither refused name is expected


  test "case rename refused for new name itself, beside cut not refused, expects no refused name":
    # Case of reviewer of fix of #1138:
    #   Cut `xYLeft` joined case rename refused for `leftXY`, so case finding still expected
    #       `leftXY`.
    # Domain: routine breaking case and cut, where case rename alone is refused, before semantic
    #     pass.
    let root = createTempDir("knoller_", "_joined")
    defer: removeDir(root)
    const source =
      "{.experimental: \"strictFuncs\".}\n\n" &
      "type Chiral*[T] = object  ## Pair of sides.\n" &
      "  left*, right*: T  ## Side.\n\n" &
      "proc left_x_y*() = discard\n  ## Do.\n"
    root.writeTree([("p/p.nimble", "version = \"0.1.0\"\nsrcDir = \"src\"\n"),
                    ("p/src/a.nim", source)])
    check execCmd("git -C " & root.quoteShell & " init -q") == 0
    check execCmd("git -C " & root.quoteShell & " add -A") == 0
    var
      toolchains = initToolchains()
      listings = Listings()
    let
      files = [("p/src/a.nim", source)]
      nimbles = nimblesNearest(["p/src/a.nim"], root)
      plans = files.planRenames([], NIM, root, toolchains, listings, nimbles)
    check plans.mapIt((it.rename.renamed, it.is_clash)) == @[("leftXY", true)]
    let lines = outcome(files, [], true, root, plans = plans, nimbles = nimbles).lines
    const help = " help=\"rename by hand to another name, since `leftXY` reads `XY` as acronym\""
    check "p/src/a.nim:6:6: name-case: actual=\"left_x_y\" message=\"routine is " &
      "`lowerCamelCase`\"" & help in lines  # refused name expected nowhere
    check "p/src/a.nim:6:6: name-cut: actual=\"left_x_y\" expect=\"xYLeft\" message=\"name opens " &
      "with head, axis value `left` last\"" & help in lines  # cut not refused keeps its value


  test "rename refused before semantic pass folds at path run names, from root or inside":
    # Case of wiring of audit: rename of `Anticlockwise` at `rotation.nim:70` of `dance_ontology`
    #     printed `left` alone.
    #   It did so since plan refused before pass kept path inside its project.
    #   Domain: path run names, from root of repository and from inside project.
    let root = createTempDir("knoller_", "_early")
    defer: removeDir(root)
    const source =
      "type\n" &
      "  Way* {.pure.} = enum  ## Sense of turn.\n" &
      "    Clockwise, Anticlockwise\n" &
      "  Chiral*[T] = object  ## Pair of sides.\n" &
      "    left*, right*: T  ## Side.\n\n\n" &
      "const LEFT_NAME* {.strdefine.} = \"a\"  ## Name.\n"
    root.writeTree([("p/p.nimble", "version = \"0.1.0\"\nsrcDir = \"src\"\n"),
                    ("p/src/a.nim", source)])
    check execCmd("git -C " & root.quoteShell & " init -q") == 0
    check execCmd("git -C " & root.quoteShell & " add -A") == 0
    var toolchains = initToolchains()
    for (directory, path) in [(root, "p/src/a.nim"), (root / "p", "src/a.nim")]:
      var listings = Listings()
      let
        files = [(path, source)]
        nimbles = nimblesNearest([path], directory)
        plans = files.planRenames([], NIM, directory, toolchains, listings, nimbles)
      check plans.mapIt((it.rename.path, it.rename.renamed, it.refusal.len > 0)) ==
        @[(path, "ClockwiseAnti", true), (path, "NAME_LEFT", true)]
      let outcome = outcome(files, [], false, directory, plans = plans, nimbles = nimbles)
      check outcome.lines.anyIt(it.startsWith(path & ":3:16: name-cut: " &
        "actual=\"Anticlockwise\" expect=\"ClockwiseAnti\" ") and
        it.endsWith("help=\"rename by hand, since `$` of member reads its name\""))
      check outcome.lines.anyIt(it.startsWith(path & ":8:7: name-cut: " &
        "actual=\"LEFT_NAME\" expect=\"NAME_LEFT\" ") and
        it.endsWith("help=\"rename by hand, since `strdefine` gives `LEFT_NAME`, which caller " &
          "passes\""))
      check not outcome.lines.anyIt(" note: " in it)  # each refusal folds into its finding

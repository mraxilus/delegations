## Replicate reader of imports and both checks of `imports.nim`, as D1 of #927 rules them.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/[domains, findings, imports, layout, projects, toolchain]
import ./fixtures


const  #  Name projects of fixtures, and hold help that each finding gives.
  TAGGER = CONTRIBUTOR & "/bangu/lojban_tagger"
    ## Name folder of tagger as found at `0d6eaaeb`, which imported parser by path until #934.
  PARSER = CONTRIBUTOR & "/bangu/lojban_parser"  ## Name folder of parser as found there.
  TEACHER = CURATOR & "/teacher"  ## Name curator project outside checker.
  SOURCE_CHECKER = DIRECTORY_OVERSEER & "/src"  ## Name folder of check sources, inside checker.
  HELP = "; help: require it as package that `atlas.lock` pins"
    ## Hold help that finding of import of other project gives beside its sentence.
  HELP_CHECKER = "; help: reach only what `LUT_REACHES_BY_PROJECT` of `imports.nim` gives this " &
    "project"  ## Hold help that such finding gives in project of checker.


func found(tree: Tree): seq[(string, int)] =
  ## Read path and line of each finding of check of imports by path.
  tree.checkImportsProject.mapIt((it.path, it.line))


func reached(tree: Tree): seq[(string, int, string)] =
  ## Read path, line and message of each finding of check of build script.
  tree.checkImportsScript.mapIt((it.path, it.line, it.brief))



suite "Reader":
  test "reader names each module statement names, in each form, at line that holds its path":
    check imports("import std/[os, strutils]\n").mapIt((it.line, it.target)) ==
      @[(1, "std/os"), (1, "std/strutils")]  # bracket joins prefix to each member
    check imports("import ./[a {.all.}, b]\n").mapIt(it.target) == @["./a", "./b"]  # pragma out
    check imports("import ../../p/src/[\n  nif,\n  merge,\n]\n").mapIt((it.line, it.target)) ==
      @[(1, "../../p/src/nif"), (1, "../../p/src/merge")]  # bracket spread over lines
    check imports("import\n  std/strutils,\n  ../../p/src/p\n").mapIt((it.line, it.target)) ==
      @[(2, "std/strutils"), (3, "../../p/src/p")]  # keyword alone, then one module to line
    check imports("from ./a import b, c\n").mapIt(it.target) == @["./a"]  # names imported out
    check imports("from ../x {.all.} import y\n").mapIt(it.target) == @["../x"]
    check imports("from ../x import\n  y,\n  z\n").mapIt(it.target) == @["../x"]
    check imports("import std/os except getEnv, putEnv\n").mapIt(it.target) == @["std/os"]
    check imports("import ./a as b, ./c\n").mapIt(it.target) == @["./a", "./c"]  # alias out
    check imports("include \"suites.nim\"\n").mapIt(it.target) == @["suites.nim"]  # quotes out
    check imports("import \"../../p/src/p\"\n").mapIt(it.target) == @["../../p/src/p"]
    check imports("when defined(js): import ../../p/src/p\n").mapIt(it.target) ==
      @["../../p/src/p"]  # guard on its line
    check imports("when compileOption(\"profiler\"):\n  import std/nimprof\n")
      .mapIt((it.line, it.target)) == @[(2, "std/nimprof")]  # block of guard
    check imports("import std/os\n\nimport ./a\n").mapIt((it.line, it.target)) ==
      @[(1, "std/os"), (3, "./a")]  # each statement at its own line


  test "comment, long string, and string outside statement name nothing":
    check imports("# import ../../p/src/p\n").len == 0  # comment
    check imports("## from ../x import y\n").len == 0  # doc comment
    check imports("let path = \"../../p/src/p\"\n").len == 0  # string outside statement
    check imports("const s = \"\"\"\nimport ../../p/src/p\nfrom ../x import y\n\"\"\"\n").len ==
      0  # each line inside long string is data
    check imports("const s = \"\"\"a\"\"\"\nimport ./a\n").mapIt(it.target) ==
      @["./a"]  # long string closed on its own line
    check imports("import_proto3 \"scene.proto\"\n").len == 0  # word that opens with keyword


  test "file read as source compiles is literal of its call, in each form of call":
    check filesRead("const TEXT = staticRead(\"../../README.md\")\n") == @["../../README.md"]
    check filesRead("const text = staticRead \"a.json\"\n") == @["a.json"]  # no brackets
    check filesRead("let text = static(staticRead(\n  \"a.nim\"\n))\n") == @["a.nim"]  # wrapped
    check filesRead("check (staticRead(\"a\") & staticRead(\"b\")).len > 0\n") ==
      @["a", "b"]  # two calls on one line
    check filesRead("const TEXT = staticRead(ROOT / \"a.nim\")\n").len == 0  # expression
    for joined in [" & NAME", "&NAME", " / NAME", " % NAME", "\n  & NAME"]:
      check filesRead("const TEXT = staticRead(\"../a_\"" & joined & ")\n").len ==
        0  # literal opens path that expression builds
    check filesRead("const TEXT = staticRead(\"a\").strip & \"b\"\n") ==
      @["a"]  # operator after call joins text and no path
    check filesRead("const TEXT = staticRead(\"a").len == 0  # literal that never closes
    check filesRead("const TEXT = staticRead(\"a\nlet b = \"c\"\n").len == 0  # nor on its line
    check filesRead("const CALL = \"staticRead\"\nlet b = \"c\"\n").len == 0  # word as string
    check filesRead("const TEXT = staticRead").len == 0  # call at end of source
    check filesRead("let text = readFile(\"a.nim\")\n").len == 0  # read as suite runs


  test "path resolves against folder of source, as compiler tries it first":
    check resolve(TAGGER & "/src", "../../lojban_parser/src/lojban_parser") ==
      PARSER & "/src/lojban_parser"
    check resolve(TAGGER & "/tools", "./lists") == TAGGER & "/tools/lists"
    check resolve(TAGGER & "/tools", "lists") == TAGGER & "/tools/lists"  # bare name, folder first
    check resolve("curator", "../../x").len == 0  # climbs past root
    check resolve(TAGGER & "/src", "std/../../../lojban_parser") == PARSER  # bare name climbs too



suite "Imports by path":
  test "import by path into other project is finding at its line, naming project (D1 of #927)":
    # Case as found: 16 imports of lojban_tagger led into folder of lojban_parser until #934.
    #   E.g. `import ../../../lojban_parser/src/lojban_parser` of `src/lojban_tagger/tags.nim` at
    #       `0d6eaaeb`.
    #   Assayer imported knoller so until #905.
    #   Domain: each form of import, and path into own project or its clone.
    #     Domain also holds one finding to line for each project it reaches.
    let tree = @[
      entry(TAGGER & "/src/lojban_tagger/tags.nim",
        "import std/strutils\nimport ../../../lojban_parser/src/lojban_parser\n"),
      entry(TAGGER & "/tools/lists.nim",
        "from ../../lojban_parser/tools/lists import LIST_GISMU\n" &
        "from ../dependencies/lojban_parser/contributor/bangu/lojban_parser/tools/lists import\n" &
        "  LIST_LUJVO\n" &
        "import ../src/lojban_tagger/entries\n"),
      entry(TAGGER & "/tests/suites/test_names.nim",
        "import ../../../lojban_parser/src/lojban_parser/[\n  entries,\n  nif,\n]\n" &
        "include \"../../../lojban_parser/tests/suites/corpora.nim\"\n"),
      entry("curator/assayer/src/assayer/command.nim",
        "when defined(nimcheck): import \"../../../knoller/src/knoller/pins\"\n"),
    ]
    check tree.found == @[
      (TAGGER & "/src/lojban_tagger/tags.nim", 2),
      (TAGGER & "/tools/lists.nim", 1),
      (TAGGER & "/tests/suites/test_names.nim", 1),
      (TAGGER & "/tests/suites/test_names.nim", 5),
      ("curator/assayer/src/assayer/command.nim", 1),
    ]  # clone under `dependencies/` and own module are no other project
    let first = tree.checkImportsProject[0]
    check first.brief.endsWith("got `" & PARSER & "`" & HELP)  # project it reaches
    check "atlas.lock" in first.brief and "(CONTRIBUTOR.md, Dependencies)" in first.brief


  test "project of checker reaches only what its table gives it, and each other reach is finding":
    # Root `koch.nim`, overseer, knoller, crier, bouncer, knower and tallier build as one program.
    #   Domain: each project of checker into each other, from its sources and from its tests.
    #     Each reaches umbrella, module past it, module whose name umbrella opens, and suite.
    #   Text below names each reach that stands, written by hand and not read from table.
    let
      projects = [
        DIRECTORY_OVERSEER, DIRECTORY_BOUNCER, DIRECTORY_CRIER, DIRECTORY_KNOLLER, DIRECTORY_KNOWER,
        DIRECTORY_TALLIER
      ]
      whole = ["overseer knoller", "overseer knower", "knower overseer"]
      umbrellas = ["overseer crier", "knoller crier", "knower bouncer"]
    var count = 0
    for importer in projects:
      for imported in projects:
        if imported == importer: continue
        let
          name = imported.nameProject
          pair = importer.nameProject & " " & name
        for folder in ["/src/", "/tests/suites/"]:
          let climb = "../".repeat((importer & folder).count('/'))  # Up to root of repository.
          for (path, is_umbrella) in [("/src/" & name, true), ("/src/" & name & ".nim", true),
              ("/src/" & name & "/x", false), ("/src/" & name & "x", false),
              ("/tests/suites/x", false)]:
            let tree = @[
              entry(importer & folder & "y.nim", "import \"" & climb & imported & path & "\"\n")
            ]
            check tree.found.len == int(not (pair in whole or (is_umbrella and pair in umbrellas)))
            inc count
    check count == 6 * 5 * 2 * 5
    # Checker alone reaches guard of tallier, and probes of each project alone reach their mark.
    #   Umbrella of tallier would bring report of times.
    for importer in projects:
      if importer == DIRECTORY_TALLIER: continue
      let is_checker = importer == DIRECTORY_OVERSEER
      for (source, is_probes) in [("/tests/probes.nim", true), ("/tests/y.nim", false),
          ("/src/y.nim", false), ("/src/probes.nim", false)]:
        for (name, is_free) in [("guards", is_checker), ("probes", is_probes), ("tallies", false)]:
          let path = "../../../" & DIRECTORY_TALLIER & "/src/tallier/" & name
          check @[entry(importer & source, "import " & path & "\n")].found.len == int(not is_free)
    # Project outside checker takes mark from its package, and by path never.
    check @[entry(TAGGER & "/tests/probes.nim",
      "import ../../../../" & DIRECTORY_TALLIER & "/src/tallier/probes\n")].found.len == 1


  test "import that leaves its project is finding in each form of path, in project of checker too":
    # Domain: other project, file of no project, path past root, and `..` in middle of path.
    #   Path that comes back into its own project stays.
    let tree = @[
      entry(SOURCE_CHECKER & "/probing.nim", "import ../../teacher/src/teacher\n"),
      entry(DIRECTORY_CRIER & "/src/crier.nim",
        "import ../../../koch\nimport ../../../../x\nimport crier/../../../knoller/src/knoller\n" &
        "import ../../crier/src/crier/report\nimport crier/../crier/report\n"),
      entry("koch.nim",
        "import ./curator/overseer/src/overseer\nimport ./curator/teacher/src/teacher\n"),
    ]
    check tree.found == @[
      (SOURCE_CHECKER & "/probing.nim", 1),
      (DIRECTORY_CRIER & "/src/crier.nim", 1),
      (DIRECTORY_CRIER & "/src/crier.nim", 2),
      (DIRECTORY_CRIER & "/src/crier.nim", 3),
    ]  # `koch.nim` is in no project
    let briefs = tree.checkImportsProject.mapIt(it.brief)
    check briefs[0].endsWith("got `" & TEACHER & "`" & HELP_CHECKER)
    check briefs[1].endsWith("got `../../../koch`" & HELP_CHECKER)  # path itself, of no project
    check tree.checkImportsProject.anyIt(it.rule == "koch.project-import")


  test "curator project imports contributor project outside `common` in suites alone (#2153)":
    # Domain: each form of name, in program and in suite, for each kind of project.
    #   `common` is domain of what others import, so each file may name its projects.
    let known = @[
      entry(PARSER & "/lojban_parser.nimble", "version = \"0.1.0\"\n"),
      entry("contributor/common/tailor/tailor.nimble", "version = \"0.1.0\"\n"),
      entry(TEACHER & "/teacher.nimble", "version = \"0.1.0\"\n"),
      entry(TAGGER & "/lojban_tagger.nimble", "version = \"0.1.0\"\n"),
    ]
    for (line, is_outside) in [
      ("import lojban_parser", true), ("from lojban_parser/prose import readText", true),
      ("import pkg/lojban_parser/[prose, names]", true),
      ("import ../dependencies/delegations/" & PARSER & "/src/lojban_parser", true),
      ("import tailor/lines", false), ("import std/os", false), ("import ./lojban_parsers", false),
      ("# import lojban_parser", false),
    ]:
      for (path, is_held) in [
        (TEACHER & "/app/page.nim", true), (TEACHER & "/tools/build.nim", true),
        (TEACHER & "/tests/suites/test_lojban.nim", false), (TAGGER & "/src/tags.nim", false),
      ]:
        checkpoint path & ": " & line
        let found = (known & @[entry(path, line & "\n")]).checkImportsCurator
        check (found.len > 0) == (is_outside and is_held)
        check found.allIt(it.line == 1 and it.brief.contains("got `" & PARSER & "`"))
        check found.allIt(it.rule == "koch.curator-import")


  test "search path of `nim.cfg` that leaves its project is finding, in each form of option":
    # Forms are those that `nim check` of Nim 2.4.4 took, by review of #1602.
    #   Domain: each spelling of option, each mark, and each file whose name closes `nim.cfg`.
    #   Overseer reaches knoller by import, yet no search path stands.
    for option in ["--path:", "--path=", "--path: ", "--path :", "path:", "path=", "-p:", "--p:",
        "--Path:", "  --path:", "--path:r"]:
      for file in ["curator/assayer/nim.cfg", DIRECTORY_OVERSEER & "/nim.cfg",
          "curator/assayer/tests.nim.cfg", TAGGER & "/nim.cfg"]:
        for (path, is_found) in [("../knoller/src", true), ("..", true),
            ("src/../../knoller/src", true), ("dependencies/../../x", true), ("./src", false),
            ("dependencies/knoller/curator/knoller/src", false), ("src/../tests", false),
            (".", false)]:
          let tree = @[entry(file, "# --path:\"../x\"\n--noNimblePath\n" & option & "\"" & path &
            "\"\n")]
          check tree.found == (if is_found: @[(file, 3)] else: @[])
    let tree = @[
      entry("curator/assayer/nim.cfg", "--path:../knoller\n--passC:\"../x\"\n--path:\"$lib/x\"\n"),
      entry("curator/assayer/tests/suites/nim.cfg", "--path:\"../../../knoller/src\"\n"),
    ]
    check tree.found ==
      @[("curator/assayer/nim.cfg", 1), ("curator/assayer/tests/suites/nim.cfg", 1)]
    check tree.checkImportsProject[0].brief.endsWith("got `" & DIRECTORY_KNOLLER & "`" & HELP)



suite "Script":
  test "build script reaching package, itself or through module of its project, is finding (#934)":
    # Case as found (#934): build script of lojban_tagger imported `./lists`.
    #   `tools/lists.nim` imported `tools/lists` of parser from its clone under `dependencies/`.
    #   So build script did not compile before restore, and `koch list-packages` printed nothing.
    #   Finding stands at line of build script that leads there, and names package and module that
    #       imports it.
    let tree = @[
      entry(TAGGER & "/" & FILE_SCRIPT, "import std/[os, osproc]\n\nimport ./lists\n"),
      entry(TAGGER & "/tools/lists.nim",
        "import std/strutils\n" &
        "from ../dependencies/lojban_parser/contributor/bangu/lojban_parser/tools/lists import\n" &
        "  LIST_GISMU\n" &
        "import ../src/lojban_tagger/entries\n"),
      entry(TAGGER & "/src/lojban_tagger/entries.nim", "import std/strutils\n"),
    ]
    check tree.reached.mapIt((it[0], it[1])) == @[(TAGGER & "/" & FILE_SCRIPT, 3)]
    check tree.reached[0][2].endsWith(
      "got `../dependencies/lojban_parser/contributor/bangu/lojban_parser/tools/lists` in " &
        "`tools/lists.nim`"
    )  # module of clone, which tree lacks, and module of project that names it
    check "(CONTRIBUTOR.md, Dependencies)" in tree.reached[0][2]
    let fixed = tree.replaced(TAGGER & "/" & FILE_SCRIPT, "import std/[os, osproc]\n")
    check fixed.reached.len == 0  # it runs `tools/lists.nim` as program of its own instead


  test "build script reaches standard library and modules of its project, and rest is package":
    # Domain:
    #   `std/` module.
    #   Own module by path, by bare name and by `include`, and through two of them, cycle included.
    #   Name of package, bare and as `pkg/`.
    #   Module tree lacks.
    #   Module of other project, which check of paths reports.
    #   Project with no build script.
    const project = CONTRIBUTOR & "/ronri/alpha"
    let
      own = @[
        entry(project & "/" & FILE_SCRIPT,
          "import std/os\nimport ./[verbs, title]\nimport lists\ninclude \"steps.nim\"\n" &
          "import ../design/page\n"),
        entry(project & "/tools/verbs.nim", "import ./title\n"),
        entry(project & "/tools/title.nim", "import ./verbs\nimport std/strutils\n"),
        entry(project & "/tools/lists.nim", "import std/json\n"),
        entry(project & "/tools/steps.nim", "discard\n"),
        entry(project & "/design/page.nim", "import ../src/alpha/[draw]\n"),
        entry(project & "/src/alpha/draw.nim", "import std/math\n"),
      ]
      other = own.with(
        entry(PARSER & "/src/lojban_parser.nim", "import knoller\n"),
        entry(
          project & "/tools/other.nim", "import ../../../bangu/lojban_parser/src/lojban_parser\n"
        ),
      )
    check own.reached.len == 0  # standard library and modules of project alone, cycle ends
    check other.replaced(project & "/" & FILE_SCRIPT, "import ./other\n").reached.len ==
      0  # module of other project is read no further
    for (source, got) in [
      ("import knoller\n", "`knoller` in `tools/build.nim`"),  # name of package
      ("import knoller/compilers\n", "`knoller/compilers` in `tools/build.nim`"),
      ("import pkg/npeg\n", "`pkg/npeg` in `tools/build.nim`"),
      ("import ./verbs\n", "`../build/generated` in `tools/verbs.nim`"),  # module tree lacks
      ("import ./title\n", "`../build/generated` in `tools/verbs.nim`"),  # through two modules
    ]:
      let tree = own.replaced(project & "/tools/verbs.nim", "import ../build/generated\n")
        .replaced(project & "/" & FILE_SCRIPT, "import std/os\n" & source)
      check tree.reached.mapIt((it[0], it[1])) == @[(project & "/" & FILE_SCRIPT, 2)]
      check tree.reached[0][2].endsWith("got " & got)
      check tree.checkImportsScript[0].rule == "koch.script-import"
    check own.without(project & "/" & FILE_SCRIPT).reached.len == 0  # project with no build script


  test "build script reaching two packages names first, depth first in order source names them":
    # Domain: one module naming two packages, and module naming own module, then other package.
    #   That own module reaches one package.
    #   Finding names first package source reaches.
    const project = CONTRIBUTOR & "/ronri/alpha"
    let tree = @[
      entry(project & "/" & FILE_SCRIPT, "import std/os\nimport ./lists\n"),
      entry(project & "/tools/lists.nim", "import knoller\nimport npeg\n"),
      entry(project & "/tools/verbs.nim", "import ./lists\nimport npeg\n"),
    ]
    check tree.reached.mapIt((it[0], it[1])) == @[(project & "/" & FILE_SCRIPT, 2)]
    check tree.reached[0][2].endsWith("got `knoller` in `tools/lists.nim`")  # first it names
    let deep = tree.replaced(project & "/" & FILE_SCRIPT, "import std/os\nimport ./verbs\n")
    check deep.reached[0][2].endsWith(
      "got `knoller` in `tools/lists.nim`"
    )  # module it names first is read before package it names second

## Hold choice of importers whose probes read what branch changed, and build beside other tree.
##   Trees are written here, and compiler builds one pair of modules, since order of its search
##       paths is what swap rests on.

{.experimental: "strictFuncs".}

import std/[os, osproc, sequtils, strutils, unittest]
import ../../src/[findings, importers, layout]
import ./fixtures


const  #  Name projects of cases, and folder of clone that importer pins.
  PARSER = "contributor/common/parser"  ## Name project that others import.
  TAGGER = "contributor/bangu/tagger"  ## Name project that pins parser.
  CLONE = "dependencies/parser/"  ## Name folder of clone below importer.
  PROBES = TAGGER & "/" & PATH_PROBES  ## Locate probes of importer.


func treeImporter(folder: string, files: varargs[(string, string)]): Tree =
  ## Write parser of three modules, and importer whose search path reaches it in clone at folder.
  ##   Umbrella of parser imports one module, and nothing imports last one.
  result = @[
    entry(PARSER & "/src/parser.nim", "import ./parser/words\nexport words\n"),
    entry(PARSER & "/src/parser/words.nim",
      "const LISTS = staticRead(\"../../lists/words.txt\")\n"),
    entry(PARSER & "/src/parser/pages.nim", "discard\n"),
    entry(PARSER & "/lists/words.txt", "klama\n"),
    entry(TAGGER & "/nim.cfg", "--path:\"" & CLONE & folder & "/src\"\n"),
    entry(TAGGER & "/src/tagger.nim", "import std/options\nimport parser\n"),
    entry(PROBES, "import ../src/tagger\n"),
  ]
  for (path, content) in files: result.add entry(path, content)



suite "Importers":
  test "importer counts where its probes read changed file, along imports and literal reads":
    let tree = treeImporter(PARSER)
    for path in ["/src/parser.nim", "/src/parser/words.nim", "/lists/words.txt"]:
      check tree.importersReached([PARSER & path], [PARSER]) == @[TAGGER]
    # Neither module that no probe reads, nor change of importer itself, asks for count.
    for path in [PARSER & "/src/parser/pages.nim", TAGGER & "/src/tagger.nim", PROBES]:
      check tree.importersReached([path], [PARSER, TAGGER]).len == 0
    # Project whose change does not count is left out, as where command line names other one.
    check tree.importersReached([PARSER & "/src/parser.nim"], [TAGGER]).len == 0


  test "module that branch removed counts where importer names it still":
    # Case: rename of `words` breaks importer that imports it, and nothing said so (review).
    var tree = treeImporter(PARSER, (TAGGER & "/src/tagger.nim", "import parser/words\n"))
    tree.keepItIf(it.path != PARSER & "/src/parser/words.nim")
    let changed = [PARSER & "/src/parser/words.nim", PARSER & "/src/parser/tokens.nim"]
    check tree.importersReached(changed, [PARSER]) == @[TAGGER]
    check tree.importersReached(changed[1..1], [PARSER]).len == 0


  test "clone that holds project where it stood before its move names it still":
    # Case: 11 of 16 importers of tallier pinned commit from before its move (2026-12-28).
    let tree = treeImporter("curator/parser")
    check tree.importersReached([PARSER & "/src/parser/words.nim"], [PARSER]) == @[TAGGER]


  test "project with no probes, or with no path into clone, is no importer here":
    var tree = treeImporter(PARSER)
    tree.delete(tree.high)
    check tree.importersReached([PARSER & "/src/parser.nim"], [PARSER]).len == 0
    let by_path = @[
      entry(PARSER & "/src/parser.nim", "discard\n"),
      entry(PROBES, "import ../../../common/parser/src/parser\n"),
    ]
    check by_path.importersReached([PARSER & "/src/parser.nim"], [PARSER]).len == 0


  test "compiler builds importer with project of other tree in place of its pin":
    let
      root = repoTemp()
      beside = repoTemp()
    defer:
      removeDir(root)
      removeDir(beside)
    root.writeInto(TAGGER & "/nim.cfg", "--path:\"" & CLONE & "curator/parser/src\"\n")
    root.writeInto(PROBES, "import parser\necho PLACE\n")
    root.writeInto(TAGGER & "/" & CLONE & "curator/parser/src/parser.nim",
      "const PLACE* = \"pinned\"\n")
    beside.writeInto(PARSER & "/src/parser.nim", "const PLACE* = \"beside\"\n")

    proc printed(flags: string): string =
      ## Build probes with flags, and give what program prints.
      let (output, code) = execCmdEx(
        quoteShell(getCurrentCompilerExe()) & " r --hints:off --nimcache:" &
        quoteShell(root / "cache") & " " & flags & " " & quoteShell(root / PROBES))
      check code == 0
      output.strip

    check printed("") == "pinned"
    check printed(flagsBeside(root, TAGGER, beside)) == "beside"

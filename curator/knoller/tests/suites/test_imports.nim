## Hold every import of knoller to standard library, module inside `src/`, or umbrella of crier.
##   Import leaving `src/` reaches sibling project, which install of package lacks.
##   Import of package needs requirement and lock, and `knoller.nimble` requires compiler alone.
##   Crier is one sibling knoller reaches (`PROVENANCE.md`, Package).
##     Koch compiles both as one program, and Atlas clones whole repository.
##     So crier stands beside knoller here and in each such clone.
##     Copy of folder of knoller alone does not build.
##     Umbrella alone, so no module of crier is reached by wider path (Article I.6).
##   Copied as `curator/assayer/tests/suites/test_imports.nim`, which adds packages its nimble
##       file requires and files under `tests/`.
##   Copied as `curator/crier/tests/suites/test_imports.nim` and
##       `curator/bouncer/tests/suites/test_imports.nim` too, each of which reaches no sibling.
##   Fix to one is finished only when each other is checked (Article II.9).
##   Cost: statement is read by line, not by token.
##     Import is read outside triple-quoted string, where it opens line:
##       At column zero.
##       After `when …:` at column zero.
##       Two spaces deep in block of such `when`.
##     Import inside routine is unread.

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]


const  #  TODO: Document.
  DIRECTORY_SOURCE = currentSourcePath().parentDir.parentDir.parentDir / "src"
    ## Locate package sources every import stays inside.
  UMBRELLA_CRIER = DIRECTORY_SOURCE.parentDir.parentDir / "crier" / "src" / "crier"
    ## Locate umbrella of crier, as import names it, which is one path leaving package.
  KEYWORDS_IMPORT = ["import ", "include ", "from "]  ## List words opening import statement.


func splitTop(text: string): seq[string] =
  ## Split text at each comma outside brackets.
  var
    depth = 0
    start = 0
  for i, c in text:
    if c == '[': inc depth
    elif c == ']': dec depth
    elif c == ',' and depth == 0:
      result.add text[start ..< i]
      start = i + 1
  result.add text[start .. ^1]


func paths(statement: string): seq[string] =
  ## Read each module path one import statement names, bracket group expanded, pragma dropped.
  var text = statement
  while "{." in text:
    let open = text.find("{.")
    text = text[0 ..< open] & text[text.find(".}", open) + 2 .. ^1]
  if text.startsWith("from "):
    return @[text["from ".len ..< text.find(" import ")].strip]
  text = text[text.find(' ') + 1 .. ^1]
  for piece in text.splitTop:
    var item = piece.strip
    for word in [" except ", " as "]:
      if word in item: item = item[0 ..< item.find(word)]
    if item.len == 0: continue
    if '[' notin item:
      result.add item.strip(chars = {'"'})
      continue
    let prefix = item[0 ..< item.find('[')]
    for inner in item[item.find('[') + 1 ..< item.rfind(']')].splitTop:
      if inner.strip.len > 0: result.add prefix & inner.strip


func pathsImported(source: string): seq[string] =
  ## Read each module path source imports or includes, in order.
  var
    statement = ""
    depth = 0
    is_string = false
    is_when = false  # inside block of `when` at column zero, whose imports are module's
  for line in source.splitLines:
    if line.count("\"\"\"") mod 2 == 1: is_string = not is_string
    if statement.len > 0:
      statement.add " " & line.strip
      depth += line.count('[') - line.count(']')
    else:
      if is_string or line.len == 0: continue
      let indent = line.len - line.strip(trailing = false).len
      if indent == 0: is_when = line.startsWith("when ") and line.endsWith(":")
      elif not is_when or indent != 2: continue
      var text = line.strip
      if text.startsWith("when ") and ": import " in text: text = text[text.find(": ") + 2 .. ^1]
      if not KEYWORDS_IMPORT.anyIt(text.startsWith(it)): continue
      statement = text
      depth = text.count('[') - text.count(']')
    if depth > 0: continue
    result.add statement.paths
    statement = ""


func isReachable(module: string): bool =
  ## Tell whether import may reach module: one inside package, or umbrella of crier alone.
  module.startsWith(DIRECTORY_SOURCE & DirSep) or module == UMBRELLA_CRIER



suite "Imports":
  test "import paths read from statement, bracket group expanded":
    check pathsImported("import std/[os, strutils]\n") == @["std/os", "std/strutils"]
    check pathsImported("import ./[a {.all.}, b]\n") == @["./a", "./b"]  # pragma dropped
    check pathsImported("import ./[\n  a,\n  b,\n]\n") == @["./a", "./b"]  # spread group
    check pathsImported("from ./a import b, c\n") == @["./a"]
    check pathsImported("import std/os except getEnv\n") == @["std/os"]
    check pathsImported("include \"suites.nim\"\n") == @["suites.nim"]
    check pathsImported("when compileOption(\"profiler\"): import std/nimprof\n") ==
      @["std/nimprof"]
    check pathsImported("when compileOption(\"profiler\"):\n  import std/nimprof\n") ==
      @["std/nimprof"]  # block of `when` at module level


  test "import inside string or block names nothing":
    check pathsImported("const s = \"\"\"\nimport ./a\n\"\"\"\n").len == 0  # string
    check pathsImported("proc f() =\n  import ./a\n").len == 0  # indented, unread
    check pathsImported("when x:\n  proc f() =\n    import ./a\n").len == 0  # routine in block


  test "import of module of crier past its umbrella, or of other sibling, leaves package":
    check isReachable(UMBRELLA_CRIER)
    check isReachable(DIRECTORY_SOURCE / "knoller" / "chain")
    check not isReachable(UMBRELLA_CRIER / "report")  # module of crier past its umbrella
    check not isReachable(UMBRELLA_CRIER.parentDir.parentDir.parentDir / "audit" / "src" / "audit")


  test "every import is standard library, module inside src, or umbrella of crier":
    var count = 0
    for path in walkDirRec(DIRECTORY_SOURCE):
      if not path.endsWith(".nim"): continue
      for imported in readFile(path).pathsImported:
        inc count
        if imported.startsWith("std/"): continue
        let module = (path.parentDir / imported).normalizedPath
        check module.isReachable
        check fileExists(if module.endsWith(".nim"): module else: module & ".nim")
    check count > 0  # walk read imports, so check above is not vacuous

## Hold that declaration carries doc (Article VI.1).
##   Hold too where it states its doc and its type (VI.9, X.12; STYLE.md §5).
##   Each breach is reported and fixed.
##   Doc of several lines, routine doc and default literal of other type are neither.
##   Fix changes nothing else, and nothing second time.
##   Missing doc is held over each kind and shape of declaration, and over what passes.
##   Cases held: value or signature of this repository running past its first line.
##     Each is named where it stands.

{.experimental: "strictFuncs".}

import std/[json, os, osproc, sequtils, strutils, tempfiles, unittest]
import ../../src/knoller/[declarations, reports]
import ./readings


const  #  Give help of each finding on docs.
  HELP_POSITION = "; help: move the doc to the place that the message names"
    ## Give help of doc off its place.
  HELP_DOC = "; help: write a doc that says what the declaration is or does"
    ## Give help of declaration with no doc.
  HELP_KEYWORD = "; help: write the doc of the section on its keyword line, after `#` and two " &
    "spaces"
    ## Give help of section with bare keyword.
  HELP_NOTE = "; help: move the design note out of the doc, and write the doc in place of " &
    "`TODO: Document.`"
    ## Give help of doc holding design note.
  HELP_FORWARD = "; help: move the doc of the routine to its forward declaration"
    ## Give help of forward declaration with no doc.


func fixed(source: string): string =
  ## Fix docs, then defaults, of source, as `koch fix` does.
  let docs = fixDocs("a.nim", source).source
  fixDefaults("a.nim", docs).source


func isSettled(source: string): bool =
  ## Decide whether source reports no declaration finding and fixes to itself again.
  source.isSettledBy(checkDocs("a.nim", source), fixDocs("a.nim", source)) and
      source.isSettledBy(checkDefaults("a.nim", source), fixDefaults("a.nim", source))


func documented(source: string): string =
  ## Write missing docs of source, as `koch fix` does.
  fixDocsMissing("a.nim", source).source


func isDocumented(source: string): bool =
  ## Decide whether source reports no missing doc, and fix writes nothing to it.
  checkDocsMissing("a.nim", source).len == 0 and source.documented == source


proc docsRead(source: string): tuple[module: string, docs: seq[(string, string)]] =
  ## Read doc of module and of each entry, as `nim jsondoc` of compiler building suite reads them.
  ##   `nim jsondoc` reads source under one-line doc of module.
  ##   `--docInternal` lists private name too.
  ##     So doc of name no `*` exports reads where Nim reads it.
  let directory = createTempDir("docs", "")
  defer: removeDir(directory)
  writeFile(directory / "a.nim", "## Module.\n\n" & source)
  let (output, code) = execCmdEx(getCurrentCompilerExe().quoteShell &
    " jsondoc --docInternal --hints:off --warnings:off -o:" & quoteShell(directory / "a.json") &
    " " & quoteShell(directory / "a.nim"))
  doAssert code == 0, "Compiler refused source; got `" & output & "`."
  let page = parseFile(directory / "a.json")
  result.module = page{"moduleDescription"}.getStr
  for entry in page{"entries"}.getElems:
    result.docs.add (entry{"name"}.getStr, entry{"description"}.getStr)



suite "Declarations":
  test "one-line doc of type, field, binding and enum member joins its line where it fits":
    let breach = "type\n  Kind {.pure.} = enum\n    ## Kind of thing.\n    A\n      ## First.\n" &
      "    B = 2\n      ## Second.\n\n  Obj* = object\n    ## Holder.\n    x*: int\n" &
      "      ## Count.\n\nconst\n  N* = 3\n    ## Size.\nlet m = 1\n  ## Mass.\n"
    check checkDocs("a.nim", breach).mapIt(it.line) == @[2, 4, 6, 9, 11, 15, 17]
    check breach.fixed == "type\n  Kind {.pure.} = enum  ## Kind of thing.\n    A  ## First.\n" &
      "    B = 2  ## Second.\n\n  Obj* = object  ## Holder.\n    x*: int  ## Count.\n\n" &
      "const\n  N* = 3  ## Size.\nlet m = 1  ## Mass.\n"
    check breach.fixed.isSettled
    check fixDocs("a.nim", breach).fixed[0].rule == Rule.PositionDoc


  test "doc that cannot join takes next line, one level in; trailing doc too wide moves there":
    let
      value = "  NAME = \"" & "x".repeat(60) & "\""
      doc = "## " & "y".repeat(40)
      settled = "const\n" & value & "\n    " & doc & "\n"
    check ("const\n" & value & "\n      " & doc & "\n").fixed == settled  # re-indented
    check ("const\n" & value & "  " & doc & "\n").fixed == settled  # 116 runes split
    check settled.isSettled


  test "doc of several lines, routine doc, and line that is no declaration stay":
    for kept in [
      "const\n  N = 3\n    ## Size,\n    ##   in units.\n",
      "proc f() =\n  ## Do.\n  discard\n",
      "func f(): int = 1\n  ## One.\n",
      "const\n  N = a +\n    b\n    ## Sum.\n",
      "const\n  T = [\n    1,\n  ]\n    ## Table.\n",
      "const N = 3  # Why.\n  ## Size.\n",
      "proc f() =\n  let x = 1\n  ## Next.\n",
      "const N = 3  ## Size,\n             ##   in units.\n",  # continued trailing doc
    ]:
      check kept.isSettled


  test "doc above its declaration moves after it: onto its line where it fits, else next line":
    # Case held (ruling on rule 5 of #443): `type Order` of `pga/cayleys.nim` of PGA library at
    #     `3d9696e`, line 47.
    #   Its doc stands on line above it, below code.
    let order = "import std/math\n\n## Define type definition for transwedge order.\n" &
      "type Order = distinct range[0..DIMENSIONS]\n#func `<=`(a, b: Order): bool {.borrow.}\n"
    check checkDocs("a.nim", order).mapIt((it.line, it.brief)) == @[
      (4, "doc stands after its declaration, never above it; got it above `type Order`" &
        HELP_POSITION),
    ]
    check order.fixed == "import std/math\n\ntype Order = distinct range[0..DIMENSIONS]  ## " &
      "Define type definition for transwedge order.\n#func `<=`(a, b: Order): bool {.borrow.}\n"
    check order.fixed.isSettled
    check fixDocs("a.nim", order).origin == @[1, 2, 4, 5, 6]  # joined line traces to declaration
    check "## Module.\n\n## Size.\nconst N = 3\n".fixed == "## Module.\n\nconst N = 3  ## Size.\n"
      # doc above declaration past start of file moves; doc opening file stays (below)
    let kinds = "## Module.\n\n# Sizes.\n## Size.\nconst N* = 3\n\n## Mass.\nlet m = 1.0\n\n" &
      "type\n  Box = object  ## Box.\n    width: int  ## Width.\n\n" &
      "    ## Depth.\n    depth: int\n" &
      "  Kind = enum  ## Kind.\n    A  ## First.\n\n    ## Second.\n    B\n\n" &
      "## Name, " & "x".repeat(60) & ".\nconst NAME = \"" & "y".repeat(40) & "\"\n\n" &
      "## Pair,\n##   held twice.\nconst P = (1, 1)\n\n## Table.\nconst T = [\n  1,\n]\n"
    check checkDocs("a.nim", kinds).mapIt(it.line) == @[5, 8, 15, 20, 23, 27, 30]
      # doc of module opens file, so `# Sizes.` and doc below it stand past it
    check kinds.fixed == "## Module.\n\n# Sizes.\nconst N* = 3  ## Size.\n\n" &
      "let m = 1.0  ## Mass.\n\n" &
      "type\n  Box = object  ## Box.\n    width: int  ## Width.\n\n    depth: int  ## Depth.\n" &
      "  Kind = enum  ## Kind.\n    A  ## First.\n\n    B  ## Second.\n\n" &
      "const NAME = \"" & "y".repeat(40) & "\"\n  ## Name, " & "x".repeat(60) & ".\n\n" &
      "const P = (1, 1)\n  ## Pair,\n  ##   held twice.\n\nconst T = [\n  1,\n]  ## Table.\n"
        # where missing doc writes it: joined where it fits, else next line; value at its close
    check kinds.fixed.isSettled


  test "doc under no code or doc stays as doc of module, and declaration below takes its own":
    # Rulings `D3 a` and `D1 a` of #980:
    #   `nim doc` reads doc that only blank lines and `#` comments stand above as doc of module.
    #   So doc position leaves it, and missing doc reads declaration below it as one holding none.
    const opening = [
      ("## Size.\nconst N* = 3\n", 2, "## Size.\nconst N* = 3  ## TODO: Document.\n"),
      (
        "## Size,\n##   in units.\nconst N* = 3\n",
        3,
        "## Size,\n##   in units.\nconst N* = 3  ## TODO: Document.\n",
      ),  # doc of several lines
      ("## Mass.\nlet m = 1.0\n", 2, "## Mass.\nlet m = 1.0  ## TODO: Document.\n"),
      (
        "## Box.\ntype Box = object\n  width: int  ## Width.\n",
        2,
        "## Box.\ntype Box = object  ## TODO: Document.\n  width: int  ## Width.\n",
      ),
      (
        "## Do.\nproc f() =\n  discard\n",
        2,
        "## Do.\nproc f() =\n  ## TODO: Document.\n  discard\n",
      ),  # routine, whose doc above neither rule moves
      (
        "# Copyright 2026.\n\n## Products.\nconst N* = 3\n",
        4,
        "# Copyright 2026.\n\n## Products.\nconst N* = 3  ## TODO: Document.\n",
      ),  # under license header and blank line
      (
        "#[\n  License.\n]#\n## Products.\nconst N* = 3\n",
        5,
        "#[\n  License.\n]#\n## Products.\nconst N* = 3  ## TODO: Document.\n",
      ),  # under block comment
      (
        "\n## Size.\nconst N* = 3\n",
        3,
        "\n## Size.\nconst N* = 3  ## TODO: Document.\n",
      ),  # under blank line alone
    ]
      ## List source opening with doc of module, line of declaration below it, and source missing
      ##     doc writes.
    for (source, line, documented) in opening:
      checkpoint source
      check source.isSettled  # doc position moves nothing, and fix writes nothing
      check checkDocsMissing("a.nim", source).mapIt(it.line) == @[line]
      check source.documented == documented
      check documented.isDocumented
      check documented.isSettled


  test "doc that block, value or declaration above may own, and doc of local binding, stay":
    for kept in [
      "proc f() =\n  ## Do.\n  echo 1\n\n  ## Note.\n  let x = 1\n  echo x\n",  # local binding
      "type\n  Box = object\n\n    ## Box.\n    width: int\n",  # type's own, as missing doc reads
      "const A = 1  ## One.\n## Two.\nconst B = 2\n",  # right below declaration: hand decides
      "const\n  A = [\n    1,\n  ]\n  ## Doc.\n  B = 2\n",  # after value over lines
      "## Size.\nconst N = 3  ## Count.\n",  # declaration holding doc of its own
    ]:
      check kept.isSettled


  test "one-line doc inside value over lines moves after `=` where it fits, else after close":
    let breach = "const\n  Cayley1D* =\n    ## Define map.\n    array[Basis, seq[BasisSigned]]\n" &
      "  TABLE = [\n    ## Table.\n    1,\n  ]\n" &
      "proc f() =\n  ## Do.\n  let pairs = @[\n    ## Pairs.\n    (1, 2),\n  ]\n  echo pairs\n"
    check checkDocs("a.nim", breach).mapIt((it.line, it.brief)) == @[
      (2, "doc of value over lines stands after `=` ending its first line; got it below " &
        "`const Cayley1D`" & HELP_POSITION),
      (5, "doc of value over brackets stands after its close; got it below `const TABLE`" &
        HELP_POSITION),
      (11, "doc of value over brackets stands after its close; got it below `let pairs`" &
        HELP_POSITION),
    ]
    check breach.fixed == "const\n  Cayley1D* =  ## Define map.\n" &
      "    array[Basis, seq[BasisSigned]]\n  TABLE = [\n    1,\n  ]  ## Table.\n" &
      "proc f() =\n  ## Do.\n  let pairs = @[\n    (1, 2),\n  ]  #  Pairs.\n  echo pairs\n"
        # Where `nim doc` reads it, as `Cayley1D* =  ## …` of `pga/cayleys.nim` writes it (D1 b
        #     of #1020).
        # Local doc after `#` and two spaces, since `nim doc` reads none (D1 b of #1020).
    check breach.fixed.isSettled


  test "doc trailing line keeps each line lexer joins to it, so no fix splits it in two":
    # Case held: source below, found by hand on `main` at `6905e55e`.
    #   `koch fix` wrote it as `const Y* =  ## Doc of Y …` and `2  ##   And wraps here.`: one doc
    #       became two.
    #   Domain: each line opening value over lines, at each reach, and doc holding design note.
    #     Each has doc line below it that lexer joins to doc trailing line above.
    let found = "const Y* =  ## Doc of Y that runs on past one line,\n" &
      "  ##   and wraps here.\n  2\n"
    check found.docsRead.docs == @[("Y", "Doc of Y that runs on past one line, and wraps here.")]
      # one doc, as lexer joins it
    check checkDocs("a.nim", "## Module.\n\n{.experimental: \"strictFuncs\".}\n\n" & found).len == 0
    check found.isSettled
    for kept in [
      "const T* = [  ## Table,\n  ##   of one.\n  1,\n]\n",
      "const C* = max(  ## Call,\n  ##   of two.\n  1, 2)\n",
      "const\n  Y* =  ## Doc,\n    ##   wraps.\n    2\n",  # in section
    ]:
      checkpoint kept
      check kept.isSettled
      check kept.fixed.docsRead == kept.docsRead
    let noted = "const N* = 3  ## TODO: Later.\n## Since it grows.\n"
    check noted.docsRead.docs == @[("N", "TODO: Later. Since it grows.")]
    check checkDocsMissing("a.nim", noted).len == 1
    check noted.documented == noted  # note runs on below its line, so hand moves it whole


  test "trailing doc of several lines inside body takes next line, one level in, after its mark":
    # Case as found (#1221): line 1316 of `design/checks.nim` of `dance_ontology` at `6644fee7f`.
    #   Its doc took `#` and two spaces where it stood.
    #   `#` line below trailing comment joins it not, so comment form closed first line inside
    #       sentence.
    # Doc of several lines does not fit its declaration's line.
    #   So it takes next line (STYLE.md §5), where it stays one comment.
    let bend = "proc f*() =\n  ## Do.\n  const\n    bend = 1.2  ## Count turns one must still\n" &
      "                ##   carry.\n  discard bend\n"
    check checkDocs("a.nim", bend).mapIt((it.line, it.brief)) == @[
      (4, "doc of several lines inside body takes next line, one level in, after `#` and two " &
        "spaces, since `#` line below trailing comment joins it not; got it trailing " &
        "`const bend`; help: move the doc to the place that the message names"),
    ]
    check bend.fixed == "proc f*() =\n  ## Do.\n  const\n    bend = 1.2\n" &
      "      #  Count turns one must still\n      #    carry.\n  discard bend\n"
    check bend.fixed.isSettled
    let local = "proc f*() =\n  ## Do.\n  let y =  ## Doc,\n    ##   wraps.\n    2\n  discard y\n"
    check local.fixed == "proc f*() =\n  ## Do.\n  let y =\n    #  Doc,\n    #    wraps.\n" &
      "    2\n  discard y\n"  # value over lines holds it as its first lines
    check local.fixed.isSettled
    check local.fixed.docsRead == local.docsRead
    let
      stub = "proc f*() =\n  ## Do.\n  const\n"
      widening = stub & "    bend = 1.2  ## Count turns of\n     ##   " & "x".repeat(89) & ".\n" &
        "  discard bend\n"  # moved line runs one past width, so hand moves it
      wide = stub & "    bend = " & "1.0 + ".repeat(17) & "1.0  ## Count turns of\n" &
        "      ##   carry.\n  discard bend\n"  # code line runs past width already; move narrows it
    check widening.fixed == widening
    check checkDocs("a.nim", widening).mapIt(it.line) == @[4]
    check wide.fixed == stub & "    bend = " & "1.0 + ".repeat(17) & "1.0\n" &
      "      #  Count turns of\n      #    carry.\n  discard bend\n"
    check wide.fixed.isSettled


  test "doc inside value opening `block` moves above its declaration, after `#` and two spaces":
    # Case held: `lut_grade_by_basis` of `func grade*` in `pga/algebra.nim` of PGA library at
    #     `3d9696e`, line 343.
    #   Its doc opens body of `block:`, where `nim doc` reads none.
    #   Ruling D1 c of #1020 moves it above, with blank line above it.
    #   D1 b marks it `#` and two spaces, so expectation of `#` and one space moves with D1 b.
    #   Domain:
    #     Top level, section, local, under `if`, and label.
    #     Doc of several lines, and doc after blank line in body.
    let grade = "func grade*(b: Basis): Grade {.noinit.} =\n" &
      "  ## Count number of vector basis elements present in factorization of basis.\n" &
      "  ##   I.e. number of full dimensions occupied by given basis.\n" &
      "  const lut_grade_by_basis = block:\n    ## Construct LUT for grade of basis element.\n" &
      "    var lut: array[Basis, Grade]\n" &
      "    for b in Basis: lut[b] = Grade(b.toFlags.countSetBits)\n    lut\n\n" &
      "  lut_grade_by_basis[b]\n"
    check checkDocs("a.nim", grade).mapIt((it.line, it.brief)) == @[
      (4, "doc of value opening `block` stands above its declaration, after `#` and two " &
        "spaces; got it inside block of `const lut_grade_by_basis`" & HELP_POSITION),
    ]
    check grade.fixed == grade.replace(
      "basis.\n  const lut_grade_by_basis = block:\n    ## Construct LUT for grade of basis " &
        "element.\n",
      "basis.\n\n  #  Construct LUT for grade of basis element.\n" &
        "  const lut_grade_by_basis = block:\n",
    )  # routine's doc stands above, so blank line goes between
    check grade.fixed.isSettled
    check grade.fixed.spellingsCode == grade.spellingsCode
    for (breach, settled) in [
      (
        "const A* = 1  ## A.\nconst B* = block:\n  ## Doc,\n  ##   of two lines.\n  2\n",
        "const A* = 1  ## A.\n\n#  Doc,\n#    of two lines.\nconst B* = block:\n  2\n",
      ),  # top level, under code: outline keeps its step past mark
      (
        "const\n  C* = block:\n    ## Doc.\n    3\n  D* = block outer:\n    ## Doc.\n    4\n",
        "const\n  #  Doc.\n  C* = block:\n    3\n\n  #  Doc.\n  D* = block outer:\n    4\n",
      ),  # section: keyword opens its body, so first name takes no blank line
      (
        "proc f*() =\n  if true:\n    let e = block:\n      ## Doc.\n      5\n    discard e\n",
        "proc f*() =\n  if true:\n    #  Doc.\n    let e = block:\n      5\n    discard e\n",
      ),  # opens body of `if`, so no blank line
      ("var g* = block:\n\n  ## Doc.\n  6\n", "#  Doc.\nvar g* = block:\n  6\n"),  # file opens
      (
        "proc f*() =\n  ## Do.\n\n  # Read.\n  let h = block:\n    ## Doc.\n    7\n  discard h\n",
        "proc f*() =\n  ## Do.\n\n  # Read.\n  #  Doc.\n  let h = block:\n    7\n  discard h\n",
      ),  # stage comment above heads paragraph, so doc takes no blank line below it
    ]:
      checkpoint breach
      check checkDocs("a.nim", breach).len > 0
      check checkDocs("a.nim", breach).allIt(it.brief.startsWith("doc of value opening `block`"))
      check breach.fixed == settled
      check settled.isSettled
      check settled.spellingsCode == breach.spellingsCode
      check settled.docsRead == breach.docsRead  # `nim doc` reads neither place


  test "doc after `block:` moves above its declaration, after `#` and two spaces":
    # Case held: `const X* = block:  ## Doc of X.`, which knoller at `6905e55e` passed with no
    #     finding.
    #   Knoller passed it though `nim doc` reads none after `block:` (suite "Article VI.9").
    #   D1 b of #1020 marks it `#` and two spaces, so expectation of `#` and one space moves with
    #       D1 b.
    #   Domain: top level, section, local, label, doc lexer joins over lines, and other doc too.
    let found = "const X* = block:  ## Doc of X.\n  1\n"
    check checkDocs("a.nim", found).mapIt((it.line, it.brief)) == @[
      (1, "doc of value opening `block` stands above its declaration, after `#` and two " &
        "spaces; got it after `block:` of `const X`" & HELP_POSITION),
    ]
    check found.fixed == "#  Doc of X.\nconst X* = block:\n  1\n"
    check found.fixed.isSettled
    check found.fixed.docsRead == found.docsRead  # `nim doc` reads neither place
    for (breach, settled, name) in [
      (
        "const A* = 1  ## A.\nconst B* = block outer:  ## Doc,\n  ##   of two lines.\n  2\n",
        "const A* = 1  ## A.\n\n#  Doc,\n#    of two lines.\nconst B* = block outer:\n  2\n",
        "const B",
      ),  # lexer joins second line to doc after `block outer:`, so both move
      (
        "const\n  C* = block:  ## Doc.\n    3\n",
        "const\n  #  Doc.\n  C* = block:\n    3\n",
        "const C",
      ),
      (
        "proc f*() =\n  ## Do.\n  let d = block:  ## Doc.\n    4\n  discard d\n",
        "proc f*() =\n  ## Do.\n\n  #  Doc.\n  let d = block:\n    4\n  discard d\n",
        "let d",
      ),
    ]:
      checkpoint breach
      check checkDocs("a.nim", breach).mapIt(it.brief) == @[
        "doc of value opening `block` stands above its declaration, after `#` and two spaces; " &
          "got it after `block:` of `" & name & "`" & HELP_POSITION,
      ]
      check breach.fixed == settled
      check settled.isSettled
      check settled.spellingsCode == breach.spellingsCode
      check settled.docsRead == breach.docsRead
    for twice in [
      "# Note.\nconst E* = block:  ## Doc.\n  5\n",
      "# Note.\nconst E* = block:\n  ## Doc.\n  5\n",
    ]:
      checkpoint twice
      check checkDocs("a.nim", twice).mapIt(it.brief) == @[
        "doc of value opening `block` stands above its declaration, as one doc; got comment " &
          "above `const E` and other doc of it, which hand joins" & HELP_POSITION,
      ]
      check twice.fixed == twice
      check twice.isDocumented


  test "doc above value opening `block` takes `#` and two spaces, blank line above it":
    # Ruling D1 c of #1020:
    #   `nim doc` reads no doc above keyword.
    #   `##` above declaration at top level joins doc of module, which `#` avoids.
    # D1 b marks such doc `#` and two spaces, so expectation of `#` and one space moves with D1 b.
    # Inside body, `#` and one space stays plain comment, since stage comment stands there (VI.4).
    # Domain: `##`, `#` and one space, and `#` and two spaces, at each reach, under:
    #   Code.
    #   Doc of routine, other declaration or module.
    #   Line opening body.
    for kept in [
      "## Module.\n\n#  Doc.\nconst A* = block:\n  1\n",  # blank line above
      "const\n  #  Doc.\n  B* = block:\n    2\n",  # first in section, under keyword
      "proc f*() =\n  ## Do.\n\n  #  Doc,\n  #    of two lines.\n  const c = block:\n    3\n" &
        "  discard c\n",  # local, outline
      "proc f*() =\n  if true:\n    #  Doc.\n    let d = block:\n      4\n    discard d\n",
      "proc f*() =\n  ## Do.\n  let e = block:\n    5\n  discard e\n",  # routine's doc, none of `e`
      "## Module.\nconst F* = block:\n  6\n",  # doc of module stays (#980)
      "const G* = 7  ## G,\n## held twice.\nconst H* = block:\n  8\n",  # lexer joins it to `G`
      "proc f*() =\n  ## Do.\n  # Read.\n  const c = block:\n    3\n  discard c\n",
        # stage comment below routine's doc, which is no doc of `c`
      "proc f*() =\n  ## Do.\n\n  # Doc,\n  #   of two lines.\n  const c = block:\n    3\n" &
        "  discard c\n",  # local plain comment stays
      "test \"t\":\n  #  Doc of test.\n  let x = block:\n    1\n  check x == 1\n",
        # Doc opening body that call opens is that call's, as above local keyword.
        # Change of D1 b of #1020 marks it, so `##` there moves to test of call doc.
    ]:
      checkpoint kept
      check kept.isSettled
    let opening = "{.experimental: \"strictFuncs\".}\n\n"
    for (breach, settled, brief) in [
      (
        opening & "## Doc.\nconst A* = block:\n  1\n",
        opening & "#  Doc.\nconst A* = block:\n  1\n",
        "doc above value opening `block` takes `#` and two spaces, since `nim doc` reads none " &
          "there; got `##` above `const A`",
      ),
      (
        "const A* = 1  ## A.\n#  Doc.\nconst B* = block:\n  2\n",
        "const A* = 1  ## A.\n\n#  Doc.\nconst B* = block:\n  2\n",
        "doc above value opening `block` takes blank line above it; got no blank line above doc " &
          "of `const B`",
      ),
      (
        "proc f*() =\n  ## Do.\n  #  Doc.\n  const c = block:\n    3\n  discard c\n",
        "proc f*() =\n  ## Do.\n\n  #  Doc.\n  const c = block:\n    3\n  discard c\n",
        "doc above value opening `block` takes blank line above it; got no blank line above doc " &
          "of `const c`",
      ),
      (
        "const\n  A* = 1\n  ## Doc,\n  ##   of two lines.\n  B* = block:\n    2\n",
        "const\n  A* = 1\n\n  #  Doc,\n  #    of two lines.\n  B* = block:\n    2\n",
        "doc above value opening `block` takes `#` and two spaces, since `nim doc` reads none " &
          "there; got `##` above `const B`",
      ),  # both at once
      (
        "proc f*() =\n  if true:\n    ## Doc.\n    let d = block:\n      4\n    discard d\n",
        "proc f*() =\n  if true:\n    #  Doc.\n    let d = block:\n      4\n    discard d\n",
        "doc above value opening `block` takes `#` and two spaces, since `nim doc` reads none " &
          "there; got `##` above `let d`",
      ),
      (
        "## Module.\n\n# Doc,\n#   of two lines.\nconst A* = block:\n  1\n",
        "## Module.\n\n#  Doc,\n#    of two lines.\nconst A* = block:\n  1\n",
        "doc above value opening `block` takes `#` and two spaces, since `nim doc` reads none " &
          "there; got plain `#` comment above `const A`",
      ),  # form #1070 wrote, at global reach
      (
        "const\n  A* = 1\n  # Doc.\n  B* = block:\n    2\n",
        "const\n  A* = 1\n\n  #  Doc.\n  B* = block:\n    2\n",
        "doc above value opening `block` takes `#` and two spaces, since `nim doc` reads none " &
          "there; got plain `#` comment above `const B`",
      ),  # in section, both at once
    ]:
      checkpoint breach
      check checkDocs("a.nim", breach).mapIt(it.brief) == @[brief & HELP_POSITION]
      check breach.fixed == settled
      check settled.isSettled
      check settled.spellingsCode == breach.spellingsCode
    check (opening & "## Doc.\nconst A* = block:\n  1\n").docsRead.module == "Module.Doc."
    check (opening & "#  Doc.\nconst A* = block:\n  1\n").docsRead.module == "Module."


  test "doc of value opening `block` that opens on more than two `#` moves as one doc":
    # Case held (review of #1070, probe of `declarations` at `2ed7a769`): `### Doc.` above
    #     `const B`.
    #   Fix wrote it as `## Doc.`, and second fix as `# Doc.`.
    #   D1 b of #1020 marks it `#` and two spaces, so expectation of `#` and one space moves with
    #       D1 b.
    #   Domain: three and four `#`, above declaration and first in body, with outline line.
    let found = "const A* = 1  ## A.\n\n### Doc.\nconst B* = block:\n  2\n"
    check found.fixed == "const A* = 1  ## A.\n\n#  Doc.\nconst B* = block:\n  2\n"
    for hashes in ["###", "####"]:
      for breach in [
        "const A* = 1  ## A.\n\n" & hashes & " Doc,\n" & hashes & "   of two lines.\n" &
          "const B* = block:\n  2\n",
        "const A* = 1  ## A.\n\nconst B* = block:\n  " & hashes & " Doc,\n  " & hashes &
          "   of two lines.\n  2\n",
      ]:
        checkpoint breach
        check breach.fixed ==
          "const A* = 1  ## A.\n\n#  Doc,\n#    of two lines.\nconst B* = block:\n  2\n"
        check breach.fixed.isSettled


  test "each name of section reads as value opening `block`, past section nested in body":
    # Case held: `LUT_INITIAL_BY_PAIR` of `src/ricysoho/clusters.nim` of `ricysoho`, line 99.
    #   It stands below value whose block nests `let` section.
    #   Doc position read its doc nowhere.
    #   Domain: name below nested `let`, `var` and `const`, at top level and in routine.
    let clusters = "const\n  LUT_PERMISSIBLE_BY_PAIR = block:\n" &
      "    ## jdice ro zunsna remei ja'i le vo javni pe `CLL 3.6`\n" &
      "    var lut: PairsJudged\n    for a in CONSONANTS:\n      for b in CONSONANTS:\n" &
      "        let\n          is_doubled = a == b  # le pamoi javni\n" &
      "        lut[a][b] = not is_doubled\n    lut\n  LUT_INITIAL_BY_PAIR = block:\n" &
      "    ## jdice ro boi remei ja'i le liste pe `CLL 3.7`\n    var lut: PairsJudged\n" &
      "    for pair in PAIRS_INITIAL: lut[pair[0]][pair[1]] = true\n    lut\n"
        # lines 76 to 103 of `clusters.nim`, nested section cut to one name
    check checkDocs("a.nim", clusters).mapIt(it.line) == @[2, 11]
    check clusters.fixed == clusters.multiReplace(
      ("  LUT_PERMISSIBLE_BY_PAIR = block:\n    ## jdice ro zunsna",
        "  #  jdice ro zunsna"),
      ("pe `CLL 3.6`\n", "pe `CLL 3.6`\n  LUT_PERMISSIBLE_BY_PAIR = block:\n"),
      ("    lut\n  LUT_INITIAL_BY_PAIR = block:\n    ## jdice ro boi",
        "    lut\n\n  #  jdice ro boi"),
      ("pe `CLL 3.7`\n", "pe `CLL 3.7`\n  LUT_INITIAL_BY_PAIR = block:\n"),
    )  # first name under bare keyword takes no blank line, second one does; mark of D1 b
    check clusters.fixed.isSettled
    check clusters.fixed.spellingsCode == clusters.spellingsCode
    for nested in ["let", "var", "const"]:
      for (head, margin) in [("const\n", "  "), ("proc f*() =\n  let\n", "    ")]:
        let breach = head & margin & "A = block:\n" & margin & "  " & nested & "\n" & margin &
          "    x = 1\n" & margin & "  x\n" & margin & "B = block:\n" & margin & "  ## Doc.\n" &
          margin & "  2\n"
        checkpoint breach
        check checkDocs("a.nim", breach).mapIt(it.line) == @[head.count('\n') + 5]
        check breach.fixed == breach.replace(
          margin & "  x\n" & margin & "B = block:\n" & margin & "  ## Doc.\n",
          margin & "  x\n\n" & margin & "#  Doc.\n" & margin & "B = block:\n",
        )
        check breach.fixed.isSettled


  test "statement in body of value opening `block` declares nothing, so fix leaves body alone":
    # Case held (review of #1070, probe of `declarations` at `2ed7a769`): labelled `block search:`
    #     in body of `const X`.
    #   Doc position read it as line declaring in `const`, and gave blank line inside body.
    #   Domain: labelled `block` and assignment opening `block`, in value of `const`, `let` and
    #       `var`.
    #     Each stands at top level, in section, and in routine alone and in section.
    let found = "const X* = block:\n  var r = 0\n  # Search.\n  block search:\n    r = 1\n  r\n"
    check checkDocs("a.nim", found).len == 0
    check fixDocs("a.nim", found).source == found
    for keyword in ["const", "let", "var"]:
      for (opener, inner) in [("block search:", "r = 1"), ("r = block:", "2")]:
        for (head, margin, tail) in [
          ("#  Make X.\n" & keyword & " X* = block:\n", "  ", ""),
          (keyword & "\n  #  Make X.\n  X* = block:\n", "    ", ""),
          ("proc f*() =\n  ## Do.\n  " & keyword & " x = block:\n", "    ", "  discard x\n"),
          ("proc f*() =\n  ## Do.\n  " & keyword & "\n    x = block:\n", "      ", "  discard x\n"),
        ]:
          let kept = head & margin & "var r = 0\n" & margin & "# Search.\n" & margin & opener &
            "\n" & margin & "  " & inner & "\n" & margin & "r\n" & tail
          checkpoint kept
          check kept.isSettled


  test "doc of routine named in backticks stays its own, above value opening `block`":
    # Case held: `∪` of `pga/operators.nim` of PGA library at `3d9696e`, line 401.
    #   Doc position read its doc as doc of `const 𝐞̄ₙ` right below it, and wrote it as `#`.
    #   Domain: operator of each routine kind, and under `when`.
    for kept in [
      "when IS_RIGID:\n  func `∪`*(m: Multivector): Multivector =\n" &
        "    ## Get right antisupport of multivector, i.e. 𝐦∪ = 𝐦 ∧ (𝐞̄ₙ ∨ 𝐦★).\n" &
        "    const 𝐞̄ₙ = block:\n      let h = Basis.horizon\n" &
        "      h.basis.initElement(if h.is_negated: -1 else: 1)\n    m ∧ (𝐞̄ₙ ∨ ★m)\n",
        # lines 395 and 400 to 405 of `pga/operators.nim`, as found
      "when true:\n  func `∪`*(m: int): int =\n    ## Get antisupport.\n    const e = block:\n" &
        "      1\n    m + e\n",
      "proc `+`*(a, b: int): int =\n  ## Add.\n  let s = block:\n    a + b\n  s\n",
      "template `-`*(a: int): int =\n  ## Negate.\n  let s = block:\n    -a\n  s\n",
      "macro `@`*(a: untyped): untyped =\n  ## Quote.\n  let s = block:\n    a\n  s\n",
      "iterator `..<`*(a, b: int): int =\n  ## Walk.\n  let s = block:\n    a\n  yield s\n",
      "method `$`*(a: Base): string =\n  ## Show.\n  let s = block:\n    \"a\"\n  s\n",
      "converter `!`*(a: int): bool =\n  ## Convert.\n  let s = block:\n    a > 0\n  s\n",
    ]:
      checkpoint kept
      check checkDocs("a.nim", kept).len == 0
      check kept.fixed == kept
    # Doc after blank line moves to line below signature, as doc of routine of plain name does.
    let apart = "func `*`*(a, b: int): int =\n\n  ## Scale.\n  let s = block:\n    a * b\n  s\n"
    check checkDocs("a.nim", apart).mapIt(it.line) == @[1]
    check apart.fixed == apart.replace("=\n\n", "=\n")
    check apart.fixed.isSettled


  test "doc of foreign routine stays its own, above local section and value opening `block`":
    # Case held: `parseLojban` of `src/javascript/bridge.nim` of `ricysoho`, line 151.
    #   Its doc stands right below its signature.
    #   Knoller at `acf3b160` read that doc as doc of `let` section below it, and marked it `#` and
    #       two spaces.
    #     It did so since routine `{.exportc.}` marks has no head.
    #   Doc of value opening `block` read so too since #1070.
    #   Domain: section and value opening `block`, under signature:
    #     Of one line and of several.
    #     Of each foreign mark.
    #     Of routine of each kind.
    let found = "proc parseLojban*(text: cstring): JsObject {.exportc.} =\n" &
      "  ## tcidu le selci'a ta'i lo prosa\n  let\n    source = $text\n  source.read\n"
        # lines 150, 151 and 162 to 164 of `bridge.nim`, doc cut to one line
    check checkDocs("a.nim", found).len == 0
    check found.fixed == found
    for mark in ["exportc", "importc", "importjs"]:
      for keyword in ["proc", "func", "iterator", "converter"]:
        let pragma = "{." & mark & ".} =\n"
        for (head, body) in [
          (keyword & " f*(a: int): int " & pragma, "  let\n    n = a\n  n\n"),
          (keyword & " f*(\n  a: int\n): int " & pragma, "  let n = block:\n    a\n  n\n"),
        ]:
          let kept = head & "  ## Doc.\n" & body
          checkpoint kept
          check checkDocs("a.nim", kept).len == 0
          check kept.fixed == kept


  test "doc opening body of call takes `#` and two spaces, and stays doc of that call":
    # Case held: `##` opening body of suite "Internal: Simulation against Reference", line 539.
    #   Suite is in `tests/suites/test_asks.nim` of `dance_ontology`.
    #   That `##` stands above `let recorded`.
    #   Knoller at `05730d88` keeps it, though `nim doc` reads it nowhere (suite "Article VI.9").
    #   Change of D1 b of #1020 marks it `#` and two spaces where it stands.
    #   Change keeps it doc of suite, never of declaration below it.
    #   Domain:
    #     `suite`, `test`, template taking body, call with brackets and `do:`, at top level and
    #         inside routine.
    #     Doc of one line, and of several lexer joins.
    #     Local section and value opening `block` below it, whose doc takes blank line above it.
    #     `##` opening body of routine, keyword, `quote do:` or after blank line, which stays.
    let found = "suite \"Internal: Simulation against Reference\":\n" &
      "  ## Laws read each still as page shows it, so twin card is read as still it mirrors\n" &
      "  ##   (`design/twins`).\n  let recorded = block:\n    stillsShown()\n" &
      "  check recorded.len > 0\n"
        # lines 538 to 541 of `test_asks.nim`, body of block cut to one line
    check checkDocs("a.nim", found).mapIt((it.line, it.brief)) == @[
      (1, "doc opening body of call takes `#` and two spaces, since `nim doc` reads it as doc " &
        "of no call; got `##` below `suite`" & HELP_POSITION),
    ]
    check found.fixed == found.replace("  ## ", "  #  ")
    check found.fixed.isSettled
    check found.fixed.spellingsCode == found.spellingsCode
    # Case as found (K22 of #1549): `#` left `test` with no body, which Nim refuses.
    for sole in [
      "test \"later\":\n  ## Wait for text.\n",
      "test \"later\":\n  ## Wait for text.\n  ## Second line.\n\n  # Note.\n\necho 1\n",
      "suite \"s\":\n  test \"later\":\n    ## Wait for text.\n  test \"t\":\n    check true\n",
    ]:
      check sole.isSettled
    for (breach, settled) in [
      (
        "test \"t\":\n  ## Doc of test.\n  let x = block:\n    1\n  check x == 1\n",
        "test \"t\":\n  #  Doc of test.\n  let x = block:\n    1\n  check x == 1\n",
      ),  # kept at `05730d88` as doc of block call opens; change of D1 b marks it
      (
        "group \"g\":\n  ## Doc of group.\n  type\n    T = int\n  discard T(1)\n",
        "group \"g\":\n  #  Doc of group.\n  type\n    T = int\n  discard T(1)\n",
      ),  # template taking body
      (
        "proc f*() =\n  ## Do.\n  withLock l:\n    ## Doc of lock.\n    discard 1\n",
        "proc f*() =\n  ## Do.\n  withLock l:\n    #  Doc of lock.\n    discard 1\n",
      ),  # inside routine
      (
        "group(\"g\", 1):\n  ## Doc.\n  discard 1\n",
        "group(\"g\", 1):\n  #  Doc.\n  discard 1\n",
      ),
      ("run() do:\n  ## Doc.\n  discard 1\n", "run() do:\n  #  Doc.\n  discard 1\n"),
      (
        "suite \"s\":\n  ## Doc,\n  ##   of two lines.\n  discard 1\n",
        "suite \"s\":\n  #  Doc,\n  #    of two lines.\n  discard 1\n",
      ),  # lexer joins outline, which keeps its step past mark
    ]:
      checkpoint breach
      check checkDocs("a.nim", breach).mapIt(it.brief.startsWith("doc opening body of call")) ==
        @[true]
      check breach.fixed == settled
      check settled.isSettled
      check settled.spellingsCode == breach.spellingsCode

    # Doc of call stays its own:
    #   Section below takes its own placeholder.
    #   Doc of section or value opening `block` moving above takes blank line between two docs.
    let typed = "test \"t\":\n  #  Doc of test.\n  type\n    T = int\n  check T(1) == T(1)\n"
    check checkDocsMissing("a.nim", typed).mapIt(it.line) == @[3]
    check typed.documented == typed.replace("  type\n", "  type  #  TODO: Document.\n")
    for (breach, settled) in [
      (
        "test \"t\":\n  ## Doc of test.\n  let x = block:\n    ## Doc of x.\n    1\n" &
          "  check x == 1\n",
        "test \"t\":\n  #  Doc of test.\n\n  #  Doc of x.\n  let x = block:\n    1\n" &
          "  check x == 1\n",
      ),
      (
        "test \"t\":\n  #  Doc of test.\n  let x = block:\n    ## Doc of x.\n    1\n" &
          "  check x == 1\n",
        "test \"t\":\n  #  Doc of test.\n\n  #  Doc of x.\n  let x = block:\n    1\n" &
          "  check x == 1\n",
      ),
      (
        "suite \"s\":\n  #  Doc of suite.\n  const\n    ## Doc,\n    ##   of section.\n" &
          "    a = 1\n  check a == 1\n",
        "suite \"s\":\n  #  Doc of suite.\n\n  #  Doc,\n  #    of section.\n  const\n" &
          "    a = 1\n  check a == 1\n",
      ),
    ]:
      checkpoint breach
      check breach.fixed == settled
      check settled.isSettled
      check settled.spellingsCode == breach.spellingsCode
    for kept in [
      "proc f*() =\n  ## Do.\n  let x = block:\n    1\n  discard x\n",
      "if true:\n  ## Doc.\n  discard 1\n",  # keyword opens no call
      "block:\n  ## Doc.\n  discard 1\n",
      "suite \"s\":\n\n  ## Doc.\n  test \"t\":\n    discard 1\n",  # under blank line
      "macro m*(): untyped =\n  ## Emit.\n  quote do:\n    ## Doc.\n    discard 1\n",
        # generated code, which `nim doc` reads where macro expands
    ]:
      checkpoint kept
      check checkDocs("a.nim", kept).len == 0
      check kept.fixed == kept


  test "value whose `block` opens below its `=` reports, and stays for hand to dedent":
    # Case held: `FACINGS` of `simulation/words.nim` of `dance_ontology`, whose doc stands below
    #     body.
    #   Ruling D1 c of #1020 keeps `block:` on `=` line, so fix would dedent body.
    #   Domain: doc on `=` line, doc below body, and none, at each reach, with label.
    for (source, line, name) in [
      (
        "const FACINGS* =\n  block:\n    var each = 0\n    each\n  ## Name each state.\n",
        1,
        "const FACINGS",
      ),
      ("const F* =  ## Doc.\n  block:\n    6\n", 1, "const F"),
      ("proc f*() =\n  ## Do.\n  let g =\n    block outer:\n      7\n  discard g\n", 3, "let g"),
    ]:
      checkpoint source
      check checkDocs("a.nim", source).mapIt((it.line, it.brief)) == @[
        (line, "value opening `block` keeps `block:` on its `=` line, so body takes one indent; " &
          "got `block` below `=` of `" & name & "`, whose body hand dedents" & HELP_POSITION),
      ]
      check source.fixed == source


  test "routine as value, whose body opens `block`, takes doc of binding after its `=`":
    # Case held (review of #1070, probe of `declarations` at `2ed7a769`).
    #   `let f* = proc(): int =  ## Make one.` over body `block:`.
    #   Doc position read body `block:` as `block` below `=`, and missing doc wrote
    #       `# TODO: Document.` above.
    #   Domain: routine kind of each lambda, at top level and in routine, with doc and none.
    let found = "let f* = proc(): int =  ## Make one.\n  block:\n    1\n"
    check checkDocs("a.nim", found).len == 0
    for keyword in ["proc", "func", "iterator"]:
      let
        body = if keyword == "iterator": "yield 1" else: "1"
        global = "let f* = " & keyword & "(): int =\n  block:\n    " & body & "\n"
        local = "proc g*() =\n  ## Do.\n  let f = " & keyword & "(): int =\n    block:\n      " &
          body & "\n  discard f\n"
      for source in [global, local, global.replace(" =\n", " =  ## Make one.\n")]:
        checkpoint source
        check source.isSettled
      check global.documented == global.replace(" =\n", " =  ## TODO: Document.\n")
      check local.isDocumented


  test "doc inside body takes `#` and two spaces, but routine's, template's and entry block's":
    # Ruling D1 b of #1020: each `##` inside body that Nim reads not takes `#` and two spaces.
    #   It does so since `nim doc` reads no doc of declaration of these (suite "Article VI.9"):
    #     Routine, block opening scope, macro or `static:`.
    # Doc of routine keeps `##`.
    # So does doc in body of template, which `nim doc` reads where it expands, and in entry block.
    # Case held:
    #   `read_other` of test "Results logged read value row holds" in `tests/suites/test_hooks.nim`
    #       of `audit`, line 4298.
    #     Its `##` stands in body of test.
    # Domain:
    #   Binding trailing, on next line, of several lines, lexer joins, too wide, and name of
    #       section.
    #   Type, its field and enum member.
    #   Body of routine, `test`, `block` and `static`.
    #   Each doc that stays.
    let hooks = "    const\n      read_same = 148  ## Results that read value row logged.\n" &
      "      read_other = 17  ## Results that read value of four places, where row logged cents.\n"
        # lines 4296 to 4298 of `test_hooks.nim`, in body of its test
    let found = "test \"t\":\n" & hooks & "    check read_same > read_other\n"
    check checkDocs("a.nim", found).mapIt((it.line, it.brief)) == @[
      (3, "doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
        "of `const read_same`" & HELP_POSITION),
      (4, "doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
        "of `const read_other`" & HELP_POSITION),
    ]
    check found.fixed == found.replace("  ## Results", "  #  Results")
    check found.fixed.isSettled
    check found.fixed.spellingsCode == found.spellingsCode
    let wide = "w".repeat(90) & "."  # 91 runes
    for (breach, settled, briefs) in [
      (
        "proc f*() =\n  ## Do.\n  let x = 1  ## Count.\n  discard x\n",
        "proc f*() =\n  ## Do.\n  let x = 1  #  Count.\n  discard x\n",
        @["doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
          "of `let x`"],
      ),
      (
        "proc f*() =\n  ## Do.\n  let x = 1\n    ## Count.\n  discard x\n",
        "proc f*() =\n  ## Do.\n  let x = 1  #  Count.\n  discard x\n",
        @["one-line doc stands on its declaration's line where it fits; got `it on next line`"],
      ),  # joins its line, marked
      (
        "proc f*() =\n  ## Do.\n  let x = 1\n    ## " & wide & "\n  discard x\n",
        "proc f*() =\n  ## Do.\n  let x = 1\n    #  " & wide & "\n  discard x\n",
        @["doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
          "of `let x`"],
      ),  # too wide to join, so on next line in place
      (
        "proc f*() =\n  ## Do.\n  let x = 1\n    ## Count,\n    ##   of items.\n  discard x\n",
        "proc f*() =\n  ## Do.\n  let x = 1\n    #  Count,\n    #    of items.\n  discard x\n",
        @["doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
          "of `let x`"],
      ),
      (
        "proc f*() =\n  ## Do.\n  let y = 2  ## Doc,\n            ##   wraps.\n  discard y\n",
        "proc f*() =\n  ## Do.\n  let y = 2\n    #  Doc,\n    #    wraps.\n  discard y\n",
        @["doc of several lines inside body takes next line, one level in, after `#` and two " &
          "spaces, since `#` line below trailing comment joins it not; got it trailing `let y`"],
      ),  # lexer joins line below, so doc takes next line whole, marked (#1221)
      (
        "proc f*() =\n  ## Do.\n  let x = 1  ## " & wide & "\n  discard x\n",
        "proc f*() =\n  ## Do.\n  let x = 1\n    #  " & wide & "\n  discard x\n",
        @["doc widening its line past `100` takes next line; got `it on declaration's line`"],
      ),  # too wide, so next line, marked
      (
        "proc f*() =\n  ## Do.\n  type T = object  ## Pair.\n    x: int  ## X.\n  discard T()\n",
        "proc f*() =\n  ## Do.\n  type T = object  #  Pair.\n    x: int  #  X.\n  discard T()\n",
        @[
          "doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
            "of `type T`",
          "doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
            "of `type x`",
        ],
      ),  # type and its field
      (
        "block:\n  type K = enum\n    A  ## First.\n  discard A\n",
        "block:\n  type K = enum\n    A  #  First.\n  discard A\n",
        @["doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
          "of `type A`"],
      ),  # enum member, in `block`
      (
        "static:\n  let s = 1  ## Doc.\n  discard s\n",
        "static:\n  let s = 1  #  Doc.\n  discard s\n",
        @["doc inside body takes `#` and two spaces, since `nim doc` reads none there; got `##` " &
          "of `let s`"],
      ),
    ]:
      checkpoint breach
      check checkDocs("a.nim", breach).mapIt(it.brief) == briefs.mapIt(it & HELP_POSITION)
      check breach.fixed == settled
      check settled.isSettled
      check settled.spellingsCode == breach.spellingsCode
      check settled.docsRead == breach.docsRead  # `nim doc` reads neither
    for kept in [
      "proc f*() =\n  ## Do.\n  let x = 1  #  Count.\n  discard x\n",
      "proc f*() =\n  ## Do.\n  let x = 1\n    #  Count,\n    #    of items.\n  discard x\n",
      "proc f*() =\n  ## Do.\n  proc g() =\n    ## Do too.\n    discard\n  g()\n",
        # doc of nested routine keeps `##` (D1 b of #1020)
      "template t*() =\n  ## Tem.\n  let x* = 1  ## Doc.\n  type T* = int  ## Doc.\n",
        # `nim doc` reads it where template expands
      "when isMainModule:\n  let x = 1  ## Doc.\n  echo x\n",  # entry block, which `nim doc` reads
      "when true:\n  const N* = 1  ## Doc.\n",
      "type\n  T* = object  ## Doc.\n    x*: int  ## X.\n",
      "proc f() =\n  ## Do.\n  echo 1\n\n  ## Note.\n  let x = 1\n  echo x\n",
        # above local binding, where no doc of it stands
    ]:
      checkpoint kept
      check kept.isSettled


  test "type inside body with no doc takes `#  TODO: Document.`, and doc there counts as its own":
    # Ruling D1 b of #1020: placeholder of doc Nim reads not is `#  TODO: Document.`, and doc of
    #     type inside routine is one.
    # Domain:
    #   One-line type, and design note in its doc.
    #   `#` and two spaces trailing it and on next line, which count.
    #   Template, which `nim doc` reads.
    let local = "proc f*() =\n  ## Do.\n  type T = int\n  discard T(1)\n"
    check checkDocsMissing("a.nim", local).mapIt(it.line) == @[3]
    check local.documented == local.replace("T = int\n", "T = int  #  TODO: Document.\n")
    check local.documented.isDocumented
    check local.documented.isSettled
    let noted = "proc f*() =\n  ## Do.\n  type T = int  ## TODO: Later.\n  discard T(1)\n"
    check checkDocsMissing("a.nim", noted).mapIt(it.brief) == @[
      "doc holds `TODO: Document.` and nothing else; got `## TODO: Later.`" & HELP_NOTE,
    ]
    check noted.documented == "proc f*() =\n  ## Do.\n  # TODO: Later.\n" &
      "  type T = int  #  TODO: Document.\n  discard T(1)\n"
    check noted.documented.isDocumented
    check checkDocsMissing("a.nim", noted.replace("## TODO", "#  TODO")).mapIt(it.brief) == @[
      "doc holds `TODO: Document.` and nothing else; got `#  TODO: Later.`" & HELP_NOTE,
    ]  # note after mark of doc Nim reads not holds note too
    for kept in [
      "proc f*() =\n  ## Do.\n  type T = int  #  Pair.\n  discard T(1)\n",
      "proc f*() =\n  ## Do.\n  type T = int\n    #  Pair.\n  discard T(1)\n",
      "proc f*() =\n  ## Do.\n  type T = int  #  TODO: Document.\n  discard T(1)\n",
      "template t*() =\n  ## Tem.\n  type T* = int  ## Pair.\n",
    ]:
      checkpoint kept
      check kept.isDocumented


  test "next-line doc of several lines, or under line holding comment, stands one level in":
    let breach = "const\n  N = 3\n      ## Size,\n      ##   in units.\n" &
      "  WHY = 1  # Reason.\n      ## Why.\n"
    check checkDocs("a.nim", breach).mapIt((it.line, it.brief)) == @[
      (2, "doc on next line stands one level in; got indent `6`" & HELP_POSITION),
      (5, "doc on next line stands one level in; got indent `6`" & HELP_POSITION),
    ]
    check breach.fixed == "const\n  N = 3\n    ## Size,\n    ##   in units.\n" &
      "  WHY = 1  # Reason.\n    ## Why.\n"
    check breach.fixed.isSettled


  test "routine's doc opens line after its signature, at indent of its body":
    let breach = "proc f() =  ## Do.\n  discard\nfunc g(): int = 1  ## One.\n" &
      "proc h() =\n\n  ## Do.\n  discard\nproc k() =\n      ## Do.\n  discard\n" &
      "func m(): int = 2\n    ## Two.\n"
    check checkDocs("a.nim", breach).mapIt((it.line, it.brief)) == @[
      (1, "doc of routine stands on line after its signature; got it on signature line of " &
        "`proc f`" & HELP_POSITION),
      (3, "doc of routine stands on line after its signature; got it on signature line of " &
        "`func g`" & HELP_POSITION),
      (4, "doc of routine stands on line right after its signature; got blank line above it " &
        "in `proc h`" & HELP_POSITION),
      (8, "doc of routine stands at indent of its body; got indent `6` in `proc k`" &
        HELP_POSITION),
      (11, "doc of routine stands at indent of its body; got indent `4` in `func m`" &
        HELP_POSITION),
    ]
    check breach.fixed == "proc f() =\n  ## Do.\n  discard\nfunc g(): int = 1\n  ## One.\n" &
      "proc h() =\n  ## Do.\n  discard\nproc k() =\n  ## Do.\n  discard\n" &
      "func m(): int = 2\n  ## Two.\n"
    check breach.fixed.isSettled


  test "doc of section stands on its keyword line after `#` and two spaces, else above keyword":
    # Rulings D1 c and `D3 a` of #1020:
    #   Section takes one doc on its keyword line, or above keyword where that line is too long.
    #     It does so since `nim doc` reads none there (suite "Article VI.9").
    # D1 b marks that doc `#` and two spaces, so expectation of `#` and one space moves with D1 b.
    #   That form at global reach reads as doc lacking its mark.
    # Case held: `const` of `src/pga_visualiser/camera.nim` of `pga_visualiser` at `3fd4d739`,
    #     line 153.
    #   Its doc of several lines stands right below keyword.
    #   Domain: each keyword, at top level and under `when`.
    #     `##` and `#` and one space on keyword line, alone and with lines lexer joins to it.
    #     Doc above keyword and right below it, of one line, of several, and too wide to join.
    let
      camera = "const\n  ## Fix rates held key moves camera at, per second of holding.\n" &
          "  ##   Shared by both front-ends, unlike drags.\n" &
          "  TURN_SECOND* = 1.4  ## Azimuth held arrow turns through per second, in radians.\n"
          # lines 153 to 165 of `camera.nim`, outline cut to two lines and names to one
      wide = "x".repeat(92)
      code = "const A* = 1  ## A.\n\n"
    check checkDocs("a.nim", camera).mapIt((it.line, it.brief)) == @[
      (1, "doc of section stands on its keyword line, or above it where that line is too long; " &
        "got it below `const`" & HELP_POSITION),
    ]
    check camera.fixed == "#  Fix rates held key moves camera at, per second of holding.\n" &
        "#    Shared by both front-ends, unlike drags.\nconst\n" &
        "  TURN_SECOND* = 1.4  ## Azimuth held arrow turns through per second, in radians.\n"
    check camera.fixed.isSettled
    check camera.fixed.spellingsCode == camera.spellingsCode
    for (breach, settled, brief) in [
      (
        "type\n  ## Group.\n  A = int  ## One.\n",
        "type  #  Group.\n  A = int  ## One.\n",
        "doc of section stands on its keyword line, or above it where that line is too long; " &
        "got it below `type`",
      ),  # one line right below keyword joins it
      (
        "type\n  ## " & wide & ".\n  A = int\n",
        "#  " & wide & ".\ntype\n  A = int\n",
        "doc of section stands on its keyword line, or above it where that line is too long; " &
        "got it below `type`",
      ),  # too wide to join, so above
      (
        "const  ## Sizes.\n  N* = 3\n",
        "const  #  Sizes.\n  N* = 3\n",
        "doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got `##` on `const`",
      ),
      (
        "const  # Sizes.\n  N* = 3\n",
        "const  #  Sizes.\n  N* = 3\n",
        "doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got plain `#` comment on `const`",
      ),  # form #1092 wrote
      (
        "type  #Group.\n  A = int\n",
        "type  #  Group.\n  A = int\n",
        "doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got plain `#` comment on `type`",
      ),
      (
        "let  ## Doc,\n  ##   of two lines.\n  m* = 1\n",
        "#  Doc,\n#    of two lines.\nlet\n  m* = 1\n",
        "doc of section over lines stands above its keyword, after `#` and two spaces; got it on " &
        "keyword line of `let`",
      ),  # lexer joins outline to doc on keyword line
      (
        code & "## Sizes.\nvar\n  v* = 1\n",
        code & "var  #  Sizes.\n  v* = 1\n",
        "one-line doc of section stands on its keyword line where it fits, after `#` and two " &
        "spaces; got it above `var`",
      ),
      (
        code & "# Sizes.\nvar\n  v* = 1\n",
        code & "var  #  Sizes.\n  v* = 1\n",
        "one-line doc of section stands on its keyword line where it fits, after `#` and two " &
        "spaces; got it above `var`",
      ),
      (
        code & "#  Sizes.\nvar\n  v* = 1\n",
        code & "var  #  Sizes.\n  v* = 1\n",
        "one-line doc of section stands on its keyword line where it fits, after `#` and two " &
        "spaces; got it above `var`",
      ),
      (
        code & "## Sizes,\n##   held twice.\nconst\n  N* = 3\n",
        code & "#  Sizes,\n#    held twice.\nconst\n  N* = 3\n",
        "doc above keyword of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got `##` above `const`",
      ),
      (
        code & "## " & wide & ".\nconst\n  N* = 3\n",
        code & "#  " & wide & ".\nconst\n  N* = 3\n",
        "doc above keyword of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got `##` above `const`",
      ),  # too wide to join
      (
        code & "# Sizes,\n#   held twice.\nconst\n  N* = 3\n",
        code & "#  Sizes,\n#    held twice.\nconst\n  N* = 3\n",
        "doc above keyword of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got plain `#` comment above `const`",
      ),  # form #1092 wrote, of several lines
      (
        code & "# " & wide & ".\nconst\n  N* = 3\n",
        code & "#  " & wide & ".\nconst\n  N* = 3\n",
        "doc above keyword of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got plain `#` comment above `const`",
      ),  # too wide to join
      (
        "when true:\n  const\n    ## Doc.\n    N* = 3\n",
        "when true:\n  const  #  Doc.\n    N* = 3\n",
        "doc of section stands on its keyword line, or above it where that line is too long; " &
        "got it below `const`",
      ),  # `when` opens no scope
      (
        "when true:\n  const  # Doc.\n    N* = 3\n",
        "when true:\n  const  #  Doc.\n    N* = 3\n",
        "doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got plain `#` comment on `const`",
      ),
      (
        "const\n  ## Doc.\n  B* = block:\n    2\n",
        "const\n  #  Doc.\n  B* = block:\n    2\n",
        "doc above value opening `block` takes `#` and two spaces, since `nim doc` reads none " &
        "there; got `##` above `const B`",
      ),  # `##` right below keyword, above value opening `block`, is that value's
    ]:
      checkpoint breach
      check checkDocs("a.nim", breach).mapIt(it.brief) == @[brief & HELP_POSITION]
      check breach.fixed == settled
      check settled.isSettled
      check settled.spellingsCode == breach.spellingsCode
    for kept in [
      "const  #  Sizes.\n  N* = 3\n",
      code & "#  " & wide & ".\nconst\n  N* = 3\n",  # too wide to join
      code & "#  Doc,\n#    of two lines.\nconst\n  N* = 3\n",
      "## Module.\nconst\n  N* = 3\n",  # doc of module stays (#980)
      "const\n  # Note.\n  N* = 3\n",  # `#` below keyword may head first group, so no doc of it
      "const  #  Sizes.\n  ## Size of one.\n  N* = 3\n",  # section holds doc, so first name's
      "const\n  #  Doc.\n  B* = block:\n    2\n",  # doc of value opening `block`
      "proc f*() =\n  ## Do.\n\n  # Read.\n  let\n    x = 1\n  discard x\n",  # stage comment
    ]:
      checkpoint kept
      check kept.isSettled


  test "doc of section at any reach stands where global section's does, but comment above stays":
    # Doc of section takes position and form of global section's (VI.9) inside each of:
    #   Routine, block opening scope and entry block.
    # I.e. `#` and two spaces on keyword line, else above keyword (D1 b of #1020).
    #   So expectation of `#` and one space moves with D1 b.
    # Comment above local keyword stays where it stands.
    #   It does so since stage comment (VI.4) or doc of block holding section stands there too.
    #   `#` and one space there stays plain comment (on keyword line, test below).
    # Case held:
    #   `const` of suite "Internal: Couple stand for sweep" of `tests/test_rigid.nim` of
    #       `dance_ontology` at `3fd4d739`, line 739.
    #     Its doc of several lines stands right below keyword, under doc of suite.
    #     Change of D1 b of #1020 marks doc of suite too.
    #       So blank line parts it from doc of section moved above keyword.
    #     Expectation of `##` there moves with that change.
    #   `const  ## Doc.` inside routine, which knoller at `e56d0fec` passes.
    # Domain:
    #   Routine, template, `test`, `block`, `for` and entry block.
    #   Each keyword.
    #   `##` on keyword line, alone and with lines lexer joins to it.
    #   `##` right below keyword, of one line, of several, too wide to join, and under stage
    #       comment.
    #   `##` above keyword, under blank line and right below doc of routine, which lexer joins to
    #       it.
    let
      rigid = "suite \"Internal: Couple stand for sweep\":\n" &
          "  ## Where couple stand for sweep is chosen from every distance walked.\n" &
          "  const\n    ## Same-name single hold at torso, walked 0.8 of turn.\n" &
          "    ## L-l turning follow's positive way and R-r follow's negative are one hold.\n" &
          "    left_to_left_positive: seq[Carry] = @[(0.44, 0.72, 0.125)]\n"
            # lines 734 to 744 of `test_rigid.nim`, docs cut to one and two lines, names to one
      wide = "x".repeat(92)
    check checkDocs("a.nim", rigid).mapIt((it.line, it.brief)) == @[
      (1, "doc opening body of call takes `#` and two spaces, since `nim doc` reads it as doc " &
        "of no call; got `##` below `suite`" & HELP_POSITION),
      (3, "doc of section stands on its keyword line, or above it where that line is too long; " &
          "got it below `const`" & HELP_POSITION),
    ]
    check rigid.fixed == "suite \"Internal: Couple stand for sweep\":\n" &
        "  #  Where couple stand for sweep is chosen from every distance walked.\n\n" &
        "  #  Same-name single hold at torso, walked 0.8 of turn.\n" &
        "  #  L-l turning follow's positive way and R-r follow's negative are one hold.\n" &
        "  const\n    left_to_left_positive: seq[Carry] = @[(0.44, 0.72, 0.125)]\n"
    check rigid.fixed.isSettled
    check rigid.fixed.spellingsCode == rigid.spellingsCode
    for (breach, settled, brief) in [
      (
        "proc f*() =\n  ## Do.\n  const  ## Doc.\n    a = 1\n  discard a\n",
        "proc f*() =\n  ## Do.\n  const  #  Doc.\n    a = 1\n  discard a\n",
        "doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got `##` on `const`",
      ),
      (
        "template t*() =\n  ## Do.\n  let  ## Doc,\n    ##   of two lines.\n    m = 1\n",
        "template t*() =\n  ## Do.\n  #  Doc,\n  #    of two lines.\n  let\n    m = 1\n",
        "doc of section over lines stands above its keyword, after `#` and two spaces; got it on " &
        "keyword line of `let`",
      ),  # lexer joins outline to doc on keyword line
      (
        "proc f*() =\n  ## Do.\n  let\n    ## Local.\n    x = 1\n  discard x\n",
        "proc f*() =\n  ## Do.\n  let  #  Local.\n    x = 1\n  discard x\n",
        "doc of section stands on its keyword line, or above it where that line is too long; " &
        "got it below `let`",
      ),  # one line right below keyword joins it
      (
        "proc f*() =\n  ## Do.\n\n  # Read.\n  let\n    ## Local.\n    x = 1\n  discard x\n",
        "proc f*() =\n  ## Do.\n\n  # Read.\n  let  #  Local.\n    x = 1\n  discard x\n",
        "doc of section stands on its keyword line, or above it where that line is too long; " &
        "got it below `let`",
      ),  # stage comment above stays, and doc below is section's
      (
        "test \"t\":\n  var\n    ## Count.\n    n = 0\n  check n == 0\n",
        "test \"t\":\n  var  #  Count.\n    n = 0\n  check n == 0\n",
        "doc of section stands on its keyword line, or above it where that line is too long; " &
        "got it below `var`",
      ),
      (
        "block:\n  type\n    ## " & wide & ".\n    T = int\n  discard T(1)\n",
        "block:\n  #  " & wide & ".\n  type\n    T = int\n  discard T(1)\n",
        "doc of section stands on its keyword line, or above it where that line is too long; " &
        "got it below `type`",
      ),  # too wide to join, so above
      (
        "for i in 0..1:\n  const  ## Doc.\n    a = 1\n  echo a + i\n",
        "for i in 0..1:\n  const  #  Doc.\n    a = 1\n  echo a + i\n",
        "doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got `##` on `const`",
      ),
      (
        "when isMainModule:\n  type  ## Doc.\n    T = int\n  echo T(1)\n",
        "when isMainModule:\n  type  #  Doc.\n    T = int\n  echo T(1)\n",
        "doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got `##` on `type`",
      ),  # entry block
      (
        "proc f*() =\n  ## Do.\n  discard 1\n\n  ## Sizes,\n  ##   held twice.\n  const\n" &
          "    a = 1\n  discard a\n",
        "proc f*() =\n  ## Do.\n  discard 1\n\n  #  Sizes,\n  #    held twice.\n  const\n" &
          "    a = 1\n  discard a\n",
        "doc above keyword of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got `##` above `const`",
      ),  # under blank line, which no doc of routine joins; stays above, as local comment does
    ]:
      checkpoint breach
      check checkDocs("a.nim", breach).mapIt(it.brief) == @[brief & HELP_POSITION]
      check breach.fixed == settled
      check settled.isSettled
      check settled.spellingsCode == breach.spellingsCode
    for kept in [
      "proc f*() =\n  ## Do.\n  const  #  Sizes.\n    N = 3\n  discard N\n",
      "proc f*() =\n  ## Do.\n  discard 1\n  # Sizes.\n  const\n    N = 3\n  discard N\n",
        # one line above local keyword stays above, as stage comment may
      "proc f*() =\n  ## Do.\n  discard 1\n  #  Sizes.\n  const\n    N = 3\n  discard N\n",
      "proc f*() =\n  ## Do.\n  let\n    # Note.\n    x = 1\n  discard x\n",
        # `#` below keyword may head first group, so no doc of it
      "block:\n  # Doc,\n  #   of two lines.\n  type\n    T = int\n  discard T(1)\n",
      "proc f*() =\n  ## Do.\n  ## Sizes.\n  const\n    a = 1\n  discard a\n",
        # lexer joins `##` right below doc of routine into it, and `nim doc` reads it there
    ]:
      checkpoint kept
      check kept.isSettled


  test "doc of section opening with bare `#` settles in one fix, as each line keeps its step":
    # Case held: banner above `type` of `lib/pure/dynlib.nim` of Nim 2.4.4.
    #   Each fix moved its lines two spaces deeper, so chain never settled.
    let banner = "#\n# Hold handle.\n#   Closed once.\n#\ntype\n  Handle = int\n"
    check banner.fixed == "#\n#  Hold handle.\n#    Closed once.\n#\ntype\n  Handle = int\n"
    check banner.fixed.isSettled


  test "`#` and one space trailing keyword of section is its doc at any reach, and takes mark":
    # Case held: `let  # Paired hold is this section's hold.` inside routine, at line 467 of
    #     `design/reference_page.nim` of `dance_ontology`.
    #   It is form #1070 and #1092 wrote for doc of section.
    #   Knoller at `05730d88` reads it as plain comment inside body.
    #   Stage comment stands on own line (VI.4).
    #     So comment trailing keyword is doc of section in old form, at every reach, as at global
    #         reach.
    #   Change of D1 b of #1020 marks it where it stands, and missing doc counts it.
    #   So expectation of `const  # Sizes.` stays, and of placeholder above `type  # Pair.` moves
    #       with that change.
    #   `#` and one space on own line above local keyword stays stage comment.
    #   Domain:
    #     Routine, template, `test`, `block`, `for` and entry block.
    #     Each keyword.
    #     Under stage comment.
    #     Global reach, which marks it already.
    let found = "proc page*(): string =\n  ## Write page.\n" &
      "  let  # Paired hold is this section's hold.\n    paired_rest = facingRest(PAIRED).name\n" &
      "  paired_rest\n"
        # lines 466 to 468 of `reference_page.nim`, section cut to one name
    check checkDocs("a.nim", found).mapIt((it.line, it.brief)) == @[
      (3, "doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
        "there; got plain `#` comment on `let`" & HELP_POSITION),
    ]
    check found.fixed == found.replace("let  # Paired", "let  #  Paired")
    check found.fixed.isSettled
    check found.fixed.spellingsCode == found.spellingsCode
    for opener in [
      "proc f*() =\n  ## Do.\n", "template t*() =\n  ## Do.\n", "test \"t\":\n", "block:\n",
      "for i in 0..1:\n", "when isMainModule:\n", "proc f*() =\n  ## Do.\n\n  # Read.\n", "",
    ]:
      let margin = if opener.len == 0: "" else: "  "
      for keyword in ["const", "let", "var", "type"]:
        let
          breach = opener & margin & keyword & "  # Sizes.\n" & margin & "  A = int\n"
          settled = breach.replace(keyword & "  # Sizes.", keyword & "  #  Sizes.")
        checkpoint breach
        check checkDocs("a.nim", breach).mapIt(it.brief) == @[
          "doc on keyword line of section takes `#` and two spaces, since `nim doc` reads none " &
            "there; got plain `#` comment on `" & keyword & "`" & HELP_POSITION,
        ]
        check breach.fixed == settled
        check settled.isSettled
        check breach.isDocumented  # missing doc counts it, so no placeholder lands beside it
        check settled.isDocumented


  test "parameter drops type its literal default gives exactly":
    let breach = "proc f(now: float = 0.0, on: bool = false, s: string = \"a\", c: char = 'x', " &
      "n: int = -1) = discard\nproc g(a: Foo = default(Foo), b: Option[int] = none(int), " &
      "p, q: int = 0x1F) = discard\n"
    check checkDefaults("a.nim", breach).len == 8
    check breach.fixed == "proc f(now = 0.0, on = false, s = \"a\", c = 'x', n = -1) = discard\n" &
      "proc g(a = default(Foo), b = none(int), p, q = 0x1F) = discard\n"
    check breach.fixed.isSettled
    check fixDefaults("a.nim", breach).fixed[0].rule == Rule.DefaultLiteral


  test "literal past range of `int32` gives `int64`, so `int` beside it stays":
    # Case as found (K14 of #1549): fixer dropped `int` beside `5_000_000_000`, which Nim reads as
    #     `int64`, so type of parameter changed.
    # Domain: each side of both bounds of `int32`, in each base, and at bounds of `int64`.
    for (literal, type_literal) in [
      ("2147483647", "int"), ("2_147_483_648", "int64"), ("5_000_000_000", "int64"),
      ("-2147483648", "int"), ("-2147483649", "int64"), ("0x7FFF_FFFF", "int"),
      ("0xFFFFFFFF", "int64"), ("0X100000000", "int64"), ("0o17777777777", "int"),
      ("0o20000000000", "int64"), ("0b1", "int"), ("0b1" & '0'.repeat(31), "int64"),
      ("9223372036854775807", "int64"), ("0xFFFF_FFFF_FFFF_FFFF", "int"),  # bits of -1
      ("-9223372036854775808", "int64"),
    ]:
      for stated in ["int", "int64"]:
        let source = "proc f(a: " & stated & " = " & literal & ") = discard\n"
        check source.fixed == (
          if stated == type_literal: "proc f(a = " & literal & ") = discard\n" else: source
        )
    # Suffix gives type, with apostrophe or none, so stated type stays (review of #1693).
    for literal in ["5i8", "5'i8", "0xAi8", "0b1i8", "0o7u8", "1i32", "5i64", "5u"]:
      check ("proc f(a: int = " & literal & ") = discard\n").isSettled
    for literal in ["1.5f32", "1e3f32", "1.5'f32", "1.5d", "1f"]:
      check ("proc f(a: float = " & literal & ") = discard\n").isSettled
    check "proc f(a: float = 1E-3, b: float = 1_0.5) = discard\n".fixed ==
        "proc f(a = 1E-3, b = 1_0.5) = discard\n"
    let past = "proc f(a: uint64 = 18446744073709551615, b: int = 0x1_0000_0000_0000_0000)" &
        " = discard\n"
    check past.isSettled


  test "default of other type, named constant, template, macro and field stay":
    for kept in [
      "proc k(a: float = 0, b: cfloat = 0.0, c: HalfTurns = 0, d: int = SAMPLES) = discard\n",
      "proc k(e: float32 = 1.0, f: uint8 = 0'u8, g: string = r\"a\") = discard\n",
      "template t(a: int = 0) = discard\nmacro m(a: int = 0) = discard\n",
      "type O = object\n  x: int = 0\n",
    ]:
      check kept.isSettled



  test "declaration of each kind with no doc takes `TODO: Document.` where doc position puts it":
    # Field and enum member take none (`D2 a` of #1020).
    let breach = "const N* = 3\ntype Shape {.pure.} = enum\n  Round\ntype Box* = object\n" &
        "  width*: int\nproc area*(b: Box): int =\n  b.width\nfunc scale*(\n" &
        "  b: Box, factor: int,\n): Box =\n  b\nconst NAME = \"" & "x".repeat(70) & "\"\n" &
        "let why = 1  # Reason.\n"
    let found = checkDocsMissing("a.nim", breach)
    check found.mapIt(it.line) == @[1, 2, 4, 6, 8, 12, 13]
    check found.mapIt(it.brief)[0 .. 1] == @[
      "declaration takes doc comment; got `const N`" & HELP_DOC,
      "declaration takes doc comment; got `type Shape`" & HELP_DOC,
    ]
    check found.mapIt(it.brief)[3..4] == @[
      "declaration takes doc comment; got `proc area`" & HELP_DOC,
      "declaration takes doc comment; got `func scale`" & HELP_DOC,
    ]
    check breach.documented == "const N* = 3  ## TODO: Document.\n" &
        "type Shape {.pure.} = enum  ## TODO: Document.\n  Round\n" &
        "type Box* = object  ## TODO: Document.\n  width*: int\n" &
      "proc area*(b: Box): int =\n  ## TODO: Document.\n  b.width\n" &
      "func scale*(\n  b: Box, factor: int,\n): Box =\n  ## TODO: Document.\n  b\n" &
        "const NAME = \"" & "x".repeat(70) & "\"\n  ## TODO: Document.\n" &
        "let why = 1  # Reason.\n  ## TODO: Document.\n"  # joined where it fits, else next line
    check breach.documented.isDocumented  # second run writes nothing
    check fixDocsMissing("a.nim", breach).fixed.mapIt(it.rule).deduplicate == @[Rule.DocMissing]


  test "doc of routine whose place stands beside open bracket is reported, and stays for hand":
    # Case held: `t26491`, `tforeign_package` and `tproctypeclass` among tests of Nim 2.4.4.
    #   Doc written there split expression, or stood past bracket that closes around routine.
    # Domain: bracket body leaves open, and bracket around routine that closes on its last line.
    for source in [
      "proc g(i: int): int = (case i\n  of 0: 1\n  else: 2)\n",
      "doAssert (compiles do:\n  proc c(a: int) = discard)\n",
      "doAssert not (compiles do:\n  func c(a: int): int = 1\n  func c(a: int): int = 2)\n",
    ]:
      let briefs = checkDocsMissing("a.nim", source).mapIt(it.brief)
      check briefs.len == source.count("func c") + source.count("proc ")
      check briefs.allIt(it.endsWith(HELP_DOC))
      check source.documented.splitLines[^2] == source.splitLines[^2]  # none past last bracket
    let closed = "proc g(i: int): int = f(i, [\n  1\n])\n"
    check closed.documented == closed
    let whole = "proc g(i: int): int = f(i, [1])\n"  # each bracket closes on its line
    check whole.documented == whole & "  ## TODO: Document.\n"
    let above = "var n = 3\n##[ Note\n]##\necho n\n"  # `tmultiline_comments`: docs would join
    check checkDocsMissing("a.nim", above).len == 1
    check above.documented == above


  test "missing doc takes indent of first code of body, whatever indent comment above it has":
    # Case held: `tests/arc/tarcmisc.nim` of Nim 2.4.4, whose comment stands 28 spaces in.
    let source = "proc f() =\n          # Why.\n    discard\n"
    check source.documented == "proc f() =\n    ## TODO: Document.\n          # Why.\n    discard\n"
    check source.documented.isSettled  # doc position reads one indent
    let text = "proc f(): string =\n      \"a\"\nlet n = 1  ## Count.\n"  # body of string alone
    check text.documented == text.replace("=\n      \"", "=\n      ## TODO: Document.\n      \"")
    let bare = "proc f() = discard\n        # Why.\nlet n = 1  ## Count.\n"
    check bare.documented ==
        "proc f() = discard\n  ## TODO: Document.\n        # Why.\nlet n = 1  ## Count.\n"


  test "doc that section holds alone stays below its keyword, since section with no line is none":
    # Case held: `tests/misc/t15351.nim` of Nim 2.4.4, whose `var` holds one doc and no name.
    for source in ["var\n  ## Later.\n", "var\n  ## Later.\n\nlet n = 1  ## Count.\n"]:
      check source.fixed == source
    let named = "var\n  ## Counts.\n  n = 1\n"
    check named.fixed == "var  #  Counts.\n  n = 1\n"


  test "section at global reach takes `#  TODO: Document.` on its keyword line, and its names none":
    # Rulings D1 c, `D2 a` and `D3 a` of #1020: section takes one doc on its keyword line.
    #   It does so even where each name inside it holds doc.
    #   No name, field or enum member inside it needs one.
    #   D1 b marks its placeholder `#` and two spaces, so expectation of `#` and one space moves
    #       with D1 b.
    #     That form at global reach still counts, as doc lacking its mark.
    #   Domain: each keyword, at top level and under `when`, names with docs and without, value
    #       opening `block`.
    #     Doc on keyword line, above it and right below it, which count.
    #     `#` below keyword and doc of module, which do not.
    #     Local, entry and block section of bindings, which take none.
    let breach = "type\n  Box* = object  ## Box.\n    width*: int\n  Kind = enum  ## Kind.\n" &
        "    A, B\nconst\n  N* = 3  ## Size.\n  T = block:\n    1\nlet\n  m* = 1.0\nvar\n  v* = 0\n"
    check checkDocsMissing("a.nim", breach).mapIt((it.line, it.brief)) == @[
      (1, "section takes doc on its keyword line, after `#` and two spaces; got bare `type`" &
        HELP_KEYWORD),
      (6, "section takes doc on its keyword line, after `#` and two spaces; got bare `const`" &
        HELP_KEYWORD),
      (10, "section takes doc on its keyword line, after `#` and two spaces; got bare `let`" &
        HELP_KEYWORD),
      (12, "section takes doc on its keyword line, after `#` and two spaces; got bare `var`" &
        HELP_KEYWORD),
    ]
    let documented = breach.multiReplace(
      ("type\n", "type  #  TODO: Document.\n"),
      ("const\n", "const  #  TODO: Document.\n"),
      ("let\n", "let  #  TODO: Document.\n"),
      ("var\n", "var  #  TODO: Document.\n"),
    )
    check breach.documented == documented
    check documented.isDocumented  # second run writes nothing
    check documented.isSettled  # doc position passes what missing doc writes
    for (source, written) in [
      (
        "when true:\n  const\n    N* = 3\n",
        "when true:\n  const  #  TODO: Document.\n    N* = 3\n",
      ),
      (
        "const\n  # Note.\n  N* = 3\n",
        "const  #  TODO: Document.\n  # Note.\n  N* = 3\n",
      ),  # `#` below keyword may head first group, so no doc of section
      ("## Module.\nconst\n  N* = 3\n", "## Module.\nconst  #  TODO: Document.\n  N* = 3\n"),
        # doc of module stays (#980)
      (
        "const\n  ## Doc.\n  B* = block:\n    2\n",
        "const  #  TODO: Document.\n  ## Doc.\n  B* = block:\n    2\n",
      ),  # `##` above value opening `block` is that value's, so no doc of section
    ]:
      checkpoint source
      check source.documented == written
      check written.isDocumented
    for kept in [
      "const  #  Sizes.\n  N* = 3\n",
      "const  # Sizes.\n  N* = 3\n",  # form #1092 wrote counts, so no placeholder beside it
      "const A* = 1  ## A.\n\n#  Sizes.\nconst\n  N* = 3\n",  # above counts
      "const A* = 1  ## A.\n\n# Sizes,\n#   held twice.\nconst\n  N* = 3\n",
      "const\n  ## Sizes.\n  N* = 3\n",  # right below counts: doc position moves it
      "proc f*() =\n  ## Do.\n  let\n    x = 1\n  discard x\n",  # local
      "when isMainModule:\n  const\n    N = 3\n  echo N\n",  # entry
      "block:\n  const\n    N = 3\n  echo N\n",  # block opening scope
    ]:
      checkpoint kept
      check kept.isDocumented


  test "`type` section takes doc at every reach, and section of bindings at global reach alone":
    # Section takes doc wherever its names took one before D1 c of #1020 moved their doc to it
    #     (VI.1).
    #   Type takes doc at every reach.
    #   Binding takes doc at global reach alone, since:
    #     One inside routine or block is local.
    #     V.10 moves one of entry block into routine.
    #   Case held: bare `type` inside `proc f` and inside `when isMainModule:`.
    #     Knoller at `e56d0fec` passes it, though knoller at `3fd4d739` reports name inside each.
    #   D1 b marks placeholder `#` and two spaces, so expectation of `#` and one space moves with
    #       D1 b.
    #   Plain comment above local keyword is no doc, since stage comment stands there (VI.4).
    #     But one on it is, in old form.
    #   Domain:
    #     Routine, template, `test`, `block`, `if`, `static` and entry block.
    #     Each keyword, bare and on one line.
    #     Doc above keyword, which counts.
    #     Plain comment above it, which does not.
    #     Plain comment on it, which does.
    #     Generated code, which passes.
    const openers = [
      "proc f*() =\n  ## Do.\n",
      "template t*() =\n  ## Do.\n",
      "test \"t\":\n",
      "block:\n",
      "if true:\n",
      "static:\n",
      "when isMainModule:\n",
    ]
    for opener in openers:
      let
        line = opener.count('\n') + 1  # one-based line of keyword
        breach = opener & "  type\n    T = int\n  discard T(1)\n"
        single = opener & "  type T = int\n  discard T(1)\n"
      checkpoint breach
      check checkDocsMissing("a.nim", breach).mapIt((it.line, it.brief)) == @[
        (line, "section takes doc on its keyword line, after `#` and two spaces; got bare `type`" &
          HELP_KEYWORD),
      ]
      check breach.documented == breach.replace("  type\n", "  type  #  TODO: Document.\n")
      check breach.documented.isDocumented  # second run writes nothing
      check breach.documented.isSettled  # doc position passes what missing doc writes
      check checkDocsMissing("a.nim", single).mapIt((it.line, it.brief)) == @[
        (line, "declaration takes doc comment; got `type T`" & HELP_DOC),
      ]  # one line, as before
      let mark =
        if opener.startsWith("template") or opener.startsWith("when"): "## "  # read where it runs
        else: "#  "  # `nim doc` reads none inside body (D1 b of #1020)
      check single.documented ==
        single.replace("T = int\n", "T = int  " & mark & "TODO: Document.\n")
      check single.documented.isDocumented
      check single.documented.isSettled
      for keyword in ["const", "let", "var"]:
        check (opener & "  " & keyword & "\n    a = 1\n  discard a\n").isDocumented
    for (source, written) in [
      (
        "proc f*() =\n  ## Do.\n\n  # Read.\n  type\n    T = int\n  discard T(1)\n",
        "proc f*() =\n  ## Do.\n\n  # Read.\n  type  #  TODO: Document.\n    T = int\n" &
          "  discard T(1)\n",
      ),  # stage comment above stays, and is no doc
      (
        "proc f*() =\n  ## Do.\n\n  #  Pair.\n  # Read.\n  type\n    T = int\n  discard T(1)\n",
        "proc f*() =\n  ## Do.\n\n  #  Pair.\n  # Read.\n  type  #  TODO: Document.\n" &
          "    T = int\n  discard T(1)\n",
      ),  # stage comment right above keyword parts it from doc above that comment
    ]:
      checkpoint source
      check checkDocsMissing("a.nim", source).len == 1
      check source.documented == written
      check written.isDocumented
      check written.isSettled
    for kept in [
      "proc f*() =\n  ## Do.\n  type  #  Pair.\n    T = int\n  discard T(1)\n",
      "proc f*() =\n  ## Do.\n  type  # Pair.\n    T = int\n  discard T(1)\n",
        # Old form on keyword line counts, at every reach, and doc position marks it.
        # Change of D1 b of #1020 drops placeholder above keyword that knoller at `05730d88` writes
        #     there.
      "proc f*() =\n  ## Do.\n  type\n    ## Pair.\n    T = int\n  discard T(1)\n",
        # right below counts: doc position moves it
      "proc f*() =\n  ## Do.\n\n  #  Read.\n  type\n    T = int\n  discard T(1)\n",
        # doc above counts
      "macro m*(): untyped =\n  ## Emit.\n  quote do:\n    type\n      T = int\n",
        # generated code, whose generator carries its docs
      "doAssert compiles(block:\n  type\n    T = int\n  T(1))\n",
        # inside bracket, part of expression, whose names took none
    ]:
      checkpoint kept
      check kept.isDocumented


  test "doc in place, local, parameter, placeholder, generated code and stacked borrow pass":
    for kept in [
      "const N = 3  ## Size.\n",
      "const N = 3\n  ## Size.\n",  # next line, one level in
      "const T = [\n  1,\n]  ## Table.\n",  # last line of value
      "const T = block:\n  ## Table.\n  1\n",  # first in block: doc position moves it
      "proc f[T](x: T): T =\n  ## Echo.\n  let y = x\n  y\n",
      "func g() =\n  ##[ Block doc. ]##\n  discard\n",
      "macro m(): untyped =\n  ## Emit.\n  quote do:\n    proc h() = discard\n",
      "# Bounds of order.\nfunc low(a: O): O {.borrow.}\nfunc next(a: O): O = succ(a)\n",
      "const M = 2  ## Mass.\n\n## Doc above.\nconst N = 3\n",  # out of place: position reads it
      "const N = 3  ## TODO: Document.\n",  # doc waiting for text
    ]:
      check kept.isDocumented


  test "names one line declares share one doc, so line reports once; field and member take none":
    # Field and enum member take none (`D2 a` of #1020), with doc or without.
    let breach = "type P = object\n  ## Pair.\n  left*, right*: int\nlet (a, b) = (1, 2)\n" &
        "type K = enum\n  ## Kind.\n  A, B, C\n  D,\n  E  ## Last.\nvar x, y: int\n"
    check checkDocsMissing("a.nim", breach).mapIt((it.line, it.brief)) == @[
      (4, "declaration takes doc comment; got `let a`" & HELP_DOC),
      (10, "declaration takes doc comment; got `var x`" & HELP_DOC),
    ]
    check breach.documented == breach.multiReplace(
      ("(1, 2)\n", "(1, 2)  ## TODO: Document.\n"), ("y: int\n", "y: int  ## TODO: Document.\n")
    )
    check breach.documented.isDocumented  # second run writes nothing


  test "doc holding design note keeps note as comment above, and waits for text":
    # Case held: `Bases*` and `toMultivector*` of `pga/multivectors.nim` of PGA library at
    #     `3d9696e`.
    #   Their docs hold notes `TODO: Make distinct.` and `TODO: Define via macro.`.
    #   Name inside section takes no doc, so its note stays where it stands (D1 c of #1020).
    let breach = "type Bases* = set[int]  ## TODO: Make distinct.\n" &
      "func f*(): int =\n  ## TODO: Define via macro.\n  1\n"
    check checkDocsMissing("a.nim", breach).mapIt(it.brief) == @[
      "doc holds `TODO: Document.` and nothing else; got `## TODO: Make distinct.`" & HELP_NOTE,
      "doc holds `TODO: Document.` and nothing else; got `## TODO: Define via macro.`" & HELP_NOTE,
    ]
    check breach.documented == "# TODO: Make distinct.\n" &
        "type Bases* = set[int]  ## TODO: Document.\n# TODO: Define via macro.\n" &
      "func f*(): int =\n  ## TODO: Document.\n  1\n"  # note keeps design journal (VIII.3)
    check breach.documented.isDocumented
    check "type  # Bases.\n  Bases* = set[int]  ## TODO: Make distinct.\n".isDocumented
    let outlined = "proc g() =\n  ## TODO: Split.\n  ##   Since it grows.\n  discard\n"
    check checkDocsMissing("a.nim", outlined).len == 1
    check outlined.documented == outlined  # outline may elaborate note or text, so hand moves it


  test "forward declaration takes doc of its routine, and fix leaves move of that doc for hand":
    # Case held: `proc dance` of `app/app.nim` of `dance_ontology`, whose definition holds doc.
    let forward = "proc dance(key: string)\n\nproc dance(key: string) =\n  ## Dance.\n  echo key\n"
    check checkDocsMissing("a.nim", forward).mapIt((it.line, it.brief)) == @[
      (1, "forward declaration takes doc of its routine, which `nim doc` reads there; got " &
        "`proc dance`" & HELP_FORWARD),
    ]
    check forward.documented == forward and fixDocsMissing("a.nim", forward).fixed.len == 0
    let planned = "func planned*(m: int): int {.error:\n  \"Planned.\"\n.}\n"
    check planned.documented == planned & "  ## TODO: Document.\n"  # no body and no definition


  test "value or signature running on reads doc where it ends":
    for kept in [
      "const DIRECTORY_CACHE* = \".cache/knoller/nim\"\n" &
      "  ## Default cache, under home and beside Nim's own `~/.cache/nim`.\n",
        # `compilers.nim` of `knoller`, out of its section: value of string alone
      "const MATRIX_REST {.used.}: Matrix =  # Used in `plan.nim`.\n" &
        "  [[1.0, 0.0, 0.0], [0.0, -1.0, 0.0], [0.0, 0.0, -1.0]]\n" &
        "  ## Upper arm's frame at rest in body's terms.\n",
        # `simulation/rigid.nim` of `dance_ontology`: comment after `=`
      "func placings*(rig: Rig, plan: Plan, wind: float, is_away: bool, turner = Body.Two):\n" &
        "    tuple[chests: array[Body, Stance], arms: array[4, ArmPlacing]] =\n" &
        "  ## Where every body of couple stands at this plan.\n  discard\n",
        # `simulation/plan.nim` of `dance_ontology`: return type below parameters
      "const KEYS_DRIVEN = [\n  stepKey(Scancode.BracketRight, uint32(ord(']'))),\n" &
        "]  ## Script one keyboard step per frame for `--drive-keys`.\n",
        # `src/desktop/main.nim` of `pga_visualiser`: bracket inside character literal
      "const STYLE* = \"\"\"<style>\n\"\"\" &\n  \"\"\"</style>\"\"\"\n  ## Style of page.\n",
        # `design/page.nim` of `dance_ontology`: long strings joined over lines
      "const DOC_EMPTY = \"## TODO: Document.\"  ## Doc waiting for honest text.\n",
        # `declarations.nim` of `knoller`: string holding note is no doc
      "let s = \"\"\"\n#!fix off\n\"\"\"  ## Text.\n",
        # `tests/suites/test_fixes.nim` of `overseer`: doc trailing close of long string
      "const FLOOR_FUNCTIONS_REFERENCE =\n  when DIMENSIONS == 4 and IS_RIGID: 73\n" &
      "  elif DIMENSIONS == 5 and IS_CONFORMAL: 84\n  else: 1\n" &
      "  ## Reference functions own nimcache holds at pin.\n",
        # `tests/suites.nim` of `pga_benchmark`, out of its section: branches of `when` below `=`
      "const BYTES_MEMORY_TOTAL* =\n" &
      "    CAPACITY_ARENA_PROGRAM + 2 * CAPACITY_ARENA_FRAME +\n" &
      "    FRAMES_TIMING_MAX * sizeof(float32)\n" &
      "  ## Sum every fixed-size reservation this binary makes.\n",
        # `src/desktop/main.nim` of `pga_visualiser`, out of its section: sum running on after `+`
      "const FACINGS* =\n  block:\n    var each = 0\n    each\n" &
      "  ## Name each state two stand in to one another.\n",
        # `simulation/words.nim` of `dance_ontology`: `block:` below `=`
      "const WIDE_TEMPO* = Tempo(\n  ## Hold how long this drawing takes to say move.\n" &
      "  quick: 1)\n",
        # `src/dance_ontology/map.nim` of `dance_ontology`: doc right below first line, as cost
    ]:
      check kept.isDocumented
    check checkDocsMissing("a.nim", "let s = \"\"\"\nx\n\"\"\"  ## Text.\nlet t = 1\n").mapIt(
      it.line,
    ) == @[4]  # doc trailing long string stands above next line as no doc of it


  test "value or body opening long string takes doc where string closes, never inside it":
    # Case held, each value opening long string on its line:
    #   `DRIVE_NIM` of `tests/suites/test_waits.nim` of `overseer`.
    #     It is out of its section, since name inside section takes none (D1 c of #1020).
    #   `HEAD_BODY` of `design/rig_page.nim` of `dance_ontology`.
    let
      value = "const PAGE* = \"\"\"\n<p>\n\"\"\"\nconst NEXT = 1  ## Next.\n"
      wide = "const PAGE* = \"\"\"\n<p>\n\"\"\" & \"" & "x".repeat(80) & "\"\n"
      body = "func page*(): string = \"\"\"\n<main>\n\"\"\"\n"
    check value.documented ==
        value.replace("\"\"\"\nconst NEXT", "\"\"\"  ## TODO: Document.\nconst NEXT")
    check wide.documented == wide & "  ## TODO: Document.\n"  # joined line would not fit
    check body.documented == body & "  ## TODO: Document.\n"  # first line after body string
    for source in [value, wide, body]: check source.documented.isDocumented


  test "value over lines takes doc after `=` ending its first line, else at its close":
    # `nim jsondoc` of Nim 2.2.12 and 2.4.0 reads doc of value over lines there alone.
    #   It reads doc of `case` value on line below last branch.
    # Nim parses no doc:
    #   Below `=` ending first line.
    #   After `=` of named argument or `:` of field inside open bracket.
    let
      field = "const P = Pair(a:\n  1, b: 2)\n"
      argument = "const Q = foo(a =\n  2, b = 3)\n"
      opened = "const R = foo(\n  1, 2)\n"
      chained = "const S = 1 +\n  2\n"
      equals = "const T =\n  foo(1)\n"
      wide = "const " & "W".repeat(90) & " =\n  foo(1)\n"
      cased = "const U = case K\n  of A: 1\n  of B: 2\n"
    check field.documented == "const P = Pair(a:\n  1, b: 2)  ## TODO: Document.\n"
    check argument.documented == "const Q = foo(a =\n  2, b = 3)  ## TODO: Document.\n"
    check opened.documented == "const R = foo(\n  1, 2)  ## TODO: Document.\n"
    check chained.documented == "const S = 1 +\n  2  ## TODO: Document.\n"
    check equals.documented == "const T =  ## TODO: Document.\n  foo(1)\n"
    check wide.documented == wide.replace("foo(1)\n", "foo(1)  ## TODO: Document.\n")
      # joined first line would not fit
    check cased.documented == cased & "  ## TODO: Document.\n"
    for source in [field, argument, opened, chained, equals, wide, cased]:
      check source.documented.isDocumented


  test "value opening `block` with no doc takes `#  TODO: Document.` above it, blank line above":
    # Ruling D1 c of #1020: doc of value opening `block` stands above its declaration.
    #   It does so since `nim doc` reads none there, and comment there counts as its doc.
    #   D1 b marks placeholder `#` and two spaces, so expectation of `#` and one space moves with
    #       D1 b.
    #   Domain:
    #     Global at top level and under `when`, under code, doc of module and none.
    #     Doc in each place doc position moves from.
    #     Local and name inside section, which take none.
    let blocked = "const V = block:\n  1\nconst W = block outer:\n  2\n"
    check checkDocsMissing("a.nim", blocked).mapIt((it.line, it.brief)) == @[
      (1, "declaration takes doc comment; got `const V`" & HELP_DOC),
      (3, "declaration takes doc comment; got `const W`" & HELP_DOC),
    ]
    check blocked.documented == "#  TODO: Document.\nconst V = block:\n  1\n\n" &
      "#  TODO: Document.\nconst W = block outer:\n  2\n"
    check blocked.documented.isDocumented
    check blocked.documented.isSettled  # doc position passes what missing doc writes
    for (source, documented) in [
      (
        "## Module.\nconst V* = block:\n  1\n",
        "## Module.\n\n#  TODO: Document.\nconst V* = block:\n  1\n",
      ),  # doc of module stays (#980)
      (
        "const\n  A* = 1  ## A.\n  B* = block:\n    2\n",
        "const  #  TODO: Document.\n  A* = 1  ## A.\n  B* = block:\n    2\n",
      ),  # name inside section takes none; section takes its own
      ("const\n  B* = block:\n    2\n", "const  #  TODO: Document.\n  B* = block:\n    2\n"),
      (
        "when true:\n  let C* = block:\n    3\n",
        "when true:\n  #  TODO: Document.\n  let C* = block:\n    3\n",
      ),  # `when` opens no scope, so `C` is global
    ]:
      checkpoint source
      check source.documented == documented
      check documented.isDocumented
      check documented.isSettled
    let below = "const F* =\n  block:\n    6\n"
    check below.documented == "#  TODO: Document.\n" & below  # doc position leaves `block` for hand
    for kept in [
      "#  Doc.\nconst V = block:\n  1\n",
      "# Doc.\nconst V = block:\n  1\n",  # form #1070 wrote counts, so no placeholder beside it
      "const A = 1  ## A.\n#  Doc.\nconst V = block:\n  1\n",  # doc position adds blank line
      "{.experimental: \"strictFuncs\".}\n\n## Doc.\nconst V = block:\n  1\n",  # doc position: `#`
      "const V = block:\n  ## Doc.\n  1\n",  # inside: doc position moves it
      "const V =  ## Doc.\n  block:\n    1\n",  # on `=` line, which hand moves
      "proc f() =\n  ## Do.\n  let v = block:\n    1\n  discard v\n",  # local takes none
    ]:
      checkpoint kept
      check kept.isDocumented


  test "type running over lines reads doc where it closes, and name inside its brackets none":
    # Cases held, whose fix broke parse of each:
    #   `stamp_shown` of `src/desktop/panel.nim` of `pga_visualiser`.
    #   `WalkAsk` of `simulation/walk.nim` of `dance_ontology`.
    #   `Posed` of `tests/test_rigid.nim` of `dance_ontology`.
    #   `DecodeBrotli` of `src/font_files.nim` of `overseer`.
    for kept in [
      "type Panel = object  ## Panel.\n  stamp_shown*: Option[tuple[\n" &
        "    revision: int, search: string,\n    revision_selection: Option[int]\n  ]]\n" &
        "    ## What list was last filtered against.\n",
      "type WalkAsk = tuple[rig: Rig, band: Band, apart, most,\n" &
        "                    step: float, is_away: bool]\n  ## One walk, by every argument.\n",
      "type DecodeBrotli = proc (\n  size_encoded: csize_t, encoded: ptr uint8\n" &
        "): cint {.cdecl, gcsafe.}\n  ## Define one-shot decode into sized buffer.\n",
    ]:
      check kept.isDocumented
    # Case held: `leaving` of `tests/suites/test_timings.nim` of `pga_visualiser`.
    #   It is routine declared inside bracket, whose body takes doc as any routine's does.
    let declared = "check not compiles(block:\n  proc leaving() =\n    return\n  leaving())\n"
    check checkDocsMissing("a.nim", declared).mapIt(it.line) == @[2]
    check declared.documented == "check not compiles(block:\n  proc leaving() =\n" &
        "    ## TODO: Document.\n    return\n  leaving())\n"
    let bare = "type Pair = tuple[a: int,\n  b: int]\n"
    check bare.documented == "type Pair = tuple[a: int,\n  b: int]  ## TODO: Document.\n"


  test "one-line routine reads as stacked only under run of such routines and its comment":
    # Case held: `template at` of `src/comments.nim` of `overseer`.
    #   It is nested below bindings of routine whose doc stands above them.
    let nested = "proc scan() =\n  ## Scan.\n  let n = 1\n  template at(k: int): int = k + n\n" &
      "  discard at(0)\n"
    check checkDocsMissing("a.nim", nested).mapIt(it.line) == @[4]
    check "# Bounds.\nfunc low(a: O): O {.borrow.}\nfunc high(a: O): O {.borrow.}\n".isDocumented
    # Case held: `page` of `tests/suites/test_asks.nim` of `dance_ontology`.
    #   It is nested right below doc of its routine, which is no group comment.
    let below = "func arranged(): float =\n  ## Where follow stands.\n" &
        "  func page(radians: float): float = 90.0 - radians\n  page(1.0)\n"
    check checkDocsMissing("a.nim", below).mapIt(it.line) == @[3]
    # Case held: stack of `design/rig_view.nim` of `dance_ontology`, whose third routine is no
    #     delegation.
    #   So run ends there for each routine below it.
    let broken = "# Entries of recording, read as viewer reads them.\n" &
      "proc entry(i: int): JsObject = ENTRIES_ALL[i]\nproc sweep(): JsObject = entry(PICK)\n" &
      "proc moments(recording: JsObject): int = (if has(recording, \"at\"): count(recording.at) " &
      "else: 0)\nproc moments(): int = moments(sweep())\n" &
      "proc isStill(recording: JsObject): bool = has(recording, \"key\")\n"
    check checkDocsMissing("a.nim", broken).mapIt(it.line) == @[4, 5, 6]
    check broken.documented.isDocumented  # one run writes each doc due


  test "body in stack forwards where it applies one operator at most, whatever its length":
    template linesDue(body: string): seq[int] =
      ## Read each line that takes doc, where routine of `body` stands alone under its comment.
      checkDocsMissing("a.nim", "# Forward.\nfunc apply(a, b: O): O = " & body & "\n")
        .mapIt(it.line)
    for body in [
      "a",  # name
      "entry(PICK)",  # call
      "a.b[c].d(e, f = 1, g = 2)",  # field, index and named arguments
      "a.from",  # field whose name is keyword
      "return entry(a)",
      "`if`(a, \"if\")",  # quoted name and string, which are no keyword
      "twice(a)  #[ Note\n  if a: b ]#",  # comment running past line
      "cast[O](a)",
      "⊖a",  # operator, as `attitudePin` of `alias_results` of `pga_benchmark`
      "a ∧ b",
      "a in b",
      "not a",
      "clamp(a, -1, b)",  # sign of literal is part of it
      "commandsOfPanel(a.view_of_model, b.view_of_model, CAPTIONS_OF_PANEL)",  # 68 bytes
    ]:
      checkpoint body
      check body.linesDue.len == 0
    for body in [
      "(-a.x, -a.y)",  # own value, though short, as `-` of `vector.nim` of `dance_ontology`
      "b ∨ (a ∧☆ b)",
      "not (a in b)",
      "if a: b else: c",
      "(proc() = a.flipped)",  # closure, as `flipping` of `text_layers.nim` of `rictaigau`
      "discard a.click()",
      "a + b - c",
      "twice(a); twice(b)",
      "\"\"\"a\n  b\"\"\"",  # string running past line
      "",
    ]:
      checkpoint body
      check body.linesDue == @[2]


  test "iterator in stack forwards where it holds one walk and one yield":
    # Case held: `items` of `pga/algebra.nim` of PGA library, which stands among borrows.
    check "# Borrow.\niterator items(b: O): char = (for d in string(b): yield d)\n".isDocumented
    for body in [
      "(for i in 0..<b.len: yield b[i])", "yield b", "(for d in b: echo d)",
      "(for d in b: (log(d); yield d))",
    ]:
      checkpoint body
      let source = "# Borrow.\niterator items(b: O): char = " & body & "\n"
      check checkDocsMissing("a.nim", source).mapIt(it.line) == @[2]


  test "operator takes doc where routine of plain name does, borrow and poison aside":
    # Case held: arithmetic of `simulation/vector.nim` of `dance_ontology`, lines 59, 60 and 64.
    #   Check read names alone, and operator in backticks is no name there (#2055).
    #   Domain: operator of each routine kind, alone, nested, in stack and declared forward.
    let found = "# Arithmetic of vectors, one operation to line.\n" &
      "func `+`*(a, b: Vector): Vector = (a.x + b.x, a.y + b.y, a.z + b.z)\n" &
      "func `*`*(a: Vector, length: Metres): Vector = a * float(length)\n"
    check checkDocsMissing("a.nim", found).mapIt(it.line) == @[2, 3]
    check found.documented.isDocumented
    for keyword in ["converter", "func", "iterator", "macro", "method", "proc", "template"]:
      for (shape, due) in [
        ("K N*(a, b: V): V =\n  let c = a\n  c.added(b)\n", @[1]),
        ("K N*(\n  a, b: V\n): V {.inline.} =\n  a.added(b)\n", @[1]),
        ("when true:\n  K N*(a, b: V): V =\n    a.added(b)\n", @[2]),
        ("proc f() =\n  ## Do.\n  K N*(a, b: V): V = a.added(b)\n", @[3]),
        ("# Forward.\nK N*(a, b: V): V = a.added(b)\nK N*(a, b: W): W = (-a.x, -b.x)\n", @[3]),
        ("K N*(a, b: V): V\nK N*(a, b: V): V =\n  a.added(b)\n", @[1, 2]),
        ("K N(a, b: V): V =\n  a.added(b)\n", @[1]),
        ("K N*(a: V): V {.inline, error: \"TODO:  |⊙ a\".}\n", @[1]),  # Planned (IV.1).
        ("K N*(a: V): V {.\n  error: \"TODO: Unitize.\"\n.}\n", @[1]),
        # Neither pragma below is one of routine, or one that excuses its doc.
        ("K N*(a, error: V): V {.effectsOf: error, noinit.} =\n  a.added(error)\n", @[1]),
        ("K N*(a {.error.}: V): V = a.flipped\n", @[1]),
        ("K N*(a: V): V {.inline.} =  # {.borrow.}\n  a.flipped\n", @[1]),
        ("K N*(a: V): V =\n  when IS_FLAT: {.error: \"Use other.\".}\n", @[1]),
      ]:
        for name in ["add", "`+`"]:
          let source = shape.replace("K ", keyword & " ").replace("N", name)
          checkpoint source
          let reports = checkDocsMissing("a.nim", source)
          check reports.mapIt(it.line) == due
          check reports.allIt("got `" & keyword & " " & name.strip(chars = {'`'}) & "`" in it.brief)
      for kept in [
        "K `==`*(a, b: Moment): bool {.borrow.}\n",  # `leaves.nim` of `tsicrepu`
        "K `==`*(p, q: Position): bool {.error:\n  \"Use `=~`.\"\n.}\n\n\n" &
          "K `==`*(d, e: Direction): bool {.error:\n  \"Use `=~`.\"\n.}\n",
          # `euclid.nim` of `pga_visualiser`: two poisons, and neither declares other forward
        "K `=copy`*(a: var Held, b: Held) {.error.}\n",  # as `runtimes.nim` of `tsicrepu`
      ]:
        checkpoint kept
        check kept.replace("K ", keyword & " ").isDocumented
      # Doc that exempt operator holds still takes place of routine's doc.
      for shape in [
        "K N*(a, b: T): bool {.borrow.}  ## Compare.\n",
        "K N*(a, b: T): bool {.error: \"Use `=~`.\".}\n\n  ## Compare.\n",
      ]:
        let
          source = shape.replace("K ", keyword & " ")
          (named, spelled) = (source.replace("N*", "eq*"), source.replace("N*", "`==`*"))
        checkpoint spelled
        check checkDocs("a.nim", spelled).mapIt(it.line) == @[1]
        check spelled.fixed == named.fixed.replace("eq*", "`==`*")
        check spelled.fixed.isSettled
      # Neither of two such operators of one name declares other forward.
      let
        pair = "K `==`*(a, b: T): bool {.borrow.}  ## Compare.\n" &
          "K `==`*(a, b: U): bool {.borrow.}\n"
      check checkDocs("a.nim", pair.replace("K ", keyword & " ")).mapIt(it.line) == @[1]


  test "default of parameter is no body, and body running past its line forwards nothing":
    let defaulted = "# Forward.\nfunc apply(a: int = 1, b = 2): int = (if a > b: a else: b)\n"
    check checkDocsMissing("a.nim", defaulted).mapIt(it.line) == @[2]
    check "# Forward.\nfunc apply(a: int = 1 + 2 + 3): int = twice(a)\n".isDocumented
    let spanned = "# Forward.\nfunc apply(a: int): int = twice(a,\n  a)\n"
    check checkDocsMissing("a.nim", spanned).mapIt(it.line) == @[2]


  test "fix writes comments alone, so each token of code stays as it was":
    for breach in [
      "const N* = 3\ntype\n  Box* = object\n    width*: int\n" &
        "proc area*(b: Box): int =\n  b.width\n",
      "type\n  Bases* = set[int]  ## TODO: Make distinct.\n" &
        "func f*(): int =\n  ## TODO: Later.\n  1\n",
      "const\n  PAGE* = \"\"\"\n<p>\n\"\"\"\n  NEXT = 1\n" &
        "func page*(): string = \"\"\"\n<main>\n\"\"\"\n",
      "let x = foo(\n  1,\n)\nlet (a, b) = (1, 2)\nconst S = \"## TODO: x\"\n",
      "const V = block:\n  1\nconst W = 2\nconst X = block:\n  3\n",  # `#` above `block` value
    ]:
      check breach.documented != breach  # each source takes doc
      check breach.documented.spellingsCode == breach.spellingsCode


  test "fix traces each line it writes to none, and each line it keeps to its input line":
    let fix = fixDocsMissing("a.nim", "const N = 3\nproc f() =\n  discard\n")
    check fix.source == "const N = 3  ## TODO: Document.\nproc f() =\n  ## TODO: Document.\n" &
      "  discard\n"
    check fix.origin == @[1, 2, 0, 3, 4]  # joined line keeps its input line
    check fix.fixed.mapIt(it.line) == @[1, 2]



suite "Article VI.9":
  test "doc after value or on `=` line is read, and doc above, inside block or on keyword none":
    # Case held: rulings of D1 c of #1020 write `#` where Nim reads no doc.
    #   They write `##` again where later Nim reads one.
    # So this test fails once compiler building suite reads one more place.
    # Domain: each place doc of constant, binding, type or local can stand.
    for (source, name, doc) in [
      ("const A* = 1  ## Doc.\n", "A", "Doc."),  # after plain value
      ("const\n  B* = 2  ## Doc.\n", "B", "Doc."),  # after plain value in section
      ("var C* = 3  ## Doc.\n", "C", "Doc."),
      ("type D* = object  ## Doc.\n", "D", "Doc."),
      ("const E* =  ## Doc.\n  5\n", "E", "Doc."),  # on `=` line, value below
      ("const F* =  ## Doc.\n  block:\n    6\n", "F", "Doc."),  # `block:` below, two indents
      ("const G* = block:  ## Doc.\n  7\n", "G", ""),  # after `block:`
      ("const H* = block:\n  ## Doc.\n  8\n", "H", ""),  # first in body of block
      ("const  ## Doc.\n  I* = 9\n", "I", ""),  # on keyword line of section
      ("let  ## Doc.\n  J* = 10\n", "J", ""),
      ("type  ## Doc.\n  K* = object\n", "K", ""),
      ("var  ## Doc,\n  ##   of two lines.\n  P* = 15\n", "P", ""),  # outline lexer joins
      ("const\n  ## Doc.\n  L* = 12\n", "L", ""),  # above name in section
    ]:
      check source.docsRead == ("Module.", @[(name, doc)])
    for source in ["## Doc.\nconst M* = 13\n", "\n## Doc.\nconst M* = 13\n"]:
      check source.docsRead == ("Module.Doc.", @[("M", "")])  # above keyword joins module's
    check "const A* = 1  ## A.\n\n## Doc.\nconst\n  Q* = 16\n".docsRead ==
        ("Module.Doc.", @[("A", "A."), ("Q", "")])  # above section keyword past code joins module's
    check "proc n*() =\n  ## Do.\n  ## Doc.\n  const O = 1\n  discard O\n".docsRead.docs ==
      @[("n", "Do. Doc.")]  # above local with no blank line joins routine's
    check "proc n*() =\n  ## Do.\n\n  ## Doc.\n  const O = 1\n  discard O\n".docsRead.docs ==
      @[("n", "Do.")]
    for source in [
      "proc f*() =\n  ## Do.\n  const  ## Doc.\n    a = 1\n  discard a\n",  # on keyword line
      "proc f*() =\n  ## Do.\n  const\n    ## Doc.\n    a = 1\n  discard a\n",  # below keyword
    ]:
      check source.docsRead.docs == @[("f", "Do.")]  # no doc of local section


  test "doc of declaration inside body is read nowhere, but in template's body and entry block":
    # Case held: ruling D1 b of #1020 marks each doc inside body that Nim reads not with `#` and two
    #     spaces.
    #   Doc of routine keeps `##`.
    # So this test fails once compiler building suite reads doc of one more place.
    #   Private type at top level gives entry, so case of private name below can fail.
    #     `nim jsondoc` without `--docInternal` listed none, which passed whatever Nim read there.
    # Domain:
    #   Binding, type, field and enum member of routine, of macro, of `static:` and of `block:`.
    #     Each with doc trailing and on next line.
    #   Type, constant and routine, which compiler building suite reads, in each of:
    #     Body of template that expands at top level.
    #     Entry block.
    for source in [
      "proc f*() =\n  ## Do.\n  let x = 1  ## Doc.\n  discard x\n",
      "proc f*() =\n  ## Do.\n  let x = 1\n    ## Doc.\n  discard x\n",  # next line
      "proc f*() =\n  ## Do.\n  const\n    a = 1  ## Doc.\n  discard a\n",  # name of section
      "proc f*() =\n  ## Do.\n  type T = object  ## Doc.\n    x: int  ## Doc.\n  discard T()\n",
      "proc f*() =\n  ## Do.\n  type K = enum\n    A  ## Doc.\n  discard A\n",
      "proc f*() =\n  ## Do.\n  proc g() =\n    ## Doc.\n    discard\n  g()\n",  # nested routine
      "proc f*() =\n  ## Do.\n  block:\n    type B = int  ## Doc.\n    discard B(1)\n",
    ]:
      checkpoint source
      check source.docsRead.docs == @[("f", "Do.")]
    check "type TopT = int  ## Doc.\n".docsRead.docs == @[("TopT", "Doc.")]  # control, private
    for source in [
      "static:\n  type S = int  ## Doc.\n  discard S(1)\n",
      "block:\n  type B = int  ## Doc.\n  discard B(1)\n",
    ]:
      checkpoint source
      check source.docsRead.docs.len == 0
    check ("import std/macros\nmacro m*(): untyped =\n  ## Emit.\n  type M = int  ## Doc.\n" &
      "  discard M(1)\n  result = newEmptyNode()\n").docsRead.docs == @[("m", "Emit.")]
    let expanded = "template t*() =\n  ## Tem.\n  type T* = int  ## Doc of T.\n" &
      "  const C* = 1  ## Doc of C.\n  proc p*() =\n    ## Doc of p.\n    discard\n\nt()\n"
    check expanded.docsRead.docs.mapIt(it[1]) == @["Tem.", "Doc of T.", "Doc of C.", "Doc of p."]
      # where template expands at top level, `nim doc` reads doc of each of its declarations
    check ("when isMainModule:\n  type E* = int  ## Doc.\n  const EC* = 1  ## Doc.\n" &
      "  echo E(1), EC\n").docsRead.docs == @[("E", "Doc."), ("EC", "Doc.")]  # entry block


  test "doc opening body of call is doc of no call, and joins module's where call expands there":
    # Case held: `##` opening body of suite "Internal: Simulation against Reference", line 539.
    #   Suite is in `tests/suites/test_asks.nim` of `dance_ontology`.
    #   `nim doc` reads that `##` nowhere, so it takes `#` and two spaces (D1 b of #1020).
    # This test fails once compiler building suite reads such doc as doc of call.
    # Domain:
    #   `suite` and `test` of `std/unittest`.
    #   Template wrapping body in `block`.
    #   Template expanding body at top level.
    #     There `nim doc` adds `##` to doc of module, and `#` and two spaces keep it out.
    check ("import std/unittest\nsuite \"Group\":\n  ## Doc of suite.\n  test \"case\":\n" &
      "    ## Doc of test.\n    check true\n").docsRead == ("Module.", @[])
    let
      wrapped = "template group(name: string, body: untyped) =\n  ## Run body in block.\n" &
        "  block:\n    body\n\n"
      expanded = "template group(name: string, body: untyped) = body\n  ## Expand body.\n\n"
    check (wrapped & "group \"Blocked\":\n  ## Doc of group.\n  type B = int  ## Doc of B.\n" &
      "  discard B(1)\n").docsRead == ("Module.", @[("group", "Run body in block.")])
    for (doc, module) in [("## ", "Module.Doc of group."), ("#  ", "Module.")]:
      check (expanded & "group \"Plain\":\n  " & doc & "Doc of group.\n" &
        "  type GroupT* = int  ## Doc of GroupT.\n").docsRead ==
          (module, @[("group", "Expand body."), ("GroupT", "Doc of GroupT.")])
        # doc of name inside such body is read, as of template's own body

## Hold claims of comment to Article VI.10, as Architect ruled on rule 2 of #443.
##   Each claim of comment opens with capital and closes with period.
##   Each path, literal and name of comment stands in backticks.
##   Lowercase line deeper than line above wraps its sentence.
##   Line with no closing mark before capitalised line takes no report.
##   Citation of charter stands bare, and generated doc is unread.
##   Fix writes each backtick, period and capital it can, and nothing second time.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/knoller/[chain, claims, reports, tokens]
import ./sources


const  #  Quote lines of PGA library, whose claims suite reads.
  BORROWS =
    "# Borrow necessary functions for using distinct types (i.e. for added type safety).\n" &
    "#   Ideally Nim would have feature to auto borrow everything, but prevent interop.\n" &
    "func `&`(a, b: BasisDigits): BasisDigits {.borrow, compileTime.}\n" &
    "func `and`(a, b: BasisFlags): BasisFlags {.borrow, compileTime, used.}  # Used in " &
    "cayleys.nim.\n" &
    "func `not`(a: BasisFlags): BasisFlags {.borrow, compileTime, used.}  # Used in " &
    "cayleys.nim.\n" &
    "func `xor`(a, b: BasisFlags): BasisFlags {.borrow, compileTime, used.}  # Used in " &
    "cayleys.nim.\n" &
    "func countSetBits(b: BasisFlags): int {.borrow, compileTime.}\n" &
    "func len(b: BasisDigits): int {.borrow, compileTime.}\n" &
    "iterator items(b: BasisDigits): char = (for d in string(b): yield d)\n" &
    "template `[]`(b: BasisDigits, i: int): char {.used.} = string(b)[i]  # Used in " &
    "cayleys.nim.\n" &
    "template `in`(c: char, b: BasisDigits): bool = c in string(b)\n"
    ## Quote lines 118 to 128 of `pga/algebra.nim` of PGA library at `3d9696e`.
  TO_BASIS =
    "func toBasis(b: BasisDigits): Basis {.compileTime, noinit, used.} =  # Used in " &
    "\"cayleys.nim\".\n" &
    "  ## Convert digit representation of basis to associated basis.\n"
    ## Quote lines 230 and 231 of `pga/algebra.nim` at `3d9696e`.
  CAYLEY =
    "  Cayley2D* =  ## Define data structure for constructing binary algebra operations.\n" &
    "    array[Basis, array[Basis, seq[BasisSigned]]]  # Support conformal operators with " &
    "`seq`.\n" &
    "    # TODO: Avoid seq as heap allocated, perhaps array with count custom type.\n" &
    "    #   Applies especially for 1D which only uses singular slot.\n"
    ## Quote lines 23 to 26 of `pga/cayleys.nim` at `3d9696e`.
  SUBTYPES =
    "macro defineMultivectors(): untyped =\n" &
    "  ## Define specialized subtypes for n-dimensional PGA.\n" &
    "  ##   This indirection is necessary as enums must be contiguous (e.g. for " &
    "scalars/even/odd).\n" &
    "  ##     The ideal would be using sub ranges (e.g. E1..E4 for grade 1, E41..E12 for " &
    "grade 2).\n"
    ## Quote lines 34 to 37 of `pga/multivectors.nim` at `3d9696e`, trailing space of line 34
    ##     dropped.
  INDEX =
    "func index[B: static Bases](b: Basis): range[0 .. B.card-1] {.inline, noinit.} =\n" &
    "  ## Convert basis to subset index.\n" &
    "  ##   Note: returns range instead of int, avoiding uncecessary checks in generated output.\n"
    ## Quote lines 90 to 92 of `pga/multivectors.nim` at `3d9696e`.
  EQUATIONS =
    "  test \"Equation 2.13\":\n" &
    "    var 𝐦 = ELEMENTS[Basis.scalar.succ]  # 1'e1\n" &
    "    for b in Basis:\n" &
    "      if b.grade == Grade(1) and b != Basis.scalar.succ:\n" &
    "        𝐦 = 𝐦 ∧ ELEMENTS[b]  # 1'e1 ∧ 1'e2 ∧ ... ∧ 1'en\n"
    ## Quote lines 166 to 170 of `tests/suites.nim` at `3d9696e`.
  ORDERING =
    "func constructAlgebra(dimensions: int): Algebra {.compileTime, noinit.} =\n" &
    "  ## Construct algebra for `dimensions`-dimensional PGA.\n" &
    "  ##   Follow Lengyel's basis convention as opposed to lexicographic ordering.\n" &
    "  ##     For pedagogical interop with standard linear algebra and related math.\n" &
    "  ##   Differences from lexicographical ordering:\n" &
    "  ##     Order 3D 2-vectors by which basis does NOT appear (e₂₃, e₃₁, e₁₂).\n" &
    "  ##       Matches with quaternion imaginary units i, j, k.\n" &
    "  ##     Order 3D antiscalar in decending order (e₃₂₁),\n" &
    "  ##       so motors can be sum of sin/cos instead of difference.\n" &
    "  ##     Order 4D 2/3-vectors to align as right complements of basis vectors,\n" &
    "  ##       to consider 4x4 transformation matrix rows as planes, columns as points.\n"
    ## Quote lines 156 to 166 of `pga/algebra.nim` at `3d9696e`: lines 163 and 165 wrap lowercase.
  OPERATORS =
    "## Source files ordered to be read as reference, with optimized compiled representation.\n" &
    "## This file serves as documentation for underlying operators provided in " &
    "`operators.nim`.\n" &
    "##   Each operator is also documented in case symbols are non-obvious for those " &
    "unfamiliar.\n" &
    "## Each operator has human readable aliases for external use.\n" &
    "##   Operators use symbols as base form to simplify equations at cost of typability.\n" &
    "##   E.g. (∙𝐦 + ∘𝐦) ∨ (∙𝐧 + ∘𝐧) vs (bulk(𝐦) + weight(𝐦)).antiWedge(bulk(𝐧) + weight(𝐧))\n" &
    "##   All operators and aliases should have documentation.\n" &
    "##     Operators' documentation should specify what operator is and is called.\n"
    ## Quote lines 25 to 32 of `pga.nim` at `3d9696e`: line 30 has no closing mark.
  CARRIER =
    "when IS_CONFORMAL:\n" &
    "  func carrier*(m: Multivector): Multivector {.inline.} = ⊟m\n" &
    "    ## Get carrier of multivector as lowest dimensional flat object containing it, " &
    "i.e. 𝐦 ∧ eₙ.\n" &
    "    ##   Has effect of annihilating flat part of multivector as eₙ ∧ eₙ = 0,\n" &
    "    ##   Also add eₙ to each round component, making it flat geometry.\n" &
    "    ##   Carrrier contains center of original multivector.\n"
    ## Quote lines 226 to 231 of `pga.nim` at `3d9696e`: line 229 has no closing mark.
  GENERATED =
    "    # Construct UFCS basis element constructor function.\n" &
    "    result.add emitFunc(\n" &
    "      name = toLower($b),\n" &
    "      docs = &\"Initialize multivector as singular {b} basis element via UFCS " &
    "shorthand.\",\n" &
    "    )\n"
    ## Quote lines 155 to 158 of `pga/multivectors.nim` at `3d9696e`, call closed below them.
  SCALARS =
    "# TODO: Add sqrt, abs, div, exp, etc. to library when homogeneous scalars are in.\n" &
    "func sqrt(m: Multivector): MultivectorScalars =\n" &
    "  ## Find square root of dual number, i.e. √𝐦.\n\n\n" &
    "# TODO: Define to converters for every compatible multivector forms.\n" &
    "#   I.e. for all compatible demotions and promotion to full multivector.\n"
    ## Quote lines 68 to 70 of `tests/suites.nim`, and lines 240 and 241 of `pga/multivectors.nim`,
    ##     at `3d9696e`.
  COMMENTED =
    "    # var elements = newNimNode(nnkCurly)\n" &
    "    # for b in constructVectorParity(is_odd):\n" &
    "    #   elements.add nnkDotExpr.newTree(ident\"Basis\", ident($b))\n" &
    "    let bases = constructVectorParity(is_odd)\n\n\n" &
    "# func `=~`*(m, n: Multivector): bool =\n" &
    "#   ## Compare approximate equality between multivectors, i.e. 𝐦 ≈ 𝐧.\n" &
    "#   for b in Basis:\n" &
    "#     if not (m[b] =~ n[b]):\n" &
    "#       return false\n" &
    "#   true\n\n" &
    "    # when IS_RIGID: skip()\n" &
    "    # when IS_CONFORMAL:\n" &
    "    #   for 𝐦, 𝐧, 𝐨 in sampleMultivectors():\n"
    ## Quote lines at `3d9696e` of code commented one space past marker.
    ##   Lines are 69 to 72 and 211 to 216 of `pga/multivectors.nim`, and 433 to 435 of
    ##       `tests/suites.nim`.
  RIG =
    "## Every measurement simulation is built from, each with where it came from.\n" &
    "##\n" &
    "##   Rig is tape's numbers: rounds of torso, neck and head,\n" &
    "##     lengths of arm's three links, and how far each joint will go before\n" &
    "##     it hurts.  Radii and reaches are derived from them, never entered.\n" &
    "##   Figures are mixed-sex midpoints of ANSUR II (2012) medians, with\n" &
    "##     NASA-STD-3000 and AAOS tables for joints.  Male / female:\n" &
    "##       chest round 1.00 / 0.92 and waist 0.94 / 0.86, so one-cylinder\n" &
    "##         torso takes 0.95;  neck round 0.39 / 0.34 -> 0.37;  head 0.57 / 0.55\n" &
    "##         -> 0.56;  stature 1.76 / 1.62 -> crown at 1.69;  acromion height\n" &
    "##         1.44 / 1.33 -> shoulders at 1.40;  biacromial breadth 0.40 / 0.36\n" &
    "##         with joint's centre two centimetres or so inside bone\n" &
    "##         -> shoulders 0.18 out from axis;  acromion to radiale 0.34 /\n" &
    "##         0.31 less that offset -> upper arm of 0.31;  radiale to stylion\n" &
    "##         0.27 / 0.24 -> forearm of 0.25;  grip's centre about 0.08 past wrist\n" &
    "##         crease;  hand length 0.193 / 0.180 -> hand of 0.19;  palm length 0.116 /\n" &
    "##         0.108 -> 0.11;  hand breadth 0.088 / 0.078 -> 0.083;  hand round 0.212 /\n" &
    "##         0.187 -> 0.20;  forearm round 0.27 -> limb radius 0.045.\n" &
    "##       Relaxed hand: middle finger at rest with arm hanging, 32, 27 and 10 degrees at\n" &
    "##         its three joints (Lee and Jung 2010, forty adults), curled further so hanging\n" &
    "##         hand shortens to 0.77 of straight, as measured (Garrett 1971) -> fingertip 0.15\n" &
    "##         from wrist crease, about 30 degrees toward palm.  Derived: no study measures\n" &
    "##         that distance.\n"
    ## Quote lines 1 to 23 of `simulation/rig.nim` of `dance_ontology` at `e9ac1be1`.
    ##   Two spaces after `;` space clauses of one sentence.
  LIBRARY = [
    BORROWS, TO_BASIS, CAYLEY, SUBTYPES, INDEX, EQUATIONS, ORDERING, OPERATORS, CARRIER,
    GENERATED, SCALARS, COMMENTED,
  ]
    ## List each excerpt of library above, which laws of fix read.


func bare(kind, text: string, inner = text): string =
  ## Read short text of finding of bare span of kind, its text in backticks as value expected.
  kind & " in comment stands in backticks; got `" & text & "`; expect `" & inner &
    "`; help: put the " & kind & " in backticks"


func capital(word: string): string =
  ## Read short text of finding of claim opening in lowercase at word.
  "claim of comment opens with capital; got `" & word & "`; expect `" & word.capitalizeAscii &
    "`; help: open the claim with a capital letter"


func period(word: string): string =
  ## Read short text of finding of claim ending at word with no closing mark.
  "claim of comment closes with period; got `" & word & "`; help: close the claim with a period"


func cut(word: string): string =
  ## Read short text of finding of claim cut short at word.
  "claim of comment ends cut short, so hand closes it; got `" & word & "`; help: write the " &
    "claim to its end, and close it with a period"


func lowercase(word: string): string =
  ## Read short text of finding of line opening in lowercase at word after sentence end.
  "line of comment opens in lowercase after sentence end, so fix it by hand; got `" & word &
    "`; help: open the line with a capital letter, or join it to the sentence above"


func found(source: string): seq[(int, string)] =
  ## Read line and message of each report of comment form in source.
  checkClaims("a.nim", source).mapIt((it.line, it.brief))


func fixed(source: string): string =
  ## Write each fix of comment form, as `koch fix` does.
  fixClaims("a.nim", source).source


func isSettled(source: string): bool =
  ## Decide whether source reports no comment form and fixes to itself again.
  checkClaims("a.nim", source).len == 0 and source.fixed == source


func spellingsCode(source: string): seq[string] =
  ## Read spelling of each token of source but comments, in order.
  for t in source.tokens:
    if t.kind != KindToken.Comment: result.add t.spelling(source)



suite "Claims":
  test "path, literal and name of library take backticks, and quoted path trades quotes":
    check BORROWS.found == [4, 5, 6, 10].mapIt(
      (it, bare("path", "cayleys.nim"))
    )  # lines 121, 122, 123 and 127 of `pga/algebra.nim`
    check BORROWS.fixed == BORROWS.replace("# Used in cayleys.nim.", "# Used in `cayleys.nim`.")
    check TO_BASIS.found == @[
      (1, bare("path", "\"cayleys.nim\"", "cayleys.nim")),
    ]  # line 230 of `pga/algebra.nim`
    check TO_BASIS.fixed == TO_BASIS.replace("\"cayleys.nim\"", "`cayleys.nim`")
    check CAYLEY.found == @[(3, bare("name", "seq"))]
    check CAYLEY.fixed == CAYLEY.replace("Avoid seq as", "Avoid `seq` as")
    check SUBTYPES.found == @[
      (4, bare("literal", "E1..E4")),
      (4, bare("literal", "E41..E12")),
    ]  # line 37 of `pga/multivectors.nim`
    check SUBTYPES.fixed == SUBTYPES.replace(
      "(e.g. E1..E4 for grade 1, E41..E12 for", "(e.g. `E1..E4` for grade 1, `E41..E12` for"
    )
    check INDEX.found == @[(3, bare("name", "int"))]
    check INDEX.fixed == INDEX.replace("instead of int,", "instead of `int`,")  # range is word
    check EQUATIONS.found == @[
      (2, bare("literal", "1'e1")),
      (5, bare("literal", "1'e1 ∧ 1'e2 ∧ ... ∧ 1'en")),
    ]  # lines 167 and 170 of `tests/suites.nim`: literals operators part take one pair
    check EQUATIONS.fixed ==
      "  test \"Equation 2.13\":\n" &
      "    var 𝐦 = ELEMENTS[Basis.scalar.succ]  # `1'e1`\n" &
      "    for b in Basis:\n" &
      "      if b.grade == Grade(1) and b != Basis.scalar.succ:\n" &
      "        𝐦 = 𝐦 ∧ ELEMENTS[b]  # `1'e1 ∧ 1'e2 ∧ ... ∧ 1'en`\n"


  test "lowercase line deeper than line above wraps its sentence, and is no claim":
    check ORDERING.isSettled  # lines 163 and 165 of `pga/algebra.nim`, as ruling quotes them
    check "## Read file,\n##   then write it.\n".isSettled
    check "# Cost: one fetch,\n#         paid once.\n".isSettled  # two spaces past tag's sentence


  test "line with no closing mark before line of same depth takes no report":
    check OPERATORS.isSettled  # line 30 of `pga.nim`, before capitalised line 31
    check CARRIER.isSettled  # line 229 of `pga.nim`, which ends with comma
    check "## Read file\n## Write it.\n".isSettled


  test "citation of charter stands bare, and path with folder takes backticks":
    for kept in [
      "## Read once, as STYLE.md §5 asks.\n",
      "## Read once, as PROVENANCE.md, Fences, says.\n",
      "## Read once (`curator/audit/PROVENANCE.md`, Fixes).\n",
    ]:
      check kept.isSettled
    let folder = "## Read once, as curator/audit/PROVENANCE.md says.\n"
    check folder.found == @[
      (1, bare("path", "curator/audit/PROVENANCE.md")),
    ]
    check folder.fixed == "## Read once, as `curator/audit/PROVENANCE.md` says.\n"
    check "## Read cayleys.nim, then lexer.nim.\n".fixed ==
      "## Read `cayleys.nim`, then `lexer.nim`.\n"
    check "## Read draw/ once.\n".fixed == "## Read `draw/` once.\n"  # folder that slash closes
    check "## draw/ chain reads it.\n".fixed == "## `draw/` chain reads it.\n"  # no capital
    check "## Run under Node.js once.\n".isSettled  # product name


  test "generated doc stands in string, so rule reads none":
    check GENERATED.isSettled  # line 158 of `pga/multivectors.nim`, as ruling quotes it
    check "emitFunc(name = \"f\", docs = \"convert seq\")\n".isSettled


  test "claim opens with capital and closes with period, past tag and bullet":
    let doc = "proc f() =\n  ## convert basis to index\n  discard\n"
    check doc.found == @[
      (2, capital("convert")),
      (2, period("index")),
    ]
    check doc.fixed == "proc f() =\n  ## Convert basis to index.\n  discard\n"
    let bullets = "# Steps:\n#   - read file,\n#   - write file\n"
    check bullets.found == @[(3, period("file"))]
    check bullets.fixed == "# Steps:\n#   - read file,\n#   - write file.\n"
      # bullet may open in lowercase, as one that ends sentence of line above
    check "# Steps:\n#   - Read file.\n#   - Write file.\n".isSettled  # as VIII writes them
    check "## e.g. one.\n".fixed == "## E.g. one.\n"  # capitalised where it opens sentence
    check "proc f() =\n  ## Read basis\n  ##   Then index.\n  discard\n".isSettled  # wrap
    check "## Read basis.\n##   Then index\n## Write it.\n".fixed ==
      "## Read basis.\n##   Then index.\n## Write it.\n"  # claim ends before shallower line
    for kept in [
      "# TODO: avoid copy.\n",  # tag opens claim
      "## Order of bootstrapping:\n##   [Algebra, BasisDigits] -> Basis\n",  # colon, diagram
      "## Read (see above.)\n",  # mark inside bracket
      "## Read all…\n",
      "## Is it read?\n",
    ]:
      check kept.isSettled


  test "claim cut short stays for hand, as fix would hide cut":
    check "## Read file of\n".found == @[
      (1, cut("of")),
    ]
    check "## Read file,\n".found == @[
      (1, cut("file,")),
    ]
    check "## Read all, e.g.\n".found == @[
      (1, cut("e.g.")),
    ]
    check "## Read all, i.e.\n".found == @[
      (1, cut("i.e.")),
    ]
    let lowered = "## Read file.\n## then write it.\n"
    check lowered.found == @[
      (2, lowercase("then")),
    ]
    for cut in [
      "## Read file of\n", "## Read file,\n", "## Read all, e.g.\n", "## Read all, i.e.\n", lowered,
    ]:
      check cut.fixed == cut


  test "label carries neither capital nor period, and still takes backticks":
    for kept in [
      "let x = 1  # count of items\n",  # trailing comment
      "# count of items\nlet x = 1\n",  # own-line comment of one line in lowercase
      "# E1\n",  # one word
      "## | count | items |\n",  # table cell
      "# STYLE.md §5\n",  # citation
      "let values = [\n  1,\n    # Value alone\n]\n",  # label under code it labels
      "# `- -x` of #521; `--` one token\nlet x = - -y\n",  # label opening with name
    ]:
      check kept.isSettled
    check "let x = 1  # count of seq\n".fixed == "let x = 1  # count of `seq`\n"
    check "# Count of items\nlet x = 1\n".fixed == "# Count of items.\nlet x = 1\n"


  test "doc Nim reads not takes form of claim, trailing too, but text reading as code stays":
    # Ruling D1 b of #1020: `#` and two spaces mark doc Nim reads not.
    #   So such doc is no label and no commented code.
    #   Claim of such doc opens with capital and closes with period, as doc's does.
    #   Text after mark that reads as code (`isCode`) is commented code, as in `#` comment.
    #     So expectation of prose there moves with change of D1 b.
    #     Probe of chain at `05730d88` asked that change: it wrote `result = 1  #  result = 2` as
    #         `#  Result = 2.`.
    #   Domain:
    #     Doc trailing keyword line.
    #     Own-line doc of one line in lowercase.
    #     Doc text that reads as code, own-line and trailing, at top level and in body.
    #     Placeholder.
    let trailing = "const  #  sizes of walk\n  N* = 3\n"
    check trailing.found == @[
      (1, capital("sizes")),
      (1, period("walk")),
    ]
    check trailing.fixed == "const  #  Sizes of walk.\n  N* = 3\n"
    check "#  count of items\nconst B* = block:\n  2\n".fixed ==
      "#  Count of items.\nconst B* = block:\n  2\n"
    for kept in [
      "const  #  TODO: Document.\n  N* = 3\n",
      "#  Sizes.\nconst\n  N* = 3\n",
      "#  result = count\nconst B* = block:\n  2\n",  # text reads as code, so no prose
      "proc f*(): int =\n  ## Do.\n  result = 1  #  result = 2\n",
      "#  let x = 1\nlet y* = 2  ## Doc of y.\n",
      "proc f*(): int =\n  ## Do.\n  #  result = g(x)\n  result = 1\n",
    ]:
      checkpoint kept
      check kept.isSettled


  test "name is identifier file declares, in shape no English word takes":
    let declared = "let count_items = 1  ## Count of items.\n" &
      "# Read count_items once, as WebGL and RGB do, and sqrt, Basis and to stay words.\n"
    check declared.found == @[
      (2, bare("name", "count_items")),
    ]  # WebGL is undeclared, RGB is capitals alone, and one word is word
    check declared.fixed == declared.replace("Read count_items", "Read `count_items`")
    let dotted = "type Syntax = enum  ## Define syntax.\n  TypeScript  ## Define TypeScript.\n\n" &
      "# Read Syntax.TypeScript, as TypeScript alone names language.\n"
    check dotted.found == @[
      (4, bare("name", "Syntax.TypeScript")),
    ]  # enum member alone stays word
    for kept in [
      "# Read eₙ and grade(𝐦) once.\n",  # formal notation
      "let count_items = 1  ## Count of items.\n# Read `count_items` once.\n",  # in backticks
      "# Read \"Equation 2.13\" once.\n",  # quoted text
      "let count_items = 1  ## Count of items.\n\n# Columns:\n#   count_items   items read\n" &
        "#   size          widest size\n",  # aligned column
      "## Usage: record [rig] [verdicts]   writes file of each\n" &
        "##                                  recording named, or of all four\n",
          # deeper line continues aligned column
      "let count_items = 1  ## Count of items.\n## | count_items | items |\n",  # table row
      "let count_items = 1  ## Count of items.\n## count_items -> size\n",  # diagram
      "# RULE 3.  `\"Slots lie off side of`\n# `lead/follow.\"`  Six spots: default, and one\n" &
        "# slightly forward.\n",  # two spaces after sentence end inside quote
      "# Rule 7's measure stops here.\n",  # possessive, no typed literal
      "## Read both sides or\n##   neither (`a  + b`), as lexer does.\n",  # spaces in backticks
      "## Lists:\n##   `runs`: each run, as\n##     page draws it;\n##   `declared`: each face.\n",
        # item of definition list closes with `;` before its sibling
      "let md = 1  ## Count.\n# Read STYLE.md once.\n",  # citation, though file declares part
    ]:
      check kept.isSettled


  test "arrow inside backticks or between words of prose marks no diagram":
    check "## Read row (`|`), diagram (`->`), or code of\n##   three fences.\n".isSettled
      # line 15 of `outlines.nim` of `knoller`: wrap below quoted arrow
    check "let count_items = 1  ## Count of items.\n## Read count_items -> size.\n".fixed ==
      "let count_items = 1  ## Count of items.\n## Read `count_items` -> size.\n"


  test "two spaces after comma or semicolon space clauses, and align no column":
    check RIG.isSettled  # lines 9 to 18 of `simulation/rig.nim`, as found
    check "## Read a;  write b,  then close.\n".isSettled


  test "commented code and fenced code hold no prose":
    for kept in [
      "#func `<=`(a, b: Order): bool {.borrow.}\n",
      "# func <=(a, b: Order): bool {.borrow.}\n",  # space that tool leaves, operator named
      "# func `<=`(a, b: Order): bool {.borrow.}\n",
      "# proc toggle*(flag: var bool): bool\n",  # name that its `*` exports
      "#  let count_items = seq[int]\n#     y\n",
      "## Do.\n##   ```nim\n##   let x = seq[int]\n##   ```\n",
      COMMENTED,
      "# TODO: Fit.\n#   let x = seq[int]\n",  # line of code under prose
      SQRT_ANTI,  # command call under prose, as #1475 gives it
    ]:
      check kept.isSettled


  test "line that reads as code below claim that runs on continues it, and fix leaves it to hand":
    # Case as found (#1213): each wrap below read as code:
    #   Wrap opening with issue number.
    #   Wrap holding call.
    #   Wrap opening with keyword and ending in `:`.
    # So claim above ended there, cut short (#1213).
    for kept in [
      "# Name rule (critic of\n#   #1017). Domain: every rule.\n",
      "# Score near\n#   100 × ln(0.2 / 0.0045) / 2, by hand.\n",
      "# Row passed,\n#   and so two rows could name one claim. Domain:\n#   each cell.\n",
    ]:
      checkpoint kept
      check kept.isSettled
    let code = "# Old form\n#   let x = f(y)\n"  # code below prose that runs on, as hand slipped
    check code.found == @[
      (2, period("f(y)")),
    ]
    check code.fixed == code
    check "#   Read row\n# let x = f(y)\n".found == @[
      (1, period("row")),
    ]  # code line shallower than claim above ends it
    check "# Read row\n#\n#   f(x) = 1\n".found == @[
      (1, period("row")),
    ]  # blank line ends paragraph, so code below it continues nothing
    check "# Name  Value\n# f(x) = 1\n".found.len == 0  # aligned column holds no claim
    check "## Score near\n##   ln(x) by hand\n".fixed == "## Score near\n##   ln(x) by hand.\n"
      # doc holds no commented code, so its line reading as code takes its fix


  test "fix leaves rest of claim holding line that reads as code to hand, up to its sentence end":
    # Case as found (review of #1213): code of several lines below prose that runs on.
    #   Last line of code took period, as `#   echo y.`, since hold of fix reached first line alone.
    for code in [
      "# Disabled until fix lands\n#   let y = compute(x)\n#   echo y\n",
      "# Fallback kept\n#   if x > 0:\n#     echo x\n",  # deeper line continues claim too
    ]:
      checkpoint code
      check code.found.len == 1  # claim end, which hand closes
      check code.fixed == code
    check "# Score near\n#   ln(x), by hand.\n#   Read row\n".fixed ==
      "# Score near\n#   ln(x), by hand.\n#   Read row.\n"  # sentence after it takes its fix


  test "backtick span left open runs on to next line of its paragraph":
    check "## Hold cases in `curator/knoller/tests/\n##   test_names.nim`; read them.\n".isSettled
    check "## Read `a`.\n##   Name `x\n##\n## Read b.nim.\n".found == @[
      (2, period("`x")),
      (4, bare("path", "b.nim")),
    ]


  test "paragraph whose spans close reads same bare spans wherever it wraps":
    const paragraph = "Read `curator/knoller/tests/` and cayleys.nim, then ``a `b` c.nim`` and " &
      "d.nim, with `x y.nim` beside e.nim."
    let one = checkBackticks("a.nim", "## " & paragraph & "\n").mapIt(it.brief)
    check one == @[bare("path", "cayleys.nim"), bare("path", "d.nim"), bare("path", "e.nim")]
    for k, c in paragraph:
      if c != ' ': continue
      let wrapped = "## " & paragraph[0 ..< k] & "\n##   " & paragraph[k + 1 .. ^1] & "\n"
      checkpoint wrapped
      check checkBackticks("a.nim", wrapped).mapIt(it.brief) == one
    check "# Read `a.\n#   #b` reads cayleys.nim here.\n".found == @[
      (2, bare("path", "cayleys.nim")),
    ]  # `#` inside span that line above opened marks no nested comment


  test "backtick run that no line of its paragraph closes masks rest of its own line alone":
    # Case as found (review of #1213): `` `` `` reads empty; `` at line 229 of `reports.nim` opens
    #     run no line closes.
    #   So does `` `Verified by \`x.nim\`` `` at line 41 of `provenance.nim` of `curator/audit`.
    #   Both lines are at `6644fee7f`, and each run then hid each line after it.
    check "## Keep ``a and\n##   b.nim then\n##   c.nim now.\n".found == @[
      (2, bare("path", "b.nim")),
      (3, bare("path", "c.nim")),
    ]
    check "## Skip '`' char of literal.\n##   Read b.nim then.\n".found == @[
      (2, bare("path", "b.nim")),
    ]


  test "run of backticks closes at next run of its length, as CommonMark reads it":
    check "## Keep ``# Used in `x.nim` and y.nim`` as is.\n".isSettled
    check "## Keep ``a`` and b.nim.\n".found == @[
      (1, bare("path", "b.nim")),
    ]


  test "lone double quote opens no span, so path after it takes backticks":
    # Case of #1310: lone `"` of `5"` hid rest of its line from comment form.
    check "## Cell of 5\" width reads b.nim.\n".found == @[(1, bare("path", "b.nim"))]
    check "## Cell of 5\" width reads b.nim.\n".fixed == "## Cell of 5\" width reads `b.nim`.\n"


  test "backtick span reads before double quotes, so path outside both takes backticks":
    # Case of reviewers of #1402: `5"` paired with quote inside span, which hid `b.nim`.
    #   Second review: pair holding span read as none, so its closing quote hid `x.nim`.
    let text = "## Cell of 5\" width reads `x\"y` and b.nim here.\n"
    check text.found == @[(1, bare("path", "b.nim"))]
    check text.fixed == "## Cell of 5\" width reads `x\"y` and `b.nim` here.\n"
    let pair = "## Cell reads \"a `b` c\" and x.nim \"d\" here.\n"
    check pair.found == @[(1, bare("path", "x.nim"))]
    check pair.fixed == "## Cell reads \"a `b` c\" and `x.nim` \"d\" here.\n"


  test "comment in its own language reads names alone":
    let own = "## convert seq once\n"
    check checkBackticks("a.nim", own).mapIt((it.line, it.brief)) == @[
      (1, bare("name", "seq")),
    ]
    check fixBackticks("a.nim", own).source == "## convert `seq` once\n"
    let formatted = checkFormatting("a.nim", own, Dialect.Module).filterIt(
      it.rule == Rule.FormComment
    )
    check formatted.len == 3  # capital, name and period, as comments drop articles
    check checkFormatting(
      "a.nim", own, Dialect.Module, should_drop_articles = false
    ).filterIt(it.rule == Rule.FormComment).len == 1


  test "fix that would widen line past `LINE_MAX` stays for hand, report and all":
    let wide = "# Read " & "w".repeat(84) & " as seq.\n"  # 99 runes
    check wide.found == @[(1, bare("name", "seq"))]
    check wide.fixed == wide
    let full = "# Read " & "w".repeat(93) & "\n"  # 100 runes
    check full.found.len == 1
    check full.fixed == full
    let capital = "## read " & "w".repeat(92) & "\n"  # 100 runes
    check capital.found.len == 2
    check capital.fixed == "## Read " & "w".repeat(92) & "\n"  # capital widens nothing


  test "fix writes comments alone, settles, and keeps each line":
    for source in LIBRARY:
      let once = source.fixed
      check once.spellingsCode == source.spellingsCode
      check once.fixed == once
      check once.count('\n') == source.count('\n')
    check fixClaims("a.nim", BORROWS).fixed.mapIt(it.line) == @[4, 5, 6, 10]

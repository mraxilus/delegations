## Replicate V.2 on order of words where words decide it alone.
##   Property leads its one-letter value, `anti` follows word it qualifies, and axis value goes
##       last.
##   Rename writes that order in case of name's kind.
##   Rename joins case rename of same declaration into one new name.
##   Case held (rule 8 of #443): `m_norm_bulk`, `m_order`, `𝐦_grade`, `antibasis` and `left_name`.
##     Lines are of PGA library at `3d9696e`:
##       371 of `pga/operators.nim`.
##       499 and 617 of `pga/cayleys.nim`.
##       392 of `tests/suites.nim`.
##       45 of `pga/emitters.nim`.
##     `test_regressions.nim` and `test_command.nim` hold renames through semantic pass.

{.experimental: "strictFuncs".}

import std/[sequtils, unittest]
import ../../src/knoller/[cuts, names, reports, rules]


const  #  Quote wrappers of PGA library, words of its names, and text of each finding.
  WRAPPERS =
    "type\n" &
    "  Chiral*[T] = object\n" &
    "    left*, right*: T\n" &
    "  Formal*[T] = object\n" &
    "    when IS_CONFORMAL:\n" &
    "      flat*, round*: T\n" &
    "    else:\n" &
    "      round*: T\n" &
    "  Partial*[T] = object\n" &
    "    bulk*, weight*: T\n" &
    "  Spatial*[T] = object\n" &
    "    base*, anti*: T\n"
    ## Quote wrappers of `pga/cayleys.nim` at `3d9696e`, lines 33 to 44 (V.7).
  HELP = "; help: rename it to put its words in the order of the cut"  ## Give help of each cut.
  AXES = ["left", "right", "flat", "round", "bulk", "weight", "base", "anti"]
    ## List axis values `WRAPPERS` declares.
  WORDS = ["basis", "scalar", "name"]  ## List words names of package take alone.
  ANTI = "name puts `anti` after word it qualifies, as `scalarAnti`"
    ## Spell sentence of finding of `anti` glued first.


func stated(name: string; axes: openArray[string] = AXES; words: openArray[string] = WORDS):
    string =
  ## Read message cut check gives local `name` of one routine; empty where it passes.
  let found = checkCuts("a.nim", "proc p() =\n  let " & name & " = 1\n", axes, words)
  if found.len == 0: "" else: found[0].brief


func renamed(source: string; axes = AXES; words = WORDS): seq[(string, string, string)] =
  ## Read name, new name and refusal of each rename cut asks in source.
  renamesCut(source, axes, words, []).mapIt((it.name, it.renamed, it.refusal))



suite "Article V.2":
  test "axis value is field of wrapper package declares, and word is word of its names":
    check axesDeclared(WRAPPERS) == @AXES
    for none in [
      "type Pair*[T] = object\n  first, second: T\n",  # adjective closes with no `-al`
      "type Ringal*[T] = object\n  counts: array[4, T]\n  seconds: int\n",  # field of other type
      "type Dual*[A, B] = object\n  left: A\n  right: B\n",  # two placeholders
      "type Mutual*[T] = object\n  only: T\n",  # one field
      "type Chiral* = object\n  left, right: int\n",  # no placeholder
    ]:
      check axesDeclared(none).len == 0
    let declaring = "type BasisSigned = object\n  basis: Basis\nfunc scalarAnti() = discard\n"
    check declaring.wordsDeclared == @["basis", "signed", "scalar", "anti"]


  test "property after its one-letter value, `anti` glued first and axis value first report":
    for (name, message, ordered) in [
      ("m_norm_bulk", "property leads name, value it belongs to last; got `m_norm_bulk`",
        "norm_bulk_m"),
      ("m_order", "property leads name, value it belongs to last; got `m_order`", "order_m"),
      ("𝐦_grade", "property leads name, value it belongs to last; got `𝐦_grade`", "grade_𝐦"),
      ("c_parity", "property leads name, value it belongs to last; got `c_parity`", "parity_c"),
      ("p_centroid", "property leads name, value it belongs to last; got `p_centroid`",
        "centroid_p"),
      ("antibasis", ANTI & "; got `antibasis`", "basis_anti"),
      ("antiscalar", ANTI & "; got `antiscalar`", "scalar_anti"),
      ("left_name", "name opens with head, axis value `left` last; got `left_name`", "name_left"),
      ("weight_norm", "name opens with head, axis value `weight` last; got `weight_norm`",
        "norm_weight"),
    ]:
      check name.stated == message & "; expect `" & ordered & "`" & HELP  # name in order of cut
    let
      signature = "func emitTerm*(\n  left_name: string,\n): int = 1\n"
      found = checkCuts("a.nim", signature, AXES, WORDS)
    check found.mapIt((it.line, it.rule)) == @[(1, Rule.CutName)]  # line of signature


  test "order of reading, type word, axis values alone and word of no name pass":
    for passing in [
      "a_flags", "b_flags", "b_flags_remaining",  # value names its flags (V.2)
      "parity_a", "norm_bulk_m", "grade_𝐦", "basis_anti", "name_left",  # head first already
      "c_complement", "c_dual", "product_complement",  # meaning decides: reading holds it
      "FLOAT_WIDTH", "STRING_LONG",  # type word first is no shape (#443)
      "bulkFlat", "weight_round",  # axis values alone: first names thing
      "antique", "antic",  # glued word names no word of package
      "m_flags", "mx_grade",  # value of one letter before no property, or value of two letters
    ]:
      check passing.stated == ""
    check "left_name".stated(axes = []) == ""  # wrapper of library is no axis value
    check "antibasis".stated(words = []) == ""


  test "word glued after `anti` holds three letters or more, so shorter one reads as no shape":
    # Case of review of record: `antic` passes by its word alone, so floor held no case.
    check "antiabc".stated(words = ["abc"]) ==
      ANTI & "; got `antiabc`; expect `abc_anti`" & HELP
    check "antiab".stated(words = ["ab"]) == ""


  test "rename writes order of cut in case of name's kind, abbreviation spelled out":
    check renamed("proc p() =\n  let\n    m_norm_bulk = 1\n    𝐦_grade = 2\n    antibasis = 3\n") ==
      @[("m_norm_bulk", "norm_bulk_m", ""), ("𝐦_grade", "grade_𝐦", ""),
        ("antibasis", "basis_anti", "")]
    check renamed("func emitTerm*(left_name: string, right_basis: Basis): int = 1\n") ==
      @[("left_name", "name_left", ""), ("right_basis", "basis_right", "")]
    check renamed("proc leftRotate*() = discard\n") == @[("leftRotate", "rotateLeft", "")]
    check renamed("type LeftName* = int\n") == @[("LeftName", "NameLeft", "")]
    check renamed("const M_NORM* = 1\n") == @[("M_NORM", "NORM_M", "")]
    check renamed("proc p() =\n  let leftCtx = 1\n") == @[("leftCtx", "context_left", "")]
    let rename = renamesCut("proc p() =\n  let m_order = 1\n", AXES, WORDS, [])[0]
    check (rename.line, rename.column, rename.rule, rename.is_local) == (2, 6, Rule.CutName, true)


  test "rename foreign code, define, `$` or second declaration reads stays for hand":
    let refused = [
      ("const M_ORDER* {.intdefine: \"pga.order\".} = 1\n",
       "`intdefine` gives `M_ORDER`, which caller passes"),  # fix renames no define (#443)
      ("var LEFT_NAME* {.importc: \"left\".}: cint\n", "foreign code reads name through `importc`"),
      ("type Side = enum\n  LeftName, RightName\n", "`$` of member reads its name"),
      ("proc p() =\n  let (m_grade, m_grade) = (1, 2)\n", "line declares `m_grade` twice"),
    ]
    for (source, refusal) in refused:
      check renamed(source).allIt(it[2] == refusal)
      check renamed(source).len > 0
    check renamed("type Side = enum\n  LeftName = \"left\"\n").mapIt(it[2]) == @[""]  # own string


  test "cut rename refused for its new name itself clashes, and one refused for its site does not":
    # Case of critic of fixes of #1137 (#1138):
    #   New name reading as acronym was refused, yet its finding expected it.
    # Domain: refusal of new name itself, beside refusal of declaration.
    const source = "proc left_a_b_c*() = discard\nvar LEFT_NAME* {.importc: \"left\".}: cint\n"
    check renamesCut(source, AXES, WORDS, []).mapIt(
      (it.renamed, it.refusal.len > 0, it.is_clash),
    ) == @[("aBCLeft", true, true), ("NAME_LEFT", true, false)]


  test "case rename refused for its new name itself joins no cut, so it keeps name it refuses":
    # Case of reviewer of fix of #1138:
    #   Cut `xYLeft` joined case rename refused for `leftXY`, so case finding still expected
    #       `leftXY`.
    # Domain: case rename refused for its new name, for its site, and not refused.
    #   Each stands beside cut not refused.
    const source = "proc left_x_y*() = discard\nproc 𝐦_grade*() = discard\n" &
      "proc left_name*() = discard\n"
    check renamesCase(source, []).composed(renamesCut(source, AXES, WORDS, [])).mapIt(
      (it.name, it.renamed, it.refusal.len > 0, it.is_clash),
    ) == @[
      ("left_x_y", "leftXY", true, true),  # cut joins no name fix refuses itself
      ("𝐦_grade", "grade𝐦", true, false),  # site refused: one name still settles both
      ("left_name", "nameLeft", false, false),
    ]


  test "case rename and cut rename of one declaration join into one rename, of case's rule":
    let
      source = "proc p() =\n  let leftName = 1\n  let left_ctx = 2\n  let m_grade = 3\n"
      joined = renamesCase(source, []).composed(renamesCut(source, AXES, WORDS, []))
    check joined.mapIt((it.name, it.renamed, it.rule)) == @[
      ("leftName", "name_left", Rule.CaseName),  # case and cut: one new name
      ("left_ctx", "context_left", Rule.CutName),  # cut spells abbreviation out too
      ("m_grade", "grade_m", Rule.CutName),
    ]
    let defined = "const mOrder* {.intdefine.} = 1\n"
    check renamesCase(defined, []).composed(renamesCut(defined, AXES, WORDS, [])).mapIt(
      (it.renamed, it.rule, it.refusal.len > 0),
    ) == @[("M_ORDER", Rule.CaseName, false), ("ORDER_M", Rule.CutName, true)]  # refusal warns
    check renamesCut("proc leftName*() {.exportc.} = discard\n", AXES, WORDS, []).len == 0
      # foreign routine declares no name of ours

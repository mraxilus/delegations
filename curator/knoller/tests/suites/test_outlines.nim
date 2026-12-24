## Hold that each comment is hanging outline (Article VI.2), and doc holds one summary line
##     (VI.1).
##   Nuance stands two spaces past where text of its parent starts, as Architect ruled on #1020.
##     Text of parent includes its leading tag, such as `TODO:`.
##   Continuation of sentence stands four spaces past start of its first line's text (VI.2,
##       D1 of #1235).
##     So summary may wrap so too.
##   Fix moves each line at wrong step with lines below it, and nothing second time.

{.experimental: "strictFuncs".}

import std/[algorithm, math, sequtils, strutils, unittest]
import ../../src/knoller/[outlines, reports, tokens]
import ./sources


const  #  Quote docs of PGA library, and help of each finding on outline.
  HELP_SECOND = "; help: indent the next claim two spaces deeper than the summary line"
    ## Give help of second summary line.
  HELP_GENERATED = "; help: end the summary line of `docs` with `.`, or wrap it four spaces " &
    "deeper inside one `\"\"\"` string"
    ## Give help of summary of generated doc.
  PRIMITIVES =
    "## Define fundamental geometric types of PGA.\n\n" &
    "# TODO: Represent multivector primitives using more compact data types.\n" &
    "#   E.g. Point, Line, Plane, Volume, Motor, Flector.\n" &
    "#   At cost of additional meta-programming, this affords:\n" &
    "#     - More optimization with SoA (how much more over SIMD of multivectors?),\n" &
    "#     - Simpler reasoning about objects resulting from operations.\n" &
    "#     - IDE support for recognizing resulting objects from operations.\n" &
    "#   Perhaps base library should only contain full multivector operations for simplicity?\n" &
    "#     I.e. to serve more as learning reference, optimising where necessary.\n" &
    "# TODO: Implement SIMD cayley table based macros for operating on arrays of Multivectors.\n"
    ## Quote lines 1 to 11 of `pga/multivectors.nim` of PGA library at `3d9696e`.
  UNARY =
    "## TODO: Document.\n\n# TODO: Implement in-place options for unary operators.\n" &
    "#         Maybe best to use template for defining both at once?\n"
    ## Quote lines 1 to 4 of `pga/operators.nim` at `3d9696e`, nuance two spaces past `Implement`.
  NESTED = "# TODO: Fit.\n#       Child.\n#         Grandchild.\n"
    ## Place child at column of `Fit.`, six spaces past where text of parent starts.
    ##   Place grandchild two spaces past child.
  GEONORM =
    "func `|`*(m: Multivector): MultivectorScalars {.inline.} =\n" &
    "  ## Get geometric norm of multivector as distance from origin.\n" &
    "  ##   I.e. for all objects in RGA, ‖𝐦‖ = ‖𝐦‖∙ + ‖𝐦‖∘,\n" &
    "  ##     or for equivalent flat objects in CGA, ‖𝐦‖ = ‖𝐦‖■ + ‖𝐦‖□.\n" &
    "  when IS_RIGID:\n    result[Basis.scalar] = (|∙m)[Basis.scalar]\n  else:\n" &
    "    # TODO: Does conformal even have base geometric norm?\n" &
    "    #   From reading it should be, for objects which are:\n" &
    "    #     Flat - Geonorm is ratio between flat bulk and weight norms.\n" &
    "    #       I.e. distance form flat object to origin.\n" &
    "    #     Round - Geonorm is ration between round bulk and weight norms.\n" &
    "    #       I.e. distance from object to carrier geometry.\n" &
    "    result[Basis.scalar] = (|■m)[Basis.scalar]\n"
    ## Quote lines 345 to 360 of `pga/operators.nim` at `3d9696e`, rigid branch cut to one line.
  GRADE =
    "func gradeAnti*(b: Basis): GradeAnti {.inline, noinit.} =\n" &
    "  ## Count number of vector basis elements absent in factorization of basis.\n" &
    "  ##  I.e. number of empty dimensions unoccupied by basis.\n" &
    "  GradeAnti(Grade.high - b.grade)\n"
    ## Quote lines 352 to 355 of `pga/algebra.nim` at `3d9696e`: nuance one space short.
  HEADER =
    "## Projective Geometric Algebra library and reference supporting rigid and conformal " &
    "metrics.\n##\n## Up to 9D PGAs supported, however recommendation is <= 6D.\n##\n" &
    "## Order of compile-time type bootstrapping:\n" &
    "##   [Algebra, BasisDigits, BasisFlags] -> Basis\n##   Basis -> BasisSigned\n" &
    "##         -> Multivector\n##   BasisSigned -> [Cayley1D, Cayley2D]\n##\n" &
    "## All operators are derived from (anti)metric and exterior product definitions.\n" &
    "## Cayley tables are defined for each major operator.\n##\n" &
    "## Extraction operators († = conformal only):\n" &
    "##   |-----|-------------------|-------------|\n" &
    "##   |Oper.| Name              | Lengyel     |\n"
    ## Quote lines 1 to 12 and 35 to 37 of `pga.nim` at `3d9696e`: paragraphs, diagram and table.
  NORM =
    "when IS_CONFORMAL:\n  defineOperator(\n    symbols = \"|∘²\",\n" &
    "    docs = \"\"\"Get round weight squared norm of multivector,\n" &
    "    as squared size of round weight components.\"\"\",\n" &
    "    cayley = CAYLEYS_NORM_SQUARED.weight.round,\n    as_unary = true,\n  )\n"
    ## Quote lines 220 to 226 of `pga/operators.nim` at `3d9696e`, under `when` that holds them:
    ##     summary wraps four spaces deeper in its string, as continuation stands (D1 of #1235).
  CHAIN =
    "when IS_CONFORMAL:\n  defineOperator(\n    symbols = \"|∘²\",\n" &
    "    docs = \"Get round weight squared norm of multivector, \" &\n" &
    "        \"as squared size of round weight components.\",\n" &
    "    cayley = CAYLEYS_NORM_SQUARED.weight.round,\n    as_unary = true,\n  )\n"
    ## Quote lines 224 to 230 of `pga/operators.nim` at `7ef9f4db`, under `when` that holds them:
    ##     check joins literals of chain, as Nim builds value, so summary ends in period.
  CHAIN_OPEN = "defineOperator(\n  docs = \"Get x, \" &\n    \"and y\",\n)\n"
    ## Quote chain of literals whose joined summary ends in no period.
  CHAIN_VALUED = "defineOperator(\n  docs = \"Get \" & name & \" once\",\n)\n"
    ## Quote chain that joins value, so check knows no summary.
  ESCAPED = "emitFunc(name = \"f\", docs = \"Get x,\\nand y.\")\n"
    ## Hold literal whose escape `\n` ends summary line before its period.
  DRAW =
      "## ni'o le vi datnyvei cu tcidu lo selci'a be fi `NIF` po'o sepi'o `nif_read.nim` ta'i lo " &
      "nu ro\n##     drata samtci cu tcidu\n##   .i le papri cu ralte lo selci'a be fi `NIF` " &
      "be'o poi lo tcidu be lo mivyselci'a cu dunda ke'a\n##       ku'o gi'e pixra le selci'a\n" &
      "##   .i se ki'u bo le pixra cu jarco lo selvau be le se ciska po'o\n"
    ## Quote lines 13 to 17 of `src/browser/draw.nim` of `ricysoho` at `cdb3759af`, in lojban.
  FORMS =
      "## facki lo tarmi be lo jbovla .e lo rafsi ta'i lo nu `CLL 4` ciska le tarmi sepi'o zoi " &
      "gy. C .gy.\n##     .e zoi gy. V .gy.\n##\n"
    ## Quote lines 1 to 3 of `src/ricysoho/forms.nim` of `ricysoho` at `bfd157dbc`, in lojban:
    ##     quote mark `.gy.` closes line above continuation.
  SUPPORT =
      "type\n  Kind = enum\n    Support\n" &
      "      ## Name antiwedge of operand with wedge of origin against its weight dual, i.e.\n" &
      "      ##   `m ∨ (𝐞ₙ ∧ m☆)`, counted from one folded table rather than as sum of steps.\n"
    ## Quote lines 56 to 58 of `src/pga_benchmark/bound.nim` of `pga_benchmark` at `4b400b6db`.
    ##   Lines stand under type that holds them.
    ##   They hold continuation two spaces past sentence that `i.e.` runs on.
  COMMENTS =
      "func linesComment*(source: string): seq[(int, string)] =\n" &
      "  ## Read text comments of Nim source hold on each line, as one-based line and text: " &
      "markers\n" &
      "  ##     stripped, comments of one line joined, whitespace runs collapsed, line of no " &
      "text left out.\n" &
      "  ##   Line comment drops its run of `#`; block comment drops `#[`, `##[` and each " &
      "nested\n" &
      "  ##   opener, and `]#` with run of `#` after it, as lexer pairs them (`tokens.nim`).\n"
    ## Quote lines 66 to 70 of `src/knoller/articles.nim` of knoller at `4686e2149`: line 70
    ##     continues its sentence at its step.
  SEPARATOR =
      "    # Build each layout from head, groups and tail as written; last group takes " &
      "separator only\n" &
      "    # where hand marked split, which then stays one group to line (X.3).\n"
    ## Quote lines 355 and 356 of `src/knoller/wrapping.nim` of knoller at `4686e2149`: line 356
    ##     continues its sentence at its step.
  IMAGE =
      "## Encode framebuffer readback as PNG file.\n##\n" &
      "## PNG is written out by hand rather than pulled in as image library.\n" &
      "##   Format below compression is four length-tagged chunks.\n" &
      "##   Deflate and CRC come from zlib, codec worth depending on, already present wherever\n" &
      "##   OpenGL is.\n"
    ## Quote lines 1 to 6 of `src/desktop/image.nim` of `pga_visualiser` at `85ff80641`.
    ##   Line 6 continues its sentence at its step, on proper noun.
  ALPHABET_LAW = "a \"`"  ## Give letter, space, double quote and backtick, which law reads.
  WIDTH_LAW = 6  ## Bound bytes of each text that law of quotes reads.
  COUNT_TEXTS_LAW = (ALPHABET_LAW.len^(WIDTH_LAW + 1) - 1) div (ALPHABET_LAW.len - 1)
    ## Count texts that law of quotes reads, i.e. 4⁰ + 4¹ + … + 4⁶ = 5461, as geometric series.


func nuance(spaces: int): string =
  ## Close short text of nuance off its step: spaces rule asks after marker, and help.
  "; expect `" & $spaces & "`; help: indent the nuance two spaces past where the text of its " &
    "parent starts"


func continuation(step, start, spaces: int): string =
  ## Read short text of continuation off its step at `#` marker.
  ##   Short text holds, with help:
  ##     Step continuation stands at.
  ##     Step where text of its sentence starts.
  ##     Step rule asks.
  "line that continues sentence indents four spaces past where its sentence's text starts; got `" &
      $step & "` spaces after `#`, sentence's text at `" & $start & "`; expect `" & $spaces &
      "`; help: indent the line four spaces past where the text of its sentence starts"


func capital(text: string, step: int, marker = "#"): string =
  ## Read short text of line opening with capital at step of sentence that runs on.
  ##   Short text holds text, step and marker of line, with help.
  "line that opens with capital at step of sentence that runs on continues it four spaces " &
      "deeper, or opens claim below end of that sentence; got `" & text & "` at `" & $step &
      "` spaces after `" & marker & "`; help: indent the line four spaces past where the text " &
      "of its sentence starts, or end that sentence on the line above"


func belowRunOn(text: string): string =
  ## Read short text of line at summary step below sentence that runs on, not summary's.
  ##   Short text holds text of line, with help.
  "line at summary step below sentence that runs on is second summary, two spaces deeper, or " &
      "continues that sentence, four spaces past its text; got `" & text & "`; help: indent the " &
      "line two spaces deeper than the summary line, or four spaces past where the text of the " &
      "sentence above starts"


func fixed(source: string, should_read_sentences = true): string =
  ## Move each nuance check reports, as `koch fix` does, in mode caller passes.
  fixOutlines("a.nim", source, should_read_sentences).source


func isSettled(source: string, should_read_sentences = true): bool =
  ## Decide whether source reports no outline and fixes to itself again, in mode caller passes.
  checkOutlines("a.nim", source, should_read_sentences).len == 0 and
      source.fixed(should_read_sentences) == source


func spellingsCode(source: string): seq[string] =
  ## Read spelling of each token of source but comments, in order.
  for t in source.tokens:
    if t.kind != KindToken.Comment: result.add t.spelling(source)


iterator texts(alphabet: string, width_max: int): string =
  ## Yield each text of up to `width_max` bytes over `alphabet`, shortest first.
  for width in 0..width_max:
    for n in 0 ..< alphabet.len^width:
      var (text, rest) = (newString(width), n)
      for k in 0..<width:
        text[k] = alphabet[rest mod alphabet.len]
        rest = rest div alphabet.len
      yield text



suite "Outlines":
  test "nuance stands two spaces past text of its parent, its tag included, and moves with it":
    check PRIMITIVES.isSettled  # lines 1 to 11 of `pga/multivectors.nim`, as library writes them
    check GEONORM.replace("  ##     or for", "  ##       or for").isSettled
      # lines 345 to 360 of `pga/operators.nim`, continuation on line 347 four spaces deep
    check checkOutlines("a.nim", UNARY).mapIt((it.line, it.rule, it.brief)) == @[
      (4, Rule.OutlineDoc, "nuance indents two spaces past where its parent's text starts; " &
        "got `9` spaces after `#`, parent's text at `1`" & nuance(3)),
    ]  # line 4 of `pga/operators.nim`, two spaces past `Implement`
    check UNARY.fixed == UNARY.replace("#         Maybe", "#   Maybe")
    check UNARY.fixed.isSettled  # second run writes nothing
    check checkOutlines("a.nim", NESTED).mapIt((it.line, it.brief)) == @[
      (2, "nuance indents two spaces past where its parent's text starts; got `7` spaces " &
        "after `#`, parent's text at `1`" & nuance(3)),
    ]  # grandchild stands two spaces past child as written
    check NESTED.fixed == "# TODO: Fit.\n#   Child.\n#     Grandchild.\n"  # grandchild moves too
    check fixOutlines("a.nim", NESTED).fixed.mapIt(it.line) == @[2]


  test "continuation of sentence stands four spaces past text of its first line, nuance two":
    # Ruling `D1 a` of #1235: continuation stands four spaces past where text of its first line
    #     starts.
    #   Nuance stands two.
    #   Knoller at `cdb3759af` read both at two.
    #   Case as found: line 347 of `pga/operators.nim` at `3d9696e` (`GEONORM`).
    #     It continues its sentence two spaces past where `I.e.` starts.
    #   Domain:
    #     Second line of one sentence, tag, `#` comment, doc and doc Nim reads not.
    #     Summary and generated summary.
    #     Line below sentence end, `:`, `…`, blank line and bullet.
    #     Line at step of sibling, parent below continuation, and wide move.
    let geonorm = GEONORM.replace("  ##     or for", "  ##       or for")
    check checkOutlines("a.nim", GEONORM).mapIt((it.line, it.brief)) == @[
      (4, continuation(5, 3, 7).replace("after `#`", "after `##`")),
    ]  # line 347 of `pga/operators.nim`
    check GEONORM.fixed == geonorm
    check geonorm.isSettled
    let plain = "# Fit one thing and\n#   other thing, and\n#   third.\n"
    check checkOutlines("a.nim", plain).mapIt((it.line, it.brief)) == @[
      (2, continuation(3, 1, 5)), (3, continuation(3, 1, 5)),
    ]  # second line of sentence continues it too
    check plain.fixed == "# Fit one thing and\n#     other thing, and\n#     third.\n"
    check plain.fixed.isSettled
    for (given, moved) in [
      ("# TODO: Fit one thing and\n#   other thing.\n",
        "# TODO: Fit one thing and\n#     other thing.\n"),  # four spaces past where `TODO:` starts
      ("# Cost: one fetch,\n#   paid once.\n", "# Cost: one fetch,\n#     paid once.\n"),
      ("# Fit in two steps:\n#   first this, then that.\n",
        "# Fit in two steps:\n#     first this, then that.\n"),  # lowercase continues after `:`
      ("# Fit.\n#   Nuance that runs\n#     on deeper.\n",
        "# Fit.\n#   Nuance that runs\n#       on deeper.\n"),  # nuance's own sentence
      ("# Fit one thing and\n#   other thing.\n#   Nuance of it.\n",
        "# Fit one thing and\n#     other thing.\n#   Nuance of it.\n"),  # nuance stays
      ("# Fit one thing and\n#   other thing.\n#     Nuance of it.\n",
        "# Fit one thing and\n#     other thing.\n#   Nuance of it.\n"),  # no line hangs under wrap
      ("proc f() =\n  ## Do one thing and\n  ##   other thing.\n  discard\n",
        "proc f() =\n  ## Do one thing and\n  ##     other thing.\n  discard\n"),  # summary wraps
      ("## Do.\n## Do other thing and\n##   more.\n",
        "## Do.\n##   Do other thing and\n##       more.\n"),  # second summary moves with its wrap
      ("#  Doc,\n#    of two lines.\nconst B* = 2\n",
        "#  Doc,\n#      of two lines.\nconst B* = 2\n"),  # doc Nim reads not
      ("# Fit.\n#   Nuance that runs\n#   on at its step.\n",
        "# Fit.\n#   Nuance that runs\n#       on at its step.\n"),  # step of sibling, as ruled
    ]:
      checkpoint given
      check given.fixed == moved
      check moved.isSettled
    for kept in [
      "# Fit one thing.\n#   Other claim.\n",  # nuance below sentence end
      "# Fit one thing and\n#     other thing.\n#   Nuance of it.\n",
      "# Fit one thing:\n#   First claim.\n#   `name` claims too.\n",  # claim may open after `:`
      "# Fit in two steps:\n#     `1e308`, then rest.\n",  # step of continuation tells it there
      "# TODO: Implement …\n#   Claim below it.\n",  # and after `…`
      "# Fit options\n#   - one,\n#   - two.\n",  # bullet opens claim
      "# Fit one thing and\n#\n#   Claim after blank line.\n",  # blank line ends run of sentence
      "defineOperator(\n  docs = \"\"\"Do one thing and\n    other thing.\"\"\",\n)\n",
    ]:
      checkpoint kept
      check kept.isSettled
    let generated = "defineOperator(\n  docs = \"\"\"Do one thing and\n  other thing.\"\"\",\n)\n"
    check checkOutlines("a.nim", generated).mapIt((it.line, it.rule)) == @[(2, Rule.SummaryDoc)]
    check generated.fixed == generated  # string holds doc, so hand writes it
    let wide = "# Fit and\n#   " & "w".repeat(95) & "\n"  # move to step 5 gives 101 characters
    check checkOutlines("a.nim", wide).mapIt(it.line) == @[2]
    check wide.fixed == wide


  test "continuation at step of first line of its sentence moves four spaces past it":
    # Ruling `D1 a` of #1235: continuation stands four spaces deeper than first line of its
    #     sentence.
    #   Continuation never stands at step of its sentence.
    #   Claim opens with capital (VI.10).
    #     So line in lowercase at step of line above, whose sentence runs on, continues it.
    #   Knoller at `e73827d72` read such line as sibling, and left it there.
    #   Case as found: line 70 of `articles.nim` of knoller (`COMMENTS`), and line 356 of
    #       `wrapping.nim` (`SEPARATOR`).
    #     Each is among 199 such lines of knoller that critic of #1235 counted.
    #   Domain:
    #     Doc and `#` comment, line below continuation, summary that runs on, and trailing doc.
    #     `:` and backtick.
    #     Capital, bullet and sentence end, which keep line at its step.
    #     Line shallower than first line of its sentence, which continues none.
    check checkOutlines("a.nim", COMMENTS).mapIt((it.line, it.brief)) == @[
      (5, continuation(3, 3, 7).replace("after `#`", "after `##`")),
    ]  # line 70 of `articles.nim`
    check COMMENTS.fixed == COMMENTS.replace("##   opener", "##       opener")
    check COMMENTS.fixed.isSettled
    check checkOutlines("a.nim", SEPARATOR).mapIt((it.line, it.brief)) == @[
      (2, continuation(1, 1, 5)),
    ]  # line 356 of `wrapping.nim`
    check SEPARATOR.fixed == SEPARATOR.replace("# where", "#     where")
    for (given, moved) in [
      ("# Fit one thing and\n#     other thing, and\n# third.\n",
        "# Fit one thing and\n#     other thing, and\n#     third.\n"),  # below continuation
      ("# Fit in two steps:\n# first this, then that.\n",
        "# Fit in two steps:\n#     first this, then that.\n"),  # lowercase after `:`
      ("# Fit one thing and\n# `other` thing.\n",
        "# Fit one thing and\n#     `other` thing.\n"),  # backtick opens no claim
      ("type O = object\n  count*: int  ## Count of items,\n                ## read once.\n",
        "type O = object\n  count*: int  ## Count of items,\n" &
        "                ##     read once.\n"),  # trailing doc, from its own marker
    ]:
      checkpoint given
      check given.fixed == moved
      check moved.isSettled
    for kept in [
      "# Fit one thing.\n# other thing.\n",  # sentence end opens claim; claim check cuts it
      "# Fit options:\n# - one,\n# - two.\n",  # bullet opens claim
      "# Fit in two steps:\n# `first`, then rest.\n",  # claim may open after `:`
      "# Fit.\n#   Nuance that runs\n# on at shallower step.\n",  # shallower than its sentence
    ]:
      checkpoint kept
      check kept.isSettled


  test "capital at step of first line of sentence that runs on stays for hand, and reports":
    # Ruling `D1 b` of #1280: such line continues its sentence, or opens claim.
    #   It continues its sentence as on proper noun.
    #   It opens claim as item of list after `;` does.
    #   Hand alone tells which.
    #   Case as found: line 6 of `image.nim` of `pga_visualiser` (`IMAGE`).
    #   Case as found: lines 9 and 11 of `sums_exact.nim` of `curator/audit`, items after `;`.
    #   Each is among 42 such lines outside `bangu` at `5954e25f3`.
    #   Domain cases that report:
    #     Paragraph of doc, nuance of doc and of `#` comment, and `#` comment.
    #     Line below continuation, item after `;` and capital outside ASCII.
    #   Domain cases that report none:
    #     `:`, `…`, sentence end, bullet, and line shallower than its sentence.
    #     Summary that runs on over two lines or three, which reports so already.
    #     Own language, where indent alone decides.
    check checkOutlines("a.nim", IMAGE).mapIt((it.line, it.rule, it.brief)) == @[
      (6, Rule.OutlineDoc, capital("OpenGL is.", 3, "##")),
    ]  # line 6 of `image.nim`
    check IMAGE.fixed == IMAGE  # hand alone tells continuation from claim
    check fixOutlines("a.nim", IMAGE).fixed.len == 0
    for (given, text, step) in [
      ("# Fit one thing for\n# Nim users.\n", "Nim users.", 1),  # `#` comment
      ("# Fit.\n#   Nuance for\n#   Nim users.\n", "Nim users.", 3),  # nuance
      ("# Fit and\n#     other for\n# Nim users.\n", "Nim users.", 1),  # below continuation
      ("# Fit:\n#   Finite rounds;\n#   NaN stays.\n", "NaN stays.", 3),  # item after `;`
      ("# Fit one thing for\n# Émile users.\n", "Émile users.", 1),  # capital outside ASCII
    ]:
      checkpoint given
      check checkOutlines("a.nim", given).mapIt((it.line, it.rule, it.brief)) == @[
        (given.count('\n'), Rule.OutlineDoc, capital(text, step)),
      ]
      check given.fixed == given
    let
      paragraph = "## Do.\n##\n## Paragraph for\n## Nim users.\n"
      nuance = "proc f() =\n  ## Do.\n  ##   Nuance for\n  ##   Nim users.\n  discard\n"
    check checkOutlines("a.nim", paragraph).mapIt((it.line, it.brief)) == @[
      (4, capital("Nim users.", 1, "##")),
    ]  # summary step, past first paragraph
    check checkOutlines("a.nim", nuance).mapIt((it.line, it.brief)) == @[
      (4, capital("Nim users.", 3, "##")),
    ]  # first paragraph, past summary step
    for kept in [
      "# Fit in two steps:\n# First this, then that.\n",  # claim may open after `:`
      "# Fit in two steps…\n# First this, then that.\n",  # and after `…`
      "# Fit one thing.\n# Other thing.\n",  # sentence end
      "# Fit one thing for\n# - Nim users.\n",  # bullet opens claim
      "# Fit.\n#   Nuance that runs\n# Other claim.\n",  # shallower than its sentence
    ]:
      checkpoint kept
      check kept.isSettled
    check "# Fit one thing for\n# Nim users.\n".isSettled(should_read_sentences = false)
    for runs in [
      "proc f() =\n  ## Do one thing for\n  ## Nim users.\n  discard\n",
      "proc f() =\n  ## Do one thing for\n  ## Nim and\n  ## Go users.\n  discard\n",
    ]:
      checkpoint runs
      check checkOutlines("a.nim", runs).mapIt(it.rule) == @[Rule.SummaryDoc]  # one report


  test "where comments keep their own language, indent alone tells continuation from nuance":
    # Ruling `D3 a` of #1235: there line four spaces past text of its parent continues sentence.
    #   Line two spaces past is nuance.
    #   Knoller reads no grammar of lojban, and caller says which comments keep their language
    #       (`should_read_sentences`).
    #   Case as found: lines 1 and 2 of `forms.nim` of `ricysoho` (`FORMS`).
    #     Knoller at `fda46274b` read their quote mark `gy.` as end of sentence.
    #     So fix moved continuation to two.
    #   Domain:
    #     `gy.` and `.i` above continuation, and line at other step.
    #     Line in lowercase at step of its sentence, and second line at step of summary.
    #     Generated summary, and same text where sentences are read.
    check FORMS.isSettled(should_read_sentences = false)  # line 2 of `forms.nim`
    check DRAW.isSettled(should_read_sentences = false)  # lines 13 to 17 of `draw.nim`
    check FORMS.fixed == FORMS.replace("##     .e", "##   .e")  # `gy.` reads as end in English
    let moved = DRAW.replace("##   .i", "##     .i").replace("##       ku'o", "##     ku'o")
    check DRAW.fixed == moved  # `.i` opens no claim in English, so each line below continues
    let deep = "## la .alis. cu klama\n##       .i la .bob. cu klama\n"
    check checkOutlines("a.nim", deep, should_read_sentences = false).mapIt((it.line, it.brief)) ==
      @[
        (2, "nuance indents two spaces past where its parent's text starts; got `7` spaces after " &
          "`##`, parent's text at `1`; expect `3`; help: indent the nuance two spaces past " &
          "where the text of its parent starts"),
      ]  # step neither two nor four
    check deep.fixed(should_read_sentences = false) == deep.replace("##       .i", "##   .i")
    let
      second = "## la .alis. cu klama\n## la .bob. cu klama\n"
      generated = "emitFunc(name = \"f\", docs = \"la .alis. cu klama\")\n"
    check checkOutlines("a.nim", second, should_read_sentences = false).mapIt((it.line, it.rule)) ==
      @[(2, Rule.SummaryDoc)]  # one summary line binds in any language (VI.1)
    check second.fixed(should_read_sentences = false) == second  # indent alone leaves it for hand
    check generated.isSettled(should_read_sentences = false)  # no period read in generated summary
    check not second.isSettled and not generated.isSettled  # English reads both


  test "`i.e.` and `e.g.` close no sentence, and period inside closing quote or bracket does":
    # Case as found: outline read sentence that runs on past `i.e.` as closed.
    #   So line below it read as nuance, and fix moved continuation four spaces deep back to two.
    #   `claims.nim` read both ends right, as critic of #1235 found.
    #   Lines 57 and 58 of `bound.nim` of `pga_benchmark` hold such continuation two spaces deep
    #       (`SUPPORT`).
    #   Domain:
    #     `i.e.` and `e.g.` before continuation at four and at two.
    #     Period inside closing quote and bracket before nuance.
    #     End of summary of generated doc.
    check checkOutlines("a.nim", SUPPORT).mapIt((it.line, it.brief)) == @[
      (5, continuation(3, 1, 5).replace("after `#`", "after `##`")),
    ]  # line 58 of `bound.nim`
    check SUPPORT.fixed == SUPPORT.replace("##   `m", "##     `m")
    check SUPPORT.fixed.isSettled
    for kept in [
      "## Do.\n##   Read file that flag names, i.e.\n##       `nim.cfg` or `config.nims`, once.\n",
      "## Do.\n##   Name each folder, e.g.\n##       `src/` and `tests/`.\n",
      "## Do.\n##   Quote Architect: \"it looks jagged.\"\n##     Nuance of it.\n",
      "## Do.\n##   Read lexer once (see `lexer.nim`.)\n##     Nuance of it.\n",
      "emitFunc(name = \"f\", docs = \"Get \\\"x.\\\"\")\n",  # period inside quote ends summary
    ]:
      checkpoint kept
      check kept.isSettled
    let generated = "emitFunc(name = \"f\", docs = \"Get x, i.e.\")\n"
    check checkOutlines("a.nim", generated).mapIt(it.rule) == @[Rule.SummaryDoc]  # runs on


  test "tag is text of its line, so lines below stand past tag, nuance two and continuation four":
    for kept in [
      "# Cost: one fetch,\n#     paid once.\n",
      "# Rejected: nimpretty,\n#     which sets one space.\n",
      "## Note: returns range.\n##   Since int checks.\n",
      "# TODO: Note: split,\n#     since it grows.\n",  # each leading tag
      "# E.g. point, line,\n#     plane.\n",  # no colon
      "# Order of bootstrapping: types,\n#     then tables.\n",  # word before colon
      "# TODO:mixed\n#     wrap.\n",
    ]:
      check kept.isSettled
    check "# Cost: one fetch,\n#         paid once.\n".fixed ==
        "# Cost: one fetch,\n#     paid once.\n"  # four spaces past where `Cost:` starts
    check "## Cost: reads twice.\n## Second claim.\n".fixed ==
      "## Cost: reads twice.\n##   Second claim.\n"  # second summary, past where `Cost:` starts


  test "nuance off its step moves there, in doc and comment, at any column":
    check checkOutlines("a.nim", GRADE).mapIt(it.brief) == @[
      "nuance indents two spaces past where its parent's text starts; got `2` spaces after " &
        "`##`, parent's text at `1`" & nuance(3),
    ]  # line 354 of `pga/algebra.nim`
    check GRADE.fixed == GRADE.replace("##  I.e.", "##   I.e.")
    let trailing = "type O = object\n  count*: int  ## Count of items,\n" &
      "                ##       read once.\n"
    check trailing.fixed == "type O = object\n  count*: int  ## Count of items,\n" &
        "                ##     read once.\n"  # column of marker stays, as lexer joins doc
    check trailing.fixed.isSettled


  test "doc holds one summary line: second moves under it, and summary that runs on wraps":
    let second = "proc f() =\n  ## Do one thing.\n  ## Do other thing.\n  ##   In parts.\n" &
      "  discard\n"
    check checkOutlines("a.nim", second).mapIt((it.line, it.rule, it.brief)) == @[
      (3, Rule.SummaryDoc, "doc holds one summary line, so next claim indents two spaces; " &
        "got `Do other thing.`" & HELP_SECOND),
    ]
    check second.fixed == "proc f() =\n  ## Do one thing.\n  ##   Do other thing.\n" &
      "  ##     In parts.\n  discard\n"  # lines below it move with it
    let runs = "proc f() =\n  ## Do one thing for\n  ## Nim users.\n  discard\n"
    check checkOutlines("a.nim", runs).mapIt((it.line, it.rule, it.brief)) == @[
      (2, Rule.SummaryDoc, "summary line of doc ends its sentence, or wraps four spaces " &
        "deeper; got `Do one thing for`; help: end the sentence of the summary line, or wrap " &
        "it four spaces deeper"),
    ]
    check runs.fixed == runs  # capital opens claim, so hand alone knows where summary ends
    let wraps = "proc f() =\n  ## Do one thing and\n  ## other thing.\n  discard\n"
    check checkOutlines("a.nim", wraps).mapIt((it.line, it.rule)) == @[
      (3, Rule.OutlineDoc), (2, Rule.SummaryDoc),
    ]  # continuation at step of summary, as ruled on #1235, and summary that runs on
    check wraps.fixed == "proc f() =\n  ## Do one thing and\n  ##     other thing.\n  discard\n"
    let mixed = "proc f() =\n  ## Do one thing and\n  ## other thing for\n  ## Nim.\n  discard\n"
    check fixOutlines("a.nim", mixed).fixed.mapIt((it.line, it.rule)) == @[
      (3, Rule.OutlineDoc),
    ]  # summary still runs on at its step once fixed, so it stays for hand
    for kept in [
      "proc f() =\n  ## Do one thing and\n  ##     other thing.\n  discard\n",  # wrap ruling lets
      "## Do.\n##\n## Paragraph one.\n## Paragraph two.\n",  # paragraphs after blank line
      "# Do one thing.\n# Do other thing.\n",  # comment holds no summary
    ]:
      check kept.isSettled


  test "second summary moves with each line that wraps its sentence, and nuance below it too":
    # Case as found (#1221): doc at line 620 of `tests/test_rigid.nim` of `dance_ontology` at
    #     `664bb39ab`.
    #   Wrap of second summary of doc stayed at summary step.
    #   So summary read as run on, and comment form cut sentence of second summary.
    let wrapped = "proc f() =\n  ## Pin chest.\n  ## Hold within step.  Chest is dynamic and\n" &
      "  ## mirrors at rest and\n  ## at full swing.\n  ##   In parts.\n  discard\n"
    check checkOutlines("a.nim", wrapped).mapIt((it.line, it.rule, it.brief)) == @[
      (3, Rule.SummaryDoc, "doc holds one summary line, so next claim indents two spaces; " &
        "got `Hold within step.  Chest is dynamic and`" & HELP_SECOND),
      (4, Rule.OutlineDoc, continuation(1, 1, 5).replace("after `#`", "after `##`")),
      (5, Rule.OutlineDoc, continuation(1, 1, 5).replace("after `#`", "after `##`")),
    ]  # continuation four spaces past its sentence (`D1 a` of #1235)
    check wrapped.fixed == "proc f() =\n  ## Pin chest.\n" &
      "  ##   Hold within step.  Chest is dynamic and\n  ##       mirrors at rest and\n" &
      "  ##       at full swing.\n  ##     In parts.\n  discard\n"
    check wrapped.fixed.isSettled


  test "summary that ends its sentence never runs on, and line below other sentence stays for hand":
    # Case as found (probe, 2026-12-10): merge of `main` into branch of #1235 at `dd8d8da81`.
    #   Its walk read line at summary step below second summary whose sentence runs on as wrap
    #       of summary.
    #   So walk reported summary `Pin chest.`, which ends its sentence.
    #   Domain:
    #     Capital below second summary that runs on, which stays for hand (`D1 b` of #1280).
    #       It moves with that summary.
    #     Lines that stay for hand, since move would leave them where they may continue nuance:
    #       Capital and lowercase below nuance that runs on.
    #       Lowercase below nuance that ends in `:`.
    #     Claim after `:` of second summary, which is second summary.
    #     Capital beside head off its step, which takes step report beside its report for hand.
    let
      capital = "proc f() =\n  ## Pin chest.\n  ## Hold for\n  ## Nim users.\n  discard\n"
      moved = capital.replace("  ## Hold", "  ##   Hold").replace("  ## Nim", "  ##   Nim")
      listing = "proc f() =\n  ## Pin chest.\n  ## Hold in steps:\n  ## First one.\n  discard\n"
      off = "# Pin chest.\n#    Nuance for\n#    Nim users.\n"
    check checkOutlines("a.nim", capital).mapIt((it.line, it.rule)) == @[
      (3, Rule.SummaryDoc), (4, Rule.OutlineDoc),
    ]  # summary ends its sentence; capital below second summary stays for hand
    check capital.fixed == moved  # capital moves with second summary, as its sibling
    check checkOutlines("a.nim", moved).mapIt((it.line, it.rule)) == @[(4, Rule.OutlineDoc)]
    check moved.fixed == moved
    for kept in [
      "proc f() =\n  ## Pin chest.\n  ##   Nuance for\n  ## Other claim.\n  discard\n",
      "proc f() =\n  ## Pin chest.\n  ##   Nuance for\n  ## other claim.\n  discard\n",
      "proc f() =\n  ## Pin chest.\n  ##   Steps:\n  ## first one.\n  discard\n",
    ]:  # second summary, or continuation of nuance: hand alone tells which
      checkpoint kept
      check checkOutlines("a.nim", kept).mapIt((it.line, it.rule, it.brief)) == @[
        (4, Rule.SummaryDoc, kept.splitLines[3].strip[3..^1].belowRunOn),
      ]
      check kept.fixed == kept
    check checkOutlines("a.nim", listing).mapIt((it.line, it.rule)) == @[
      (3, Rule.SummaryDoc), (4, Rule.SummaryDoc),
    ]  # claim may open after `:`, so each is second summary
    check listing.fixed ==
      listing.replace("  ## Hold", "  ##   Hold").replace("  ## First", "  ##   First")
    check listing.fixed.isSettled
    check checkOutlines("a.nim", off).mapIt((it.line, it.rule)) == @[
      (2, Rule.OutlineDoc), (3, Rule.OutlineDoc), (3, Rule.OutlineDoc),
    ]  # nuance off its step, then capital for hand and off its step
    check fixOutlines("a.nim", off).fixed.mapIt(it.line) == @[2, 3]  # each move counts
    check off.fixed == "# Pin chest.\n#   Nuance for\n#   Nim users.\n"
    check off.fixed.fixed == off.fixed


  test "header of module takes paragraphs, and table, diagram and code hold no step":
    check HEADER.isSettled  # lines 1 to 12 and 35 to 37 of `pga.nim`
    check "## Do.\n##   ```nim\n##   let x =\n##       f(1)\n##   ```\n".isSettled
    check "## Do.\n##   a -> b\n##        -> c\n".isSettled
    check "## Do.\n##   [boundary, camera, scene]\n##     -> orrery\n".isSettled  # group, arrow
    # Cases as found (K9 of #1549), at lines 18 and 26 of `lib/pure/json.nim` of Nim 2.4.4:
    #   Fix moved line under title, and code of directive, four spaces deeper.
    #   Domain: each form of reStructuredText that prose above runs on into.
    for held in [
      "Overview\n## ========\n##\n## Read it.",
      "Overview\n## --------",
      "Table\n## =====  ====\n## a      b\n## =====  ====",
      ".. code-block:: nim\n##   import std/json\n##\n##   echo 1\n##\n## Read it.",
      "Read this::\n##\n##   literal block\n##   goes on\n## Read it.",
      ".. note:: Read\n##   this text",
      "Title\n## ===",  # three marks draw rule
      "Read it\n## .. code-block:: nim\n##   let a = 1",  # directive below prose that runs on
      ".. code-block:: nim\n##   f(a,\n##    b)",
    ]:
      check ("## Do.\n##\n## " & held & "\n").isSettled
    for (given, fixed) in [
      ("Read::\n##   literal\n## and\n## go", "Read::\n##   literal\n## and\n##     go"),
        # line back at step of its opener closes block
      ("Take a --\n## b", "Take a --\n##     b"),
      ("Take\n## --\n", "Take\n##     --\n"),  # two marks draw no rule
      ("Take\n## -flag goes", "Take\n##     -flag goes"),  # mark that opens text draws none
      ("Take\n## a::b", "Take\n##     a::b"),
    ]:
      check ("## Do.\n##\n## " & given & "\n").fixed == "## Do.\n##\n## " & fixed & "\n"


  test "arrow inside backticks or between words of prose marks no diagram":
    let quoted = "## Diagram (`->`) holds no step,\n##   past summary.\n"
    check checkOutlines("a.nim", quoted).mapIt(it.line) == @[2]  # summary is line 1
    check quoted.fixed == "## Diagram (`->`) holds no step,\n##     past summary.\n"
    let prose = "## Neck round 0.39 -> 0.37,\n##   so torso takes it.\n"
    check checkOutlines("a.nim", prose).mapIt(it.line) == @[2]  # arrow of measure, not of diagram
    check prose.fixed == "## Neck round 0.39 -> 0.37,\n##     so torso takes it.\n"


  test "backtick run closes at next run of its length, and run left open carries its length":
    check "a ``b `c` d`` e".quotes == @[2 .. 12]
    check "a `b` c".quotes == @[2 .. 4]
    check "x\"q\" `y".quotes == @[1 .. 3, 5 .. 6]  # quote, then run open to end of text
    check "b`` c".quotes(run = 2) == @[0 .. 2]  # opens inside span of line above
    check "a ``b".runOpen == 2
    check "a ``b`` c".runOpen == 0
    check "b c".runOpen(run = 1) == 1  # carried span runs through line holding no closer
    check "b`` c".isClosingSpan(2) and not "b` c".isClosingSpan(2)


  test "lone double quote opens no span, so each reader reads text after it":
    # Case of #1310: lone `"` of `5"` hid rest of its text from each reader of `quotes`.
    #   Domain: span, run left open and code after lone quote, and pair of quotes.
    check "5\" `y` z".quotes == @[3..5]
    check "\"q\" 5\" `y`".quotes == @[0..2, 7..9]  # pair of quotes still holds its text
    check "5\" `y".runOpen == 1
    check "Width 5\" calls f(x)".isCode  # call glued to name


  test "backtick span reads first, and double quotes pair outside it alone":
    # Case of reviewers of #1402: quote paired past span in backticks, so span hid.
    #   Second review: pair holding span read as none, so its closing quote paired on.
    #   Domain: span between marks, quote inside span, pair holding span, pair before span.
    check "5\" `y` 6\"".quotes == @[1..8, 3..5]  # marks pair, and span inside stays span
    check "5\" `a \"b\" c`".quotes == @[3..11]
    check "\"a `b` c\" and x.nim \"d\"".quotes == @[0..8, 3..5, 20..22]
    check "\"a\" `y`".quotes == @[0..2, 4..6]  # pair before span holds its own text
    check not "Note reads \"call f(x) at `y`\".".isCode  # call inside quotes is no code
    check "a \"`\" b".runOpen == 1  # quote shields no backtick, so its run stays open


  test "law: double quote moves no backtick span, and each pair holds span whole or apart":
    # Hold reading over each short text, beside examples, so no case slips between them.
    #   Domain: each text of up to `WIDTH_LAW` bytes over `ALPHABET_LAW`, opening in run 0 to 2.
    var count = 0
    for text in texts(ALPHABET_LAW, WIDTH_LAW):
      inc count
      let plain = text.replace('"', ' ')
      for run in 0..2:
        let (spans, ticks) = (text.quotes(run), plain.quotes(run))
        var marks = 0
        for i in 0..<text.len:
          if text[i] == '"' and not ticks.anyIt(i in it): inc marks
        check text.runOpen(run) == plain.runOpen(run)
        check ticks.allIt(it in spans) and spans.mapIt(it.a).isSorted
        check spans.len - ticks.len == marks div 2  # each quote outside spans pairs, but last odd
        for pair in spans.filterIt(it notin ticks):
          check text[pair.a] == '"' and text[pair.b] == '"'
          check ticks.allIt(it.b < pair.a or it.a > pair.b or (it.a > pair.a and it.b < pair.b))
    check count == COUNT_TEXTS_LAW


  test "comment whose first line stands at even step is commented code, so no outline":
    # Ruling D1 b of #1020 gives step two to doc Nim reads not (below).
    #   So step two is code where its text reads as code (`isCode`).
    #     Probe of knoller at `05730d88` found such code rewritten.
    #   Line at step two below code commented by hand stays its line.
    #   Domain:
    #     Step four, step two under assignment, and keyword opening block.
    #     Line deeper by more than nuance.
    for kept in [
      "#func `<=`(a, b: Order): bool {.borrow.}\n#   x\n",
      "#  let x = 1\n#     y\n",
      "#    let x = 1\n#       y\n",
      "#proc f() =\n#  echo 1\n",
      "proc f*() =\n  ## Do.\n  #  if done:\n  #      echo x\n  discard\n",
    ]:
      checkpoint kept
      check kept.isSettled


  test "code below prose line of `#` comment holds no outline, as comment form reads it":
    # Case of #1475: outline moved each line of commented test below `# TODO:` line.
    #   It read whole comment as prose, since its first line stands at odd step.
    #   Domain:
    #     Command call, glued call, keyword line and comparison, at steps one to seven.
    #     Prose line that opens comment, and prose line between code lines, keep outline.
    check SQRT_ANTI.isSettled
    check "# TODO: Fit.\n#  Child.\n# echo &\"{x}\"\n".fixed ==
        "# TODO: Fit.\n#   Child.\n# echo &\"{x}\"\n"  # code stays, nuance moves


  test "command call reads as code, and arrow, dash and sign before digit read as prose":
    # Case of #1475: `echo &"…"` read as prose, since quotes hide all but `echo &`.
    #   Domain:
    #     Quote that closes line, and prefix operator glued to its operand, after name.
    #     Prose of tree that is close, and lowercase prose that review of #1475 found close.
    for code in ["echo &\"{x=}\"", "echo \"x\"", "check |⊘𝐦 =~ y", "discard $x", "add @[1]"]:
      check code.isCode
    for prose in [
      "point -> point, line, plane.", "chord -- never past it.", "lies -101 to +76.",
      "Echo &\"x\"", "and `x` stays.", "see \"README\" for usage.", "called \"seed\" by the book.",
      "and *never* this.", "under /tmp the file stays.", "costs ~half the time.", "or !done.",
      "with @mention.", "is <b> here.",
    ]:
      check not prose.isCode


  test "doc Nim reads not opens with `#` and two spaces, and holds outline and one summary line":
    # Ruling D1 b of #1020: doc Nim reads not takes `#` and two spaces.
    #   So it reads as doc, and never as commented code.
    #   Nuance stands two spaces past where its text starts (VI.2).
    #   Domain:
    #     Doc above value opening `block`, inside routine, and on keyword line.
    #     Nuance off its step, second summary, and summary run on.
    for kept in [
      "#  Doc,\n#      of two lines.\nconst B* = block:\n  2\n",
      "proc f*() =\n  ## Do.\n  #  Doc,\n  #      of two lines.\n  let b = block:\n    2\n" &
        "  discard b\n",
      "const  #  Sizes.\n  N* = 3\n",
    ]:
      check kept.isSettled
    let off = "#  Doc,\n#   of two lines.\nconst B* = block:\n  2\n"
    check checkOutlines("a.nim", off).mapIt((it.line, it.rule, it.brief)) == @[
      (2, Rule.OutlineDoc, continuation(3, 2, 6)),
    ]
    check off.fixed == "#  Doc,\n#      of two lines.\nconst B* = block:\n  2\n"
    check off.fixed.isSettled
    let second = "#  Doc.\n#  Other doc.\nconst B* = block:\n  2\n"
    check checkOutlines("a.nim", second).mapIt((it.line, it.rule)) == @[(2, Rule.SummaryDoc)]
    check second.fixed == "#  Doc.\n#    Other doc.\nconst B* = block:\n  2\n"
    let runs = "#  Doc of one thing for\n#  Nim users.\nconst B* = block:\n  2\n"
    check checkOutlines("a.nim", runs).mapIt((it.line, it.rule)) == @[(1, Rule.SummaryDoc)]
    check runs.fixed == runs  # hand alone knows where summary ends
    let wraps = "#  Doc of one thing and\n#  other thing.\nconst B* = block:\n  2\n"
    check checkOutlines("a.nim", wraps).mapIt((it.line, it.rule)) == @[
      (2, Rule.OutlineDoc), (1, Rule.SummaryDoc),
    ]  # continuation at step of summary, as ruled on #1235
    check wraps.fixed == "#  Doc of one thing and\n#      other thing.\nconst B* = block:\n  2\n"


  test "summary of generated doc ends in period, or wraps four spaces deeper to one that does":
    check NORM.isSettled  # line 222 of `pga/operators.nim`, four spaces deeper
    let shallow = NORM.replace("    as squared", "  as squared")  # two spaces deeper
    check checkOutlines("a.nim", shallow).mapIt((it.line, it.rule, it.brief)) == @[
      (4, Rule.SummaryDoc, "summary line of generated doc ends in period; got `Get round " &
        "weight squared norm of multivector,`" & HELP_GENERATED),
    ]
    check shallow.fixed == shallow  # string holds doc, so hand writes it
    check CHAIN.isSettled  # line 226 of `pga/operators.nim`
    check checkOutlines("a.nim", CHAIN_OPEN).mapIt((it.line, it.rule, it.brief)) == @[
      (2, Rule.SummaryDoc, "summary line of generated doc ends in period; got `Get x, and y`" &
        HELP_GENERATED),
    ]
    check checkOutlines("a.nim", ESCAPED).mapIt((it.line, it.rule, it.brief)) == @[
      (1, Rule.SummaryDoc, "summary line of generated doc ends in period; got `Get x,`" &
        HELP_GENERATED),
    ]
    check CHAIN_VALUED.isSettled
    check checkOutlines("a.nim", "emitFunc(name = \"f\", docs = \"Get x,\\lfor y.\")\n").mapIt(
      it.line) == @[1]  # `\l` breaks line too
    check "emitFunc(name = \"f\", docs = \"Get x.\\t\")\n".isSettled  # `\t` is space after period
    for kept in [
      "emitFunc(name = \"f\", docs = \"Do.\")\n",
      "defineOperator(\n  docs = \"\"\"Do one thing and\n    other thing.\"\"\",\n)\n",
      "emitFunc(name = \"f\", docs = &\"Do {b} once.\")\n",
      "let docs = \"Not passed\"\n",
    ]:
      check kept.isSettled


  test "move that would widen line past `LINE_MAX` stays for hand, report and all":
    let wide = "# Fit.\n#  " & "w".repeat(97) & "\n"  # move to step 3 gives 101 bytes
    check checkOutlines("a.nim", wide).mapIt(it.line) == @[2]
    check wide.fixed == wide


  test "fix writes comments alone, so each token of code stays as it was":
    for source in [PRIMITIVES, GEONORM, GRADE]:
      check source.fixed.spellingsCode == source.spellingsCode

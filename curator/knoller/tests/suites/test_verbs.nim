## Replicate reader of doc's first word (`verbs.nim`), as rule root curator adds reads it (#1165).
##   Suite holds each doc whose first word states no purpose of its declaration (Article VI.1).

{.experimental: "strictFuncs".}

import std/[algorithm, sequtils, strutils, unittest]
import ../../src/knoller/[reports, rules, verbs]


func found(source: string): seq[(int, string, bool)] =
  ## Read zero-based line, word and type of each doc reader reports in source.
  source.docsUnverbed.mapIt((it.line, it.word, it.is_type))


func isPlaced(source: string): bool =
  ## Decide whether column of each doc reader reports stands under its word.
  ##   Where doc opens with no word, column stands on first character past one of these:
  ##     Its marker and spaces.
  ##     Its quote.
  let lines = source.split('\n')
  for d in source.docsUnverbed:
    let line = lines[d.line]
    if d.word.len > 0 and line[d.column ..< d.column + d.word.len] != d.word: return false
    if d.word.len == 0 and (line[d.column - 1] notin {' ', '"'} or line[d.column] == ' '):
      return false
  true


suite "Verbs of docs":
  test "doc opening with verb passes, and doc opening with noun phrase is reported":
    # Case of #1165: 29 of 42 one-line docs of values opened with noun, as `Digits`.
    #   VI.1 asks verb stating purpose instead.
    #   Domain:
    #     Header, value, routine, field, member and section.
    #     `##` doc and doc Nim reads not, after `#` and two spaces.
    #     First word holding apostrophe.
    const source =
      "## Read header.\n\n" &
      "const WIDTH = 4  ## Bound line at most.\n" &
      "const DIGITS = 3  ## Digits of number.\n" &
      "proc f() =\n  ## Count lines.\n  discard\n" &
      "type T = object  ## Define pair.\n" &
      "  a: int  ## Zero-based line.\n" &
      "  b: int  ## Hold count.\n" &
      "type K = enum  ## Define kind.\n  x  ## First member.\n  y  ## Mark second.\n" &
      "const  #  Width of each rule.\n  X = 1\n" &
      "let  #  Name each value.\n  Y = 2\n"
    check source.found == @[
      (3, "Digits", false), (8, "Zero-based", false), (11, "First", false), (13, "Width", false),
    ]
    check source.isPlaced
    check "const A = 1  ## Engine's width.\n".found == @[(0, "Engine's", false)]


  test "doc of type opens with `Define`, and doc holding `TODO:` passes in place of verb":
    # Case of #1165: VI.1 asks doc of type to open with `Define`, and `TODO: Document.` stands in
    #     place of verb.
    #   Domain:
    #     Type in section and alone, doc trailing and on line below.
    #     `ref` and `distinct` type.
    #     Section of types, its doc trailing, above and below keyword.
    #     Value and type waiting for text.
    const source =
      "type\n  A = object  ## Hold pair.\n  B = enum  ## Define kind.\n    x  ## Mark first.\n" &
      "  C = int\n    ## Name alias.\n" &
      "const N = 1  ## TODO: Document.\n" &
      "type D = object  ## TODO: Document.\n" &
      "type  #  TODO: Document.\n  E = int  ## Define count.\n" &
      "type  #  Hold pairs.\n  F = int\n" &
      "type R = ref object  ## Hold reference.\n" &
      "type G = distinct int  ## Count steps.\n" &
      "type H = object  ## Define pair.\n" &
      "## Hold module's types.\n\n" &
      "#  Hold above.\ntype\n  I = int\n" &
      "type\n  ## Hold below.\n  J = int\n"
    check source.found == @[
      (1, "Hold", true), (5, "Name", true), (10, "Hold", true), (12, "Hold", true),
      (13, "Count", true), (17, "Hold", true), (21, "Hold", true),
    ]  # verb, but not `Define`; section of types stands in place of docs of its types, and doc
      #   below type at its indent is no doc of type
    check source.isPlaced


  test "comment that is no doc is read by none, and doc opening with no word is reported":
    # Case of #1165: rule binds doc, never stage comment (VI.4) or commented code.
    #   Domain:
    #     Plain `#` comment.
    #     Stage comment.
    #     Commented code after `#` and two spaces.
    #     Doc opening with name in backticks.
    const source =
      "# Plain comment.\n" &
      "proc f() =\n  ## Run it.\n  # Stage of body.\n  #  x = 1\n  discard\n" &
      "proc g() =\n  ## `items` of it.\n  discard\n"
    check source.found == @[(7, "", false)]
    check source.isPlaced


  test "generated doc opens with verb too, read from its first line holding text":
    # Case of #1165: VI.1 has generator carry its docs through required parameter.
    #   So emitted doc is doc too.
    #   Domain:
    #     Plain and triple-quoted literal, each passing and opening noun phrase.
    #     Literal opening with name in backticks.
    #     Chain opening with empty literal, empty literal and escaped quote.
    const source =
      "emitConst(\"A\", docs = \"Bound width.\")\n" &
      "emitConst(\"B\", docs = \"Width of row.\")\n" &
      "emitConst(\"C\", docs = \"\"\"\nBound height.\"\"\")\n" &
      "emitConst(\"D\", docs = \"\"\"\nHeight of row.\"\"\")\n" &
      "emitConst(\"E\", docs = \"`x` of row.\")\n"
    check source.found == @[(1, "Width", false), (5, "Height", false), (6, "", false)]
      # triple-quoted literal drops its first newline, so first line holding text is doc's
    check source.isPlaced
    const chained =
      "emitConst(\"F\", docs = \"\" &  # Width of note.\n  \"Width of row.\")\n" &
      "emitConst(\"G\", docs = \"\")\n" &
      "emitConst(\"H\", docs = \"\\\"Width\\\" of row.\")\n"
    check chained.docsUnverbed.mapIt((it.line, it.column, it.word)) ==
      @[(0, 22, "Width"), (2, 22, ""), (3, 22, "")]
      # word outside first literal, or behind escape, takes first byte of literal


  test "report names rule, word and column in runes, and doc of type asks `Define`":
    # Case of #1165: rule `doc verb` reports each place reader gives, as static pass of
    #     `curator/overseer` cites it (VI.1).
    #   Domain:
    #     Value after rune of several bytes, and type.
    #     Doc opening with no word, and doc opening with verb.
    const source =
      "const 𝐦 = 1  ## Vector of origin.\n" &
      "type T = int  ## Integer of row.\n" &
      "const B = 2  ## `B` of row.\n" &
      "const C = 3  ## Count rows.\n"
    let found = checkDocsUnverbed("a.nim", source)
    check found.mapIt((it.line, it.rule, it.column, it.span)) == @[
      (1, Rule.VerbDoc, 17, 6),  # `𝐦` is one rune of four bytes
      (2, Rule.VerbDoc, 18, 7),
      (3, Rule.VerbDoc, 17, 1),  # no word, so marker shows rune at column
    ]
    check found.mapIt(it.message) == @[
      "Doc opens with verb stating purpose of its declaration; got `Vector`.",
      "Doc of type opens with `Define`; got `Integer`.",
      "Doc opens with verb stating purpose of its declaration; got ``.",
    ]  # IV.4: empty word stays visible
    check found[1].help == "open the doc of the type with `Define`"


  test "list holds each verb once, in lowercase and in order, and no word opening noun phrase":
    # Case of #1165: list seeded from first words of docs in tree at `815ec08c`.
    #   There, `Help`, `Index` and `Seed` open noun phrase in most of their docs.
    #   Domain: order, case and duplicates of list, and words of noun phrase left off it.
    check VERBS.len > 0 and VERBS.isSorted and VERBS.deduplicate.len == VERBS.len
    check VERBS.allIt(it == it.toLowerAscii)
    for word in ["help", "index", "seed", "text", "line", "value", "sum"]: check word notin VERBS
    for word in ["call", "indent", "label", "offset", "rename", "share", "spread", "use", "work"]:
      check word notin VERBS  # open noun phrase in most of their docs at `815ec08c`, read by hand
    for word in ["read", "define", "report", "decide", "hold", "bound", "name"]: check word in VERBS


  test "list holds common verb no doc of tree opened with, in each spelling of `-ize`":
    # Case of #1476: reader reported doc outside tree opening with `Borrow`.
    #   Same held for `Populate`, `Determine` and `Initialize`.
    #   List held first words of docs of tree at `815ec08c` alone.
    #   Domain: each such verb, and each verb of list in `-ize` beside its twin in `-ise`.
    for word in ["borrow", "populate", "determine", "initialize", "initialise"]: check word in VERBS
    for word in VERBS:
      if not word.endsWith("ize") or word == "resize": continue  # `resize` holds `size`
      check word[0 ..< ^3] & "ise" in VERBS
    check "proc f() =\n  ## Borrow operations of base type.\n  discard\n".found.len == 0
    for word in ["claim", "couple", "dereference", "guide", "limit", "slice", "tie"]:
      check word notin VERBS  # open noun phrase in most of their docs, counted (#1476)
    for word in ["batch", "center", "coordinate", "empty", "lower", "mask", "stream", "support"]:
      check word notin VERBS  # open noun or adjective phrase more often, judged by hand


  test "doc opening with verb of examples of charter passes":
    # Case of review of #1202: examples of VI.1 open docs with `Normalize` and `Perform`.
    #   Example of `EXAMPLES.md` opens doc with `Transform`.
    #   List held none, so each was reported.
    #   Domain: each such verb, in doc of routine below its signature.
    const source =
      "func unitize(m: float): float = m\n" &
      "  ## Normalize multivector so weight norm has unit antiscalar magnitude.\n" &
      "func multiplyExterior(a, b: int): int = a\n" &
      "  ## Perform exterior product of two bases.\n" &
      "func transform(m, n: float): float = m\n" &
      "  ## Transform 𝐦 by 𝐧, each of any type.\n"
    check source.found.len == 0

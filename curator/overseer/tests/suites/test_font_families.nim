## Replicate rules of `font_families.nim` header, i.e. Article X.8 over sources declaring stacks.

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../src/[assets, findings, font_families, font_files]


const KEEPING = """
<style>
  :root {
    --serif: "Noto Serif UI", Georgia, serif;
    --sans: "Noto Sans UI", Arial, sans-serif;
    --mono: "Commit Mono UI", "Noto Sans UI", monospace;
  }
  body { font-family: var(--sans); }
  h1, h2 { font-family: var(--serif); }
  code { font-family: var(--mono); font-variant-ligatures: contextual; }
</style>
"""
  ## Hold page keeping every rule: three families, headings serif, ligatures on, no host.



suite "Font families":
  test "source declaring no stack is no page, and is not reported for lacking one":
    # Most files are not pages. Absence of font faces is not violation of how font faces are named.
    check checkFontFamilies("koch.nim", "let x = 1\n").len == 0
    check checkFontFamilies("README.md", "# Title\n\nProse about fonts.\n").len == 0


  test "page keeping X.8 reports nothing":
    check checkFontFamilies("pages/shell.html", KEEPING).len == 0


  test "linking font host is failing to ship font face":
    const linked = """
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces">
<style> body { font-family: "Noto Sans", sans-serif; } </style>
"""
    let found = checkFontFamilies("mockups/wholecloth.html", linked)
    check found.len == 1
    check found[0].line == 1  # names line, so page opens at link
    check found[0].brief.endsWith("got `fonts.googleapis.com`")
    check found[0].rule == "koch.font-host"
    for host in HOSTS:  # every host listed is reported, not first alone
      check checkFontFamilies(
        "p.html",
        "a { font-family: \"Noto Sans\"; }\n@import \"https://" & host & "/x\";\n",
      ).len == 1


  test "stack leading with family X.8 does not name is reported, by that family":
    const outside = """
  body { font-family: "Fraunces", Georgia, serif; }
"""
    let found = checkFontFamilies("p.html", outside)
    check found.len >= 1
    check found[0].brief.endsWith("got `Fraunces`")


  test "system stack is reported too, since keyword resolves to whatever viewer has":
    check checkFontFamilies("p.html", "  body { font-family: ui-sans-serif, system-ui; }\n")
      .len == 1
    check checkFontFamilies("p.html", "  b { font-family: ui-monospace, Menlo; }\n").len == 1
    check checkFontFamilies("p.html", "  i { font-family: serif; }\n").len == 1


  test "fallbacks after first family are free, since shipped font face is what viewer gets":
    # Allow-list of every acceptable fallback is list nobody maintains; first entry decides.
    check checkFontFamilies("p.html",
      "  body { font-family: \"Noto Sans\", Impact, Papyrus, cursive; }\n").len == 0


  test "subset alias is same family named for its subset":
    check isFamily("Noto Sans UI")
    check isFamily("Noto Sans Math")
    check isFamily("Noto Serif")
    check isFamily("Commit Mono UI")
    check not isFamily("Instrument Sans")  # different family, similar words
    check not isFamily("Spline Sans Mono")


  test "script no Noto font draws takes family of its own, under each name that opens with it":
    for name in ["Zbalermorna", "Zbalermorna Balvi", "Zbalermorna Crisa"]:
      check isFamily(name)
      check checkFontFamilies(
        "p.html", "  .letters { font-family: \"" & name & "\", \"Noto Sans\"; }\n"
      ).len == 0
    check not isFamily("Crisa")  # name of font alone tells no script
    check not isFamily("Zbaler")
    # Noto Serif cannot draw heading in that script, so its family leads there too.
    check checkFontFamilies("p.html", "  h1 { font-family: \"Zbalermorna\"; }\n").len == 0


  test "each family of script draws what no Noto font of store maps (Article X.8)":
    # Row is exception to X.8, and this is its reason, as far as store shows it.
    for family in FAMILIES_SCRIPT:
      var drawing: seq[string]
      for (file, _, _, ranges) in ASSETS:
        let held = ranges.toRanges
        if file.toLowerAscii.startsWith("noto"):
          check held.allIt(it.b < family.codepoints.a or it.a > family.codepoints.b)
        elif held.anyIt(it.a <= family.codepoints.a and it.b >= family.codepoints.b):
          drawing.add file
      check drawing.len > 0  # store serves font face that draws whole script


  test "first family is read unquoted, whatever quoting stack uses":
    check familyFirst("\"Noto Sans\", Arial") == "Noto Sans"
    check familyFirst("'Noto Sans', Arial") == "Noto Sans"
    check familyFirst("  Noto Sans , Arial") == "Noto Sans"
    check familyFirst("").len == 0


  test "heading taking family other than serif is reported":
    const heading_sans = """
  :root { --sans: "Noto Sans", sans-serif; --serif: "Noto Serif", serif; }
  h1 { font-family: var(--sans); }
"""
    let found = checkFontFamilies("p.html", heading_sans)
    check found.len == 1
    check found[0].brief.endsWith("got `Noto Sans`")
    check found[0].rule == "koch.heading-family"
    # Serif heading passes, and so does non-heading element taking sans.
    check checkFontFamilies(
      "p.html",
      "  :root { --serif: \"Noto Serif\", serif; }\n  h3 { font-family: var(--serif); }\n",
    ).len == 0


  test "heading rule reads element, never class or word that merely contains one":
    check isHeading("h1")
    check isHeading("h1, h2, h3")
    check isHeading("article > h2")
    check isHeading("h1.title")  # heading carrying class is still heading
    check isHeading(".sheet h2")  # heading is subject, ancestor merely locates it
    check not isHeading(".h1")  # class named after heading
    check not isHeading("#h1")
    check not isHeading("graph1")  # word ending in tag
    check not isHeading("h7")


  test "selector styling something inside heading is not styling heading":
    # Both are real, from `design/page.nim` and `mockups/wholecloth.html`.
    #   What each sets is small uppercase label beside heading, never heading itself.
    #   Check accusing page of what it does not do is worse than no check.
    #     It is worse since curator hands it on as finding.
    check not isHeading(".plate h3 .tag")
    check not isHeading(".panel h3 .tag")
    check not isHeading("h1 span")
    check not isHeading("h2 > code")
    check not isHeading("h3 .kicker, h4 .kicker")  # every selector in list reads its own
    # Subject decides, so list mixing both still reports where subject is heading.
    check isHeading("h1 .tag, h2")
    let inside = checkFontFamilies(
      "p.html",
      "  :root { --mono: \"Commit Mono\", monospace; --serif: \"Noto Serif\", serif; }\n" &
      "  h3 { font-family: var(--serif); }\n" &
      "  .plate h3 .tag { font: 600 0.62rem/1 var(--mono); }\n" &
      "  code { font-feature-settings: \"calt\"; }\n",
    )
    check inside.len == 0


  test "one level of var() is resolved, and unresolvable var is left alone":
    const properties = [("--sans", "\"Noto Sans\", Arial"), ("--x", "var(--y)")]
    check resolved("var(--sans)", properties) == "\"Noto Sans\", Arial"
    check resolved("var(--absent)", properties) == "var(--absent)"  # named nothing here
    check resolved("\"Noto Sans\"", properties) == "\"Noto Sans\""  # literal passes through
    check resolved("var(--x)", properties) == "var(--y)"  # one level, never chased


  test "Commit Mono without its ligatures is font face half used":
    const unligated = """
  :root { --mono: "Commit Mono", monospace; }
  code { font-family: var(--mono); }
"""
    let found = checkFontFamilies("p.html", unligated)
    check found.len == 1
    check found[0].line == 0  # whole-file finding: property may go anywhere
    check MONO in found[0].brief
    check found[0].rule == "koch.font-ligatures"
    # Either property satisfies it, since either can carry `calt`.
    for property in LIGATURES:
      check checkFontFamilies("p.html", unligated & "  code { " & property & ": x; }\n").len == 0
    # Page naming no Commit Mono is never asked for ligatures.
    check checkFontFamilies("p.html", "  body { font-family: \"Noto Sans\", serif; }\n").len == 0


  test "property that is not stack is not read as one, whatever commas it holds":
    # `--ease` and `--surface` hold commas and name no family. Property is checked where
    #   `var()` reaches it from declaration, never on its own.
    const palette = """
  :root {
    --ease: cubic-bezier(0.215, 0.61, 0.355, 1);
    --surface: rgba(22, 27, 34, 0.82);
    --sans: "Noto Sans", Arial;
  }
  body { font-family: var(--sans); }
"""
    check checkFontFamilies("p.html", palette).len == 0


  test "line carrying two properties yields both, not first alone":
    # `:root { --sans: ...; --serif: ...; }` is one line and two stacks.
    #   Reading first alone leaves second unresolved, so `var(--serif)` reads as family nobody
    #       names.
    #     Page declaring its stack correctly then becomes finding.
    const one_line =
      """  :root { --mono: "Commit Mono", monospace; --serif: "Noto Serif", serif; }"""
    let held = one_line.valuesProperty
    check held.len == 2
    check held[0][0] == "--mono"
    check held[1][0] == "--serif"
    check held[1][1] == "\"Noto Serif\", serif"
    check resolved("var(--serif)", held) == "\"Noto Serif\", serif"


  test "value deferring to cascade names no family, so it is not reported":
    # `font-family: inherit` takes whatever parent settled, and parent is checked where set.
    for defers in DEFERS:
      check checkFontFamilies(
        "p.html",
        "  a { font-family: \"Noto Sans\"; }\n  b { font-family: " & defers & "; }\n",
      ).len == 0
    # Heading deferring is not reported either, for same reason.
    check checkFontFamilies(
      "p.html",
      "  :root { --serif: \"Noto Serif\", serif; }\n" &
      "  h1 { font-family: var(--serif); }\n  h2 { font-family: inherit; }\n",
    ).len == 0


  test "font shorthand names family last, and is read as stack":
    # `design/page.nim` writes every stack this way, so check reading `font-family` alone
    #   misses whole page.
    check familiesShorthand("16px/1.6 var(--sans)") == "var(--sans)"
    check familiesShorthand("500 0.7rem/1 var(--mono)") == "var(--mono)"
    check familiesShorthand("italic bold 12px/30px Georgia, serif") == "Georgia, serif"
    check familiesShorthand("0.66rem/1.4 \"Noto Sans\"") == "\"Noto Sans\""
    check familiesShorthand("caption").len == 0  # names system font, no family list
    let found = checkFontFamilies(
      "page.nim",
      "  body { font: 16px/1.6 ui-sans-serif; }\n  x { font-family: \"Noto Sans\"; }\n",
    )
    check found.len == 1
    check found[0].brief.endsWith("got `ui-sans-serif`")
    # Shorthand naming admitted family passes, and heading rule reaches it too.
    check checkFontFamilies(
      "p.html",
      "  :root { --serif: \"Noto Serif\", serif; }\n  h1 { font: 2rem var(--serif); }\n",
    ).len == 0
    let heading = checkFontFamilies(
      "p.html",
      "  :root { --sans: \"Noto Sans\", serif; }\n  h1 { font: 2rem var(--sans); }\n",
    )
    check heading.len == 1
    check heading[0].brief.endsWith("got `Noto Sans`")


  test "stack that Nim joins with `&` across lines is read as one stack":
    # `design/parts.nim` of `dance_ontology` closed literal after `font: 8px` and opened next
    #     one with first family.
    #   So check read `&` and passed stack nobody shipped (#412).
    const joined =
      "  &\"\"\"<text style=\"font: 8px\"\"\" &\n" &
      "    &\"\"\" ui-sans-serif, system-ui; fill: red\">\"\"\" &\n" &
      "    \"</text>\"\n" &
      "  x { font-family: \"Noto Sans\"; }\n"
    let found = checkFontFamilies("design/parts.nim", joined)
    check found.len == 1
    check found[0].line == 1  # where joined declaration opens
    check found[0].brief.endsWith("got `ui-sans-serif`")
    check found.anyIt(it.rule == "koch.font-stack")
    # Admitted family behind same join passes.
    check checkFontFamilies("p.nim", joined.replace("ui-sans-serif", "\"Noto Sans\"")).len == 0
    # Joining keeps every line where it stood, so finding below join keeps its line.
    check checkFontFamilies("p.nim", joined & "  y { font-family: Arial; }\n").anyIt(
      it.line == 5 and it.brief.endsWith("got `Arial`"),
    )

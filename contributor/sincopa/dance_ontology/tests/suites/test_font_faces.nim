## Hold font faces every page ships to what they claim, and every style sheet to font families
##   it names.
##
##   Font faces themselves are fetched, so nothing here reaches network or reads one:
##     laws are about which font faces are named, and about where they land in page.
##   Two tables name same font faces from opposite ends -- one pins bytes, other names
##     family each answers to -- and pair that drifts is fault neither file shows
##     on its own, so it is checked here.
##   Style sheets are read as text, rule by rule, and never rendered.  Which font face draws each
##     codepoint is beyond them, so `koch drive` holds coverage, as it resolves what `drive`
##     reads on every page (CONTRIBUTOR.md, Pages and assets).

{.experimental: "strictFuncs".}

import std/[os, sequtils, strutils, unittest]

import ../../design/[font_faces, page]


const
  DOCUMENT = "<!doctype html>\n<html>\n<head>\n<title>T</title>\n" &
      "<style>p{}</style>\n</head>\n<body>x</body>\n</html>"
    ## Hold whole page, of shape `pages/app/index.html` carries.
  FRAGMENT = "<title>T</title>\n<style>p{}</style>\n<main>x</main>"
    ## Hold headless page, of shape Reference and rig viewer carry (`page.document`).
  STORE = "../../../curator/audit/src/assets.nim"
    ## Locate repository's declaration of every file fetched at build time, from project directory.
  PATH_APP = "pages" / "app" / "index.html"
    ## Locate shell of Explorer, whose style sheet sits in its head.


proc stub(directory: string) =
  ## Write one byte per font face, so shape can be checked without fetching any.
  createDir(directory)
  for (file, _, _, _) in font_faces.FONT_FACES:
    writeFile(directory / file, "x")


func styles(markup: string): string =
  ## Join every `<style>` block of markup, comments cut, so no brace of script or comment
  ##   reads as rule.
  var at = 0
  while true:
    let opens = markup.find("<style", at)
    if opens < 0: break
    let
      head = markup.find('>', opens)
      shuts = markup.find("</style>", head)
    if head < 0 or shuts < 0: break
    result.add markup[head+1..<shuts] & "\n"
    at = shuts
  while true:
    let opens = result.find("/*")
    if opens < 0: return
    let shuts = result.find("*/", opens + 2)
    if shuts < 0: return result[0..<opens]
    result = result[0..<opens] & result[shuts+2 .. ^1]


func declarations(style_sheet, selector: string): seq[string] =
  ## Read every declaration of every rule whose selector list holds `selector` as written.
  ##   At-rule's block holds braces of its own, so reader steps into it and reads its rules.
  var
    start = 0
    at = 0
  while at < style_sheet.len:
    if style_sheet[at] == '}':
      start = at + 1
    elif style_sheet[at] == '{':
      let
        shuts = style_sheet.find('}', at + 1)
        nested = style_sheet.find('{', at + 1)
      if nested >= 0 and nested < shuts:
        start = at + 1
      else:
        for written in style_sheet[start..<at].split(','):
          if written.strip == selector:
            result.add style_sheet[at+1..<shuts].split(';')
        start = shuts + 1
        at = shuts
    inc at


func toFamilies(stack: string): seq[string] =
  ## Split stack into its families, in order, quotes taken off.
  for family in stack.split(','):
    if family.strip.len > 0: result.add family.strip.strip(chars = {'"', '\''})


func stackDeclared(style_sheet, selector: string): seq[string] =
  ## Read families, in order, that last font family declaration of `selector` names.
  ##   One custom property is resolved, as audit's `checkFontFamilies` resolves one; shorthand
  ##     `font` gives its families after size, so stack starts at its first family.
  var value = ""
  for declaration in declarations(style_sheet, selector):
    let parts = declaration.split(':', maxsplit = 1)
    if parts.len == 2 and parts[0].strip in ["font-family", "font"]:
      value = parts[1].strip
  let resolves = value.find("var(--")
  if resolves >= 0:
    let
      property = value[resolves+4..<value.find(')', resolves)]
      defined = style_sheet.find(property & ":")
    value =
      if defined < 0: ""
      else: style_sheet[defined+property.len+1..<style_sheet.find(';', defined)]
  elif value.find('"') > 0:
    value = value[value.find('"') .. ^1]
  value.toFamilies



suite "Internal: Font faces":
  let directory = getTempDir() / "dance_font_faces_test"
  removeDir(directory)
  stub(directory)


  test "every font face named here is one repository's store declares":
    ## Store holds digest and address, this project holds choice (repository issue 116),
    ##   and pair has to meet somewhere.
    ##   It is checked here rather than left to build: suite reads no network, so font face named
    ##     that store lacks fails on checkout, before `drive` asks store.
    ##   Read as text rather than imported, so this test depends on declaration and not on curator's
    ##     module staying shaped as it is.
    check fileExists(STORE)
    let declared = readFile(STORE)
    for (file, _, _, _) in font_faces.FONT_FACES:
      checkpoint(file)
      check ("\"" & file & "\"") in declared


  test "each font face is inlined once, as bytes rather than as link":
    let style = fontFaceStyle(directory)
    check style.count("@font-face") == font_faces.FONT_FACES.len
    check style.count(";base64,") == font_faces.FONT_FACES.len
    check "http" notin style  # names no host page would have to reach (X.8)


  test "each font face declares media type and format of its own file":
    ## Hold that each rule says which of TrueType and woff2 its bytes are: both travel side by side.
    check formatDeclared("NotoSans-Regular.ttf") == (media: "font/ttf", format: "truetype")
    check formatDeclared("commit-mono-latin-400-normal.woff2") ==
        (media: "font/woff2", format: "woff2")
    expect ValueError:
      discard formatDeclared("NotoSans-Regular.otf")
    let style = fontFaceStyle(directory)
    check style.count("format(\"truetype\")") ==
        font_faces.FONT_FACES.countIt(it[0].endsWith(".ttf"))


  test "every Noto font face ships whole, as TrueType of its own release":
    ## Enforce Article X.8, which ships Noto whole and never as subset: Noto was chosen so no
    ##   character of page falls outside its font faces, and subset undoes that.
    ##   Commit Mono is no Noto, and keeps its subset.
    for (file, family, _, _) in font_faces.FONT_FACES:
      if family.startsWith("Noto"):
        checkpoint(file)
        check file.endsWith(".ttf")
        check "latin" notin file


  test "every family is named, and ligatures are kept on":
    let style = fontFaceStyle(directory)
    for family in ["Noto Serif", "Noto Sans", "Commit Mono", "Noto Sans Math"]:
      check ("font-family:\"" & family & "\"") in style
    # Commit Mono carries its ligatures in `calt`, on by default until something
    # sets this property; setting it at root means no later reset can lose them.
    check "font-variant-ligatures:contextual" in style


  test "absent font face is refused, never quietly left out":
    expect IOError:
      discard fontFaceStyle(directory / "nowhere")


  test "whole page takes font faces inside its head":
    let dressed = withFontFaces(DOCUMENT, directory)
    check dressed.find("@font-face") < dressed.find("</head>")
    check dressed.count("<title>") == 1


  test "headless page takes font faces after its title":
    let dressed = withFontFaces(FRAGMENT, directory)
    check dressed.find("</title>") < dressed.find("@font-face")
    check dressed.count("<main>") == 1


  test "page with neither head nor title is refused":
    expect ValueError:
      discard withFontFaces("<p>no head here</p>", directory)


  test "dressing is not doubled where it runs twice":
    ## Build dresses every page under `build/`, and not only pages this run wrote,
    ##   so page left there by earlier run is dressed again.
    ##   Law is that second dressing gives same page, and it was claimed here without ever dressing
    ##     twice: `build/simulation/artifact.html` grew 223 kB on every `pages` run, from 10.9 MB
    ##     toward limit published page has to stay under.
    for page in [DOCUMENT, FRAGMENT]:
      let
        once = withFontFaces(page, directory)
        twice = withFontFaces(once, directory)
      check once.count(";base64,") == font_faces.FONT_FACES.len
      check twice.count(";base64,") == font_faces.FONT_FACES.len
      check twice == once


  test "every heading takes serif font family":
    ## Enforce X.8: headings and titles take Noto Serif, and record says pages follow it.
    ##   Heading rules of Explorer and of shared style sheet of workbench named no font family, so
    ##     every heading took body's Noto Sans (repository issue 391).
    for (style_sheet, selectors) in [
      (page.STYLE.styles, @["h1", "h2", "h3"]),
      (readFile(PATH_APP).styles, @["h1", "h2", "h3", "h4"]),
    ]:
      for selector in selectors:
        checkpoint(selector)
        let families = stackDeclared(style_sheet, selector)
        check families.len > 0 and families[0] == "Noto Serif"


  test "every stack falls back to font families that draw what its own font family lacks":
    ## Check fallbacks: Noto Sans and Noto Serif draw no arrow, and Commit Mono draws no `⇄`, read
    ##   with fontconfig 2.15.0 on 2026-10-02 from files of store's digests.  So pages drew
    ##   five arrows from whatever font face their reader's machine had (repository issue 391).
    ##   Noto Sans Math draws all five, and Commit Mono draws `✓`, which other three lack.
    for (style_sheet, selectors) in [
      (page.STYLE.styles, @["body", "h1", "code"]),
      (readFile(PATH_APP).styles, @["body", "h1"]),
    ]:
      for selector in selectors:
        checkpoint(selector)
        let families = stackDeclared(style_sheet, selector)
        check families.len >= 3 and families[1] == "Noto Sans Math"
        if families.len >= 3 and families[0] != "Commit Mono":
          check families[2] == "Commit Mono"
    for stack in [font_faces.SERIF, font_faces.SANS_SERIF, font_faces.MONOSPACE]:
      checkpoint(stack)
      let families = stack.toFamilies
      check families.len >= 3 and families[1] == "Noto Sans Math"


  test "every stack of workbench names font families it ships, then generic family alone":
    ## Enforce X.8: page never names font face viewer may lack.
    ##   Stacks of shared style sheet and of `font_faces` named `Georgia`, `Times New Roman`,
    ##     `ui-sans-serif`, `system-ui`, `ui-monospace`, `SFMono-Regular` and `Menlo` before their
    ##     generic family, as review of #1068 found them (row 1 of its design list).
    var shipped: seq[string]
    for (_, family, _, _) in font_faces.FONT_FACES: shipped.add family
    var stacks =
      @[font_faces.SERIF, font_faces.SANS_SERIF, font_faces.MONOSPACE].mapIt(toFamilies(it))
    for selector in ["body", "h1", "code"]:
      stacks.add stackDeclared(page.STYLE.styles, selector)
    for families in stacks:
      checkpoint(families.join(", "))
      check families.len >= 2
      if families.len < 2: continue
      check families[^1] in ["serif", "sans-serif", "monospace"]
      for family in families[0..^2]:
        check family in shipped


  test "dressed page declares utf-8 ahead of its font face block":
    ## Guard charset: font face block is half megabyte of ASCII, and browser that opens page from
    ##   file guesses its charset from bytes ahead of first that is not ASCII.  Reference and
    ##   whole-cloth page declared none, and Chromium 141 read both as windows-1250 on 2026-10-02
    ##   once block grew (repository issue 391).
    for page in [DOCUMENT, FRAGMENT]:
      checkpoint(page)
      let
        dressed = withFontFaces(page, directory)
        declared = dressed.find("<meta charset=\"utf-8\">")
      check declared >= 0 and declared < dressed.find("@font-face") and declared < 1024

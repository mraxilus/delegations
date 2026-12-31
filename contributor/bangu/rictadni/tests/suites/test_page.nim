## Hold that build of tag page fills shared style, and worked example `alice` of
##     `tools/examples.nim`, into real shell `pages/tagger.html`.
##   Suite holds too that build fills text and answer each once, escaped; native build, no store.
##   `tests/browser/suite_page.nim` holds that page shows what build put in.
##   This suite holds which example that is, so page names `alice` and shows `alice`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, options, os, strutils, tempfiles, unittest]

import ricysoho/[samples, style]

import ../../tools/examples
from ../../dependencies/ricysoho/contributor/bangu/ricysoho/tools/translations import
  TRANSLATIONS, readTranslation
from ../../tools/page {.all.} import
  filledTokens, filledWords, NAMES_WORKS, Place, refused, toJson, Work, works
import ../../app/words
import ../../src/rictadni/tags


const  #  Locate shell, and name example page shows.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir
    ## Hold directory of project, two above `tests/suites/`.
  PATH_SHELL = ROOT / "pages" / "tagger.html"  ## Hold source of page.
  NAME_SHOWN = "alice"  ## Hold example shell names in its note, and page must show.
  PLACE_SAMPLE = Place(title: "<a> › b", path: "<nav><a href=\"c\">a</a> › </nav>")
    ## Hold place that koch prints for no page; drive holds that of this page (`suite_page.nim`).
  GISMU_SAMPLE_LEAST = 10  ## Count fewest gismu that each sample holds, each once.
  SENTENCES_LEAST = 1000  ## Count fewest sentences that start line inside paragraph of each work.
  RULES_SHARED_LEAST = 100  ## Count fewest rules that reader finds in shared style.
  RULES_OWN_LEAST = 80  ## Count fewest rules that it finds in style of page itself.
  MARKS_SERVER = [
    "<textarea id=\"text\" name=\"text\" spellcheck=\"false\" placeholder=\" \"></textarea>",
    "</main>",
  ]
    ## Hold marks `suggester --serve` replaces, at each place that page holds them.
    ##   Siblings: `MARK_TEXT` and `MARK_MAIN` of `app/suggester.nim`, which needs TLS to compile.


func escapedSuite(text: string): string =
  ## Escape text for content of element, as build escapes it.
  ##   Sibling of `escapedSuite` of `test_suggester.nim`, written apart so test reads no code it
  ##       tests (II.9).
  text.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))


func toContent(page, id: string): string =
  ## Read content of hidden `pre` of id in page; empty where page holds none.
  let
    opening = "<pre id=\"" & id & "\" hidden>"
    start = page.find(opening)
  if start < 0: return ""
  let
    from_content = start + opening.len
    stop = page.find("</pre>", from_content)
  if stop < 0: return ""
  page[from_content..<stop]


func gismuHeld(text: string): seq[string] =
  ## List each gismu that stands as word of text, once each.
  for word in text.toLowerAscii.split(AllChars - Letters - {'\''}):
    if word.len != 5: continue
    let reading = word.readTag
    if reading.is_tag and reading.tag.words.len == 1 and word notin result: result.add word


func rules(style: string): seq[string] =
  ## List each rule of style that sets property, i.e. selector with its block, in one spacing.
  ##   Rule inside block of `@media` stands alone, so rule of both styles is found in either.
  var text = style
  while true:  # comment sets no property
    let start = text.find("/*")
    if start < 0: break
    text.delete(start .. text.find("*/", start) + 1)
  var opening = 0
  for k, c in text:
    case c
    of '{': (if '{' in text[opening..<k]: opening = text.find('{', opening) + 1)
    of '}':
      let rule = text[opening..k].splitWhitespace.join(" ")
      if '{' in rule: result.add rule
      opening = k + 1
    else: discard



suite "Internal: Build of tag page":
  test "build fills worked example `alice` into shell, text and answer, each escaped":
    var indices: seq[int]  # Index of each example of name shell gives; `Example` has no default.
    for k in 0..<EXAMPLES.len:
      if EXAMPLES[k].name == NAME_SHOWN: indices.add k
    check indices.len == 1  # one example of that name
    let
      shell = readFile(PATH_SHELL)
      page = shell.filledWords(LANGUAGE_PAGE).filledTokens("", "[]", PLACE_SAMPLE)
    check ("<code>" & NAME_SHOWN & "</code>") in page  # note of page names example shown
    check "@EXAMPLE_" notin page.split("-->", maxsplit = 1)[^1]  # no token left in body
    for k in indices:
      check page.toContent("example-text") == EXAMPLES[k].argument.escapedSuite  # its text
      check page.toContent("example-answer") == EXAMPLES[k].answer.escapedSuite  # its answer


  test "text of worked example holds no gismu to copy, and each sample holds some":
    var count = 0
    for example in EXAMPLES:
      if example.name != NAME_SHOWN: continue
      inc count
      check example.argument.gismuHeld.len == 0  # so model must choose each by meaning
    check count == 1
    for (name, text) in SAMPLES:
      checkpoint name
      check text.gismuHeld.len >= GISMU_SAMPLE_LEAST


  test "page takes style that lojban pages share, whole and once, before rules of its own":
    let
      page = readFile(PATH_SHELL).filledTokens("", "[]", PLACE_SAMPLE)
      own = page[page.rfind("<style>")..<page.rfind("</style>")]
    check page.count(STYLE_SHARED) == 1
    check page.find(STYLE_SHARED) < page.rfind("<style>")  # so its own rule wins where both stand
    check rules("a { b: c; }  @media x { d\n{ e: f; } /* g */ h { i: j; } }") ==
        ["a { b: c; }", "d { e: f; }", "h { i: j; }"]  # reader finds each rule
    let shared = STYLE_SHARED.rules
    check shared.len >= RULES_SHARED_LEAST and own.rules.len >= RULES_OWN_LEAST
    for rule in own.rules:  # each rule of page, exhaustive
      checkpoint rule
      check rule notin shared  # page repeats no rule that shared style gives


  test "build fills works as JSON, which page reads back whole":
    let
      works = [Work(name: "la .cipras.", text: "<b>&amp;</b></pre> \"a\"\nb", source: "c, d")]
      page = readFile(PATH_SHELL).filledTokens("", works.toJson, PLACE_SAMPLE)
      content = page.toContent("works")
      nodes = content.multiReplace(("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&amp;", "&"))
          .parseJson
    check '<' notin content  # text closes no element
    check nodes == %*[{"name": works[0].name, "text": works[0].text, "source": works[0].source}]
    let
      none: seq[Work] = @[]
      empty = readFile(PATH_SHELL).filledTokens("", none.toJson, PLACE_SAMPLE)
    check empty.toContent("works") == "[]"


  test "text of each work starts line at sentence, and keeps each word and each paragraph":
    let works = ROOT.works
    if works.len == 0:
      skip()  # IX.9: git holds no copy of Alice (#819D3), and runner fetches none
    for work in works:
      checkpoint work.name
      for (name_translation, name) in NAMES_WORKS:
        if name != work.name: continue
        for translation in TRANSLATIONS:
          if translation.name != name_translation: continue
          let paragraphs = translation.readTranslation(ROOT).get
          check work.text.splitWhitespace == paragraphs.join(" ").splitWhitespace
          check work.text.split("\n\n").len == paragraphs.len
      check work.text.count("\n  .i ") >= SENTENCES_LEAST  # sentence inside paragraph


  test "build names each work whose file is not that of its pin":
    let root = createTempDir("rictadni", "works")
    defer: removeDir(root)
    check root.works.len == 0 and root.works.refused(root).len == 0  # nobody fetched work
    let path = "build" / "translations" / "alis.html"
    createDir((root / path).parentDir)
    writeFile(root / path, "<p>coi</p>")
    check root.works.len == 0 and root.works.refused(root) == @[path]
    check @[Work(name: "la .alis.")].refused(root).len == 0  # work that page holds is none


  test "build writes words of each mark into its element or its attribute, escaped":
    const shell = "<p class=\"a\" data-word=\"KeyMenu\" id=\"b\"></p>" &
        "<ul data-word-aria-label=\"MenuFound\"></ul>"
    check shell.filledWords(Language.English) ==
        "<p class=\"a\" data-word=\"KeyMenu\" id=\"b\">this menu</p>" &
        "<ul data-word-aria-label=\"MenuFound\" aria-label=\"Things, acts and samples\"></ul>"
    expect ValueError:
      discard "<p data-word=\"NoMessage\"></p>".filledWords(Language.English)  # names no message
    expect ValueError:
      discard "<p data-word=\"KeyMenu\">menu</p>".filledWords(Language.English)  # not empty
    let page = readFile(PATH_SHELL).filledWords(LANGUAGE_PAGE)
    for message in Message:  # each message that real shell names, exhaustive
      if (" data-word=\"" & $message & "\"") in page:
        check (">" & message.words(LANGUAGE_PAGE).toMarkup & "</") in page
    check ("<div class=\"page\" lang=\"" & $LANGUAGE_PAGE & "\">") in page  # before script runs


  test "shell names address of source of meanings, as Logical Language Group asks":
    check "href=\"https://www.lojban.org/\"" in readFile(PATH_SHELL)


  test "build writes title of page, and its path above its heading, marked as names":
    let
      page = readFile(PATH_SHELL).filledTokens("", "[]", PLACE_SAMPLE)
      path = "<div class=\"place\" translate=\"no\">" & PLACE_SAMPLE.path & "</div>"
        # Names stand in no table of words.
    check page.count("<title>" & PLACE_SAMPLE.title.escapedSuite & "</title>") == 1
    check page.count(path) == 1
    check page.find(path) < page.find("<h1 ")


  test "shell holds each mark that server fills once, so server writes text and run once":
    let shell = readFile(PATH_SHELL)
    for mark in MARKS_SERVER: check shell.count(mark) == 1  # comment naming mark is match too

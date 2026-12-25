## Hold that build of tag page fills worked example `alice` of `tools/examples.nim` into real
##     shell `pages/tagger.html`.
##   Suite holds too that build fills text and answer each once, escaped; native build, no store.
##   `tests/browser/suite_page.nim` holds that page shows what build put in.
##   This suite holds which example that is, so page names `alice` and shows `alice`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, unittest]

import ../../tools/examples
from ../../tools/page {.all.} import filledTokens, filledWords
import ../../app/words


const  #  Locate shell, and name example page shows.
  PATH_SHELL = currentSourcePath().parentDir.parentDir.parentDir / "pages" / "tagger.html"
    ## Hold source of page, two above `tests/suites/`.
  NAME_SHOWN = "alice"  ## Hold example shell names in its note, and page must show.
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



suite "Internal: Build of tag page":
  test "build fills worked example `alice` into shell, text and answer, each escaped":
    var indices: seq[int]  # Index of each example of name shell gives; `Example` has no default.
    for k in 0..<EXAMPLES.len:
      if EXAMPLES[k].name == NAME_SHOWN: indices.add k
    check indices.len == 1  # one example of that name
    let
      shell = readFile(PATH_SHELL)
      page = shell.filledWords(LANGUAGE_PAGE).filledTokens("")
    check ("<code>" & NAME_SHOWN & "</code>") in page  # note of page names example shown
    check "@EXAMPLE_" notin page.split("-->", maxsplit = 1)[^1]  # no token left in body
    for k in indices:
      check page.toContent("example-text") == EXAMPLES[k].argument.escapedSuite  # its text
      check page.toContent("example-answer") == EXAMPLES[k].answer.escapedSuite  # its answer


  test "build writes words of each mark into its element or its attribute, escaped":
    const shell = "<p class=\"a\" data-word=\"KeyMenu\" id=\"b\"></p>" &
        "<ul data-word-aria-label=\"MenuFound\"></ul>"
    check shell.filledWords(Language.English) ==
        "<p class=\"a\" data-word=\"KeyMenu\" id=\"b\">this menu</p>" &
        "<ul data-word-aria-label=\"MenuFound\" aria-label=\"Things and acts\"></ul>"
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


  test "shell holds each mark that server fills once, so server writes text and run once":
    let shell = readFile(PATH_SHELL)
    for mark in MARKS_SERVER: check shell.count(mark) == 1  # comment naming mark is match too

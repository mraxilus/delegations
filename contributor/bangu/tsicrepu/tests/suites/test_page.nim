## Hold that build writes words of table into shell of page, and that page can load its files.
##   Native build, no store: `tests/browser/suite_speech.nim` holds that page works with them.
##   Sibling: `rictadni/tests/suites/test_page.nim`, whose laws of words this file takes (II.9).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, unittest]

import ../../app/page/[files, words]
from ../../tools/page {.all.} import escapeMarkup, filledWords, TOKEN_SCRIPT, TOKEN_STYLE


const  #  Locate shell, and fix bounds of host that serves page.
  SHELL = staticRead(
    currentSourcePath().parentDir.parentDir.parentDir / "pages" / "speech.html")
    ## Hold source of page.
  BYTES_FILE_MOST = 32 shl 20  ## Fix most bytes of one file that claude.ai serves beside page.



suite "Internal: Build of page":
  test "build writes words of each mark into its element or its attribute, escaped":
    const shell = "<p class=\"a\" data-word=\"BarTimes\" id=\"b\"></p>" &
        "<ul data-word-aria-label=\"HeardRegion\"></ul>"
    check shell.filledWords(Language.English) ==
        "<p class=\"a\" data-word=\"BarTimes\" id=\"b\">Times</p>" &
        "<ul data-word-aria-label=\"HeardRegion\" aria-label=\"Syllables heard\"></ul>"
    check "[Times longer" in shell.filledWords(Language.English, as_stretched = true)
    check "a&b<c>\"".escapeMarkup == "a&amp;b&lt;c&gt;&quot;"
    expect ValueError:
      discard "<p data-word=\"NoMessage\"></p>".filledWords(Language.English)  # Names no message.
    expect ValueError:
      discard "<p data-word=\"BarTimes\">x</p>".filledWords(Language.English)  # Not empty.


  test "page shows each message that shell names, in language that page names":
    let page = SHELL.filledWords(LANGUAGE_PAGE)
    var count = 0
    for message in Message:  # exhaustive
      if (" data-word=\"" & $message & "\"") in page:
        inc count
        check (">" & message.words(LANGUAGE_PAGE).escapeMarkup & "</") in page
    check count >= 15  # Shell names 17 of them.
    for element in ["<html", "<main class=\"page\""]:  # XIII.6: root, and outermost of project.
      check (element & " lang=\"" & $LANGUAGE_PAGE & "\"") in page


  test "shell holds each token of build once":
    for token in [TOKEN_SCRIPT, TOKEN_STYLE]: check SHELL.count(token) == 1


  test "shell links text of licence that build writes beside page":
    check ("href=\"" & LICENCE & "\"") in SHELL


  test "parts of model follow each other, hold it whole, and are small enough for host":
    var next = 0
    for part in PARTS:
      check part.first == next and part.bytes in 1..BYTES_FILE_MOST
      next = part.first + part.bytes
    check next == BYTES_MODEL
    check BYTES_LIBRARY in 1..BYTES_FILE_MOST

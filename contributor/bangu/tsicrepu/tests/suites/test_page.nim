## Hold that build writes words of table into shell of page, and that page can load its files.
##   Native build, no store: `tests/browser/suite_speech.nim` holds that page works with them.
##   Sibling: `rictadni/tests/suites/test_page.nim`, whose laws of words this file takes (II.9).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, unittest]

import ../../app/page/[files {.all.}, words]
from ../../tools/page {.all.} import escapeMarkup, filledWords, pathPrinted, TOKEN_PATH,
  TOKEN_SCRIPT, TOKEN_STYLE


const  #  Locate shell, and fix bounds of host that serves page.
  SHELL = staticRead(
    currentSourcePath().parentDir.parentDir.parentDir / "pages" / "speech.html")
    ## Hold source of page.
  README = staticRead(currentSourcePath().parentDir.parentDir.parentDir / "README.md")
    ## Hold table of pages, from which koch names each.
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
    for token in [TOKEN_PATH, TOKEN_SCRIPT, TOKEN_STYLE]: check SHELL.count(token) == 1


  test "build takes path of its own page from what koch prints, and none for other title":
    # Fault that it pins: page takes path of home page, which koch prints first.
    const printed = """
Notice of compiler
Delegations › Bangu › tsicrepu
  https://claude.ai/artifact/a
  <nav>home</nav>
Delegations › Bangu › tsicrepu › Lojban speech to text
  https://claude.ai/artifact/b
  <nav>speech</nav>
Delegations › Bangu › tsicrepu › Tale
  https://claude.ai/artifact/c
  <nav>tale</nav>
"""
    check printed.pathPrinted("Lojban speech to text") == "<nav>speech</nav>"
    check printed.pathPrinted("Tale") == "<nav>tale</nav>"
    for title in ["speech to text", "Lojban speech", ""]: check printed.pathPrinted(title) == ""
    check "".pathPrinted("Tale") == ""
    check "a › Tale".pathPrinted("Tale") == ""  # Print stops before path.
    check "a › Tale\n  b\n  \n".pathPrinted("Tale") == ""  # Koch knows no page above it.


  test "table of `README.md` names page by its title, by which build finds its path":
    check ("| [" & Message.PageTitle.words(LANGUAGE_PAGE) & "][speech]") in README


  test "shell holds no address of page, since koch gives each":
    # Fault that it pins: shell held copy of path, which lacked page of domain once that stood.
    check "claude.ai/" notin SHELL


  test "shell links text of licence that build writes beside page":
    check ("href=\"" & LICENCE & "\"") in SHELL


  test "parts of model follow each other, hold it whole, and are small enough for host":
    var next = 0
    for part in PARTS:
      check part.first == next and part.bytes + part.bytes.header.len in 1..BYTES_FILE_MOST
      next = part.first + part.bytes
    check next == BYTES_MODEL


  test "file that holds part of stress is named by text of part, and no other file is":
    # Values are those of authors of hash (http://www.isthe.com/chongo/tech/comp/fnv/).
    const versions = [constructVersion(""), constructVersion("a"), constructVersion("foobar")]
    check versions == ["811c9dc5", "e40c292c", "bf9cf968"]
    const version = constructVersion(TEXT_STRESS)
    for part in PARTS[0..^2]:
      check version notin part.name and part.first + part.bytes <= BYTES_STORE
    check version in PARTS[^1].name


  test "file of part is module of WebAssembly, whose section ends with file":
    for bytes in [0, 1, 121, 122, 127, 128, 16_376, 16_384, PARTS[0].bytes, PARTS[^1].bytes]:
      let header = bytes.header
      check header.startsWith("\0asm\1\0\0\0\0") and header.endsWith("\5model")
      var size, scale = 0  # Read size back, seven bits to byte.
      for letter in header[9..^7]:
        size += (ord(letter) and 127) shl scale
        scale += 7
      check size == "\5model".len + bytes
      check ord(header[^7]) < 128  # Last byte of size says that none follows.


  test "library is small enough for host too":
    check BYTES_LIBRARY in 1..BYTES_FILE_MOST

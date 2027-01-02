## Hold table of words of page, and each routine of message that holds value, to their laws.
##   Compiler refuses missing cell; suite refuses empty one, and message that page never shows.
##   Messages of value are written here by hand, so suite checks them rather than repeats them.
##   Language is one, so no test compares two (`app/page/words.nim`).
##   `tests/browser/suite_speech.nim` holds same messages in page, in Chromium.
##   Sibling: `rictadni/tests/suites/test_words.nim`, whose laws this file takes (II.9).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, unicode, unittest]

import ../../app/page/[files, words]
import ../../src/tsicrepu


const  #  Locate each file that names messages, and fix samples.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir  ## Hold directory of project.
  TEXTS_NAMING = [
    staticRead(ROOT / "app" / "page" / "actions.nim"),
    staticRead(ROOT / "app" / "page" / "shown.nim"),
    staticRead(ROOT / "app" / "page" / "speech.nim"),
    staticRead(ROOT / "app" / "page" / "ways.nim"),
    staticRead(ROOT / "pages" / "speech.html"),
  ]
    ## Hold text of each file of page that names messages.
  LENGTHS_SAMPLED = 200  ## Count lengths of text that stretching is checked at, each from 1.
  PAIRS_SHARING = [(Message.BarTimes, Message.TimesTitle)]
    ## Hold each pair of messages that share words: button that opens panel, and title of panel,
    ##   which stand in two places (XIII.5).


func timesNamed(message: Message): int =
  ## Count places where files of page name message, whole.
  for text in TEXTS_NAMING:
    for name in ["Message." & $message, "=\"" & $message & "\""]:
      var at = text.find(name)
      while at >= 0:
        let after = at + name.len
        if after >= text.len or text[after] notin IdentChars: inc result
        at = text.find(name, after)



suite "Internal: Words of page":
  test "page names each message of table, so table holds no words for nobody":
    for message in Message:  # exhaustive
      checkpoint $message
      check message.timesNamed > 0


  test "words of each message and reason are written as page shows them":
    for language in Language:
      for message in Message:  # exhaustive
        let text = message.words(language)
        checkpoint $message & " in " & $language & ": " & text
        check text.len > 0 and text == text.strip and "  " notin text
        check text.toRunes[0].isUpper
        if ". " in text: check text[^1] == '.'  # last sentence closes too
      for reason in Reason:  # exhaustive
        let text = reason.words(language)
        checkpoint $reason & " in " & $language & ": " & text
        check text.len > 0 and text == text.strip and not text.toRunes[0].isUpper


  test "two messages share words only where each is its own meaning":
    for a in Message:
      for b in Message:  # each pair, exhaustive
        if a < b and a.words(Language.English) == b.words(Language.English):
          checkpoint $a & ", " & $b
          check (a, b) in PAIRS_SHARING


  test "message of value is whole sentence or label, with value as it is given":
    let english = Language.English
    check english.loading(29_999_999, BYTES_MODEL + BYTES_LIBRARY) ==
        "Loading the model: 29 of 146 MB."
    check "146 MB" in Message.HeardBlank.words(english)  # Same size, in words of its own.
    check english.hearing(15, 61) == "Hearing it: 15 of 61 s."
    check english.stress(83) == "Stress: 83%"
    check english.span(1_230, 1_405) == "From 1.23 to 1.41 s"
    check english.share(5) == "5%"
    for (value, text) in [(0.04, "0.0 ms"), (4.26, "4.3 ms"), (99.94, "99.9 ms"),
        (99.96, "100 ms"), (418.4, "418 ms")]:
      check english.milliseconds(value) == text
    check english.speed(2.34) == "It hears 2.3 times as fast as speech."
    check english.speed(0.71) == "It falls behind: it hears at 0.7 times the speed of speech."
    check english.delay(most = 1.96, middle = 1.42) ==
      "The slowest syllable came 2.0 s after its end, and half of them within 1.4 s."


  test "stretched text stands in brackets, and is as long as text of its length can come":
    for length in 1..LENGTHS_SAMPLED:
      let
        text = "é".repeat(length)  # Counted in characters, and never in bytes.
        stretched = text.stretched
        least =
          if length <= 10: 3 * length
          elif length <= 30: 2 * length
          else: (3 * length + 1) div 2
      check stretched.startsWith("[" & text) and stretched.endsWith("]")
      check stretched.runeLen in least .. least + 9  # One filler past it at most, and its bracket.

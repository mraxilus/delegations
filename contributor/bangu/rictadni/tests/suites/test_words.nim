## Hold table of words of tag page, and each routine of message that holds value, to their laws.
##   Compiler refuses missing cell, and `words.nim` refuses empty one at build.
##   Suite holds what neither reads: that page shows each message, how words are written, and
##       plural of each count.
##   Messages of value are written here by hand, so suite checks them rather than repeats them.
##   Language is one, so no test compares two (`words.nim`).
##   `tests/browser/suite_page.nim` holds same messages in page, in Chromium.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, strutils, unicode, unittest]

import ../../app/words


const  #  Locate each file that names messages, and fix samples.
  ROOT = currentSourcePath().parentDir.parentDir.parentDir  ## Hold directory of project.
  TEXTS_NAMING = [
    staticRead(ROOT / "app" / "board_page.nim"),
    staticRead(ROOT / "app" / "keeping.nim"),
    staticRead(ROOT / "app" / "page.nim"),
    staticRead(ROOT / "app" / "profile.nim"),
    staticRead(ROOT / "app" / "settings.nim"),
    staticRead(ROOT / "app" / "settings_page.nim"),
    staticRead(ROOT / "app" / "shown.nim"),
    staticRead(ROOT / "app" / "tagging.nim"),
    staticRead(ROOT / "app" / "trial.nim"),
    staticRead(ROOT / "pages" / "tagger.html"),
  ]
    ## Hold text of each file of page that names messages.
  LENGTHS_SAMPLED = 200  ## Count lengths of text that stretching is checked at, each from 1.
  PAIRS_SHARING = [(Message.BarMenu, Message.MenuRegion)]
    ## Hold each pair of messages that share words: button that opens menu, and panel it opens,
    ##   which stand in two places (XIII.5).
  LUT_LUJVO_BY_COUNT = ["lujvo of 0 words", "lujvo of 1 word", "lujvo of 2 words"]
    ## Hold kind of card for each count of words.
  LUT_KEPT_BY_COUNT = ["Kept 0 gismu.", "Kept 1 gismu.", "Kept 2 gismu."]
    ## Hold status for each count of gismu; English writes gismu alike for one and two.
  LUT_ROUNDS_BY_COUNT = [
    "The slowest of 0 runs, then the middle one.", "The slowest of 1 run, then the middle one.",
    "The slowest of 2 runs, then the middle one.",
  ]
    ## Hold note on table of sizes for each count of runs.


func bare(text: string): string =
  ## Give message without marks of lojban.
  text.multiReplace(($MARKS_LOJBAN[0], ""), ($MARKS_LOJBAN[1], ""))


func timesNamed(message: Message): int =
  ## Count places where files of page name message, whole.
  for text in TEXTS_NAMING:
    for name in ["Message." & $message, "=\"" & $message & "\""]:
      var at = text.find(name)
      while at >= 0:
        let after = at + name.len
        if after >= text.len or text[after] notin IdentChars: inc result
        at = text.find(name, after)



suite "Internal: Words of tag page":
  test "page names each message of table, so table holds no words for nobody":
    for message in Message:  # exhaustive
      checkpoint $message
      check message.timesNamed > 0


  test "words of each message are written as page shows them":
    for message in Message:  # exhaustive
      for language in Language:
        let text = message.words(language)
        checkpoint $message & " in " & $language & ": " & text
        check text == text.strip and "  " notin text  # no space outside, and none doubled
        check text.count('`') mod 2 == 0  # each span of code closes
        for mark in [MARKS_LOJBAN[0], MARKS_LOJBAN[1]]: check mark notin text  # mark takes value
        if text.toRunes[0].isUpper and "." in text: check text[^1] == '.'  # sentence closes


  test "two messages share words only where each is its own meaning":
    for a in Message:
      for b in Message:  # each pair, exhaustive
        if a < b and a.words(Language.English) == b.words(Language.English):
          checkpoint $a & ", " & $b
          check (a, b) in PAIRS_SHARING


  test "message that counts takes plural of its language at zero, one and two":
    for count in 0..2:  # XIII.4; count is whole, so no fraction occurs
      check Language.English.cardLujvo(count) == LUT_LUJVO_BY_COUNT[count]
      check Language.English.statusKept(count) == LUT_KEPT_BY_COUNT[count]
      check Language.English.noteRounds(count) == LUT_ROUNDS_BY_COUNT[count]


  test "message of value is whole sentence or label, with value as it is given":
    let english = Language.English
    check english.percent(5) == "5%"
    check english.tagRemove("cukta").bare == "Remove cukta"
    check english.cardKeep("notes") == "Tag notes"
    check english.cardKeep("") == "Tag this thing"  # thing before it has name
    check english.cardDrop("notes") == "Remove from notes"
    check english.cardSpelled("dat-ny-vei").bare == "spelled dat-ny-vei"
    check english.cardSuggested("wind", some(20)) == "suggested as “wind”, at 20%"
    check english.cardSuggested("wind", none(int)) == "suggested as “wind”"
    check english.cardSuggested("", some(85)) == "suggested at 85%"  # index before gloss was kept
    check english.noticeTags("cukta datnyvei").bare == "Tags now: cukta datnyvei"
    check english.noticeTags("") == "No tag now"  # step can take last tag away
    for (value, text) in [(0, "0"), (999, "999"), (1_000, "1,000"), (10_000, "10,000")]:
      check english.whole(value) == text  # digits in groups of three
    for (ms, text) in [(0.0, "0.0"), (1.24, "1.2"), (99.94, "99.9"), (99.96, "100"),
        (1_234.4, "1,234")]:
      check english.milliseconds(ms) == text  # one digit after its mark, below 100
    check english.cardTag("datni+vreji").bare == "tag datni+vreji"
    check english.cardWritten("datnyvreji").bare == "written datnyvreji"
    check english.splitNamed(1.0, 0.0, 2.24, 1_000.0) ==
        "tagger 1.0, storage 0.0, drawing 2.2, browser 1,000"
    for part in [Message.PartCode, Message.PartStorage, Message.PartElements, Message.PartBrowser]:
      check part.words(english) in english.splitNamed(1.0, 1.0, 1.0, 1.0)  # names of legend
    check english.voiceWhich(["rabbit hole", "rabbit she follows"]) ==
        "Say “take” and a number: 1 rabbit hole, 2 rabbit she follows."
    check english.settingsKey(3, "Foo", "") == "Line 3: this page knows no key `Foo`."
    check english.settingsKey(3, "/", "Slash") ==
        "Line 3: this page knows no key `/`. Write `Slash`."
    check english.settingsMoving(3, "Tab") ==
        "Line 3: `Tab` moves from control to control, so no act can have it."
    check english.settingsSignal(3, "finish") == "Line 3: this page does nothing at `finish`."
    check english.settingsWalking(3, "J") == "Line 3: a field keeps `J` for itself, so the walk " &
        "would end there. It keeps no key as `F2` or `Alt+J`."
    check english.settingsHeld(["next"]) == "This text gives no key to `next`. The key of before " &
        "stays until you close this page."
    check english.settingsHeld(["next", "take"]) == "This text gives no key to `next` and " &
        "`take`. The keys of before stay until you close this page."
    check english.settingsProblem(3, "This takes 1.") == "Line 3: This takes 1."
    check english.statusFailed("no quota") == "Claude gave no answer: no quota"
    check english.statusFailed("") == "Claude gave no answer."
    check english.statusRefused(2) == "Suggester refused to run, with exit 2; report says why."
    check english.statusRuntime("m", "high") ==
        "Asks m at effort high, through your own Claude usage."
    check english.noteArticle("a b").bare == "The sample a b is the article of that name in the " &
        "Lojban Wikipedia, without its headings and markup."
    check english.noteWork("a b", "C, by d, https://e.org/").bare == "The sample a b is this " &
        "translation, without most of its punctuation, as quotation marks and brackets: C, by d, " &
        "https://e.org/."
    check english.noteRevision(113_344) == "revision 113344"  # name of revision, so no groups
    check english.noteModels("a", "high", "b", "low").startsWith(
        "This page asks `a` at effort `high`, where `suggester` asks `b` at effort `low` with")


  test "lojban of message stands between its marks, and nothing else does":
    for text in [
      Language.English.tagRemove("cukta"),
      Language.English.cardSpelled("cukta"),
      Language.English.noticeTags("cukta"),
      Language.English.cardTag("cukta"),
      Language.English.cardWritten("cukta"),
      Language.English.noteArticle("cukta"),
      Language.English.noteWork("cukta", "a, b"),
    ]:
      let spans = text.split({MARKS_LOJBAN[0], MARKS_LOJBAN[1]})
      check spans.len == 3 and spans[1] == "cukta"  # words, lojban, words
      check text.find(MARKS_LOJBAN[0]) < text.find(MARKS_LOJBAN[1])  # opens, then closes


  test "value that holds marks of lojban loses them, so each mark of message is its own":
    # Review finding 12 of #1713: name `a\x0Eb\x0Fc` showed `b` as lojban.
    const text_marked = "a" & MARKS_LOJBAN[0] & "b" & MARKS_LOJBAN[1] & "c"
    for text in [
      Language.English.tagRemove(text_marked),
      Language.English.cardTag(text_marked),
      Language.English.noticeTags(text_marked),
    ]:
      let spans = text.split({MARKS_LOJBAN[0], MARKS_LOJBAN[1]})
      check spans.len == 3 and spans[1] == "abc"
    for text in [
      Language.English.cardKeep(text_marked),
      Language.English.cardDrop(text_marked),
      Language.English.statusFailed(text_marked),
      Language.English.statusRuntime(text_marked, text_marked),
      Language.English.noteModels(text_marked, text_marked, text_marked, text_marked),
    ]:
      check text == text.bare and "abc" in text  # value stays, and no mark does


  test "markup escapes each character of HTML, and shows span between backticks as code":
    check "a `b` c".toMarkup == "a <code>b</code> c"
    check "`a<b`&\"c\"".toMarkup == "<code>a&lt;b</code>&amp;&quot;c&quot;"
    check "".toMarkup == ""


  test "stretched text stands in brackets, and is as long as text of its length can come":
    for length in 1..LENGTHS_SAMPLED:
      let
        text = "é".repeat(length)  # counted in characters, and never in bytes
        stretched = text.stretched
        least =
          if length <= 10: 3 * length
          elif length <= 30: 2 * length
          else: (3 * length + 1) div 2
      check stretched.startsWith("[" & text) and stretched.endsWith("]")  # words stay whole
      check stretched.runeLen >= least  # growth that `GUIDE.md`, How to show words, gives
      check stretched.runeLen <= least + 9  # one filler past it at most, and its bracket

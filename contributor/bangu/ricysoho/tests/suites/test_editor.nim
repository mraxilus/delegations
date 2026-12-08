## cipra lo cmene .e lo batke .e lo cmene be lo stuzi vu'o pe le papri pe lo nu ciska to
##     `editor.nim` toi
##   .i ro jbocme be pa stuzi cu se tcidu ta'i le genturfa'i gi'e zvati le stuzi poi ke'a cmene
##       ke'a to `CLL 9.4` toi

{.experimental: "strictFuncs".}

import std/[options, random, sequtils, strutils, unittest]

import ../../src/browser/editor
import ../../src/ricysoho/[grammar, layers, places, prose, selmaho]
from ../../src/ricysoho/tanru import Reading, Refusal, readWord


const  # lo stodi pe le cipra pe le papri
  NAMES_KLAMA = ["le klama", "le se klama", "le te klama", "le ve klama", "le xe klama"]
    ## lo jbocme be ro stuzi be zo klama to `CLL 9.4` toi
  RESERVED = ["KeyB", "KeyD", "KeyE", "KeyF", "KeyH", "KeyS", "KeyT", "KeyV"]
    ## lo batke poi lo samtci poi jarco lo papri cu pilno ke'a sepi'o `Alt`
  FILLED_ENGLISH = "fills x1 of se klama, x2 of klama, the destination"
    ## le stuzi pe lu la bastn. li'u ne'i lu la bastn. cu se klama mi li'u to `CLL 9.18` toi
  FILLED_LOJBAN = "le pamoi stuzi be lu se klama li'u · le se klama"
    ## le stuzi pe lu la bastn. li'u ta'i la lojban.
  DIGITS_LOJBAN = ["no", "pa", "re", "ci", "vo", "mu", "xa", "ze", "bi", "so"]
    ## lo cmavo be `PA` pe ro lerfu pe `0` bi'o `9` to `CLL 18.2` toi
  PLACE_MOST = 12  ## lo traji stuzi .e lo traji namcu poi le cipra cu cipra ke'a
  NAMES = [none(string), some("destination")]  ## lo glico cmene poi le cipra cu cipra ke'a
  EXAMPLE_LEAD = "a word such as "  ## le selci'a poi lidne lo mupli be lo cmavo ne'i `examples`
  TEXT_PROBLEM = "lo mlatu cu cu klama"
    ## le selci'a pe le cimoi pixra pe le pixra be le papri
    ##   .i le gerna cu sisti bu'u le remoi valsi po'u zo cu
  SEED_SCROLL = 1186  ## lo tsiju be lo cunso stuzi be lo valsi .e lo karda
  COUNT_SCROLL = 1000  ## lo klani be lo cunso stuzi poi le cipra cu cipra ke'a
  COUNT_SCROLLED_LEAST = 300
    ## lo traji cmalu klani be lo cunso stuzi poi le papri cu muvdu ke'a to `IX.3` toi


func readOrdinal(text: string): Option[int] =
  ## le namcu pe le cmavo be `MOI` poi lidne zo stuzi ne'i `text`
  ##   .i dunda no da va'o lo nu `text` cu vasru no cmavo be `MOI`
  let at = text.find("moi stuzi")
  if at < 0: return none(int)
  var
    words = text[0 ..< at].splitWhitespace[^1]
    number = 0
  while words.len >= 2:
    let digit = DIGITS_LOJBAN.find(words[0 ..< 2])
    if digit < 0: return none(int)
    number = number * 10 + digit
    words = words[2 .. ^1]
  if words.len == 0: some(number) else: none(int)


suite "Chapter 9":
  test "Section 9.4":
    for place, name in NAMES_KLAMA:
      check described("klama", place + 1) == some(name)  # `CLL 9.4`
      let reading = (name & " cu barda").readTextMarked
      checkpoint name & " cu barda"
      check reading.toPlaces.anyIt(reading.occurrences[it.head].text == "klama" and
          it.basis == Basis.Description and it.place == place + 1)  # `CLL 9.4`
    check described("klama", 6).isNone  # `CLL 9.4` cusku le mu cmavo be `SE` po'o
    check described("", 1).isNone


suite "Internal: Editor":
  test "Each label has text in both languages, and the two differ":
    for label in Caption:
      checkpoint $label
      check CAPTIONS[label][Language.English].len > 0
      check CAPTIONS[label][Language.Lojban].len > 0
      check CAPTIONS[label][Language.English] != CAPTIONS[label][Language.Lojban]

  test "Each action has its own key, which no browser takes and no symbol of one system names":
    for action in Action:
      let shortcut = SHORTCUTS[action]
      checkpoint $action & ": " & shortcut.shown
      check Action.toSeq.countIt(SHORTCUTS[it].code == shortcut.code and
          SHORTCUTS[it].is_alt == shortcut.is_alt) == 1
      check not (shortcut.is_alt and shortcut.code in RESERVED)
      check (if shortcut.is_alt: shortcut.shown.startsWith("Alt+")
          else: shortcut.shown in ["Esc", "/"])
      check "⌘" notin shortcut.shown and "⌥" notin shortcut.shown
      check (if shortcut.is_alt: ariaKeys(action).startsWith("Alt+")
          else: ariaKeys(action) in ["Escape", "/"])
      check ariaKeys(action).allCharsInSet(Letters + {'+', '/'})
      check isShortcut(action, shortcut.code, shortcut.is_alt, false, false)
      check not isShortcut(action, shortcut.code, shortcut.is_alt, true, false)
      check not isShortcut(action, shortcut.code, shortcut.is_alt, false, true)

  test "Place takes its number in converted selbri, then its English or Lojban name in brivla, " &
      "and each part stands alone":
    # le namcu cu namcu le stuzi be lu se klama li'u to `D3 b` toi
    #   .i le cmene cu cmene le stuzi be zo klama
    check labeled(Language.English, 1, 2, "klama", some("destination")) ==
        "x1 destination"  # `CLL 9.18`
    check labeled(Language.Lojban, 1, 2, "klama", some("destination")) ==
        "x1 le se klama"  # `CLL 9.18`
    for language in Language:
      for position in 1 .. PLACE_MOST:
        for place in 1 .. PLACE_MOST:
          for name in NAMES:
            let
              word = if language == Language.English: name else: described("klama", place)
              label = labeled(language, position, place, "klama", name)
            checkpoint $language & " x" & $position & " of x" & $place & ": " & label
            check label == "x" & $position & (if word.isSome: " " & word.get else: "")
            check numbered(position) == "x" & $position  # `#1186`
            check called(language, place, "klama", name) == word  # `#1186`

  test "Sumti names its place in converted selbri, then in brivla, in both languages":
    check filled(Language.English, 1, 2, "se klama", "klama", some("destination")) ==
        FILLED_ENGLISH  # `CLL 9.18`
    check filled(Language.Lojban, 1, 2, "se klama", "klama", some("destination")) ==
        FILLED_LOJBAN  # `CLL 9.18`
    for position in 1 .. PLACE_MOST:
      for place in 1 .. PLACE_MOST:
        for unit in ["klama", "se klama"]:
          for name in NAMES:
            let
              english = filled(Language.English, position, place, unit, "klama", name)
              lojban = filled(Language.Lojban, position, place, unit, "klama", name)
            checkpoint english & " / " & lojban
            check english.startsWith("fills x" & $position & " of " & unit)
            check (", x" & $place & " of klama") in english == (unit != "klama")
            check english.endsWith(", the destination") == name.isSome
            check lojban.readOrdinal == some(position)
            check (" be zo klama" in lojban) == (unit == "klama")
            check (" be lu " & unit & " li'u" in lojban) == (unit != "klama")
            check lojban.endsWith(" · " & described("klama", place).get("")) ==
                described("klama", place).isSome
    check filled(Language.English, 2, 2, "klama", "klama", none(string)) == "fills x2 of klama"
    check filled(Language.Lojban, 12, 12, "zbasai", "zbasai", none(string)) ==
        "le paremoi stuzi be zo zbasai"

  test "Tag of place puts its sumti in the place it names, in both languages":
    check tagged(Language.English, "fi", "lo zarci", 3, "klama", some("origin")) ==
        "fi puts lo zarci in place 3 of klama: the origin."  # `CLL 9.3`
    check tagged(Language.Lojban, "fi", "lo zarci", 3, "klama", some("origin")) ==
        "zo fi punji lu lo zarci li'u le cimoi stuzi be zo klama"
    check tagged(Language.Lojban, "fe", "do", 2, "se klama", none(string)) ==
        "zo fe punji lu do li'u le remoi stuzi be lu se klama li'u"  # `CLL 9.18`
    for position in 1 .. PLACE_MOST:
      for name in NAMES:
        let
          english = tagged(Language.English, "fi", "lo zarci", position, "klama", name)
          lojban = tagged(Language.Lojban, "fi", "lo zarci", position, "klama", name)
        checkpoint english & " / " & lojban
        check english.startsWith("fi puts lo zarci in place " & $position & " of klama")
        check english.endsWith(": the destination.") == name.isSome
        check lojban.readOrdinal == some(position)

  test "Status counts words, bridi, nodes and bars, after refusals and stop, in both languages":
    for language in Language:
      for refused in [0, 3]:
        for stop in [none(int), some(6)]:
          let parts = statusLine(language, 4, 1, 9, 5, refused, stop).split(" · ")
          checkpoint $language & " " & $refused & " " & $stop
          check parts.len == 4 + ord(refused > 0) + ord(stop.isSome)
          check parts[^4].startsWith("4 ") and parts[^1].startsWith("5 ")
          check stop.isNone or parts[0].contains("7")
    check statusLine(Language.English, 4, 1, 9, 5, 0, none(int)) ==
        "4 words · 1 bridi · 9 nodes · 5 bars"
    check statusLine(Language.Lojban, 4, 1, 9, 5, 1, some(6)) ==
        "le gerna cu sisti bu'u le 7moi lerfu · 1 valsi cu srera · 4 valsi · 1 bridi · " &
        "9 jgena · 5 linji"

  test "Word between top bar and sheet stays, and other word scrolls to 72 px under top":
    check scrollAbove(100, 130, 400).isNone
    check scrollAbove(64, 384, 400).isNone
    check scrollAbove(500, 530, 400) == some(428.0)
    check scrollAbove(380, 400, 400) == some(308.0)
    check scrollAbove(30, 60, 400) == some(-42.0)
    check scrollAbove(63, 90, 400) == some(-9.0)


  test "Each word that scrolls reaches one line above sheet and stays, over random places":
    # ro valsi cu cmalu
    #   .i ro karda cu dizlo
    #   .i se ki'u bo ro valsi cu ka'e zvati le gapru be le karda
    #   .i ro stuzi cu mulno namcu
    #   .i se ki'u bo le cipra cu ka'e kancu lo du'u dunli
    var
      rng = initRand(SEED_SCROLL)
      lines: seq[float]
    for k in 0 ..< COUNT_SCROLL:
      let
        top = float(rng.rand(-200 .. 900))
        bottom = top + float(rng.rand(16 .. 40))
        sheet = float(rng.rand(300 .. 700))
        shift = scrollAbove(top, bottom, sheet)
      checkpoint $(top, bottom, sheet)
      if shift.isNone:
        check scrollAbove(top, bottom, sheet + float(rng.rand(0 .. 300))).isNone
        continue
      lines.add top - shift.get
      check scrollAbove(top - shift.get, bottom - shift.get, sheet).isNone
    check lines.len >= COUNT_SCROLLED_LEAST
    check lines.allIt(it == lines[0])


  test "Word class of card writes brivla and cmene as words, and keeps each selma'o in capitals":
    check wordClass("BRIVLA") == "brivla"
    check wordClass("CMENE") == "cmene"
    check wordClass("KOhA") == "KOhA"
    check wordClass("LE") == "LE"


  test "Each group of words has a name in both languages, and no two groups share one":
    for language in Language:
      let names = Group.toSeq.mapIt(KINDS[it][language])
      checkpoint $language
      check names.allIt(it.len > 0)
      check names.deduplicate.len == names.len

  test "Each category of bar has a plain name in both languages, and no two share one":
    for language in Language:
      let names = Category.toSeq.mapIt(PLAINS[it][language])
      checkpoint $language
      check names.allIt(it.len > 0)
      check names.deduplicate.len == names.len

  test "Converted selbri takes its SE words in order, then its brivla as spoken":
    check selbri("klama", []) == "klama"
    check selbri("klama", [2]) == "se klama"  # `CLL 9.4`
    check selbri("klama", [2, 3]) == "se te klama"  # `CLL 9.4`
    for conversion in 2 .. 5:
      checkpoint $conversion
      check selbri("klama", [conversion]).splitWhitespace.len == 2
      check selbri("klama", [conversion]).endsWith(" klama")

  test "Place in box names its number in converted selbri, and that selbri, in both languages":
    check ofSelbri(Language.English, 1, "barda") == "x1 of barda"
    check ofSelbri(Language.Lojban, 1, "barda") == "le pamoi stuzi be zo barda"
    check ofSelbri(Language.English, 1, "se klama") == "x1 of se klama"  # `#1186`
    check ofSelbri(Language.Lojban, 1, "se klama") ==
        "le pamoi stuzi be lu se klama li'u"  # `#1186`
    for position in 1 .. PLACE_MOST:
      for unit in ["klama", "se klama"]:
        checkpoint $position & " " & unit
        check ofSelbri(Language.English, position, unit) ==
            "x" & $position & " of " & unit
        check ofSelbri(Language.Lojban, position, unit).readOrdinal == some(position)
        check ofSelbri(Language.Lojban, position, unit).endsWith(" be zo klama") ==
            (unit == "klama")

  test "Summary counts sentences and problems, in both languages":
    check summaryLine(Language.English, 4, 0) == "4 sentences · no problems"
    check summaryLine(Language.English, 1, 1) == "1 sentence · 1 problem"
    check summaryLine(Language.English, 2, 3) == "2 sentences · 3 problems"
    check summaryLine(Language.Lojban, 4, 0) == "4 jufra · no srera"
    check summaryLine(Language.Lojban, 2, 3) == "2 jufra · 3 srera"
    for language in Language:
      for sentences in 0 .. 3:
        for problems in 0 .. 3:
          let parts = summaryLine(language, sentences, problems).split(" · ")
          checkpoint $language & " " & $sentences & " " & $problems
          check parts.len == 2 and parts[0].startsWith($sentences & " ")
          check parts[1].startsWith(if problems == 0: "no " else: $problems & " ")

  test "Count of problems takes its plural in English, and Lojban counts bare":
    check problemsLine(Language.English, 1) == "1 problem"
    check problemsLine(Language.English, 2) == "2 problems"
    check problemsLine(Language.Lojban, 1) == "1 srera"
    check problemsLine(Language.Lojban, 2) == "2 srera"

  test "Title and button of problem name its word, and Lojban quotes no refused text":
    check problemTitle(Language.English, "cu", false) == "This cu has no place here"
    check problemTitle(Language.Lojban, "cu", false) == "zo cu na mapti le stuzi"
    check problemTitle(Language.English, "xyzzq", true) == "xyzzq is not a Lojban word"
    check removeLabel(Language.English, "cu", false) == "Remove this cu"
    check removeLabel(Language.Lojban, "cu", false) == "vimcu zo cu"
    check "xyzzq" notin problemTitle(Language.Lojban, "xyzzq", true)
    check "xyzzq" notin removeLabel(Language.Lojban, "xyzzq", true)

  test "Each refusal has a plain reason in both languages, and only quotation and fa'o pass":
    for refusal in Refusal:
      checkpoint $refusal
      check REFUSALS[refusal][Language.English].endsWith(".")
      check REFUSALS[refusal][Language.Lojban].len > 0
      check REFUSALS.toSeq.countIt(it[Language.English] ==
          REFUSALS[refusal][Language.English]) == 1
    check Refusal.toSeq.filterIt(not it.isProblem) == @[Refusal.Foreign, Refusal.Faho]

  test "Example of each selma'o reads as a cmavo of that selma'o, by its name":
    for selmaho in Selmaho:
      let text = examples(Language.English, [$selmaho])
      checkpoint $selmaho & ": " & text
      check text.startsWith(EXAMPLE_LEAD)
      let reading = text[EXAMPLE_LEAD.len .. ^1].readWord
      check reading.is_word and reading.selmaho == some(selmaho)

  test "Examples put brivla and names first, then cmavo by group, and stop at five":
    check examples(Language.English, ["SE", "PU", "NA", "BRIVLA", "GOhA", "JAI", "ME", "NUhA",
        "COI"]) == "a brivla, or a word such as go'a, jai, me, nu'a, se …"
    check examples(Language.English, ["LE", "CMENE"]) == "a name, or a word such as le"
    check examples(Language.English, ["BRIVLA"]) == "a brivla"
    check examples(Language.English, ["KOhA", "CMENE", "BRIVLA"]) ==
        "a brivla, a name, or a word such as ko'a"
    check examples(Language.Lojban, ["SE", "BRIVLA"]) == "lo brivla .a zo se"

  test "Plain name of rule follows its kind, with its article in English":
    check plain(Language.English, "bridi-tail") == some("a predicate")
    check plain(Language.English, "sumti-6") == some("an argument")
    check plain(Language.Lojban, "sumti-6") == some("sumti")
    check plain(Language.English, "sumti-tail") == none(string)

  test "Waited and unfinished lines name each plain rule once, then words parser can read":
    check waitedLine(Language.English, ["bridi-tail"], ["BRIVLA", "SE"]) ==
        "a predicate: a brivla, or a word such as se"
    check waitedLine(Language.English, ["sumti-tail"], ["BRIVLA"]) == "a brivla"
    check waitedLine(Language.English, ["bridi-tail", "bridi-tail-1"], ["SE"]) ==
        "a predicate: a word such as se"
    check unfinishedLine(Language.English, "le", "sumti-6", ["sumti-tail"], ["BRIVLA"]) ==
        "Unfinished: le starts an argument and waits for a brivla."
    check unfinishedLine(Language.English, "lo", "sentence", ["bridi-tail"], ["BAI", "SE", "GOhA",
        "JAI", "ME", "NUhA"]) ==
        "Unfinished: lo starts a sentence and waits for a predicate: a word such as go'a, jai, " &
        "me, nu'a, se …"
    check unfinishedLine(Language.Lojban, "le", "sumti-6", ["sumti-tail"], ["BRIVLA"]) ==
        "na mulno: zo le cfagau lo sumti gi'e denpa lo brivla"

  test "Problem of mock-up screen 3 waits for predicate, and raw line names word and rule":
    let stop = TEXT_PROBLEM.readTextMarked.tree.stop
    check stop.isSome
    let expected = stop.get.expected.mapIt($it)
    check stop.get.wanted == @["bridi-tail"]
    check waitedLine(Language.English, stop.get.wanted, expected) ==
        "a predicate: a brivla, or a word such as go'a, jai, me, nu'a, se …"
    check rawLine(some("cu"), stop.get.wanted, "sentence") ==
        "srera · cu · nitcu bridi-tail · ne'i sentence"
    check rawLine(none(string), ["sumti-tail"], "sumti-6") ==
        "na mulno · nitcu sumti-tail · ne'i sumti-6"
    check rawLine(some("cu"), [], "sentence") == "srera · cu · ne'i sentence"

  test "Row of word in text names its sentence, phrase and place, in both languages":
    check asPlace(Language.English, 3, 3, "klama", "klama", some("origin")) ==
        "as x3 of klama: the origin"
    check asPlace(Language.English, 1, 1, "barda", "barda", none(string)) == "as x1 of barda"
    check asPlace(Language.Lojban, 2, 2, "klama", "klama", some("destination")) ==
        "le remoi stuzi be zo klama · le se klama"
    check asPlace(Language.English, 1, 2, "se klama", "klama", some("destination")) ==
        "as x1 of se klama: the destination"  # `#1186`
    check asPlace(Language.Lojban, 1, 2, "se klama", "klama", some("destination")) ==
        "le pamoi stuzi be lu se klama li'u · le se klama"  # `#1186`
    for position in 1 .. PLACE_MOST:
      for place in 1 .. PLACE_MOST:
        for unit in ["klama", "se klama"]:
          let
            english = asPlace(Language.English, position, place, unit, "klama", none(string))
            lojban = asPlace(Language.Lojban, position, place, unit, "klama", none(string))
          checkpoint english & " / " & lojban
          check english == "as x" & $position & " of " & unit
          check lojban.readOrdinal == some(position)
          check ("lu " & unit & " li'u") in lojban == (unit != "klama")
    check foundLine(Language.English, 3, "fi lo zarci", "as x3 of klama: the origin") ==
        "In this text: sentence 3, in fi lo zarci, as x3 of klama: the origin"
    check foundLine(Language.English, 2, "", "") == "In this text: sentence 2"
    check foundLine(Language.Lojban, 1, "lo zarci", "") ==
        "ne'i le se ciska: le pamoi jufra · lu lo zarci li'u"

  test "Interlinear gloss sets each word over its gloss, and a blank line between sentences":
    check interlinear([@[("mi", "I"), ("klama", "come")], @[("coi", "hello")]]) ==
        "mi klama\nI  come\n\ncoi\nhello"
    check interlinear([@[("lo", "the"), ("zarci", "market")]]) == "lo  zarci\nthe market"
    for (word, gloss) in [("mi", "I"), ("zarci", "market"), ("ko'a", "")]:
      let lines = interlinear([@[(word, gloss), ("klama", "come")]]).splitLines
      check lines[0].find("klama") == lines[1].find("come")

  test "Search matches part of a label in any case, and empty search matches each label":
    check isMatch("Copy as NIF", "nif")
    check isMatch("Copy as NIF", "  ")
    check not isMatch("Copy as NIF", "gloss")

  test "Bridi gives its own places by order, tag and link, and no others":
    check Basis.toSeq.filterIt(it.isBridiPlace) == @[Basis.Order, Basis.Tag, Basis.Linked]
    check isBridiPlace(ord(Basis.Tag))
    check not isBridiPlace(ord(Basis.Clause))
    check not isBridiPlace(-1)

  test "Key takes its name for assistive technology, and code of language takes its language":
    check ariaKeys(Action.Wider) == "Alt+ArrowUp"
    check ariaKeys(Action.Meaning) == "Alt+M"
    check ariaKeys(Action.Close) == "Escape"
    check ariaKeys(Action.Palette) == "/"
    check toLanguage("jbo") == Language.Lojban
    check toLanguage("en") == Language.English

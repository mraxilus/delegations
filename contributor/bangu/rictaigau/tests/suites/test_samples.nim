## cipra le mupli pe le papri pe lo nu ciska to `#1382` toi
##   .i le genturfa'i cu tcidu ro valsi pe ro mupli
##   .i le re cmalu mupli cu du le re xe fanva poi `D2 a` cuxna ke'a
##   .i pa mupli cu du `citri lo glibau` to `#1382D5 b` toi
##   .i le notci pe ri cu cusku le terga'i .e le citri .e le crujva be ri
##   .i le selfi'i pe `Alice` cu se tcidu va'o lo nu le stopapri cu zvati to `#1382D7` toi
##
## ni'o le papri na selra'e `delegations` to `D3 a` pe `#819` toi
##   .i lo minde po'u `nim r tools/build.nim translations` cpacu le papri gi'e punji le papri fi
##       `build/translations/`
##   .i le cipskami noi cpacu no papri cu zukte ta'i le mintu to `Article IX.9` toi

{.experimental: "strictFuncs".}

import std/[options, os, sequtils, strutils, unittest]

import ricysoho/[layers, prose, samples]
import ricysoho/samples/citri_lo_glibau

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tools/translations
import ../../src/browser/[editor, sentences]
import ../../tools/page


const  # lo stodi pe le cipra pe lo mupli
  ROOT = currentSourcePath().parentDir.parentDir.parentDir
    ## le vi selgu'a noi le papri cu cnita ke'a
  NAME_ALICE = "la .alis."  ## le cmene be le batke pe `Alice`
  COUNTS_ALICE = (paragraphs: 811, stopped: 62)
    ## lo klani be lo ju'agri pe `Alice` .e lo ju'agri poi le gerna cu sisti bu'u ke'a
    ##   .i le gerna na sisti bu'u 749 ju'agri to `#1382D6 b` toi
    ##   .i pa srera poi zvati pa nenri selci'a cu se kancu ji'a to `stopFirst` toi
  COUNTS_SHORT = [("la .gendlin.", 90), ("la .kits.", 219)]
    ## lo cmene be ro cmalu mupli be'o jo'u lo te kancu be lo valsi to `D2 a` pe `#1382` toi
  TALE = (title: "cicyractu .e cakyrespa", words: 574, paragraphs: 8)
    ## le cmene .e le te kancu be lo valsi .e le te kancu be lo ju'agri pe le lisri poi le papri cu
    ##     jarco ke'a ca lo nu cfari
  ARTICLE = (title: "citri lo glibau", count: 1797)
    ## le cmene .e le te kancu be lo valsi pe le prosa poi mupli to `#1382D5 b` toi
  PATH_NOTICE = currentSourcePath.parentDir / ".." / ".." / "dependencies" / "ricysoho" /
      "contributor" / "bangu" / "ricysoho" / "src" / "ricysoho" / "samples" / "NOTICE.md"
    ## le judri be le notci be le prosa poi mupli
    ##   .i `ricysoho` cu ralte le mupli .e le notci to `#1605` toi
  WORDS_NEEDED = ["xu", "ko", "se", "te", "ve", "xe"]
    ## lo cmavo poi le papri cu cmene pa jufra .a pa stuzi ja'i ke'a
    ##   .i zo xu cu sinxa pa preti
    ##   .i zo ko cu sinxa pa minde
    ##   .i lo drata cu galfi le stuzi be lo sumti
  WORD_BOOK = "fi'o"  ## le cmavo poi le selfi'i po'o cu vasru ke'a gi'e zbasu pa tcita
  TEXT_JOINED = TEXT_ARTICLE.split("\n\n").mapIt(it.splitWhitespace.join(" ")).join("\n")
    ## le prosa poi mupli gi'e vasru pa ju'agri po'o
    ##   .i lo cipra pe le papri cu nitcu pa clani ju'agri
    ##   .i `TEXT_WHOLE` pe `browser/samples.nim` cu mintu
  LENGTH_LONG = 1100
    ## le traji klani be lo lerfu be pa ju'agri poi le gunka cu tcidu ke'a ta'i lo mulno
    ##     to `LENGTH_WHOLE_MOST` pe `text_layers.nim` toi
  WORDS_VIEW_MOST = 100
    ## le traji klani be lo valsi poi pa se viska cu vasru ke'a
  COUNT_REFUSED_LEAST = 20
    ## le traji cmalu klani be lo valsi poi le selfi'i cu vasru ke'a gi'e na se curmi



func wordsSpelled(text: string): seq[string] =
  ## dunda ro valsi be `text` ta'i lo cmalu lerfu gi'e vimcu ro sinxa be lo denpa
  text.toLowerAscii.splitWhitespace.mapIt(it.strip(chars = {'.'}))



suite "Internal: Samples":
  test "Each sample reads whole, with no word refused":
    for (name, text) in SAMPLES:
      let reading = text.readTextMarked
      checkpoint name
      check reading.tree.stop.isNone  # `#1382`
      check reading.occurrences.allIt(it.reading.is_word)  # `#1382`


  test "Each paragraph of each sample of page reads alone with no stop, and page joins two only " &
      "where a bar of parser holds words of both":
    check SAMPLES_SHOWN.mapIt(it[0]) == SAMPLES.mapIt(it[0])
    for k, (name, shown) in SAMPLES_SHOWN:
      checkpoint name
      for range in shown.toParagraphs:
        check shown[range].readTextMarked.tree.stopFirst.isNone  # `#1277D4`
      let
        text = SAMPLES[k][1]
        reading = text.readTextMarked
        bars = reading.toLayers.bars
      var
        joined = text.split("\n\n")[0]
        at = joined.len
      for part in text.split("\n\n")[1..^1]:
        let word = reading.occurrences.countIt(it.start < at)
        joined.add (if bars.anyIt(it.first < word and word <= it.last): "\n" else: "\n\n") & part
        at += 2 + part.len
      check shown == joined  # `#1277D4`
    check TEXT_TALE in SAMPLES_SHOWN.mapIt(it[1])


  test "Short samples hold the two translations that #1382D2 a chose, by count of words":
    for (name, count) in COUNTS_SHORT:
      let found = SAMPLES.filterIt(it[0] == name)
      checkpoint name
      check found.len == 1  # `#1382D2 a`
      if found.len == 1: check found[0][1].readTextMarked.occurrences.len == count  # `#1382D2 a`


  test "Tale of hare and tortoise is whole by count of words and paragraphs, and says that " &
      "tortoise walks and that children listen":
    let found = SAMPLES.filterIt(it[0] == TALE.title)
    check found.len == 1
    if found.len == 1:
      let text = found[0][1]
      check text.readTextMarked.occurrences.len == TALE.words
      check text.count("ni'o") == TALE.paragraphs
      # zo cadli'u se rafsi zo cando
      #   .i zo .a'a cusku lo du'u le cusku po'o cu jundi
      check "ky. judli'u le rufsu" in text and "cadli'u" notin text
      check "ju'i lojbo verba" in text and ".a'a" notin text


  test "Long sample holds article citri lo glibau by count of words, and its notice names its " &
      "revision, history and licence":
    let found = SAMPLES.filterIt(it[0] == ARTICLE.title)
    check TITLE_ARTICLE == ARTICLE.title  # `#1382D5 b`
    check found.len == 1  # `#1382D5 b`
    if found.len == 1:
      check found[0][1].readTextMarked.occurrences.len == ARTICLE.count  # `#1382D5 b`
    let notice = if fileExists(PATH_NOTICE): readFile(PATH_NOTICE) else: ""
    check ("oldid=" & $REVISION_ARTICLE) in notice  # `CC BY-SA 4.0 3(a)(1)(A)(v)`
    check ("curid=" & $PAGE_ARTICLE & "&action=history") in notice  # `CC BY-SA 4.0 3(a)(1)(A)(i)`
    check "CC BY-SA 4.0" in notice  # `CC BY-SA 4.0 3(a)(1)(C)`


  test "Works hold the Alice book whole, where its page is present":
    var paragraphs = none(seq[string])
    for translation in TRANSLATIONS:
      if translation.name == "alis": paragraphs = translation.readTranslation(ROOT)
    # le papri cu na zvati gi'a na mapti le stosni
    #   .i lo minde po'u `translations` cpacu le papri
    if paragraphs.isNone: skip()
    else:
      let found = works(ROOT)
      check found.len == 1  # `#1382D7`
      if found.len == 1:
        check found[0].name == NAME_ALICE  # `#1382D7`
        check found[0].text.split("\n\n") == paragraphs.get  # `#1382D6 b`
        check found[0].source.len > 0  # `#1382D7`


  test "Each paragraph of the Alice book reads alone, and 749 of its 811 paragraphs read with " &
      "no stop":
    let found = works(ROOT)
    if found.len == 0: skip()
    else:
      let paragraphs = found[0].text.toParagraphs
      var stopped = 0
      for range in paragraphs:
        if found[0].text[range].readTextMarked.tree.stopFirst.isSome: inc stopped
      check paragraphs.len == COUNTS_ALICE.paragraphs  # `#1382D6 b`
      check stopped == COUNTS_ALICE.stopped  # `#1382D6 b`


  test "Works are empty, where no page is present":
    check works(ROOT / "build" / "absent").len == 0  # `#819D3 a`



# ro selgu'a cu cipra lo du'u le mupli cu vasru ro da poi vo'a nitcu ke'a to `#1605D5 a` toi
#   .i se ki'u bo pa cenba be pa mupli cu fliba le cipra va'o lo nu le papri cu cirko pa se jarco
suite "Internal: Needs of the editor from the examples":
  test "Tale shows each kind of bar, and each group of words that parser reads":
    var
      categories: set[Category]
      groups: set[Group]
    for range in TEXT_TALE.toParagraphs:
      let reading = TEXT_TALE[range].readTextMarked
      for bar in reading.toLayers.bars: categories.incl bar.category
      for occurrence in reading.occurrences: groups.incl occurrence.reading.toGroup
    check categories == {Category.low .. Category.high} - {Category.Tail}  # `#1605`
    check groups == {Group.low .. Group.high} - {Group.Refused}  # `#1605`


  test "Examples of package hold a question, a command and each place word":
    let words = SAMPLES.mapIt(it[1].wordsSpelled).concat
    for word in WORDS_NEEDED:
      checkpoint word
      check word in words  # `#1605`


  test "Examples hold a text for one view, and one that joins into one long paragraph":
    check SAMPLES.anyIt(it[1].readTextMarked.occurrences.len <= WORDS_VIEW_MOST)  # `#1605`
    check TEXT_JOINED.toParagraphs.len == 1  # `#1605`
    check TEXT_JOINED.len > LENGTH_LONG  # `#1605`


  test "Book holds words that parser refuses, and a tag that fi'o makes":
    let found = works(ROOT)
    if found.len == 0: skip()
    else:
      var count_refused = 0
      for range in found[0].text.toParagraphs:
        count_refused += found[0].text[range].readTextMarked.occurrences.countIt(
          it.reading.toGroup == Group.Refused)
      check count_refused >= COUNT_REFUSED_LEAST  # `#1605`
      check WORD_BOOK in found[0].text.wordsSpelled  # `#1605`

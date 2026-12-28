## cipra ro valsi poi lo papri cu jarco ke'a to `XIII` .e `terms.nim` .e `captions.nim` toi
##   .i ro stuzi be ro liste cu vasru pa selci'a
##   .i le genturfa'i cu tcidu ro lojbo selci'a poi pa liste cu vasru ke'a to `XIII.10` toi
##   .i lo selci'a poi pa fancu cu zbasu ke'a lo namcu cu se karbi po'o

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]

import ../../src/browser/[captions, pace]
import ../../src/ricysoho/[layers, prose, tanru, terms]


const NAMES_ALONE = ["poi", "nu", "be"]
  ## lo cmene be lo klesi poi du lo cmavo poi cfari ri
  ##   .i pa cmavo secau le se jorne be ri cu na mulno jufra


template checkRow(names: array[Language, string]) =
  ## cipra pa porsi be pa liste
  ##   .i `check` pe pa fancu cu rinka no nu pa cipra cu fliba
  ##   .i se ki'u bo ti na fancu
  checkpoint names[Language.English]
  for name in names: check name.strip.len > 0 and name == name.strip  # `XIII.1`
  check names[Language.English] != names[Language.Lojban]  # `XIII.1`
  if names[Language.Lojban] notin NAMES_ALONE:
    check names[Language.Lojban].readText.is_read  # `XIII.10`



suite "Internal: Shown words":
  test "Each cell holds a word, two languages share none, and the parser reads each Lojban one":
    for message in Message: checkRow MESSAGES[message]
    for category in Category: checkRow NAMES_CATEGORY[category]
    for group in Group: checkRow NAMES_GROUP[group]
    for refusal in Refusal: checkRow REASONS_WORD[refusal]
    for refusal in RefusalText: checkRow REASONS_UNIT[refusal]


  test "Reason is a whole sentence in English":
    for refusal in Refusal: check REASONS_WORD[refusal][Language.English].endsWith(".")  # `XIII.3`
    for refusal in RefusalText:
      check REASONS_UNIT[refusal][Language.English].endsWith(".")  # `XIII.3`


  test "Reason of an error is whole sentences, and the parser reads each Lojban one":
    for reason in RefusalText:
      for k in -1 .. Refusal.high.ord:
        let refusal = if k < 0: none(Refusal) else: some(Refusal(k))
        var row: array[Language, string]
        for language in Language: row[language] = language.refused(reason, refusal)
        checkRow row
        check row[Language.English].endsWith(".")  # `XIII.3`
        check row[Language.English].count(". ") <= 1  # `XIII.3`
    for wanted in [newSeq[string](), @["bridi-tail"], @["selbri-4", "terms-1"]]:
      var row: array[Language, string]
      for language in Language: row[language] = language.stopped(wanted)
      checkRow row
      for text in row:
        for rule in wanted: check text.count("`" & rule & "`") == 1  # `XIII.3`
      for language in Language: row[language] = language.ended(wanted)
      checkRow row
      for text in row:
        for rule in wanted: check text.count("`" & rule & "`") == 1  # `XIII.3`
    check Language.English.stopped(["bridi-tail"]) ==
      "This word cannot stand here, but `bridi-tail` can."  # `#1016`
    check Language.English.ended(["sumti-tail", "mex"]) ==
      "After this word, the grammar waits for `sumti-tail` or `mex`."  # `#1016`


  test "Message that counts agrees with its count at none, one and two":
    check Language.English.classes(0) == "0 word classes fit here"  # `XIII.4`
    check Language.English.classes(1) == "1 word class fits here"  # `XIII.4`
    check Language.English.classes(2) == "2 word classes fit here"  # `XIII.4`
    check Language.Lojban.classes(43) == "selma'o poi mapti: 43"  # `XIII.3`
    check Language.English.counted(0, 0) == "0 words, 0 statements"  # `XIII.4`
    check Language.English.counted(1, 1) == "1 word, 1 statement"  # `XIII.4`
    check Language.English.counted(2, 2) == "2 words, 2 statements"  # `XIII.4`
    check Language.Lojban.counted(1, 2) == "valsi: 1 · jufra: 2"  # `XIII.3`
    check Language.English.errors(0) == "0 errors" and Language.English.errors(1) == "1 error"
    check Language.English.errors(2) == "2 errors"  # `XIII.4`
    check Language.Lojban.errors(1) == "srera: 1"  # `XIII.3`
    check Language.English.reading(0) == "Reading: 0%"  # `XIII.4`
    check Language.Lojban.reading(43) == "ca'o tcidu: 43%"  # `XIII.3`


  test "Number and time are written for a person: groups of three, one digit after a small point":
    for (value, text) in [
      (0.0, "0"), (0.3, "0.3"), (1.0, "1"), (9.94, "9.9"), (9.96, "10"), (12.6, "13"),
      (999.4, "999"), (1000.0, "1,000"), (33_106.0, "33,106"), (1_234_567.0, "1,234,567"),
    ]:
      for language in Language: check language.number(value) == text  # `CLL 18.3`
    for (ms, text) in [
      (0.0, "0 ms"), (0.1, "0.1 ms"), (140.0, "140 ms"), (999.4, "999 ms"), (999.7, "1.0 s"),
      (1000.0, "1.0 s"), (53_800.0, "53.8 s"), (99_960.0, "100 s"), (1_234_567.0, "1,235 s"),
    ]:
      for language in Language: check language.duration(ms) == text  # le krapinka pe `duration`


  test "Message that counts timed words agrees with its count at none, one and two":
    for (count, words) in [(1, "<b>1 word.</b>"), (2, "<b>2 words.</b>")]:
      check Language.English.wordsTimed(count, 0.5, 9, "klama", count) == words &
        " The slowest word took <b>9 ms</b>: klama, word " & $count &
        ". The middle one took <b>0.5 ms</b>."  # `XIII.4`
      check Language.Lojban.wordsTimed(count, 0.5, 9, "klama", 3) == "valsi: <b>" & $count &
        "</b> · zmaraitemci: <b>9 ms</b> · masno valsi: klama · namcu: 3 · midju temci: " &
        "<b>0.5 ms</b>"  # `XIII.3`
    check Language.English.textTimed(1, 1, 2, some(500.0), 1, 2, "coi", 1) == "<b>1 word</b> in " &
      "<b>1 statement</b> took <b>2 ms</b>, so 500 words a second. The slowest statement took " &
      "<b>2 ms</b>: coi, statement 1. The middle one took <b>1 ms</b>."  # `XIII.4`
    check Language.English.textTimed(2, 2, 0, none(float), 0, 0, "coi", 2).startsWith(
      "<b>2 words</b> in <b>2 statements</b> took <b>0 ms</b>. The slowest ")  # `XIII.4`
    check Language.Lojban.textTimed(2, 1, 4, some(500.0), 4, 4, "coi", 1) == "valsi: <b>2</b> · " &
      "jufra: <b>1</b> · temci: <b>4 ms</b> · valsi ca pa snidu: 500 · zmaraitemci: " &
      "<b>4 ms</b> · masno jufra: coi · namcu: 1 · midju temci: <b>4 ms</b>"  # `XIII.3`
    check Language.English.statementTimed("coi", 3, 1, 9) ==
      "coi<br>statement 3, 1 word: <b>9 ms</b>"  # `XIII.4`
    check Language.English.statementTimed("coi", 3, 1200, 9) ==
      "coi<br>statement 3, 1,200 words: <b>9 ms</b>"  # `XIII.8`
    check Language.Lojban.statementTimed("coi", 3, 1, 9) ==
      "coi<br>namcu: 3 · valsi: 1 · temci: <b>9 ms</b>"  # `XIII.3`
    check Language.English.pointed(13).endsWith(" to read the slowest of 13 there.")  # `XIII.3`
    check Language.English.resolved(0.1) ==
      "The clock of this browser moves in steps of 0.1 ms."  # `XIII.4`
    check Language.Lojban.resolved(1) == "le temci poi mecrai fi le junla: 1 ms"  # `XIII.3`
    for (step, text) in [(0.005, "0.005"), (0.09999999, "0.1"), (0.02, "0.02"), (16.7, "16.7")]:
      check Language.English.resolved(step).endsWith(" steps of " & text & " ms.")  # `Article IV.5`
    check "1,200 of 1,797 words " in Language.English.late([1200, 3], 1797)  # `XIII.8`
    check Language.English.gathered(1) == "Each bar shows the slowest of 1 word."  # `XIII.4`
    check Language.English.gathered(2) == "Each bar shows the slowest of 2 words."  # `XIII.4`
    for (counts, count, text) in [
      ([0, 0], 1, "0 of 1 word took 92 ms or longer, and 0 took 167 ms or longer."),
      ([1, 0], 2, "1 of 2 words took 92 ms or longer, and 0 took 167 ms or longer."),
      ([2, 1], 2, "2 of 2 words took 92 ms or longer, and 1 took 167 ms or longer."),
    ]: check Language.English.late(counts, count) == text  # `XIII.4`
    check Language.Lojban.late([2, 1], 64) == "valsi: 64 · valsi poi le temci be ke'a na mleca " &
      "le temci be le sutrai tavla: 2 · valsi poi le temci be ke'a na mleca le temci be le " &
      "sutrai ciska: 1"  # `XIII.3`
    check Language.Lojban.gathered(2) == "valsi pe ro linji: 2"  # `XIII.3`


  test "Line of each pace names its person and the time of a word, and the note gives both rates":
    check Language.English.paced(Pace.Speaker) == "Fastest speaker: 92 ms"  # `#1873D1`
    check Language.English.paced(Pace.Typist) == "Fastest typist: 167 ms"  # `#1873D1`
    check Language.Lojban.paced(Pace.Speaker) == "sutrai tavla: 92 ms"  # `XIII.3`
    check Language.Lojban.paced(Pace.Typist) == "sutrai ciska: 167 ms"  # `XIII.3`
    for language in Language:
      for rate in RATES: check $rate in language.rated  # `#1873D2`
      check "Guinness" in language.rated  # `XIII.3`
    var row: array[Language, string]
    for language in Language:
      # le genturfa'i cu tcidu no lerfu pe li 10
      row[language] = language.rated.multiReplace(Pace.toSeq.mapIt(($RATES[it], "pa")))
    checkRow row
    check row[Language.English].endsWith(".")  # `XIII.3`

## cipra ro valsi poi lo papri cu jarco ke'a to `XIII` .e `terms.nim` .e `captions.nim` toi
##   .i ro stuzi be ro liste cu vasru pa selci'a
##   .i le genturfa'i cu tcidu ro lojbo selci'a poi pa liste cu vasru ke'a to `XIII.10` toi
##   .i lo selci'a poi pa fancu cu zbasu ke'a lo namcu cu se karbi po'o

{.experimental: "strictFuncs".}

import std/[strutils, unittest]

import ../../src/browser/captions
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


  test "Message that counts agrees with its count at none, one and two":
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
        " The middle word took <b>0.5 ms</b>. The slowest took <b>9 ms</b>: klama, word " &
        $count & "."  # `XIII.4`
    check Language.English.textTimed(1, 2, 500, 500, 1, 1) == "<b>1 word</b> in <b>2 ms</b>, " &
      "so 500 words a second. The slowest stretch read <b>500 a second</b>: word 1."  # `XIII.4`
    check Language.English.textTimed(2, 4, 500, 500, 1, 2).startsWith("<b>2 words</b> in ")
    check Language.English.textTimed(2, 4, 500, 500, 1, 2).endsWith(": words 1 to 2.")  # `XIII.4`
    check Language.English.resolved(0.1) ==
      "The clock of this browser moves in steps of 0.1 ms."  # `XIII.4`
    check Language.Lojban.resolved(1) == "le temci poi mecrai fi le junla: 1 ms"  # `XIII.3`
    for (step, text) in [(0.005, "0.005"), (0.09999999, "0.1"), (0.02, "0.02"), (16.7, "16.7")]:
      check Language.English.resolved(step).endsWith(" steps of " & text & " ms.")  # `Article IV.5`
    check Language.English.arrives(140) == "next word arrives, 140 ms"  # `XIII.3`
    check Language.Lojban.arrives(140) == "nu le bavla'i valsi cu klama: 140 ms"  # `XIII.3`
    check "1,200 of 1,797 words " in Language.English.late(1200, 1797, 140, true)  # `XIII.8`
    check Language.English.gathered(1) == "Each bar shows the slowest of 1 word."  # `XIII.4`
    check Language.English.gathered(2) == "Each bar shows the slowest of 2 words."  # `XIII.4`
    check Language.English.late(0, 1, 140, true) == "0 of 1 word took 140 ms or longer."
    check Language.English.late(1, 2, 0.5, true) == "1 of 2 words took 0.5 ms or longer."
    check Language.English.late(2, 64, 140, false) ==
      "2 of the last 64 words took 140 ms or longer."  # `XIII.4`
    check Language.Lojban.late(2, 64, 140, false) ==
      "lerci valsi: 2 · romoi valsi: 64 · jimte: 140 ms"  # `XIII.3`
    check Language.Lojban.gathered(2) == "valsi pe ro linji: 2"  # `XIII.3`

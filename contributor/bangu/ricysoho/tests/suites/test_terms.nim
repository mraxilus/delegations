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

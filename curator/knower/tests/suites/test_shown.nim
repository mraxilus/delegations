## Hold words that page of forecasts shows (Article XIII, #2012).
##   Table holds one language, so suite reads its cells, and each sentence that counts at 0, 1
##       and 2.
##   Drive holds that page takes each word from table (`tests/browser/suite_page.nim`).

{.experimental: "strictFuncs".}

import std/[sequtils, strutils, unittest]
import ../../app/shown


const  #  Fix voices that suite speaks in.
  PLAIN = Voice(language: Language.English)  ## Hold voice of page.
  DRESSED = Voice(language: Language.English, is_dressed: true)  ## Hold voice that drive reads.


suite "Internal: Table of words":
  test "each message holds words in each language, and no two messages of one part share them":
    for message in Message:
      for language in Language:
        check Voice(language: language).words(message).strip.len > 0
    let columns = [Message.ColumnGap, Message.ColumnOrder, Message.ColumnRange, Message.ColumnGain]
    check columns.mapIt(PLAIN.words(it)).deduplicate.len == 4


  test "dressed words stand in brackets, three times as long, twice, or half as long again":
    for message in Message:
      let (plain, dressed) = (PLAIN.words(message), DRESSED.words(message))
      check dressed.startsWith("[" & plain) and dressed.endsWith("]")
      let share = (dressed.len - 2) / plain.len
      check share >= (if plain.len <= 10: 3.0 elif plain.len <= 30: 2.0 else: 1.5)



suite "Internal: Values shown":
  test "points carry their sign, and value that rounds to 0 carries none":
    check PLAIN.pointsShown(7.2, 1) == "+7.2" and PLAIN.pointsShown(-7.2, 1) == "\u22127.2"
    check PLAIN.pointsShown(7.6) == "+8" and PLAIN.pointsShown(-0.4) == "0"
    check PLAIN.pointsShown(-0.04, 1) == "0.0" and PLAIN.pointsShown(0) == "0"


  test "counts, shares and days take form of language":
    check PLAIN.countShown(12) == "12" and PLAIN.countShown(1234567) == "1,234,567"
    check PLAIN.percentShown(0.875) == "88%" and PLAIN.pairsShown(0.734) == "73"
    check PLAIN.dayShown("2026-12-01") == "1 December 2026"
    check PLAIN.dayShown("2026-12-01", has_year = false) == "1 Dec"



suite "Internal: Sentences shown":
  test "sentence that counts reads at none, one and two":
    proc counts(claims, ranges, delegates: int): string =
      ## Say counts of page, without its days.
      PLAIN.countsShown(claims, ranges, delegates, "2026-12-01", "2026-12-02").split(',')[0]
    check counts(0, 0, 0) == "0 claims and 0 ranges of 0 delegates"
    check counts(1, 1, 1) == "1 claim and 1 range of 1 delegate"
    check counts(2, 2, 2) == "2 claims and 2 ranges of 2 delegates"

    check PLAIN.fewShown(1, 12, 30).startsWith("1 more delegate has under 30 claims, 12 in all.")
    check PLAIN.fewShown(2, 12, 30).startsWith("2 more delegates have under 30 claims each, 12 in")

    for (points, said) in [(0.4, "about 0 points"), (1.2, "about 1 point less"),
        (2.4, "about 2 points")]:
      check said in PLAIN.marksShown(7, 201, points)

    check "true 60%, 1 claim. " in PLAIN.dotShown(0.5, 0.6, 0.4, 0.7, 1)
    check "true 60%, 2 claims. " in PLAIN.dotShown(0.5, 0.6, 0.4, 0.7, 2)
    check PLAIN.curveShown("pga", 1, 0) == "Curve of pga: 0 of 1 dot outside the bar of luck"
    check PLAIN.curveShown("knoller", 2, 1).contains("1 of 2 dots outside")


  test "each sentence of dressed voice stands in brackets":
    for text in [DRESSED.headline(0.75, 0.82), DRESSED.fewShown(2, 12, 30),
        DRESSED.countsShown(2, 2, 2, "2026-12-01", "2026-12-02"),
        DRESSED.marksShown(7, 201, 3), DRESSED.bandShown("1", "2"),
        DRESSED.dotShown(0.5, 0.6, 0.4, 0.7, 2), DRESSED.curveShown("knoller", 2, 1),
        DRESSED.builtShown("abc")]:
      check text.startsWith("[") and text.endsWith("]")

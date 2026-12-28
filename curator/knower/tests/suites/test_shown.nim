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
  test "each message holds words in each language, and no two messages share them":
    for language in Language:
      let words = toSeq(Message.items).mapIt(Voice(language: language).words(it))
      check words.allIt(it.strip.len > 0)
      check words.deduplicate.len == words.len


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
    proc counts(claims, ranges, roles: int): string =
      ## Say counts of page, without its days.
      PLAIN.countsShown(claims, ranges, roles, "2026-12-01", "2026-12-02").split(',')[0]
    check counts(0, 0, 0) == "0 claims and 0 ranges in 0 roles"
    check counts(1, 1, 1) == "1 claim and 1 range in 1 role"
    check counts(2, 2, 2) == "2 claims and 2 ranges in 2 roles"

    check PLAIN.fewShown(1, 12, 30).startsWith("1 more role has under 30 claims, 12 in all. It")
    check PLAIN.fewShown(2, 12, 30).startsWith("2 more roles have under 30 claims each, 12 in all.")

    check "Of the 1 mark here, 0 have left the grey bar, and luck alone would take about 0." in
      PLAIN.outsideShown(0, 1, 0.2)
    check "Of the 56 marks here, 1 has left the grey bar, and luck alone would take about 4." in
      PLAIN.outsideShown(1, 56, 3.5)

    check PLAIN.weeksShown("", 1).endsWith("Monday. The last week holds 1 claim so far.")
    check PLAIN.weeksShown("2026-11-23", 0) == "Each mark is one week, by its Monday. Ranges of " &
      "90% start in the week of 23 Nov. The last week holds 0 claims so far."

    check PLAIN.rolledShown(1, "1 December 2026").startsWith("1 older claim is folded into sums")
    check PLAIN.rolledShown(1200, "1 December 2026") == "1,200 older claims are folded into sums " &
      "that hold no day and no figure. So this page starts on 1 December 2026."

    for (points, said) in [(0.4, "about 0 points"), (1.2, "about 1 point less"),
        (2.4, "about 2 points")]:
      check said in PLAIN.marksShown(7, 201, points)

    check "true 60%, 1 claim. " in PLAIN.dotShown(0.5, 0.6, 0.4, 0.7, 1)
    check "true 60%, 2 claims. " in PLAIN.dotShown(0.5, 0.6, 0.4, 0.7, 2)
    check PLAIN.curveShown("pga", 1, 0) == "Curve of pga: 0 of 1 mark outside the grey bar"
    check "1 of 2 marks outside" in PLAIN.curveShown("pga", 2, 1)


  test "series of weeks says each one, by its day":
    check PLAIN.weekShown("2026-11-23", "+7", "+5.0", "+9.0") ==
      "Week of 23 Nov: +7, 90% band +5.0 to +9.0"
    check PLAIN.seriesShown("Points off", [("2026-11-23", "+7"), ("2026-11-30", "0")]) ==
      "Points off, week by week: 23 Nov +7, 30 Nov 0"


  test "each sentence of dressed voice stands in brackets":
    for text in [DRESSED.headline(0.75, 0.82), DRESSED.fewShown(2, 12, 30),
        DRESSED.countsShown(2, 2, 2, "2026-12-01", "2026-12-02"),
        DRESSED.marksShown(7, 201, 3), DRESSED.bandShown("1", "2"),
        DRESSED.dotShown(0.5, 0.6, 0.4, 0.7, 2), DRESSED.curveShown("pga", 2, 1),
        DRESSED.outsideShown(1, 2, 0.2), DRESSED.weeksShown("2026-11-23", 2),
        DRESSED.weekShown("2026-11-23", "+7", "+5.0", "+9.0"),
        DRESSED.seriesShown("Points off", [("2026-11-23", "+7")]), DRESSED.rolledShown(2, "x"),
        DRESSED.builtShown("abc")]:
      check text.startsWith("[") and text.endsWith("]")

## Hold words that page of forecasts shows (Article XIII, #2012).
##   Table holds one language, so suite reads its cells, and each sentence that counts at 0, 1
##       and 2.
##   Words that give direction, value or side stand here again, letter for letter.
##     Every other suite reads them from table, so wrong word there agrees with itself.
##     Cost: change of such word changes this suite too.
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


  test "word that gives direction, value or side says right one":
    for (message, words) in {
      Message.LineColours: "If each figure were right, luck alone would keep most marks on their " &
        "grey bars. An orange diamond has its centre off its bar, and a grey ring has a bar too " &
        "long for a clear answer. Above the line, delegates were too careful, and below it too " &
        "sure.",
      Message.AxisSaid: "what the delegate said",
      Message.AxisHeld: "how often it came true",
      Message.UnitCareful: "points too careful",
      Message.UnitSure: "points too sure",
      Message.UnitOrder: "of 100 pairs in the right order",
      Message.UnitRange: "of results inside their range",
      Message.UnitGain: "points of score over the past share",
      Message.MarkGap: "Superforecasters are off by 1 point, and other forecasters by 4.",
      Message.MarkOrder: "A pair is one claim that came true and one of its kind that failed. " &
        "The true one should carry the higher figure. A coin gets 50.",
      Message.MarkRange: "Each range should hold its result 90 times in 100.",
      Message.KeyGood: "good",
      Message.KeyShort: "falls short",
      Message.KeyUnclear: "no clear answer yet",
      Message.KeyBand: "90% band: where the true value most likely lies",
      Message.ColumnGap: "Points off",
      Message.ColumnOrder: "Right order",
      Message.ColumnRange: "Results in range",
      Message.ColumnGain: "Over past share",
      Message.NoteGap: "goal 0, plus is too careful",
      Message.NoteOrder: "of 100 pairs, a coin gets 50",
      Message.NoteRange: "goal 90%",
      Message.NoteGain: "points of score, 0 to pass",
    }: check PLAIN.words(message) == words


  test "page names its language by tag of BCP 47":
    check $LANGUAGE_PAGE == "en"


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

    check "Of the 1 mark here, 0 have left the grey bar. If each figure were right, luck would " &
      "take about 0." in PLAIN.outsideShown(0, 1, 0.2)
    check "Of the 56 marks here, 1 has left the grey bar. If each figure were right, luck would " &
      "take about 4." in PLAIN.outsideShown(1, 56, 3.5)

    check PLAIN.weeksShown("", "", 1, 0).endsWith("Monday. The last week holds 1 claim so far.")
    check PLAIN.weeksShown("2026-11-23", "", 0, 0) == "Each mark is one week, by its Monday. " &
      "Ranges of 90% start in the week of 23 Nov. The last week holds 0 claims so far."
    check PLAIN.weeksShown("", "2026-12-28", 400, 0) == "Each mark is one week, by its Monday. " &
      "The week of 28 Dec has too few claims for a mark yet."
    check PLAIN.weeksShown("", "", 2, 1) == "Each mark is one week, by its Monday. 1 earlier " &
      "week has no mark here, and counts in every other figure. The last week holds 2 claims " &
      "so far."
    check PLAIN.weeksShown("", "", 2, 1200) == "Each mark is one week, by its Monday. 1,200 " &
      "earlier weeks have no mark here, and count in every other figure. The last week holds 2 " &
      "claims so far."

    check PLAIN.rolledShown(1, "2026-11-30") == "1 older claim, of 30 November 2026, is folded " &
      "into sums. No figure here counts it, so the week of that day misses it."
    check PLAIN.rolledShown(1200, "2026-11-30") == "1,200 older claims, up to 30 November 2026, " &
      "are folded into sums. No figure here counts them, so weeks up to that day miss claims."

    for (points, said) in [(0.4, "about 0 points"), (1.2, "about 1 point less"),
        (2.4, "about 2 points")]:
      check said in PLAIN.marksShown(7, 201, points)
    check PLAIN.marksShown(0, 0, 0) == "Each delegate marks its own claims. No second reader " &
      "checked those on this page that were marked as true."

    check "true 60%, 1 claim. " in PLAIN.dotShown(0.5, 0.6, 0.4, 0.7, 1)
    check "true 60%, 2 claims. " in PLAIN.dotShown(0.5, 0.6, 0.4, 0.7, 2)
    check PLAIN.curveShown("pga", 1, 0) == "Curve of pga: 0 of 1 mark outside the grey bar"
    check "1 of 2 marks outside" in PLAIN.curveShown("pga", 2, 1)


  test "least counts of band stand in its sentence, each beside what it counts":
    check PLAIN.bandsShown(20, 30, 10) == "Under 100 claims, a band is a little too narrow. A " &
      "mark of a curve joins 20 claims or more. For a clear answer, any other mark needs 30 " &
      "claims or ranges, from 10 pieces of work. Right order also needs 10 claims that came true " &
      "and 10 that failed."


  test "mark says its values, and what luck gives were each figure right":
    check PLAIN.dotShown(0.55, 0.65, 0.48, 0.62, 141) == "Said 55%, came true 65%, 141 claims. " &
      "Were each figure right, luck gives 48% to 62%."


  test "series of weeks says each one, by its day":
    check PLAIN.weekShown("2026-11-23", "+7", "+5.0", "+9.0") ==
      "Week of 23 Nov: +7, 90% band +5.0 to +9.0"
    check PLAIN.seriesShown("Points off", [("2026-11-23", "+7", "falls short"), ("2026-11-30",
      "0", "good")]) == "Points off, week by week: 23 Nov +7, falls short; 30 Nov 0, good"


  test "each sentence of dressed voice stands in brackets":
    for text in [DRESSED.headline(0.75, 0.82), DRESSED.fewShown(2, 12, 30),
        DRESSED.countsShown(2, 2, 2, "2026-12-01", "2026-12-02"),
        DRESSED.marksShown(7, 201, 3), DRESSED.bandShown("1", "2"),
        DRESSED.dotShown(0.5, 0.6, 0.4, 0.7, 2), DRESSED.curveShown("pga", 2, 1),
        DRESSED.outsideShown(1, 2, 0.2), DRESSED.weeksShown("2026-11-23", "", 2, 3),
        DRESSED.weekShown("2026-11-23", "+7", "+5.0", "+9.0"),
        DRESSED.seriesShown("Points off", [("2026-11-23", "+7", "good")]),
        DRESSED.rolledShown(2, "2026-11-30"), DRESSED.bandsShown(20, 30, 10),
        DRESSED.marksShown(0, 0, 0), DRESSED.builtShown("abc")]:
      check text.startsWith("[") and text.endsWith("]")

## cipra le pixra be lo temci to `src/browser/speed.nim` toi
##   .i ro temci cu se dunda le cipra
##   .i se ki'u bo no cipra cu tcidu pa junla to `IX.12` toi

{.experimental: "strictFuncs".}

import std/[algorithm, options, random, sequtils, strutils, unittest]

import ../../src/browser/[captions, pace, speed, tree]
import ../../src/ricysoho/[nif, terms]


const  # lo stodi pe le cipra pe lo temci
  SEED = 1764  ## le krasi be lo cunso
  COUNT_RUNS = 200  ## lo ni pa flalu cu se cipra lo cunso se merli
  TIMES_MOST = [30.0, 139.0, 900.0]  ## le zmaraitemci be lo cunso be'o poi mleca ja zmadu lo linji


func toTimed(times: openArray[float]): seq[Timed] =
  ## zbasu ro valsi poi le mulno temci be ke'a cu du pa cmima be `times`
  for k, ms in times:
    result.add Timed(name: "v" & $k, place: k + 1, words: 1, ms_reading: ms / 4,
        ms_drawing: ms * 3 / 4)


func toHtml(run: Run, timed: openArray[Timed], ms_whole = 0.0, pace: Pace = PACE_FASTEST): string =
  ## le pagbu po'u `speed` ta'i lo glico
  toHtmlSpeed(run, timed, ms_whole, pace, Language.English)


func toPart(first, count: int, is_read = true): Part =
  ## pa jufra poi vasru pa stodi klani be lo valsi
  ##   .i `is_read` cu jdice lo du'u xu kau pa tricu cu vasru le valsi
  ##   .i ro valsi cu vasru pa lerfu gi'e se lidne pa kunti
  result.nif = "(" & (if is_read: "sentence" else: TAG_UNREAD) & " 0)"
  for w in 0 ..< count: result.words.add WordShown(start: first + 2 * w, finish: first + 2 * w + 1)


func between(html, before, after: string): seq[string] =
  ## ro selci'a poi jbini `before` ce `after`
  for piece in html.split(before)[1 .. ^1]: result.add piece.split(after)[0]


func heightsPath(html, class: string): seq[(float, float)] =
  ## ro stuzi pe pa kruvi be fi `SVG`
  let
    first = html.find("class=\"" & class & "\" d=\"") + class.len + 12
    path = html[first ..< html.find('"', first)]
  for point in path.split({'M', 'L'}):
    if point.len == 0: continue
    let pair = point.splitWhitespace
    result.add (pair[0].parseFloat, pair[1].parseFloat)


suite "Internal: Speed panel":
  test "Rules of a plot start at none, rise by one step of 1, 2 or 5, and cover the largest value":
    check 0.0.ticks.len == 2 and 0.0.ticks[1] > 0  # `Article IV.5`
    var rng = initRand(SEED)
    for _ in 0 ..< COUNT_RUNS:
      let
        most = rng.rand(1.0) * [0.4, 7.0, 236.0, 1000.0, 90_000.0][rng.rand(4)]
        rules = most.ticks
      checkpoint $most
      check rules[0] == 0 and rules[^1] >= most * (1 - 1e-6)  # le krapinka pe `ticks`
      check rules.len in 2 .. 6  # le krapinka pe `ticks`
      let step = rules[1]
      var digit = step
      while digit >= 9.99: digit /= 10
      while digit < 0.999: digit *= 10
      check [1.0, 2.0, 5.0].anyIt(abs(it - digit) < 1e-6)  # le krapinka pe `ticks`
      for k in 1 ..< rules.len: check abs(rules[k] - float(k) * step) < 1e-6 * step * float(k)


  test "Each word stands under one bar, in order, whatever their count":
    for count in [0, 1, 2, SLOTS_MOST - 1, SLOTS_MOST, SLOTS_MOST + 1, 571, 1797, 33_106]:
      let all = count.slots
      checkpoint $count
      check all.len <= SLOTS_MOST  # `SLOTS_MOST`
      var next = 0
      for slot in all:
        check slot.a == next and slot.b >= slot.a  # le krapinka pe `slots`
        next = slot.b + 1
      check next == count  # le krapinka pe `slots`


  test "Bar of a group shows its slowest word, and its parts add up to its time":
    var times = newSeqWith(3 * SLOTS_MOST, 10.0)
    times[100] = 400
    let html = Run.Words.toHtml(times.toTimed)
    check html.count("class=\"slot\"") == SLOTS_MOST  # le krapinka pe `toHtmlWords`
    # le krapinka pe `toHtmlWords`
    check "<b lang=\"jbo\">v100</b> word 101<br>reading 100 ms, drawing 300 ms" in html
    check "Each bar shows the slowest of 3 words." in html  # le krapinka pe `gathered`
    check "style=\"height:75.00%\"" in html and "style=\"height:25.00%\"" in html
    # le zmaraitemci cu du li 400 noi du le gapru korbi


  test "Curve never falls, ends at every word, and changes its colour at the pace that is chosen":
    var rng = initRand(SEED)
    for _ in 0 ..< COUNT_RUNS:
      let
        times = newSeqWith(rng.rand(1 .. 300), rng.rand(1.0) * TIMES_MOST[rng.rand(2)])
        pace = Pace(rng.rand(Pace.high.ord))
        limit = float(pace.pause)
        curve = times.toTimed.toCurve(some(pace))
        html = toHtmlCurve(curve, Language.English)
        (within, late) = (html.heightsPath("within"), html.heightsPath("late"))
        whole = within & late
      checkpoint $times
      for k in 1 ..< whole.len:
        check whole[k][0] >= whole[k-1][0]  # le krapinka pe `toHtmlCurve`
        check whole[k][1] <= whole[k-1][1]  # li 0 cu galtu ne'i `SVG`
      check whole[^1][1] == 0  # ro valsi cu mleca le pritu korbi
      # `#1873D1`
      check (late.len > 0) == times.anyIt(it > limit)
      let left = 1000 * limit / curve.extent
      for (x, _) in within: check x <= left + 0.06
      if late.len > 1: check late[1][0] >= left - 0.06


  test "Curve holds share of times that reach each place of it, and count of those past each pace":
    var rng = initRand(SEED)
    for _ in 0 ..< COUNT_RUNS:
      let
        times = newSeqWith(rng.rand(1 .. 300), rng.rand(1.0) * TIMES_MOST[rng.rand(2)])
        curve = times.toTimed.toCurve(some(PACE_FASTEST))
        all = times.toTimed.mapIt(it.milliseconds)
      checkpoint $times
      for k, share in curve.shares:
        let mark = curve.extent * float(k) / float(curve.shares.high)
        # le krapinka pe `Curve`
        check abs(share - all.countIt(it >= mark) / all.len) < 1e-9
      for pace in Pace:
        # le krapinka pe `Curve`
        check curve.counts_late[pace] == all.countIt(it >= float(pace.pause))
    check newSeq[Timed]().toCurve.shares.len == 0  # `Article IV.5`


  test "Statements have a curve of one colour, and no line of a pace":
    let html = Run.Statements.toHtml([300.0, 700.0, 900.0].toTimed, 1900)
    check html.heightsPath("late").len == 0  # `#1764D1`
    check "class=\"mark" notin html and "class=\"limit" notin html  # `#1873D1`
    check Language.English.rated notin html  # `#1873D1`


  test "Both charts of words hold a line for each pace at its time, and mark the chosen one":
    for most in [9.0, 100.0, 400.0, 5000.0]:
      for chosen in Pace:
        let
          timed = [1.0, most].toTimed
          html = Run.Words.toHtml(timed, pace = chosen)
          top = max(most, PAUSE_LONGEST).ticks[^1]
          extent = timed.toCurve(some(chosen)).extent
          (limits, marks) = (html.between("<div class=\"limit ", "</div>"),
              html.between("<div class=\"mark ", "</div>"))
        checkpoint $most & " " & $chosen
        check limits.len == RATES.len and marks.len == RATES.len  # `#1873D1`
        for k, pace in Pace.toSeq:
          let
            time = float(pace.pause)
            (bottom, left) = (limits[k].between("bottom:", "%")[0].parseFloat,
                marks[k].between("left:", "%")[0].parseFloat)
          check limits[k].startsWith($pace) and marks[k].startsWith($pace)
          check abs(bottom - 100 * time / top) < 0.006  # `#1873D1`
          check abs(left - 100 * time / extent) < 0.006  # `#1873D1`
          check bottom <= 100 and left <= 100  # le krapinka pe `extentCurve`
          for line in [limits[k], marks[k]]:
            check (" set" in line.split('"')[0]) == (pace == chosen)  # `#1873D1`
          check Language.English.paced(pace) in limits[k]  # `#1873D1`
        check html.count(Language.English.rated) == 1  # `#1873D2`


  test "Pause of a pace is one minute shared by its words, and the fastest one waits least":
    check RATES == [655, 360]  # `#1873D2`
    check Pace.toSeq.mapIt(it.pause) == [92, 167]  # `#1873D1`
    for pace in Pace:
      # pa temci cu se jibri'e fi lo milti snidu
      check abs(pace.pause * RATES[pace] - 60_000) <= RATES[pace] div 2 + 1
      check PACE_FASTEST.pause <= pace.pause  # `#1873D1`


  test "Slowest words and statements come first in their table, five at most":
    for run in Run:
      let html = run.toHtml([5.0, 90.0, 7.0, 300.0, 6.0, 8.0].toTimed)
      var places: seq[int]
      for name in ["v3", "v1", "v5", "v2", "v4"]:
        places.add html.find("<td><b lang=\"jbo\">" & name & "</b></td>")
      checkpoint $run
      check places.allIt(it > 0) and places == places.sorted  # `#1764D1 a`
      check "<td><b lang=\"jbo\">v0</b></td>" notin html  # `#1764D1 a`


  test "Each statement has one dot, in order, as high as its time":
    var rng = initRand(SEED)
    for count in [1, 2, SLOTS_MOST, SLOTS_MOST + 1, 1542]:
      let
        timed = newSeqWith(count, rng.rand(1.0) * 262).toTimed
        html = Run.Statements.toHtml(timed, 1000)
        first = html.find("class=\"dots\" d=\"") + "class=\"dots\" d=\"".len
        dots = html[first ..< html.find('"', first)].split('M').filterIt(it.len > 0)
        top = timed[timed.slowest].milliseconds.ticks[^1]
      checkpoint $count
      check dots.len == count  # `#1764D2`
      for k in 0 ..< min(dots.len, count):
        let pair = dots[k].split({' ', 'h'})
        # `#1764D2`
        check abs(pair[0].parseFloat - 1000 * (float(k) + 0.5) / float(count)) < 0.06
        check abs(pair[1].parseFloat - 1000 * (1 - timed[k].milliseconds / top)) < 0.06
      check ("Each dot is one statement." in html) == (count > SLOTS_MOST)


  test "Slot of many statements shows the slowest of them: its name, place, time and spot":
    var rng = initRand(SEED)
    for count in [1, 2, SLOTS_MOST, SLOTS_MOST + 1, 1542]:
      let
        timed = newSeqWith(count, rng.rand(1.0) * 262).toTimed
        html = Run.Statements.toHtml(timed, 1000)
        top = timed[timed.slowest].milliseconds.ticks[^1]
        slots = html.between("<div class=\"slot\"", "</div>")
      checkpoint $count
      check slots.len == count.slots.len  # le krapinka pe `toHtmlStatements`
      for n, slot in count.slots:
        var at = slot.a
        for k in slot:
          if timed[k].milliseconds > timed[at].milliseconds: at = k
        checkpoint $slot & " " & slots[n]
        # le krapinka pe `toHtmlStatements`
        check slots[n].between("<span class=\"tip\">", "</span>") == @[
          Language.English.statementTimed("<b lang=\"jbo\">" & timed[at].name & "</b>", at + 1, 1,
            timed[at].milliseconds)]
        let
          left = slots[n].between("--at:", "%")[0].parseFloat
          bottom = slots[n].between("bottom:", "%")[0].parseFloat
        check abs(left - 100 * (float(at) + 0.5) / float(count)) < 0.006
        check abs(bottom - 100 * timed[at].milliseconds / top) < 0.006
        check ("flex-grow:" & $slot.len & "\"" in slots[n]) == (slot.len > 1)


  test "Summary and table of a text give counts, speed, and the slowest statement by its place":
    var timed = [10.0, 40.0, 20.0].toTimed
    for k in 0 ..< timed.len: timed[k].words = k + 2
    let html = Run.Statements.toHtml(timed, 90)
    # le krapinka pe `toHtmlSpeed`
    check html.between("<p class=\"sum\">", "</p>") == @["<b>9 words</b> in <b>3 statements</b> " &
      "took <b>90 ms</b>, so 100 words a second. The slowest statement took <b>40 ms</b>: " &
      "<b lang=\"jbo\">v1</b>, statement 2. The middle one took <b>20 ms</b>."]
    # le krapinka pe `toHtmlSlowest`
    check html.between("<tr><td><b lang=\"jbo\">", "</td></tr>").mapIt(
      it.multiReplace(("</b></td><td class=\"n\">", " "), ("</td><td class=\"n\">", " "))) ==
      ["v1 2 3 10 ms", "v2 3 4 5 ms", "v0 1 2 2.5 ms"]


  test "Statement takes every time that falls in it, and words that no tree holds have no dot":
    var rng = initRand(SEED)
    for _ in 0 ..< COUNT_RUNS:
      var
        parts: seq[Part]
        spent: seq[Spent]
        want: seq[(int, float)]  # le te kancu be lo valsi ce'o le temci be ro tricu
        at = 0
      for _ in 0 ..< rng.rand(1 .. 9):
        let (size, is_read) = (rng.rand(0 .. 5), rng.rand(3) > 0)
        parts.add toPart(at, size, is_read)
        if size == 0: continue
        if is_read: want.add (size, 0.0)
        for _ in 0 ..< rng.rand(0 .. 3):
          let ms = float(rng.rand(0 .. 50))  # li 0 cu temci ji'a
          spent.add Spent(start: at + rng.rand(0 ..< size) * 2, ms: ms)
          if is_read: want[^1][1] += ms
        at += 2 * size
      rng.shuffle(spent)
      let
        lead = rng.rand(0 .. 100)
        timed = parts.toTimed(repeat("a ", at div 2), spent, lead)
      checkpoint $parts.mapIt(it.words.len) & " " & $spent
      check timed.mapIt((it.words, it.ms_reading)) == want  # le krapinka pe `toTimed`
      for k in 0 ..< timed.len: check timed[k].place == lead + k + 1


  test "Statement inside another one gives its words and its time to that one":
    let
      parts = [toPart(0, 5), toPart(4, 1), toPart(10, 2)]  # le remoi cu nenri le pamoi
      timed = parts.toTimed("a a a a a b b", [Spent(start: 0, ms: 3), Spent(start: 4, ms: 5),
          Spent(start: 10, ms: 7)], 0)
    # le krapinka pe `toTimed`
    check timed.mapIt((it.place, it.words, it.ms_reading)) == @[(1, 6, 8.0), (2, 2, 7.0)]


  test "Statement is named by its first words, and by dots where it goes on":
    check "mi klama\n le zarci ".titled == "mi klama le zarci"  # le krapinka pe `titled`
    check ".i mi klama le zarci do".titled == ".i mi klama le zarci do"  # `WORDS_TITLE`
    check ".i mi klama le zarci do ti".titled == ".i mi klama le zarci do…"  # `WORDS_TITLE`


  test "Middle word stands between the faster half and the slower one, and none without words":
    check newSeq[Timed]().median.isNone  # `Article IV.4`
    var rng = initRand(SEED)
    for _ in 0 ..< COUNT_RUNS:
      let
        times = newSeqWith(rng.rand(1 .. 60), rng.rand(400.0))
        middle = times.toTimed.median.get
      check times.countIt(it < middle - 1e-6) == times.len div 2  # le krapinka pe `median`


  test "Panel with no time says how to take one, and each panel says what no time holds":
    for run in Run:
      let html = run.toHtml([])
      check MESSAGES[Message.Untimed][Language.English] in html  # le krapinka pe `toHtmlSpeed`
      check MESSAGES[Message.Unpainted][Language.English] in html  # `Instrument.unseen`
    for run in Run:
      check MESSAGES[Message.Unpainted][Language.English] in run.toHtml([9.0].toTimed, 9)
    let text = Run.Statements.toHtml([9.0].toTimed, 9)
    check MESSAGES[Message.Shared][Language.English] in text  # `#1764D2`


  test "Panel says step of clock, and nothing where nobody took it":
    check some(0.1).toHtmlStep(Language.English) ==
      "<p class=\"note\">The clock of this browser moves in steps of 0.1 ms.</p>"  # `#1764`
    check none(float).toHtmlStep(Language.English) == ""  # `Article IV.4`


  test "Clock that does not move gives no speed, and no division by nothing":
    let html = Run.Statements.toHtml([0.0, 0.0].toTimed, 0)
    check "<b>2 words</b> in <b>2 statements</b> took <b>0 ms</b>. The slowest" in html
    check "words a second" notin html and "nan" notin html and "inf" notin html  # `Article IV.5`

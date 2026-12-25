## cipra le pixra be lo temci to `src/browser/speed.nim` toi
##   .i ro temci cu se dunda le cipra
##   .i se ki'u bo no cipra cu tcidu pa junla to `IX.12` toi

{.experimental: "strictFuncs".}

import std/[algorithm, options, random, sequtils, strutils, unittest]

import ../../src/browser/[captions, speed]
import ../../src/ricysoho/terms


const  # lo stodi pe le cipra pe lo temci
  SEED = 1764  ## le krasi be lo cunso
  COUNT_RUNS = 200  ## lo ni pa flalu cu se cipra lo cunso se merli
  LIMIT = 140.0  ## le temci poi le bavla'i valsi cu klama ca ke'a


func toTimed(times: openArray[float]): seq[Timed] =
  ## zbasu ro valsi poi le mulno temci be ke'a cu du pa cmima be `times`
  for k, ms in times:
    result.add Timed(name: "v" & $k, first: k + 1, last: k + 1, ms_reading: ms / 4,
        ms_drawing: ms * 3 / 4)


func toCurve(times: openArray[float], limit: Option[float]): Curve =
  ## kancu le klani be lo linji ta'i lo sampu
  let extent = extentCurve(max(times), limit)
  result = Curve(extent: extent, count: times.len, limit: limit)
  for mark in marksCurve(extent):
    result.shares.add times.countIt(it >= mark) / times.len
  if limit.isSome: result.count_late = times.countIt(it >= limit.get)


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
    let html = toHtmlSpeed(Run.Words, times.toTimed, times.toCurve(some(LIMIT)), LIMIT,
        Language.English)
    check html.count("class=\"slot\"") == SLOTS_MOST  # le krapinka pe `toHtmlWords`
    # le krapinka pe `toHtmlWords`
    check "<b lang=\"jbo\">v100</b> word 101<br>reading 100 ms, drawing 300 ms" in html
    check "Each bar shows the slowest of 3 words." in html  # le krapinka pe `gathered`
    check "style=\"height:75.00%\"" in html and "style=\"height:25.00%\"" in html
    # le zmaraitemci cu du li 400 noi du le gapru korbi


  test "Curve never falls, ends at every word, and changes its colour at the time of the next word":
    var rng = initRand(SEED)
    for _ in 0 ..< COUNT_RUNS:
      let
        times = newSeqWith(rng.rand(1 .. 300), rng.rand(1.0) * [30.0, 139.0, 900.0][rng.rand(2)])
        curve = times.toCurve(some(LIMIT))
        html = toHtmlCurve(curve, Language.English)
        (within, late) = (html.heightsPath("within"), html.heightsPath("late"))
        whole = within & late
      checkpoint $times
      for k in 1 ..< whole.len:
        check whole[k][0] >= whole[k-1][0]  # le krapinka pe `toHtmlCurve`
        check whole[k][1] <= whole[k-1][1]  # li 0 cu galtu ne'i `SVG`
      check whole[^1][1] == 0  # ro valsi cu mleca le pritu korbi
      check (late.len > 0) == times.anyIt(it > LIMIT)  # `#1764D1`
      let left = 1000 * LIMIT / curve.extent
      for (x, _) in within: check x <= left + 0.06
      if late.len > 1: check late[1][0] >= left - 0.06


  test "Curve of stretches has one colour and no time of a next word":
    let html = toHtmlCurve([300.0, 700.0, 900.0].toCurve(none(float)), Language.English)
    check html.heightsPath("late").len == 0  # `#1764D1`
    check "class=\"mark" notin html and "next word" notin html  # `#1764D1`


  test "Slowest words and stretches come first in their table, five at most":
    let words = toHtmlSpeed(Run.Words, [5.0, 90.0, 7.0, 300.0, 6.0, 8.0].toTimed,
        [5.0].toCurve(some(LIMIT)), LIMIT, Language.English)
    var places: seq[int]
    for name in ["v3", "v1", "v5", "v2", "v4"]:
      places.add words.find("<td><b lang=\"jbo\">" & name & "</b></td>")
    check places.allIt(it > 0) and places == places.sorted  # `#1764D1 a`
    check "<td><b lang=\"jbo\">v0</b></td>" notin words  # `#1764D1 a`
    let stretches = [
      Timed(first: 1, last: 100, ms_reading: 100), Timed(first: 101, last: 150, ms_reading: 100),
      Timed(first: 151, last: 350, ms_reading: 100),
    ]
    check stretches.laggard == 1  # le krapinka pe `laggard`
    check stretches.speed == some(350 / 300 * 1000)  # le krapinka pe `speed`
    let
      text = toHtmlSpeed(Run.Stretches, stretches, Curve(), LIMIT, Language.English)
      rows = ["words 101 to 150", "words 1 to 100", "words 151 to 350"].mapIt(
        text.find("<td>" & it & "</td>"))
    check rows.allIt(it > 0) and rows == rows.sorted  # `#1764D1 a`
    check "<b>350 words</b> in <b>300 ms</b>, so 1,167 words a second. The slowest stretch read " &
      "<b>500 a second</b>: words 101 to 150." in text  # `#1764D1 a`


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
      let html = toHtmlSpeed(run, [], Curve(), LIMIT, Language.English)
      check MESSAGES[Message.Untimed][Language.English] in html  # le krapinka pe `toHtmlSpeed`
      check MESSAGES[Message.Unpainted][Language.English] in html  # `Instrument.unseen`
    for run in Run:
      check toHtmlSpeed(run, [9.0].toTimed, [9.0].toCurve(some(LIMIT)), LIMIT,
        Language.English).contains(MESSAGES[Message.Unpainted][Language.English])


  test "Panel says step of clock, and nothing where nobody took it":
    check some(0.1).toHtmlStep(Language.English) ==
      "<p class=\"note\">The clock of this browser moves in steps of 0.1 ms.</p>"  # `#1764`
    check none(float).toHtmlStep(Language.English) == ""  # `Article IV.4`


  test "Clock that does not move gives no speed, and no division by nothing":
    let still = [Timed(first: 1, last: 3)]
    check still.speed.isNone  # `Article IV.5`
    check toHtmlSpeed(Run.Stretches, still, Curve(), LIMIT, Language.English) ==
      toHtmlNote(Message.Untimed, Language.English)  # `Article IV.5`

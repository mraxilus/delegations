## pixra lo temci poi le genturfa'i .e le papri cu pilno ke'a to `#1764D1` toi
##
##   |-----------------|---------------------------------------------------------------------------|
##   | lo cmene        | lo smuni                                                                  |
##   |-----------------|---------------------------------------------------------------------------|
##   | `Run`           | le klesi be le se merli                                                   |
##   | `Timed`         | pa linji pe le pixra zi'e poi sinxa pa valsi .a pa pagbu                  |
##   | `Curve`         | le klani be lo linji poi le temci be ke'a cu zmadu pa temci               |
##   | `toHtmlSpeed`   | le mulno pixra                                                            |
##   |-----------------|---------------------------------------------------------------------------|
##
## ni'o le vi datnyvei cu merli no da gi'e tcidu no junla
##   .i `tree_page.nim` cu dunda ro temci
##   .i se ki'u bo le jbezba cu ka'e cipra ro fancu
##
## ni'o le re pixra cu simsa le mupli poi `Architect` cu zanru to `#1764D1 a` toi
##   .i pa valsi cu ponse pa linji ca lo nu benji
##   .i le linji cu se fendi le nu tcidu .e le nu pixra
##   .i pa clani selci'a cu ponse pa linji be ro pagbu
##   .i le linji cu cusku le te kancu be lo valsi poi se tcidu ca pa snidu
##
## ni'o le kruvi cu simsa le kruvi pe `pga_visualiser` to `exceedance.nim` toi
##   .i le ni le kruvi cu galtu bu'u pa temci cu sinxa le klani be lo linji poi mleca le temci
##   .i se ki'u bo le kruvi cu zenba fa'a le pritu
##   .i le kruvi cu cenba le skari bu'u le temci poi le bavla'i valsi cu klama ca ke'a

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strutils]

import ../ricysoho/terms
import ./[captions, tree]


type
  Run* {.pure.} = enum  ## le klesi be le se merli
    Words  ## ro valsi ca lo nu benji
    Stretches  ## ro pagbu be le selci'a ca lo nu le selci'a cu se tcidu

  Timed* = object  ## le temci be pa valsi .a pa pagbu be le selci'a
    name*: string
      ## le valsi
      ##   .i ri kunti va'o lo nu pa pagbu cu se merli
    first*, last*: int  ## le namcu be le pamoi valsi .e le romoi valsi
    ms_reading*: float  ## le temci be lo nu tcidu ja denpa le purci
    ms_drawing*: float  ## le temci be lo nu le papri cu pixra

  Curve* = object  ## le klani be lo linji poi le temci be ke'a cu zmadu pa temci
    extent*: float  ## le temci bu'u le pritu korbi
    shares*: seq[float]
      ## le klani be lo linji poi le temci be ke'a na mleca le temci bu'u pa stuzi
      ##   .i li 1 cu sinxa ro linji
      ##   .i `tallier` cu kancu le klani
    count*: int  ## le te kancu be ro linji poi `tallier` cu ralte ke'a
    count_late*: int  ## le te kancu be ro linji poi le temci be ke'a na mleca `limit`
    limit*: Option[float]
      ## le temci poi le bavla'i valsi cu klama ca ke'a
      ##   .i no da va'o lo nu pa pagbu cu se merli


const  # lo stodi pe le pixra
  SLOTS_MOST* = 120
    ## le ni lo linji cu ka'e zvati pa pixra
    ##   .i pa linji cu ganra su'o `2px` ne'i lo cmalu canko
  STEPS_CURVE = 200  ## le ni lo stuzi pe le kruvi cu se kancu
  TICKS_MOST = 4  ## le ni pa pixra cu ponse lo stodi linji poi gapru li 0
  ROWS_SLOWEST = 5  ## le ni lo valsi poi traji lo ka masno cu zvati le cartu
  ROOM_LIMIT = 0.86
    ## le stuzi be `limit` be'o ca lo nu ro da mleca `limit`
    ##   .i le vi stuzi cu rinka lo nu le cmene be `limit` cu ponse lo canlu
  SHARES_RULED = [25, 50, 75, 100]  ## ro klani poi pa stodi linji cu cusku ke'a ta'i lo cenpi'u



#[ ni'o ni'o ni'o lo temci ]#

func milliseconds*(timed: Timed): float = timed.ms_reading + timed.ms_drawing
  ## le mulno temci be pa valsi .a pa pagbu


func words*(timed: Timed): int = timed.last - timed.first + 1
  ## le te kancu be lo valsi


func speed*(timed: openArray[Timed]): Option[float] =
  ## le te kancu be lo valsi poi se tcidu ca pa snidu
  ##   .i no da va'o lo nu le junla na cenba
  var
    count = 0
    ms = 0.0
  for one in timed:
    count += one.words
    ms += one.milliseconds
  if ms > 0: some(float(count) / ms * 1000) else: none(float)


func median*(timed: openArray[Timed]): Option[float] =
  ## le midju temci
  ##   .i no da va'o lo nu no da se merli
  if timed.len == 0: return
  var all: seq[float]
  for one in timed: all.add one.milliseconds
  all.sort
  some(all[all.len div 2])


func slowest*(timed: openArray[Timed]): int =
  ## le stuna'u be le traji be lo ka ce'u clani temci
  ##   .i va'o lo nu dunli kei le pamoi cu se cuxna
  for k in 1 ..< timed.len:
    if timed[k].milliseconds > timed[result].milliseconds: result = k


func laggard*(timed: openArray[Timed]): int =
  ## le stuna'u be le pagbu poi le te kancu be lo valsi poi se tcidu ca pa snidu cu mecrai
  ##   .i va'o lo nu dunli kei le pamoi cu se cuxna
  for k in 1 ..< timed.len:
    let (mine, least) = (timed[k .. k].speed, timed[result .. result].speed)
    if mine.isSome and (least.isNone or mine.get < least.get): result = k


func slots*(count: int): seq[Slice[int]] =
  ## fendi lo valsi lo linji
  ##   .i `count` cu te kancu lo valsi
  ##   .i le klani be lo linji cu du su'e `SLOTS_MOST`
  ##   .i ro linji secau le romoi cu ponse dunli te kancu
  let size = max(1, (count + SLOTS_MOST - 1) div SLOTS_MOST)
  for first in countup(0, count - 1, size): result.add first .. min(first + size, count) - 1


func ticks*(most: float): seq[float] =
  ## lo stodi linji be pa pixra poi vasru `most`
  ##   .i le canlu be re linji cu pilji pa tenfa be li 10 be'o li 1 .a li 2 .a li 5
  ##   .i le romoi na mleca `most`
  let
    least = max(most, 1e-3) / float(TICKS_MOST)
    decade = pow(10.0, floor(log10(least)))
  var step = decade * 10
  for size in [5.0, 2.0, 1.0]:
    if size * decade >= least * (1 - 1e-9): step = size * decade
  for k in 0 .. int(ceil(most / step - 1e-9)): result.add float(k) * step


func extentCurve*(slowest: float, limit: Option[float]): float =
  ## le temci bu'u le pritu korbi be le kruvi
  let room = if limit.isSome: limit.get / ROOM_LIMIT else: 0.0
  max(slowest, room).ticks[^1]


func marksCurve*(extent: float): seq[float] =
  ## le temci bu'u ro stuzi pe le kruvi ta'i lo porsi
  for k in 0 .. STEPS_CURVE: result.add extent * float(k) / float(STEPS_CURVE)



#[ ni'o ni'o ni'o lo selci'a be fi `HTML` ]#

func percent(part, whole: float): string =
  ## le stuzi ta'i lo cenpi'u be `whole`
  formatFloat(100 * part / whole, ffDecimal, 2) & "%"


func toHtmlRules(heights: openArray[float], names: openArray[string]): string =
  ## ro stodi linji .e le cmene be ri
  for k in 0 ..< heights.len:
    result.add "<div class=\"rule" & (if heights[k] == 0: " base" else: "") &
        "\" style=\"bottom:" & heights[k].percent(heights[^1]) & "\"><span>" & names[k] &
        "</span></div>"


func toHtmlName(timed: Timed): string = "<b lang=\"jbo\">" & timed.name.escaped & "</b>"
  ## pa valsi ta'i lo lojbo
  ##   .i le vi valsi cu ponse le cmene be le bangu va'o ro bangu be le papri


func toHtmlSlot(k, count: int; bars, tip: string): string =
  ## pa linji .e le notci poi se viska ca lo nu le prenu cu jarco le linji
  ##   .i `--at` cu punji le notci lo nenri be le pixra
  ##   .i `tabindex` cu curmi lo nu pa degji cu jarco le notci
  ##   .i ku'i lo batke na jarco le notci ki'u lo nu le cartu cu cusku lo temci
  "<div class=\"slot\" tabindex=\"-1\" style=\"--at:" & (float(k) + 0.5).percent(float(count)) &
    "\">" & bars & "<span class=\"tip\">" & tip & "</span></div>"


func toHtmlEnds(language: Language): string =
  ## le cmene be le re fanmo be pa pixra
  "<div class=\"ends\"><span>" & MESSAGES[Message.FirstWord][language].escaped & "</span><span>" &
    MESSAGES[Message.LastWord][language].escaped & "</span></div>"


func toHtmlWords(timed: openArray[Timed], limit: float, language: Language): string =
  ## ro valsi ca lo nu benji
  ##   .i pa linji cu cusku le valsi poi traji lo ka masno ne'i le girzu be le linji
  let
    rules = max(timed[timed.slowest].milliseconds, limit).ticks
    top = rules[^1]
  var names: seq[string]
  for rule in rules: names.add language.number(rule)
  result = "<p class=\"unit\">ms</p><div class=\"plot\">" & toHtmlRules(rules, names) &
    "<div class=\"slots\">"
  let all = timed.len.slots
  for k, slot in all:
    template one: untyped = timed[slot.a + timed[slot].slowest]
      ## le traji be lo ka masno ne'i le girzu
    result.add toHtmlSlot(k, all.len, "<i class=\"draws\" style=\"height:" &
      one.ms_drawing.percent(top) & "\"></i><i class=\"reads\" style=\"height:" &
      one.ms_reading.percent(top) & "\"></i>",
      language.wordTimed(one.toHtmlName, one.first, one.ms_reading, one.ms_drawing))
  result.add "</div><div class=\"limit\" style=\"bottom:" & limit.percent(top) & "\"><span>" &
    language.arrives(limit).escaped & "</span></div></div>" & toHtmlEnds(language)


func toHtmlStretches(timed: openArray[Timed], language: Language): string =
  ## ro pagbu be le selci'a
  var most = 0.0
  for k in 0 ..< timed.len: most = max(most, timed[k .. k].speed.get(0))
  let rules = most.ticks
  var names: seq[string]
  for rule in rules: names.add language.number(rule)
  result = "<p class=\"unit\">" & MESSAGES[Message.EachSecond][language].escaped &
    "</p><div class=\"plot\">" & toHtmlRules(rules, names) & "<div class=\"slots\">"
  for k in 0 ..< timed.len:
    let speed = timed[k .. k].speed.get(0)
    result.add toHtmlSlot(k, timed.len,
      "<i class=\"runs\" style=\"height:" & speed.percent(rules[^1]) & "\"></i>",
      language.stretchTimed(timed[k].first, timed[k].last, speed))
  result.add "</div></div>" & toHtmlEnds(language)


func path(points: openArray[(float, float)]): string =
  ## pa kruvi be fi `SVG` be'o noi le ni ganra .e le ni sraji be ke'a cu du li 1000
  for k, (x, y) in points:
    result.add (if k == 0: "M" else: "L") & formatFloat(1000 * x, ffDecimal, 1) & " " &
      formatFloat(1000 * (1 - y), ffDecimal, 1)


func toHtmlCurve*(curve: Curve, language: Language): string =
  ## le kruvi .e le stodi linji .e le linji bu'u le temci poi le bavla'i valsi cu klama ca ke'a
  ##   .i le kruvi cu cfari le mecraitemci gi'e fanmo le zmaraitemci
  var within, late: seq[(float, float)]
  let steps = curve.shares.high
  for k in 0 .. steps:
    if k < steps and curve.shares[k+1] >= 1: continue  # ro da na mleca le bavla'i stuzi
    let
      x = float(k) / float(steps)
      point = (x, 1 - curve.shares[k])
    if curve.limit.isSome and x * curve.extent > curve.limit.get: late.add point
    else: within.add point
    if curve.shares[k] <= 0: break
  if late.len > 0 and within.len > 0: late.insert(within[^1], 0)
  result = "<div class=\"plot curve\">"
  for share in SHARES_RULED:
    result.add "<div class=\"rule\" style=\"bottom:" & $share & "%\"><span>" & $share &
      "%</span></div>"
  if curve.limit.isSome:
    let left = curve.limit.get / curve.extent
    result.add "<div class=\"mark" & (if left > 0.5: " before" else: "") & "\" style=\"left:" &
      left.percent(1) & "\"><span>" & MESSAGES[Message.Arrives][language].escaped &
      "</span><span>" & language.duration(curve.limit.get) & "</span></div>"
  result.add "<svg viewBox=\"0 0 1000 1000\" preserveAspectRatio=\"none\" aria-hidden=\"true\">" &
    "<path class=\"within\" d=\"" & within.path & "\"/><path class=\"late\" d=\"" & late.path &
    "\"/></svg></div><div class=\"ends\"><span>0</span><span>" & language.duration(curve.extent) &
    "</span></div>"


func toHtmlSlowest(run: Run, timed: openArray[Timed], language: Language): string =
  ## le cartu be lo se merli be'o poi traji lo ka masno
  ##   .i pa prenu poi na ka'e viska le skari cu ka'e tcidu le cartu
  func headed(message: Message, class = ""): string =
    "<th" & class & ">" & MESSAGES[message][language].escaped & "</th>"
  var order: seq[int]
  for k in 0 ..< timed.len: order.add k
  let pace = @timed
  order.sort(proc (a, b: int): int =
    case run
    of Run.Words: cmp(pace[b].milliseconds, pace[a].milliseconds)
    of Run.Stretches: cmp(pace[a .. a].speed.get(Inf), pace[b .. b].speed.get(Inf)))
  order.setLen(min(order.len, ROWS_SLOWEST))
  const digits = " class=\"n\""  ## le ckaji be lo selpau be pa cartu be'o poi vasru pa namcu
  let title = (if run == Run.Words: Message.SlowestWords else: Message.SlowestStretches)
  result = "<details><summary>" & MESSAGES[title][language].escaped & "</summary><table><tr>"
  case run
  of Run.Words:
    result.add headed(Message.Word) & headed(Message.Place, digits) &
      headed(Message.Reads, digits) & headed(Message.Draws, digits) & "</tr>"
    for k in order:
      result.add "<tr><td>" & timed[k].toHtmlName & "</td><td" & digits & ">" &
        language.number(float(timed[k].first)) & "</td><td" & digits & ">" &
        language.duration(timed[k].ms_reading) & "</td><td" & digits & ">" &
        language.duration(timed[k].ms_drawing) & "</td></tr>"
  of Run.Stretches:
    result.add headed(Message.Stretch) & headed(Message.EachSecond, digits) & "</tr>"
    for k in order:
      result.add "<tr><td>" & language.stretch(timed[k].first, timed[k].last).escaped &
        "</td><td" & digits & ">" & language.number(timed[k .. k].speed.get(0)) & "</td></tr>"
  result.add "</table></details>"


func toHtmlStep*(ms_step: Option[float], language: Language): string =
  ## le temci poi mecrai lo ka le junla cu ka'e cusku ce'u
  ##   .i pa temci poi mleca le vi temci cu ka'e cusku li 0
  if ms_step.isSome: "<p class=\"note\">" & language.resolved(ms_step.get).escaped & "</p>" else: ""


func toHtmlNote*(message: Message, language: Language): string =
  ## pa jufra .e lo du'u no temci cu vasru lo nu le samtci cu skari le vidni
  "<p class=\"note\">" & MESSAGES[message][language].escaped & "</p>" &
    (if message == Message.Unpainted: "" else: toHtmlNote(Message.Unpainted, language))


func toHtmlSpeed*(
  run: Run, timed: openArray[Timed], curve: Curve, limit: float, language: Language
): string =
  ## le mulno pixra be ro se merli
  ##   .i va'o lo nu no da se merli kei pa jufra cu cusku di'u
  ##   .i pa pagbu poi le junla na cenba ca lo nu tcidu ke'a cu se vimcu
  ##   .i ki'u bo le te kancu be lo valsi poi se tcidu ca pa snidu cu na zasti
  func paragraph(class, text: string): string = "<p class=\"" & class & "\">" & text & "</p>"
  func words(message: Message): string = MESSAGES[message][language].escaped
  let timed = timed.filterIt(run == Run.Words or it.milliseconds > 0)
  if timed.len == 0: return toHtmlNote(Message.Untimed, language)
  case run
  of Run.Words:
    let slow = timed[timed.slowest]
    result = "<h2>" & Message.WordsTimed.words & "</h2>" &
      paragraph("sum", language.wordsTimed(
        timed.len, timed.median.get, slow.milliseconds, slow.toHtmlName, slow.first)) &
      "<p class=\"keys\"><span><i class=\"reads\"></i>" & Message.PartReads.words &
      "</span><span><i class=\"draws\"></i>" & Message.PartDraws.words & "</span></p>" &
      toHtmlWords(timed, limit, language)
    let size = timed.len.slots[0].len
    if size > 1: result.add paragraph("note", language.gathered(size))
    result.add "<h2>" & Message.WordsWithin.words & "</h2>" & paragraph("sum", language.late(
      curve.count_late, curve.count, limit, is_whole = curve.count == timed.len))
  of Run.Stretches:
    let slow = timed[timed.laggard]
    var
      count = 0
      ms = 0.0
    for one in timed:
      count += one.words
      ms += one.milliseconds
    result = "<h2>" & Message.StretchesTimed.words & "</h2>" &
      paragraph("sum", language.textTimed(count, ms, timed.speed.get(0),
        timed[timed.laggard .. timed.laggard].speed.get(0), slow.first, slow.last)) &
      toHtmlStretches(timed, language) &
      "<h2>" & Message.StretchesWithin.words & "</h2>"
  if curve.count > 0: result.add toHtmlCurve(curve, language)
  result.add toHtmlSlowest(run, timed, language) & toHtmlNote(Message.Unpainted, language)

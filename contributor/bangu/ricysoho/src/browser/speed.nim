## pixra lo temci poi le genturfa'i .e le papri cu pilno ke'a to `#1764D1` toi
##
##   |-----------------|---------------------------------------------------------------------------|
##   | lo cmene        | lo smuni                                                                  |
##   |-----------------|---------------------------------------------------------------------------|
##   | `Run`           | le klesi be le se merli                                                   |
##   | `Timed`         | pa valsi .a pa jufra .e le temci be ri                                    |
##   | `Spent`         | le temci poi le gerna cu pilno ke'a bu'u pa stuzi                         |
##   | `toTimed`       | le temci be ro jufra be pa ju'agri                                        |
##   | `Curve`         | le klani be lo se merli poi le temci be ke'a cu zmadu pa temci            |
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
##   .i pa mulno selci'a cu ponse pa mokca be ro jufra to `#1764D2` toi
##   .i pa jufra cu traji lo ka cmalu ce'u .e lo ka le tricu be ce'u cu mulno
##   .i se ki'u bo no namcu poi le papri cu cuxna ke'a cu fendi le selci'a
##
## ni'o le vi datnyvei cu kancu lo temci poi `tallier` cu merli ke'a
##   .i ki'u bo le temci be pa jufra cu sumji lo temci be za'u nu tcidu va'o lo nu pa spisa be le
##       selci'a cu katna le jufra
##   .i ku'i `tallier` cu kancu pa nu tcidu po'o
##
## ni'o le kruvi cu simsa le kruvi pe `pga_visualiser` to `exceedance.nim` toi
##   .i le ni le kruvi cu galtu bu'u pa temci cu sinxa le klani be lo linji poi mleca le temci
##   .i se ki'u bo le kruvi cu zenba fa'a le pritu
##   .i le kruvi cu cenba le skari bu'u le temci be le prenu poi le papri cu simsa ke'a
##
## ni'o ro pixra be lo valsi cu ponse pa linji be ro prenu pe `pace.nim` to `#1873D1` toi
##   .i le linji be le prenu poi le papri cu simsa ke'a ca lo nu benji le se merli na se katna
##   .i se ki'u bo pa prenu cu viska le temci be lo nu tavla .e lo nu ciska ca pa nu catlu

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strutils]

import ../ricysoho/terms
import ./[captions, markup, pace, tree]


type
  Run* {.pure.} = enum  ## le klesi be le se merli
    Words  ## ro valsi ca lo nu benji
    Statements  ## ro jufra ca lo nu le mulno selci'a cu se tcidu

  Timed* = object  ## le temci be pa valsi .a pa jufra
    name*: string  ## le valsi .a le krasi be le jufra to `titled` toi
    place*: int  ## le namcu be le valsi .a le jufra ta'i le porsi be le selci'a
    words*: int  ## le te kancu be lo valsi
    ms_reading*: float
      ## le temci be lo nu tcidu ja denpa le purci
      ##   .i le temci be pa jufra cu temci lo nu le gerna cu zbasu le tricu po'o
    ms_drawing*: float
      ## le temci be lo nu le papri cu pixra
      ##   .i li 0 va'o lo nu pa jufra cu se merli

  Spent* = object  ## le temci poi le gerna cu pilno ke'a bu'u pa stuzi
    start*: int  ## le stuzi be le pagbu ne'i le ju'agri
    ms*: float

  Curve* = object  ## le klani be lo se merli poi le temci be ke'a cu zmadu pa temci
    extent*: float  ## le temci bu'u le pritu korbi
    shares*: seq[float]
      ## le klani be lo se merli poi le temci be ke'a na mleca le temci bu'u pa stuzi
      ##   .i li 1 cu sinxa ro se merli
    counts_late*: array[Pace, int]
      ## le te kancu be ro se merli poi le temci be ke'a na mleca le temci be pa prenu
    pace*: Option[Pace]
      ## le prenu poi le papri cu simsa ke'a lo ka sutra
      ##   .i no da va'o lo nu pa jufra cu se merli


const  # lo stodi pe le pixra
  SLOTS_MOST* = 120
    ## le ni lo linji cu ka'e zvati pa pixra
    ##   .i pa linji cu ganra su'o `2px` ne'i lo cmalu canko
  STEPS_CURVE = 200
    ## le ni lo stuzi pe le kruvi cu se kancu
    ##   .i le kruvi cu ganra `1123px` ne'i lo canko poi ganra `1280px`
    ##   .i se ki'u bo re stuzi cu sepli su'e `6px`
  TICKS_MOST = 4
    ## le ni pa pixra cu ponse lo stodi linji poi gapru li 0
    ##   .i pa pixra cu sraji `190px`
    ##   .i se ki'u bo re linji cu sepli su'o `47px`
    ##   .i ro namcu poi cmene pa linji cu ka'e se tcidu
  ROWS_SLOWEST = 5
    ## le ni lo valsi .a lo jufra poi traji lo ka masno cu zvati le cartu
    ##   .i mu linji cu se viska ca pa nu catlu
    ##   .i no da pu merli lo du'u le prenu cu nitcu ma kau
  WORDS_TITLE = 6
    ## le ni lo valsi cu cmene pa jufra
    ##   .i xa valsi cu banzu lo nu sisku pa jufra ne'i le selci'a
    ##   .i no da pu merli la'e di'u
  PAUSE_LONGEST* = float(max(Pace.toSeq.mapIt(it.pause)))
    ## le temci be le prenu poi traji lo ka masno
  SHARES_RULED = [25, 50, 75, 100]  ## ro klani poi pa stodi linji cu cusku ke'a ta'i lo cenpi'u



#[ ni'o ni'o ni'o lo temci ]#

func milliseconds*(timed: Timed): float = timed.ms_reading + timed.ms_drawing
  ## le mulno temci be pa valsi .a pa jufra


func titled*(text: string): string =
  ## le krasi be pa jufra noi le prenu cu ka'e sisku ke'a ne'i le selci'a
  let words = text.splitWhitespace
  result = words[0 ..< min(words.len, WORDS_TITLE)].join(" ")
  if words.len > WORDS_TITLE: result.add "…"


func toTimed*(
  parts: openArray[Part]; text: string; spent: openArray[Spent]; count: int
): seq[Timed] =
  ## dunda ro temci pa jufra poi vasru le stuzi be le temci
  ##   .i `count` cu te kancu lo jufra poi lidne le ju'agri
  ##   .i le valsi be pa jufra poi pa purci jufra cu sruri ke'a cu se jmina le purci
  ##   .i le temci poi lidne ro jufra cu se dunda le pamoi
  ##
  ## ni'o lo valsi poi no tricu cu vasru ke'a cu na jufra to `isRead` toi
  ##   .i se ki'u bo ri na se dunda gi'e na cusku li 0
  ##   .i jdima fa lo nu le temci be lo valsi poi pa purci spisa cu vasru ke'a pu lo nu ke'a se
  ##       vimcu cu cmima le mulno temci po'o
  let bounds = parts.bounds(text)
  var
    all: seq[Timed]
    starts: seq[int]
    are_read: seq[bool]
    finish = 0
  for k in 0 ..< parts.len:
    template words: untyped = parts[k].words
    if words.len == 0: continue
    if all.len > 0 and bounds[k].a < finish: all[^1].words += words.len
    else:
      starts.add bounds[k].a
      are_read.add parts[k].isRead
      all.add Timed(name: text[bounds[k]].titled, words: words.len)
    finish = max(finish, words[^1].finish)
  if all.len == 0: return
  for one in spent:
    var k = starts.high
    while k > 0 and starts[k] > one.start: dec k
    all[k].ms_reading += one.ms
  for k in 0 ..< all.len:
    if not are_read[k]: continue
    result.add all[k]
    result[^1].place = count + result.len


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
  ##   .i ji'a pa linji cu gapru li 0 va'o lo nu `most` cu du li 0
  let
    least = max(most, 1e-3) / float(TICKS_MOST)
    decade = pow(10.0, floor(log10(least)))
  var step = decade * 10
  for size in [5.0, 2.0, 1.0]:
    if size * decade >= least * (1 - 1e-9): step = size * decade
  for k in 0 .. max(1, int(ceil(most / step - 1e-9))): result.add float(k) * step


func extentCurve*(slowest: float, pace: Option[Pace]): float =
  ## le temci bu'u le pritu korbi be le kruvi
  ##   .i le kruvi be lo valsi cu vasru le linji be ro prenu
  let room = if pace.isSome: PAUSE_LONGEST else: 0.0
  max(slowest, room).ticks[^1]


func toCurve*(timed: openArray[Timed], pace = none(Pace)): Curve =
  ## kancu le klani be ro se merli bu'u ro stuzi pe le kruvi
  result.pace = pace
  if timed.len == 0: return
  var all: seq[float]
  for one in timed: all.add one.milliseconds
  all.sort
  result.extent = extentCurve(all[^1], pace)
  for k in 0 .. STEPS_CURVE:
    let mark = result.extent * float(k) / float(STEPS_CURVE)
    result.shares.add 1 - all.lowerBound(mark) / all.len
  if pace.isSome:
    for one in Pace: result.counts_late[one] = all.len - all.lowerBound(float(one.pause))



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


func toClass(pace, chosen: Pace): string =
  ## le klesi be le linji be pa prenu
  $pace & (if pace == chosen: " set" else: "")


func toHtmlName(timed: Timed): string = "<b lang=\"jbo\">" & timed.name.escaped & "</b>"
  ## pa valsi ta'i lo lojbo
  ##   .i le vi valsi cu ponse le cmene be le bangu va'o ro bangu be le papri


func toHtmlSlot(at: float; bars, tip: string; size = 1): string =
  ## pa linji .e le notci poi se viska ca lo nu le prenu cu jarco le linji
  ##   .i `--at` cu punji le notci lo nenri be le pixra
  ##   .i `size` cu jdice le ni le linji cu ganra
  ##   .i `tabindex` cu curmi lo nu pa degji cu jarco le notci
  ##   .i ku'i lo batke na jarco le notci ki'u lo nu le cartu cu cusku lo temci
  "<div class=\"slot\" tabindex=\"-1\" style=\"--at:" & at.percent(1) &
    (if size == 1: "" else: ";flex-grow:" & $size) & "\">" & bars & "<span class=\"tip\">" & tip &
    "</span></div>"


func toHtmlEnds(first, last: Message; language: Language): string =
  ## le cmene be le re fanmo be pa pixra
  "<div class=\"ends\"><span>" & MESSAGES[first][language].escaped & "</span><span>" &
    MESSAGES[last][language].escaped & "</span></div>"


func toHtmlWords(timed: openArray[Timed], pace: Pace, language: Language): string =
  ## ro valsi ca lo nu benji
  ##   .i pa linji cu cusku le valsi poi traji lo ka masno ne'i le girzu be le linji
  let
    rules = max(timed[timed.slowest].milliseconds, PAUSE_LONGEST).ticks
    top = rules[^1]
  var names: seq[string]
  for rule in rules: names.add language.number(rule)
  result = "<p class=\"unit\">ms</p><div class=\"plot\">" & toHtmlRules(rules, names) &
    "<div class=\"slots\">"
  let all = timed.len.slots
  for k, slot in all:
    template one: untyped = timed[slot.a + timed[slot].slowest]
      ## le traji be lo ka masno ne'i le girzu
    result.add toHtmlSlot((float(k) + 0.5) / float(all.len), "<i class=\"draws\" style=\"height:" &
      one.ms_drawing.percent(top) & "\"></i><i class=\"reads\" style=\"height:" &
      one.ms_reading.percent(top) & "\"></i>",
      language.wordTimed(one.toHtmlName, one.place, one.ms_reading, one.ms_drawing))
  result.add "</div>"
  for one in Pace:
    result.add "<div class=\"limit " & one.toClass(pace) & "\" style=\"bottom:" &
      float(one.pause).percent(top) & "\"><span>" & language.paced(one).escaped & "</span></div>"
  result.add "</div>" & toHtmlEnds(Message.FirstWord, Message.LastWord, language)


func toHtmlStatements(timed: openArray[Timed], language: Language): string =
  ## pa mokca be ro jufra ta'i le porsi be le selci'a
  ##   .i ro mokca cu cmima pa kruvi be fi `SVG` ki'u lo nu pa clani cukta cu vasru so'i kilto jufra
  ##   .i pa linji noi na se skari cu cusku le jufra poi traji lo ka masno ne'i le girzu be le linji
  let
    rules = timed[timed.slowest].milliseconds.ticks
    top = rules[^1]
    whole = float(timed.len)
  var
    names: seq[string]
    dots, slots: string
  for rule in rules: names.add language.number(rule)
  for k in 0 ..< timed.len:
    dots.add "M" & formatFloat(1000 * (float(k) + 0.5) / whole, ffDecimal, 1) & " " &
      formatFloat(1000 * (1 - timed[k].milliseconds / top), ffDecimal, 1) & "h0"
  for slot in timed.len.slots:
    let at = slot.a + timed[slot].slowest
    template one: untyped = timed[at]
      ## le traji be lo ka masno ne'i le girzu
    slots.add toHtmlSlot((float(at) + 0.5) / whole,
      "<i class=\"spot\" style=\"bottom:" & one.milliseconds.percent(top) & "\"></i>",
      language.statementTimed(one.toHtmlName, one.place, one.words, one.milliseconds),
      size = slot.len)
  "<p class=\"unit\">ms</p><div class=\"plot\">" & toHtmlRules(rules, names) &
    "<div class=\"slots\">" & slots & "</div><svg viewBox=\"0 0 1000 1000\" " &
    "preserveAspectRatio=\"none\" aria-hidden=\"true\"><path class=\"dots\" d=\"" & dots &
    "\"/></svg></div>" & toHtmlEnds(Message.FirstStatement, Message.LastStatement, language)


func path(points: openArray[(float, float)]): string =
  ## pa kruvi be fi `SVG` be'o noi le ni ganra .e le ni sraji be ke'a cu du li 1000
  for k, (x, y) in points:
    result.add (if k == 0: "M" else: "L") & formatFloat(1000 * x, ffDecimal, 1) & " " &
      formatFloat(1000 * (1 - y), ffDecimal, 1)


func toHtmlCurve*(curve: Curve, language: Language): string =
  ## le kruvi .e le stodi linji .e le linji be ro prenu
  ##   .i le kruvi cu cfari le mecraitemci gi'e fanmo le zmaraitemci
  var within, late: seq[(float, float)]
  let steps = curve.shares.high
  for k in 0 .. steps:
    if k < steps and curve.shares[k+1] >= 1: continue  # ro da na mleca le bavla'i stuzi
    let
      x = float(k) / float(steps)
      point = (x, 1 - curve.shares[k])
    if curve.pace.isSome and x * curve.extent > float(curve.pace.get.pause): late.add point
    else: within.add point
    if curve.shares[k] <= 0: break
  if late.len > 0 and within.len > 0: late.insert(within[^1], 0)
  result = "<div class=\"plot curve\">"
  for share in SHARES_RULED:
    result.add "<div class=\"rule\" style=\"bottom:" & $share & "%\"><span>" & $share &
      "%</span></div>"
  if curve.pace.isSome:
    for one in Pace:
      let left = float(one.pause) / curve.extent
      result.add "<div class=\"mark " & one.toClass(curve.pace.get) &
        (if left > 0.5: " before" else: "") & "\" style=\"left:" & left.percent(1) & "\"><span>" &
        MESSAGES[one.message][language].escaped & "</span><span>" &
        language.duration(float(one.pause)) & "</span></div>"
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
  order.sort(proc (a, b: int): int = cmp(pace[b].milliseconds, pace[a].milliseconds))
  order.setLen(min(order.len, ROWS_SLOWEST))
  const digits = " class=\"n\""  ## le ckaji be lo selpau be pa cartu be'o poi vasru pa namcu
  let title = (if run == Run.Words: Message.SlowestWords else: Message.SlowestStatements)
  result = "<details><summary>" & MESSAGES[title][language].escaped & "</summary><table><tr>"
  case run
  of Run.Words:
    result.add headed(Message.Word) & headed(Message.Place, digits) &
      headed(Message.Reads, digits) & headed(Message.Draws, digits) & "</tr>"
    for k in order:
      result.add "<tr><td>" & timed[k].toHtmlName & "</td><td" & digits & ">" &
        language.number(float(timed[k].place)) & "</td><td" & digits & ">" &
        language.duration(timed[k].ms_reading) & "</td><td" & digits & ">" &
        language.duration(timed[k].ms_drawing) & "</td></tr>"
  of Run.Statements:
    result.add headed(Message.Statement) & headed(Message.Place, digits) &
      headed(Message.Size, digits) & headed(Message.Reads, digits) & "</tr>"
    for k in order:
      result.add "<tr><td>" & timed[k].toHtmlName & "</td><td" & digits & ">" &
        language.number(float(timed[k].place)) & "</td><td" & digits & ">" &
        language.number(float(timed[k].words)) & "</td><td" & digits & ">" &
        language.duration(timed[k].ms_reading) & "</td></tr>"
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
  run: Run; timed: openArray[Timed]; ms_whole: float; pace: Pace; language: Language
): string =
  ## le mulno pixra be ro se merli
  ##   .i va'o lo nu no da se merli kei pa jufra cu cusku di'u
  ##   .i `ms_whole` cu temci lo nu le papri .e le genturfa'i cu tcidu le mulno selci'a
  ##   .i le te kancu be lo valsi poi se tcidu ca pa snidu cu na zasti va'o lo nu le junla na cenba
  func paragraph(class, text: string): string = "<p class=\"" & class & "\">" & text & "</p>"
  func words(message: Message): string = MESSAGES[message][language].escaped
  if timed.len == 0: return toHtmlNote(Message.Untimed, language)
  let
    slow = timed.slowest
    ms_slow = timed[slow].milliseconds
    median = timed.median.get
    size = timed.len.slots[0].len
  case run
  of Run.Words:
    let curve = timed.toCurve(some(pace))
    result = "<h2>" & Message.WordsTimed.words & "</h2>" &
      paragraph("sum", language.wordsTimed(
        timed.len, median, ms_slow, timed[slow].toHtmlName, timed[slow].place)) &
      "<p class=\"keys\"><span><i class=\"reads\"></i>" & Message.PartReads.words &
      "</span><span><i class=\"draws\"></i>" & Message.PartDraws.words & "</span></p>" &
      toHtmlWords(timed, pace, language)
    if size > 1: result.add paragraph("note", language.gathered(size))
    result.add "<h2>" & Message.WordsWithin.words & "</h2>" &
      paragraph("sum", language.late(curve.counts_late, timed.len)) &
      toHtmlCurve(curve, language) & paragraph("note", language.rated.escaped)
  of Run.Statements:
    var count = 0
    for one in timed: count += one.words
    let
      speed = (if ms_whole > 0: some(1000 * float(count) / ms_whole) else: none(float))
    result = "<h2>" & Message.StatementsTimed.words & "</h2>" &
      paragraph("sum", language.textTimed(count, timed.len, ms_whole, speed, median, ms_slow,
        timed[slow].toHtmlName, timed[slow].place)) &
      toHtmlStatements(timed, language)
    if size > 1: result.add paragraph("note", language.pointed(size))
    result.add "<h2>" & Message.StatementsWithin.words & "</h2>" &
      toHtmlCurve(timed.toCurve, language)
  result.add toHtmlSlowest(run, timed, language)
  if run == Run.Statements: result.add paragraph("note", Message.Shared.words)
  result.add toHtmlNote(Message.Unpainted, language)

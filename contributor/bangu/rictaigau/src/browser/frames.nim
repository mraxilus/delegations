## ralte le temci be ro pixra gi'e cusku le frano be lo pixra poi zmadu ro temci to `#1489` toi
##   .i ti fukpi le liste pe `contributor/ronri/pga_visualiser/src/browser/diagnostics.ts`
##       .e `timings.nim` to `Article II.9` toi
##   .i ki'u bo le vi selgu'a na ka'e pilno le selgu'a pe lo drata bangu
##   .i le liste cu ralte lo pixra be `FRAMES_WINDOW` po'o gi'e kancu ro pixra pa roi ne'i pa
##       tanxe be `MS_BUCKET`
##   .i se ki'u bo pa nu ralte pa pixra cu temci lo re nu ciska po'o
##   .i ku'i le klani be lo tanxe cu du `BUCKETS` gi'e se pilno ca ro nu kancu
##   .i pa pixra poi zmadu le romoi tanxe cu zvati le romoi tanxe gi'e na se vimcu
##   .i le skari cu cusku le sutra be pa pixra ta'i le lerpoi pe `MARKS`
##   .i le skari pe `Band.Poor` cu se pilno ro roi ba `60` gi'e cusku no drata klesi
##   .i ro pixra cu ponse le gunka be vo'a ta'i ro klesi be lo nu gunka to `Work` toi
##   .i ro klesi cu se cmene le cfari be lo nu gunka
##   .i ki'u bo pa nu gunka poi pa drata nu gunka cu cfari ke'a cu zvati le klesi be le cfari
##   .i le liste cu cusku le gunka be ro pixra poi zmadu le temci pe `RATE_LEAST` po'o
##   .i ki'u bo pa pixra poi masno cu na se fliba ro sutra pixra to `split` toi
##   .i ro nu gunka cu ponse le klani be lo se zbasu be vo'a ji'a ta'i ro klesi pe `Count` to
##       `#1489D12 a` toi
##   .i ki'u bo le temci po'o na cusku le krinu be pa masno pixra
##   .i le liste be lo nu gunka cu se porsi le traji clani nu gunka to `rows` toi
##   .i ki'u bo le pamoi linji cu cusku le nu gunka poi traji lo ka zmadu `MS_TASK_MOST`

{.experimental: "strictFuncs".}


const  # lo stodi pe le liste be lo temci be lo pixra
  RATE_LEAST* = 120.0
    ## le traji cmalu klani be lo pixra ca pa snidu poi le papri cu se pilno to `#1489` toi
    ##   .i ti du le lerpoi poi `Architect` cu cuxna ke'a
  RATE_FAST* = 2.0 * RATE_LEAST  ## le klani be lo pixra ca pa snidu pe le sutra lerpoi
  SECONDS_WINDOW = 17.0
    ## le temci poi le liste cu ralte ke'a to `s` toi
    ##   .i ri clani lo nu ralte pa nu denpa
    ##   .i ku'i ri cmalu lo nu ri cliva ba so'u snidu
    ##   .i ti fukpi le namcu pe `pga_visualiser` ki'u lo nu re liste cu simsa
  FRAMES_WINDOW* = int(SECONDS_WINDOW * RATE_LEAST)
    ## le klani be lo pixra poi le liste cu ralte ke'a
  MS_BUCKET* = 0.5
    ## le ni clani be pa tanxe to `ms` toi
    ##   .i le temci be pa pixra pe `RATE_LEAST` cu vasru lo 16 tanxe
  RATE_SLOWEST = 1.0
    ## le klani be lo pixra ca pa snidu pe le romoi lerpoi
    ##   .i pa pixra poi temci za'u pa snidu cu zvati le romoi tanxe gi'e cusku lo ka masno po'o
  BUCKETS* = int(1000.0 / RATE_SLOWEST / MS_BUCKET) + 2
    ## le klani be lo tanxe
    ##   .i le romoi lerpoi cu zvati le tanxe poi lidne le romoi tanxe
  MS_TASK_MOST* = 4.0
    ## le traji clani temci be pa nu gunka poi le papri cu zukte ke'a fi lo pa nu cpedu to `ms` toi
    ##   .i ti du le temci poi `Architect` cu cuxna ke'a to `#1489` toi
    ##   .i ba le temci le papri cu kakne lo nu spuda pa drata nu cpedu



type  # lo liste be lo temci be lo pixra
  Band* {.pure.} = enum  ## le klesi be le sutra be pa pixra
    Fast  ## pa pixra poi na zmadu le temci pe `RATE_FAST`
    Good  ## pa pixra poi na zmadu le temci pe `RATE_LEAST`
    Fair  ## pa pixra poi na zmadu le temci pe `60`
    Poor  ## pa pixra poi zmadu le temci pe `60`

  Mark* = object  ## pa lerpoi pe pa klani be lo pixra ca pa snidu
    ms*: float  ## le temci be pa pixra to `ms` toi
    label*: string  ## le cmene be le lerpoi
    band*: Band  ## le klesi be le pixra poi na zmadu le temci

  Work* {.pure.} = enum  ## le klesi be lo nu gunka ca pa pixra ta'i le cfari be vo'a
    Typing  ## lo nu ciska .a lo nu cuxna lo lerfu
    Pointing  ## lo nu pilno le pevycpu ne'i le selci'a
    Scrolling  ## lo nu muvdu le papri .a lo nu cenba le ni barda be le papri
    Controls  ## lo nu pilno pa batke .a pa liste
    Reading  ## lo nu jmina lo se spuda be le gunka
    Drawing  ## lo nu pixra lo pagbu .e lo cmene be lo linji
    Loading  ## lo nu pixra ja vimcu lo pagbu poi jibni le se viska
    Profiling  ## lo nu pixra le liste be lo temci be lo pixra
    Browser  ## lo nu le skami cu ganra gi'e pixra ba ro nu gunka pe le papri
    Untimed  ## le temci poi no nu gunka poi se ralte cu pilno ke'a

  Count* {.pure.} = enum  ## le klesi be lo se zbasu poi le liste cu kancu ke'a
    Copies  ## ro nu fukpi pa dacti .e ro nu fukpi poi pa drata nu fukpi cu vasru ke'a
    Objects  ## lo cnino dacti poi pa nu fukpi cu zbasu ke'a
    Elements  ## lo dacti be le papri poi pa nu gunka cu zbasu ke'a

  Tally* = object  ## le gunka be pa pixra ta'i ro klesi
    spent*: array[Work, float32]  ## le temci be ro klesi to `ms` toi
    longest*: array[Work, float32]  ## le traji clani nu gunka be ro klesi to `ms` toi
    calls*: array[Work, int32]  ## le klani be lo nu gunka be ro klesi
    over*: array[Work, int32]  ## le klani be lo nu gunka poi zmadu `MS_TASK_MOST`
    made*: array[Count, array[Work, int32]]  ## le klani be lo se zbasu be ro klesi
    sums: array[Count, int32]  ## le sumji be `made` ro klesi be lo nu gunka

  FrameTimes* = object  ## le liste be le romoi pixra .e le tanxe be ro pixra
    times: array[FRAMES_WINDOW, float32]  ## le temci be ro pixra ne'i le sirji
    tallies: array[FRAMES_WINDOW, Tally]  ## le gunka be ro pixra ne'i le sirji
    open: Tally  ## le gunka be le pixra poi ca fasnu
    buckets: array[BUCKETS, int32]  ## le klani be lo pixra ne'i ro tanxe
    at: int  ## le stuzi be le bavla'i pixra ne'i le sirji
    count: int  ## le klani be lo pixra poi le liste cu ralte ke'a

  Split* = object  ## le gunka be lo klesi be lo pixra ta'i ro klesi be lo nu gunka
    every*: array[Work, float]  ## le mijyzmi be ro pixra to `ms` toi
    over*: array[Work, float]  ## le mijyzmi be ro pixra poi zmadu le temci pe `RATE_LEAST`
    count_over*: int  ## le klani be lo pixra poi zmadu le temci pe `RATE_LEAST`
    slowest*: array[Work, float]  ## le gunka be le traji masno pixra
    ms_slowest*: float  ## le temci be le traji masno pixra

  Row* = object  ## pa linji be le liste be lo nu gunka
    work*: Work  ## le klesi be lo nu gunka
    calls*: int  ## le klani be lo nu gunka
    longest*: float  ## le traji clani nu gunka to `ms` toi
    over*: int  ## le klani be lo nu gunka poi zmadu `MS_TASK_MOST`

  Made* = object  ## le klani be lo se zbasu be lo klesi be lo pixra
    every*: array[Count, float]  ## le mijyzmi be ro pixra
    over*: array[Count, float]  ## le mijyzmi be ro pixra poi zmadu le temci pe `RATE_LEAST`
    slowest*: array[Count, int]  ## le klani be lo se zbasu be le traji masno pixra
    most*: array[Count, array[Work, int]]
      ## le traji klani be lo se zbasu be ro klesi be lo nu gunka ca pa pixra
      ##   .i ro klesi be lo se zbasu cu ponse le traji be vo'a
      ##   .i se ki'u bo le ci klani be pa klesi be lo nu gunka cu ka'e se zbasu ca lo ci pixra


const
  MARKS*: array[8, Mark] = [
    Mark(ms: 1000.0 / RATE_FAST, label: "240", band: Band.Fast),
    Mark(ms: 1000.0 / RATE_LEAST, label: "120", band: Band.Good),
    Mark(ms: 1000.0 / 60.0, label: "60", band: Band.Fair),
    Mark(ms: 1000.0 / 30.0, label: "30", band: Band.Poor),
    Mark(ms: 1000.0 / 15.0, label: "15", band: Band.Poor),
    Mark(ms: 1000.0 / 10.0, label: "10", band: Band.Poor),
    Mark(ms: 1000.0 / 5.0, label: "5", band: Band.Poor),
    Mark(ms: 1000.0 / RATE_SLOWEST, label: "1", band: Band.Poor),
  ]
    ## ro lerpoi ta'i le porsi be le temci
    ##   .i `band` cu se tcidu fi le pamoi lerpoi poi le temci be pa pixra na zmadu ke'a



func bucket*(ms: float): int =
  ## le tanxe poi pa pixra be le temci `ms` cu zvati ke'a
  ##   .i pa pixra poi zmadu le romoi tanxe cu zvati le romoi tanxe
  if ms <= 0.0: return 0
  min(int(ms / MS_BUCKET), BUCKETS - 1)


func band*(ms: float): Band =
  ## le klesi be le sutra be pa pixra be le temci `ms`
  for mark in MARKS[0..2]:
    if ms <= mark.ms: return mark.band
  Band.Poor


func added*(tally: var Tally, work: Work, ms: float) =
  ## jmina pa nu gunka be le klesi `work` be le temci `ms` le gunka be pa pixra
  tally.spent[work] += float32(ms)
  tally.longest[work] = max(tally.longest[work], float32(ms))
  inc tally.calls[work]
  if ms > MS_TASK_MOST: inc tally.over[work]


func added*(tally: var Tally, work: Work, count: Count, made: int) =
  ## jmina le se zbasu be pa nu gunka be le klesi `work` le gunka be pa pixra
  ##   .i `made` cu klani ri
  tally.made[count][work] += int32(made)
  tally.sums[count] += int32(made)


func closed*(tally: var Tally, ms: float) =
  ## ciska le temci poi no nu gunka poi se ralte cu pilno ke'a ne'i le pixra
  ##   .i ri vasru lo nu denpa le bavla'i pixra .e lo nu le skami cu gunka gi'e na se ralte
  ##   .i ki'u bo le gunka be ro klesi cu sumji le temci be le pixra
  ##   .i va'o lo nu ro nu gunka cu zmadu `ms` kei le temci poi na se ralte cu du li 0
  var measured = 0.0
  for work in Work.Typing..Work.Browser: measured += float(tally.spent[work])
  tally.spent[Work.Untimed] = float32(max(0.0, ms - measured))


func recorded*(frames: var FrameTimes, ms: float) =
  ## ralte pa pixra .e le gunka be ri gi'e vimcu le pixra poi traji tolci'o va'o lo nu culno
  ##   .i le gunka be le pixra cu se fukpi ro namcu pa roi po'o gi'e se kunti
  ##   .i ki'u bo pa nu ralte cu cupra no cnino liste to `nimCopy` toi
  if frames.count == FRAMES_WINDOW:
    let leaving = bucket(float(frames.times[frames.at]))
    dec frames.buckets[leaving]
  else: inc frames.count
  frames.times[frames.at] = float32(ms)
  inc frames.buckets[bucket(ms)]
  frames.open.closed(ms)
  template slot: untyped = frames.tallies[frames.at]
  for work in Work:
    (slot.spent[work], slot.longest[work]) = (frames.open.spent[work], frames.open.longest[work])
    (slot.calls[work], slot.over[work]) = (frames.open.calls[work], frames.open.over[work])
    (frames.open.spent[work], frames.open.longest[work]) = (0'f32, 0'f32)
    (frames.open.calls[work], frames.open.over[work]) = (0'i32, 0'i32)
    for count in Count:
      slot.made[count][work] = frames.open.made[count][work]
      frames.open.made[count][work] = 0
  for count in Count: (slot.sums[count], frames.open.sums[count]) = (frames.open.sums[count], 0'i32)
  frames.at = (frames.at + 1) mod FRAMES_WINDOW


func len*(frames: FrameTimes): int = frames.count
  ## le klani be lo pixra poi le liste cu ralte ke'a


func sharesOver*(frames: FrameTimes, shares: var array[BUCKETS, float]): int =
  ## ciska le frano be lo pixra poi le temci be ke'a cu dunli ja zmadu ro tanxe gi'e dunda le
  ##     klani be lo pixra
  ##   .i le liste cu kancu ro tanxe pa roi po'o ta'i le porsi poi cfari fi le romoi tanxe
  var running = 0
  for k in countdown(BUCKETS - 1, 0):
    running += frames.buckets[k]
    shares[k] = if frames.count == 0: 0.0 else: running / frames.count
  frames.count


func span*(frames: FrameTimes): (int, int) =
  ## le pamoi .e le romoi tanxe poi vasru pa pixra to `(-1, -1)` va'o lo nu no pixra cu zvati toi
  result = (-1, -1)
  for k in 0..<BUCKETS:
    if frames.buckets[k] == 0: continue
    if result[0] < 0: result[0] = k
    result[1] = k


func oneInHundred*(shares: array[BUCKETS, float]): float =
  ## le traji clani temci poi pa lo 100 pixra cu dunli ja zmadu ke'a to `ms` toi
  for k in countdown(BUCKETS - 1, 0):
    if shares[k] >= 0.01: return float(k) * MS_BUCKET
  0.0


func rowsLabel*(lefts, widths: openArray[float]): seq[int] =
  ## le linji be ro cmene be lo lerpoi poi `lefts` .e `widths` cu stuzi ke'a
  ##   .i pa cmene cu zvati le traji cmalu linji poi no drata cmene be ke'a cu pencu ke'a
  ##   .i se ki'u bo re cmene be pa linji na pencu
  ##   .i ro cmene cu se porsi le stuzi be vo'a
  ##   .i ki'u bo pa cmene poi lidne cu pritu le romoi cmene be pa linji
  var rights: seq[float]  # le pritu stuzi be le romoi cmene be ro linji
  for k in 0..<lefts.len:
    var row = 0
    while row < rights.len and rights[row] > lefts[k]: inc row
    if row == rights.len: rights.add 0.0
    rights[row] = lefts[k] + widths[k]
    result.add row


func added*(frames: var FrameTimes, work: Work, ms: float) =
  ## jmina pa nu gunka be le klesi `work` be le temci `ms` le pixra poi ca fasnu
  frames.open.added(work, ms)


func emptied*(frames: var FrameTimes) =
  ## vimcu ro nu gunka be le pixra poi ca fasnu
  ##   .i le liste cu pilno ti ca lo nu le pamoi pixra cu cfari ba lo nu ri kalri
  ##   .i ki'u bo le gunka be le pixra poi le liste pu binxo lo ganlo ca ke'a na zvati pa temci
  frames.open = Tally()


func added*(frames: var FrameTimes, work: Work, count: Count, made: int) =
  ## jmina le se zbasu be pa nu gunka be le klesi `work` le pixra poi ca fasnu
  ##   .i `made` cu klani ri
  frames.open.added(work, count, made)


func split*(frames: FrameTimes): Split =
  ## le gunka be ro pixra .e ro pixra poi zmadu le temci pe `RATE_LEAST` .e le traji masno pixra
  ##   .i le liste cu kancu ro pixra pa roi po'o
  let ms_budget = 1000.0 / RATE_LEAST
  var slowest = -1
  for k in 0..<frames.count:
    let ms = float(frames.times[k])
    for work in Work: result.every[work] += float(frames.tallies[k].spent[work])
    if slowest < 0 or ms > float(frames.times[slowest]): slowest = k
    if ms <= ms_budget: continue
    inc result.count_over
    for work in Work: result.over[work] += float(frames.tallies[k].spent[work])
  if slowest < 0: return
  for work in Work:
    result.every[work] /= float(frames.count)
    if result.count_over > 0: result.over[work] /= float(result.count_over)
    result.slowest[work] = float(frames.tallies[slowest].spent[work])
  result.ms_slowest = float(frames.times[slowest])


func rows*(frames: FrameTimes): seq[Row] =
  ## ro klesi be lo nu gunka poi fasnu ne'i le liste ta'i le porsi be le traji clani nu gunka
  ##   .i le temci poi na se ralte cu na se liste
  ##   .i re linji poi dunli le traji clani nu gunka cu se porsi le klesi
  var lut_row_by_work: array[Work, Row]
  for k in 0..<frames.count:
    for work in Work.Typing..Work.Browser:
      template row: untyped = lut_row_by_work[work]
      row.calls += int(frames.tallies[k].calls[work])
      row.longest = max(row.longest, float(frames.tallies[k].longest[work]))
      row.over += int(frames.tallies[k].over[work])
  for work in Work.Typing..Work.Browser:
    if lut_row_by_work[work].calls == 0: continue
    var row = lut_row_by_work[work]
    row.work = work
    var at = result.len
    while at > 0 and result[at-1].longest < row.longest: dec at
    result.insert(row, at)


func made*(frames: FrameTimes): Made =
  ## le klani be lo se zbasu be ro pixra .e ro masno pixra .e le traji masno pixra .e ro klesi be lo
  ##     nu gunka
  ##   .i pa pixra cu masno va'o lo nu ri zmadu le temci pe `RATE_LEAST` to `split` toi
  ##   .i le liste cu kancu ro pixra pa roi po'o
  ##   .i ti na tcidu ro klesi be lo nu gunka ca pa pixra poi zbasu no da
  let ms_budget = 1000.0 / RATE_LEAST
  var (count_over, slowest) = (0, -1)
  for k in 0..<frames.count:
    let
      ms = float(frames.times[k])
      is_over = ms > ms_budget
      is_slowest = slowest < 0 or ms > float(frames.times[slowest])
    if is_over: inc count_over
    if is_slowest: slowest = k
    for count in Count:
      let sum = int(frames.tallies[k].sums[count])
      if is_slowest: result.slowest[count] = sum
      if sum == 0: continue
      result.every[count] += float(sum)
      if is_over: result.over[count] += float(sum)
      for work in Work:
        result.most[count][work] =
          max(result.most[count][work], int(frames.tallies[k].made[count][work]))
  for count in Count:
    result.every[count] /= float(max(1, frames.count))
    result.over[count] /= float(max(1, count_over))


func works*(made: Made): seq[Work] =
  ## ro klesi be lo nu gunka poi zbasu su'o da ta'i le porsi be le traji klani be lo nu fukpi
  ##   .i re klesi poi dunli le klani cu se porsi le klesi
  ##   .i ki'u bo le pamoi linji cu cusku le nu gunka poi fukpi so'i dacti
  for work in Work:
    var is_making = false
    for count in Count:
      if made.most[count][work] > 0: is_making = true
    if not is_making: continue
    var at = result.len
    while at > 0 and made.most[Count.Copies][result[at-1]] < made.most[Count.Copies][work]: dec at
    result.insert(work, at)

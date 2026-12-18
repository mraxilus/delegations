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
  FRAMES_WINDOW* = int(SECONDS_WINDOW * RATE_LEAST)
    ## le klani be lo pixra poi le liste cu ralte ke'a
  MS_BUCKET* = 0.5  ## le ni clani be pa tanxe to `ms` toi
  RATE_SLOWEST = 1.0  ## le klani be lo pixra ca pa snidu pe le romoi lerpoi
  BUCKETS* = int(1000.0 / RATE_SLOWEST / MS_BUCKET) + 2
    ## le klani be lo tanxe
    ##   .i le romoi lerpoi cu zvati le tanxe poi lidne le romoi tanxe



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

  FrameTimes* = object  ## le liste be le romoi pixra .e le tanxe be ro pixra
    times: array[FRAMES_WINDOW, float32]  ## le temci be ro pixra ne'i le sirji
    buckets: array[BUCKETS, int32]  ## le klani be lo pixra ne'i ro tanxe
    at: int  ## le stuzi be le bavla'i pixra ne'i le sirji
    count: int  ## le klani be lo pixra poi le liste cu ralte ke'a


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


func recorded*(frames: var FrameTimes, ms: float) =
  ## ralte pa pixra gi'e vimcu le pixra poi traji tolci'o va'o lo nu le liste cu culno
  if frames.count == FRAMES_WINDOW:
    let leaving = bucket(float(frames.times[frames.at]))
    dec frames.buckets[leaving]
  else: inc frames.count
  frames.times[frames.at] = float32(ms)
  inc frames.buckets[bucket(ms)]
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

## Hold each source of dance that speaks at moments, live or recorded, in one form.
##
##   Stream is one source, as camera, sensor, or pose that some model gave.
##     Sample of it is moment, and place for each part that source can speak of.
##     Parts are enum and width is number, so compiler refuses sensor where camera is asked.
##   Trust belongs to part, and never to whole sample: camera loses one wrist and keeps other.
##     It is one over square of spread, so part that nobody saw has nought.
##       Nought adds nothing wherever readings are weighed together, with no case of its own.
##     Reader never meets that nought, since it gets no reading at all (Article IV.4).
##   Live source is recording whose end still moves.
##     New samples go on end alone, and nothing before them ever changes.
##     So reader asks both alike for what stood at moment, and never knows which one it reads.
##     Cost: reading after last sample but one may move once next one comes, by its bend alone.
##   Samples keep time of their own device, and stream keeps clock that turns it into session's.
##     Better clock at end of dance then costs one field, and rewrites no sample.
##   Curve through four samples reads between them, and not straight line.
##     Marks of salsa, 15 times each second: line missed by 6.1 mm, and curve by 3.0 mm.
##       Measured 2026-12-26 on one dance of CoMPAS3D, against every second frame, left out.
##     Cost: four samples are found for each part, and not two.
##   Prediction is stream of same parts and width as source it stands in for.
##   Stream refuses sample that holds what is no number, at its door.
##     So whoever reads it, or keeps it in file, meets none.
##   Each stream takes its storage once, as it is opened, and never grows (Article IV.6).
##     Cost: recording has longest time set beforehand, and `add` says when it is full.
##   Numbers are 32-bit, which hold each count of 16-bit sensor exactly.
##     Cost: number of seven digits is finest that they keep.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ./clocks

export clocks


type  #  Define reading, sample, and stream that holds them.
  Trust* = distinct float32
    ## Define what number is worth: one over square of how far off it may be.

  Reading*[W: static int] = object  ## Define what source says of one part.
    value*: array[W, float32]
    trust*: Trust

  Row*[P: enum, W: static int] = array[P, Option[Reading[W]]]
    ## Define what source says of each of its parts, and none where it saw nothing.

  Sample*[P: enum, W: static int] = object  ## Define what source says at one moment of its own.
    at*: Tick
    row*: Row[P, W]

  Adding* {.pure.} = enum  ## Define what became of sample that was handed in.
    Added,
    Late,  ## Say that it is no later than last one, as packet that came out of order.
    Full,
    Wrong  ## Say that it holds what is no number, trust, chance or moment.

  Between* {.pure.} = enum  ## Define what stands between two samples.
    Curve,  ## Let place go on smoothly, as limb does.
    Step  ## Let last sample stand until next, as frame of film or camera on tripod does.

  Stream*[P: enum, W: static int] = object  ## Define one source over time.
    clock*: Clock  ## Hold clock of device, which finer marks may replace.
    between: Between
    gap: Span  ## Hold longest time that stream is read across, or that sample stands.
    bound: int  ## Count samples held; storage past them is empty.
    ticks: seq[Tick]
    values: seq[array[P, array[W, float32]]]
    trusts: seq[array[P, Trust]]

  Miss* = object  ## Define how far prediction stands off one part of its source.
    error*: float32  ## Hold root of mean square of miss, over each number of part.
    excess*: float32
      ## Hold what is left of miss once spread of source itself is taken off.
      ##   Nought says that prediction is as good as source can tell.
    surprise*: float32
      ## Hold square of miss over square of what both spreads foretell: one is honest.
      ##   Above one, prediction claims more than it knows.

  Comparison*[P: enum] = object  ## Define how prediction stands to its source, by part.
    miss*: array[P, Option[Miss]]  ## Hold none where prediction read nothing that source saw.
    share*: array[P, float32]  ## Hold how much of what source saw had prediction, as share.


const FOREVER* = Span(int64.high)  ## Let sample stand until next one, however late that comes.



#[ Trust ]#

func `==`*(a, b: Trust): bool {.borrow.}
func `<`*(a, b: Trust): bool {.borrow.}
func `<=`*(a, b: Trust): bool {.borrow.}
func `$`*(trust: Trust): string {.borrow.}

func isNumber(value: float32): bool = abs(value) < Inf
  ## Say whether value is number that can be reckoned with.

func toTrust*(spread: float32): Trust =
  ## Get trust of number that may be so far off; spread is above nought, as nothing is exact.
  let trust = 1 / (spread * spread)
  doAssert spread > 0 and trust.isNumber,
    &"Spread must be above nought, and far enough; got `{spread}`."
  Trust(trust)

func spread*(trust: Trust): float32 = 1 / sqrt(float32(trust))
  ## Get how far off number of such trust may be.

func min*(a, b: Trust): Trust = (if a < b: a else: b)
  ## Get lesser trust of two.



#[ Stream ]#

func initStream*[P: enum, W: static int](
  capacity: int, gap: Span, between = Between.Curve, clock = Clock()
): Stream[P, W] =
  ## Open stream for so many samples at most, that is read across no longer gap.
  Stream[P, W](
    clock: clock,
    between: between,
    gap: gap,
    ticks: newSeq[Tick](capacity),
    trusts: newSeq[array[P, Trust]](capacity),
    values: newSeq[array[P, array[W, float32]]](capacity),
  )


func len*(stream: Stream): int = stream.bound
  ## Count samples that stream holds.

func between*(stream: Stream): Between = stream.between
  ## Get what stands between two samples.

func gap*(stream: Stream): Span = stream.gap
  ## Get longest time that stream is read across, or that sample stands.


func reading[P, W](stream: Stream[P, W]; i: int; part: P): Option[Reading[W]] =
  ## Get what sample says of part; none where it saw nothing of it.
  if float32(stream.trusts[i][part]) == 0: return none(Reading[W])
  some(Reading[W](trust: stream.trusts[i][part], value: stream.values[i][part]))


func `[]`*[P, W](stream: Stream[P, W], i: int): Sample[P, W] =
  ## Get sample by its place, first one at nought.
  doAssert i in 0..<stream.bound, &"Sample must be held; got `{i}` of `{stream.bound}`."
  result.at = stream.ticks[i]
  for part in P: result.row[part] = stream.reading(i, part)


func isRight*(reading: Reading): bool =
  ## Say whether reading holds numbers that can be reckoned with.
  for value in reading.value:
    if not value.isNumber: return false
  float32(reading.trust).isNumber and float32(reading.trust) >= 0


func isRight(sample: Sample): bool =
  ## Say whether sample holds moment and numbers that can be reckoned with.
  if not sample.at.isWithin: return false
  for reading in sample.row:
    if reading.isSome and not reading.get.isRight: return false
  true


func add*[P, W](stream: var Stream[P, W], sample: Sample[P, W]): Adding =
  ## Put sample on end of stream, where it comes after last one and there is room.
  ##   Hot path: runs once for each sample of each source.
  ##     Allocates nothing, as its code reads; no law counts that.
  if stream.bound == stream.ticks.len: return Adding.Full
  if stream.bound > 0 and sample.at <= stream.ticks[stream.bound-1]: return Adding.Late
  if not sample.isRight: return Adding.Wrong
  stream.ticks[stream.bound] = sample.at
  for part in P:
    if sample.row[part].isNone: continue  # Storage is empty, so trust of part stays nought.
    stream.trusts[stream.bound][part] = sample.row[part].get.trust
    stream.values[stream.bound][part] = sample.row[part].get.value
  inc stream.bound
  Adding.Added


func before(stream: Stream, at: Tick): int =
  ## Find last sample that is no later than moment; one before first where none is.
  ##   Halves what is left each time: 17 steps for ten minutes at 208 Hz.
  var (low, high) = (0, stream.bound)
  while low < high:
    let middle = (low + high) div 2
    if stream.ticks[middle] <= at: low = middle + 1 else: high = middle
  low - 1


func seen(stream: Stream; start, step: int; part: auto; since: Tick): int =
  ## Find nearest sample from start that saw part, no further from moment than gap; -1 where none.
  ##   Linear in samples of one gap, and never in length of stream.
  var i = start
  while i in 0..<stream.bound:
    let far = if step < 0: since - stream.ticks[i] else: stream.ticks[i] - since
    if stream.gap < far: return -1
    if float32(stream.trusts[i][part]) != 0: return i
    i += step
  -1


func slope(stream: Stream; a, b, c: int; part: auto; k: int): float =
  ## Say how fast number goes at middle one of three samples, off parabola through all three.
  let
    (before, after) = ((stream.ticks[b] - stream.ticks[a]).toSeconds,
                       (stream.ticks[c] - stream.ticks[b]).toSeconds)
    rise_before = float(stream.values[b][part][k] - stream.values[a][part][k]) / before
    rise_after = float(stream.values[c][part][k] - stream.values[b][part][k]) / after
  (rise_before * after + rise_after * before) / (before + after)


func readPart[P, W](stream: Stream[P, W]; at: Tick; i: int; part: P): Option[Reading[W]] =
  ## Read one part at moment, off samples about `i` that saw it.
  let b = stream.seen(i, -1, part, at)
  if b < 0: return none(Reading[W])
  if stream.between == Between.Step or stream.ticks[b] == at: return stream.reading(b, part)
  let c = stream.seen(i + 1, 1, part, stream.ticks[b])
  if c < 0: return none(Reading[W])

  # Lay curve through two samples about moment, that leaves each as its own neighbour bids.
  let
    a = stream.seen(b - 1, -1, part, stream.ticks[b])
    d = stream.seen(c + 1, 1, part, stream.ticks[c])
    whole = (stream.ticks[c] - stream.ticks[b]).toSeconds
    t = (at - stream.ticks[b]).toSeconds / whole
  var reading = Reading[W](trust: min(stream.trusts[b][part], stream.trusts[c][part]))
  for k in 0..<W:
    let
      (first, last) = (float(stream.values[b][part][k]), float(stream.values[c][part][k]))
      line = (last - first) / whole
      leave = (if a < 0: line else: stream.slope(a, b, c, part, k)) * whole
      reach = (if d < 0: line else: stream.slope(b, c, d, part, k)) * whole
      rise = last - first
      (square, cube) = (3.0 * rise - 2.0 * leave - reach, leave + reach - 2.0 * rise)
    reading.value[k] = float32(first + t * (leave + t * (square + t * cube)))
  some(reading)


func readAt[P, W](stream: Stream[P, W]; at: Tick; hidden: set[P]): Row[P, W] =
  ## Read each part at moment of device itself, but for hidden ones.
  let i = stream.before(at)
  for part in P:
    if part notin hidden: result[part] = stream.readPart(at, i, part)


func read*[P, W](stream: Stream[P, W]; at: Instant; hidden: set[P] = {}): Row[P, W] =
  ## Read what source says of each part at moment of session.
  ##   None for part outside samples or in gap: nothing is guessed here.
  ##     Model that guesses writes stream of its own.
  ##   Parts in `hidden` give none, as if source had never seen them, and no sample changes.
  ##     So model learns to give them back, and source itself judges it.
  stream.readAt(stream.clock.toDevice(at), hidden)



#[ Judgement ]#

func compared*[P, W](prediction, source: Stream[P, W]): Comparison[P] =
  ## Judge prediction by source it stands in for, at each moment and part that source saw.
  ##   Prediction that leaves some out is judged on rest, and `share` says how many it read.
  ##   Two streams of one clock are read by its ticks, for way to session and back rounds them.
  let is_same = prediction.clock == source.clock
  var
    counts, saw: array[P, int]
    misses, noises, surprises: array[P, float]
  for i in 0..<source.bound:
    let guess =
      if is_same: prediction.readAt(source.ticks[i], {})
      else: prediction.read(source.clock.toSession(source.ticks[i]))
    for part in P:
      let truth = source.reading(i, part)
      if truth.isNone: continue
      inc saw[part]
      if guess[part].isNone: continue
      inc counts[part]
      let (noise, doubt) = (truth.get.trust.spread^2, guess[part].get.trust.spread^2)
      var miss = 0.0
      for k in 0..<W: miss += float(guess[part].get.value[k] - truth.get.value[k])^2 / float(W)
      misses[part] += miss
      noises[part] += noise
      surprises[part] += miss / (noise + doubt)
  for part in P:
    if counts[part] == 0: continue
    let count = float(counts[part])
    result.miss[part] = some(Miss(
      error: float32(sqrt(misses[part] / count)),
      excess: float32(sqrt(max(0.0, (misses[part] - noises[part]) / count))),
      surprise: float32(surprises[part] / count)))
    result.share[part] = float32(count / float(saw[part]))

## Hold every source of dance in one form, live or recorded.
##
##   Stream is one source, as camera, sensor, or pose that some model gave.
##     Sample of it is moment, row of numbers, and how far off those numbers may be.
##   Live source is recording whose end still moves.
##     New samples go on end alone, and nothing before them ever changes.
##     So reader asks both alike for what stood at moment, and never knows which one it reads.
##   Gap is no sample at all.
##     Reader gets none across gap longer than stream allows, so no filler is taken for reading.
##   Prediction is stream of same width as source it stands in for, so `compared` judges it.
##   Each stream takes its storage once, as it is opened, and never grows (Article IV.6).
##     Cost: recording has longest time set beforehand, and `add` says when it is full.
##       Ten minutes of one sensor of six numbers at 208 Hz take 4.5 MB.
##   Rows are 32-bit, as sensors and files are; moments are whole nanoseconds.
##     Cost: number of seven digits is finest that row keeps.
##   Two samples blend number by number.
##     Cost: angle that wraps must be unwound before it is added.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]


type  #  Define moments, rows, and stream that holds them.
  Instant* = distinct int64  ## Define moment on one clock, in nanoseconds.
  Span* = distinct int64  ## Define time from one moment to other, in nanoseconds.

  Row*[W: static int] = array[W, float32]  ## Define numbers of one sample.

  Sample*[W: static int] = object  ## Define what one source says at one moment.
    at*: Instant
    row*: Row[W]
    spread*: float32  ## Hold how far off numbers may be, in unit of source; nought where exact.

  Adding* {.pure.} = enum  ## Define what became of sample that was handed in.
    Added,
    Late,  ## Say that it is no later than last one, as packet that came out of order.
    Full

  Stream*[W: static int] = object  ## Define one source over time.
    gap: Span  ## Hold longest time between two samples that is read across.
    bound: int  ## Count samples held; storage past them is empty.
    moments: seq[Instant]
    rows: seq[Row[W]]
    spreads: seq[float32]

  Comparison*[W: static int] = object  ## Define how far prediction stands off its source.
    error*: Row[W]  ## Hold root of mean square of each number, over samples that were read.
    count*: int  ## Count samples of source that prediction had reading for.
    share*: float  ## Hold them as share of all samples of source.


const NANOS_SECOND = 1_000_000_000  ## Count nanoseconds in second.



#[ Moments ]#

func `==`*(a, b: Instant): bool {.borrow.}
func `<`*(a, b: Instant): bool {.borrow.}
func `<=`*(a, b: Instant): bool {.borrow.}
func `$`*(at: Instant): string {.borrow.}
func `==`*(a, b: Span): bool {.borrow.}
func `<`*(a, b: Span): bool {.borrow.}
func `<=`*(a, b: Span): bool {.borrow.}

func `-`*(a, b: Instant): Span = Span(int64(a) - int64(b))
  ## Read time from second moment to first.

func `+`*(at: Instant, span: Span): Instant = Instant(int64(at) + int64(span))
  ## Go on from moment by span.

func toSpan*(seconds: float): Span = Span(int64(round(seconds * float(NANOS_SECOND))))
  ## Get span of so many seconds, to nearest nanosecond.

func toSeconds*(span: Span): float = float(int64(span)) / float(NANOS_SECOND)
  ## Get seconds of span.



#[ Stream ]#

func initStream*[W: static int](capacity: int, gap: Span): Stream[W] =
  ## Open stream for so many samples at most, that is read across no longer gap.
  Stream[W](
    gap: gap,
    moments: newSeq[Instant](capacity),
    rows: newSeq[Row[W]](capacity),
    spreads: newSeq[float32](capacity),
  )


func len*(stream: Stream): int = stream.bound
  ## Count samples that stream holds.


func `[]`*[W: static int](stream: Stream[W], i: int): Sample[W] =
  ## Get sample by its place, first one at nought.
  doAssert i in 0..<stream.bound, &"Sample must be held; got `{i}` of `{stream.bound}`."
  Sample[W](at: stream.moments[i], row: stream.rows[i], spread: stream.spreads[i])


func add*[W: static int](stream: var Stream[W], sample: Sample[W]): Adding =
  ## Put sample on end of stream, where it comes after last one and there is room.
  ##   Hot path: runs once for each sample of each source, and allocates nothing.
  if stream.bound == stream.moments.len: return Adding.Full
  if stream.bound > 0 and sample.at <= stream.moments[stream.bound-1]: return Adding.Late
  stream.moments[stream.bound] = sample.at
  stream.rows[stream.bound] = sample.row
  stream.spreads[stream.bound] = sample.spread
  inc stream.bound
  Adding.Added


func before(stream: Stream, at: Instant): int =
  ## Find last sample that is no later than moment; one before first where none is.
  ##   Halves what is left each time: 17 steps for ten minutes at 208 Hz.
  var (low, high) = (0, stream.bound)
  while low < high:
    let middle = (low + high) div 2
    if stream.moments[middle] <= at: low = middle + 1 else: high = middle
  low - 1


func held*[W: static int](stream: Stream[W], at: Instant): Option[Sample[W]] =
  ## Read last sample as it stands, as place in film or hands that are joined.
  ##   None before first sample, and none once last one is older than gap.
  let i = stream.before(at)
  if i < 0 or stream.gap < at - stream.moments[i]: return none(Sample[W])
  some(stream[i])


func read*[W: static int](stream: Stream[W], at: Instant): Option[Sample[W]] =
  ## Read what source says at moment, blended from sample before it and sample after.
  ##   None outside samples, and none in gap: nothing is guessed here.
  ##     Model that guesses writes stream of its own.
  let i = stream.before(at)
  if i < 0: return none(Sample[W])
  if stream.moments[i] == at: return some(stream[i])
  if i == stream.bound - 1: return none(Sample[W])
  let whole = stream.moments[i+1] - stream.moments[i]
  if stream.gap < whole: return none(Sample[W])
  let share = float32((at - stream.moments[i]).toSeconds / whole.toSeconds)
  var sample = Sample[W](at: at, spread: max(stream.spreads[i], stream.spreads[i+1]))
  for k in 0..<W:
    sample.row[k] = stream.rows[i][k] * (1 - share) + stream.rows[i+1][k] * share
  some(sample)



#[ Judgement ]#

func compared*[W: static int](prediction, source: Stream[W]): Comparison[W] =
  ## Judge prediction by source it stands in for, at each moment that source has sample.
  ##   Prediction that leaves moments out is judged on rest, and `share` says how many it read.
  var sums: array[W, float]
  for i in 0..<source.bound:
    let guess = prediction.read(source.moments[i])
    if guess.isNone: continue
    inc result.count
    for k in 0..<W: sums[k] += float(guess.get.row[k] - source.rows[i][k])^2
  if result.count == 0: return
  for k in 0..<W: result.error[k] = float32(sqrt(sums[k] / float(result.count)))
  result.share = float(result.count) / float(source.bound)

## Set clock of film by sound that bands heard too.
##
##   |-----------|--------------------------------------------------------------------------|
##   | Code      | Meaning                                                                  |
##   |-----------|--------------------------------------------------------------------------|
##   | Sound     | what microphone speaks of: loudness alone                                |
##   | Hearing   | how loud film was, at each thousandth of second                          |
##   | heard     | hearing of samples of sound that film holds                              |
##   | Matching  | marks for clock of film, how late each band stands, and how sure it is   |
##   | matched   | matching of film to bands, or none where it is in doubt                  |
##   |-----------|--------------------------------------------------------------------------|
##
##   Band keeps loudness of each hundredth of second, and film holds whole sound.
##     So film is measured at each thousandth, and band is laid on it at each of them.
##       Laid by whole hundredths, clock came out some 5 ms off, and by thousandths 2.
##   Rises of loudness are matched, since beat begins at once and fades by echo of room.
##     Loudness itself, less its mean, came out 3 to 14 ms off on same sound.
##     Falls beside rises placed more films, and bands alone up to 22 ms off.
##   Search goes in two steps, since song repeats itself.
##     Loudness of each twentieth of second finds few places where bands may lie.
##     Rises then find moment and rate at each of these places, over windows of all bands at once.
##       Window alone locks onto wrong beat now and then, and line through such places leans.
##   Best place counts only where it stands clear of next best one.
##     Other song fits as well at one place as at next.
##     Song that was played twice fits at two, and then those differ from rest.
##     How alike best place is tells little, since it depends on length of film and on song.
##   All bands are matched as one, since their clocks are tied by recorder already.
##     Cloth that rubs on one band is no sound that other ones heard.
##   Each band is then placed alone, which tells how much longer radio held its packets.
##     Bands are laid once more with that taken off, so clock carries shortest of these waits alone.
##   Cost: song played twice, with rubs so loud on bands that they heard one time alone, fits there.
##     So caller that knows when film began gives bands about that hour alone.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strformat]

from ./packets import STEPS_BEL
import ./streams

export streams


type  #  Define what was heard, and what it tells of clocks.
  Sound* {.pure.} = enum  ## Define what microphone speaks of.
    Loudness  ## Read in half decibels over nought.

  Hearing* = object  ## Define how loud film was, at each thousandth of second.
    start: Tick  ## Hold end of first hundredth of second that was measured.
    levels: seq[float32]

  Matching* = object  ## Define how film and bands heard same sound.
    marks*: array[2, Mark]
      ## Pin clock of film at both ends of what film and bands both heard.
      ##   Clock is that of band which stands least late, so its wait stays in it.
    lates*: seq[Option[Span]]
      ## Hold how much later each band stands than that one; none where it alone tells nothing.
    lead*: float  ## Hold by how much likeness at that place beats likeness at next best one.

  Rise = object  ## Define how much louder hundredth of second was than one before.
    at: float  ## Hold its end on clock of session, in milliseconds since bands began.
    by: float32

  Window = object  ## Define how alike few seconds of band are to film, at each shift.
    band: int
    at: float  ## Hold its middle, in milliseconds since bands began.
    likeness: seq[float32]

  Lay = object  ## Define best place of bands on film about one shift.
    windows: seq[Window]
    middle, half: float  ## Hold middle and half length of what both heard, in milliseconds.
    near: float  ## Hold shift about which it searched.
    reach: int  ## Hold how many milliseconds it searched to either side.
    shift, rate: float  ## Hold milliseconds from bands to film at middle, and how they grow.
    likeness: float  ## Hold mean over windows; nought where best shift was last one tried.


const  #  Set how sound is measured.
  LEVEL* = 10  ## Measure loudness over so many milliseconds, as band does.
  NANOS_MILLI = 1_000_000  ## Count nanoseconds in millisecond.
  SPAN_MOST = 6.0 * 3600.0
    ## Take bands over so many seconds at most: evening of dance.
    ##   Search takes time and memory with it, and band with wrong clock would ask for months.

const  #  Set first search, by loudness.
  BIN = 50  ## Take loudness together over so many milliseconds.
  ABOUT = 10  ## Take off mean of so many bins to either side: half second.
  SHARED_LEAST = 30_000 div BIN
    ## Ask film and bands to share half minute.
    ##   Film of 20 s led by 0.036 at wrong place, and no film of half minute led by 0.025.
  PLACES = 6  ## Try so many places.
  APART = 5  ## Keep places so many bins apart: less than one beat of quick song.

const  #  Set second search, by rises.
  LASTING = 5000.0  ## Weigh likeness over windows of so many milliseconds.
  REACH = 60  ## Search so many milliseconds to either side of place, beside what rate moves.
  RATE_MOST = 2e-4  ## Try rates up to this: two crystals, each off by 1e-4.
  STEP_END = 2.0  ## Step rate so that ends of film move by so many milliseconds.
  LEAD_LEAST = 0.03
    ## Ask likeness to beat that at any other place by this.
    ##   Other song led by 0.018 at most, in 1,640 films of half minute to three minutes.
  SPREAD_MOST = 0.15
    ## Let other places differ by no more than this, or second one fits too.
    ##   Where bands heard song once, they differed by 0.036 at most, and by 0.1 on made-up strokes.
    ##   Where song was played twice, by 0.23 or more.
  PLACES_LEAST = 3  ## Compare so many places at least, since one alone tells no doubt.
  WIDTH = 8  ## Take shifts so many milliseconds apart for one place.



#[ Film ]#

func heard*(samples: openArray[int16]; rate: int; start = Tick(0)): Hearing =
  ## Measure how loud sound of film was, at each thousandth of second.
  ##   Samples are of one channel, `rate` of them each second, and film's own clock counts them.
  doAssert rate >= 1000, &"Sound must have sample in each millisecond; got `{rate}` each second."
  let count = int(int64(samples.len) * 1000 div int64(rate))
  if count < LEVEL: return
  var
    powers = newSeq[float](count)  # Hold sum of squares in each millisecond.
    counts = newSeq[int](count)
  for i in 0..<count:
    let (first, last) = (int(int64(i) * rate div 1000), int(int64(i + 1) * rate div 1000))
    for at in first..<last: powers[i] += float(samples[at]) * float(samples[at])
    counts[i] = last - first
  result.start = start + Span(LEVEL * NANOS_MILLI)
  result.levels = newSeqOfCap[float32](count - LEVEL + 1)
  for i in 0..count - LEVEL:
    var
      power = 0.0
      number = 0
    for at in i ..< i + LEVEL:
      power += powers[at]
      number += counts[at]
    let mean = power / float(number)
    result.levels.add if mean < 1.0: 0'f32 else: float32(STEPS_BEL * log10(mean))


func len*(hearing: Hearing): int = hearing.levels.len
  ## Count thousandths of second at which film was measured.

func `[]`*(hearing: Hearing, i: int): float32 = hearing.levels[i]
  ## Read how loud hundredth of second was that ends there, in half decibels over nought.


func rises(hearing: Hearing): seq[float32] =
  ## Read how much louder film grew over last hundredth of second, at each thousandth.
  result = newSeq[float32](hearing.levels.len)
  for i in LEVEL..<result.len: result[i] = max(hearing.levels[i] - hearing.levels[i-LEVEL], 0)



#[ Bands ]#

func sinceMillis(at, start: Instant): float = (at - start).toSeconds * 1000.0
  ## Read milliseconds from moment to other.


func rises(band: Stream[Sound, 1]; start: Instant): seq[Rise] =
  ## Read each rise of loudness that band heard, where it heard hundredth before it too.
  for i in 1..<band.len:
    let (before, now) = (band[i-1], band[i])
    if before.row[Sound.Loudness].isNone or now.row[Sound.Loudness].isNone: continue
    if (now.at - before.at).toSeconds * 1000.0 > 1.5 * LEVEL: continue
    result.add Rise(
      at: band.clock.toSession(now.at).sinceMillis(start),
      by: max(now.row[Sound.Loudness].get.value[0] - before.row[Sound.Loudness].get.value[0], 0))



#[ First Search ]#

func flat(bins: openArray[float]; is_heard: openArray[bool]): seq[float] =
  ## Take mean of half second to either side off each bin; unheard one gives nought.
  result = newSeq[float](bins.len)
  for i in 0..bins.high:
    if not is_heard[i]: continue
    var
      sum = 0.0
      count = 0
    for at in max(0, i - ABOUT)..min(bins.high, i + ABOUT):
      if not is_heard[at]: continue
      sum += bins[at]
      inc count
    result[i] = bins[i] - sum / float(count)


func binned(hearing: Hearing): seq[float] =
  ## Take loudness of film together in bins, less its mean.
  var bins = newSeq[float](hearing.levels.len div BIN)
  for i in 0..bins.high:
    for at in 0..<BIN: bins[i] += hearing.levels[i*BIN+at] / BIN
  bins.flat(newSeqWith(bins.len, true))


func binned(band: Stream[Sound, 1]; start: Instant; count: int): seq[float] =
  ## Take loudness of band together in bins of session, less its mean.
  var
    bins = newSeq[float](count)
    counts = newSeq[int](count)
    is_heard = newSeq[bool](count)
  for i in 0..<band.len:
    let level = band[i].row[Sound.Loudness]
    if level.isNone: continue
    let at = int(band.clock.toSession(band[i].at).sinceMillis(start) / BIN)
    bins[at] += level.get.value[0]
    inc counts[at]
  for i in 0..<count:
    is_heard[i] = counts[i] > 0
    if is_heard[i]: bins[i] = bins[i] / float(counts[i])
  bins.flat(is_heard)


func places(film, bands: openArray[float]): seq[int] =
  ## Find shifts of bands, in bins of film, at which both were loud and quiet together most.
  ##   Cost: bins of film times bins of bands, some 25 million steps for four minutes.
  let first = SHARED_LEAST - bands.len
  var sums = newSeq[float](film.len - SHARED_LEAST - first + 1)
  for i in 0..sums.high:
    let shift = first + i
    for at in max(0, -shift) ..< min(bands.len, film.len - shift):
      sums[i] += bands[at] * film[at+shift]

  # Take best, then best of those that stand apart from it, and so on.
  for _ in 0..<PLACES:
    let best = sums.maxIndex
    if sums[best] <= 0.0: break
    result.add first + best
    for i in max(0, best - APART)..min(sums.high, best + APART): sums[i] = -Inf



#[ Second Search ]#

func likeness(film: openArray[float32]; rises: openArray[Rise]; shift: float): float =
  ## Say how alike rises of band and film are at shift, as cosine between them.
  var product, square_film, square_band = 0.0
  for rise in rises:
    let at = int(round(rise.at + shift))
    product += film[at] * rise.by
    square_film += film[at] * film[at]
    square_band += rise.by * rise.by
  if product > 0.0: product / sqrt(square_film * square_band) else: 0.0


func top(before, here, after: float): float =
  ## Find how far top of parabola through three heights lies from middle one.
  let bend = before - 2.0 * here + after
  if bend < 0.0: 0.5 * (before - after) / bend else: 0.0


func windows(
  film: openArray[float32]; bands: openArray[seq[Rise]]; shift: float; reach: int
): seq[Window] =
  ## Lay each window of each band on film, at each millisecond about shift.
  ##   Window that film holds in part alone is left out, since few rises look alike by chance.
  for band, rises in bands:
    var first = 0
    while first < rises.len and rises[first].at + shift < float(reach + 1): inc first
    while first < rises.len:
      var last = first
      while last < rises.high and rises[last+1].at - rises[first].at < LASTING: inc last
      if rises[last].at + shift > float(film.high - reach - 1): break
      if rises[last].at - rises[first].at > 0.5 * LASTING:
        var window = Window(band: band, at: 0.5 * (rises[first].at + rises[last].at))
        for by in -reach..reach:
          window.likeness.add film.likeness(rises.toOpenArray(first, last), shift + float(by))
        result.add window
      first = last + 1


func means(lay: Lay; rate: float; band = none(int)): seq[float] =
  ## Take mean likeness of windows at each shift, once each window is moved as rate moves it.
  ##   With `band`, windows of that one alone count.
  result = newSeq[float](2 * lay.reach + 1)
  var count = 0
  for window in lay.windows:
    if band.isSome and window.band != band.get: continue
    inc count
    let move = rate * (window.at - lay.middle)
    for i in 0..result.high:
      let
        at = float(i) + move
        low = int(floor(at))
      if low notin 0 ..< result.high: continue
      result[i] += window.likeness[low] + (window.likeness[low+1] - window.likeness[low]) *
        (at - float(low))
  for value in result.mitems: value = value / float(max(count, 1))


func laid(film: openArray[float32]; bands: openArray[seq[Rise]]; near, lasted: float): Lay =
  ## Find shift and rate at which rises of all bands are most alike to those of film.
  ##   Rate moves windows about middle of what both heard, so neither of two leans on other.
  let (first, last) = (max(0.0, -near), min(lasted, float(film.len) - near))
  result = Lay(near: near, middle: 0.5 * (first + last), half: 0.5 * (last - first))
  result.reach = REACH + int(RATE_MOST * result.half)
  result.windows = film.windows(bands, near, result.reach)

  # Try each rate, and keep that whose best shift is best.
  let
    step = STEP_END / result.half
    rates = int(ceil(RATE_MOST / step))
  var
    table = newSeq[seq[float]](2 * rates + 1)
    (at_rate, at) = (0, 0)
  for i in 0..table.high:
    table[i] = result.means(float(i - rates) * step)
    let best = table[i].maxIndex
    if table[i][best] > table[at_rate][at]: (at_rate, at) = (i, best)
  if at in [0, table[0].high]: return

  # Read top between steps.
  let turn =
    if at_rate in [0, table.high]: 0.0
    else: top(table[at_rate-1][at], table[at_rate][at], table[at_rate+1][at])
  result.likeness = table[at_rate][at]
  result.rate = (float(at_rate - rates) + turn) * step
  result.shift = near + float(at - result.reach) +
    top(table[at_rate][at-1], table[at_rate][at], table[at_rate][at+1])


func late(best, next: Lay; band: int): Option[float] =
  ## Say by how many milliseconds band alone stands late against all of them at best place.
  ##   None where it alone is in doubt: about that place, or between that place and next one.
  let
    means = best.means(best.rate, some(band))
    own = means.maxIndex
  if own in [0, means.high]: return none(float)
  var rival = next.means(next.rate, some(band)).max
  for i, value in means:
    if abs(i - own) > WIDTH: rival = max(rival, value)
  if means[own] - rival < LEAD_LEAST: return none(float)
  let placed = best.near + float(own - best.reach) + top(means[own-1], means[own], means[own+1])
  some(best.shift - placed)


func ends(bands: openArray[Stream[Sound, 1]]): Option[array[2, Instant]] =
  ## Read first and last moment that any band heard, or none where no evening holds both.
  var (start, finish) = (Instant(REACH_MOST), Instant(-REACH_MOST))
  for band in bands:
    if band.len == 0: continue
    let (first, last) =
      (band.clock.toSession(band[0].at), band.clock.toSession(band[band.len-1].at))
    if first < start: start = first
    if finish < last: finish = last
  if finish > start and (finish - start).toSeconds < SPAN_MOST: some([start, finish])
  else: none(array[2, Instant])


func matched*(film: Hearing; bands: openArray[Stream[Sound, 1]]): Option[Matching] =
  ## Lay what bands heard on what film heard, or give none where place is in doubt.
  ##   Clock of each band has to be set already, as recorder sets it (`transcripts`).
  let ends = bands.ends
  if ends.isNone: return none(Matching)
  let
    start = ends.get[0]
    lasted = ends.get[1].sinceMillis(start)
    count = int(lasted / BIN) + 1
    film_bins = film.binned
  if min(count, film_bins.len) < SHARED_LEAST: return none(Matching)

  # Lay rises at each place that loudness finds, best one first.
  let film_rises = film.rises
  var
    sum = newSeq[float](count)
    rises: seq[seq[Rise]]
  for band in bands:
    for i, value in band.binned(start, count): sum[i] += value
    rises.add band.rises(start)
  let lays = places(film_bins, sum)
    .mapIt(film_rises.laid(rises, float(it * BIN), lasted))
    .filterIt(it.likeness > 0.0)
    .sortedByIt(-it.likeness)

  # Give none where best place is in doubt.
  if lays.len < PLACES_LEAST: return none(Matching)
  let lead = lays[0].likeness - lays[1].likeness
  if lead < LEAD_LEAST or lays[1].likeness - lays[^1].likeness > SPREAD_MOST:
    return none(Matching)

  # Lay bands once more, each moved to band that stands least late.
  var least = Inf
  let lates = toSeq(0..bands.high).mapIt(lays[0].late(lays[1], it))
  for late in lates:
    if late.isSome: least = min(least, late.get)
  if least == Inf: return none(Matching)
  for band, late in lates:
    if late.isNone: rises[band].setLen 0
    for rise in rises[band].mitems: rise.at -= late.get - least
  let best = film_rises.laid(rises, round(lays[0].shift), lasted)

  # Pin clock of film at both ends of what both heard.
  var matching = Matching(lead: lead)
  for i, by in [-best.half, best.half]:
    matching.marks[i] = Mark(
      device: film.start + toSpan((best.middle + by + best.shift + best.rate * by) / 1000.0),
      session: start + toSpan((best.middle + by) / 1000.0))
  for late in lates:
    matching.lates.add if late.isNone: none(Span)
                       else: some(toSpan((late.get - least) / 1000.0))
  some(matching)

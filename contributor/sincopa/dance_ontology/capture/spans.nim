## Hold what lasts from one moment to other: hands that are joined, foot on floor, name of move.
##
##   Marks of salsa changed their hold 31 times each minute, and hold lasted 2.1 s at median.
##     Measured 2026-12-26 over 69 dances of CoMPAS3D.
##     So camera at 30 frames each second would say same thing 60 times over.
##   Each thing that can last has lane of its own, and spans of one lane never overlap.
##     So two hands that are joined at once are two lanes, and state of couple is read across them.
##   Span keeps moment that it was last seen, and not only its start.
##     So reader tells hold that goes on from source that fell silent.
##   Live source is recording whose last span still grows: `keep` moves its end, and nothing else.
##   Prediction has same form as source, as in `streams`.
##   Each lane takes its storage once, as it is opened, and never grows (Article IV.6).
##     Cost: lane that fills up refuses rest, and says so.

{.experimental: "strictFuncs".}

import std/[options, strformat]

import ./streams

export streams


type  #  Define what lasts, and lanes that hold it.
  Lasting*[V] = object  ## Define one thing that lasted, and what it was.
    first*, last*: Tick  ## Hold first and last moment that it was seen.
    what*: V
    chance*: float32  ## Hold chance that it was so, from nought to one.

  Lane[V] = object  ## Define spans of one lane, in order of time.
    bound: int  ## Count spans held; storage past them is empty.
    spans: seq[Lasting[V]]

  Spans*[L: enum, V] = object  ## Define one source of what lasts, over time.
    clock*: Clock  ## Hold clock of device, which finer marks may replace.
    lanes: array[L, Lane[V]]



func initSpans*[L: enum, V](capacity: int, clock = Clock()): Spans[L, V] =
  ## Open lanes for so many spans at most in each.
  result.clock = clock
  for lane in L: result.lanes[lane].spans = newSeq[Lasting[V]](capacity)


func len*[L, V](spans: Spans[L, V], lane: L): int = spans.lanes[lane].bound
  ## Count spans that lane holds.


func `[]`*[L, V](spans: Spans[L, V]; lane: L; i: int): Lasting[V] =
  ## Get span of lane by its place, first one at nought.
  doAssert i in 0..<spans.len(lane), &"Span must be held; got `{i}` of `{spans.len(lane)}`."
  spans.lanes[lane].spans[i]


func isChance(value: float32): bool = value >= 0 and value <= 1
  ## Say whether value is chance; what is no number is none.


func isRight(lasting: Lasting): bool =
  ## Say whether span holds chance, and moments that can be reckoned with.
  lasting.chance.isChance and lasting.first.isWithin and lasting.last.isWithin


func add*[L, V](spans: var Spans[L, V]; lane: L; lasting: Lasting[V]): Adding =
  ## Put span on end of lane, where it starts after last one ended and there is room.
  doAssert lasting.first <= lasting.last, "Span must not end before it starts."
  template held: untyped = spans.lanes[lane]
    ## Alias lane, since `let` of object copies it.
  if held.bound == held.spans.len: return Adding.Full
  if held.bound > 0 and lasting.first <= held.spans[held.bound-1].last: return Adding.Late
  if not lasting.isRight: return Adding.Wrong
  held.spans[held.bound] = lasting
  inc held.bound
  Adding.Added


func keep*[L, V](
  spans: var Spans[L, V]; lane: L; at: Tick; chance = none(float32)
): Adding =
  ## Let last span of lane go on to moment, as thing that is seen still to be so.
  ##   With `chance`, source says anew how likely it is, for all of span.
  doAssert spans.len(lane) > 0, "Lane must hold span that can go on."
  template last: untyped = spans.lanes[lane].spans[spans.lanes[lane].bound-1]
    ## Alias last span, since `let` of object copies it.
  if at < last.last or (at == last.last and chance.isNone): return Adding.Late
  if not (at.isWithin and chance.get(last.chance).isChance): return Adding.Wrong
  last.chance = chance.get(last.chance)
  last.last = at
  Adding.Added


func read*[L, V](spans: Spans[L, V]; at: Instant): array[L, Option[Lasting[V]]] =
  ## Read what lasts in each lane at moment of session, both ends of span with it.
  let tick = spans.clock.toDevice(at)
  for lane in L:
    # Find last span that starts no later than moment.
    var (low, high) = (0, spans.len(lane))
    while low < high:
      let middle = (low + high) div 2
      if spans.lanes[lane].spans[middle].first <= tick: low = middle + 1 else: high = middle
    if low > 0 and tick <= spans.lanes[lane].spans[low-1].last:
      result[lane] = some(spans.lanes[lane].spans[low-1])

## Hold what lasts in dance to what live and recorded source of it share.

{.experimental: "strictFuncs".}

import std/[options, random, unittest]

import ../../capture/spans


type Link {.pure.} = enum  ## Define two pairs of hands that can be joined.
  LeftToRight, RightToLeft


const
  COUNT = 200  ## Join hands so many times in each lane.
  LOOKS = 2000  ## Look at so many moments.


type Holds = Spans[Link, int]  ## Define hands that are joined, each hold with number of its own.


func recorded(seed: int): Holds =
  ## Join hands of each lane in turn, for so long and so far apart as chance has it.
  result = initSpans[Link, int](COUNT)
  var rng = initRand(seed)
  for lane in Link:
    var at = 0
    for i in 0..<COUNT:
      let first = at + rng.rand(1..3_000)
      at = first + rng.rand(0..3_000)
      discard result.add(lane, Lasting[int](first: Tick(first), last: Tick(at), what: i, chance: 1))


suite "Internal: Spans":
  test "moment reads span that covers it in each lane, and none between two":
    let holds = recorded(1909)
    var
      rng = initRand(1910)
      covered = 0
    for _ in 0..<LOOKS:
      let
        at = rng.rand(0..500_000)
        now = holds.read(Instant(at))
      for lane in Link:
        var found = none(Lasting[int])
        for i in 0..<holds.len(lane):
          if holds[lane, i].first <= Tick(at) and Tick(at) <= holds[lane, i].last:
            found = some(holds[lane, i])
        check now[lane] == found
        if found.isSome: inc covered
    check covered > LOOKS div 2
    for lane in Link:
      for i in 0..<COUNT:  # Both ends belong to span, and moment before and after do not.
        let span = holds[lane, i]
        for at in [span.first, span.last]: check holds.read(Instant(at))[lane] == some(span)
        for at in [int64(span.first) - 1, int64(span.last) + 1]:
          check holds.read(Instant(at))[lane] != some(span)


  test "span is read by clock of its source":
    # Let source start five seconds late, and run fast by thousandth.
    var holds = recorded(1912)
    let plain = holds
    holds.clock = initClock([
      Mark(device: Tick(0), session: Instant(5_000_000_000)),
      Mark(device: Tick(100_000_000_000), session: Instant(104_900_000_000))]).get
    var covered = 0
    for lane in Link:
      for i in 0..<COUNT:
        let
          span = plain[lane, i]
          middle = Tick((int64(span.first) + int64(span.last)) div 2)
        check holds.read(holds.clock.toSession(middle))[lane] ==
          plain.read(Instant(int64(middle)))[lane]
        if holds.read(Instant(int64(middle)))[lane].isSome: inc covered
    check covered == 0


  test "live source that keeps its last span ends as its recording does":
    let whole = recorded(1911)
    var live = initSpans[Link, int](COUNT)
    for lane in Link:
      for i in 0..<COUNT:
        let span = whole[lane, i]
        check live.add(
          lane, Lasting[int](first: span.first, last: span.first, what: i, chance: 1)) ==
          Adding.Added
        if span.first < span.last:
          check live.keep(lane, span.last) == Adding.Added
          check live.keep(lane, span.first) == Adding.Late
          check live.keep(lane, span.last) == Adding.Late  # Says nothing new.
    check live == whole


  test "span that goes on takes chance that its source gives it last":
    var holds = initSpans[Link, int](1)
    const lane = Link.LeftToRight
    check holds.add(lane, Lasting[int](first: Tick(1), last: Tick(2), chance: 0.25)) == Adding.Added
    check holds.keep(lane, Tick(5), some(0.5'f32)) == Adding.Added
    check holds.keep(lane, Tick(5), some(0.75'f32)) == Adding.Added
    check holds.keep(lane, Tick(9), some(1.5'f32)) == Adding.Wrong
    check holds.keep(lane, Tick(4), some(1'f32)) == Adding.Late
    check holds[lane, 0] == Lasting[int](first: Tick(1), last: Tick(5), chance: 0.75)


  test "span that starts before last one ended is refused, and so is one past storage":
    var holds = initSpans[Link, int](2)
    const lane = Link.LeftToRight
    check holds.add(lane, Lasting[int](first: Tick(10), last: Tick(20))) == Adding.Added
    check holds.add(lane, Lasting[int](first: Tick(20), last: Tick(30))) == Adding.Late
    check holds.add(lane, Lasting[int](first: Tick(21), last: Tick(30))) == Adding.Added
    check holds.add(lane, Lasting[int](first: Tick(40), last: Tick(50))) == Adding.Full
    check holds.len(Link.RightToLeft) == 0  # Other lane goes on by itself.
    for chance in [float32(-0.1), 1.0000001, NaN]:  # No chance is such one (2026-12-28).
      check holds.add(
        Link.RightToLeft, Lasting[int](first: Tick(1), last: Tick(2), chance: chance)) ==
        Adding.Wrong
    check holds.add(
      Link.RightToLeft, Lasting[int](first: Tick(1), last: Tick(int64.high))) == Adding.Wrong
    check holds.len(Link.RightToLeft) == 0
    expect AssertionDefect:
      discard holds.add(Link.RightToLeft, Lasting[int](first: Tick(2), last: Tick(1)))

## Hold phone to its bands through all that link does to them, on clock that suite moves.

{.experimental: "strictFuncs".}

import std/[random, sequtils, unittest]

import ../../capture/[bands, bundles, packets, slots, tallies]
import ../../phone/[cores, stand_ins]
from ../../capture/updates import BYTES_PIECE


const
  SEED = 2141
  WISH_USUAL = Wish(limb: Limb.LeadWristLeft, minutes: 120, is_on: true)


proc tell(link: var Link; ms: int; told: Told) =
  ## Tell link what phone says happened, as core does.
  let now = float(ms)
  case told.event
  of Event.Stood: link.stood now
  of Event.Sized: link.sized
  of Event.Found:
    var offers: set[Thing]
    for value in told.bytes: offers.incl Thing(value)
    link.found offers, now
  of Event.Broke: link.broke now
  of Event.Answered: link.answered told.thing, true, told.bytes, now
  of Event.Weighed: link.weighed told.number
  of Event.Came: discard link.heard(now, told.bytes)
  else: check false


proc drive(
  world: var World;
  link: var Link;
  span: Slice[int];
  bundle = Bundle();
  wish = WISH_USUAL
) =
  ## Let time go from one millisecond to other.
  for ms in countup(span.a, span.b, STRIDE):
    for told in world.step(ms): link.tell ms, told
    for told in world.take(ms, link.next(wish, bundle, float(ms))): link.tell ms, told



suite "Internal: Links":
  test "each packet comes, however often band leaves, and phone is asked one thing at time":
    var rng = initRand(SEED)
    for _ in 0..<6:
      var
        world = initWorld(rng.rand(1_000_000))
        link = initLink(0)
        ms = 0
      world.loss = 0.1
      for _ in 0..<8:
        world.is_near = true
        let near = rng.rand(20_000..60_000)
        world.drive link, ms..ms + near
        ms += near + STRIDE
        world.is_near = false
        let far = rng.rand(500..20_000)
        world.drive link, ms..ms + far
        ms += far + STRIDE
      (world.is_near, world.loss) = (true, 0.0)
      world.drive link, ms..ms + 30_000
      check link.isLinked and link.isCaughtUp(float(ms + 30_000)) and link.breaks == 8
      check link.tally.lost == 0 and not link.isGapped
      check int(link.tally.latest) >= int(world.next) - 2
      check world.clashes == 0


  test "band hears its limb and its hours before it sends, and once more where they change":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.drive link, 0..1000
    check link.isLinked and world.limb == WISH_USUAL.limb and world.minutes == WISH_USUAL.minutes
    var listens = -1
    for i, errand in world.asked:
      if errand.order == Order.Listen: listens = i
    check world.asked[listens-2].thing == Thing.Limb and world.asked[listens-1].thing == Thing.Rest
    world.drive link, 1005..60_000
    check world.count(Order.Write, Thing.Limb) == 1 and world.count(Order.Write, Thing.Rest) == 1
    let other = Wish(limb: Limb.FollowWristRight, minutes: 480, is_on: true)
    world.drive link, 60_005..62_000, wish = other
    check world.limb == other.limb and world.minutes == other.minutes
    # Band that woke anew knows neither.
    world.is_near = false
    world.drive link, 62_005..63_000, wish = other
    discard world.wake(63_000)
    world.is_near = true
    world.drive link, 63_005..70_000, wish = other
    check world.limb == other.limb and world.minutes == other.minutes and link.isLinked


  test "question with no answer costs link only where band is silent too":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.drive link, 0..10_000
    world.ms_answer = 25_000  # Band sends on, and phone gets no answer meanwhile.
    world.drive link, 10_005..30_000
    check link.isLinked and link.breaks == 0
    world.ms_answer = 40
    world.drive link, 30_005..60_000
    check link.isLinked and link.breaks == 0
    world.is_mute = true
    world.drive link, 60_005..70_000
    check link.breaks == 1 and world.count(Order.Cut) == 1
    world.is_mute = false
    world.drive link, 70_005..90_000
    check link.isLinked and link.tally.lost == 0


  test "link that cuts each packet is made anew, until packets come whole":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.cuts = 3  # Link counts one down as it stands, so two of them cut.
    world.drive link, 0..8_000
    check link.isLinked and link.came == 0 and link.breaks == 0
    world.drive link, 8_005..40_000
    check link.isLinked and link.breaks == 2 and link.came > 100
    check link.isCaughtUp(40_000) and link.tally.lost == 0


  test "link that phone cut is gone before it tries again, so that no try gets dead one":
    # Android says at once that link ended, and real phone then got old one back, eight times of
    #   eight. It looked for band by its slow way after that, and once found none for two minutes.
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.drive link, 0..10_000
    world.is_mute = true
    world.drive link, 10_005..19_000
    check world.count(Order.Cut) == 1
    world.is_mute = false
    world.drive link, 19_005..40_000
    check world.dead == 0 and world.count(Order.Await) == 0 and link.breaks == 1
    check link.isLinked and link.isCaughtUp(40_000) and link.tally.lost == 0


  test "link that breaks before band sends is tried anew at once, since band is near":
    for is_first in [true, false]:  # Band that person just chose is not given up for it either.
      var
        world = initWorld(SEED)
        link = initLink(0)
        ms = 0
      if not is_first:
        world.drive link, 0..10_000
        link.tell 10_005, world.wake(10_005)
        ms = 10_010
      let opens = world.count(Order.Open)
      while link.step notin {Step.Sizing, Step.Finding}:
        world.drive link, ms..ms
        ms += STRIDE
      link.tell ms, world.wake(ms)
      world.drive link, ms + STRIDE..ms + 1500
      check world.count(Order.Await) == 0 and world.count(Order.Open) == opens + 2
      check link.isLinked


  test "band that leaves often through night is back at once each time":
    var
      world = initWorld(SEED)
      link = initLink(0)
      ms = 0
    for _ in 0..<20:  # Links that sent count for nothing against next one.
      world.drive link, ms..ms + 5_000
      check link.isLinked and link.isCaughtUp(float(ms + 5_000))
      link.tell ms + 5_000, world.wake(ms + 5_000)
      ms += 5_005


  test "new band that answered once is given up where next try for it gets no answer":
    var link = initLink(0)
    check link.next(WISH_USUAL, Bundle(), 0.0).order == Order.Open
    link.stood 100.0
    link.sized
    check link.next(WISH_USUAL, Bundle(), 200.0).order == Order.Hurry
    check link.next(WISH_USUAL, Bundle(), 300.0).order == Order.Find
    link.found OFFERS_ALL, 400.0
    link.broke 500.0
    check link.step == Step.Resting and link.next(WISH_USUAL, Bundle(), 900.0).order == Order.Open
    check link.next(WISH_USUAL, Bundle(), 42_000.0).order == Order.Cut
    check link.next(WISH_USUAL, Bundle(), 45_000.0).order == Order.Close
    check link.step == Step.Lost


  test "band that is taken off and chosen again soon comes back, over dead link of phone":
    # Dead link of real phone stood for 7.4 seconds once, and Android may answer some of it alone.
    for ms_dying in [1_500, 7_400]:
      var
        world = initWorld(SEED)
        link = initLink(0)
      world.ms_dying = ms_dying
      world.drive link, 0..10_000
      discard world.take(10_005, Errand(order: Order.Close))
      link = initLink(10_500)
      world.drive link, 10_500..30_000
      checkpoint $ms_dying
      check world.dead > 0 and link.isLinked and link.isCaughtUp(30_000)


  test "band whose every link breaks before it sends is tried seldom, and given up if it is new":
    for is_first in [true, false]:
      var
        world = initWorld(SEED)
        link = initLink(0)
        ms = 0
      if not is_first:
        world.drive link, 0..10_000
        ms = 10_005
      let opens = world.count(Order.Open)
      while ms < 3_600_000:
        if link.step notin {Step.Resting, Step.Opening, Step.Lost}: link.tell ms, world.wake(ms)
        world.drive link, ms..ms
        ms += STRIDE
      let tries = world.count(Order.Open) + world.count(Order.Await) - opens
      checkpoint $is_first & ", " & $tries
      if is_first: check link.step == Step.Lost and tries == 5
      else:
        check tries in 300..400
        world.drive link, ms..ms + 20_000  # It comes back once its links stand.
        check link.isLinked and link.isCaughtUp(float(ms + 20_000))


  test "band that never came is given up, and one that came once is looked for all night":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.is_near = false
    world.drive link, 0..60_000
    check link.step == Step.Lost and world.count(Order.Open) == 1
    world = initWorld(SEED)
    link = initLink(0)
    world.drive link, 0..10_000
    world.is_near = false
    world.drive link, 10_005..3_600_000
    # Quick try once, and then one that waits, so that nothing runs for hours.
    check link.step == Step.Opening and world.count(Order.Open) == 2
    check world.count(Order.Await) == 1 and world.asked.len < 40
    world.is_near = true
    world.drive link, 3_600_005..3_640_000
    check link.isLinked and link.isCaughtUp(3_640_000)


  test "try that Android dropped with its Bluetooth is made anew once Bluetooth is on again":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.drive link, 0..10_000
    world.is_near = false
    world.drive link, 10_005..120_000
    check link.step == Step.Opening and world.count(Order.Await) == 1
    world.drop
    world.drive link, 120_005..130_000, wish = Wish()
    check link.step == Step.Resting and world.count(Order.Close) == 1
    world.is_near = true
    world.drive link, 130_005..145_000
    check link.isLinked and link.isCaughtUp(145_000) and world.clashes == 0


  test "band hears its limb and its hours again where phone was busy, or where band took neither":
    for is_busy in [true, false]:
      var
        world = initWorld(SEED)
        link = initLink(0)
        asked: seq[Thing]
      for ms in countup(0, 30_000, STRIDE):
        for told in world.step(ms): link.tell ms, told
        let errand = link.next(WISH_USUAL, Bundle(), float(ms))
        if errand.thing in {Thing.Limb, Thing.Rest} and asked.count(errand.thing) < 2:
          asked.add errand.thing
          if is_busy: link.refused float(ms)
          else: link.answered errand.thing, false, [], float(ms)
          continue
        for told in world.take(ms, errand): link.tell ms, told
      check asked.len == 4 and link.isLinked and link.breaks == 0
      check world.limb == WISH_USUAL.limb and world.minutes == WISH_USUAL.minutes


  test "thing that is no band is given up, and phone with no Bluetooth is asked for nothing":
    var
      world = initWorld(SEED)
      link = initLink(0)
    world.offers = {}
    world.drive link, 0..60_000
    check link.step == Step.Lost and world.count(Order.Open) == 1
    world = initWorld(SEED)
    link = initLink(0)
    world.drive link, 0..60_000, wish = Wish()
    check world.asked.len == 0
    world.drive link, 60_005..70_000
    check link.isLinked


  test "older program of band is linked with what it offers":
    for offers in [{Thing.Packets}, {Thing.Packets, Thing.Limb},
                   OFFERS_ALL - {Thing.Missing, Thing.Update, Thing.Updated}]:
      var
        world = initWorld(SEED)
        link = initLink(0)
      world.offers = offers
      world.loss = 0.1
      world.drive link, 0..60_000
      check link.isLinked and link.breaks == 0 and not link.isGapped and link.tally.lost > 0
      for errand in world.asked: check errand.thing in offers + {Thing.None, Thing.Loudness}


  test "new program goes on over links that break, and band then runs it":
    for slot in Slot:  # Band takes image for its free slot, and runs from there.
      checkpoint $slot
      let bundle = initBundle(60_000, PROGRAM_BAND + 1)
      var
        world = initWorld(SEED)
        link = initLink(0)
      world.slot = slot
      # Band was started too long ago, so person has to press its button.
      world.drive link, 0..150_000
      link.renewal.want bundle
      world.drive link, 150_005..160_000, bundle
      check link.renewal.stage == Stage.Refused and link.isLinked and world.program == PROGRAM_BAND
      link.tell 160_000, world.wake(160_000)
      world.drive link, 160_005..163_000, bundle
      check link.renewal.stage == Stage.Sending and link.renewal.place > 0
      let place = link.renewal.place
      world.is_near = false
      world.drive link, 163_005..165_000, bundle
      world.is_near = true
      world.drive link, 165_005..165_500, bundle
      check link.renewal.place >= place - BYTES_PIECE  # It goes on, and never starts over.
      world.drive link, 165_505..200_000, bundle
      check world.program == PROGRAM_BAND + 1 and link.program == PROGRAM_BAND + 1
      check world.slot == slot.other and world.kept == bundle.piece(slot.other, 0, 60_000)
      check link.renewal.stage == Stage.Whole and link.isLinked and world.clashes == 0

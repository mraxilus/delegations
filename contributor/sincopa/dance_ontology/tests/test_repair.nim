discard """
action: run
cmd: "nim c --hints:off -d:testing -d:danger $options $file"
"""
## Hold repair of dance to what it promises: it clears what meets, and stays near what was read.
##
##   Dances of `couple/social` are moved off themselves, as bad reading would move them.
##     Three laws share those dances, so each is played and repaired once.
##   Other laws spoil one thing of short dance, so each says what repair does about that alone.
##   File of its own, since those dances take longer than rest of `test_couple` (Article IX.8).
##     Runner goes through files side by side, so longest file sets time of whole run.
##   Danger build, since each repair plays dance many times over.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[atomics, cpuinfo, hashes, math, options, random, strformat, typedthreads, unittest]

import ../couple/[ask, clear, dance, figure, reading, score, settle, social, trace]
import ../couple/dance {.all.}
import ../couple/score {.all.}
import ../couple/settle {.all.}
import ../simulation/vector
import ./[placed, scores]
from std/importutils import privateAccess


privateAccess(Sway)


type Mended = object  #  Define one dance that was moved off itself, and what repair makes of it.
  seed: int
  moved, repaired, replayed: Dance
  rounds: int  ## Count plays until one came out clean.

const  #  Move dances off themselves, and count what laws read of them.
  SEEDS_MOVED = [5, 6, 7]
    ## Move social dance off itself by each of these seeds.
    ##   Score is kept only where these three heal, so laws hold it to what it was picked by.
  MOVED_ARM = 0.008  ## Move each stop of arm by this, in metres, as standard deviation.
  MOVED_FACING = degToRad(5.0)  ## Move each facing by this, as standard deviation.
  MOVED_SECONDS = 0.5  ## Set new move of facings this often, and go evenly between.
  ROUNDS_REPAIR = 4
    ## Play and repair moved dance so often at most, until one play is clean.
    ##   Bound is loose, as rounds differ by seed: six moved dances took 2 at most (2026-12-25).
  MEETINGS_FLOOR: array[Social, int] = [20, 25]
    ## Set floor of meetings that moved ones of each dance hold, and that laws read.
  PARTED_FLOOR: array[Social, int] = [12, 7]  ## Set floor of meetings that pushing alone parts.
  SWAYS_FLOOR: array[Social, int] = [120, 180]
    ## Set floor of sides to which moved bodies open gap.
  SWAY_SHARE = 1e-5
    ## Move bodies by this share of slack, to read which way gap goes.
    ##   Coarser step reads curve of way too, and shuts gap by 2 nm where side points straight up.
  SWAY_STILL = 0.05  ## Take places as still where they move by less than this share of it.
  NUDGES = 60  ## Move score so many times over, as stretch played again and again is.
  STOPS_EACH_SHORT = 2  ## Take every second moment of short dance so.
  SLACK_WIDE = Slack(time: 0.1, turn: degToRad(60.0), apart: 0.3, place: 0.3)
    ## Let repair move score far past what reading may be off, so that bad try is far worse.



func movedOff(score: Score, seed: int): Score =
  ## Move every stop of arm, and both facings, off what they are, as bad reading would.
  result = score
  var generator = initRand(seed)
  let count = int(float(score.stations.len) / (score.rate * MOVED_SECONDS)) + 2
  for who in Dancer:
    var offs = newSeq[float](count)
    for off in offs.mitems: off = generator.gauss(0.0, MOVED_FACING)
    for i, station in result.stations.mpairs:
      let
        at = float(i) / (score.rate * MOVED_SECONDS)
        share = at - floor(at)
      station.turned[who] += offs[int(at)] * (1.0 - share) + offs[int(at)+1] * share
  for kept in result.kepts.mitems:
    for stop in kept.stops.mitems:
      # Draw by arm and time, so stop put in or taken out changes no other draw.
      var drawn = initRand(hash((seed, ord(kept.arm), int(round(stop.time * 1000.0)))))
      let off: Vector = (
        drawn.gauss(0.0, MOVED_ARM), drawn.gauss(0.0, MOVED_ARM), drawn.gauss(0.0, MOVED_ARM))
      stop.carry = (stop.carry.elbow + off, stop.carry.wrist + off)


func isWithinSlack(score, read: Score): bool =
  ## Say whether every reading of score is within slack of what was read.
  const give = 1e-9  #  Let rounding pass.
  for i, here in score.stations:
    let was = read.stations[i]
    if abs(here.axis - was.axis) > SLACK_READ.turn + give or
        abs(here.apart - was.apart) > SLACK_READ.apart + give: return false
    for who in Dancer:
      let off = here.turned[who] + here.axis - was.turned[who] - was.axis
      if abs(off) > SLACK_READ.turn + give: return false
  for k, held in score.helds:
    let was = read.helds[k]
    if abs(held.time_from - was.time_from) > SLACK_READ.time + give or
        abs(held.time_to - was.time_to) > SLACK_READ.time + give: return false
  for k, rested in score.resteds:
    for n, stop in rested.stops:
      let was = read.resteds[k].stops[n]
      if abs(stop.time - was.time) > SLACK_READ.time + give or
          abs(stop.place.height - was.place.height) > SLACK_READ.place + give or
          abs(stop.place.bearing - was.place.bearing) * RADIUS_SLID > SLACK_READ.place + give:
        return false
      let off = (stop.place.way - was.place.way) * RADIUS_ROUND
      if max([abs(off.x), abs(off.y), abs(off.z)]) > SLACK_READ.place + give: return false
      if stop.place.limb.isSome:
        let slid = stop.place.limb.get.along - was.place.limb.get.along
        if abs(slid) * UPPER > SLACK_READ.place + give: return false
  for k, met in score.mets:
    for n, stop in met.stops:
      let off = stop.place - read.mets[k].stops[n].place
      if max([abs(off.x), abs(off.y), abs(off.z)]) > SLACK_READ.place + give: return false
  for k, kept in score.kepts:
    for n, stop in kept.stops:
      let was = read.kepts[k].stops[n].carry
      for off in [stop.carry.elbow - was.elbow, stop.carry.wrist - was.wrist]:
        if max([abs(off.x), abs(off.y), abs(off.z)]) > SLACK_READ.place + give: return false
  true



var  #  Hold mutable globals: thread takes one argument, so workers write into slots allotted here.
  MENDEDS: array[Social, array[SEEDS_MOVED.len, Mended]]
  MENDED_NEXT: Atomic[int]  ## Mark next dance not yet taken.
  MENDED_AGAIN: Dance  ## Hold last dance repaired second time, on core of its own.


proc mending() {.thread.} =
  ## Take dances until none is left: play each, repair it, then play it over until it is clean.
  ##   Dance is number alone, and each worker reads and writes no dance but its own.
  {.cast(gcsafe).}:
    while true:
      let i = MENDED_NEXT.fetchAdd(1)
      if i > SEEDS_MOVED.len * (ord(Social.high) + 1): return
      if i == 0:  # Repair last dance once more, so law can ask whether both come out same.
        MENDED_AGAIN = Social.high.initScore.movedOff(SEEDS_MOVED[^1]).play.bettered
        continue
      let (social, k) = (Social((i - 1) div SEEDS_MOVED.len), (i - 1) mod SEEDS_MOVED.len)
      var mended = Mended(seed: SEEDS_MOVED[k], rounds: 1)
      mended.moved = social.initScore.movedOff(mended.seed).play
      mended.repaired = mended.moved.bettered
      mended.replayed = mended.repaired.score.play
      while mended.replayed.trouble > 0 and mended.rounds < ROUNDS_REPAIR:
        mended.replayed = mended.replayed.bettered(read = mended.moved.score).score.play
        inc mended.rounds
      MENDEDS[social][k] = mended


iterator enumerateMendeds(): tuple[social: Social, mended: Mended] =
  ## Go through each moved dance, once all of them are mended.
  for social, mendeds in MENDEDS:
    for mended in mendeds: yield (social, mended)


proc mendAll() =
  ## Play and repair each moved dance once, for whichever law asks first, on every core at once.
  ##   Any other law that runs alone waits for none of them.
  if MENDED_NEXT.load > 0: return
  var workers = newSeq[Thread[void]](max(1, countProcessors()))
  for worker in workers.mitems: createThread(worker, mending)
  joinThreads(workers)



suite "Internal: Repair of dance":
  test "social dance moved off itself is repaired clean, within slack, and same each time":
    mendAll()
    for (social, mended) in enumerateMendeds():
      let
        (moved, dance, seed) = (mended.moved, mended.repaired, mended.seed)
        read = moved.score
      checkpoint &"`{social}`, seed `{seed}`: blocked at `{dance.blocked}`, overrun at " &
        &"`{dance.overrun}`"
      check moved.blocked.len > 0
      check dance.blocked.len == 0
      check dance.overrun.len == 0
      check dance.hasty.len == 0

      # Prove it again from its poses alone, since repair puts stretches back as it goes.
      for i in 1..<dance.poses.len:
        checkpoint &"moment `{i}` of seed `{seed}`"
        check clearance(dance.placed(i - 1), dance.placed(i)).is_clear
        var figure = dance.figure(i)
        check figure.measured(dance.guides[i], dance.poses[i]).length < LENGTH_MISS

      # Whole play settles it less closely, so each spot that was mended keeps some room in hand.
      for i in moved.blocked & moved.overrun:
        checkpoint &"moment `{i}` of seed `{seed}` gives `{dance.misses[i].amount:.3f}`"
        check dance.misses[i].amount < SURE

      check dance.score.isWithinSlack(read)
    check MENDED_AGAIN.poses == MENDEDS[Social.high][^1].repaired.poses


  test "social dance that is repaired and played over and over comes out clean in one play":
    mendAll()
    # Repair left score as it was where held ends alone showed way, so next play broke there again.
    for (social, mended) in enumerateMendeds():
      let dance = mended.replayed
      checkpoint &"`{social}`, seed `{mended.seed}` after `{mended.rounds}`: blocked at " &
        &"`{dance.blocked}`, overrun at `{dance.overrun}`"
      check dance.blocked.len == 0
      check dance.overrun.len == 0
      check dance.hasty.len == 0
      check dance.score.isWithinSlack(mended.moved.score)


  test "arms pushed out of each other meet nowhere on stretch, and its held ends stay":
    mendAll()
    var meetings, parts, sways: array[Social, int]
    for (social, mended) in enumerateMendeds():
      let dance = mended.moved
      for i in dance.blocked:
        let span = dance.around((i, i), NARROW_SECONDS)
        inc meetings[social]
        var is_parted = false
        for (meeting, movers) in dance.ways(i):
          # Move bodies little way too, and read whether gap opens to side that was asked.
          var by = dance.sway(SLACK_READ, i, meeting)
          let guide = dance.guides[i]
          var guide_to = guide
          for who in Dancer: guide_to.turned[who] += SWAY_SHARE * (by.turned[who] - by.axis)
          guide_to.apart = dance.poses[i][APART] + SWAY_SHARE * by.apart
          guide_to.aside = dance.poses[i][ASIDE]
          var
            before = dance.placed(i).bare
            after = before
          after.place(guide_to.turned, guide_to.stoops, dance.poses[i].carried(guide, guide_to))
          let (_, share_a, share_z, _) = before.between(meeting.pair)
          func at(figure: Figure, k: int, share: float): Vector =
            ## Read place along part.
            figure.spots[figure.capsules[k].a].at * (1.0 - share) +
                figure.spots[figure.capsules[k].z].at * share

          proc apart(figure: Figure): float =
            ## Read how far first part stands off second, to side asked, at places nearest before.
            let gap = figure.at(meeting.pair.a, share_a) - figure.at(meeting.pair.z, share_z)
            dot(gap, meeting.side)

          # Hands that both dancers hold stay where they are, so no body parts one from other.
          var shift = 0.0
          for (k, share) in [(meeting.pair.a, share_a), (meeting.pair.z, share_z)]:
            shift = max(shift, distance(before.at(k, share), after.at(k, share)))
          if shift > SWAY_STILL * SWAY_SHARE * SLACK_READ.apart:
            checkpoint &"gap at moment `{i}` goes from `{before.apart}` to `{after.apart}`"
            check after.apart >= before.apart - 1e-12  # Side straight up is moved by no body.
            if after.apart > before.apart + 1e-9: inc sways[social]

          let shoves = dance.parted(span, meeting, movers)
          if shoves.len == 0: continue
          is_parted = true
          check shoves[0] == default(Shove) or span.first == 0
          check shoves[^1] == default(Shove) or span.last == dance.poses.high
          var last: Figure
          for k, shove in shoves:
            var here = dance.placed(span.first + k)
            here.place(
              dance.guides[span.first+k].turned, dance.guides[span.first+k].stoops,
              dance.poses[span.first+k].shifted(here, shove))
            if k > 0: check clearance(last, here).is_clear
            last = here
        if is_parted: inc parts[social]
    for social in Social:
      checkpoint &"`{parts}` of `{meetings}` parted, and `{sways}` sides opened by bodies"
      check sways[social] >= SWAYS_FLOOR[social]
      check meetings[social] >= MEETINGS_FLOOR[social]
      check parts[social] >= PARTED_FLOOR[social]


  test "score moved often stays within slack of what was read, and hands never take two holds":
    var
      generator = initRand(6)
      moved = SCORE_SWAP
    let span = (first: 60, last: 240)
    for _ in 0..<NUDGES:
      moved = moved.nudged(SCORE_SWAP, SLACK_READ, 1.0, span, generator)
      check moved.isWhole
      for i, here in moved.stations:
        let was = SCORE_SWAP.stations[i]
        if i <= span.first or i >= span.last: check here == was
        check abs(here.axis - was.axis) <= SLACK_READ.turn + 1e-9
        check abs(here.apart - was.apart) <= SLACK_READ.apart + 1e-9
        for who in Dancer:
          let off = here.turned[who] + here.axis - was.turned[who] - was.axis
          checkpoint &"`{who}` at `{i}` faces `{radToDeg(off):.1f}` degrees off what was read"
          check abs(off) <= SLACK_READ.turn + 1e-9
      # Swap is one moment, so its two marks move as one.
      check moved.helds[0].time_to == moved.helds[1].time_from
      check abs(moved.helds[0].time_to - SCORE_SWAP.helds[0].time_to) <= SLACK_READ.time + 1e-9


  test "arm that repair has pushed stays within slack, its elbow as well as its wrist":
    # Push elbows alone to end of slack, as repair does, and let nudge carry whole arm from there.
    let read = Social.Duck.initScore
    var
      generator = initRand(6)
      moved = read
    for kept in moved.kepts.mitems:
      for stop in kept.stops.mitems:
        stop.carry.elbow = stop.carry.elbow + (SLACK_READ.place, 0.0, 0.0)
    for _ in 0..<NUDGES:
      moved = moved.nudged(read, SLACK_READ, 1.0, (first: 600, last: 900), generator)
    check moved.isWithinSlack(read)


  test "place where joined hands meet yields to what arms reach, within slack of what was read":
    # Ask them to meet farther up than both arms reach.
    let
      once = SCORE_SHORT.play
      at = once.poses[14].point(Side.Left.grip)
    var score = SCORE_SHORT
    score.mets = @[Met(link: Side.Left, stops: @[
      (0.9, at), (1.17, at + (0.0, 0.0, 0.44)), (1.4, at)])]
    let
      spoiled = score.play
      dance = spoiled.bettered
    check spoiled.overrun.len > 0
    check dance.trouble == 0
    let off = dance.score.mets[0].stops[1].place - score.mets[0].stops[1].place
    checkpoint &"hands meet `{off}` off place that was read"
    check off.z < 0.0
    check max([abs(off.x), abs(off.y), abs(off.z)]) <= SLACK_READ.place + 1e-9

    # Fault outside of moments that repair is bound to is left as it is.
    let left = spoiled.bettered(within = (0, spoiled.overrun[0] - 1))
    check left.poses == spoiled.poses
    check left.overrun == spoiled.overrun


  test "hand on shoulder or arm of partner slides to what arm reaches, within slack":
    for (place, apart) in [
      (onShoulder(Side.Left, 70, -70, 0), 0.70), (onArm(Side.Left, 0.9, 0, -70, -70), 0.65),
    ]:
      var score = Score(
        rate: 12.0,
        stature: [1.0, 1.0],
        stations: stations(
          [(0.0, Station(apart: apart)), (2.0, Station(apart: apart))], 12.0),
        resteds: @[Rested(arm: Arm.LeadRight, stops: @[(0.9, place), (1.4, place)])],
      )
      let
        spoiled = score.play
        dance = spoiled.bettered
      check spoiled.overrun.len > 0
      check dance.trouble == 0
      for stop in dance.score.resteds[0].stops:
        checkpoint &"hand lies at `{stop.place.way}`, `{stop.place.limb}`"
        let off = stop.place.way - place.way
        check max([abs(off.x), abs(off.y), abs(off.z)]) * RADIUS_ROUND <= SLACK_READ.place + 1e-9
        if place.limb.isSome:
          check abs(stop.place.limb.get.along - place.limb.get.along) * UPPER <=
            SLACK_READ.place + 1e-9


  test "end of stretch that is held stays, even where it breaks limit":
    var
      desk: Desk
      dance = SCORE_SWAP.play
    let span = (first: 60, last: 90)
    for i in [span.first, span.last]: dance.misses[i].amount = 100.0
    let kept = dance.poses
    desk.mend(dance, span, is_held_first = true, is_held_last = true)
    for i in [span.first, span.last]: check dance.poses[i] == kept[i]


  test "repair never leaves dance less easy than it was, and clears what slack can clear":
    # Put one stop of one arm where that arm meets something, or where its limit gives too much.
    #   Slack is as read, or so wide that try which is kept though it is worse goes far astray.
    let score = SCORE_SHORT.play.toScoreLed(STOPS_EACH_SHORT)
    check score.play.trouble == 0
    for (arm, stop, off, slack, is_cleared) in [
      (Arm.LeadRight, 2, (0.18, 0.02, 0.34), SLACK_READ, true),
      (Arm.LeadRight, 4, (0.29, 0.02, -0.05), SLACK_READ, true),
      (Arm.FollowLeft, 4, (-0.03, 0.10, -0.21), SLACK_READ, true),
      (Arm.FollowRight, 8, (-0.24, -0.09, -0.14), SLACK_READ, true),
      (Arm.LeadLeft, 4, (-0.11, 0.06, -0.30), SLACK_WIDE, true),
      (Arm.LeadLeft, 9, (-0.09, -0.38, -0.21), SLACK_WIDE, true),
      (Arm.LeadRight, 8, (-0.02, -0.23, 0.14), SLACK_WIDE, true),
      (Arm.FollowRight, 2, (-0.08, 0.31, -0.28), SLACK_WIDE, false),
    ]:
      var score_spoiled = score
      template carry: untyped = score_spoiled.kepts[ord(arm)].stops[stop].carry
        ## Alias place that is spoiled.
      carry = carryTo(carry.wrist + off, carry.elbow)
      let
        spoiled = score_spoiled.play
        dance = spoiled.bettered(slack)
      checkpoint &"`{arm}`, stop `{stop}` off by `{off}`: `{spoiled.trouble}` wrong at first, " &
        &"`{dance.trouble}` after, blocked at `{dance.blocked}`"
      check spoiled.trouble > 0
      check dance.trouble <= spoiled.trouble
      if is_cleared:
        check spoiled.blocked.len > 0
        check dance.blocked.len == 0


  test "stretch played again leaves rest of dance as it was":
    let once = SCORE_BEHIND.play
    var spoiled = once
    for i in 150..152: spoiled.poses[i][Arm.LeadLeft.wrist] += 0.5
    for i in 150..152: spoiled.misses[i].amount = 100.0
    let dance = spoiled.bettered
    check dance.overrun.len == 0
    check dance.hasty.len == 0
    for i in 0..<once.poses.len:
      if abs(i - 151) < 60: continue
      checkpoint &"moment `{i}`"
      check dance.poses[i] == once.poses[i]

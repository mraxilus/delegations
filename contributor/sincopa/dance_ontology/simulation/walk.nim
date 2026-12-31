## Turn couple until something gives, keeping every moment on way.
##
##   Page cannot run engine: engine is C and page is script in browser.  So sweep is
##       run here, natively, at build time, and page plays what came of it (`design/rig`).
##     Nothing on page then needs to guess at physics.
##   Turn is walked in small steps rather than jumped, because whole point of engine
##       is that arms slide.  Pose at each moment is pose before it carried on, so arm
##       that has gone round body stays round it.
##   Couple stand for turn they are about to take.  Architect: stand for turn, hand
##       height for turn, everything for turn.  Architect: nothing fixed but preventing
##       collisions.
##     Rejected: stance chosen at rest, wherever joints sit freest standing still.  Couple
##         walk straight out of it.  How far it turns chain over crown is unmeasured on current rig.
##   Over crown, joined hand under crown band stops walk once couple are not face to face
##       (`toMoment`).  It stops still too (`rigid.gives`), so couple stand where carry keeps
##       hands up.
##     Cost: cross-name chain held above is carried 1.26 of turn, from 0.54 m.  Without this,
##         wall with its slope at 270 carries it 1.60, from 0.86 m.  Hands are then down to 1.594 m
##         at 26 moments of rig's sweep.  Both measured 2026-10-12.
##   Rig's recording keeps planned way of each of its sweeps, at band of its hold.  It keeps
##       that way however far walk would carry it.  Each moment is planned as still is
##       (Architect, issue 375, 2026-10-04, D5).  Plan answers every stop, not only hand walk
##       lets sink.  Architect ruled so (pull request 629, 2026-10-12, D1 of its notes).
##     Engine stands each planned moment, and still's judge reads it (`plannedWay`).  Rig plans
##         way it shows alone (`wayPlanned`), and every other sweep is walk alone (`swept`).
##     Cost: way plan carries less far than walk would ends there.  That is since each moment
##         it keeps stands as still would.
##     Plan carries each chain over crown through swan its card draws (`replayedWay`).  It
##         carries cross-name chain no further than 1.71 of turn, and same-name chain +1.6625.
##       Both figures are for way that turns positive, measured 2026-11-19.

{.experimental: "strictFuncs".}

import std/[atomics, cpuinfo, locks, math, options, sets, strutils, tables, typedthreads]
import ./[body, hold, limb, plan, read, rig, rigid, vector]
from ../src/dance_ontology/measure import `$`, `'deg`, `'turnsSimulation`, `*`, `+`, `+=`, `-`, `/`,
  `<`, `<=`, `=~`, abs, isAtLeast, max, Metres, min, Radians, toRadians, TurnsSimulation


const  #  Set step, pace and reach of each walk, and how distance search looks.
  STEP* = 0.02'turnsSimulation  ## Set turns walked between two moments.
  BEATS* = 200  ## Count engine steps per moment.  Slow enough to stay quasi-static.
  MOST* = 2.5'turnsSimulation  ## Bound turns tried each way before sweep gives up.
  SEEK* = Metres(0.02)
    ## Set step between standing distances tried.
    ##   Whole sweep is run at each distance, so search is what this costs.
    ##   Expected landscape is plateaus four centimetres wide, so grid half of one cannot step over
    ##       one.  Finer buys under twentieth of turn, below anything any card asks.
    ##     Width of plateaus is unmeasured on current rig.
  SMOOTHER* = 2.0  ## Set ratio by which stance further out must move arms less to be taken.
                  ##   It is taken over nearer one that carries turn as far.
                  ##   Largest leap of walk is chaotic.  Seen in mirror it differs by up
                  ##       to fifth.  Built by another compiler from same source, it differs by up
                  ##       to thirty five per cent.  Last bits are amplified.
                  ##   Choosing within five millimetres between such stances chose stances
                  ##       two steps apart.  It did so for one hold seen in mirror, and again for
                  ##       one hold built twice.
  LOOK* = Metres(0.1)
    ## Set distance further out looked once turn runs free, for stance moving arms less.
    ##   Free way is not walked over whole `SPREAD_STANDING`, fifty walks where one did.

type  #  Define moment, walk, sweep, carry and still, as walk answers each.
  Moment* = object  ## Define one moment of turn, all page needs to draw it.
    at*: TurnsSimulation  ## Hold turns from rest, signed.
    stance*: array[Body, Stance]
    arms*: seq[array[2, ArmPose]]  ## List arms each connection joins, as one pair per connection.
    trunks*: array[Body, seq[Capsule]]  ## List every trunk capsule where engine has it.
      ##   Kept for law alone (`tests/test_rigid.nim`, `deepestHeld`), and reflected for twin
      ##       (`reflected`).  Law cannot work it out again: engine is freed once walk returns.
      ##   Kept only where walk asks for it (`should_keep_capsules`), so search keeps none.
    girdles*: array[Body, array[Arm, Capsule]]  ## Hold each shoulder's capsule.
      ##   Kept for same law, as `trunks` is: girdle swings on its springs, so no stance places it.
    hands*: seq[array[2, array[PartHand, Capsule]]]
      ## List each joined hand's capsules, one pair per connection (`rigid.handCapsules`).
    room*: float  ## Hold least room any joint had here.

  Walk* = object  ## Define one sweep, one way.
    found_rest*: bool  ## Tell whether hold stood at all where this was walked from.
    apart*: Metres  ## Measure how far apart couple stood to walk it.
    is_stopped*: bool
    at*: TurnsSimulation
      ## Hold turns reached when something gave, or where planned way's last moment stands.
    why*: Stop
    which*: Option[int]  ## Name which connection gave, or none: free arm is no connection.
    whose*: Option[Hand]  ## Name whose hand, on which arm, it gave at, or none where nothing gave.
    moments*: seq[Moment]
    path*: Path
      ## Hold planned turn engine stood for these moments, one plan for each (`plannedWay`); empty
      ##     for carried walk.

  Swept* = object  ## Define both ways from one rest.
    apart*: Metres
    found_rest*: bool
    negative*, positive*: Walk

  Carry* = tuple[apart: Metres, got: TurnsSimulation, is_free: bool, leap: Metres]
    ## Define one walked distance summed up: how far apart couple stood, and turns carried.
    ##   It holds too whether turn ran free as far as asked.
    ##   It holds too furthest any point of held arm moved between two moments.

  Stood* = object  ## Define where couple stand for one still, and how it sits.
    is_holding*: bool
    apart*: Metres  ## Hold distance chosen, axis to axis.
    turns*: TurnsSimulation  ## Hold way couple were wound there, signed: their own where still
                   ##     fixes neither.
    discomfort*: Discomfort
      ## Tell how near pose there is to any end: `Inf` where no distance holds, bound of empty set.
    tried*: seq[Option[float]]
      ## List discomfort of each distance and way tried, in order: none gave.

func isPlanned*(walk: Walk): bool = walk.path.plans.len > 0
  ## Decide whether walk's moments are planned turn engine stood, and not carried walk.


func nearestWithin*[T: Moment | TurnsSimulation](
  items: openArray[T]; target, window: TurnsSimulation
): Option[int] =
  ## Find place of wind nearest `target` of those within `window` of it, or none.
  ##   Earlier of two exactly as near is kept.
  ##   Wind is item itself, or turns of moment (`Moment.at`), so walk's moments are read in place.
  ##   Window is reached within tolerance at its own scale (`isAtLeast`).  So wind one step off by
  ##       rounding is within step.

  func wind(item: T): TurnsSimulation = (when T is Moment: item.at else: item)
    ## Read wind of one item.

  for i, item in items:
    let off = abs(wind(item) - target)
    if isAtLeast(window, off) and (result.isNone or off < abs(wind(items[result.get]) - target)):
      result = some(i)



#[ Kept Answers ]#

type Store*[T] = object
  ## Define answers of one routine by every argument it was asked with, shared by every thread:
  ##     each is answered once, and thread asking what another is answering waits for it.
  ##   Routine answers from its arguments alone, so answer kept is answer it gives again,
  ##       to last bit.  Run that keeps them writes same bytes as one that does not.
  ##     Expected, and held in part: laws keep nothing, and demand each kept walk to last bit.
  ##       Law is `tests/test_rigid.nim`, "kept answers are what simulation answers now".
  lock: Lock
  cond: Cond
  done: Table[string, T]
  busy: HashSet[string]


proc initStore*[T](store: var Store[T]) =
  ## Make store ready, before any thread asks it.
  initLock(store.lock)
  initCond(store.cond)


proc answered*[T](store: var Store[T], key: string, got: var T): bool =
  ## Decide whether `key` is answered, `got` then holding answer.
  ##   Else caller now answers it, and keeps answer with `keep`.
  ##   Waits while another thread answers it.
  withLock store.lock:
    while true:
      if key in store.done:
        got = store.done[key]
        return true
      if key notin store.busy:
        store.busy.incl key
        return false
      wait(store.cond, store.lock)


proc claimed[T](store: var Store[T], key: string): bool =
  ## Decide whether `key` was neither answered nor being answered, and caller now answers it.
  withLock store.lock:
    if key in store.done or key in store.busy: return false
    store.busy.incl key
  true


proc keep*[T](store: var Store[T], key: string, answer: T) =
  ## Keep answer of `key`, and wake every thread waiting on it.
  withLock store.lock:
    store.done[key] = answer
    store.busy.excl key
  broadcast(store.cond)


proc forget*[T](store: var Store[T], key: string) =
  ## Give up `key` unanswered, so thread waiting on it answers it itself.
  withLock store.lock: store.busy.excl key
  broadcast(store.cond)


template kept*(store: var Store, key: string, answer: untyped): untyped =
  ## Get answer of `key` from `store`, or `answer` worked out once and kept there.
  ##   Plain `answer` where answers are not kept.
  var got: typeof(answer)
  if not IS_KEEPING:
    got = answer
  elif not store.answered(key, got):
    try:
      got = answer
    except CatchableError as error:
      store.forget(key)
      raise error
    store.keep(key, got)
  got

func bits*(value: float): string = toHex(cast[uint64](value))
  ## Spell float as its bits: key that tells every two values apart, nought from minus nought too.

func bits*(amount: TurnsSimulation): string = bits(float(amount))
  ## Spell count of turns as its bits, as `bits` spells float.

func bits*(length: Metres): string = bits(float(length))
  ## Spell length as its bits, as `bits` spells float.


func key*(rig: Rig, links: seq[Link], parts: varargs[string]): string =
  ## Build key of one question: rig, hold and every other argument, each as its own text.
  result = $rig
  for link in links: result.add "|" & $link
  for part in parts: result.add "|" & part


#  Keep every answer one run gives, for every thread.
#    Mutable and global: run sets each before any thread starts, and every thread reads it.
var
  IS_KEEPING* = false  ## Tell whether answers are kept: off unless run asks, so laws ask afresh.
  PLANS: Store[Path]  ## Keep every path planned, by `keyOfPlan`.
  SWEEPS: Store[tuple[positive, negative: Walk]]  ## Keep both ways of every sweep.
  WALKS: Store[tuple[walk: Walk, most: TurnsSimulation]]
    ## Keep every walk from one distance, as far as asked.
  STANDS: Store[Stood]  ## Keep every distance search of still.
  REACHES: Store[bool]  ## Keep every carried reach.
  PLANNED_HOLDS: Store[bool]  ## Keep every planned still, as `isPlannedHolding` answers it.
  PLANNED_REACHES: Store[bool]  ## Keep every planned reach.
initStore(PLANS)
initStore(SWEEPS)
initStore(WALKS)
initStore(STANDS)
initStore(REACHES)
initStore(PLANNED_HOLDS)
initStore(PLANNED_REACHES)

proc keepAnswers*() =
  ## Keep every answer of this run, for every thread: call before any thread starts.
  ##   Recording asks one question in many jobs: 384 planned paths, of which 132 differ.  And
  ##       95 stills are asked by rig and modelled both, field for field.  Both counted 2026-10-04.
  IS_KEEPING = true



#[ Mirror ]#

type Twin* = object
  ## Define question as its mirror twin asks it.
  ##   One of two questions that are each other's mirror is answered.
  ##   Other is that answer reflected.
  ##   Twin of hold is its mirror image, each hand on other arm, at other turn.  Lead's left
  ##       arm first is answered, of two holds that are each other's mirror.  Of hold that is
  ##       its own mirror, way that turns positive is answered.
  ##   Hold that rests face to back has no twin.  Its rest is wound one way (`rests`), so
  ##       mirror image of its rest is other rest.  Same-name chain at minus half unwinds to
  ##       face to face, and at plus half winds whole turn.
  is_reflected*: bool  ## Tell whether question is answered as its twin's answer, reflected.
  links*: seq[Link]  ## Name hold twin asks, in its own order.
  turns*: TurnsSimulation  ## Hold turn twin asks, other sign.
  order*: seq[int]  ## List link of twin that each link of question is mirror of.

func isSameEnds(a, b: Link): bool = a.ends[0] == b.ends[0] and a.ends[1] == b.ends[1]
  ## Decide whether two connections join same two hands, in same order.


func twinAnswering*(links: seq[Link], turns: TurnsSimulation, is_away: bool): Twin =
  ## Find twin that answers question of this hold and turn, or question itself.
  let is_own = isMirrorSame(links)
  result = Twin(links: links, turns: turns)
  result.is_reflected = not is_away and
      (if is_own: turns < 0'turnsSimulation else: links[0].ends[0].arm == Arm.Right)
  if not result.is_reflected:
    for k in 0..<links.len: result.order.add k
    return
  result.turns = -turns
  if not is_own:
    result.links = @[]
    for link in links: result.links.add mirrored(link)
  for link in links:
    let image = mirrored(link)
    for j, other in result.links:
      if isSameEnds(other, image): result.order.add j


func partners*(rig: Rig): seq[int] =
  ## List trunk capsule on other side of body from each, as `rigid.trunkCapsules` lists them:
  ##     itself where it lies on body's middle.
  let trunk = trunkCapsules(rig)
  for t, capsule in trunk:
    var partner = t
    for u, other in trunk:
      # Exact: partner is built by same formula, its side mirrored.
      if other.a.x == -capsule.a.x and other.a.z == capsule.a.z and
          float(other.radius) == float(capsule.radius): partner = u
    result.add partner


func reflected(capsule: Capsule): Capsule =
  ## Mirror capsule across couple's line.
  (mirrored(capsule.a), mirrored(capsule.z), capsule.radius)


func reflected(pose: ArmPose): ArmPose =
  ## Mirror arm's four points: arm of other side.
  ArmPose(shoulder: mirrored(pose.shoulder), elbow: mirrored(pose.elbow),
          wrist: mirrored(pose.wrist), join: mirrored(pose.join))


func reflected*(stance: Stance, rest: Radians): Stance =
  ## Mirror stance: facing reflected about way body faces at rest.
  ##   So turn wound either way keeps its laps.
  Stance(centre: (-stance.centre.x, stance.centre.y), facing: 2.0 * rest - stance.facing)


func reflected(
  moment: Moment, order: seq[int], rests: array[Body, Radians], partners: seq[int]
): Moment =
  ## Mirror moment of twin: moment of question it answers.
  result = Moment(at: -moment.at, room: moment.room)
  for who in Body: result.stance[who] = reflected(moment.stance[who], rests[who])
  for k in 0..<order.len:
    let arms = moment.arms[order[k]]
    result.arms.add [reflected(arms[0]), reflected(arms[1])]
    # Each capsule of hand is its own seen in mirror.  Hand's own terms mirror with it, so
    #     order across hand holds.
    var hands: array[2, array[PartHand, Capsule]]
    for e in 0..1:
      for part in PartHand: hands[e][part] = reflected(moment.hands[order[k]][e][part])
    result.hands.add hands
  for who in Body:
    for t in 0..<moment.trunks[who].len:
      result.trunks[who].add reflected(moment.trunks[who][partners[t]])
    for arm in Arm: result.girdles[who][arm] = reflected(moment.girdles[who][armOther(arm)])


func reflected(walk: Walk, order: seq[int], rests: array[Body, Radians], partners: seq[int]):
    Walk =
  ## Mirror walk of twin: walk of question it answers.
  ##   Hand that gave is other arm of same body, where any gave.
  ##   Planned way's path is seen in mirror too (`plan.mirrored`).
  result = Walk(found_rest: walk.found_rest, apart: walk.apart, is_stopped: walk.is_stopped,
                at: walk.at, why: walk.why, which: walk.which, whose: walk.whose,
                path: (if walk.isPlanned: mirrored(walk.path) else: walk.path))
  if walk.is_stopped and walk.why != Stop.None:
    if walk.which.isSome: result.which = some(order.find(walk.which.get))
    if walk.whose.isSome:
      result.whose = some((body: walk.whose.get.body, arm: armOther(walk.whose.get.arm)))
  for moment in walk.moments: result.moments.add reflected(moment, order, rests, partners)


func reflected(stood: Stood): Stood =
  ## Mirror still's distance search of twin: way wound is other way.
  ##   Each distance and way tried is tried in same order.
  result = stood
  result.turns = -stood.turns


func rests(rig: Rig, apart: Metres, is_away: bool): array[Body, Radians] =
  ## Find way each body faces at rest: what its facing is reflected about.
  let stance = restStance(apart, is_away)
  for who in Body: result[who] = stance[who].facing



#[ Every Core ]#

type Batch[A, R] = object
  ## Define asks answered on every core at once, each answer in its own place.
  asks: seq[A]
  answers: seq[R]
  answer: proc(ask: A): R {.gcsafe, nimcall.}
  next: Atomic[int]  ## Hold place in `asks` of next ask to take.


proc answering[A, R](batch: ptr Batch[A, R]) {.thread.} =
  ## Take asks until none is left, and put each answer in its place.
  {.cast(gcsafe).}:
    while true:
      let k = batch.next.fetchAdd(1)
      if k >= batch.asks.len: break
      batch.answers[k] = batch.answer(batch.asks[k])


proc onEveryCore*[A, R](asks: seq[A], answer: proc(ask: A): R {.gcsafe, nimcall.}): seq[R] =
  ## Answer each ask, on every core at once, in order of asks.
  ##   Each ask builds its own world and frees it, so which core answers it and when
  ##       changes no answer.
  ##     Expected, and held in part: same law walks again, on its own cores, what recorder walked
  ##         on its (`tests/test_rigid.nim`).
  if asks.len == 1: return @[answer(asks[0])]
  var batch = Batch[A, R](asks: asks, answer: answer)
  batch.answers.setLen(asks.len)
  var threads = newSeq[Thread[ptr Batch[A, R]]](min(asks.len, max(1, countProcessors())))
  for thread in threads.mitems: createThread(thread, answering[A, R], addr batch)
  joinThreads(threads)
  batch.answers

# Mutable and global: workers of one run say they are idle, and every search reads it.
var SPARE*: Atomic[int]  ## Count cores no job of run holds: workers that found queue empty.


proc batchFrom*[T](items: seq[T], first: int): seq[T] =
  ## Take items from `first` on that one search asks at once: one, and one more for each spare
  ##     core.
  ##   While every core holds job, search walks nothing past distance it stops at.
  ##     As queue empties, its last jobs take cores others leave.
  items[first..<min(items.len, first+min(1+SPARE.load, max(1, countProcessors())))]


iterator stands*(rig: Rig): Metres =
  ## Yield every distance couple may stand at, from clear of each other outward.
  ##   Only thing fixed about where couple stand is that they are not inside each
  ##       other.  Everything else is theirs to choose for what they are about to do.
  let least = touching(rig) + CLEAR
  var apart = least
  while apart <= least + SPREAD_STANDING:
    yield apart
    apart = apart + SEEK


proc toMoment(couple: Couple, at: TurnsSimulation, should_keep_capsules = false): tuple[
    moment: Moment, why: Stop, which: Option[int], whose: Option[Hand]] =
  ## Read every connection at this moment, and say what gave, if anything.
  ##   It is connection, or free arm, which names no connection (`rigid.stoppedFree`).
  ##   Or it is joined hand under crown.
  ##   Over crown, once couple are not face to face, joined hands stay above heads all through
  ##       sweep.  They do so in every still too.  Architect ruled both, in issue 611, 2026-10-11.
  ##     Hand under crown band less its sag gives (`rigid.handUnder`), as still's does
  ##         (`rigid.gives`).
  ##     Not face to face is `rigid.up` whole, quarter turn away either side.  Architect ruled so
  ##         (pull request 629, 2026-10-12, D2).  Still holds band coming back from eighth turn too
  ##         (`rigid.height`), and walk does not.
  ##     Stop names lowest hand (`Stop.Band`).
  ##   Capsules of trunks and girdles are read only where law asks (`should_keep_capsules`).
  result.moment = Moment(at: at, stance: couple.chestStances, room: Inf)
  if should_keep_capsules:
    for shape in couple.shapes:
      if shape.mark == Mark.Trunk:
        let ends = couple.ends(shape)
        result.moment.trunks[shape.who].add (ends.a, ends.z, shape.radius)
      elif shape.mark == Mark.Girdle:
        let ends = couple.ends(shape)
        result.moment.girdles[shape.who][shape.arm] = (ends.a, ends.z, shape.radius)
  result.why = Stop.None
  result.which = none(int)
  result.whose = none(Hand)
  # Read deepest contact once, for every connection, since engine stands still while they are read.
  let deep = (if couple.links.len > 0: deepest(couple) else: OVERLAP_NONE)
  for i in 0..<couple.links.len:
    let pose = couple.poseLink(i)
    result.moment.arms.add pose.arms
    var hands: array[2, array[PartHand, Capsule]]
    for k, hand in couple.links[i].ends:
      for shape in couple.shapes:
        if shape.part.isNone or shape.who != hand.body or shape.arm != hand.arm: continue
        let ends = couple.ends(shape)
        hands[k][shape.part.get] = (ends.a, ends.z, shape.radius)
    result.moment.hands.add hands
    result.moment.room = min(result.moment.room, roomAt(couple, pose, i))
    if result.why == Stop.None:
      let (gave, whose) = couple.stoppedBy(i, pose, deep)
      if gave != Stop.None:
        result.why = gave
        result.which = some(i)
        result.whose = whose
  # Free arm gives too, and no connection is it.
  if result.why == Stop.None:
    let free = couple.stoppedFree
    if free.isSome: (result.why, result.whose) = (Stop.Swing, free)
  # Joined hand under crown gives once couple are not face to face.
  if result.why == Stop.None and couple.band == Band.Crown and couple.up >= 1.0:
    let under = couple.handUnder(couple.bandNow.lower)
    if under.isSome:
      result.why = Stop.Band
      let (which, whose) = under.get
      (result.which, result.whose) = (some(which), some(whose))


proc walkedRaw*(
  rig: Rig;
  band: Band;
  links: seq[Link];
  who: Body;
  apart: Metres;
  most, step: TurnsSimulation;
  is_away: bool;
  head: Body;
  should_keep_capsules = false;
): Walk =
  ## Turn one way from one standing distance until something gives, or until
  ##     `most` is reached.
  var couple = build(rig, restStance(apart, is_away), band, links, head, is_away)
  couple.settle()
  result.apart = apart
  var at = 0'turnsSimulation
  let first = toMoment(couple, at, should_keep_capsules)
  result.found_rest = first.why == Stop.None
  result.moments.add first.moment
  while not isAtLeast(abs(at), abs(most)):
    couple.turn(who, step, BEATS)
    at += step
    let now = toMoment(couple, at, should_keep_capsules)
    if now.why != Stop.None:
      result.is_stopped = true
      result.at = abs(at)
      result.why = now.why
      result.which = now.which
      result.whose = now.whose
      break
    result.moments.add now.moment
  couple.free()


func cut(walk: Walk, most: TurnsSimulation): Walk =
  ## Cut walk as `walkedRaw` gives it to `most`, from one it gave to `most` or further.
  ##   Both walks start from same distance.
  ##   Each step is taken where same step was, and `most` only ends loop.
  ##   Moment keeps turn it was reached at, so loop reads same sums walk did.
  result = Walk(found_rest: walk.found_rest, apart: walk.apart)
  result.moments.add walk.moments[0]
  var k = 0
  while not isAtLeast(abs(result.moments[^1].at), abs(most)):
    inc k
    if k == walk.moments.len:
      result.is_stopped = true
      result.at = walk.at
      result.why = walk.why
      result.which = walk.which
      result.whose = walk.whose
      break
    result.moments.add walk.moments[k]


proc walked*(
  rig: Rig;
  band: Band;
  links: seq[Link];
  who: Body;
  apart: Metres;
  most, step: TurnsSimulation;
  is_away: bool;
  head: Body;
  should_keep_capsules = false;
): Walk =
  ## Turn one way from one standing distance until something gives, or until `most` is
  ##     reached (`walkedRaw`).
  ##   Twin's walk reflected answers mirror image (`twinAnswering`).
  ##   Kept walk as far or further from same distance gives this one cut short (`cut`):
  ##       sweep walks every distance to `MOST`, and reach asks each again to its own turn.
  let twin = twinAnswering(links, step, is_away)
  if twin.is_reflected:
    let walk = walked(
      rig, band, twin.links, who, apart, most, twin.turns, is_away, head, should_keep_capsules
    )
    return reflected(walk, twin.order, rests(rig, apart, is_away), partners(rig))
  if not IS_KEEPING:
    return walkedRaw(rig, band, links, who, apart, most, step, is_away, head, should_keep_capsules)
  let key = key(
    rig, links, $band, $who, bits(apart), bits(step), $is_away, $head, $should_keep_capsules
  )
  var got: tuple[walk: Walk, most: TurnsSimulation]
  if WALKS.answered(key, got):
    if got.walk.is_stopped or abs(got.most) >= abs(most): return cut(got.walk, most)
    return walkedRaw(rig, band, links, who, apart, most, step, is_away, head, should_keep_capsules)
  try:
    result =
      walkedRaw(rig, band, links, who, apart, most, step, is_away, head, should_keep_capsules)
  except CatchableError as error:
    WALKS.forget(key)
    raise error
  WALKS.keep(key, (result, most))


type WalkAsk = tuple[rig: Rig, band: Band, links: seq[Link], who: Body, apart: Metres,
                      most, step: TurnsSimulation, is_away: bool, head: Body, is_raw: bool]
  ## Define one walk, by every argument it is walked with.  Raw walk is engine's own (`walkedRaw`).


proc walkedFor(ask: WalkAsk): Walk {.gcsafe, nimcall.} =
  ## Walk one ask, as `walked` walks it, or as engine walks it where raw.
  {.cast(gcsafe).}:
    if ask.is_raw:
      walkedRaw(ask.rig, ask.band, ask.links, ask.who, ask.apart, ask.most, ask.step,
                ask.is_away, ask.head)
    else:
      walked(ask.rig, ask.band, ask.links, ask.who, ask.apart, ask.most, ask.step,
             ask.is_away, ask.head)


proc stood*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  turns: TurnsSimulation,
  is_away: bool,
  head: Body,
  apart: Metres,
  who = Body.Two,
): tuple[is_holding: bool, couple: Couple] =
  ## Give couple wound to this facing from rest at this one distance, `who` turning.
  ##   Leave couple standing there, and give whether pose holds.
  ##   Caller frees couple, holding or not.
  ##   Wound, not built there.  Winding is path, not facing.  Couple built at
  ##       whole turn stand exactly as at none.  So diamond read as open and swan
  ##       as cross.  Every wound still on Reference was answered by unwound
  ##       pose.  And built at facing and settled, lift never came.  Every joined hand of every
  ##       still past face to face hung at hip height, 0.87 m, over crown.  So couple are turned
  ##       there as walk turns them, hands lifted as they leave face to face.  Then they are let
  ##       stand.
  ##   Way in is walk's own, at walk's own pace, from this one distance.  Still
  ##       card claims position exists.  Position that is winding of arms
  ##       exists only where some winding gets there.
  result.couple = build(rig, restStance(apart, is_away), band, links, head, is_away)
  result.couple.settle()
  result.is_holding = result.couple.gives == Stop.None
  if not result.is_holding:
    return
  let step = (if turns >= 0'turnsSimulation: STEP else: -STEP)
  var at = 0'turnsSimulation
  while not isAtLeast(abs(at), abs(turns)):
    result.couple.turn(who, step, BEATS)
    at += step
    if result.couple.gives != Stop.None:
      result.is_holding = false
      return
  # Left to stand: turn has stopped, and hold is asked of couple at rest there.
  result.couple.advance(SETTLE)
  result.is_holding = result.couple.gives == Stop.None


func mirrored*(over: Option[Arm]): Option[Arm] =
  ## Mirror lead's arm card names, over or straight: each arm is other arm there, and
  ##     none is none.
  if over.isSome: some(armOther(over.get)) else: over

type Swan* = tuple[straight: Arm, turns: TurnsSimulation]
  ## Define swan planned way winds through: lead's arm its card draws straight, and turns.
  ##   Arm runs straight through other's hoop.
  ##   Turns count from rest card stands at, signed as way turns (rule 31).


func mirrored*(swan: Option[Swan]): Option[Swan] =
  ## Mirror swan: other arm straight, wound other way about; none is none.
  if swan.isSome: some((armOther(swan.get.straight), -swan.get.turns)) else: swan


proc laysOver(couple: Couple, over: Arm): bool =
  ## Decide whether couple lay connection of lead's arm `over` on top, as its card draws it.
  ##   Read it at lead's crossing: crossing nearest lead along both connections (`read.crossings`).
  var arms: Arms
  for i in 0..<couple.links.len: arms.add couple.poseLink(i).arms
  let found = crossings(arms)
  if found.len == 0: return false
  var first = found[0]
  for crossing in found:
    if crossing.along + crossing.across < first.along + first.across: first = crossing
  couple.links[first.over].ends[0].arm == over

const CROSSINGS_SWAN = 3  ## Count crossings swan's card draws round straight line (rule 31).


func isSwanDrawn(arms: Arms, links: seq[Link], straight: Arm): bool =
  ## Tell whether arms stand swan as its card draws it: three crossings.
  ##   Crossings are held round connection of lead's arm `straight`.
  ##   That connection winds on itself less than other, and runs no further in plan
  ##       (`read.writhe`, `read.runInPlan`).
  ##   Connection whose shoulders stand one above other in plan runs no length there.  So swan is
  ##       not read as drawn.
  if crossings(arms).len != CROSSINGS_SWAN: return false
  let
    pole = (if links[0].ends[0].arm == straight: 0 else: 1)
    hoop = 1 - pole
  if not (abs(writhe(arms, pole)) < abs(writhe(arms, hoop))): return false
  let (pole_run, hoop_run) = (runInPlan(arms, pole), runInPlan(arms, hoop))
  pole_run.isSome and hoop_run.isSome and pole_run.get <= hoop_run.get


proc isSwanDrawn(couple: Couple, straight: Arm): bool =
  ## Tell whether couple stand swan as its card draws it, read off its arms.
  var arms: Arms
  for i in 0..<couple.links.len: arms.add couple.poseLink(i).arms
  arms.isSwanDrawn(couple.links, straight)


func isSwanStood(walk: Walk, links: seq[Link], swan: Option[Swan]): bool =
  ## Tell whether walk stands `swan` as its card draws it, or names none.
  ##   Read at its moment nearest swan, within step of it (`isSwanDrawn`).
  if swan.isNone: return true
  let nearest = nearestWithin(walk.moments, swan.get.turns, STEP)
  nearest.isSome and walk.moments[nearest.get].arms.isSwanDrawn(links, swan.get.straight)


proc standsAt(
  rig: Rig,
  band: Band,
  links: seq[Link],
  turns: TurnsSimulation,
  is_away: bool,
  head: Body,
  apart: Metres,
  who: Body,
  over = none(Arm),
  straight = none(Arm),
): Stood =
  ## Find whether pose holds at this facing from this one distance, and how it sits.
  ##   Card that draws crossing (`over`) holds only where pose lays its connection over.  Pose
  ##       that crosses nothing, or crosses other way, is another position than one card draws.
  ##   Swan (`straight`) holds only where pose winds hoop round pair card draws straight.
  let (is_holding, couple) = stood(rig, band, links, turns, is_away, head, apart, who)
  result = Stood(is_holding: is_holding and (over.isNone or couple.laysOver(over.get)) and
                     (straight.isNone or couple.isSwanDrawn(straight.get)),
                 apart: apart, turns: turns, discomfort: couple.discomfortWorst)
  couple.free()


type StandAsk = tuple[rig: Rig, band: Band, links: seq[Link], turns: TurnsSimulation, is_away: bool,
                       head: Body, apart: Metres, who: Body, over, straight: Option[Arm]]
  ## Define one still stood at one distance, by every argument it is stood with.


proc stoodFor(ask: StandAsk): Stood {.gcsafe, nimcall.} =
  ## Stand one ask, as `standsAt` stands it.
  {.cast(gcsafe).}:
    standsAt(ask.rig, ask.band, ask.links, ask.turns, ask.is_away, ask.head, ask.apart, ask.who,
             ask.over, ask.straight)


proc standingSearched(
  rig: Rig;
  band: Band;
  links: seq[Link];
  turns: TurnsSimulation;
  is_away: bool;
  head: Body;
  is_either_way: bool;
  who: Body;
  over, straight: Option[Arm];
): Stood =
  ## Find where couple stand for this still.
  ##   It is distance whose pose holds nearest to ease, of every distance couple may stand at.
  ##   Still card claims position exists; moving one claims couple can carry to
  ##       it under one manner.  They are not same question, and `simulation/verdicts`
  ##       keeps them apart.  Still is wound there all same, as `stood` says why:
  ##       what is asked once there is whether it holds standing, not whether
  ##       that way in was one card meant.
  ##   Every distance is asked, and one at ease is taken over one that merely
  ##       holds.  First that holds is chest to chest.  There couple asked Face-to-back
  ##       have follow's free arm crushed between two torsos.  They would stand anywhere else.
  ##     Of two equal distances, nearer is taken.
  ##   Distance at ease outright ends search.  No distance further out is nearer
  ##       to ease than nought, and of two equal, nearer is kept.  So first at ease is
  ##       couple's choice.  Only still no distance eases pays for whole search.
  ##   Still that fixes no way about (`either`) is wound either way at every
  ##       distance.  Of two equal ways, way asked is kept.  Card claims position,
  ##       and couple take whichever way there sits easier.
  ##   Distances and ways are stood on every core at once, batch by batch, and taken in
  ##       their order (`onEveryCore`).
  result = Stood(is_holding: false, discomfort: Discomfort(most: Inf))
  var
    tried: seq[Option[float]]
    asks: seq[StandAsk]
  for far in stands(rig):
    for way in (if is_either_way: @[turns, -turns] else: @[turns]):
      asks.add (rig, band, links, way, is_away, head, far, who, over, straight)
  var first = 0
  while first < asks.len:
    let batch = asks.batchFrom(first)
    for got in onEveryCore(batch, stoodFor):
      tried.add (if got.is_holding: some(got.discomfort.most) else: none(float))
      if got.is_holding and (not result.is_holding or got.discomfort.most < result.discomfort.most):
        result = got
      result.tried = tried
      if result.is_holding and result.discomfort.most <= 0.0: return
    first += batch.len


proc standing*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  turns: TurnsSimulation,
  is_away = false,
  head = Body.Two,
  is_either_way = false,
  who = Body.Two,
  over = none(Arm),
  straight = none(Arm),
): Stood =
  ## Find where couple stand for this still (`standingSearched`).
  ##   It is distance whose pose holds nearest to ease, of every distance couple may stand at.
  ##   Twin's answer reflected answers mirror image (`twinAnswering`).
  let twin = twinAnswering(links, turns, is_away)
  if twin.is_reflected:
    return reflected(standing(rig, band, twin.links, twin.turns, is_away, head, is_either_way,
                              who, mirrored(over), mirrored(straight)))
  kept(
    STANDS,
    key(rig, links, $band, bits(turns), $is_away, $head, $is_either_way, $who, $over, $straight),
    standingSearched(rig, band, links, turns, is_away, head, is_either_way, who, over, straight),
  )


proc isHoldingAt*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  turns: TurnsSimulation,
  is_away = false,
  head = Body.Two,
  apart = Metres(0.0),
  is_either_way = false,
  who = Body.Two,
  over = none(Arm),
  straight = none(Arm),
): bool =
  ## Decide whether any pose holds at this facing, `who` turning, from any distance couple may
  ##     stand at.
  ##   Twin's answer answers mirror image (`twinAnswering`).
  let twin = twinAnswering(links, turns, is_away)
  if twin.is_reflected:
    return isHoldingAt(rig, band, twin.links, twin.turns, is_away, head, apart, is_either_way,
                       who, mirrored(over), mirrored(straight))
  if apart > Metres(0.0):
    return standsAt(rig, band, links, turns, is_away, head, apart, who, over, straight).is_holding
  standing(rig, band, links, turns, is_away, head, is_either_way, who, over, straight).is_holding


proc isReachingSearched(
  rig: Rig;
  band: Band;
  links: seq[Link];
  turns: TurnsSimulation;
  is_away: bool;
  who, head: Body;
  swan: Option[Swan]
): bool =
  ## Decide whether couple carry this hold that far from any distance they may stand at.
  ##   Card asks whether couple can do this, and couple choose where to stand for
  ##       it.  So one distance carrying it is enough, and answer comes as soon as
  ##       one does.  Easy card costs single sweep, and only card nothing reaches
  ##       pays for whole search.
  ##   Sweep is asked for no more than card wants.  So distance that gets there is
  ##       not walked further to find out how much further it would go.
  ##   Card that ends at `swan` counts only walk that stands it as card draws it (`isSwanStood`).
  # Answer nought at once, since rest reaches it, at scale of one turn.
  if turns =~ 0'turnsSimulation: return true

  # Walk distances on every core at once, batch by batch, and take them in their order.
  let step = (if turns >= 0'turnsSimulation: STEP else: -STEP)
  var asks: seq[WalkAsk]
  for far in stands(rig):
    asks.add (rig: rig, band: band, links: links, who: who, apart: far, most: abs(turns),
              step: step, is_away: is_away, head: head, is_raw: false)
  var first = 0
  while first < asks.len:
    let batch = asks.batchFrom(first)
    for walk in onEveryCore(batch, walkedFor):
      if walk.found_rest and not walk.is_stopped and walk.isSwanStood(links, swan):
        return true
    first += batch.len
  false


proc isReaching*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  turns: TurnsSimulation,
  is_away = false,
  who = Body.Two,
  head = Body.Two,
  swan = none(Swan),
): bool =
  ## Decide whether couple carry this hold that far from any distance they may stand at
  ##     (`isReachingSearched`).
  ##   Twin's answer answers mirror image (`twinAnswering`).
  ##   Card that ends at `swan` asks for it as its card draws it, and twin for mirror's swan.
  let twin = twinAnswering(links, turns, is_away)
  if twin.is_reflected:
    return isReaching(rig, band, twin.links, twin.turns, is_away, who, head, mirrored(swan))
  kept(REACHES, key(rig, links, $band, bits(turns), $is_away, $who, $head, $swan),
       isReachingSearched(rig, band, links, turns, is_away, who, head, swan))


func leap*(walk: Walk): Metres =
  ## Measure furthest any point of any held arm moves between two moments of walk.
  ##   Hand is read at both ends of its capsules, fingertips among them.  Join is not: it
  ##       lies on hand, between ends that are read.
  for j in 1..<walk.moments.len:
    for i in 0..<walk.moments[j].arms.len:
      for k in 0..1:
        let
          before = walk.moments[j-1].arms[i][k]
          after = walk.moments[j].arms[i][k]
        for (p, q) in [
          (before.shoulder, after.shoulder),
          (before.elbow, after.elbow),
          (before.wrist, after.wrist),
        ]:
          result = max(result, Metres(distance(p, q)))
        for part in PartHand:
          let (was, now) = (walk.moments[j-1].hands[i][k][part], walk.moments[j].hands[i][k][part])
          result = max(result, Metres(max(distance(was.a, now.a), distance(was.z, now.z))))


func turnsHeld*(walk: Walk): TurnsSimulation =
  ## Get turns from rest of furthest moment walk holds; less than none where it holds no rest.
  if not walk.found_rest or walk.moments.len == 0: TurnsSimulation(-Inf)
  else: abs(walk.moments[^1].at)


func chosen*(walks: openArray[Carry]): Option[int] =
  ## Pick which of walked distances couple stand at, or none where none was walked.
  ##   Nearest carrying turn as far as any to one step is picked, unless one further out wins.
  ##   One further out wins where it moves arms less than `SMOOTHER` times as far
  ##       between moments.
  ##   Turn that runs free carries further than any that stops, however far that one gave.
  ##   To one step: stop is decided at moment something gives.  Mirror-image
  ##       holds give one moment apart from same distance.  Furthest to last bit
  ##       stood L-l at 0.42 for 1.00 and R-r at 0.38 for 0.98, two steps apart.
  var
    is_any_free = false
    far = TurnsSimulation(-Inf)
      #  Hold furthest turn that stopped: bound of empty set where none stopped.
  for carry in walks:
    if carry.is_free: is_any_free = true
    else: far = max(far, carry.got)
  for i, carry in walks:
    if carry.is_free != is_any_free: continue
    if not carry.is_free and not isAtLeast(STEP, far - carry.got): continue
    if result.isNone or SMOOTHER * carry.leap < walks[result.get].leap: result = some(i)


proc furthest(
  rig: Rig;
  band: Band;
  links: seq[Link];
  who: Body;
  most, step: TurnsSimulation;
  is_away: bool;
  head: Body;
  is_raw: bool;
): Walk =
  ## Walk one way from whichever distance carries it furthest.
  ##   Among distances carrying it as far, walk from one where arms move least between moments.
  ##   This is what `reaches` asks, kept whole.  Page has to draw one turn, so it
  ##       wants moments of best of them rather than bare yes.  Distance that never
  ##       leaves rest is no distance to stand at and is passed over.
  ##   Rejected: nearest distance that carries turn, which is chest to chest.  No couple
  ##       would turn under arm there.  Joined hands pinned between two torsos pop up between
  ##       heads in one moment.  How far is unmeasured on current rig.
  ##   Couple stand where move is smooth.  Once turn runs free search looks `LOOK` further out
  ##       for that, and no further.  That is since walking every distance that carries free
  ##       turn costs fifty walks where one does.
  ##   Distances are walked on every core at once, batch by batch, and taken in their order:
  ##       walk past where search stops is walked and not taken.  Raw search walks engine's own
  ##       walks (`walkedRaw`).
  var
    walks: seq[Walk]
    carries: seq[Carry]
    free = Metres(Inf)  #  Hold first distance turn ran free from.
    asks: seq[WalkAsk]
  for apart in stands(rig):
    asks.add (rig, band, links, who, apart, most, step, is_away, head, is_raw)
  var first = 0
  block search:
    while first < asks.len:
      let batch = asks.batchFrom(first)
      for walk in onEveryCore(batch, walkedFor):
        if walk.apart > free + LOOK + SEEK / 2.0: break search
        if not walk.found_rest: continue
        walks.add walk
        carries.add (walk.apart, (if walk.is_stopped: walk.at else: turnsHeld(walk)),
                     not walk.is_stopped, leap(walk))
        if carries[^1].is_free: free = min(free, walk.apart)
      first += batch.len
  let pick = chosen(carries)
  if pick.isSome: result = walks[pick.get]


proc ways(
  rig: Rig;
  band: Band;
  links: seq[Link];
  who: Body;
  most, step: TurnsSimulation;
  apart: Metres;
  is_away: bool;
  head: Body;
  is_raw: bool;
): tuple[positive, negative: Walk] =
  ## Walk both ways of sweep, each from wherever that way carries furthest.
  ##   `who` turns; `head` is whose crown joined hands are carried over.  Callers
  ##       pass same dancer for both.  One whose facing turns against connection has
  ##       connection go round them.  So round over crown is over their crown.
  ##   Two ways stand where each of them wants, not both where one of them does.
  ##     Turning one way and turning other are two turns, and couple about to
  ##         take either stand for that one.
  ##   Hold that is its own mirror walks way that turns positive.  Other way is it
  ##       reflected (`twinAnswering`), unless it rests face to back or sweep is raw.

  proc way(towards: TurnsSimulation): Walk =
    ## Walk one way, `towards` its own step: engine's own walk where raw, and walk alone otherwise.
    if apart > Metres(0.0) and is_raw:
      walkedRaw(rig, band, links, who, apart, most, towards, is_away, head)
    elif apart > Metres(0.0): walked(rig, band, links, who, apart, most, towards, is_away, head)
    else: furthest(rig, band, links, who, most, towards, is_away, head, is_raw)

  if isMirrorSame(links) and not is_away and not is_raw:
    let
      ahead = way(abs(step))
      twin = twinAnswering(links, -1'turnsSimulation, is_away)
      behind = reflected(ahead, twin.order, rests(rig, ahead.apart, is_away), partners(rig))
    return (if step >= 0'turnsSimulation: (ahead, behind) else: (behind, ahead))
  (way(step), way(-step))


func initSwept(positive, negative: Walk): Swept =
  ## Build sweep of these two ways: couple stand where way that got further stood.
  result = Swept(positive: positive, negative: negative)
  result.found_rest = positive.found_rest or negative.found_rest
  result.apart = (if positive.at >= negative.at: positive.apart else: negative.apart)
  if not result.found_rest:
    result = Swept(apart: result.apart)


proc swept*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  who = Body.Two,
  most = MOST,
  step = STEP,
  apart = Metres(0.0),
  is_away = false,
  head = Body.Two,
  is_raw = false,
): Swept =
  ## Sweep both ways, each from wherever that way carries furthest (`ways`).
  ##   Twin's sweep reflected answers mirror image.  Its way that turns positive is other
  ##       one's that turns negative (`twinAnswering`).
  ##   Raw sweep is engine's own: it reflects no twin, and keeps nothing, so no other
  ##       sweep reads it.
  if is_raw:
    let (positive, negative) =
      ways(rig, band, links, who, most, step, apart, is_away, head, is_raw = true)
    return initSwept(positive, negative)
  let twin = twinAnswering(links, 1'turnsSimulation, is_away)
  if twin.is_reflected and not isMirrorSame(links):
    let (positive, negative) = kept(
      SWEEPS,
      key(rig, twin.links, $band, $who, bits(most), bits(step), bits(apart), $is_away, $head),
      ways(rig, band, twin.links, who, most, step, apart, is_away, head, is_raw = false),
    )
    let partners = partners(rig)
    return initSwept(
      reflected(negative, twin.order, rests(rig, negative.apart, is_away), partners),
      reflected(positive, twin.order, rests(rig, positive.apart, is_away), partners),
    )
  let (positive, negative) = kept(
    SWEEPS,
    key(rig, links, $band, $who, bits(most), bits(step), bits(apart), $is_away, $head),
    ways(rig, band, links, who, most, step, apart, is_away, head, is_raw = false),
  )
  initSwept(positive, negative)



#[ Planned Turn ]#

const  #  Set how engine stands planned moments, and styles planner tries.
  STEER* = 30.0  ## Set hertz every joint is sprung toward plan at: what dancer's muscles hold.
    ##   Measured on D07, 2026-10-01: at fifteen engine gave by twist at 1.47 of turn.  At
    ##       twenty five, thirty and forty it stood, discomfort 0.33 to 0.34.
  STEPS_STAND = 2  ## Count engine steps each planned moment is stood for before it is judged:
                  ##     enough for engine to find every contact pose has (`replay`).

  #  List ways couple go about turn, tried in order.
  #    Each moment is held near last loosely, then firmly.
  #    Joined pairs are drawn hard to one point, then softly.
  #    Each such way is tried from four starts of rest.
  STYLES* = block:
    var
      styles: array[16, Style]
      k = 0
    for stay in [0.3, 1.0]:
      for gather in [5.0, 2.0]:
        for seed in 0..3:
          styles[k] = Style(
            gather: gather,
            leap: Metres(0.06),
            stay: stay,
            seed: seed,
            margin: toRadians(6'deg),
            room: Metres(0.03),
            clearance: Metres(0.02),
            slack: 300.0,
          )
          inc k
    styles

type Replayed* = tuple[is_holding: bool, at: TurnsSimulation, why: Stop]
  ## Define how far engine stands plan replayed moment by moment, and what gave if anything did.

template first*(t: typedesc[Style]): Style = STYLES[0]
  ## Name style planner tries first: each moment held loosely, pairs drawn hard, first start.

template firmSoftSecond*(t: typedesc[Style]): Style = STYLES[13]
  ## Name style that holds each moment firmly and draws pairs softly, from second start.


proc builtFor*(rig: Rig, band: Band, links: seq[Link], is_away: bool, head: Body, path: Path):
    Couple =
  ## Build couple where plan starts, for its moments to be stood in turn (`standMoment`).
  var base = restStance(Metres(path.plans[0][INDEX_APART]), is_away)
  base[Body.Two].centre.x = path.plans[0][INDEX_SIDEWAYS]
  build(rig, base, band, links, head, is_away)


proc standMoment*(couple: var Couple, path: Path, i: int, is_away: bool) =
  ## Stand every body where plan has it at moment `i`, nothing moving, every joint aimed at plan.
  ##   Let engine find every contact (`STEPS_STAND`).
  var stance = restStance(Metres(path.plans[i][INDEX_APART]), is_away)
  stance[Body.Two].centre.x = path.plans[i][INDEX_SIDEWAYS]
  stance = turned(stance, path.problem.turner, path.winds[i])
  let at = placings(couple.rig, path.plans[i], path.winds[i], is_away, path.problem.turner)
  couple.standAt(stance, at.chests, at.arms)
  couple.steer(path.plans[i], STEER)
  couple.advance(STEPS_STAND)


proc replay*(
  rig: Rig, band: Band, links: seq[Link], is_away: bool, head: Body, path: Path, should_stand: bool
): tuple[replayed: Replayed, couple: Couple] =
  ## Replay plan: engine stood at every moment of plan in turn and judged there.
  ##   Engine is then left to stand at its end where `should_stand`; couple as left.
  ##   Each moment is stood afresh from plan.  So what engine judges is plan itself, and not
  ##       drift of engine's springs.  Sprung after plan instead, D01 and D07 held or not on last
  ##       bit of one sum.  Sprung so, lead's turn of same-name chain to its swan gave at 0.46 to
  ##       1.11 of turn.  That held in every style that reached it.
  var
    couple = builtFor(rig, band, links, is_away, head, path)
    said: Replayed
  for i in 0..<path.plans.len:
    couple.standMoment(path, i, is_away)
    let why = couple.gives
    said = (why == Stop.None, path.winds[i], why)
    if not said.is_holding: break
  if said.is_holding and should_stand:
    couple.advance(SETTLE)
    let why = couple.gives
    said = (why == Stop.None, said.at, why)
  (said, couple)


proc replayed*(
  rig: Rig, band: Band, links: seq[Link], is_away: bool, head: Body, path: Path, should_stand: bool
): Replayed =
  ## Find whether engine stands every moment of plan, and at its end where `should_stand`
  ##     (`replay`).
  if not path.is_reached or path.plans.len == 0: return (false, 0'turnsSimulation, Stop.None)
  let (said, couple) = replay(rig, band, links, is_away, head, path, should_stand)
  couple.free()
  said


func keyOfPlan(
  rig: Rig,
  band: Band,
  links: seq[Link],
  is_away: bool,
  wind: TurnsSimulation,
  style: Style,
  turner: Body,
  straight: Option[Arm],
): string =
  ## Build key of one path: every argument `planPath` reads, style field by field.
  key(rig, links, $band, $is_away, bits(wind), $turner, bits(style.gather), bits(style.leap),
      bits(style.stay), $style.seed, bits(float(style.margin)), bits(style.room),
      bits(style.clearance), bits(style.slack), $straight)


proc planned(
  rig: Rig,
  band: Band,
  links: seq[Link],
  is_away: bool,
  wind: TurnsSimulation,
  style: Style,
  turner: Body,
  straight: Option[Arm],
): Path =
  ## Get path `planPath` plans for these arguments, planned once in run whichever job asks it.
  kept(PLANS, keyOfPlan(rig, band, links, is_away, wind, style, turner, straight),
       planPath(rig, band, links, is_away, wind, style, turner, straight))


proc pathsFor(
  rig: Rig,
  band: Band,
  links: seq[Link],
  is_away: bool,
  wind: TurnsSimulation,
  style: Style,
  turner: Body,
  straight = none(Arm),
): seq[Path] =
  ## Get way this style plans wind.
  ##   Where hold is its own mirror image, get too same style's plan of other way seen in mirror.
  ##   Rig is same either side, and planner's starts are not.
  ##   Mirror's plan draws swan's hoop round mirror's own straight pair: other arm.
  result.add planned(rig, band, links, is_away, wind, style, turner, straight)
  if isMirrorSame(links):
    result.add mirrored(planned(rig, band, links, is_away, -wind, style, turner,
                                mirrored(straight)))


type PlanAsk = tuple[rig: Rig, band: Band, links: seq[Link], is_away: bool, wind: TurnsSimulation,
                     style: Style, turner: Body, straight: Option[Arm]]
  ## Define one path planned card may ask for, by every argument `planPath` reads.


proc plannedIfFree(ask: PlanAsk): bool {.gcsafe, nimcall.} =
  ## Plan and keep path of ask, where no thread has taken it; whether this one planned it.
  ##   Path another thread is planning is passed over, not waited on.  Card's own fold
  ##       waits for it, and this thread plans another meanwhile.
  {.cast(gcsafe).}:
    let key = keyOfPlan(ask.rig, ask.band, ask.links, ask.is_away, ask.wind, ask.style,
                        ask.turner, ask.straight)
    if not PLANS.claimed(key): return false
    var path: Path
    try:
      path = planPath(ask.rig, ask.band, ask.links, ask.is_away, ask.wind, ask.style, ask.turner,
                      ask.straight)
    except CatchableError:
      PLANS.forget(key)
      return false
    PLANS.keep(key, path)
    true


proc planAhead(
  rig: Rig,
  band: Band,
  links: seq[Link],
  is_away: bool,
  winds: seq[TurnsSimulation],
  turner: Body,
  straight = none(Arm),
) =
  ## Plan every path that these winds ask in every style, on every core at once.
  ##   Do so where answers are kept.
  ##   Card then folds them in its own order, as one thread would.
  ##   Each path is pure function of its arguments.  So which thread plans it and when
  ##       changes nothing card reads.
  if not IS_KEEPING: return
  var asks: seq[PlanAsk]
  for wind in winds:
    for style in STYLES:
      asks.add (rig, band, links, is_away, wind, style, turner, straight)
      if isMirrorSame(links):
        asks.add (rig, band, links, is_away, -wind, style, turner, mirrored(straight))
  discard onEveryCore(asks, plannedIfFree)


type PlannedStill* = object
  ## Define still planned way stands, wound which way, from where, and couple standing there.
  is_holding*: bool
  turns*: TurnsSimulation
  apart*: Metres
  couple*: Couple
  discomfort*: float  ## Measure worst joint of pose that stands, nought at ease and one at end.
  tried*: seq[Option[float]]
    ## List discomfort of each plan tried, in order: none where none stood.


proc plannedStill*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  turns: TurnsSimulation,
  is_away: bool,
  head: Body,
  is_either_way = false,
  who = Body.Two,
  should_seek_ease = false,
  over = none(Arm),
  straight = none(Arm),
): PlannedStill =
  ## Find planned way of winding to this facing, `who` turning, that holds and stands there.
  ##   Styles and ways are tried in fixed order.
  ##   Caller frees couple of one that holds.
  ##   Card that draws crossing holds only where pose lays its connection over.  Swan holds only
  ##       where it winds hoop round pair card draws straight (`standsAt`).  Plan draws that hoop
  ##       past whole turn (`plan.Problem.straight`).
  ##   First that holds answers whether any does (`isPlannedHolding`).  Where `should_seek_ease`,
  ##       every plan is tried, and one nearest to ease is kept, as `standing` keeps distance.
  ##     First that held stood C06 with follow's waist at its end, discomfort 1.00.  Other path of
  ##         same style held at 0.19.  Both measured 2026-10-03.
  ##   Plan at ease ends search, since nothing betters it; earlier of two equal plans is
  ##       kept.
  let ways = (if is_either_way: @[turns, -turns] else: @[turns])
  planAhead(rig, band, links, is_away, ways, who, straight)
  for way in ways:
    for style in STYLES:
      for path in pathsFor(rig, band, links, is_away, way, style, who, straight):
        if not path.is_reached:
          result.tried.add none(float)
          continue
        let (said, couple) = replay(rig, band, links, is_away, head, path, should_stand = true)
        if not said.is_holding or (over.isSome and not couple.laysOver(over.get)) or
            (straight.isSome and not couple.isSwanDrawn(straight.get)):
          result.tried.add none(float)
          couple.free()
          continue
        let discomfort = couple.discomfortWorst.most
        result.tried.add some(discomfort)
        if result.is_holding and discomfort >= result.discomfort:
          couple.free()
          continue
        if result.is_holding: result.couple.free()
        result.is_holding = true
        result.turns = way
        result.apart = Metres(couple.poseVector[INDEX_APART])
        result.couple = couple
        result.discomfort = discomfort
        if not should_seek_ease or discomfort <= 0.0: return


proc isPlannedHolding*(
  rig: Rig,
  band: Band,
  links: seq[Link],
  turns: TurnsSimulation,
  is_away: bool,
  head: Body,
  is_either_way = false,
  who = Body.Two,
  over = none(Arm),
  straight = none(Arm),
): bool =
  ## Decide whether some planned way of winding to this facing holds, and stands there.
  ##   Twin's answer answers mirror image (`twinAnswering`).
  let twin = twinAnswering(links, turns, is_away)
  if twin.is_reflected:
    return isPlannedHolding(rig, band, twin.links, twin.turns, is_away, head, is_either_way, who,
                            mirrored(over), mirrored(straight))

  proc asked(): bool =
    ## Ask planned still whether it holds, and free couple it stood; `kept` keeps answer.
    let found = plannedStill(rig, band, links, turns, is_away, head, is_either_way, who,
                             over = over, straight = straight)
    if found.is_holding: found.couple.free()
    found.is_holding

  kept(
    PLANNED_HOLDS,
    key(rig, links, $band, bits(turns), $is_away, $head, $is_either_way, $who, $over, $straight),
    asked()
  )

# Forward: planned reach through swan stands each path as planned way does, which follows.
proc replayedWay(
  rig: Rig,
  band: Band,
  links: seq[Link],
  is_away: bool,
  head: Body,
  path: Path,
  swan: Option[Swan],
): Walk
  ## Read way of planned path as engine stands it, moment by moment (`replay`).
  ##   Keep each moment it holds, to first that gives, which is left out, and cut path there.
  ##   Judge is still's (`rigid.gives`), so every moment kept holds as still would.  Joined
  ##       hands stay over crown from quarter turn away, and from eighth coming back.
  ##   Way through swan is cut likewise where moment of wind nearest it (`atSwan`) is wrong.
  ##     Wrong is standing swan otherwise than its card draws it (`isSwanDrawn`).
  ##     Still of that card holds no such pose (`plannedStill`).


proc isPlannedReaching*(
  rig: Rig;
  band: Band;
  links: seq[Link];
  turns: TurnsSimulation;
  is_away: bool;
  who, head: Body;
  swan = none(Swan)
): bool =
  ## Decide whether some planned way carries couple this far, `who` turning.
  ##   Twin's answer answers mirror image (`twinAnswering`).
  ##   Way to `swan` plans hoop round its straight pair (`plan.Problem.straight`).  It counts
  ##       only where it stands swan as its card draws it (`replayedWay`).
  let twin = twinAnswering(links, turns, is_away)
  if twin.is_reflected:
    return isPlannedReaching(rig, band, twin.links, twin.turns, is_away, who, head, mirrored(swan))

  proc asked(): bool =
    ## Try each style's paths until one carries couple this far, through `swan` where card asks it.
    let straight = (if swan.isSome: some(swan.get.straight) else: none(Arm))
    planAhead(rig, band, links, is_away, @[turns], who, straight)
    for style in STYLES:
      for path in pathsFor(rig, band, links, is_away, turns, style, who, straight):
        if swan.isNone:
          if replayed(rig, band, links, is_away, head, path, should_stand = false).is_holding:
            return true
        elif isAtLeast(turnsHeld(replayedWay(rig, band, links, is_away, head, path, swan)),
            abs(turns)):
          return true
    false

  kept(PLANNED_REACHES, key(rig, links, $band, bits(turns), $is_away, $who, $head, $swan), asked())


func atSwan(path: Path, swan: Option[Swan]): Option[TurnsSimulation] =
  ## Find wind of path's moments nearest swan.
  ##   None where path winds no swan, or stands no moment within stride of it (`plan.STRIDE`).
  ##   Wind, not moment: plan that poses arms again stands several moments at one wind.
  if swan.isNone: return
  let nearest = nearestWithin(path.winds, swan.get.turns, STRIDE)
  if nearest.isSome: result = some(path.winds[nearest.get])


proc replayedWay(
  rig: Rig,
  band: Band,
  links: seq[Link],
  is_away: bool,
  head: Body,
  path: Path,
  swan: Option[Swan],
): Walk =
  ## Read way of planned path as engine stands it, moment by moment (`replay`).
  if path.plans.len == 0: return
  let at_swan = path.atSwan(swan)
  var couple = builtFor(rig, band, links, is_away, head, path)
  result = Walk(apart: Metres(path.plans[0][INDEX_APART]), why: Stop.None, which: none(int))
  result.path = Path(problem: path.problem, direction: path.direction)
  for i in 0..<path.plans.len:
    couple.standMoment(path, i, is_away)
    if couple.gives != Stop.None: break
    # Exact: wind at swan is one of path's own, and plan stands several moments at one wind.
    if at_swan.isSome and float(at_swan.get) == float(path.winds[i]) and
        not couple.isSwanDrawn(swan.get.straight): break
    result.moments.add toMoment(couple, path.winds[i]).moment
    result.path.winds.add path.winds[i]
    result.path.plans.add path.plans[i]
  couple.free()
  result.found_rest = result.moments.len > 0
  result.path.is_reached = path.is_reached and result.path.plans.len == path.plans.len


proc plannedWay*(
  rig: Rig;
  band: Band;
  links: seq[Link];
  who: Body;
  most, step: TurnsSimulation;
  is_away: bool;
  head: Body;
  swan = none(Swan)
): Walk =
  ## Find furthest way any style plans toward `most`, own path or its mirror's (`pathsFor`).
  ##   Read it as engine stands it (`replayedWay`).
  ##   Earlier of two as far is kept.
  ##   Plan keeps joined hands inside band, and every upper arm inside shoulder's edge.  It does
  ##       so by its margins (`plan.bandAt`, `plan.marginsArm`), moment by moment.
  ##   Couple stand where plan has them at each moment: distance is plan's own, and free.
  ##   Way that ends short of `most` stops where its last moment stands, and names nothing that
  ##       gave.  No planned pose stands further on.
  ##   Way through `swan` plans hoop round its straight pair (`plan.Problem.straight`).  It
  ##       holds past swan only where it stands swan as its card draws it (`replayedWay`).
  let
    turns = (if step >= 0'turnsSimulation: abs(most) else: -abs(most))
    straight = (if swan.isSome: some(swan.get.straight) else: none(Arm))
  planAhead(rig, band, links, is_away, @[turns], who, straight)
  block search:
    for style in STYLES:
      for path in pathsFor(rig, band, links, is_away, turns, style, who, straight):
        let got = replayedWay(rig, band, links, is_away, head, path, swan)
        if turnsHeld(got) > turnsHeld(result): result = got
        if isAtLeast(turnsHeld(result), abs(most)): break search
  # TODO: Name what ends planned way short of `most`.  `Stop.None`, with no connection in
  #     `which` and no hand in `whose`, names nothing.  So `design/rig` says in own words that no
  #     plan carries turn further.
  #   Candidate: `Stop` member for plan that ends, which says only that it ends.
  #   Candidate: stop read off plan's terms one solve past its end, which says which term gave.
  #     But that solve broke several terms at once, each by about 1 mm.
  #     Measured on cross-name chain, 2026-10-12.
  #   Evidence needed: Architect's ruling on which (`PROVENANCE.md`, Open questions).
  if not result.found_rest: return
  result.at = turnsHeld(result)
  result.is_stopped = not isAtLeast(result.at, abs(most))


proc wayPlanned*(
  rig: Rig;
  band: Band;
  links: seq[Link];
  who: Body;
  most, step: TurnsSimulation;
  is_away: bool;
  head: Body;
  swan = none(Swan)
): Walk =
  ## Plan one way of sweep, way `step` turns, at band of hold (`plannedWay`).
  ##   Plan it however far walk would carry it.  That is what rig's recording keeps (`seen.shown`).
  ##   Negative step plans way that turns negative: way along step, kept as `swept`'s `positive`.
  ##   Step that turns no way fails at once: nought, negative nought, or float that is no number.
  ##   Infinite step plans as any step of its sign: plan reads only sign of step.
  ##   Each moment is planned as still is (Architect, issue 375, 2026-10-04, D5).  Every stop
  ##       is answered (Architect, pull request 629, 2026-10-12, D1 of its notes).
  ##   Other way is not planned, since nothing reads it.
  ##   Mirror twin answers as `swept` reads it (`twinAnswering`).  Hold that is its own mirror
  ##       plans way that turns positive.  Way that turns negative is it reflected, unless it
  ##       rests face to back.  Hold whose twin answers it is twin's other way, reflected.
  ##   Chain names swan its way that turns positive winds (`swan`).  Way that turns negative
  ##       winds mirror's swan, round other arm (`mirrored`).  Only chain has swan, and chain is
  ##       its own mirror image, so no twin carries it.
  doAssert abs(step) > 0'turnsSimulation,
    "Way is asked of step that turns; got `" & $step & "` for `step`."
  doAssert swan.isNone or isMirrorSame(links), "Swan is asked of chain alone; got `" & $swan & "`."
  if isMirrorSame(links) and not is_away:
    let ahead = plannedWay(rig, band, links, who, most, abs(step), is_away, head, swan)
    if step >= 0'turnsSimulation: return ahead
    let twin = twinAnswering(links, -1'turnsSimulation, is_away)
    return reflected(ahead, twin.order, rests(rig, ahead.apart, is_away), partners(rig))
  let twin = twinAnswering(links, 1'turnsSimulation, is_away)
  if twin.is_reflected:
    let other = plannedWay(rig, band, twin.links, who, most, -step, is_away, head)
    return reflected(other, twin.order, rests(rig, other.apart, is_away), partners(rig))
  plannedWay(rig, band, links, who, most, step, is_away, head,
             (if step >= 0'turnsSimulation: swan else: mirrored(swan)))

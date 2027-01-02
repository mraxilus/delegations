## Say where each part of couple is, off all that sources say of it at once.
##
##   |---------|--------------------------------------------|--------------------------------------|
##   | Source  | What it says                               | How it is taken                      |
##   |---------|--------------------------------------------|--------------------------------------|
##   | guess   | place of each part, as model gave it       | place, by its trust                  |
##   | sight   | line from camera, on which part was read   | near line if right, nothing if wrong |
##   | way     | which way limb runs, as sensor on it has   | tip, off base, by length of limb     |
##   | pull    | how far way of part bends, as sensor felt  | bend, in place of what guess has     |
##   | bone    | how far two parts of one body are apart    | length, all time                     |
##   | touch   | chance that two hands are joined           | palm apart, as far as chance goes    |
##   | solid   | how thick limb or trunk is about its line  | out of those that it may not meet    |
##   | balance | share of weight that each part carries     | weight over feet, as it moves        |
##   |---------|--------------------------------------------|--------------------------------------|
##
##   Each source that is there adds its terms, and one that is not adds nothing.
##     So one camera, or two and eight sensors, go through same code.
##   Learned model gives guess, and this step holds it to what was seen.
##     Model alone moves hands that were read well: from 30 mm off to between 51 and 106 mm.
##       Measured 2026-12-27 on two films, by model outside this tree.
##   Reading of camera is right or wrong, and its chance says which it likely is.
##     Right one lies near sight. Wrong one is hand of other dancer, or hand behind body.
##     So place far off sight feels no pull, and one near it feels all of it.
##     Rejected: sights that start blurred and sharpen, which found nothing more in 540 windows.
##   Correction goes smoothly over time, and place itself need not: hand may jolt, as guess has it.
##     Part that wears sensor jolts as that sensor felt it instead, and guess has no say in that.
##   Window holds some moments, evenly apart, and takes its storage once, as it is opened.
##     So live dance settles its last two seconds again and again, and nothing is allocated.
##     Windows of one dance keep one beat, and curve of stream runs between beats.
##       Else neighbours read other frames, and hands shake from one picture to next.
##     Curve knows no body, so last window takes it as guess over all pictures, and clears them.
##   Solids that stand in each other push apart, and arms of joined hands are left to caller.
##     Cost: body is no row of round limbs, so measured dancers stand in each other at times too.
##   Dancer stands in balance, also while they move and spin, and no source needs to say so.
##     Each moment asks it alone: weight stands over line between feet (`aside`).
##     One camera sees least how far off dancer is, and that is what balance says.
##     Cost: it knows no hand that holds dancer, nor foot that is in air, and pulls both over feet.
##     Cost: dancer who speeds up leans into it, and is drawn little too upright.
##   Each round takes line for each bend, solves it, and goes there only if cost falls.
##     So answer never fits worse than guess did.
##     Cost: it finds nearest rest from guess on, and forearm that guess has backward may stay so.
##       Sensor on that forearm is what turns it round.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ./streams
import ../simulation/vector

export streams


type  #  Define what sources say, and window that holds it.
  Bone*[P: enum] = object  ## Define two parts that stay so far from each other.
    base*, tip*: P
    length*: float  ## Hold it in metres.

  Solid*[P: enum] = object  ## Define body about line between two parts.
    base*, tip*: P
    thick*: float  ## Hold how far its skin stands off that line, in metres.

  Footing*[P: enum] = object  ## Define dancer who stands on two feet, on floor that z rises from.
    feet*: array[2, P]  ## Name part of each foot that stands under its middle.
    shares*: array[P, float]  ## Hold share of weight that each part carries; all of them make one.

  Sight* = object  ## Define line on which camera read part; default one saw nothing.
    at*: Vector  ## Hold place of camera.
    way*: Vector  ## Hold way from camera, one long.
    chance*: float  ## Hold chance that reading is right, from nought to one.

  Work[P: enum] = seq[array[P, Vector]]  ## Define one vector for each part at each moment.

  Press = object  ## Define where two solids stand nearest, and way from second to first there.
    way: Vector  ## Hold it one long, or nought where they stand clear of each other.
    along_a, along_b: float  ## Hold place on each solid, as share from its base.

  Said[P: enum] = object  ## Define all that was said, and what each term weighs in this round.
    moments: int
    bones: seq[Bone[P]]
    runs: seq[Vector]  ## Hold way that each bone runs, bone by bone, moment by moment.
    straps: seq[int]  ## Hold bone that each sensor is strapped to.
    ways: seq[Option[Vector]]  ## Hold them sensor by sensor, moment by moment.
    felts: seq[array[P, Option[Vector]]]  ## Hold bend that sensor on part felt at each moment.
    pairs: seq[array[2, P]]  ## Hold parts that may be joined.
    chances, weights_touch: seq[float]  ## Hold them pair by pair, moment by moment.
    solids: seq[Solid[P]]
    aparts: seq[array[2, int]]  ## Hold solids that may not meet, two and two.
    leads: seq[Vector]  ## Hold way from second hand to first, pair by pair, moment by moment.
    presses: seq[Press]  ## Hold them pair by pair of solids, moment by moment.
    footings: seq[Footing[P]]
    alongs: seq[float]
      ## Hold place between feet that is nearest weight, as share from first foot.
      ##   Footing by footing, moment by moment.
    guesses: seq[Row[P, 3]]
    sights: seq[array[P, Sight]]  ## Hold them camera by camera, moment by moment.
    weights_sight: seq[array[P, float]]

  Band = object  ## Define what part at moment weighs, and how it hangs on two moments before.
    whole: float  ## Hold it alone; then what is left of it, once both moments before are taken off.
    near, far: float  ## Hold pull on moment before, and on one before that; then share of each.

  Window*[P: enum] = object  ## Define some moments of couple, all that was said, and answer.
    said: Said[P]
    places: Work[P]  ## Hold answer.
    tried, steps, pull, eased, lead, led: Work[P]  ## Hold what one round works on.
    bands: seq[array[P, Band]]  ## Hold what each part weighs in this round, moment by moment.


const  #  Set how far off each source may be, in metres where nothing else is said.
  UP: Vector = (0.0, 0.0, 1.0)  ## Push parts at one place this way, where no other is given.
  SPREAD_SIGHT = 0.05  ## Set it for sight that is right, as reader names joint.
  SPREAD_ASTRAY = 0.45  ## Set it for sight that is wrong.
  WEIGHT_SIGHT = 0.5  ## Count each sight for half, since reader errs alike for some moments on end.
  CHANCE_MOST = 0.98  ## Bound chance of sight, since nothing that was read is certain.
  SPREAD_WAY = 0.1  ## Set it for way of sensor, in lengths of limb.
  SPREAD_BONE = 0.02  ## Set it for length, as marks on skin slide.
  REACH_TOUCH = 0.12  ## Set how far apart middles of two joined hands stand.
    ##   Middle half of holds stands 79 to 138 mm apart on two couples of Harmony4D.
    ##     Measured 2026-12-27.
  SPREAD_TOUCH = 0.045  ## Set it for that distance.
  WEIGHT_TOUCH = 3.0  ## Count each touch for three, since joined hands do not part.
  OPEN_TOUCH = 0.5  ## Weigh hands that are open so much against joined ones at one place.
  OPEN_LEAST = 1e-4  ## Leave so much doubt to touch that is certain.
  FAINT = 1e-300  ## Leave so much to sight that fits nowhere, so that its cost stays number.
  SAME_LONG = 1e-3  ## Take way as one long within this.
  SPREAD_BEND = 0.04  ## Set how far correction may bend from moment to moment.
  SPREAD_FELT = 0.01
    ## Set how far bend that sensor felt may be off, over steps of tenth of second.
    ##   Hand came out nearest at 4 to 10 mm, off sensor that points 5 degrees off about upright.
    ##     At 2 mm it came out worse than without, where sensor points twice as badly.
  SPREAD_PRESS = 0.01  ## Set how far solid may stand in other one, past what flesh gives.
  GIVE = 0.02  ## Let flesh of two solids give so much before it counts.
  SPREAD_BALANCE = 0.05
    ## Set how far weight stands off line between feet, each way over floor.
    ##   Couples of Harmony4D stood 5.9 cm off it half of time, and under 12.5 in 95 of 100 moments.
    ##     Measured 2027-01-02 on 13 dances.
  WEIGHT_BALANCE = 0.3
    ## Count balance of each moment for so much, since dancer leans alike for some moments on end.
    ##   Counted whole, weight stood 2 cm off feet half of time, where measured dancers have 5.
    ##   With this it stands 5.3 cm off it, on 27 views of those 13 dances.
  SHARES_GIVE = 1e-6  ## Let shares of weight miss one by this much.
  TRUST_LEAST = 1e-6
    ## Ask guess for this much trust at least: kilometre off.
    ##   Part that nothing holds in place leaves solver nought to divide by.

const  #  Bound work of settling.
  ROUNDS_MAX = 25  ## Bound rounds, each of which takes line for each bend.
  TURNS_MAX = 60  ## Bound steps that solve one round.
  GAIN_LEAST = 1e-3  ## Stop where round takes off less than this share of cost.
  SHARE_LEAST = 1e-3  ## Stop where no fall is found this near to where round began.
  LEFT_LEAST = 1e-2  ## Stop solving where so small share is left, of pull times eased pull.



#[ Window ]#

func initWindow*[P: enum](
  moments: int; bones: openArray[Bone[P]]; cameras = 1; straps: openArray[int] = [];
  pairs: openArray[array[2, P]] = []; solids: openArray[Solid[P]] = [];
  aparts: openArray[array[2, int]] = []; footings: openArray[Footing[P]] = []
): Window[P] =
  ## Open window for so many moments, cameras, sensors on bones, and pairs that may be joined.
  ##   Solids that `aparts` names two and two stay out of each other.
  ##   Dancers of `footings` stand in balance.
  for bone in bones:
    doAssert bone.length > 0.0 and bone.length < Inf,
      &"Bone must be of some length; got `{bone.length}`."
  for strap in straps:
    doAssert strap in 0..<bones.len, &"Sensor must be on bone; got `{strap}` of `{bones.len}`."
  for apart in aparts:
    for solid in apart:
      doAssert solid in 0..<solids.len, &"Solid must be told; got `{solid}` of `{solids.len}`."
  for footing in footings:
    for share in footing.shares: doAssert share >= 0.0, &"Part carries weight; got `{share}`."
    let whole = sum(footing.shares)  # Message finds locals alone, wherever caller stands.
    doAssert abs(whole - 1.0) <= SHARES_GIVE, &"Shares of weight must make one; got `{whole}`."
  let work = newSeq[array[P, Vector]](moments)
  Window[P](
    bands: newSeq[array[P, Band]](moments),
    eased: work,
    lead: work,
    led: work,
    places: work,
    pull: work,
    said: Said[P](
      alongs: newSeq[float](moments * footings.len),
      aparts: @aparts,
      bones: @bones,
      chances: newSeq[float](moments * pairs.len),
      guesses: newSeq[Row[P, 3]](moments),
      leads: newSeq[Vector](moments * pairs.len),
      moments: moments,
      pairs: @pairs,
      presses: newSeq[Press](moments * aparts.len),
      runs: newSeq[Vector](moments * bones.len),
      sights: newSeq[array[P, Sight]](moments * cameras),
      solids: @solids,
      felts: newSeq[array[P, Option[Vector]]](moments),
      footings: @footings,
      straps: @straps,
      ways: newSeq[Option[Vector]](moments * straps.len),
      weights_sight: newSeq[array[P, float]](moments * cameras),
      weights_touch: newSeq[float](moments * pairs.len),
    ),
    steps: work,
    tried: work,
  )


func len*(window: Window): int = window.said.moments
  ## Count moments of window.


func slot(said: Said; source, sources, moment: int): int =
  ## Find where source keeps what it said of moment.
  doAssert source in 0..<sources, &"Source must be held; got `{source}` of `{sources}`."
  doAssert moment in 0..<said.moments, &"Moment must be held; got `{moment}` of `{said.moments}`."
  source * said.moments + moment


func isChance(value: float): bool = value >= 0.0 and value <= 1.0
  ## Say whether number is chance.


func isWay(way: Vector): bool = abs(norm(way) - 1.0) <= SAME_LONG
  ## Say whether vector is one long.


func guess*[P](window: var Window[P]; moment: int; row: Row[P, 3]) =
  ## Say where model has each part at moment; part that it leaves out is not settled either.
  const least = TRUST_LEAST  # Message finds locals alone, wherever caller stands.
  for reading in row:
    if reading.isNone: continue
    doAssert reading.get.isRight, &"Guess must be numbers; got `{reading.get}`."
    doAssert float(reading.get.trust) >= least,
      &"Guess must be trusted by `{least}` at least; got `{reading.get.trust}`."
  window.said.guesses[window.said.slot(0, 1, moment)] = row


func see*[P](window: var Window[P]; camera, moment: int; sights: array[P, Sight]) =
  ## Say what camera saw of each part at moment.
  for sight in sights:
    doAssert sight.chance.isChance, &"Chance must lie from nought to one; got `{sight.chance}`."
    if sight.chance > 0.0: doAssert sight.way.isWay, &"Way must be one long; got `{sight.way}`."
  let cameras = window.said.sights.len div window.said.moments
  window.said.sights[window.said.slot(camera, cameras, moment)] = sights


func point*[P](window: var Window[P]; sensor, moment: int; way: Option[Vector]) =
  ## Say which way limb of sensor runs from base to tip, one long; none where sensor fell silent.
  if way.isSome: doAssert way.get.isWay, &"Way must be one long; got `{way.get}`."
  window.said.ways[window.said.slot(sensor, window.said.straps.len, moment)] = way


func feel*[P](window: var Window[P]; part: P; moment: int; bend: Option[Vector]) =
  ## Say how far way of part bends about moment, as sensor on it felt; none where it fell silent.
  ##   That is place moment before and place moment after, less twice place then, in room of
  ##       session. Bend in room of sensor is turned by its heading first (`attitudes.headed`).
  ##   Bend at first moment or last one, or beside moment that guess leaves out, counts for nothing.
  ##   Moments of window are tenth of second apart, or `SPREAD_FELT` does not hold.
  if bend.isSome: doAssert norm(bend.get) < Inf, &"Bend must be numbers; got `{bend.get}`."
  window.said.felts[window.said.slot(0, 1, moment)][part] = bend


func join*[P](window: var Window[P]; pair, moment: int; chance: float) =
  ## Say how likely two parts of pair are joined at moment.
  doAssert chance.isChance, &"Chance must lie from nought to one; got `{chance}`."
  window.said.chances[window.said.slot(pair, window.said.pairs.len, moment)] = chance



#[ Walks ]#

func toVector(value: array[3, float32]): Vector =
  ## Take three numbers of stream as place.
  (float(value[0]), float(value[1]), float(value[2]))


func isHeld[P](said: Said[P]; moment: int; parts: set[P]): bool =
  ## Say whether model gave each of parts at moment, so that they are settled.
  for part in parts:
    if said.guesses[moment][part].isNone: return false
  true


iterator guessed[P](said: Said[P]): tuple[moment: int, part: P, at: Vector, trust: float] =
  ## Walk places that model gave.
  for moment in 0..<said.moments:
    for part in P:
      if said.guesses[moment][part].isNone: continue
      let guess = said.guesses[moment][part].get
      yield (moment, part, guess.value.toVector, float(guess.trust))


iterator bent[P](said: Said[P]): tuple[moment: int, part: P, bend: Vector, weight: float] =
  ## Walk parts that model gave at three moments on end, with bend that way has at middle one.
  ##   Sensor that felt it says so, and guess where none did.
  for moment in 1..<said.moments-1:
    for part in P:
      if not (said.isHeld(moment - 1, {part}) and said.isHeld(moment, {part}) and
          said.isHeld(moment + 1, {part})): continue
      template at(i: int): Vector = said.guesses[i][part].get.value.toVector
        ## Get place that model gave.
      let felt = said.felts[moment][part]
      if felt.isSome: yield (moment, part, felt.get, 1.0 / SPREAD_FELT^2)
      else:
        let bend = at(moment - 1) + at(moment + 1) - at(moment) * 2.0
        yield (moment, part, bend, 1.0 / SPREAD_BEND^2)


iterator boned[P](said: Said[P]): tuple[i, moment: int, bone: Bone[P]] =
  ## Walk bones whose both ends are settled.
  for i in 0..<said.runs.len:
    let (moment, bone) = (i mod said.moments, said.bones[i div said.moments])
    if said.isHeld(moment, {bone.base, bone.tip}): yield (i, moment, bone)


iterator seen[P](said: Said[P]): tuple[i, moment: int, part: P, sight: Sight] =
  ## Walk sights of parts that are settled.
  for i in 0..<said.sights.len:
    let moment = i mod said.moments
    for part in P:
      if said.sights[i][part].chance > 0.0 and said.isHeld(moment, {part}):
        yield (i, moment, part, said.sights[i][part])


iterator pointed[P](said: Said[P]): tuple[moment: int, bone: Bone[P], way: Vector] =
  ## Walk ways that sensors gave of bones that are settled.
  for i in 0..<said.ways.len:
    let (moment, bone) = (i mod said.moments, said.bones[said.straps[i div said.moments]])
    if said.ways[i].isSome and said.isHeld(moment, {bone.base, bone.tip}):
      yield (moment, bone, said.ways[i].get)


iterator joined[P](said: Said[P]): tuple[i, moment: int, a, b: P, chance: float] =
  ## Walk pairs that may be joined and are settled.
  for i in 0..<said.chances.len:
    let (moment, pair) = (i mod said.moments, said.pairs[i div said.moments])
    if said.chances[i] > 0.0 and said.isHeld(moment, {pair[0], pair[1]}):
      yield (i, moment, pair[0], pair[1], said.chances[i])


iterator faced[P](said: Said[P]): tuple[i, moment: int, a, b: Solid[P]] =
  ## Walk solids that may not meet and are settled.
  for i in 0..<said.presses.len:
    let
      (moment, apart) = (i mod said.moments, said.aparts[i div said.moments])
      (a, b) = (said.solids[apart[0]], said.solids[apart[1]])
    if said.isHeld(moment, {a.base, a.tip, b.base, b.tip}): yield (i, moment, a, b)


iterator stood[P](said: Said[P]): tuple[i, moment: int, footing: Footing[P]] =
  ## Walk dancers at each moment where both feet, and all that carries weight, are settled.
  for i in 0..<said.alongs.len:
    let (moment, footing) = (i mod said.moments, said.footings[i div said.moments])
    var parts = {footing.feet[0], footing.feet[1]}
    for part in P:
      if footing.shares[part] != 0.0: parts.incl part
    if said.isHeld(moment, parts): yield (i, moment, footing)



#[ Terms ]#

func across(sight: Sight, off: Vector): Vector = off - sight.way * dot(off, sight.way)
  ## Take from way off camera what runs along sight.


func on[P](row: array[P, Vector]; solid: Solid[P]; along: float): Vector =
  ## Find place on line of solid, by share from its base.
  row[solid.base] * (1.0 - along) + row[solid.tip] * along


func bend[P](work: Work[P]; moment: int; part: P): Vector =
  ## Measure how far way through three moments bends at middle one.
  work[moment-1][part] + work[moment+1][part] - work[moment][part] * 2.0


func likely(square, spread: float): float = exp(-square / (2.0 * spread * spread))
  ## Weigh square of miss against spread: one where there is no miss.


func rightness(sight: Sight, off: Vector): tuple[right, wrong: float] =
  ## Weigh that sight is right, and that it is wrong, by way from camera to part.
  ##   Part behind camera fits neither, however near it lies to line that is drawn on backward.
  if dot(off, sight.way) <= 0.0: return
  let
    chance = min(sight.chance, CHANCE_MOST)
    aside = sight.across(off)
    square = dot(aside, aside)
  (chance * likely(square, SPREAD_SIGHT) / SPREAD_SIGHT^2,
   (1.0 - chance) * likely(square, SPREAD_ASTRAY) / SPREAD_ASTRAY^2)


func closeness(chance, gap: float): tuple[joined, open: float] =
  ## Weigh that two hands are joined, and that they are not, by how far apart they stand.
  (chance * likely((gap - REACH_TOUCH)^2, SPREAD_TOUCH),
   (1.0 - chance) * OPEN_TOUCH + OPEN_LEAST)


func depth(a, b: Solid, gap: float): float = a.thick + b.thick - GIVE - gap
  ## Measure how far two solids stand in each other, past what flesh gives.


func level(way: Vector): Vector = (way.x, way.y, 0.0)
  ## Take from way what goes up, since balance is asked over floor.


func weight[P](row: array[P, Vector], footing: Footing[P]): Vector =
  ## Find middle of weight of dancer.
  for part in P:
    if footing.shares[part] != 0.0: result = result + row[part] * footing.shares[part]


func aside[P](row: array[P, Vector]; footing: Footing[P]; along: float): Vector =
  ## Find way from place between feet to weight, over floor.
  level(
    row.weight(footing) - row[footing.feet[0]] * (1.0 - along) - row[footing.feet[1]] * along)


func along[P](row: array[P, Vector], footing: Footing[P]): float =
  ## Find place between feet that is nearest weight, as share from first foot.
  let
    line = level(row[footing.feet[1]] - row[footing.feet[0]])
    long = dot(line, line)
  if long > 0.0: clamp(dot(row.aside(footing, 0.0), line) / long, 0.0, 1.0) else: 0.0


func cost[P](said: Said[P], places: Work[P]): float =
  ## Count how badly places fit all that was said.
  for moment, part, at, trust in said.guessed:
    let off = places[moment][part] - at
    result += 0.5 * trust * dot(off, off)
  for moment, part, bend, weight in said.bent:
    let off = places.bend(moment, part) - bend
    result += 0.5 * weight * dot(off, off)
  for i, moment, bone in said.boned:
    let long = distance(places[moment][bone.base], places[moment][bone.tip])
    result += 0.5 * ((long - bone.length) / SPREAD_BONE)^2
  for i, moment, part, sight in said.seen:
    let (right, wrong) = sight.rightness(places[moment][part] - sight.at)
    result -= WEIGHT_SIGHT * ln(right + wrong + FAINT)
  for moment, bone, way in said.pointed:
    let off = places[moment][bone.tip] - places[moment][bone.base] - way * bone.length
    result += 0.5 * dot(off, off) / (SPREAD_WAY * bone.length)^2
  for i, moment, a, b, chance in said.joined:
    let (joined, open) = closeness(chance, distance(places[moment][a], places[moment][b]))
    result -= WEIGHT_TOUCH * ln(joined + open)
  for i, moment, a, b in said.faced:
    let near = closest(
      places[moment][a.base], places[moment][a.tip], places[moment][b.base], places[moment][b.tip])
    result += 0.5 * (max(0.0, depth(a, b, near.gap)) / SPREAD_PRESS)^2
  for i, moment, footing in said.stood:
    let off = places[moment].aside(footing, places[moment].along(footing))
    result += 0.5 * WEIGHT_BALANCE * dot(off, off) / SPREAD_BALANCE^2


func weigh[P](said: var Said[P], places: Work[P]) =
  ## Weigh each term that bends by line that touches it where places stand.
  for i, moment, bone in said.boned:
    said.runs[i] = (places[moment][bone.tip] - places[moment][bone.base]).unit.get((0.0, 0.0, 0.0))
  for i, moment, part, sight in said.seen:
    let (right, wrong) = sight.rightness(places[moment][part] - sight.at)
    said.weights_sight[i][part] = WEIGHT_SIGHT *
      (right / SPREAD_SIGHT^2 + wrong / SPREAD_ASTRAY^2) / (right + wrong + FAINT)
  for i, moment, a, b, chance in said.joined:
    let
      off = places[moment][a] - places[moment][b]
      (joined, open) = closeness(chance, norm(off))
    said.leads[i] = off.unit.get(UP)  # Hands at one place part one above other.
    said.weights_touch[i] = WEIGHT_TOUCH * joined / (joined + open) / SPREAD_TOUCH^2
  for i, moment, a, b in said.faced:
    let near = closest(
      places[moment][a.base], places[moment][a.tip], places[moment][b.base], places[moment][b.tip])
    said.presses[i] = Press(along_a: near.t, along_b: near.u)
    if depth(a, b, near.gap) <= 0.0: continue

    # Push along way between lines, or square to both where they cross.
    let across = cross(
      places[moment][a.tip] - places[moment][a.base],
      places[moment][b.tip] - places[moment][b.base])
    said.presses[i].way = unit(
      places[moment].on(a, near.t) - places[moment].on(b, near.u)).get(across.unit.get(UP))
  for i, moment, footing in said.stood: said.alongs[i] = places[moment].along(footing)


func gather[P](said: Said[P]; work: Work[P]; sum: var Work[P]; as_pull: static bool) =
  ## Add up what each part feels, off weights of this round.
  ##   With `as_pull`, work holds places, and sum is slope of cost there.
  ##   Else work holds steps, and sum is how that slope changes along them.
  ##   Hot path: runs once for each turn of `solve`.
  ##     Linear: each term of each source once.
  template pulled(off, target: Vector): Vector =
    ## Take target off where places are asked, for step has none.
    when as_pull: off - target else: off

  for row in sum.mitems: row = default(array[P, Vector])
  for moment, part, at, trust in said.guessed:
    sum[moment][part] = sum[moment][part] + pulled(work[moment][part], at) * trust
  for moment, part, bend, weight in said.bent:
    let force = pulled(work.bend(moment, part), bend) * weight
    sum[moment-1][part] = sum[moment-1][part] + force
    sum[moment][part] = sum[moment][part] - force * 2.0
    sum[moment+1][part] = sum[moment+1][part] + force
  for i, moment, part, sight in said.seen:
    let off = sight.across(pulled(work[moment][part], sight.at))
    sum[moment][part] = sum[moment][part] + off * said.weights_sight[i][part]

  # Add terms that hold between two parts.
  template draw(moment: int; a, z: P; force: Vector) =
    ## Pull one part one way, and other part other way.
    sum[moment][z] = sum[moment][z] + force
    sum[moment][a] = sum[moment][a] - force

  for i, moment, bone in said.boned:
    let
      run = said.runs[i]
      off = work[moment][bone.tip] - work[moment][bone.base]
    draw(moment, bone.base, bone.tip,
      run * (dot(run, pulled(off, run * bone.length)) / SPREAD_BONE^2))
  for moment, bone, way in said.pointed:
    let off = work[moment][bone.tip] - work[moment][bone.base]
    draw(moment, bone.base, bone.tip,
      pulled(off, way * bone.length) * (1.0 / (SPREAD_WAY * bone.length)^2))
  for i, moment, a, b, chance in said.joined:
    let
      lead = said.leads[i]
      off = work[moment][a] - work[moment][b]
    draw(moment, b, a,
      lead * (dot(lead, pulled(off, lead * REACH_TOUCH)) * said.weights_touch[i]))
  for i, moment, a, b in said.faced:
    let press = said.presses[i]
    if press.way == (0.0, 0.0, 0.0): continue  # Exact: solids that stand clear got nought.
    let
      off = work[moment].on(a, press.along_a) - work[moment].on(b, press.along_b)
      least = a.thick + b.thick - GIVE
      force = press.way *
        (dot(press.way, pulled(off, press.way * least)) / SPREAD_PRESS^2)
    for (part, share) in [
      (a.base, 1.0 - press.along_a), (a.tip, press.along_a),
      (b.base, press.along_b - 1.0), (b.tip, -press.along_b)]:
      sum[moment][part] = sum[moment][part] + force * share
  for i, moment, footing in said.stood:
    let
      along = said.alongs[i]
      force = work[moment].aside(footing, along) * (WEIGHT_BALANCE / SPREAD_BALANCE^2)
    for part in P:
      if footing.shares[part] != 0.0:
        sum[moment][part] = sum[moment][part] + force * footing.shares[part]
    for (foot, share) in [(footing.feet[0], 1.0 - along), (footing.feet[1], along)]:
      sum[moment][foot] = sum[moment][foot] - force * share



#[ Settling ]#

func dot[P](a, b: Work[P]): float =
  ## Multiply two vectors of all parts at all moments.
  for moment in 0..<a.len:
    for part in P: result += dot(a[moment][part], b[moment][part])


func brace[P](window: var Window[P]) =
  ## Weigh each part alone, along all moments, and take it apart so that `ease` can divide by it.
  ##   What holds between two parts counts for each of them as if other one stood fast.
  ##   Balance is left out, since it weighs little: solver only takes some turn more for that.
  for row in window.bands.mitems: row = default(array[P, Band])
  template whole(moment: int, part: P): var float = window.bands[moment][part].whole
    ## Get weight of part at moment.
  for moment, part, at, trust in window.said.guessed: whole(moment, part) += trust
  for moment, part, bend, weight in window.said.bent:
    whole(moment - 1, part) += weight
    whole(moment, part) += 4.0 * weight
    whole(moment + 1, part) += weight
    window.bands[moment][part].near -= 2.0 * weight
    window.bands[moment+1][part].near -= 2.0 * weight
    window.bands[moment+1][part].far += weight
  for i, moment, part, sight in window.said.seen:
    whole(moment, part) += window.said.weights_sight[i][part] * 2.0 / 3.0
  for i, moment, bone in window.said.boned:
    for part in [bone.base, bone.tip]: whole(moment, part) += 1.0 / (3.0 * SPREAD_BONE^2)
  for moment, bone, way in window.said.pointed:
    for part in [bone.base, bone.tip]: whole(moment, part) += 1.0 / (SPREAD_WAY * bone.length)^2
  for i, moment, a, b, chance in window.said.joined:
    for part in [a, b]: whole(moment, part) += window.said.weights_touch[i] / 3.0
  for i, moment, a, b in window.said.faced:
    let press = window.said.presses[i]
    if press.way == (0.0, 0.0, 0.0): continue  # Exact: solids that stand clear got nought.
    for (part, share) in [(a.base, 1.0 - press.along_a), (a.tip, press.along_a),
        (b.base, 1.0 - press.along_b), (b.tip, press.along_b)]:
      whole(moment, part) += share^2 / (3.0 * SPREAD_PRESS^2)

  # Take apart: each moment loses what two before it already say.
  for moment in 0..<window.len:
    for part in P:
      template band(back: int): var Band = window.bands[moment-back][part]
        ## Get band so many moments back.
      if band(0).whole == 0.0: band(0).whole = 1.0  # Exact: nothing speaks of part.
      if moment >= 2:
        band(0).far = band(0).far / band(2).whole
        band(0).near -= band(0).far * band(2).whole * band(1).near
        band(0).whole -= band(0).far^2 * band(2).whole
      if moment >= 1:
        band(0).near = band(0).near / band(1).whole
        band(0).whole -= band(0).near^2 * band(1).whole


func ease[P](window: var Window[P]) =
  ## Divide pull by what each part weighs along all moments, so that stiff parts lead no other.
  ##   Hot path: runs once for each turn of `solve`.
  ##     Linear in parts times moments. Allocates nothing, as its code reads.
  for moment in 0..<window.len:
    for part in P:
      var v = window.pull[moment][part]
      if moment >= 1: v = v - window.eased[moment-1][part] * window.bands[moment][part].near
      if moment >= 2: v = v - window.eased[moment-2][part] * window.bands[moment][part].far
      window.eased[moment][part] = v
  for moment in countdown(window.len - 1, 0):
    for part in P:
      var v = window.eased[moment][part] * (1.0 / window.bands[moment][part].whole)
      if moment + 1 < window.len:
        v = v - window.eased[moment+1][part] * window.bands[moment+1][part].near
      if moment + 2 < window.len:
        v = v - window.eased[moment+2][part] * window.bands[moment+2][part].far
      window.eased[moment][part] = v


func solve[P](window: var Window[P]): int {.discardable.} =
  ## Find steps that take slope away where each term is straight line (conjugate gradients).
  ##   Result counts turns that it took, for law that holds them few.
  ##   Pull holds slope, and comes back as what is left of it.
  ##   Slope is eased first by what each part weighs along all moments (`brace`).
  ##     Else stiff part leads all others, as hand whose sensor feels each jolt does.
  ##       Window with four such hands then took 60 ms, and takes 22. Measured 2026-12-28.
  window.brace
  window.ease
  for moment in 0..<window.len:
    for part in P:
      window.steps[moment][part] = (0.0, 0.0, 0.0)
      window.lead[moment][part] = -window.eased[moment][part]
  var left = dot(window.pull, window.eased)
  let least = left * LEFT_LEAST
  for _ in 0..<TURNS_MAX:
    if left <= least: return
    inc result
    window.said.gather(window.lead, window.led, as_pull = false)
    let long = left / dot(window.lead, window.led)
    for moment in 0..<window.len:
      for part in P:
        window.steps[moment][part] = window.steps[moment][part] + window.lead[moment][part] * long
        window.pull[moment][part] = window.pull[moment][part] + window.led[moment][part] * long
    window.ease
    let
      now = dot(window.pull, window.eased)
      share = now / left
    left = now
    for moment in 0..<window.len:
      for part in P:
        window.lead[moment][part] = window.lead[moment][part] * share - window.eased[moment][part]


func settle*[P](window: var Window[P]) =
  ## Move each part to where all that was said agrees best, from guess on.
  ##   Hot path: runs once for each moment of live dance, over window of last ones.
  ##     Allocates nothing, as its code reads; no law counts that.
  ##     Linear in terms of all sources, for each turn of each round.
  ##     Took 19 ms for 21 moments of 32 parts, two cameras, 128 pairs of solids and two dancers.
  ##       Measured 2026-12-28 over 1,080 windows on processor of delegate, release build.
  for moment in 0..<window.len: window.places[moment] = default(array[P, Vector])
  for moment, part, at, trust in window.said.guessed: window.places[moment][part] = at
  var cost = window.said.cost(window.places)
  for _ in 0..<ROUNDS_MAX:
    window.said.weigh(window.places)
    window.said.gather(window.places, window.pull, as_pull = true)
    window.solve

    # Go as far along steps as cost falls, and stop where it falls nowhere.
    var
      share = 1.0
      tried = Inf
    while share >= SHARE_LEAST:
      for moment in 0..<window.len:
        for part in P:
          window.tried[moment][part] = window.places[moment][part] +
            window.steps[moment][part] * share
      tried = window.said.cost(window.tried)
      if tried < cost: break
      share *= 0.5
    if not (tried < cost): return
    swap(window.places, window.tried)
    let gain = cost - tried
    cost = tried
    if gain < GAIN_LEAST * abs(cost): return


func `[]`*[P](window: Window[P], moment: int): Row[P, 3] =
  ## Read where each part is at moment, once window is settled.
  ##   Before window is settled, nothing is read: each part then stands at nought.
  ##   Trust adds what guess and sights say of part itself.
  ##     Cost: what its bones, sensor and other moments add is left out, so part is worth more.
  for part in P:
    if window.said.guesses[moment][part].isNone: continue
    var trust = float(window.said.guesses[moment][part].get.trust)
    for camera in 0 ..< window.said.sights.len div window.len:
      if window.said.sights[camera*window.len+moment][part].chance > 0.0:
        # Sight tells two ways of three.
        trust += window.said.weights_sight[camera*window.len+moment][part] * 2.0 / 3.0
    let at = window.places[moment][part]
    result[part] = some(Reading[3](
      trust: Trust(trust), value: [float32(at.x), float32(at.y), float32(at.z)]))

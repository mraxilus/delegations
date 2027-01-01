## Find where phone stood at each moment, and where marks of room stand, off film and motion chip.
##
##   |-----------|-----------------------------------------------------------------------|
##   | Code      | Meaning                                                               |
##   |-----------|-----------------------------------------------------------------------|
##   | Moment    | phone at one picture: its place, its speed, and how it stands         |
##   | Room      | moments, marks, floor, and what chip and lens add of their own        |
##   | Look      | where one mark falls in picture of one moment, with lens and row time |
##   | begun     | first guess: turns off chip alone, and rest out of one linear solve   |
##   | settled   | room under which looks and chip agree best                            |
##   | trimmed   | looks without those that stray, and without marks that too few hold   |
##   | floored   | room whose most common level ground is flat, and stands at nought     |
##   | height    | how high phone stood over floor, and how sure that is                 |
##   |-----------|-----------------------------------------------------------------------|
##
##   Film tells shape of room and no size, and chip tells size and which way is up.
##     So both are solved at once: chip carries phone from moment to moment, and looks hold it.
##     Weight that first guess finds is told to nobody, so it shows whether size is right.
##   Moments stand some 0.2 s apart, as carry holds what lies between.
##   Look that strays counts less, so one that follows something that moves does no harm alone.
##   Floor that is level and flat holds film that saw room from one side alone.
##     Cost: it is taken as it is: room with step in it bends to it by some centimetres.
##   Heading of room is that which phone had at first moment, until edges of room tell better.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils]

import ./[axes, carries, equations, lenses, trails]
from ./motions import WEIGHT

export axes, carries, lenses, trails


type  #  Define room, and what tells of it.
  Moment* = object  ## Define phone at middle of one picture. Moments are seconds of session.
    take*: int  ## Hold place of picture among takes.
    at*: float
    place*, speed*: Vector
    axes*: Axes  ## Hold axes of phone in room.

  Look* = object  ## Define where one mark falls in picture of one moment.
    moment*, mark*: int
    spot*: Spot
    ray*: Vector  ## Hold way in which it falls, in axes of camera, one ahead.
    camera*: Axes  ## Hold how camera stood in phone.
    focal*: float
    after*: float  ## Hold how much later than middle of picture its row saw.
    turned*: Axes  ## Hold how phone turned until then, off chip.
    spin*: Vector  ## Hold how fast it turned then.
    lens*: Lens

  Kept* = object  ## Define what one round of solver leaves to those that follow.
    guide: Guide  ## Hold what told way to step in some round before.
    slopes: seq[Slopes]
    bias: Bias  ## Hold bias at which slopes were read.

  View* = object  ## Define what camera could see from one moment.
    eye: Vector
    axes: Axes
    across, down: float  ## Hold how far to each side it saw, at one ahead.

  Spread = tuple[place, speed: float]
    ## Define how far moments may part, in metres and in metres per second.

  Room* = object  ## Define what film and chip tell of room and of phone in it.
    moments*: seq[Moment]
    marks*: seq[Vector]
    names*: seq[int]  ## Hold number that each mark had in film.
    bias*: Bias
    glasses*: array[Lens, Glass]
    told*: array[Lens, Told]  ## Hold what was known of each lens before.
    late*: float  ## Hold how much later moments of film are than chip has them, in seconds.
    loose*: seq[bool]
      ## Say of each moment whether its marks are none of others. Chip alone then ties it to rest,
      ##     and nothing does once chip carried phone for longer than `CARRIED_MOST`.
    floor*: Option[float]  ## Hold height of floor; none until it was looked for and found.
    on_floor*: seq[int]  ## List marks that stand on it.
    weight*: float  ## Hold weight that first guess found, in metres per second squared.
    width*: float  ## Hold width of pictures, in their points.

const  #  Set how far each thing may be off. Each is one spread.
  SPREAD_LOOK = 4.0 / 1920.0
    ## Let mark fall off by so much, as share of width of picture.
    ##   One look misses by less. But looks at one mark miss alike, and up to 64 of them would
    ##       outweigh chip, which alone tells size.
    ##     At 1 point, drawn paths were 1.0 cm off, and at 4 they are 0.7.
  STRAY = 0.5  ## Count look that is off by so many spreads for half.
  PULLED = 0.002
    ## Let speed that chip adds up stray so fast, in m/s for root of each second.
    ##   At 0.005, drawn rooms came out up to 4% too small, since pictures then outweigh chip.
  GUESSED = 0.05  ## Let pull stray so in first guess, which knows no bias yet.
  TURNED = 0.001  ## Let turn stray so, in radians for root of each second.
  BIAS_PULL = 0.5  ## Let chip add so much pull of its own, in m/s²: phone calibrates none of it.
  BIAS_TURN = 0.01  ## Let it add so much turn, in radians per second.
  LEAN = 0.02  ## Let camera lean by so many radians.
  LATE = 0.005  ## Let clocks of film and chip part by so many seconds.
  CARRIED_MOST* = 8.0
    ## Let chip alone carry phone for so many seconds, and no longer. By then it may be half metre
    ##     off, and what it adds of its own has moved some: so it would say less than marks do.
  APART = (place: 5.0, speed: 1.0)
    ## Let phone go so many metres, and change its speed by so many m/s, where nothing carried it.
  RESTING = (place: 0.001, speed: 0.01)
    ## Let it go and speed up by so much while it rests in dark. Chip alone let it stray by up to
    ##     2 cm in 8 s. Both are guesses, since nobody measured table beside dancers.
  FLOOR = 0.004  ## Let mark of floor lie so far off it, in metres.
  STRAY_FLOOR = 3.0  ## Count mark that is off floor by so many spreads for half.
  HELD = 1e4  ## Hold first place, and first heading, so firmly: nothing tells either.

const  #  Set how solver goes.
  APART_CALM = 4.0
    ## Solve for pictures so many seconds apart at most while phone lies still: half of
    ##     `CARRIED_MOST`, so chip still carries phone where one of them is lost.
  MOMENTS_REEL = 10.0
    ## Solve for so many pictures of each reel or more: three times what `LOOKS_LEAST` asks, since
    ##     half of pictures is often hidden.
  AHEAD_LEAST = 0.05  ## Take mark nearer than so many metres, or behind camera, as unseen.
  VIEW_WIDER = 1.3  ## Take view for so many times as wide as picture.
  ROUNDS_MOST = 40  ## Bound rounds, so that none runs on.
  TURN_KEPT = 0.0005
    ## Read anew how carry moves with bias once its turn moved by more, in radians per second.
  DAMPING_MOST = 1e8  ## Give up on round once it is damped by this.
  GAIN_LEAST = 1e-4
    ## Stop where round gains less than this share. Size of long film that shows few marks comes out
    ##     by small gains: at 1e-3, one of them stopped 4.5 cm off, and comes within 1.1 cm here.
  LEFT_GUESS = 1e-6
    ## Solve first guess until so small share of it is left, since later rounds set out from it. At
    ##     0.01, 5 of 13 long films that show few marks came out at twice their size or more.
  LOOKS_LEAST = 3  ## Ask mark for so many looks.
  MARKS_LEAST* = 12
    ## Ask picture for so many marks, or it holds phone by nothing; `surveys` and `verdicts` reach
    ##     it too.
  RESTED_MOST = 0.03
    ## Take phone as at rest all through dark where it stands within so many metres after that.
    ##   Path there is off by no more then, and is that sure on first guess already.
  LOOKS_MARK* = 16
    ## Take mark in up to twice so many pictures, spread over those that show it; `returns` does
    ##     too.
    ##   At 64, no path was nearer.
  LOOKS_PICTURE* = 60
    ## Take so many marks or more in each picture that shows as many, whatever each mark has;
    ##     `returns` does too.
    ##   Phone that lies still shows same few marks in all of film, and limit for each mark alone
    ##       then leaves each picture with too few to hold it.
  LOOKS_FILM = 150_000
    ## Take about so many looks in first rounds of any film, and share them out over its pictures:
    ##     film of 60 s has fewer, and keeps all.
  LOOKS_EACH = 150
    ## Take so many in each picture at least, however long film is.
    ##   Rough path of drawn film of 20 min is 26 cm off so, and `surveys` then finds its marks
    ##       twice: 0.3 cm off after 16 min. With 500 of them it took 28 min, and was 0.2 cm off.
  LOOSE = 0.5  ## Weigh look by so much for each metre that it passes mark by, in first guess.
  LOOSE_APART = 0.01  ## Weigh ties of moments that nothing carried into each other by so much.
  AWAY = (far: 2.5, loose: 0.005)
    ## Take mark to stand so many metres off in first guess, and weigh each metre by so little.
    ##   Phone that stands still tells nothing of that, and then put marks behind itself.
  GROUND = (thick: 0.02, share: 0.08, count: 30)
    ## Take as floor most marks within so many metres of one height, where so many stand there.

const  #  Name place of each unknown among those that are shared, and of each moment.
  AT_BIAS: array[Instrument, int] = [Instrument.Pull: 3, Instrument.Turn: 0]
  AT_LATE = 6
  AT_FLOOR = 7
  AT_GLASS = 8  ## Name first unknown of first lens; each lens has `EACH_GLASS`.
  EACH_GLASS = 10
  (IN_PLACE, IN_LEAN, IN_LONGER, IN_BENDS) = (0, 3, 6, 7)  ## Name each within its lens.
  (AT_PLACE, AT_SPEED, AT_TURN) = (0, 3, 6)

const DOWN*: Vector = (0.0, 0.0, -WEIGHT)
  ## Hold pull of ground in room; `walks` and `verdicts` reach it too.


func hat(v: Vector): array[3, Vector] =
  ## Get rows that multiply vector across with `v` before it, i.e. `v ×`.
  [(0.0, -v.z, v.y), (v.z, 0.0, -v.x), (-v.y, v.x, 0.0)]


func parts(v: Vector): array[3, float] {.inline.} = [v.x, v.y, v.z]
  ## Read vector as three numbers.



#[ Looks ]#

func moments*(takes: openArray[Take]; felt: Felt; apart: float): seq[int] =
  ## Choose pictures to solve for: so many seconds apart, both ends of each film among them, and
  ##     both sides of each change of lens.
  ##   Phone that lies still tells nothing new, so pictures stand further apart there.
  var first = 0
  while first <= takes.high:
    var last = first
    while last < takes.high and takes[last+1].reel == takes[first].reel: inc last
    let
      until = takes[last].seenAtMiddle
      apart_calm = clamp((until - takes[first].seenAtMiddle) / MOMENTS_REEL, apart, APART_CALM)
    var since = takes[first].seenAtMiddle
    result.add first
    for i in first + 1 ..< last:
      let at = takes[i].seenAtMiddle
      if at - since < apart_calm and felt.stirred(since..at) < apart: continue
      if until - at <= 0.2 * apart: break  # Last one stands near enough.
      result.add i
      since = at
    if last > first: result.add last
    first = last + 1


func toLook(
  takes: openArray[Take]; felt: Felt; i, moment, mark: int; spot: Spot; height: float
): Look =
  ## Turn spot of picture into look, with lens and time of its row.
  let
    take = takes[i]
    (at, row_at) = (take.seenAtMiddle, take.seenAt(float(spot.y), height))
    turned =
      if row_at >= at: felt.carry(at, row_at, default(Bias)).axes
      else: felt.carry(row_at, at, default(Bias)).axes.flipped
  Look(
    moment: moment, mark: mark, spot: spot, ray: spot.toRay(take.focal, takes.middleAt(i, row_at)),
    focal: take.focal, after: row_at - at, turned: turned, spin: felt.read(Instrument.Turn, at),
    lens: take.lens, camera: take.camera)


func lookAt*(
  room: Room; takes: openArray[Take]; felt: Felt; moment, mark: int; spot: Spot; height: float
): Look =
  ## Turn spot in picture of moment into look at mark of room.
  takes.toLook(felt, room.moments[moment].take, moment, mark, spot, height)


func thinned(looks: seq[Look], moments: int): seq[Look] =
  ## Keep marks that most pictures show, until each picture has enough of them.
  ##   Film is solved in time that grows with its looks, and long one has far more than path needs.
  let most = max(LOOKS_FILM div max(moments, 1), LOOKS_EACH)
  var places: seq[seq[int]]  # Hold places of looks at each mark.
  for i, look in looks:
    if look.mark >= places.len: places.setLen look.mark + 1
    places[look.mark].add i
  var
    counts = newSeq[int](moments)
    keeps = newSeq[bool](looks.len)
  for list in places.sortedByIt(-it.len):
    if list.allIt(counts[looks[it].moment] >= most): continue
    for k in list:
      keeps[k] = true
      inc counts[looks[k].moment]
  for i, look in looks:
    if keeps[i]: result.add look


func looks*(
  glimpses: openArray[Glimpse]; takes: openArray[Take]; chosen: openArray[int]; felt: Felt;
  height: float
): seq[Look] =
  ## Turn glimpses of chosen pictures into looks, and pass over those that say little more.
  ##   Each mark keeps some of its pictures, and each picture some of its marks. In long film, each
  ##       picture keeps fewer.
  ##   Marks keep numbers of film here, and `begun` gives them places of their own.
  var
    place_by_take = newSeq[int](takes.len)
    marks = newSeq[int](chosen.len)  # Count marks of each picture.
    pictures, passed: seq[int]  # Count pictures of each mark, and those that went by.
  for i in 0..place_by_take.high: place_by_take[i] = -1  # Local alone, and never handed out.
  for k, i in chosen: place_by_take[i] = k
  for glimpse in glimpses:
    let moment = place_by_take[glimpse.take]
    if moment < 0: continue
    if glimpse.mark >= pictures.len: pictures.setLen glimpse.mark + 1
    inc marks[moment]
    inc pictures[glimpse.mark]
  passed.setLen pictures.len
  for glimpse in glimpses:
    let moment = place_by_take[glimpse.take]
    if moment < 0: continue
    # Start each mark from another picture, and each picture from another mark, so each has some.
    let
      every_picture = max(pictures[glimpse.mark] div LOOKS_MARK, 1)
      every_mark = max(marks[moment] div LOOKS_PICTURE, 1)
      place = passed[glimpse.mark] + glimpse.mark
    inc passed[glimpse.mark]
    if place mod every_picture == 0 or (moment + glimpse.mark) mod every_mark == 0:
      result.add takes.toLook(felt, glimpse.take, moment, glimpse.mark, glimpse.spot, height)
  result = result.thinned(chosen.len)


func leans(room: Room): array[Lens, Axes] =
  ## Read how each camera leans, once for all looks.
  for lens, glass in room.glasses: result[lens] = toAxes(glass.lean)


func shown(room: Room; look: Look; leans: array[Lens, Axes]): Vector {.inline.} =
  ## Get place of mark in axes of camera at moment of its row.
  template moment: untyped = room.moments[look.moment]
    ## Alias moment.
  let
    after = look.after + room.late
    off = room.marks[look.mark] - moment.place - moment.speed * after
    own = look.turned.inward(moment.axes.inward(off)) - cross(look.spin, look.turned.inward(
      moment.axes.inward(off))) * room.late
  leans[look.lens].inward(look.camera.inward(own - room.glasses[look.lens].place))


func fallen(room: Room; lens: Lens; x, y: float): tuple[x, y: float] {.inline.} =
  ## Say where ray falls once lens has bent it, one ahead.
  let
    square = x * x + y * y
    glass = room.glasses[lens]
    share = 1.0 + glass.longer +
      square * (glass.bends[0] + square * (glass.bends[1] + square * glass.bends[2]))
  (x * share, y * share)


func straightened*(room: Room; lens: Lens; ray: Vector): Vector =
  ## Get way in which light came, off ray that lens bent, one ahead in axes of camera.
  ##   Bend is small, so taking it off few times settles.
  result = ray
  for _ in 1..4:
    let fallen = room.fallen(lens, result.x, result.y)
    result = (result.x + ray.x - fallen.x, result.y + ray.y - fallen.y, 1.0)


func missed(
  room: Room; look: Look; leans: array[Lens, Axes]
): Option[tuple[across, down: float]] {.inline.} =
  ## Say how far mark falls from where look saw it, in points; none where it is behind camera.
  let shown = room.shown(look, leans)
  if shown.z < AHEAD_LEAST: return
  let fallen = room.fallen(look.lens, shown.x / shown.z, shown.y / shown.z)
  some((look.focal * (fallen.x - look.ray.x), look.focal * (fallen.y - look.ray.y)))


func missed*(room: Room, look: Look): Option[tuple[across, down: float]] =
  ## Say so for one look alone.
  room.missed(look, room.leans)


func views*(room: Room; takes: openArray[Take]; width, height: float): seq[View] =
  ## Say what camera could see at each moment, some wider than picture is.
  ##   That holds what shutter and bend of lens move, which `spotted` reckons.
  for moment in room.moments:
    let
      take = takes[moment.take]
      glass = room.glasses[take.lens]
    result.add View(
      eye: moment.place + moment.axes.outward(glass.place),
      axes: moment.axes * take.camera * toAxes(glass.lean),
      across: 0.5 * VIEW_WIDER * width / take.focal, down: 0.5 * VIEW_WIDER * height / take.focal)


func isHolding*(view: View, place: Vector): bool {.inline.} =
  ## Say whether camera could see place.
  let
    off = place - view.eye
    ahead = dot(view.axes[2], off)
  ahead >= AHEAD_LEAST and abs(dot(view.axes[0], off)) < view.across * ahead and
    abs(dot(view.axes[1], off)) < view.down * ahead


func spotted*(
  room: Room; takes: openArray[Take]; felt: Felt; moment, mark: int; height: float
): Option[Spot] =
  ## Say where mark should fall in picture of moment; none where it is behind camera.
  ##   Row that sees it says when, and that says where it falls, so both are found by turns.
  let
    i = room.moments[moment].take
    at = room.moments[moment].at
  var
    look = Look(
      moment: moment, mark: mark, focal: takes[i].focal, turned: AXES_ROOM,
      spin: felt.read(Instrument.Turn, at), lens: takes[i].lens, camera: takes[i].camera)
    middle = takes[i].middle
  let leans = room.leans
  for turn in 0..2:
    let shown = room.shown(look, leans)
    if shown.z < AHEAD_LEAST: return
    let fallen = room.fallen(look.lens, shown.x / shown.z, shown.y / shown.z)
    result = some(Spot(
      x: float32(fallen.x * look.focal + middle.x), y: float32(fallen.y * look.focal + middle.y)))
    # Mark far outside picture needs no finer place.
    if turn == 2 or abs(result.get.y) > 2.0 * height: return
    let row_at = takes[i].seenAt(clamp(float(result.get.y), 0.0, height), height)
    look.after = row_at - at
    look.turned =
      if row_at >= at: felt.carry(at, row_at, default(Bias)).axes
      else: felt.carry(row_at, at, default(Bias)).axes.flipped
    middle = takes.middleAt(i, row_at)



#[ Claims ]#

func spreads(step: float): tuple[way, speed, turn: float] =
  ## Say how far carry may be off after so many seconds.
  ##   Second term of each keeps claim of short step finite. It counts for less than first one
  ##       from sixth of second on, and moments stand further apart.
  (PULLED * (step * sqrt(step) + 0.067), PULLED * (sqrt(step) + 0.1),
    TURNED * (sqrt(step) + 0.125))


func missed(before, after: Moment; carry: Carry): tuple[way, speed, turn: Vector] =
  ## Say how far carry misses later moment, in axes of phone at earlier one.
  let step = after.at - before.at
  (before.axes.inward(
      after.place - before.place - before.speed * step - DOWN * (0.5 * step * step)) - carry.way,
    before.axes.inward(after.speed - before.speed - DOWN * step) - carry.speed,
    (carry.axes.flipped * (before.axes.flipped * after.axes)).toTurn)


func isCarried*(before, after: Moment): bool {.inline.} = after.at - before.at <= CARRIED_MOST
  ## Say whether chip says how phone came from one moment to next.


iterator priors(room: Room): tuple[at: int, value, spread: float] =
  ## Give what is expected of each unknown that is shared: its place, how far it is off, and spread.
  for instrument in Instrument:
    let spread = if instrument == Instrument.Pull: BIAS_PULL else: BIAS_TURN
    for k, value in room.bias[instrument].parts:
      yield (AT_BIAS[instrument] + k, value, spread)
  yield (AT_LATE, room.late, LATE)
  for lens in Lens.low..Lens.high:
    let
      at = AT_GLASS + EACH_GLASS * lens
      glass = room.glasses[lens]
      told = room.told[lens]
    for k, value in (glass.place - told.glass.place).parts:
      yield (at + IN_PLACE + k, value, told.off_place)
    for k, value in glass.lean.parts: yield (at + IN_LEAN + k, value, LEAN)
    yield (at + IN_LONGER, glass.longer, told.off_longer)
    for k, value in glass.bends:
      yield (at + IN_BENDS + k, value - told.glass.bends[k],
        (if k < 2: told.off_bends else: told.off_bend_last))
  yield (AT_FLOOR, 0.0, 1e2)


func parted(before, after: Moment; spread: Spread): float =
  ## Weigh how far moments part in place and in speed.
  let (place, speed) = (after.place - before.place, after.speed - before.speed)
  dot(place, place) / (spread.place * spread.place) +
    dot(speed, speed) / (spread.speed * spread.speed)


func cost(room: Room; looks: openArray[Look]; carries: openArray[Carry]; stray: float): float =
  ## Weigh how far all claims are from nought.
  let
    spread = SPREAD_LOOK * room.width
    leans = room.leans
  for look in looks:
    let miss = room.missed(look, leans)
    if miss.isNone: continue
    let square = (miss.get.across * miss.get.across + miss.get.down * miss.get.down) /
      (spread * spread * stray * stray)
    result += stray * stray * ln(1.0 + square)
  for i, carry in carries:
    template before: untyped = room.moments[i]
      ## Alias moment.
    template after: untyped = room.moments[i+1]
      ## Alias next one.
    if not isCarried(before, after):
      result += parted(before, after, APART)
      continue
    let
      miss = missed(room.moments[i], room.moments[i+1], carry)
      spread = spreads(room.moments[i+1].at - room.moments[i].at)
    result += dot(miss.way, miss.way) / (spread.way * spread.way) +
      dot(miss.speed, miss.speed) / (spread.speed * spread.speed) +
      dot(miss.turn, miss.turn) / (spread.turn * spread.turn)
    if carry.is_resting: result += parted(before, after, RESTING)
  for prior in room.priors: result += (prior.value / prior.spread) * (prior.value / prior.spread)
  if room.floor.isSome:
    for mark in room.on_floor:
      let off = (room.marks[mark].z - room.floor.get) / (FLOOR * STRAY_FLOOR)
      result += STRAY_FLOOR * STRAY_FLOOR * ln(1.0 + off * off)


func claim(
  equations: var Equations; room: Room; look: Look; leans: array[Lens, Axes];
  spread, stray: float
) =
  ## Add both claims of look, weighed by how far it strays.
  let shown = room.shown(look, leans)
  if shown.z < AHEAD_LEAST: return
  template moment: untyped = room.moments[look.moment]
    ## Alias moment.
  let
    scale = look.focal / spread
    (x, y) = (shown.x / shown.z, shown.y / shown.z)
    fallen = room.fallen(look.lens, x, y)
    (across, down) = (scale * (fallen.x - look.ray.x), scale * (fallen.y - look.ray.y))
    square = x * x + y * y
    glass = room.glasses[look.lens]
    bends = glass.bends
    longer = 1.0 + glass.longer + square * (bends[0] + square * (bends[1] + square * bends[2]))
    # Say how that grows as ray goes outward.
    longer_further = 2.0 * (bends[0] + square * (2.0 * bends[1] + 3.0 * square * bends[2]))
    weight = 1.0 / (1.0 + (across * across + down * down) / (stray * stray))
    share = sqrt(weight)
    after = look.after + room.late
    lean = leans[look.lens]
    off = moment.axes.inward(room.marks[look.mark] - moment.place - moment.speed * after)
    phone_own = look.turned.inward(off)
    drift = -cross(look.spin, phone_own) - look.turned.inward(moment.axes.inward(moment.speed))
  var
    values: array[2, float] = [across * share, down * share]
    moved: array[2, Own]
    touches: Touches
    shared: array[2, Touched]
    marked: array[2, Vector]
  touches[0] = AT_LATE
  for k in 0..<EACH_GLASS: touches[k+1] = AT_GLASS + EACH_GLASS * look.lens + k
  for axis in 0..1:
    # Read how picture moves with place of mark in axes of camera, then of phone, then of room.
    let
      own = if axis == 0: x else: y
      # Say how picture moves as ray goes across and down, bent as lens bends it.
      by_x = longer_further * own * x + (if axis == 0: longer else: 0.0)
      by_y = longer_further * own * y + (if axis == 1: longer else: 0.0)
      seen = (by_x, by_y, -(by_x * x + by_y * y)) * (scale * share / shown.z)
      phone = look.camera.outward(lean.outward(seen))
      turned = look.turned.outward(phone)
      stood = moment.axes.outward(turned)
      turn = cross(turned, off)
      leaned = cross(seen, shown)
    marked[axis] = stood
    for k, value in (-stood).parts:
      moved[axis][AT_PLACE+k] = value
      moved[axis][AT_SPEED+k] = value * after
    for k, value in turn.parts: moved[axis][AT_TURN+k] = value
    shared[axis][0] = dot(phone, drift)
    template glass(k: int): float = shared[axis][k+1]
      ## Alias how picture moves with unknown of lens.
    for k, value in (-phone).parts: glass(IN_PLACE + k) = value
    for k, value in leaned.parts: glass(IN_LEAN + k) = value
    glass(IN_LONGER) = scale * share * own
    glass(IN_BENDS) = scale * share * own * square
    glass(IN_BENDS + 1) = scale * share * own * square * square
    glass(IN_BENDS + 2) = scale * share * own * square * square * square
  equations.claim look.mark, look.moment, values, moved, touches, shared, marked


func claim(
  equations: var Equations; i: int; before, after: Moment; carry: Carry; slopes: Slopes
) =
  ## Add nine claims of one carry: that phone went, sped up and turned as its chip felt.
  let
    step = after.at - before.at
    miss = missed(before, after, carry)
    spread = spreads(step)
    inward = before.axes.flipped  # Its columns turn way in room to axes of phone.
    back = after.axes.flipped * before.axes
    own_way = hat(miss.way + carry.way)
    own_speed = hat(miss.speed + carry.speed)
  template row(axes: Axes; k: int): Vector = (axes[0].parts[k], axes[1].parts[k], axes[2].parts[k])
    ## Read one row of axes, whose columns they hold.
  for k in 0..2:
    var unknowns: seq[tuple[at: int, slope: float]]
    template put(place, first: int; slopes: Vector; share: float) =
      ## Say how three unknowns in row move claim.
      for axis, slope in slopes.parts:
        unknowns.add (equations.at(place, first + axis), slope * share)
    template putShared(instrument: Instrument; pick: untyped; share: float) =
      ## Say how bias of chip moves claim.
      for axis in 0..2:
        let one {.inject.} = slopes[instrument][axis]
        unknowns.add (equations.atShared(AT_BIAS[instrument] + axis), pick * share)
    let room_row = inward.row(k)

    var share = 1.0 / spread.way
    put i + 1, AT_PLACE, room_row, share
    put i, AT_PLACE, room_row, -share
    put i, AT_SPEED, room_row, -share * step
    put i, AT_TURN, own_way[k], share
    for instrument in Instrument: putShared instrument, one.way.parts[k], -share
    equations.claim miss.way.parts[k] * share, unknowns

    unknowns.setLen 0
    share = 1.0 / spread.speed
    put i + 1, AT_SPEED, room_row, share
    put i, AT_SPEED, room_row, -share
    put i, AT_TURN, own_speed[k], share
    for instrument in Instrument: putShared instrument, one.speed.parts[k], -share
    equations.claim miss.speed.parts[k] * share, unknowns

    unknowns.setLen 0
    share = 1.0 / spread.turn
    let back_row = back.row(k)
    put i + 1, AT_TURN, AXES_ROOM[k], share
    put i, AT_TURN, back_row, -share
    let through = (back * carry.axes).row(k)
    putShared Instrument.Turn, dot(through, one.axes[0]), -share
    equations.claim miss.turn.parts[k] * share, unknowns


func tie(equations: var Equations; i: int; before, after: Moment; spread: Spread; loose = 1.0) =
  ## Hold moments near each other in place and in speed.
  for k in 0..2:
    for (first, off, most) in [
      (AT_PLACE, after.place - before.place, spread.place),
      (AT_SPEED, after.speed - before.speed, spread.speed)
    ]:
      let share = loose / most
      equations.claim off.parts[k] * share, [
        (equations.at(i + 1, first + k), share), (equations.at(i, first + k), -share)]


func tieLoose(equations: var Equations; i: int; before, after: Moment; loose = 1.0) =
  ## Hold moments near each other that nothing carried into each other, and turn of later one.
  ##   Film that no mark joins to others then stands somewhere, as it has to.
  equations.tie i, before, after, APART, loose
  for k in 0..2: equations.claim 0.0, [(equations.at(i + 1, AT_TURN + k), loose)]


func standing(moment: Moment): Standing =
  ## Say how phone goes at moment as all of film moves along and round each axis of room.
  result.at = moment.at
  template put(way: int; place, speed, turn: Vector) =
    ## Lay one way down.
    for k, part in place.parts: result.body[way][AT_PLACE+k] = part
    for k, part in speed.parts: result.body[way][AT_SPEED+k] = part
    for k, part in turn.parts: result.body[way][AT_TURN+k] = part
  let still: Vector = (0.0, 0.0, 0.0)
  for k, axis in AXES_ROOM:
    put k, axis, still, still
    put 3 + k, cross(axis, moment.place), cross(axis, moment.speed), moment.axes.inward(axis)


func claims(
  room: Room; looks: openArray[Look]; carries: openArray[Carry]; slopes: openArray[Slopes];
  stray: float
): Equations =
  ## Add up all claims about room.
  result = initEquations(room.moments.mapIt(it.standing), room.marks.len)
  let
    spread = SPREAD_LOOK * room.width
    leans = room.leans
  for look in looks: result.claim room, look, leans, spread, stray
  for i, carry in carries:
    let (before, after) = (room.moments[i], room.moments[i+1])
    if not isCarried(before, after):
      result.tieLoose i, before, after
      continue
    result.claim i, before, after, carry, slopes[i]
    if carry.is_resting: result.tie i, before, after, RESTING
  for prior in room.priors:
    result.claim prior.value / prior.spread, [(result.atShared(prior.at), 1.0 / prior.spread)]
  if room.floor.isSome:
    for mark in room.on_floor:
      let
        off = (room.marks[mark].z - room.floor.get) / FLOOR
        share = sqrt(1.0 / (1.0 + off * off / (STRAY_FLOOR * STRAY_FLOOR)))
      result.claim mark, off * share, (0.0, 0.0, share / FLOOR), AT_FLOOR, -share / FLOOR

  # Hold first place where it is, and first heading, since nothing tells either.
  for k in 0..2: result.claim 0.0, [(result.at(0, AT_PLACE + k), HELD)]
  let up = room.moments[0].axes.inward((0.0, 0.0, 1.0))
  result.claim 0.0, [(result.at(0, AT_TURN), HELD * up.x), (result.at(0, AT_TURN + 1), HELD * up.y),
    (result.at(0, AT_TURN + 2), HELD * up.z)]



#[ Solver ]#

func moved(room: Room, step: Step): Room =
  ## Move each unknown by its step.
  result = room
  for i, moment in result.moments.mpairs:
    let own = step.moments[i]
    moment.place = moment.place + (own[0], own[1], own[2])
    moment.speed = moment.speed + (own[3], own[4], own[5])
    moment.axes = moment.axes * toAxes((own[6], own[7], own[8]))
  for i, mark in result.marks.mpairs: mark = mark + step.marks[i]
  template shared(at: int): Vector = (step.shared[at], step.shared[at+1], step.shared[at+2])
    ## Read step of three unknowns that are shared.
  for instrument in Instrument:
    result.bias[instrument] = result.bias[instrument] + shared(AT_BIAS[instrument])
  result.late += step.shared[AT_LATE]
  for lens in Lens.low..Lens.high:
    let at = AT_GLASS + EACH_GLASS * lens
    template glass: untyped = result.glasses[lens]
      ## Alias what lens adds.
    glass.place = glass.place + shared(at + IN_PLACE)
    glass.lean = glass.lean + shared(at + IN_LEAN)
    glass.longer += step.shared[at+IN_LONGER]
    for k in 0..2: glass.bends[k] += step.shared[at+IN_BENDS+k]
  if result.floor.isSome: result.floor = some(result.floor.get + step.shared[AT_FLOOR])


func rests(room: Room; looks: openArray[Look]; felt: Felt): seq[bool] =
  ## Say from which moments on phone rests until next one, while too few marks show where it is.
  ##   Film says that it rests: its chip felt nothing, and light finds it where it was before.
  ##     Chip alone cannot, since it reads same while phone slides evenly.
  var
    counts = newSeq[int](room.moments.len)
    last = -1  # Hold last moment that marks held.
  for look in looks: inc counts[look.moment]
  result.setLen room.moments.len
  for i, moment in room.moments:
    if counts[i] < MARKS_LEAST: continue
    if last >= 0 and i - last > 1:
      let before = room.moments[last]
      # Nought is exact here, since each time at rest adds nought.
      if distance(before.place, moment.place) < RESTED_MOST and
          felt.stirred(before.at..moment.at) == 0.0:
        for k in last..<i: result[k] = true
    last = i


func carries(room: Room; felt: Felt; rests: openArray[bool] = []): seq[Carry] =
  ## Carry phone from each moment to next, by its chip alone, where that says anything.
  for i in 0..<room.moments.high:
    let (before, after) = (room.moments[i], room.moments[i+1])
    result.add if isCarried(before, after): felt.carry(before.at, after.at, room.bias)
               else: Carry(axes: AXES_ROOM)
    result[^1].is_resting = i < rests.len and rests[i]


func slopes(room: Room; felt: Felt; carries: openArray[Carry]): seq[Slopes] =
  ## Say how each carry moves with what chip adds of its own; nought where chip carries nothing.
  result.setLen carries.len
  for i, carry in carries:
    let (before, after) = (room.moments[i], room.moments[i+1])
    if isCarried(before, after):
      result[i] = felt.slopes(before.at, after.at, room.bias, carry)


func settled*(
  room: Room; looks: openArray[Look]; felt: Felt; kept: var Kept; rounds: int = ROUNDS_MOST;
  stray: float = STRAY
): Room =
  ## Move room to where looks and chip agree best, in so many rounds at most.
  ##   Each round is step of Gauss and Newton, shorter each time that it leads to worse.
  ##     Next round starts longer only where this one led to better at once. Else each second try of
  ##         phone that lies still would fail.
  ##   Rounds end where claims promise next to nothing of step that nothing cut short. One that went
  ##       too far gains little, and so does one that was damped more. Phone that lay in dark came
  ##       out 2 cm off where such step ended them.
  ##   What last round kept serves next one, also where it settled same moments on other looks.
  ##   Look that is off by `stray` spreads counts for half, so rough guess asks for wide one: else
  ##       every look strays there, and none pulls.
  ##   Each round says anew where phone rests in dark, since rough room can hide that.
  result = room
  var
    rests = result.rests(looks, felt)
    carries = result.carries(felt, rests)
    damping = 1e-4
    cost = result.cost(looks, carries, stray)
  for _ in 0..<rounds:
    if kept.slopes.len != carries.len or
        norm(result.bias[Instrument.Turn] - kept.bias[Instrument.Turn]) > TURN_KEPT:
      (kept.slopes, kept.bias) = (result.slopes(felt, carries), result.bias)
    let equations = result.claims(looks, carries, kept.slopes, stray)
    var
      most = 0.0  # Hold what last step gained, or what claims promised of it, if that is more.
      is_first = true
    while damping < DAMPING_MOST:
      let step = equations.solved(damping, kept.guide)
      if step.isSome:
        let
          next = result.moved(step.get)
          carries_next = next.carries(felt, rests)
          cost_next = next.cost(looks, carries_next, stray)
        if cost_next < cost:
          let gain = cost - cost_next
          most = max(gain, step.get.gain)
          result = next
          (carries, cost) = (carries_next, cost_next)
          if is_first: damping = max(0.2 * damping, 1e-7)
          break
      damping *= 6.0
      is_first = false

    # Go on where claims changed, since cost is then that of others.
    let rests_next = result.rests(looks, felt)
    if rests_next != rests:
      rests = rests_next
      carries = result.carries(felt, rests)
      cost = result.cost(looks, carries, stray)
    elif is_first and most < GAIN_LEAST * cost: return


func begun*(
  looks: var seq[Look]; takes: openArray[Take]; chosen: openArray[int]; felt: Felt;
  told: array[Lens, Told]; width: float; bias = default(Bias); turns: openArray[Axes] = []
): Room =
  ## Guess room: turns off chip alone, then places, speeds, marks and weight by one linear solve.
  ##   Turn that chip adds of its own grows with time, so caller gives `turns` of each moment where
  ##       film is long, with `bias` that they showed.
  ##   Gives room with no moment where claims do not hold together, as where phone told no number.
  ##   Names marks by their place in room, and drops looks at marks that too few pictures show.
  # Give place to each mark that enough looks hold.
  var
    count_by_name: seq[int]
    place_by_name: seq[int]
  for look in looks:
    if look.mark >= count_by_name.len: count_by_name.setLen look.mark + 1
    inc count_by_name[look.mark]
  for name, count in count_by_name:
    place_by_name.add result.names.len
    if count >= LOOKS_LEAST: result.names.add name
  var held: seq[Look]
  for look in looks:
    if count_by_name[look.mark] < LOOKS_LEAST: continue
    held.add look
    held[^1].mark = place_by_name[look.mark]
  looks = held

  # Turn phone from moment to moment as its chip felt.
  result.width = width
  result.bias = bias
  result.told = told
  for lens, known in told: result.glasses[lens] = known.glass
  result.marks = newSeq[Vector](result.names.len)
  for i in chosen: result.moments.add Moment(take: i, at: takes[i].seenAtMiddle)
  result.moments[0].axes = AXES_ROOM
  let carries = result.carries(felt)
  for i, carry in carries: result.moments[i+1].axes = result.moments[i].axes * carry.axes
  for i, axes in turns: result.moments[i].axes = axes

  # Claim that each mark lies on line of each look, and that phone went as chip felt.
  var
    # Places are nought yet, so film goes along alone. Film of 2 min asked for 17 ways so, and for
    #     307 without it.
    equations = initEquations(result.moments.mapIt(it.standing), result.marks.len)
    is_away = newSeq[bool](result.marks.len)
  for look in looks:
    let ray = result.moments[look.moment].axes.outward(
      look.turned.outward(look.camera.outward(look.ray))).unit.get  # Guarded: it is one ahead.
    # Two ways across ray hold all of what mark may miss it by.
    let
      side = ray.perpendicular
      other = cross(ray, side)
    var
      own: array[2, Own]
      marked: array[2, Vector]
    for axis, way in [side, other]:
      marked[axis] = way * LOOSE
      for k, value in (way * -LOOSE).parts: own[axis][AT_PLACE+k] = value
    equations.claim(
      look.mark, look.moment, [0.0, 0.0], own, default(Touches), default(array[2, Touched]), marked)

    # Hold it some way off along first ray.
    if is_away[look.mark]: continue
    is_away[look.mark] = true
    own = default(array[2, Own])
    for k, value in (ray * -AWAY.loose).parts: own[0][AT_PLACE+k] = value
    equations.claim(
      look.mark, look.moment, [-AWAY.far * AWAY.loose, 0.0], own, default(Touches),
      default(array[2, Touched]), [ray * AWAY.loose, default(Vector)])
  for i, carry in carries:
    if not isCarried(result.moments[i], result.moments[i+1]):
      equations.tieLoose i, result.moments[i], result.moments[i+1], LOOSE_APART
      continue
    let
      step = result.moments[i+1].at - result.moments[i].at
      # Bias of chip is unknown yet, so chip may be off by 25 times what it is allowed later.
      (share_way, share_speed) =
        (1.0 / (GUESSED * step * sqrt(step) + PULLED), 1.0 / (GUESSED * sqrt(step) + PULLED))
      way = result.moments[i].axes.outward(carry.way).parts
      speed = result.moments[i].axes.outward(carry.speed).parts
    for k in 0..2:
      equations.claim -way[k] * share_way, [
        (equations.at(i + 1, AT_PLACE + k), share_way), (equations.at(i, AT_PLACE + k), -share_way),
        (equations.at(i, AT_SPEED + k), -share_way * step),
        (equations.atShared(k), -share_way * 0.5 * step * step)]
      equations.claim -speed[k] * share_speed, [
        (equations.at(i + 1, AT_SPEED + k), share_speed),
        (equations.at(i, AT_SPEED + k), -share_speed), (equations.atShared(k), -share_speed * step)]
  for i in 0..result.moments.high:
    for k in 0..2: equations.claim 0.0, [(equations.at(i, AT_TURN + k), 1.0)]
  for k in 0..2: equations.claim 0.0, [(equations.at(0, AT_PLACE + k), 100.0)]
  for k in 3..<SHARED: equations.claim 0.0, [(equations.atShared(k), 1.0)]
  let step = equations.solved(1e-12, LEFT_GUESS)
  if step.isNone:
    looks.setLen 0
    return Room()

  # Stand room upright by weight that this found.
  let
    weight: Vector = (step.get.shared[0], step.get.shared[1], step.get.shared[2])
    up = (-weight).unit.get((0.0, 0.0, 1.0))
  result.weight = norm(weight)
  func stood(way: Vector): Vector = way.carried(up, (0.0, 0.0, 1.0))
    ## Turn way so that weight points down.
  for i, moment in result.moments.mpairs:
    let own = step.get.moments[i]
    moment.place = stood((own[0], own[1], own[2]))
    moment.speed = stood((own[3], own[4], own[5]))
    for k in 0..2: moment.axes[k] = stood(moment.axes[k])
  for i, mark in result.marks.mpairs: mark = stood(step.get.marks[i])


func trimmed*(room: var Room; looks: seq[Look]; miss_most: float): seq[Look] =
  ## Drop looks that miss their mark by more than so many shares of width, and marks that too few
  ##     looks hold then.
  var
    held: seq[Look]
    counts = newSeq[int](room.marks.len)
  for look in looks:
    let miss = room.missed(look)
    if miss.isNone or hypot(miss.get.across, miss.get.down) > miss_most * room.width: continue
    held.add look
    inc counts[look.mark]
  var
    places = newSeq[int](counts.len)
    marks: seq[Vector]
    names: seq[int]
    on_floor: seq[int]
  for i, count in counts:
    places[i] = marks.len
    if count < LOOKS_LEAST: continue
    marks.add room.marks[i]
    names.add room.names[i]
  for mark in room.on_floor:
    if counts[mark] >= LOOKS_LEAST: on_floor.add places[mark]
  for look in held:
    if counts[look.mark] < LOOKS_LEAST: continue
    result.add look
    result[^1].mark = places[look.mark]
  (room.marks, room.names, room.on_floor) = (marks, names, on_floor)


func floored*(room: Room): Room =
  ## Find most common level ground, and hold marks near it to it; none where no height stands out.
  result = room
  var heights: seq[tuple[z: float, mark: int]]
  for i, mark in room.marks: heights.add (mark.z, i)
  heights.sort
  var
    first = 0
    best = 0..<0
  for last in 0..heights.high:
    while heights[last].z - heights[first].z > 2.0 * GROUND.thick: inc first
    if last - first >= best.len: best = first..last
  result.on_floor.setLen 0
  result.floor = none(float)
  if best.len < GROUND.count or float(best.len) < GROUND.share * float(heights.len): return
  for i in best: result.on_floor.add heights[i].mark
  result.floor = some(heights[(best.a+best.b) div 2].z)


func isLoose*(room: Room, i: int): bool = i < room.loose.len and room.loose[i]
  ## Say whether marks of moment are none of others; nobody said so of room that is not tied yet.


func height*(
  room: Room; looks: openArray[Look]; takes: openArray[Take]; felt: Felt
): Option[tuple[far, unsure: float]] =
  ## Say how high phone stood over floor, on mean over time of its films, and how far that may be
  ##     off: one spread, in metres. None where room has no floor.
  ##   Room may have any size while phone stands still, since chip then feels no way that it went.
  if room.floor.isNone: return
  let carries = room.carries(felt, room.rests(looks, felt))
  var
    slopes = Step(moments: newSeq[Own](room.moments.len), marks: newSeq[Vector](room.marks.len))
    far, lasted = 0.0

  # Let each moment stand for half of time to its neighbours in film: they stand closer in hand.
  for i in 0..<room.moments.high:
    let (before, after) = (room.moments[i], room.moments[i+1])
    if takes[before.take].film != takes[after.take].film or room.isLoose(i) or
        room.isLoose(i + 1): continue
    for k in i..i+1: slopes.moments[k][AT_PLACE+2] += 0.5 * (after.at - before.at)
    lasted += after.at - before.at
  if lasted == 0.0: return  # Exact: room has one moment, or each stands alone.
  for i, moment in room.moments:
    template share: untyped = slopes.moments[i][AT_PLACE+2]
      ## Alias share of moment in mean.
    share = share / lasted
    far += share * (moment.place.z - room.floor.get)
  slopes.shared[AT_FLOOR] = -1.0
  let unsure = room.claims(looks, carries, room.slopes(felt, carries), STRAY).spread(slopes)
  if unsure.isSome: some((far, unsure.get)) else: none((float, float))

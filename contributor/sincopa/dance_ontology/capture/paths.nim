## Find where camera that moves stood at each moment, off bodies that other sources placed.
##
##   |----------|--------------------------------------------------------------------------|
##   | Code     | Meaning                                                                  |
##   |----------|--------------------------------------------------------------------------|
##   | Sighting | where part of couple falls in picture, and how sure that is              |
##   | pathed   | camera at each moment, or none where picture shows too little of couple  |
##   | fit      | how near sights pass their parts, on mean: 10 cm off counts for half     |
##   | fits     | same of each moment alone, and nought where it shows nobody              |
##   | sight    | line on which camera read part, as window of all sources takes it        |
##   |----------|--------------------------------------------------------------------------|
##
##   Phone on stand places both bodies, and hand that films walks round them with other phone.
##     That phone stands where its own sights pass nearest to parts of those bodies.
##     Its film then says of hidden hand what first one cannot see.
##   Hand that films moves and turns smoothly, so each moment holds ones beside it.
##   Step aside and small turn look alike from three metres, so place may come out far off.
##     Sights pass by bodies as well all same, and hands settle as near (`PROVENANCE.md`).
##   Sight that lies far off counts for little, as part that reader put on other dancer.
##   Zoom that is third off moves that place by metres, and hands hardly, so rough one will do.
##   Cost: both films have to share one clock (`takes`), and first one has to place bodies.
##   Cost: reader that takes each dancer for other one puts camera across couple, and picture still
##       fits half. Caller who says which part is whose gets both tried, and better one back.
##     Swap in midst of film shows as moments that fit little, and nothing here mends it.
##   Cost: picture that is mirrored, as of phone filming its owner, fits nearly as well as true one.
##   Cost: each place counts alike, however little source that gave it trusts it.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ./[cameras, poses]
import ../simulation/vector

export cameras


type  #  Define what camera saw, and what is worked out of it.
  Sighting* = object  ## Define where part of couple falls in picture; default one saw nothing.
    across*, down*: float  ## Hold it from middle of picture, in heights of picture.
    chance*: float  ## Hold chance that reading is right, from nought to one.

  Path* = object  ## Define where camera stood all along film, and how well picture fits that.
    cameras*: seq[Camera]  ## Hold camera at each moment.
    fits*: seq[float]
      ## Hold how well picture of each moment fits its camera, from nought to one.
      ##   Nought shows nobody there. Camera is carried on then, and drifts by metres in seconds.
    fit*: float  ## Hold same of whole film, each look by its chance.
    is_swapped*: bool  ## Say whether reader took each dancer for other one.

  Look = object  ## Define spot whose part stands at known place.
    place: Vector
    spot: Sighting

  Motion = array[6, float]  ## Define small step of camera, then small turn about axes of room.

  Pressure = object  ## Define how looks press on camera at one moment, and how much it gives.
    pushes: Motion
    gives: array[6, Motion]

const  #  Set how looks are weighed, and how hand that films moves.
  SPREAD = 0.10  ## Count look that passes part by so many metres for half: bodies are guesses too.
  PUSH = 2.0
    ## Let hand push phone by so much from moment to moment, in metres per second squared.
    ##   Person who starts to walk is at two metres per second after one second.
  SWING = degToRad(1000.0)
    ## Let it swing phone so, in radians per second squared.
    ##   Hand that shakes by five degrees twice each second swings it by 800 degrees.
  AHEAD_LEAST = 0.2  ## Take part as ahead of camera from so many metres on: nobody films nearer.
  LOST = ln(1.0 + 100.0)  ## Weigh part that falls behind camera as one passed by at metre.

const  #  Set how path is sought.
  SURE_LEAST* = 8.0
    ## Ask moments for so many looks that are sure, on mean: fewer leave place open.
    ##   Two that reader half believes count as one, since readers name parts of nobody too.
  MOMENTS_FIRST* = 10  ## Find first place off so many moments, as if phone stood still.
  BEARINGS = 6
    ## Try so many bearings round couple for it.
    ##   With four, worst of 60 measured windows fitted 0.58, and with six 0.69.
  FAR_FIRST = 3.5  ## Try to stand so many metres off, as phone that shows two people whole.
  HIGH_FIRST = 1.5  ## Try to hold phone so high, in metres, as hand of person who stands.
  ROUNDS_ALONE = 20  ## Bound rounds that settle one place, so that none runs on.
  ROUNDS_ALL = 30  ## Bound rounds that settle whole path, so that none runs on.
  DAMPINGS_MOST = 8  ## Damp one round so often, up to 10^6 times, before it is last one.
  GAIN_LEAST = 1e-5  ## Stop where round gains less than this for each moment: nobody sees that.
  FIT_LEAST = 0.4
    ## Refuse path that picture fits less well.
    ##   Worst of 120 measured windows fitted 0.56.
    ##   Of 71 wrong paths of phone held upside down, it refuses 64.
  MARGIN_SWAP = 0.08
    ## Tell dancers apart where picture fits one naming so much better than other.
    ##   True naming of 60 measured windows fitted better by 0.16 at least.
  HALF = 12  ## Reach so many numbers back from each: it hangs on same one two moments before.



#[ Looks ]#

func sure(looks: openArray[Look]): float =
  ## Count looks, each by chance that it is right.
  for look in looks: result += look.spot.chance


func moved(camera: Camera, motion: Motion): Camera =
  ## Take small step, and small turn about axes of room.
  let
    turn: Vector = (motion[3], motion[4], motion[5])
    axis = turn.unit
  result = camera
  result.at = camera.at + (motion[0], motion[1], motion[2])
  if axis.isNone: return
  let (c, s) = (cos(norm(turn)), sin(norm(turn)))
  result.right = camera.right.spunBy(axis.get, c, s)
  result.up = camera.up.spunBy(axis.get, c, s)
  result.ahead = camera.ahead.spunBy(axis.get, c, s)


func turnFrom(camera, before: Camera): Vector =
  ## Read turn that takes one camera to other, as axis times angle.
  let
    twice = cross(before.right, camera.right) + cross(before.up, camera.up) +
      cross(before.ahead, camera.ahead)
    spread = dot(before.right, camera.right) + dot(before.up, camera.up) +
      dot(before.ahead, camera.ahead) - 1.0
    axis = twice.unit
  if axis.isNone: return
  axis.get * arctan2(norm(twice), spread)


func missed(camera: Camera, look: Look): tuple[across, down, ahead, far, weight: float] =
  ## Measure how far sight passes part by, in metres, and how far off that part stands.
  ##   Weight is nought where part would lie behind camera.
  let
    off = look.place - camera.at
    (ahead, far) = (dot(off, camera.ahead), norm(off))
  if ahead < AHEAD_LEAST: return
  let
    across = (dot(off, camera.right) / ahead - look.spot.across / camera.focal) * far
    down = (-dot(off, camera.up) / ahead - look.spot.down / camera.focal) * far
  (across, down, ahead, far, look.spot.chance / (1.0 + (across^2 + down^2) / SPREAD^2))


func cost(camera: Camera, looks: openArray[Look]): float =
  ## Weigh how far sights pass parts by.
  for look in looks:
    let miss = camera.missed(look)
    result += look.spot.chance *
      (if miss.weight > 0.0: ln(look.spot.chance / miss.weight) else: LOST)


func pressed(camera: Camera, looks: openArray[Look]): Pressure =
  ## Gather how looks press on place and on turn of camera.
  for look in looks:
    let miss = camera.missed(look)
    if miss.weight == 0.0: continue
    let
      off = look.place - camera.at
      (x, y) = (dot(off, camera.right) / miss.ahead, -dot(off, camera.up) / miss.ahead)
    for axis in 0..1:
      # Read how miss moves with each step, and with each turn of axes of camera.
      let
        (own, at, value) =
          if axis == 0: (camera.right, x, miss.across) else: (-camera.up, y, miss.down)
        step = (own - camera.ahead * at) * (-miss.far / miss.ahead)
        turn = (cross(own, off) - cross(camera.ahead, off) * at) * (miss.far / miss.ahead)
        slopes: Motion = [step.x, step.y, step.z, turn.x, turn.y, turn.z]
      for a in 0..5:
        result.pushes[a] += miss.weight * slopes[a] * value
        for b in 0..5: result.gives[a][b] += miss.weight * slopes[a] * slopes[b]



#[ Search ]#

func solved(rows: var seq[array[HALF + 1, float]], right: var seq[float]): bool =
  ## Solve equations, each of which hangs on `HALF` before it at most, in place.
  ##   Row holds what stands before its middle, nearest last, and middle itself at end.
  for i in 0..rows.high:
    for back in countdown(min(i, HALF), 0):
      let j = i - back
      var value = rows[i][HALF-back]
      for k in max(0, i - HALF)..<j:
        if j - k <= HALF: value -= rows[i][HALF-(i-k)] * rows[j][HALF-(j-k)]
      if back > 0: rows[i][HALF-back] = value / rows[j][HALF]
      elif value <= 0.0: return false
      else: rows[i][HALF] = sqrt(value)
  for i in 0..rows.high:
    for back in 1..min(i, HALF): right[i] -= rows[i][HALF-back] * right[i-back]
    right[i] = right[i] / rows[i][HALF]
  for i in countdown(rows.high, 0):
    for ahead in 1..min(rows.high - i, HALF): right[i] -= rows[i+ahead][HALF-ahead] * right[i+ahead]
    right[i] = right[i] / rows[i][HALF]
  true


func bent(cameras: openArray[Camera], i: int): Motion =
  ## Measure how far camera bends off even way at moment, against ones before and after it.
  let
    step = cameras[i+1].at + cameras[i-1].at - cameras[i].at * 2.0
    turn = cameras[i+1].turnFrom(cameras[i]) - cameras[i].turnFrom(cameras[i-1])
  [step.x, step.y, step.z, turn.x, turn.y, turn.z]


func cost(cameras: openArray[Camera]; looks: seq[seq[Look]]; firm: Motion): float =
  ## Weigh whole path: how far sights pass by, and how far hand that films jerks.
  for i in 0..cameras.high:
    result += cameras[i].cost(looks[i])
    if i in 1..<cameras.high:
      let bend = cameras.bent(i)
      for k in 0..5: result += firm[k] * bend[k]^2


func settled(start: seq[Camera]; looks: seq[seq[Look]]; firm: Motion; rounds: int): seq[Camera] =
  ## Move whole path to nearest one along which sights pass parts by least.
  ##   Linear in moments.
  result = start
  var damping = 1e-3
  for _ in 1..rounds:
    # Gather how looks press at each moment, and how each hangs on ones beside it.
    var
      rows = newSeq[array[HALF + 1, float]](6 * result.len)
      right = newSeq[float](6 * result.len)
    for i in 0..result.high:
      let pressure = result[i].pressed(looks[i])
      for a in 0..5:
        right[6*i+a] -= pressure.pushes[a]
        for b in 0..a: rows[6*i+a][HALF-(a-b)] += pressure.gives[a][b]
    for i in 1..<result.high:
      let bend = result.bent(i)
      const shares = [1.0, -2.0, 1.0]
      for k in 0..5:
        for a in 0..2:
          right[6*(i-1+a)+k] -= firm[k] * shares[a] * bend[k]
          for b in 0..a: rows[6*(i-1+a)+k][HALF-6*(a-b)] += firm[k] * shares[a] * shares[b]

    # Step where that leads, and shorter each time that it leads to worse.
    let cost = result.cost(looks, firm)
    var is_done = true
    for _ in 1..DAMPINGS_MOST:
      var
        (held, steps) = (rows, right)
        next = result
      for row in held.mitems: row[HALF] = row[HALF] * (1.0 + damping) + 1e-6
      if held.solved(steps):
        for i, camera in next.mpairs:
          var motion: Motion
          for k in 0..5: motion[k] = steps[6*i+k]
          camera = camera.moved(motion)
        let gain = cost - next.cost(looks, firm)
        if gain > 0.0:
          is_done = gain < GAIN_LEAST * float(result.len)
          (result, damping) = (next, 0.2 * damping)
          break
      damping = max(1e-4, damping) * 6.0
    if is_done: return


func clearest(looks: seq[seq[Look]]): Option[int] =
  ## Find where moments begin that show most of couple, or none where all show too little.
  var most = 0.0
  for i in 0..looks.len - MOMENTS_FIRST:
    var sure = 0.0
    for k in i ..< i + MOMENTS_FIRST: sure += looks[k].sure
    if sure > most: (result, most) = (some(i), sure)
  if most < SURE_LEAST * MOMENTS_FIRST: result = none(int)


func begun(looks: openArray[seq[Look]]; focal, aspect: float): Camera =
  ## Find where camera stood during some moments, as if it had stood still.
  ##   Tries places all round couple, since wrong side of it can draw bodies nearly as well.
  var
    first: seq[Look]
    middle: Vector
    least = Inf
  for here in looks: first.add here
  for look in first: middle = middle + look.place * (1.0 / float(first.len))
  for bearing in 0..<BEARINGS:
    let angle = TAU * float(bearing) / BEARINGS
    var start = initCamera(
      (middle.x + FAR_FIRST * cos(angle), middle.y + FAR_FIRST * sin(angle), HIGH_FIRST),
      middle, 1.0, aspect)
    start.focal = focal
    let
      camera = @[start].settled(@[first], default(Motion), ROUNDS_ALONE)[0]
      cost = camera.cost(first)
    if cost < least: (result, least) = (camera, cost)


func followed(looks: seq[seq[Look]]; first: Camera, begin: int): seq[Camera] =
  ## Follow camera from moment to moment, ahead and back from one where it is known.
  ##   Moment that shows too little keeps camera of one beside it, until whole path settles.
  result = newSeq[Camera](looks.len)
  template follow(i: int; before: Camera) =
    ## Settle one moment, off camera of moment that was followed before it.
    result[i] = if looks[i].sure < SURE_LEAST: before
                else: @[before].settled(@[looks[i]], default(Motion), ROUNDS_ALONE)[0]
  follow(begin, first)
  for i in begin + 1 .. looks.high: follow(i, result[i-1])
  for i in countdown(begin - 1, 0): follow(i, result[i+1])


func toPath(cameras: seq[Camera], looks: seq[seq[Look]]): Path =
  ## Measure how well picture fits cameras, at each moment and over all.
  var sure = 0.0
  for i, camera in cameras:
    var fit = 0.0
    for look in looks[i]: fit += camera.missed(look).weight
    let here = looks[i].sure
    result.fits.add (if here > 0.0: fit / here else: 0.0)
    result.fit += fit
    sure += here
  result.fit /= sure
  result.cameras = cameras


func pathed*[P](
  spots: openArray[array[P, Sighting]]; places: openArray[Row[P, 3]]; focal, aspect, step: float
): Option[Path] =
  ## Find camera at each moment, off spots of parts that stand at known places.
  ##   Moments of both are same ones, so many seconds apart. Focal is in heights of picture.
  ##   None where no ten moments in row show enough parts, on mean: nothing tells where to begin.
  ##   None as well where picture hardly fits path that was found, as one held upside down.
  doAssert spots.len == places.len, &"Each moment must have both; got `{spots.len}` spots."
  doAssert focal > 0.0 and focal < Inf, &"Focal must be some length; got `{focal}`."
  doAssert aspect > 0.0 and aspect < Inf, &"Picture must be some shape; got `{aspect}`."
  doAssert step > 0.0 and step < Inf, &"Moments must stand apart; got `{step}` s."
  var looks = newSeq[seq[Look]](spots.len)
  for i in 0..<spots.len:
    for part in P:
      let spot = spots[i][part]
      if spot.chance == 0.0 or places[i][part].isNone: continue  # Exact: default saw nothing.
      doAssert spot.chance in 0.0..1.0, &"Sighting must have chance; got `{spot.chance}`."
      doAssert abs(spot.across) < Inf and abs(spot.down) < Inf,
        &"Sighting must be numbers; got `{spot}`."
      let value = places[i][part].get.value
      for number in value:
        doAssert abs(number) < Inf, &"Place must be numbers; got `{value}`."
      looks[i].add Look(
        place: (float(value[0]), float(value[1]), float(value[2])), spot: spot)

  # Begin where picture shows most, follow camera from there, then settle whole path at once.
  let begin = looks.clearest
  if begin.isNone: return
  let
    first = looks[begin.get ..< begin.get + MOMENTS_FIRST].begun(focal, aspect)
    push = 1.0 / (PUSH * step^2)^2
    swing = 1.0 / (SWING * step^2)^2
    firm: Motion = [push, push, push, swing, swing, swing]
    path = looks.followed(first, begin.get).settled(looks, firm, ROUNDS_ALL).toPath(looks)
  if path.fit >= FIT_LEAST: some(path) else: none(Path)


func pathed*[P](
  spots: openArray[array[P, Sighting]]; places: openArray[Row[P, 3]]; others: array[P, P];
  focal, aspect, step: float
): Option[Path] =
  ## Find camera as above, also where reader took each dancer for other one all through film.
  ##   `others` gives same part of other dancer. Both namings are tried, and better one stays.
  ##   None where picture fits both alike, since camera then stands on either side of couple.
  ##   Cost: twice time of path whose names are sure.
  var swapped = newSeq[array[P, Sighting]](spots.len)
  for i in 0..<spots.len:
    for part in P: swapped[i][others[part]] = spots[i][part]
  let named = spots.pathed(places, focal, aspect, step)
  result = swapped.pathed(places, focal, aspect, step)
  if result.isNone: return named
  result.get.is_swapped = true
  if named.isNone: return
  let gain = result.get.fit - named.get.fit
  if gain < MARGIN_SWAP: result = if gain < -MARGIN_SWAP: named else: none(Path)


func sight*(camera: Camera, spot: Sighting): Sight =
  ## Read line on which camera saw part, as window of all sources takes it.
  let way = camera.ahead * camera.focal + camera.right * spot.across - camera.up * spot.down
  Sight(at: camera.at, chance: spot.chance, way: way.unit.get)  # Guarded: focal is some length.

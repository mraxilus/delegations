## Find marks of room again in pictures that lost them, once it is known where phone stood.
##
##   |----------|------------------------------------------------------------------------|
##   | Code     | Meaning                                                                |
##   |----------|------------------------------------------------------------------------|
##   | joined   | marks of one film that are marks of other film, by how they look, and  |
##   |          |   how films are turned to each other                                   |
##   | refound  | each mark in each picture that should show it                          |
##   | tied     | which moments share no marks with rest                                 |
##   |----------|------------------------------------------------------------------------|
##
##   Film counts as two where its lens changes, and marks are found through each lens.
##     Lens that sees twice as wide draws mark at half its size, so patch is read that much wider.
##   Follower loses mark as soon as something hides it, and numbers it anew when it is back.
##     So each mark is held for short time, by looks from nearly one place, and its depth is poor.
##     Path that is known says where each mark falls in every picture, so it is looked for there.
##   Between two films chip alone carries phone, and may put it half metre off within seconds.
##     So films are joined by how marks look, and not by where they should fall.
##     Look is told by slopes round mark, in sixteen squares and eight ways (Lowe's SIFT).
##       It is read upright, since chip says which way is up, and at one size of angle.
##   Pattern of floor or door repeats, so likeness of two marks joins nothing by itself.
##     Picture is placed among marks of other film first, by marks that agree on one place.
##     Chip tells turn of phone for some seconds. Two marks then give place, and rest vote on it.
##     Past that it tells upright alone, so two marks give place and heading (`stances`).
##     Pair joins once two pictures or more voted for it.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, random, sequtils, tables]

import ./[axes, equations, greys, rooms]


type  #  Define how mark looks.
  Face = array[128, float32]  ## Define slopes round mark: 16 squares, each 8 ways; one long.

  Gist = array[16, float32]
    ## Define face in few numbers: how far it goes along directions in which faces differ most, and
    ##     how long what is left of it is, which comes last.

  Seen = object  ## Define one mark as one picture shows it.
    mark: int
    face: Face

  Pair = object  ## Define ray of one picture, and mark of other film that looks like what it hits.
    ray: Vector  ## Hold way in room, one long.
    mark: int

  Stance = tuple[place: Vector, turn: Axes]
    ## Define from where picture of one film was taken among marks of other one, and how far it is
    ##     turned from what its own film says.

  Ballot = object  ## Define what one picture says of one other film.
    turn: Axes  ## Hold how far its own film is turned from that one.
    pairs: seq[(int, int)]  ## Hold marks that are one, lesser number first.

  Joints* = object  ## Define how films are joined.
    names*: Table[int, int]  ## Hold number of mark in later film, and of same one in earlier film.
    turns*: seq[Axes]  ## Hold how each film is to be turned, so that all stand as first one.

  Start = object  ## Define look from which mark is followed into other pictures.
    look: Look
    off: Spot  ## Hold how far it lies off where mark should fall.

  Guess = object  ## Define where mark should fall in picture, and how much larger it was at start.
    larger: float32
    spot: Spot

const  #  Set how looks are compared.
  SQUARES = 4  ## Split what lies round mark into so many squares each way.
  WAYS = 8
  STEPS_SQUARE = 5  ## Read each square at so many places each way.
  ANGLE = 0.105  ## Let all squares together span so many radians: 144 points of full film.
  FACES_MOST = 4  ## Keep so many faces of each mark, from pictures that lie well apart.
  CLEAR = 0.8  ## Ask next best mark to look less alike, by this share of distance.
  LANES = 8  ## Add up so many sums side by side, which processor then takes at once.
  SAMPLES = 2000  ## Learn directions of gist off so many faces.
  SETTLES = 8  ## Turn directions so many times towards those in which faces differ most.
  AT_ONCE = 512  ## Compare so many gists at once with all marks of picture: 32 KB of them.
  ROUNDED = 1e-4'f32  ## Let sums of likeness be off by so much, since each number is rounded.

const  #  Set how picture is placed among marks of other film.
  TRIES = 400  ## Try so many pairs of marks for place.
  MISS_MOST = 0.012
    ## Count mark as agreeing within so many radians: chip may have phone half degree off.
  NEAR_LEAST = 0.05  ## Take no mark nearer than so many metres, or behind camera.
  VOTES_LEAST = 15
    ## Ask so many marks to agree on place of picture, and two reels to share as many (`tied`).
  SHARE_LEAST = 0.3  ## Ask such share of all marks that looked alike to agree.
  AWAY_MOST = 1.5  ## Take no place further off than this from where chip has it, in metres.
  PICTURES_LEAST = 2  ## Ask so many pictures to vote for pair.
  PICTURES_MOST = 8
    ## Place up to twice so many pictures of each film, spread over it. Time grows with square of
    ##     films: with 32, drawn night of 12 films took 288 s, and takes 221 s here.

const  #  Set how picture is placed that chip did not carry from other film.
  RISE_LEAST = 0.05  ## Ask one of two rays to rise or fall by so much: height alone ties them.
  STEPS_STANCE = 5  ## Move place and heading so many times towards best ones.
  TURN_SAME = 0.02  ## Let pictures part by so many radians in how they have film turned.

const  #  Set how marks are looked for in pictures.
  FAR = 25.0 / 1920.0  ## Look no further than this from where mark should fall.
  EDGE = 12.0 / 1920.0  ## Look no nearer than this to edge.
  ALIKE_LEAST = 0.85'f32  ## Ask patch to look so much like its own first picture.
  FIT_MOST = 6.0 / 1920.0  ## Take as first picture only one whose look misses by less.
  SIZES = 3  ## Slide through so many sizes: guess is near by now.
  APART_TRIED = 7919
    ## Try marks so many numbers apart, since ones that stand side by side have numbers in row.
    ##   It is prime, so each mark comes once where their count is no multiple of it.



#[ Films Joined ]#

func upright(room: Room, look: Look): tuple[across, down: Spot] =
  ## Say which way level right and down run in picture of look.
  ##   Camera that looks straight up or down shows no upright, so its own rows serve.
  let
    camera = room.moments[look.moment].axes * look.camera
    down = camera.inward((0.0, 0.0, -1.0))
    long = hypot(down.x, down.y)
  if long < 0.1: return (Spot(x: 1), Spot(y: 1))
  let (x, y) = (float32(down.x / long), float32(down.y / long))
  (Spot(x: y, y: -x), Spot(x: x, y: y))


func face(grey: Grey; at: Spot; across, down: Spot; reach: float32): Face =
  ## Read slopes round spot, which reach so many points to each side.
  let step = 2'f32 * reach / float32(SQUARES * STEPS_SQUARE)
  for i in 0..<SQUARES * STEPS_SQUARE:
    for j in 0..<SQUARES * STEPS_SQUARE:
      let
        (u, v) = ((float32(j) + 0.5'f32) * step - reach, (float32(i) + 0.5'f32) * step - reach)
        spot = at + across * u + down * v
        slope_across = grey.shade(spot + across * step) - grey.shade(spot - across * step)
        slope_down = grey.shade(spot + down * step) - grey.shade(spot - down * step)
        strength = sqrt(slope_across * slope_across + slope_down * slope_down)
      if strength < 1e-3'f32: continue
      let
        way = float32(arctan2(slope_down, slope_across) / TAU + 1.0) * WAYS
        near = exp(-0.5'f32 * (u * u + v * v) / (reach * reach))
        # Share slope between two squares each way, and between two ways.
        (x, y) = (float32(j) / STEPS_SQUARE + 0.1'f32 - 0.5'f32,
          float32(i) / STEPS_SQUARE + 0.1'f32 - 0.5'f32)
        (left, top, first) = (int(floor(x)), int(floor(y)), int(floor(way)))
      for (row, share_row) in [(top, 1'f32 - (y - float32(top))), (top + 1, y - float32(top))]:
        if row notin 0..<SQUARES: continue
        for (column, share_column) in
            [(left, 1'f32 - (x - float32(left))), (left + 1, x - float32(left))]:
          if column notin 0..<SQUARES: continue
          let share = strength * near * share_row * share_column
          for (turn, share_turn) in
              [(first, 1'f32 - (way - float32(first))), (first + 1, way - float32(first))]:
            result[(row * SQUARES + column) * WAYS + turn mod WAYS] += share * share_turn

  # Take root of each share, so that few strong slopes do not outweigh all others.
  var whole = 0'f32
  for value in result: whole += value
  if whole <= 0'f32: return
  for value in result.mitems: value = sqrt(value / whole)


func product(a, b: openArray[float32]): float32 {.inline.} =
  ## Add up products of numbers that stand side by side; `LANES` shares out their count.
  ##   Long film asks this billions of times, and sums that run side by side take two fifths as long
  ##       as one sum (measured 2027-01-01, on x86).
  var sums: array[LANES, float32]
  for i in countup(0, a.high, LANES):
    for k in 0..<LANES: sums[k] += a[i+k] * b[i+k]
  for sum in sums: result += sum


func directions(faces: openArray[Seen]): seq[Face] =
  ## Find directions, square to each other, in which faces differ most (power iteration).
  ##   Likeness is bound by any directions (`gist`), so these need not be exact.
  let every = max(faces.len div SAMPLES, 1)
  for i in 0..<min(Gist.high, faces.len): result.add faces[i*every].face
  for _ in 1..SETTLES:
    # Turn each towards faces that lie along it.
    var turned = newSeq[Face](result.len)
    for i in countup(0, faces.high, every):
      for k, direction in result:
        let share = product(direction, faces[i].face)
        for n in 0..<Face.len: turned[k][n] += share * faces[i].face[n]

    # Set each square to those before it, and make it one long.
    for k in 0..turned.high:
      for before in 0..<k:
        let share = product(turned[k], turned[before])
        for n in 0..<Face.len: turned[k][n] -= share * turned[before][n]
      let long = sqrt(product(turned[k], turned[k]))
      for n in 0..<Face.len:
        turned[k][n] = if long > ROUNDED: turned[k][n] / long else: 0'f32
    result = turned


func gist(face: Face, directions: seq[Face]): Gist =
  ## Say face in few numbers.
  ##   Two faces are never more alike than product of their gists is large (Cauchy and Schwarz).
  var left = product(face, face)
  for k, direction in directions:
    result[k] = product(face, direction)
    left -= result[k] * result[k]
  result[^1] = sqrt(max(left, 0'f32))


func isOpen(asked, other: Gist; next: float32): bool {.inline.} =
  ## Say whether face could look more alike than next best one does, by its gist.
  product(asked, other) + ROUNDED > next


func nearest(
  asked: openArray[Seen]; faces: openArray[Seen]; gists: openArray[Gist]; directions: seq[Face]
): seq[tuple[mark: int, best, next: float32]] =
  ## Find mark that looks most like each one asked, how alike it is, and how alike next mark is.
  ##   Hot path: linear in faces, and in marks asked. Allocates nothing for each.
  ##     Only faces whose gist leaves it open are compared whole.
  var gists_asked: seq[Gist]
  for one in asked:
    gists_asked.add one.face.gist(directions)
    result.add (-1, -1'f32, -1'f32)
  for first in countup(0, faces.high, AT_ONCE):
    for i, found in result.mpairs:
      for k in first..min(first + AT_ONCE - 1, faces.high):
        if not isOpen(gists_asked[i], gists[k], found.next): continue
        let likeness = product(asked[i].face, faces[k].face)
        if likeness > found.best:
          if faces[k].mark != found.mark: found.next = found.best
          (found.best, found.mark) = (likeness, faces[k].mark)
        elif likeness > found.next and faces[k].mark != found.mark: found.next = likeness


func crossing(room: Room; pairs: openArray[Pair]; held: openArray[int]): Option[Vector] =
  ## Find place that lies nearest to lines through marks along their rays; none where all are one.
  var
    rows: array[3, Vector]
    right: Vector
  for i in held:
    let
      (ray, at) = (pairs[i].ray, room.marks[pairs[i].mark])
      # Take away what lies along ray, since depth of mark is not seen.
      across: array[3, Vector] = [
        AXES_ROOM[0] - ray * ray.x, AXES_ROOM[1] - ray * ray.y, AXES_ROOM[2] - ray * ray.z]
    for k in 0..2: rows[k] = rows[k] + across[k]
    right = right + (dot(across[0], at), dot(across[1], at), dot(across[2], at))
  let whole = dot(rows[0], cross(rows[1], rows[2]))
  if abs(whole) < 1e-6 * float(held.len): return
  some((cross(rows[1], rows[2]) * right.x + cross(rows[2], rows[0]) * right.y +
    cross(rows[0], rows[1]) * right.z) * (1.0 / whole))


func agreeing(room: Room; pairs: openArray[Pair]; stance: Stance): seq[int] =
  ## List pairs whose ray passes mark near enough, once picture is taken from there.
  for i, pair in pairs:
    let
      off = room.marks[pair.mark] - stance.place
      ray = stance.turn.outward(pair.ray)
      far = dot(off, ray)
    if far > NEAR_LEAST and norm(off - ray * far) < MISS_MOST * far: result.add i


func stances(room: Room; a, b: Pair): seq[Stance] =
  ## Find places and headings from which two rays hit their marks; upright of phone is known.
  ##   Rays and marks give two triangles, whose third side has one length and one rise.
  if abs(a.ray.z) < abs(b.ray.z): return room.stances(b, a)
  if abs(a.ray.z) < RISE_LEAST: return
  let
    side = room.marks[a.mark] - room.marks[b.mark]
    # Ray that rises or falls most is so long, by length of other one.
    (first, more) = (side.z / a.ray.z, b.ray.z / a.ray.z)
    along = dot(a.ray, b.ray)
    square = more * more + 1.0 - 2.0 * along * more
    half = first * more - along * first
    root = half * half - square * (first * first - dot(side, side))
  if square < 1e-9 or root < 0.0: return
  for sign in [-1.0, 1.0]:
    let
      far_b = (-half + sign * sqrt(root)) / square
      far_a = first + more * far_b
    if far_a < NEAR_LEAST or far_b < NEAR_LEAST: continue
    let
      own = a.ray * far_a - b.ray * far_b
      heading = arctan2(own.x * side.y - own.y * side.x, own.x * side.x + own.y * side.y)
      turn = toAxes((0.0, 0.0, heading))
    result.add (room.marks[a.mark] - turn.outward(a.ray * far_a), turn)


func settled(
  room: Room; pairs: openArray[Pair]; held: openArray[int]; stance: Stance
): Stance =
  ## Move place and heading to where rays pass marks most nearly.
  result = stance
  for _ in 1..STEPS_STANCE:
    var equations = initEquations([Standing()], 0)
    for i in held:
      let
        ray = result.turn.outward(pairs[i].ray)
        off = room.marks[pairs[i].mark] - result.place
        share = 1.0 / max(dot(off, ray), NEAR_LEAST)
        miss = cross(ray, off) * share
        by_heading = cross(cross(AXES_ROOM[2], ray), off) * share
      for way in AXES_ROOM:
        var slopes: array[4, tuple[at: int, slope: float]]
        for k in 0..2: slopes[k] = (k, dot(way, cross(AXES_ROOM[k], ray)) * share)
        slopes[3] = (3, dot(way, by_heading))
        equations.claim dot(way, miss), slopes
    for k in 4..<EACH + SHARED: equations.claim 0.0, [(k, 1.0)]  # Nothing else moves here.
    let step = equations.solved(0.0)
    if step.isNone: return
    template own: untyped = step.get.moments[0]
      ## Alias step that was found.
    result.place = result.place + (own[0], own[1], own[2])
    result.turn = toAxes((0.0, 0.0, own[3])) * result.turn


func placed(
  room: Room; moment: int; pairs: openArray[Pair]; is_carried: bool; random: var Rand
): tuple[votes: seq[int], stance: Stance] =
  ## Find place on which most pairs agree, and list those; none where too few do.
  ##   Where chip carried phone from other film, it says how phone is turned, and where within some
  ##       metres. Else it says alone which way is up.
  let eye = room.moments[moment].place
  result.stance = (eye, AXES_ROOM)
  if pairs.len < VOTES_LEAST: return
  for _ in 1..TRIES:
    let (a, b) = (random.rand(pairs.high), random.rand(pairs.high))
    if pairs[a].mark == pairs[b].mark: continue
    var stances: seq[Stance]
    if is_carried:
      let place = room.crossing(pairs, [a, b])
      if place.isSome and distance(place.get, eye) <= AWAY_MOST: stances.add (place.get, AXES_ROOM)
    else: stances = room.stances(pairs[a], pairs[b])
    for stance in stances:
      let votes = room.agreeing(pairs, stance)
      if votes.len > result.votes.len: result = (votes, stance)
  if result.votes.len < VOTES_LEAST: return (@[], result.stance)

  # Settle on all that agree, and ask again.
  if is_carried:
    let place = room.crossing(pairs, result.votes)
    if place.isNone or distance(place.get, eye) > AWAY_MOST: return (@[], result.stance)
    result.stance.place = place.get
  else: result.stance = room.settled(pairs, result.votes, result.stance)
  result.votes = room.agreeing(pairs, result.stance)
  if result.votes.len < VOTES_LEAST or float(result.votes.len) < SHARE_LEAST * float(pairs.len):
    result.votes.setLen 0


func stretches(room: Room, takes: openArray[Take]): seq[int] =
  ## Say of each film in which stretch it lies, through all of which chip carries phone.
  var count = 0
  for i, moment in room.moments:
    if i > 0 and not isCarried(room.moments[i-1], moment): inc count
    let film = takes[moment.take].reel
    while result.len <= film: result.add count


func elected(ballots: seq[Ballot]): tuple[turn: Axes, held: seq[int], count: int] =
  ## Find turn on which pictures of one film agree most, list those, and count their pairs.
  for a in ballots:
    var (held, count) = (newSeq[int](), 0)
    for i, b in ballots:
      if norm((a.turn.flipped * b.turn).toTurn) > TURN_SAME: continue
      held.add i
      count += b.pairs.len
    if count > result.count: result = (a.turn, held, count)


func turned(counts: seq[int]; turns: seq[Axes]; stretches: seq[int]): seq[Axes] =
  ## Turn each film as one that it shares most with, from first one on.
  ##   Both lists hold each film in each other one, film by film.
  ##   Film that shares nothing stands as other film of its stretch, since chip carried phone there.
  ##     Where that one shares nothing either, nothing says how it stands.
  let films = stretches.len
  for _ in 1..films: result.add AXES_ROOM
  var is_turned = newSeq[bool](films)
  is_turned[0] = true
  for _ in 1..<films:
    var (most, last, next) = (0, -1, -1)
    for a in 0..<films:
      for b in 0..<films:
        if not is_turned[a] or is_turned[b]: continue
        let count = max(counts[a*films+b], counts[b*films+a])
        if count > most: (most, last, next) = (count, a, b)
    if next < 0:
      for a in 0..<films:
        for b in 0..<films:
          if is_turned[a] and not is_turned[b] and stretches[a] == stretches[b]:
            (last, next) = (a, b)
      if next < 0: next = is_turned.find(false)
      else: result[next] = result[last]
    elif counts[next*films+last] == most: result[next] = result[last] * turns[next*films+last]
    else: result[next] = result[last] * turns[last*films+next].flipped
    is_turned[next] = true


func joined*(
  room: Room; looks: openArray[Look]; takes: openArray[Take]; pictures: openArray[Halvings]
): Joints =
  ## Say which marks of films are one, and how films are turned to each other.
  ##   Each moment has its picture beside it.
  # Read face of each mark in each picture that shows it.
  var
    seen: seq[seq[Seen]]
    rays: seq[seq[Vector]]
    film_by_mark = newSeq[int](room.marks.len)
  seen.setLen room.moments.len
  rays.setLen room.moments.len
  for look in looks:
    let
      ways = room.upright(look)
      reach = float32(0.5 * ANGLE * look.focal)
      # Read finer picture where lens is wide, so that places lie as far apart as points do.
      size = clamp(int(floor(log2(max(reach / 10'f32, 1'f32)))), 0,
        pictures[look.moment].high)
      share = 1'f32 / float32(1 shl size)
    seen[look.moment].add Seen(mark: look.mark, face: face(
      pictures[look.moment][size], look.spot * share, ways.across, ways.down, reach * share))
    let camera = look.turned * look.camera * toAxes(room.glasses[look.lens].lean)
    rays[look.moment].add room.moments[look.moment].axes.outward(camera.outward(
      room.straightened(look.lens, look.ray))).unit.get  # Guarded: it is one ahead.
    film_by_mark[look.mark] = takes[room.moments[look.moment].take].reel

  # Keep few faces of each mark, from pictures that lie apart.
  let
    stretches = room.stretches(takes)
    films = stretches.len
  var
    faces = newSeq[seq[Seen]](films)
    counts = newSeq[int](room.marks.len)
    passed = newSeq[int](room.marks.len)
  for look in looks: inc counts[look.mark]
  for list in seen:
    for one in list:
      let every = max(counts[one.mark] div FACES_MOST, 1)
      if passed[one.mark] mod every == 0: faces[film_by_mark[one.mark]].add one
      inc passed[one.mark]

  # Place each picture among marks of each other film, and let marks that agree vote.
  var
    directions = newSeq[seq[Face]](films)
    gists = newSeq[seq[Gist]](films)
  for film, list in faces:
    directions[film] = list.directions
    for one in list: gists[film].add one.face.gist(directions[film])
  var
    random = initRand(1)
    ballots = newSeq[seq[Ballot]](films * films)  # Hold each film in each other one.
    (shown, came) = (newSeq[int](films), newSeq[int](films))  # Count pictures of each film.
  for moment, list in seen:
    if list.len > 0: inc shown[takes[room.moments[moment].take].reel]
  for moment, list in seen:
    if list.len == 0: continue
    let own = takes[room.moments[moment].take].reel
    inc came[own]
    if came[own] mod max(shown[own] div PICTURES_MOST, 1) != 0: continue
    for film in 0..<films:
      if film == own: continue
      var
        pairs: seq[Pair]
        marks: seq[int]
      for i, found in list.nearest(faces[film], gists[film], directions[film]):
        if found.best < 0'f32: continue
        if sqrt(max(1'f32 - found.best, 0'f32)) <
            float32(CLEAR) * sqrt(max(1'f32 - found.next, 0'f32)):
          pairs.add Pair(ray: rays[moment][i], mark: found.mark)
          marks.add list[i].mark
      let (held, stance) = room.placed(moment, pairs, stretches[own] == stretches[film], random)
      if held.len == 0: continue
      var ballot = Ballot(turn: stance.turn)
      for i in held: ballot.pairs.add (min(marks[i], pairs[i].mark), max(marks[i], pairs[i].mark))
      ballots[own*films+film].add ballot

  # Count votes of pictures that have film turned alike, where that agrees with all other films.
  var
    votes: CountTable[(int, int)]
    shared = newSeq[int](films * films)
    turns = newSeq[Axes](films * films)
    held = newSeq[seq[int]](films * films)
  for i, list in ballots: (turns[i], held[i], shared[i]) = list.elected
  result.turns = turned(shared, turns, stretches)
  for i, list in ballots:
    let turn = result.turns[i mod films].flipped * result.turns[i div films]
    if norm((turn.flipped * turns[i]).toTurn) > TURN_SAME: continue
    for k in held[i]:
      for pair in list[k].pairs: votes.inc pair

  # Join pairs with most votes first. No mark is two marks of one film.
  var
    heads = newSeq[int](room.marks.len)
    members = newSeq[seq[int]](room.marks.len)
  for i in 0..heads.high:
    heads[i] = i
    members[i] = @[film_by_mark[i]]
  func head(heads: seq[int], i: int): int =
    ## Find mark that stands for all that are joined with this one.
    result = i
    while heads[result] != result: result = heads[result]
  var order: seq[tuple[votes: int, pair: (int, int)]]
  for pair, count in votes:
    if count >= PICTURES_LEAST: order.add (-count, pair)
  order.sort
  for (_, pair) in order:
    let (a, b) = (heads.head(pair[0]), heads.head(pair[1]))
    if a == b or members[a].anyIt(it in members[b]): continue
    let (first, last) = (min(a, b), max(a, b))
    heads[last] = first
    members[first].add members[last]
  for i in 0..heads.high:
    let first = heads.head(i)
    if first != i: result.names[room.names[i]] = room.names[first]



#[ Marks Found Again ]#

func guessed(
  room: Room; takes: openArray[Take]; felt: Felt; start: Start; moment, mark: int; height: float
): Option[Guess] =
  ## Say where mark should fall in picture of moment; none where it lies behind camera there.
  let should = room.spotted(takes, felt, moment, mark, height)
  if should.isNone: return
  let larger = float32(start.look.focal / takes[room.moments[moment].take].focal)
  some(Guess(larger: larger, spot: should.get + start.off * (1'f32 / larger)))


func found(
  room: Room; takes: openArray[Take]; pictures: openArray[Halvings]; felt: Felt; start: Start;
  guess: Guess; moment, mark: int; edge: float32
): Option[Look] =
  ## Look for mark where it should fall in picture of moment, and keep what looks like its start.
  template first: untyped = pictures[start.look.moment]
    ## Alias picture that shows mark best.
  template picture: untyped = pictures[moment]
    ## Alias picture in which it is looked for.
  let
    spot = first.followed(picture, start.look.spot, guess.spot, guess.larger)
    width = float32(picture[0].width)
  if spot.isNone or norm(spot.get - guess.spot) > float32(FAR) * width or
      not picture[0].isWithin(spot.get, edge): return
  if likeness(first, picture, start.look.spot, spot.get, guess.larger) < ALIKE_LEAST: return
  some(room.lookAt(takes, felt, moment, mark, spot.get, float(picture[0].height)))


func refound*(
  room: Room; looks: openArray[Look]; takes: openArray[Take]; pictures: openArray[Halvings];
  felt: Felt
): seq[Look] =
  ## Look for each mark in pictures that should show it, from picture that shows it best.
  ##   That is one with least blur among those whose look fits.
  ##   Each mark is looked for in some of them (`LOOKS_MARK`), then each picture that few marks
  ##       were found in is asked for more (`LOOKS_PICTURE`).
  ##   Marks keep their place in room, so looks hold for it as it stands.
  let
    (width, height) = (float(pictures[0][0].width), float(pictures[0][0].height))
    edge = float32(EDGE * width)
    views = room.views(takes, width, height)
  var
    best = newSeq[int](room.marks.len)
    blurs = newSeq[float](room.marks.len)
    starts = newSeq[Option[Start]](room.marks.len)
  for i in 0..best.high: (best[i], blurs[i]) = (-1, Inf)  # Local alone, and never handed out.
  for i, look in looks:
    let miss = room.missed(look)
    if miss.isNone or hypot(miss.get.across, miss.get.down) > FIT_MOST * width: continue
    let blur = norm(look.spin) * takes[room.moments[look.moment].take].exposure * look.focal
    if blur < blurs[look.mark]: (best[look.mark], blurs[look.mark]) = (i, blur)
  for mark, i in best:
    if i < 0: continue
    let should = room.spotted(takes, felt, looks[i].moment, mark, height)
    if should.isSome: starts[mark] = some(Start(look: looks[i], off: looks[i].spot - should.get))

  # Follow each mark from its best picture into others that should show it.
  #   Hot path: runs once for each mark and each moment, millions of times in long film.
  var
    counts = newSeq[int](views.len)  # Count marks that were found in each picture.
    tried = newSeq[bool](views.len * room.marks.len)
  for mark, start in starts:
    if start.isNone: continue
    result.add start.get.look
    inc counts[start.get.look.moment]
    tried[mark*views.len+start.get.look.moment] = true
    var guesses: seq[tuple[moment: int, guess: Guess]]
    for moment, view in views:
      if moment == start.get.look.moment or not view.isHolding(room.marks[mark]): continue
      let guess = room.guessed(takes, felt, start.get, moment, mark, height)
      if guess.isSome and pictures[moment][0].isWithin(guess.get.spot, edge):
        guesses.add (moment, guess.get)

    # Pass over pictures in turn, from another one for each mark, so that each picture has some.
    let every = max(guesses.len div LOOKS_MARK, 1)
    for i in countup(mark mod every, guesses.high, every):
      let
        (moment, guess) = guesses[i]
        look = room.found(takes, pictures, felt, start.get, guess, moment, mark, edge)
      tried[mark*views.len+moment] = true
      if look.isNone: continue
      result.add look.get
      inc counts[moment]

  # Ask each picture that has few for more, by marks that come from all over room.
  for moment, view in views:
    for i in 0..room.marks.high:
      if counts[moment] >= LOOKS_PICTURE: break
      let
        mark = (i * APART_TRIED + moment) mod room.marks.len
        start = starts[mark]
      if start.isNone or tried[mark*views.len+moment] or not view.isHolding(room.marks[mark]):
        continue
      let guess = room.guessed(takes, felt, start.get, moment, mark, height)
      if guess.isNone or not pictures[moment][0].isWithin(guess.get.spot, edge): continue
      let look = room.found(takes, pictures, felt, start.get, guess.get, moment, mark, edge)
      if look.isNone: continue
      result.add look.get
      inc counts[moment]


func tied*(room: Room; looks: openArray[Look]; takes: openArray[Take]): Room =
  ## Say which moments are loose: those of reels that share too few marks with largest part.
  ##   Chip alone then says where such reel stands, and drifts for as long as it carries phone.
  ##     Once that is longer than `CARRIED_MOST`, nothing says it.
  result = room
  var reels = 0
  for moment in room.moments: reels = max(reels, takes[moment.take].reel + 1)
  var
    shared = newSeq[int](reels * reels)
    sizes = newSeq[int](reels)
    seen_by_mark = newSeq[seq[int]](room.marks.len)
  for look in looks:
    let reel = takes[room.moments[look.moment].take].reel
    inc sizes[reel]
    if reel notin seen_by_mark[look.mark]: seen_by_mark[look.mark].add reel
  for list in seen_by_mark:
    for a in list:
      for b in list: inc shared[a*reels+b]

  # Grow part from each reel, and keep largest.
  var
    best: seq[bool]
    most = 0
  for first in 0..<reels:
    var
      part = newSeq[bool](reels)
      queue = @[first]
      size = 0
    part[first] = true
    while queue.len > 0:
      let reel = queue.pop
      size += sizes[reel]
      for other in 0..<reels:
        if part[other] or shared[reel*reels+other] < VOTES_LEAST: continue
        part[other] = true
        queue.add other
    if size > most: (best, most) = (part, size)
  result.loose.setLen 0
  for moment in room.moments: result.loose.add not best[takes[moment.take].reel]

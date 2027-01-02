## Say through which lens camera of phone took each picture of its films, and when each row saw.
##
##   |----------|------------------------------------------------------------------------|
##   | Code     | Meaning                                                                |
##   |----------|------------------------------------------------------------------------|
##   | Take     | how camera took one picture: when, for how long, and through what lens |
##   | told     | how each lens bends and where it sits, as far as phone tells           |
##   | takes    | take of each picture of recording that camera told something of        |
##   | seenAt   | moment at which row of picture saw                                     |
##   | middleAt | where lens looked at moment, in points of picture                      |
##   | toRay    | way in which spot of picture lies, in axes of camera                   |
##   | mounted  | axes of camera in those of phone                                       |
##   |----------|------------------------------------------------------------------------|
##
##   Phone tells lens in points of its chip, so film is laid on chip first.
##     Film is as wide as chip or as high, whichever it fills first, and cut evenly about middle.
##   Phone holds lens still against hand by sliding it, so where lens looks moves within picture.
##     It tells that place for middle of time for which picture saw, and row takes it at its own.
##   Chip reads its rows one after other, so row at bottom sees later than row at top.
##     Phone that turns by 60 degrees each second turns by half degree meanwhile.
##   Wide lens has chip of its own, which phone says nothing of.
##     Middle of that chip is where its lens looks on mean, as it is for main one within 1%.
##     Cost: focal of such lens may be off by some hundredths, so who solves for room lets it give.
##   Lens, zoom, focus, exposure and pace are read for each picture, since hand that films may
##       change any of them at any moment.
##     Lens is told by its focal length in millimetres.
##   App before version 13 noted zoom that it had asked for, and picture follows some time later.
##     Phone leaves wide lens by zooming it first, and noted zoom of main lens meanwhile.
##       On first real recording, 6 of such 13 pictures were not zoomed yet, and 7 were, by two.
##     Nothing tells which, so picture through wide lens is left out where main lens could give it.
##     Cost: app of version 13 notes zoom that picture has, and loses such pictures too.
##   Axes of camera run right, down and ahead through picture as film stores it, unturned.

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, parseutils, sequtils, strutils]

import ./[axes, greys, transcripts]
from ../src/dance_ontology/measure import Radians

export axes, greys


type  #  Define how camera took picture.
  Size* = tuple[width, height: int]  ## Define size of picture, in its points.

  Lens* = range[0..3]
    ## Define lens of phone, numbered as they first come: no phone has more at its back.

  Glass* = object  ## Define what one lens of phone adds of its own.
    place*: Vector  ## Hold where it sits in phone, off motion chip: right, up, and out of screen.
    lean*: Vector  ## Hold turn of its camera off axes that phone gives it.
    longer*: float  ## Hold by which share its focal is longer than told.
    bends*: array[3, float]
      ## Hold how it bends: share by which it throws mark out, for square of how far off middle
      ##     it lies, and for that to second and to third.

  Told* = object  ## Define what is known of lens before its film is read, and how far off that is.
    glass*: Glass
    off_place*, off_longer*, off_bends*, off_bend_last*: float

  Take* = object  ## Define how camera took one picture. Moments are seconds of session.
    picture*: int  ## Hold its place among pictures of recording.
    film*: int
    reel*: int  ## Count changes of film and of lens before it: pictures of one reel look alike.
    at*: float  ## Hold moment at which first row of chip began to see.
    exposure*: float  ## Hold how long each row saw, in seconds.
    skew*: float  ## Hold how much later row past last one of chip saw than first.
    rows*: float  ## Hold how many rows of film chip would fill, with those that film leaves out.
    lens*: Lens
    is_main*: bool  ## Say whether lens is main one of phone, whose chip it tells of.
    length*: float  ## Hold focal length of lens in millimetres, by which phone names it.
    camera*: Axes  ## Hold how camera stood in phone.
    turned*: Radians  ## Hold how far its pictures turn clockwise to stand upright.
    focal*: float  ## Hold how far picture lies from lens, in points of film.
    middle*: tuple[x, y: float]  ## Hold where lens looks at middle of exposure.


const
  FACT_CHIP = "sensor points"  ## Name fact that tells size of chip, as `Rect(0, 0 - 4000, 3000)`.
  FACT_BENDS = "bends of lens "  ## Name fact that tells how lens bends; its length comes after.
  FACT_PLACE = "place of lens "  ## Name fact that tells where it sits: from what, and three metres.
  LENS_PLACE: Vector = (0.02, 0.05, -0.005)
    ## Take lens to sit there where phone tells nothing. Expected, and unmeasured.
    ##   One short film cannot tell it either: drawn rooms gave it back 3 cm off.
    ##     Cost: first real room came out 2% too small.
  ZOOM_MOST* = 0.2  ## Take pictures as of one lens where focal differs by less than this.
  NUMBERS_NONE = {fcNan, fcInf, fcNegInf}  ## Name what stands in place of number.
  APART_FOCAL = 0.05  ## Take focal lengths within so many millimetres as one lens.


func chip(recording: Recording): Option[tuple[width, height: float]] =
  ## Read size of chip of main lens; none where phone told none.
  for fact in recording.facts:
    if fact.name != FACT_CHIP: continue
    var
      numbers: seq[int]
      at = 0
    while at < fact.value.len:
      var number = 0
      let taken = fact.value.parseInt(number, at)
      if taken > 0: numbers.add number
      at += max(taken, 1)
    if numbers.len < 2: continue
    # Rectangle ends with its right and bottom edge, and `-` before right one is no sign.
    let (width, height) = (abs(numbers[^2]), abs(numbers[^1]))
    if width > 0 and height > 0: return some((float(width), float(height)))


func numbers(text: string): seq[float] =
  ## Read numbers of list that commas part; empty where one of them is no number.
  var at = 0
  while at < text.len:
    var number = 0.0
    let taken = text.parseFloat(number, at)
    if taken == 0 or not (abs(number) < Inf): return @[]
    result.add number
    at += taken
    at += text.skipWhile({',', ' '}, at)


func told*(recording: Recording; takes: openArray[Take]): array[Lens, Told] =
  ## Say how each lens bends and where it sits, and how far off that may be.
  ##   Focal comes in points of chip, so lens whose chip phone leaves out is told less well.
  ##   Lens that nobody knows may bend by 0.05, since first real one bends by 0.07.
  for lens in Lens.low..Lens.high:
    result[lens] = Told(
      glass: Glass(place: LENS_PLACE), off_place: 0.03,
      off_longer: 0.02, off_bends: 0.05, off_bend_last: 1e-4)
  for take in takes:
    if take.is_main: result[take.lens].off_longer = 0.005
  for fact in recording.facts:
    let name = if fact.name.startsWith(FACT_BENDS): FACT_BENDS else: FACT_PLACE
    var length = 0.0
    if not fact.name.startsWith(name) or fact.name.parseFloat(length, name.len) == 0: continue
    let numbers = fact.value.numbers
    for take in takes:
      if abs(take.length - length) > APART_FOCAL: continue
      template lens: untyped = result[take.lens]
        ## Alias what is known of lens.
      if name == FACT_BENDS and numbers.len >= 3:
        lens.glass.bends = [numbers[0], numbers[1], numbers[2]]
        (lens.off_bends, lens.off_bend_last) = (0.005, 0.005)
      elif name == FACT_PLACE and numbers.len == 4:
        let place: Vector = (numbers[1], numbers[2], numbers[3])
        # Phone counts place from its main camera, from its gyroscope, or from nothing.
        #   Nobody knows where main camera sits, so place off it is no surer than that.
        case int(numbers[0])
        of 0: lens.glass.place = LENS_PLACE + place
        of 1: (lens.glass.place, lens.off_place) = (place, 0.002)
        else: discard
      break


func median*(numbers: openArray[float]): float =
  ## Get middle of numbers, higher one of two; caller gives one at least.
  doAssert numbers.len > 0, "Median must have numbers to stand among."
  var sorted = @numbers
  sorted.sort
  sorted[sorted.len div 2]


func mounted*(film: Film): Axes =
  ## Say how camera at back stands in phone: its right, down and ahead, in axes of Android.
  ##   Android runs right and up along screen, and out of it.
  ##   Film stands upright once its pictures are turned clockwise, and phone was held turned too.
  let
    (held, turn) = (degToRad(float(film.held)), degToRad(float(film.turn)))
    right: Vector = (cos(held), sin(held), 0.0)
    down: Vector = (sin(held), -cos(held), 0.0)
    ahead: Vector = (0.0, 0.0, -1.0)
  [right * cos(turn) + down * sin(turn), down * cos(turn) - right * sin(turn), ahead]


func takes*(recording: Recording; size: Size): seq[Take] =
  ## Say how camera took each picture of films, which are all of one size.
  ##   Picture that camera told no lens of is left out, as last one of film can be.
  ##     So is one whose zoom nobody knows, and one whose lens is told in what is no number.
  let
    start = recording.start
    chip = recording.chip
  func toSeconds(at: uint64): float = toSeconds(at.toInstant(start) - Instant(0))
    ## Get seconds of session.

  # Lay each picture on its shot, and leave points of chip as they are.
  var focals, zooms: seq[float]
  let shots = recording.shotByPicture
  for i, picture in recording.pictures:
    if shots[i].isNone: continue
    template shot: untyped = recording.shots[shots[i].get]
      ## Alias shot of picture.
    if shot.lens.len < 4 or not (shot.lens[0] > 0): continue
    if shot.zoom.classify in NUMBERS_NONE or shot.focal.classify in NUMBERS_NONE or
        shot.lens.anyIt(it.classify in NUMBERS_NONE): continue
    result.add Take(
      picture: i, film: picture.film, at: picture.at.toSeconds,
      exposure: float(shot.exposure) / 1e9, skew: float(shot.skew) / 1e9,
      length: float(shot.focal), focal: float(shot.lens[0]),
      middle: (float(shot.lens[2]), float(shot.lens[3])))
    focals.add float(shot.focal)
    zooms.add float(shot.zoom)
  if result.len == 0: return

  # Main lens is longest one that sees at no zoom, or longest of all where film never does.
  var main = 0.0
  for i, zoom in zooms:
    if abs(zoom - 1.0) < 1e-3: main = max(main, focals[i])
  if main == 0.0: main = max(focals)

  # Lay film on chip of each lens, and crop it where phone zooms by software.
  var
    done = newSeq[bool](result.len)
    lens: Lens = 0
    cameras: seq[Axes]
  for film in recording.films: cameras.add film.mounted
  for first in 0..result.high:
    if done[first]: continue
    func isOther(i: int): bool = done[i] or abs(focals[i] - focals[first]) > APART_FOCAL
      ## Say whether take belongs to other lens, or to one that is laid already.
    var (across, down, zoom_least) = (newSeq[float](), newSeq[float](), Inf)
    for i in first..result.high:
      if i.isOther: continue
      across.add result[i].middle.x
      down.add result[i].middle.y
      zoom_least = min(zoom_least, zooms[i])
    let
      is_main = abs(focals[first] - main) <= APART_FOCAL
      (width, height) =
        if is_main and chip.isSome: chip.get else: (2.0 * across.median, 2.0 * down.median)
      native = if is_main: 1.0 else: zoom_least
      scale = max(float(size.width) / width, float(size.height) / height)
    for i in first..result.high:
      if i.isOther: continue
      let zoomed = scale * max(zooms[i] / native, 1.0)
      template take: untyped = result[i]
        ## Alias take, which this lays on film.
      take.lens = lens
      take.is_main = is_main
      take.camera = cameras[take.film]
      take.turned = Radians(degToRad(float(recording.films[take.film].turn)))
      take.rows = height * zoomed
      take.focal *= zoomed
      take.middle = (
        0.5 * float(size.width) + (take.middle.x - 0.5 * width) * zoomed - 0.5,
        0.5 * float(size.height) + (take.middle.y - 0.5 * height) * zoomed - 0.5)
      done[i] = true
    if lens < Lens.high: inc lens

  # Leave out pictures whose zoom nobody knows.
  var held: seq[Take]
  for i, take in result:
    if take.is_main or zooms[i] < 1.0: held.add take
  result = held

  # Part films where lens changes, since marks look other through other lens.
  for i in 1..result.high:
    let is_same = result[i].film == result[i-1].film and
      abs(result[i].focal / result[i-1].focal - 1.0) < ZOOM_MOST
    result[i].reel = result[i-1].reel + (if is_same: 0 else: 1)


func seenAt*(take: Take; y, height: float): float =
  ## Get middle of time for which row of picture saw, so many points from top.
  take.at + 0.5 * take.exposure + take.skew * (0.5 + (y + 0.5 - 0.5 * height) / take.rows)


func seenAtMiddle*(take: Take): float = take.at + 0.5 * (take.exposure + take.skew)
  ## Get middle of time for which middle of picture saw.


func middleAt*(takes: openArray[Take]; i: int; at: float): tuple[x, y: float] =
  ## Read where lens of take looked at moment, between what phone told of pictures beside it.
  ##   Lens of other focal says nothing of this one, and nor does picture of other film.
  template told(k: int): float = takes[k].at + 0.5 * takes[k].exposure
    ## Read moment for which phone told where lens looks.
  let k = if at < told(i): i - 1 else: i + 1
  if k notin 0..takes.high or takes[k].reel != takes[i].reel or told(k) == told(i):
    return takes[i].middle
  let share = clamp((at - told(i)) / (told(k) - told(i)), 0.0, 1.0)
  (takes[i].middle.x + (takes[k].middle.x - takes[i].middle.x) * share,
   takes[i].middle.y + (takes[k].middle.y - takes[i].middle.y) * share)


func toRay*(spot: Spot; focal: float; middle: tuple[x, y: float]): Vector =
  ## Get way in which spot lies, in axes of camera, one ahead.
  ((float(spot.x) - middle.x) / focal, (float(spot.y) - middle.y) / focal, 1.0)

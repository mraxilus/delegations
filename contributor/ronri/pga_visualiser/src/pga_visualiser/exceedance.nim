## Read how often frame runs long: reference lines, bands and axis of curve of frame times.
##   Line of last frame times shows when frame ran long, and this curve shows how often.
##     Curve gives share of frames under each duration, so it climbs from fastest to slowest.
##   Page and window draw it from here, each on canvas of its own (repository issue 1760).
##     Rates, colours, extent, glide and what gives way to what are one thing on both.
##     Each front-end measures its own labels, since only it knows its font face.
##   Shares come from tally, which keeps time of each frame; see `BUCKETS`.
##   Nothing here draws, and nothing here reads clock.

{.experimental: "strictFuncs".}

import std/[math, options]

import ./[mesh, timings]



#[ Reference Lines and Bands ]#

type
  Speed* {.pure.} = enum  ## Define band that duration of frame falls in, fastest first.
    Fast, Good, Fair, Poor

  LineReference* = object  ## Define one rate that curve is read against, and band that ends at it.
    rate*: float  ## Name line by rate, since duration means little to most readers.
    speed*: Speed

const  #  Fix rates that reader aims at, and band that each closes.
  RATE_LINE_SLOWEST = 1.0
    ## Close last band here, so frame of second has ruler: load of largest demo is such frame.
  LINES_REFERENCE* = [
    LineReference(rate: RATE_FRAME_FAST, speed: Speed.Fast),
    LineReference(rate: RATE_FRAME_LEAST, speed: Speed.Good),
    LineReference(rate: 60, speed: Speed.Fair),
    LineReference(rate: 30, speed: Speed.Poor),
    LineReference(rate: 15, speed: Speed.Poor),
    LineReference(rate: 10, speed: Speed.Poor),
    LineReference(rate: 5, speed: Speed.Poor),
    LineReference(rate: RATE_LINE_SLOWEST, speed: Speed.Poor),
  ]
    ## List reference lines in rising order of duration, which `speedAt` walks in.
    ##   Least workable rate closes good band, and twice that rate closes fast one.
    ##   Lines past 60 share poor band on purpose: each is rate that Architect asked for, and no
    ##       band of its own.
    ##   Cost: window with one-second frame stretches axis until four fastest lines crowd into
    ##       its first tenth. It clears as that frame ages out.
  LUT_COLOUR_BY_SPEED*: array[Speed, Rgba] = [
    Speed.Fast: Rgba(red: 0.239, green: 0.557, blue: 0.878, alpha: 1.0),
    Speed.Good: Rgba(red: 0.078, green: 0.627, blue: 0.431, alpha: 1.0),
    Speed.Fair: Rgba(red: 0.733, green: 0.510, blue: 0.082, alpha: 1.0),
    Speed.Poor: Rgba(red: 0.816, green: 0.231, blue: 0.231, alpha: 1.0),
  ]
    ## Hold colour of each band, screened against surface of page's drawer.
    ##   Ramp of its own, since colour of object would read curve as that object.
    ##   All four stand in dark band of lightness, and clear contrast of 3:1.
    ##   Good is jade, since pure green against amber measures 1.2 apart under protanopia.
    ##   Fair and poor stand 7.7 apart under deuteranopia, which wants second sign: labelled line
    ##       closes each band.

func milliseconds*(line: LineReference): float = 1000.0 / line.rate
  ## Give duration of frame at rate of line.


func speedAt*(milliseconds: float): Speed =
  ## Name band that duration falls in.
  for line in LINES_REFERENCE:
    if milliseconds < line.milliseconds: return line.speed
  Speed.Poor



#[ Shares ]#

const  #  Fix durations that shares are asked at.
  MILLISECONDS_BUCKET* = 0.5  ## Set span of one bucket, which tells 16.7 ms from 17.2.
  BUCKETS* = int(ceil(1000.0 / RATE_LINE_SLOWEST / MILLISECONDS_BUCKET)) + 1
    ## Reach one bucket past slowest line, since axis runs only as far as slowest bucket.
    ##   So line past last bucket would never show.
  DURATIONS* = block:
    ## List duration that opens each bucket, as `Tally.shares` takes them.
    var durations: array[BUCKETS, float]
    for bucket in 0..<BUCKETS: durations[bucket] = float(bucket) * MILLISECONDS_BUCKET
    durations
  SHARE_TAIL = 0.01  ## Read tail at slowest frame in hundred, which is what smoothness is.

func span*(shares: openArray[float]): Option[tuple[first, last: int]] =
  ## Find buckets of fastest frame and of slowest, none where no frame was shared.
  ##   Share of bucket counts frames at its duration or over.
  ##     So fastest frame stands in last bucket that each one reaches.
  ##     Slowest stands in last that any does.
  ##   Curve runs between exactly these, and not flat along both edges.
  var found = (first: -1, last: 0)
  for bucket, share in shares:
    if share == 1.0: found.first = bucket
    if share > 0.0: found.last = bucket
  if found.first >= 0: some(found) else: none(tuple[first, last: int])


func tail*(shares: openArray[float]): float =
  ## Give duration that slowest frame in hundred took, or over.
  for bucket in countdown(shares.high, 0):
    if shares[bucket] >= SHARE_TAIL: return float(bucket) * MILLISECONDS_BUCKET
  0.0



#[ Axes ]#

const  #  Fix extent of axis, and how it follows frames.
  SHARE_LINE_LEAST = 0.86
    ## Stand line of 30 this far along narrowest axis, so its label has room right of it.
    ##   Share and no span of pixels, since width of canvas is its panel's.
  RATE_AXIS_LEAST = 30.0
    ## Close axis no further than this line, so fast session does not zoom into its own noise.
    ##   Two readings of healthy session then compare directly.
  MILLISECONDS_AXIS_LEAST* = 1000.0 / RATE_AXIS_LEAST / SHARE_LINE_LEAST
  MILLISECONDS_AXIS_WAIT = 400.0
    ## Wait so long before axis moves, so slow frame that comes or ages out leaves it still.
  MILLISECONDS_AXIS_EASE = 420.0  ## Ease toward extent on this constant of time.
  SHARE_AXIS_DEADBAND = 0.02
    ## Leave axis where extent stands this near: half millisecond is noise on axis of 130 ms.
  DECADES = 3.0
    ## Run log scale from every frame to one in thousand, which 2,048 frames resolve.

type Axis* = object  ## Define axis as drawn, which follows frames but never jumps.
  milliseconds*: float  ## Measure extent drawn, which first ease sets.
  is_gliding*: bool
    ## Tell whether extent still travels, so front-end draws curve in each frame until it stands.
  since_restless*: Option[float]  ## Mark when extent first differed, none while it does not.
  since_eased: Option[float]  ## Mark last ease, none before first one.

func extentWanted*(last: int): float =
  ## Give extent that axis wants, from bucket of slowest frame.
  max(MILLISECONDS_AXIS_LEAST, float(last + 1) * MILLISECONDS_BUCKET)


func ease*(axis: var Axis; milliseconds_wanted, now: float) =
  ## Carry axis toward extent wanted, `now` in milliseconds on clock of front-end.
  ##   First extent is taken as it is, since there is nothing to ease from.
  if axis.since_eased.isNone: axis.milliseconds = milliseconds_wanted
  let elapsed = now - axis.since_eased.get(now)
  axis.since_eased = some(now)
  axis.is_gliding = false
  if abs(milliseconds_wanted - axis.milliseconds) <= SHARE_AXIS_DEADBAND * axis.milliseconds:
    axis.since_restless = none(float)
    return
  if axis.since_restless.isNone: axis.since_restless = some(now)
  if now - axis.since_restless.get < MILLISECONDS_AXIS_WAIT: return
  axis.is_gliding = true
  axis.milliseconds +=
    (milliseconds_wanted - axis.milliseconds) * (1.0 - exp(-elapsed / MILLISECONDS_AXIS_EASE))


func heightAt*(share_below: float, is_logarithmic: bool): float =
  ## Give how far up plot share of frames under duration stands, 0 at its foot and 1 at its top.
  ##   Linear scale reads as share itself.
  ##   Log scale measures from top, i.e. share at duration or over, so slowest hundredth is legible.
  if not is_logarithmic: return share_below
  -log10(max(1.0 - share_below, pow(10.0, -DECADES))) / DECADES


type Rule* = tuple[share: float, label: string]  ## Define height that plot is ruled at.

const  #  List heights that each scale rules, and label of each.
  RULES_LINEAR = [(0.0, ""), (0.25, "25%"), (0.5, "50%"), (0.75, "75%"), (1.0, "100%")]
    ## Mark quarters. Foot has no label, since each curve starts there.
  RULES_LOGARITHMIC = [(0.0, ""), (0.9, "90%"), (0.99, "99%"), (0.999, "99.9%")]
    ## Mark decades, up to top that scale reaches.

iterator rules*(is_logarithmic: bool): Rule =
  ## Walk heights that scale rules, foot first.
  if is_logarithmic:
    for rule in RULES_LOGARITHMIC: yield rule
  else:
    for rule in RULES_LINEAR: yield rule



#[ Placement of Reference Lines ]#

const  #  Fix room that labels of line keep, in pixels.
  PIXELS_HALO* = 3.0  ## Reach halo of label this far past its letters, both sides together.
  PIXELS_LABEL_OFF = 2.0  ## Set label this far off its line, or off left edge.
  PIXELS_LINES_APART = 2.0  ## Keep ink of two lines this far apart.
  PIXELS_ROOM_RIGHT = 14.0
    ## Write label left of its line where less than this is left right of it.

type LinePlaced* = object  ## Define where reference line stands on plot, and side its labels take.
  is_shown*: bool
  is_label_left*: bool
  x*: float

func place*(
  widths: array[LINES_REFERENCE.len, float]; width_plot, milliseconds_axis, width_rules: float
): array[LINES_REFERENCE.len, LinePlaced] =
  ## Place each reference line that axis reaches, `widths` giving wider label of each.
  ##   Line gives way where its labels would run into slower line beside it.
  ##     It gives way to labels of rules too, `width_rules` wide at left edge.
  ##     Walk runs slowest first, so line nearer floor keeps its place.
  ##     Curve keeps its bands, since they come from list and not from what is drawn.
  var x_ink_slower = Inf
  for index in countdown(LINES_REFERENCE.high, 0):
    let milliseconds = LINES_REFERENCE[index].milliseconds
    if milliseconds > milliseconds_axis: continue
    let
      x = round(milliseconds / milliseconds_axis * width_plot) + 0.5
      reach = PIXELS_LABEL_OFF + PIXELS_HALO + widths[index]
      is_left = x + PIXELS_ROOM_RIGHT >= width_plot
      (ink_left, ink_right) = if is_left: (x - reach, x) else: (x, x + reach)
    if ink_right + PIXELS_LINES_APART > x_ink_slower: continue
    if ink_left < PIXELS_LABEL_OFF + width_rules + PIXELS_LINES_APART: continue
    x_ink_slower = ink_left
    result[index] = LinePlaced(is_shown: true, is_label_left: is_left, x: x)

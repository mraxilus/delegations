## Place curve of frame times on its box: share of frames that end under each time.
##   Form follows two panels that exist: `diagnostics.ts` of pga_visualiser, and `frames.nim` of
##       ricysoho (#1701).
##     Curve rises from fastest frame to slowest one, so long tail shows as slow climb at top.
##     Rate marks stand across it, since person knows 60 frames in second better than 16.7 ms.
##     Logarithmic scale spreads slowest frames: each third of height is one decade.
##   Here axis doubles from 48 ms on, where both panels glide to slowest frame.
##     Glide asks for frame of its own each time, and this page counts what its frames cost.
##     Cost: curve can take only half of its box.
##   Places run from 0 to 1, so page may give box any size and reads none.

{.experimental: "strictFuncs".}

import std/math


const  #  Fix axis, points and marks of curve.
  POINTS_CURVE* = 192  ## Count points of curve, i.e. one for each quarter of millisecond at first.
  AXIS_LEAST = 48.0
    ## Give shortest axis in milliseconds.
    ##   Mark of 30 frames in second stands at 0.69 of it, clear of shares at right end.
  DECADES = 3  ## Count decades of logarithmic scale, i.e. up to 99.9% of frames.
  WIDTH_LETTER = 6.7 / 263  ## Give share of box that letter of label takes, where box is narrowest.
  WIDTH_BESIDE = 5 / 263  ## Give share that stands free beside each label.
  PLACE_SHARES = 0.9  ## Give place where labels of shares begin, so no label of mark reaches it.
  RATES* = [240, 120, 60, 30, 15, 10, 5, 2, 1]
    ## Hold rates that take mark, in frames in second, fastest first.
  SHARES_LINEAR* = [0.25, 0.5, 0.75]  ## Hold shares that take line across box.
  SHARES_LOGARITHMIC* = [0.9, 0.99, 0.999]  ## Hold same on logarithmic scale.

type Shares* = array[POINTS_CURVE, float]
  ## Define share of frames that take each time of `times` at least.


func axis*(ms_slowest: float): float =
  ## Give length of axis in milliseconds: shortest doubling of `AXIS_LEAST` that holds each frame.
  result = AXIS_LEAST
  while result < ms_slowest: result *= 2


func times*(ms_axis: float): Shares =
  ## Give time of each point of curve, last one at end of axis.
  for i in 0..<POINTS_CURVE: result[i] = ms_axis * float(i + 1) / POINTS_CURVE


func height*(share_over: float, is_logarithmic: bool): float =
  ## Give height of curve in its box where such share of frames still runs.
  if not is_logarithmic: return 1 - share_over
  if share_over <= 0: 1.0 else: clamp(-log10(share_over) / DECADES, 0, 1)


func toPath*(shares: Shares, is_logarithmic: bool): string =
  ## Render curve as path of box that is 1,000 units wide and high, whose origin is at top.
  result = "M0 1000"
  for i in 0..<POINTS_CURVE:
    let
      x = 1000 * (i + 1) div POINTS_CURVE
      y = int(1000 * (1 - shares[i].height(is_logarithmic)) + 0.5)
    result.add "L" & $x & " " & $y


func timeSlow*(shares, times: Shares; share_over: float): float =
  ## Give longest time of curve that such share of frames still takes, 0 where none does.
  for i in 0..<POINTS_CURVE:
    if shares[i] >= share_over: result = times[i]


func isMarked*(rate, letters: int; ms_axis: float): bool =
  ## Tell whether rate takes mark: its label of so many letters leaves shares free, and next mark.
  ##   Next mark is that of slower rate, since slow frames are what person looks for.
  let
    place = 1000 / rate / ms_axis
    ends = place + float(letters) * WIDTH_LETTER + WIDTH_BESIDE
  if ends > PLACE_SHARES: return false
  for slower in RATES:
    let place_slower = 1000 / slower / ms_axis
    if slower < rate and place_slower < PLACE_SHARES and ends > place_slower: return false
  true

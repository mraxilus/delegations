## Place curve of frame times on its box: share of frames that end under each time.
##   Form follows two panels that exist: `diagnostics.ts` of pga_visualiser, and `frames.nim` of
##       ricysoho (#1701).
##     Curve rises from fastest frame to slowest one, so long tail shows as slow climb at top.
##     Rate marks stand across it, since person knows 60 frames in second better than 16.7 ms.
##     Logarithmic scale spreads slowest frames: each third of height is one decade.
##   Here axis doubles from 48 ms on, where both panels glide to slowest frame.
##     Glide asks for frame of its own each time, and this page counts what its frames cost.
##     Cost: curve can take only half of its box.
##     Two curves of unlike axes stand on longer one, since that holds each point of both.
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
  RANK_MAX = 32  ## Bound rank among slowest frames, i.e. hundredth of 3,200 of them.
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


func toPath*(shares: Shares; is_logarithmic: bool; times_wider = 1): string =
  ## Render curve as path of box that is 1,000 units wide and high, whose origin is at top.
  ##   Box can be some doublings wider than axis of curve. Each of its times is then one of curve,
  ##       or lies past each value; so nothing is guessed.
  result = "M0 1000"
  for i in 0..<POINTS_CURVE:
    let
      point = (i + 1) * times_wider - 1
      share = (if point < POINTS_CURVE: shares[point] else: 0.0)
      x = 1000 * (i + 1) div POINTS_CURVE
      y = int(1000 * (1 - share.height(is_logarithmic)) + 0.5)
    result.add "L" & $x & " " & $y


func shares*(values, times: openArray[float]): Shares =
  ## Give share of values that take each time of curve at least; times stand in rising order.
  ##   Both curves come from here, since tallier gives shares of whole frames alone.
  for value in values:
    var
      reached = 0  # Times below this one were reached, and times from next one on were not.
      missed = POINTS_CURVE
    while reached < missed:
      let middle = (reached + missed) div 2
      if times[middle] <= value: reached = middle + 1 else: missed = middle
    if reached > 0: result[reached-1] += 1
  for i in countdown(POINTS_CURVE - 2, 0): result[i] += result[i+1]
  for share in result.mitems: share /= float(max(values.len, 1))


func slowest*(values: openArray[float], rank: int): float =
  ## Give value that stands at rank among slowest ones, i.e. rank 1 for slowest of all.
  ##   Keeps slowest ones in order as it walks, since rank is hundredth of values at most.
  var kept: array[RANK_MAX, float]
  let bound = clamp(rank, 1, RANK_MAX)
  for value in values:
    if value <= kept[bound-1]: continue
    var place = bound - 1
    while place > 0 and kept[place-1] < value:
      kept[place] = kept[place-1]
      dec place
    kept[place] = value
  kept[bound-1]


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

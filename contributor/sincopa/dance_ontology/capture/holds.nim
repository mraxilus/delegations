## Say which hands were joined all through dance, off chance that model gives each pair at moment.
##
##   Hold lasts, and chance of one moment does not know that.
##     So likeliest run of holds is taken, and each change of hold has to pay for itself.
##   No hand holds two, so seven holds are all there are, and each is as common as others at first.
##     Shares that were counted on dances gained nothing, so no dance has to be counted.
##   Model gives chance off what it saw and off what it learned to be common, both in one number.
##     Where body hides both hands, it saw nothing, and says only that pair is rare.
##       Taken as it stands, that would count against pair at each moment that nobody sees it.
##     So what is common is taken out again, and hidden pair then says nothing for or against.
##   Moments close together err alike, so they count as fewer (`OWN`).
##   Pose that is settled with those holds can refute one: hands that stay far apart hold nothing.
##     So caller finds run, settles pose with it, lowers chances by `refuted`, and finds run again.
##   Whole hold was right this often at 10 moments each second, measured 2027-01-02:
##
##   |------------------------------------------------|-----------|----------|
##   | Judged on                                      | Moment by | Run of   |
##   |                                                | moment    | holds    |
##   |------------------------------------------------|-----------|----------|
##   | Harmony4D, eight dances, one camera            | 91%       | 87%      |
##   | Harmony4D, five dances of others, one camera   | 70%       | 74%      |
##   | Clear film, 28 s                               | 45%       | 55%      |
##   | Blurred film, 28 s                             | 28%       | 26%      |
##   |------------------------------------------------|-----------|----------|
##
##     Chance of each moment is mean over windows of model that hold it, and no run was refuted.
##     Cost: run gains where hands are hidden, and loses where model is sure already.
##       It loses on blurred film too, and why is not known.
##   Cost: run is known once later moments are, so live dance names hold some moments late.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ../couple/figure


type  #  Define what model says of hands.
  Pairs*[T] = array[Side, array[Side, T]]
    ## Define one thing for each hand of lead, by each hand of follow.


const  #  Set holds that there are, and how fast one gives way to other.
  FREE = none(Side)
  HOLDS: array[7, Hold] = [
    [Side.Left: FREE, Side.Right: FREE],
    [Side.Left: some(Side.Right), Side.Right: FREE],
    [Side.Left: some(Side.Right), Side.Right: some(Side.Left)],
    [Side.Left: FREE, Side.Right: some(Side.Left)],
    [Side.Left: FREE, Side.Right: some(Side.Right)],
    [Side.Left: some(Side.Left), Side.Right: FREE],
    [Side.Left: some(Side.Left), Side.Right: some(Side.Right)]]
  CHANGES = 0.4
    ## Count changes of hold in each second: one for each basic step, as expected of salsa.
    ##   Basic step has eight beats, which last 2.5 s at 190 beats each minute.
    ##   Runs came out alike from 0.3 to 0.6, within 1 in 100 moments of each dance judged.
    ##     At 0.2, blurred film fell from 26 in 100 to 14.
  OWN = 2.0  ## Count so many moments of each second as speaking for themselves.
  CHANCE_LEAST = 1e-6  ## Leave so much doubt to chance that is nought or one.
  GAP_HELD = 0.3  ## Let hands of true hold stand so far apart in settled pose, in metres.
    ##   Of 425 holds that model read right on two couples, each settled under 0.2 m.
    ##     Measured 2026-12-27. Fingertips of two stretched arms reach some more.
  GAP_REFUTED = 0.5  ## Let hold be refuted in full from here on.
  DOUBT = 20.0  ## Take so much off odds of hold that is refuted in full.


func odds(chance: float): float =
  ## Take chance as natural log of its odds.
  let held = clamp(chance, CHANCE_LEAST, 1.0 - CHANCE_LEAST)
  ln(held / (1.0 - held))


func lasting*(
  chances: openArray[Pairs[float]]; step: float; common: Pairs[float]
): seq[Hold] =
  ## Find likeliest run of holds, off chance of each pair at moments so many seconds apart.
  ##   With `common`, caller says how often its model met each pair when it learned.
  ##   Linear in moments, 49 ways for each (Viterbi).
  ##   Hold stays by chance that falls off with time, so moments may lie however far apart.
  ##     Staying is never less likely than any one change, so hold that nobody sees goes on.
  if chances.len == 0: return
  doAssert step > 0.0, &"Moments must lie apart; got `{step}` s."
  let
    (all, others) = (float(HOLDS.len), float(HOLDS.high))
    # Let hold that left come back, so chances of what comes after it sum to one at any step.
    share = (1.0 - exp(-CHANGES * step * all / others)) / all
    (stay, change) = (ln(1.0 - share * others), ln(share))
  var
    scores: array[HOLDS.len, float]
    came = newSeq[array[HOLDS.len, int]](chances.len)

  # Go through moments, and keep for each hold best run that ends in it.
  for moment, chance in chances:
    let before = scores
    for i, hold in HOLDS:
      if moment > 0:
        scores[i] = -Inf
        for k in 0..<HOLDS.len:
          let score = before[k] + (if k == i: stay else: change)
          if score > scores[i]: (scores[i], came[moment][i]) = (score, k)
      for side in Side:
        if hold[side].isNone: continue
        let held = hold[side].get
        scores[i] += OWN * step * (odds(chance[side][held]) - odds(common[side][held]))

  # Walk best run back from its end.
  var best = 0
  for i in 1..<HOLDS.len:
    if scores[i] > scores[best]: best = i
  result = newSeq[Hold](chances.len)
  for moment in countdown(chances.high, 0):
    result[moment] = HOLDS[best]
    best = came[moment][best]


func refuted*(
  chances: openArray[Pairs[float]]; holds: openArray[Hold]; gaps: openArray[Pairs[float]]
): seq[Pairs[float]] =
  ## Take chance off each pair that was read as joined, and that settled pose leaves apart.
  ##   With `gaps`, caller says how far apart hands of each pair stand, in metres.
  doAssert chances.len == holds.len and chances.len == gaps.len,
    &"Moments must be as many; got `{chances.len}`, `{holds.len}` and `{gaps.len}`."
  for moment, chance in chances:
    var pairs = chance
    for a in Side:
      if holds[moment][a].isNone: continue
      let
        b = holds[moment][a].get
        share = clamp((gaps[moment][a][b] - GAP_HELD) / (GAP_REFUTED - GAP_HELD), 0.0, 1.0)
      if share > 0.0: pairs[a][b] = 1.0 / (1.0 + exp(DOUBT * share - odds(chance[a][b])))
    result.add pairs


func toPairs*(hold: Hold; sure = 0.999; open = 0.02): Pairs[float] =
  ## Say how likely each pair is joined, once hold is known, as settled pose takes it.
  ##   Hold that was decided counts as decided, so that its hands come together.
  ##     With `sure` at 0.97, 6.6% of joined hands of clear film stayed over 0.2 m apart.
  ##       With 0.999, it was 0.7%. Measured 2026-12-27.
  for a in Side:
    for b in Side: result[a][b] = if hold[a] == some(b): sure else: open

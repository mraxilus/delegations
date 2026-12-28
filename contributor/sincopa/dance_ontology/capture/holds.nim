## Say which hands were joined all through dance, off chance that model gives each pair at moment.
##
##   Hold lasts, and chance of one moment does not know that.
##     So likeliest run of holds is taken, and each change of hold has to pay for itself.
##     Couples of CoMPAS3D changed hold 31 times each minute, so change costs as much as that says.
##   No hand holds two, so seven holds are all there are.
##   Model gives chance off what it saw and off what it learned to be common, both in one number.
##     Where body hides both hands, it saw nothing, and says only that pair is rare.
##       Taken as it stands, that would count against pair at each moment that nobody sees it.
##     So what is common is taken out again, and hidden pair then says nothing for or against.
##   Moments close together err alike, so they count as fewer (`OWN`).
##   Pose that is settled with those holds can refute one: hands that stay far apart hold nothing.
##     So caller finds run, settles pose with it, lowers chances by `refuted`, and finds run again.
##   Whole hold was right this often at 10 moments each second, measured 2026-12-27:
##
##   |------------------------------------------------|-----------|----------|
##   | Judged on                                      | Moment by | Run of   |
##   |                                                | moment    | holds    |
##   |------------------------------------------------|-----------|----------|
##   | Second couple of Harmony4D, one camera         | 87%       | 96%      |
##   | Clear film, 28 s                               | 65%       | 84%      |
##   | Blurred film, 28 s                             | 63%       | 77%      |
##   |------------------------------------------------|-----------|----------|
##
##     Chance of each moment is mean over windows of model that hold it.
##       On films, it is mean of what model says off its own guess and off settled pose.
##       Runs on films were refuted once too.
##     Cost: films are short, and one stretch of blurred one turns on hair.
##       Off guess of model alone, that film reads 62%.
##   Cost: run is known once later moments are, so live dance names hold some moments late.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ../couple/figure


type  #  Define what model says of hands.
  Pairs*[T] = array[Side, array[Side, T]]
    ## Define one thing for each hand of lead, by each hand of follow.

  Common = tuple[hold: Hold, share: float]  ## Define hold, and share of time that it takes.


const  #  Set what is common, and how fast it changes, off 46 dances of CoMPAS3D (2026-12-27).
  COMMON_PAIRS*: Pairs[float] = [
    Side.Left: [Side.Left: 0.112, Side.Right: 0.458],
    Side.Right: [Side.Left: 0.328, Side.Right: 0.156]]
    ## Hold share of time that hands of each pair are near, as model learned it.
  FREE = none(Side)
  COMMON_HOLDS: array[7, Common] = [
    ([Side.Left: FREE, Side.Right: FREE], 0.255),
    ([Side.Left: some(Side.Right), Side.Right: FREE], 0.234),
    ([Side.Left: some(Side.Right), Side.Right: some(Side.Left)], 0.194),
    ([Side.Left: FREE, Side.Right: some(Side.Left)], 0.105),
    ([Side.Left: FREE, Side.Right: some(Side.Right)], 0.082),
    ([Side.Left: some(Side.Left), Side.Right: FREE], 0.045),
    ([Side.Left: some(Side.Left), Side.Right: some(Side.Right)], 0.040)]
    ## Hold shares of holds; rest is time where one hand is near two.
  CHANGES = 31.0 / 60.0  ## Count changes of hold in each second.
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
  chances: openArray[Pairs[float]]; step: float; common = COMMON_PAIRS
): seq[Hold] =
  ## Find likeliest run of holds, off chance of each pair at moments so many seconds apart.
  ##   With `common`, caller says how often its model met each pair when it learned.
  ##   Linear in moments, 49 ways for each (Viterbi).
  ##   Hold stays by chance that falls off with time, so moments may lie however far apart.
  if chances.len == 0: return
  doAssert step > 0.0, &"Moments must lie apart; got `{step}` s."
  let (stay, change) = (-CHANGES * step, 1.0 - exp(-CHANGES * step))
  var
    scores: array[COMMON_HOLDS.len, float]
    came = newSeq[array[COMMON_HOLDS.len, int]](chances.len)
  for i, entry in COMMON_HOLDS: scores[i] = ln(entry.share)

  # Go through moments, and keep for each hold best run that ends in it.
  for moment, chance in chances:
    let before = scores
    for i, entry in COMMON_HOLDS:
      if moment > 0:
        scores[i] = -Inf
        for k in 0..<COMMON_HOLDS.len:
          let score = before[k] + (if k == i: stay else: ln(change * entry.share))
          if score > scores[i]: (scores[i], came[moment][i]) = (score, k)
      for side in Side:
        if entry.hold[side].isNone: continue
        let held = entry.hold[side].get
        scores[i] += OWN * step * (odds(chance[side][held]) - odds(common[side][held]))

  # Walk best run back from its end.
  var best = 0
  for i in 1..<COMMON_HOLDS.len:
    if scores[i] > scores[best]: best = i
  result = newSeq[Hold](chances.len)
  for moment in countdown(chances.high, 0):
    result[moment] = COMMON_HOLDS[best].hold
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

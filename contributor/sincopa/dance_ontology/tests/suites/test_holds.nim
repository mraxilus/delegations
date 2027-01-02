## Hold run of holds to runs drawn by hand, and to best of all runs where they can be listed.

{.experimental: "strictFuncs".}

import std/[math, options, random, sequtils, strformat, unittest]

import ../../capture/holds {.all.}
import ../../couple/figure


const
  RUNS = 60  ## Draw so many runs in each law.
  STEP = 0.1  ## Set moments so many seconds apart.
  HALVINGS = 20  ## Halve step so often, until hold can change but once within it.
  COMMON: Pairs[float] = [
    Side.Left: [Side.Left: 0.1, Side.Right: 0.4],
    Side.Right: [Side.Left: 0.3, Side.Right: 0.2]]
    ## Take model that met each pair so often when it learned; any numbers serve.


func drawn(rng: var Rand): seq[Hold] =
  ## Draw run of holds that each last more than second.
  for _ in 0..<5:
    let hold = rng.sample(HOLDS)
    for _ in 0 ..< rng.rand(12..30): result.add hold


func seen(rng: var Rand; holds: seq[Hold]; near, far: Slice[float]): seq[Pairs[float]] =
  ## Say chance of each pair as model does that saw hands.
  for hold in holds:
    var pairs: Pairs[float]
    for a in Side:
      for b in Side: pairs[a][b] = rng.rand(if hold[a] == some(b): near else: far)
    result.add pairs


func staying(step: float): float =
  ## Give chance that hold is same one step later, by many short steps one after other.
  ##   Hold that left can come back, and each other hold is as likely to be next.
  result = 1.0 - CHANGES * step / 2.0^HALVINGS
  for _ in 0..<HALVINGS: result = result^2 + (1.0 - result)^2 / float(HOLDS.high)


func score(holds: openArray[int]; chances: seq[Pairs[float]]; step: float): float =
  ## Weigh one run by itself, as reference for whole search.
  let stays = staying(step)
  for moment, i in holds:
    if moment > 0:
      result += ln(if holds[moment-1] == i: stays else: (1.0 - stays) / float(HOLDS.high))
    for a in Side:
      if HOLDS[i][a].isNone: continue
      let b = HOLDS[i][a].get
      result += OWN * step * (odds(chances[moment][a][b]) - odds(COMMON[a][b]))


suite "Internal: Holds":
  test "run is best of all runs, each of them weighed":
    var rng = initRand(2201)
    for trial in 0 ..< RUNS div 6:
      let step = [STEP, 5.0][trial mod 2]  # Moments close together, and far apart.
      var chances: seq[Pairs[float]]
      for _ in 0..<5:
        var pairs: Pairs[float]
        for a in Side:
          for b in Side: pairs[a][b] = 1.0 / (1.0 + exp(rng.gauss(0.0, 12.0)))
        chances.add pairs
      var
        best = -Inf
        likeliest: array[5, int]
      for code in 0 ..< HOLDS.len^5:
        var
          rest = code
          holds: array[5, int]
        for i in 0..4:
          holds[i] = rest mod HOLDS.len
          rest = rest div HOLDS.len
        let now = holds.score(chances, step)
        if now > best: (best, likeliest) = (now, holds)
      let run = lasting(chances, step, COMMON)
      for i in 0..4: check run[i] == HOLDS[likeliest[i]]


  test "moments however far apart are read, and those far apart each speak for themselves":
    # Moments two seconds apart gave no number, and first hold for all of dance (2026-12-28).
    var rng = initRand(2206)
    for step in [2.0, 3.0, 5.0, 3600.0]:
      let
        holds = newSeqWith(RUNS, rng.sample(HOLDS))
        run = lasting(rng.seen(holds, near = 0.9..0.99, far = 0.001..0.01), step, COMMON)
      check run == holds
    for step in [0.0, -0.1, NaN]: expect AssertionDefect: discard lasting([COMMON], step, COMMON)


  test "hold that is seen at each moment is read, but for some moments about its change":
    var
      rng = initRand(2202)
      count, right = 0
    for _ in 0..<RUNS:
      let
        holds = rng.drawn
        run = lasting(rng.seen(holds, near = 0.9..0.99, far = 0.001..0.05), STEP, COMMON)
      for i, hold in holds:
        inc count
        if run[i] == hold: inc right
    check right > count * 95 div 100


  test "moment that errs alone changes no hold":
    var rng = initRand(2203)
    for _ in 0..<RUNS:
      let hold = rng.sample(HOLDS)
      var holds: seq[Hold]
      for i in 0..<40: holds.add(if i == 20: rng.sample(HOLDS) else: hold)
      let chances = rng.seen(holds, near = 0.9..0.99, far = 0.001..0.05)
      for held in lasting(chances, STEP, COMMON): check held == hold


  test "chance that model gives before it looks tells nothing, whatever dances it learned from":
    let
      others: Pairs[float] = [
        Side.Left: [Side.Left: 0.45, Side.Right: 0.05],
        Side.Right: [Side.Left: 0.02, Side.Right: 0.3]]
      (plain, same) = (newSeqWith(40, COMMON), newSeqWith(40, others))
    check lasting(same, STEP, others) == lasting(plain, STEP, COMMON)
    check lasting(same, STEP, COMMON) != lasting(plain, STEP, COMMON)


  test "hands that show joined for quarter second alone change no hold":
    var rng = initRand(2207)
    for _ in 0..<RUNS:
      let (hold, other) = (rng.sample(HOLDS), rng.sample(HOLDS))
      var holds: seq[Hold]
      for i in 0..<100: holds.add(if i in 50..<55: other else: hold)
      let chances = rng.seen(holds, near = 0.7..0.8, far = 0.05..0.1)
      for held in lasting(chances, 0.05, COMMON): check held == hold


  test "hands that nobody sees stay as they were seen last":
    var rng = initRand(2204)
    for _ in 0..<RUNS:
      let hold = rng.sample(HOLDS)
      var chances: seq[Pairs[float]]
      for i in 0..<60:
        # Model that sees nothing says what is common.
        chances.add(
          if i in 15..44: COMMON
          else: rng.seen(@[hold], near = 0.9..0.99, far = 0.001..0.05)[0])
      for held in lasting(chances, STEP, COMMON): check held == hold


  test "hold that nobody sees for one moment stays, however far moments lie apart":
    # Past four seconds, unseen hold once gave way to none at all (2027-01-02).
    var rng = initRand(2208)
    for step in [STEP, 2.0, 5.0, 10.0, 30.0]:
      for _ in 0..<RUNS:
        let
          hold = rng.sample(HOLDS)
          seens = rng.seen(@[hold, hold], near = 0.9..0.99, far = 0.001..0.01)
        checkpoint &"`{hold}` is unseen `{step}` s after it was seen"
        check lasting(@[seens[0], COMMON, seens[1]], step, COMMON) == newSeqWith(3, hold)


  test "hold whose hands settled pose leaves apart is let go, and any other stays":
    var rng = initRand(2205)
    for _ in 0..<RUNS:
      let
        hold = rng.sample(HOLDS[1..^1])
        holds = newSeqWith(40, hold)
        chances = rng.seen(holds, near = 0.7..0.95, far = 0.001..0.05)
      check chances.lasting(STEP, COMMON) == holds
      for (gap, is_let_go) in [(0.25, false), (0.55, true)]:
        var gaps: seq[Pairs[float]]
        for _ in holds: gaps.add [[gap, gap], [gap, gap]]
        let doubted = refuted(chances, holds, gaps)
        for held in doubted.lasting(STEP, COMMON):
          for side in Side:
            if hold[side].isSome: check (held[side] == hold[side]) != is_let_go
        for moment, chance in chances:
          for a in Side:
            for b in Side:
              if hold[a] != some(b) or not is_let_go: check doubted[moment][a][b] == chance[a][b]


  test "doubt of hold grows evenly from gap that true hold can leave to one that refutes it":
    let hold: Hold = [some(Side.Right), none(Side)]
    var last = Inf
    for (gap, doubt) in [
      (0.0, 0.0), (GAP_HELD, 0.0), (0.35, 0.25), (0.4, 0.5), (0.45, 0.75), (GAP_REFUTED, 1.0),
      (2.0, 1.0)]:
      let
        chances = [[[0.1, 0.8], [0.1, 0.1]]]
        doubted = refuted(chances, [hold], [[[0.0, gap], [0.0, 0.0]]])[0][Side.Left][Side.Right]
      check abs(odds(0.8) - odds(max(doubted, CHANCE_LEAST)) -
        min(DOUBT * doubt, odds(0.8) - odds(CHANCE_LEAST))) < 1e-6
      check doubted <= last
      last = doubted
    check (GAP_HELD, GAP_REFUTED) == (0.3, 0.5)  # Both were measured, so neither moves unseen.


  test "hold gives its own pairs back, and no dance gives no hold":
    for hold in HOLDS:
      let pairs = hold.toPairs
      for a in Side:
        for b in Side: check (pairs[a][b] > 0.5) == (hold[a] == some(b))
    check lasting([], STEP, COMMON).len == 0

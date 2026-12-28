## Hold camera in room to geometry of pinhole, and what hides place to sight line walked in steps.

{.experimental: "strictFuncs".}

import std/[math, options, random, strformat, unittest]

import ../../capture/cameras
import ../../couple/[ask, braid, figure]
import ../../simulation/vector


const
  CAMERAS = 200  ## Stand so many cameras about couple.
  PLACES = 30  ## Look at so many places through each.
  SAME = 1e-9  ## Take two lengths as one within this.
  STEPS = 400  ## Walk sight line in so many steps.
  STEP_MISS = 0.004  ## Let walk miss part that sight line only grazes, in metres of its thickness.
  HOLDS: array[3, Hold] = [
    [none(Side), none(Side)], [some(Side.Right), some(Side.Left)],
    [some(Side.Left), some(Side.Right)]]  ## List ways that hands are joined.


func drawn(rng: var Rand, size: float): Vector =
  ## Draw place in room about couple.
  (rng.rand(-size..size), rng.rand(-size..size), rng.rand(0.1..2.2))


func stood(rng: var Rand): Camera =
  ## Stand camera three metres or so off couple, looking at them.
  let round = rng.rand(0.0..TAU)
  initCamera(
    (cos(round) * rng.rand(1.5..4.0), sin(round) * rng.rand(1.5..4.0), rng.rand(0.4..2.6)),
    rng.drawn(0.3), degToRad(rng.rand(30.0..100.0)), rng.rand(0.4..1.8)).rolled(rng.rand(-0.3..0.3))


suite "Internal: Cameras":
  test "place that camera sees is found again from picture and how far off it is":
    var
      rng = initRand(1908)
      count = 0
    for _ in 0..<CAMERAS:
      let camera = rng.stood
      for _ in 0..<PLACES:
        let
          place = rng.drawn(1.5)
          seen = camera.seen(place)
        if seen.isNone: continue
        inc count
        check distance(camera.toRoom(seen.get), place) < SAME
        check abs(seen.get.down) <= 0.5 and abs(seen.get.across) <= 0.5 * camera.aspect
    check count > CAMERAS * PLACES div 5


  test "target falls in middle, and place over it falls above middle":
    var rng = initRand(1909)
    for _ in 0..<CAMERAS:
      let
        target = rng.drawn(0.3)
        camera = initCamera((3.0, rng.rand(-1.0..1.0), 1.4), target, 1.0, 1.0)
        (middle, over) = (camera.seen(target).get, camera.seen(target + (0.0, 0.0, 0.1)).get)
      check abs(middle.across) < SAME and abs(middle.down) < SAME
      check over.down < 0.0 and abs(over.across) < SAME


  test "opening of lens spans picture from top to bottom, and nothing past it is seen":
    for opening in [30.0, 58.0, 90.0]:
      let camera = initCamera((0.0, 0.0, 1.0), (0.0, 1.0, 1.0), degToRad(opening), 0.6)
      for (share, is_in) in [(0.999, true), (1.001, false)]:
        let
          up = tan(degToRad(0.5 * opening) * share)
          aside = tan(degToRad(0.5 * opening)) * 0.6 * share
        for side in [-1.0, 1.0]:
          check camera.seen((0.0, 1.0, 1.0 + up * side)).isSome == is_in
          check camera.seen((aside * side, 1.0, 1.0)).isSome == is_in
      check camera.seen((0.0, -1.0, 1.0)).isNone  # Behind it.


  test "camera that is rolled turns picture other way, and keeps every length in it":
    let camera = initCamera((0.0, -3.0, 1.2), (0.0, 0.0, 1.2), 1.0, 1.0)
    for by in [-0.4, 0.1, 1.2]:
      let
        (plain, rolled) = (
          camera.seen((0.0, 0.0, 1.7)).get, camera.rolled(by).seen((0.0, 0.0, 1.7)).get)
      check abs(hypot(plain.across, plain.down) - hypot(rolled.across, rolled.down)) < SAME
      # Hand that turns camera clockwise sees upright post lean anticlockwise.
      check sgn(rolled.across) == -sgn(by)


  test "camera that looks straight up or down still has three square axes":
    for (target, ahead) in [((1.0, 2.0, 9.0), 1.0), ((1.0, 2.0, -9.0), -1.0)]:
      let camera = initCamera((1.0, 2.0, 1.0), target, 1.0, 1.0)
      check camera.ahead == (0.0, 0.0, ahead)
      for (a, b, want) in [
        (camera.right, camera.right, 1.0), (camera.up, camera.up, 1.0),
        (camera.right, camera.up, 0.0), (camera.right, camera.ahead, 0.0),
        (camera.up, camera.ahead, 0.0)]: check abs(dot(a, b) - want) < SAME
      check camera.seen((1.1, 2.0, 1.0 + ahead)).isSome


  test "joint lies inside its own arm and hand that holds it, and inside no other part":
    for hold in HOLDS:
      let figure = initFigure(hold)
      for arm in Arm:
        for i in 0..<figure.capsules.len:
          let
            part = figure.capsules[i]
            is_own = part.arm == some(arm)
            is_holding = part.part == Part.Hand and part.arm.isSome and hold.link(arm).isSome and
              hold.link(part.arm.get) == hold.link(arm)
          check (uint8(i) in figure.limbs(arm)) == (is_own or is_holding)
        # One hand of partner is inside where arm is joined, so its own parts are not all.
        var others = 0
        for i in figure.limbs(arm):
          if figure.capsules[i].arm != some(arm): inc others
        check (others > 0) == hold.link(arm).isSome


  test "part hides place just where sight line, walked in steps, passes through it":
    var
      rng = initRand(1910)
      hidden, open = 0
    for hold in HOLDS:
      for follow in [0.0, PI]:
        let ask = Ask(hold: hold, level: [Level.High, Level.High], turned: [0.0, follow])
        var figure = initFigure(hold)
        figure.place(ask.turned, laid(ask, layout(ask, 0)))
        for _ in 0..<CAMERAS div 6:
          let camera = rng.stood
          for arm in Arm:
            let
              place = figure.wrist(arm)
              clear = figure.limbs(arm)
              found = figure.hides(camera, place, clear)
            # Walk line, and keep deepest it comes into any part.
            var deepest = -Inf
            for i in 0..<figure.capsules.len:
              if uint8(i) in clear: continue
              let
                part = figure.capsules[i]
                (a, z) = (figure.spots[part.a].at, figure.spots[part.z].at)
              for step in 0..STEPS:
                let
                  at = camera.at + (place - camera.at) * (float(step) / STEPS)
                  near = closest(at, at, a, z)
                  thick = part.radius_a + (part.radius_z - part.radius_a) * near.u
                deepest = max(deepest, thick - near.gap)
            checkpoint &"{hold}, `{arm}`: found `{found}`, deepest `{deepest:.4f}`"
            if abs(deepest) < STEP_MISS: continue
            check found.isSome == (deepest > 0.0)
            if found.isSome: inc hidden else: inc open
    check hidden > 50 and open > 50

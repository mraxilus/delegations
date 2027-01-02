## Write dances out by hand, for each suite that plays couple through score.
##
##   Each is short, so that law plays it again and again, and each asks one thing that is hard.
##   Dance that was played is read back here too, as score that leads every arm where it went.

{.experimental: "strictFuncs".}

import std/math

import ../couple/[ask, dance, figure, score]
import ../couple/dance {.all.}
import ../simulation/vector


const
  BEARING_SWAP* = degToRad(140.0)  ## Lay hand so far round partner's back, in score below.
  HEIGHT_SWAP* = 1.15
  FIRM_LED* = 4.0  ## Take each arm of led dance this firmly, as `FIRM_CARRY` is.
  STOPS_EACH* = 3  ## Take every third moment of dance as stop, when it is read back off itself.

const SCORE_SWAP* = Score(  #  Write dance out: turn, swap of hands, half turn, hand on back, out.
  rate: 60.0,
  stature: [1.04, 0.97],
  stations: stations([
    (0.0, Station(apart: 0.70)),
    (0.8, Station(apart: 0.70)),
    (1.8, Station(apart: 0.70, turned: [0.0, TAU])),
    (2.6, Station(apart: 0.65, turned: [0.0, TAU])),
    (3.4, Station(apart: 0.60, turned: [0.0, 1.5 * TAU])),
    (4.6, Station(apart: 0.60, turned: [0.0, 1.5 * TAU])),
    (5.4, Station(apart: 0.70, turned: [0.0, 2.0 * TAU])),
    (6.0, Station(apart: 0.70, turned: [0.0, 2.0 * TAU])),
  ], 60.0),
  helds: @[
    Held(link: Side.Left, hand: Side.Right, time_from: 0.0, time_to: 2.3),
    Held(link: Side.Right, hand: Side.Right, time_from: 2.3, time_to: 6.1),
  ],
  resteds: @[
    Rested(arm: Arm.LeadLeft, stops: @[
      (3.7, initPlace(BEARING_SWAP, HEIGHT_SWAP)), (4.5, initPlace(BEARING_SWAP, HEIGHT_SWAP)),
    ]),
  ],
  lifts: @[
    Lift(link: Side.Left, time: 0.0, height: 1.10),
    Lift(link: Side.Left, time: 0.8, height: 1.80),
    Lift(link: Side.Left, time: 1.9, height: 1.15),
    Lift(link: Side.Right, time: 2.3, height: 1.15),
    Lift(link: Side.Right, time: 2.7, height: 1.80),
    Lift(link: Side.Right, time: 5.4, height: 1.15),
  ],
)


const SCORE_SEATED* = Score(  #  Write hold out that turns to palm on palm, before chest of lead.
  rate: 60.0,
  stature: [1.04, 0.97],
  stations: stations([(0.0, Station(apart: 0.60)), (3.0, Station(apart: 0.60))], 60.0),
  helds: @[Held(
    link: Side.Left, hand: Side.Right, time_from: 0.0, time_to: 3.1, palms: @[1.0..2.0])],
  seateds: @[Seated(link: Side.Left, stops: @[
    (1.2, Dancer.Lead, initPlace(0.0, 1.2), 0.10), (1.8, Dancer.Lead, initPlace(0.0, 1.2), 0.10),
  ])],
)


const SCORE_SHORT* = Score(  #  Write short dance out, one hand held: cheap to play again and again.
  rate: 12.0,
  stature: [1.0, 1.0],
  stations: stations([
    (0.0, Station(apart: 0.60)),
    (0.5, Station(apart: 0.60)),
    (1.5, Station(apart: 0.60, turned: [0.0, 0.7 * PI])),
    (2.0, Station(apart: 0.60, turned: [0.0, 0.7 * PI])),
  ], 12.0),
  helds: @[Held(link: Side.Left, hand: Side.Right, time_from: 0.0, time_to: 2.1)],
  lifts: @[
    Lift(link: Side.Left, time: 0.0, height: 1.10), Lift(link: Side.Left, time: 0.8, height: 1.80),
  ],
)


#  Turn lead away by right, left hand held low, and take both of lead's hands behind own back.
let SCORE_BEHIND* = Score(
  rate: 60.0,
  stature: [1.0, 1.0],
  stations: stations([
    (0.0, Station(apart: 0.75)),
    (0.6, Station(apart: 0.75)),
    (1.8, Station(apart: 0.65, turned: [-PI, 0.0])),
    (4.0, Station(apart: 0.65, turned: [-PI, 0.0])),
  ], 60.0),
  helds: @[Held(link: Side.Left, hand: Side.Right, time_from: 0.0, time_to: 4.1)],
  lifts: @[Lift(link: Side.Left, time: 0.0, height: 1.05)],
  kepts: @[
    Kept(arm: Arm.LeadLeft, firm: FIRM_CARRY, stops: @[
      (1.3, carryTo((0.10, 0.0, -0.42))), (1.8, carryTo((-0.06, -0.26, -0.36))),
      (4.0, carryTo((-0.06, -0.26, -0.36))),
    ]),
    Kept(arm: Arm.LeadRight, firm: FIRM_CARRY, stops: @[
      (2.6, carryTo((0.0, -0.22, -0.44))), (3.4, carryTo((0.0, -0.22, -0.44))),
    ]),
  ],
)


func toCarry*(figure: Figure, arm: Arm, size: float): Carry =
  ## Read arm of couple as placed off its own shoulder, outward first.
  let
    chest = figure.chests[arm.dancer]
    shoulder = figure.spots[SPOTS_ARM * ord(arm)].at
  func own(at: Vector): Vector =
    ## Read one joint so.
    let v = (at - shoulder) * (1.0 / size)
    (dot(v, chest.right) * arm.hand, dot(v, chest.fore), dot(v, chest.up))
  (elbow: own(figure.elbow(arm)), wrist: own(figure.wrist(arm)))


func toScoreLed*(dance: Dance, stops_each: int): Score =
  ## Read every arm of played dance back as stops, off shoulder that rides with it.
  result = dance.score
  result.kepts = @[]
  for i in 0..<result.stations.len:
    result.stations[i].apart = dance.poses[i][APART]
    for who in Dancer: result.stations[i].waists[who] = dance.poses[i][who.waist]
  for arm in Arm:
    var kept = Kept(arm: arm, firm: FIRM_LED)
    for i in countup(0, dance.poses.high, stops_each):
      kept.stops.add (
        float(i) / result.rate, dance.placed(i).toCarry(arm, result.stature[arm.dancer]))
    kept.stops[^1].time = float(dance.poses.high) / result.rate
    result.kepts.add kept


func trouble*(dance: Dance): int =
  ## Count what is wrong anywhere in dance, moment that is blocked weighed as repair weighs it.
  WEIGHT_BLOCKED * dance.blocked.len + dance.overrun.len + dance.hasty.len

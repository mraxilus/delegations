## Write down thirteen seconds of social salsa, as read by eye off video, for couple to dance.
##
##   Video is `jiSODAi7g5M` on YouTube: two dancers at Paris International Salsa Congress of 2016.
##     Stretch holds swaps, wraps, blocks, three spins past whole turn, and pass behind lead's back.
##     Video itself is not in repository, and neither is any picture of it.
##   Time is that of video, in seconds, so any line here can be held against its frame.
##   Facings and axis are in degrees about upright, anticlockwise from above.
##     Nought looks at camera, and 90 to right of picture; whole turns are kept.
##     Camera moves with dancers, so each line is read against picture of its own moment.
##   Places of hands are from their own shoulder, out, ahead and up, for `HUMAN` size.
##   What picture hides is inferred: hand that goes behind back and comes out of it was behind it.
##     Cost: facing is read to some 15 degrees, and hand to some 10 cm: expected, and not measured.

{.experimental: "strictFuncs".}

import std/math

import ../simulation/vector
import ./[ask, braid, dance, figure]


type
  Mark = tuple[time, value: float]  ## Define one reading, at time of video.

  Way = object  ## Define way one arm is taken, as places at times of video.
    arm: Arm
    firm: float  ## Hold how firmly, as share of `FIRM_CARRY`.
    hint: Vector  ## Hold which way elbow points.
    stops: seq[tuple[time: float, wrist: Vector]]

const  #  Bound stretch, and set sizes of dancers.
  TIME_FROM* = 4.25  ## Start here in video.
  TIME_TO* = 17.5
  STATURES: array[Dancer, float] = [1.05, 0.97]
  ELBOW_OUT: Vector = (1.0, 0.0, -0.2)  ## Turn elbow of raised or straight arm out to side.
  ELBOW_UP: Vector = (0.4, 0.3, 1.0)  ## Turn elbow up, over hand that hangs from it.
  ELBOW_WIDE: Vector = (1.0, -0.1, -0.6)  ## Turn elbow out and little down, hand by own head.

const  #  Say which way each dancer faces, where follow stands from lead, and how far.
  FACINGS_LEAD: seq[Mark] = @[
    (4.25, 55.0), (4.58, 65.0), (4.92, 70.0), (5.25, 60.0), (5.58, 60.0), (5.92, 25.0),
    (6.25, -5.0), (6.58, -15.0), (7.0, -10.0), (7.5, -10.0), (8.0, 0.0), (8.25, 20.0),
    (8.42, 40.0), (8.58, 50.0), (8.92, 70.0), (9.25, 85.0), (9.67, 80.0), (9.75, 68.0),
    (9.92, 35.0), (10.42, 22.0), (10.75, 8.0), (11.17, 8.0), (11.33, 25.0), (11.42, 45.0),
    (11.5, 65.0), (11.67, 76.0), (12.0, 80.0), (12.67, 80.0), (12.83, 110.0), (13.0, 165.0),
    (13.25, 205.0), (13.5, 230.0), (13.75, 265.0), (14.0, 322.0), (14.5, 325.0), (15.0, 300.0),
    (15.25, 234.0), (15.5, 182.0), (16.0, 186.0), (16.25, 212.0), (16.5, 236.0), (16.75, 272.0),
    (17.0, 325.0), (17.5, 350.0),
  ]
  FACINGS_FOLLOW: seq[Mark] = @[
    (4.25, -62.0), (4.92, -62.0), (5.08, -48.0), (5.25, -18.0), (5.42, 55.0), (5.55, 98.0),
    (5.67, 82.0), (5.75, 40.0), (5.83, -45.0), (5.92, -90.0), (6.0, -150.0), (6.08, -215.0),
    (6.17, -268.0), (6.25, -325.0), (6.33, -360.0), (6.42, -392.0), (6.5, -435.0),
    (6.58, -490.0), (6.67, -540.0), (6.75, -590.0), (6.83, -625.0), (6.92, -638.0),
    (7.5, -640.0), (7.9, -636.0), (8.25, -622.0), (8.33, -592.0), (8.42, -545.0), (8.5, -480.0),
    (8.58, -410.0), (8.67, -365.0), (8.75, -325.0), (8.83, -250.0), (8.92, -182.0),
    (9.0, -130.0), (9.08, -82.0), (9.17, -45.0), (9.25, -32.0), (9.42, -45.0), (9.58, -75.0),
    (9.75, -75.0), (9.92, -52.0), (10.17, -55.0), (10.33, -75.0), (10.45, -85.0), (10.67, -75.0),
    (10.75, -115.0), (10.83, -170.0), (10.92, -205.0), (11.0, -235.0), (11.08, -265.0),
    (11.17, -295.0), (11.25, -320.0), (11.33, -345.0), (11.42, -375.0), (11.5, -405.0),
    (11.67, -415.0), (12.0, -420.0), (12.5, -416.0), (12.83, -443.0), (13.33, -440.0),
    (13.5, -428.0), (13.58, -390.0), (13.67, -355.0), (13.75, -290.0), (13.83, -215.0),
    (13.92, -165.0), (14.0, -112.0), (14.08, -58.0), (14.17, -5.0), (14.33, 35.0), (14.5, 68.0),
    (14.75, 82.0), (15.0, 88.0), (15.17, 25.0), (15.33, -38.0), (15.5, -55.0), (16.0, -65.0),
    (16.12, -48.0), (16.25, 5.0), (16.33, 55.0), (16.42, 112.0), (16.5, 165.0), (16.58, 222.0),
    (16.67, 282.0), (16.75, 342.0), (16.83, 398.0), (16.92, 425.0), (17.0, 440.0),
    (17.25, 456.0), (17.5, 460.0),
  ]
  AXES: seq[Mark] = @[
    (4.25, 90.0), (5.08, 88.0), (5.25, 80.0), (5.42, 70.0), (5.58, 45.0), (5.75, -10.0),
    (5.92, -45.0), (6.08, -60.0), (6.42, -75.0), (7.0, -82.0), (7.9, -75.0), (8.08, -65.0),
    (8.25, -35.0), (8.42, 10.0), (8.58, 55.0), (8.75, 70.0), (8.92, 80.0), (9.25, 90.0),
    (9.92, 98.0), (10.17, 108.0), (10.33, 122.0), (10.42, 142.0), (10.5, 168.0), (10.58, 192.0),
    (10.67, 212.0), (10.83, 227.0), (11.0, 225.0), (11.17, 214.0), (11.33, 195.0),
    (11.42, 165.0), (11.5, 132.0), (11.58, 112.0), (11.75, 96.0), (12.0, 90.0), (12.67, 90.0),
    (12.83, 110.0), (12.92, 135.0), (13.0, 168.0), (13.17, 208.0), (13.33, 240.0), (13.5, 260.0),
    (13.67, 272.0), (15.0, 270.0), (15.17, 225.0), (15.33, 160.0), (15.5, 130.0), (15.83, 135.0),
    (16.0, 170.0), (16.17, 212.0), (16.33, 238.0), (16.5, 252.0), (16.83, 270.0), (17.0, 278.0),
    (17.25, 285.0), (17.5, 300.0),
  ]
  APARTS: seq[Mark] = @[
    (4.25, 0.75), (4.6, 0.92), (4.92, 0.92), (5.08, 0.75), (5.25, 0.52), (5.42, 0.46),
    (5.58, 0.46), (5.75, 0.52), (5.92, 0.62), (6.6, 0.66), (7.0, 0.70), (7.5, 0.62), (7.9, 0.48),
    (8.25, 0.47), (8.42, 0.47), (8.58, 0.52), (8.75, 0.58), (9.08, 0.65), (9.25, 0.62),
    (9.42, 0.55), (9.58, 0.52), (9.92, 0.60), (10.25, 0.58), (10.42, 0.62), (10.67, 0.60),
    (10.92, 0.58), (11.25, 0.56), (11.45, 0.52), (11.58, 0.52), (11.75, 0.62), (12.0, 0.78),
    (12.33, 0.72), (12.67, 0.55), (12.83, 0.50), (13.0, 0.52), (13.17, 0.49), (13.5, 0.55),
    (13.83, 0.75), (14.5, 0.85), (14.83, 0.65), (15.0, 0.48), (15.33, 0.46), (15.83, 0.47),
    (16.17, 0.52), (16.5, 0.55), (16.83, 0.60), (17.17, 0.72), (17.5, 0.52),
  ]

const HELDS = [  #  List holds: hand of lead, hand of follow, from and to.
  (Side.Right, Side.Left, 4.45, 5.72),
  (Side.Left, Side.Right, 5.55, 10.42),
  (Side.Right, Side.Left, 10.56, 11.22),
  (Side.Left, Side.Right, 10.97, 12.1),
  (Side.Right, Side.Left, 11.85, 12.1),
  (Side.Left, Side.Right, 16.05, 17.6),
]

#  List hands on partner: bearing from straight ahead, anticlockwise in degrees, height, from, to.
const RESTEDS = [
  (Arm.LeadRight, -80.0, 1.0, 7.35, 8.2),
  (Arm.LeadRight, 165.0, 1.50, 8.98, 9.5),
  (Arm.LeadRight, 15.0, 0.95, 12.28, 12.52),
  (Arm.LeadLeft, 10.0, 1.05, 13.27, 13.6),
  (Arm.LeadRight, 130.0, 1.18, 14.2, 15.75),
  (Arm.LeadLeft, -70.0, 0.95, 14.98, 15.17),
  (Arm.LeadRight, 140.0, 1.2, 16.95, 17.6),
]

const LIFTS: array[Side, seq[Mark]] = [  #  List heights asked of each connection.
  @[
    (5.55, 1.35), (5.7, 1.60), (5.85, 1.85), (6.6, 1.70), (6.75, 1.45), (6.92, 1.22),
    (7.05, 0.98), (7.2, 0.85), (7.55, 0.88), (7.67, 1.05), (7.77, 1.35), (7.83, 1.32),
    (7.95, 1.05), (8.08, 1.02), (8.2, 1.30), (8.33, 1.75), (8.45, 1.85), (8.85, 1.60),
    (8.95, 1.35), (9.1, 1.05), (9.25, 0.88), (9.5, 0.95), (9.7, 1.03), (10.42, 0.98),
    (10.97, 0.98), (11.3, 0.95), (11.5, 0.92), (11.7, 1.15), (11.9, 1.38), (12.02, 1.45),
    (16.05, 1.50), (16.17, 1.85), (16.6, 1.75), (16.75, 1.45), (16.85, 1.08),
  ],
  @[
    (4.45, 1.10), (4.75, 1.12), (5.1, 0.98), (5.3, 1.0), (10.56, 1.70), (10.8, 1.82),
    (10.95, 1.72), (11.05, 1.55), (11.2, 1.45), (11.85, 1.32), (12.0, 1.12), (12.1, 0.98),
  ],
]

#  List ways of arms that holds and heights leave open.
const WAYS = [
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_UP, stops: @[
    (4.25, (-0.10, 0.36, -0.28)), (4.6, (-0.10, 0.42, -0.14)), (4.9, (-0.06, 0.42, -0.08)),
    (5.1, (-0.02, 0.44, 0.05)), (5.3, (0.05, 0.45, 0.0)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (6.72, (0.30, 0.24, 0.06)), (6.85, (0.30, 0.24, -0.04)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.25, hint: ELBOW_HANGS, stops: @[
    (7.7, (0.28, 0.28, -0.12)), (7.85, (0.28, 0.28, -0.12)), (7.95, (0.16, 0.18, -0.42)),
    (8.1, (0.16, 0.20, -0.42)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.125, hint: ELBOW_HANGS, stops: @[
    (10.48, (0.10, -0.12, -0.40)), (10.62, (-0.10, -0.24, -0.36)),
    (11.18, (-0.10, -0.24, -0.38)), (11.33, (0.05, 0.0, -0.48)), (11.42, (0.0, 0.2, -0.42)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (12.5, (0.04, 0.14, -0.48)), (12.95, (0.05, 0.10, -0.50)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (13.7, (-0.02, 0.42, -0.36)), (14.0, (-0.02, 0.32, -0.40)), (14.7, (0.05, 0.22, -0.44)),
    (14.85, (0.04, 0.38, -0.44)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (15.3, (0.15, 0.25, -0.40)), (15.5, (0.30, 0.12, -0.36)), (15.85, (0.28, 0.20, -0.25)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.25, hint: ELBOW_HANGS, stops: @[
    (16.72, (0.0, 0.44, 0.0)), (16.85, (-0.04, 0.42, -0.20)), (17.0, (0.02, 0.32, -0.32)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (7.05, (0.25, 0.20, -0.38)), (7.25, (0.36, 0.08, -0.42)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (8.65, (-0.10, 0.24, -0.12)), (8.8, (-0.05, 0.36, -0.02)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.5, hint: ELBOW_WIDE, stops: @[
    (9.62, (-0.05, 0.40, 0.12)), (9.75, (0.0, 0.30, 0.30)), (9.85, (0.12, 0.16, 0.28)),
    (10.0, (0.22, 0.12, 0.24)), (10.45, (0.24, 0.08, 0.28)), (10.6, (0.26, -0.02, 0.34)),
    (10.8, (0.26, -0.04, 0.36)), (10.92, (0.24, 0.02, 0.30)), (11.02, (0.20, 0.12, 0.20)),
    (11.17, (0.08, 0.20, 0.04)), (11.3, (-0.02, 0.17, -0.05)), (11.42, (-0.06, 0.18, -0.05)),
    (11.55, (-0.18, 0.25, 0.02)), (11.75, (-0.14, 0.32, 0.08)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (12.68, (0.07, 0.05, -0.53)), (13.0, (0.08, 0.08, -0.50)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (13.85, (-0.02, 0.42, -0.28)), (14.05, (0.02, 0.46, -0.24)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (15.85, (0.26, 0.30, -0.22)), (16.0, (0.16, 0.30, -0.30)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (5.8, (-0.02, 0.34, -0.28)), (5.92, (-0.02, 0.34, -0.06)), (6.1, (0.0, 0.32, 0.06)),
    (6.2, (0.05, 0.20, 0.26)), (6.32, (0.0, 0.10, 0.38)), (6.68, (-0.02, 0.08, 0.38)),
    (6.78, (0.05, 0.15, 0.42)), (6.95, (0.05, 0.35, 0.10)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (7.7, (0.04, 0.32, 0.10)), (8.05, (0.04, 0.32, 0.05)), (8.25, (0.15, 0.0, -0.46)),
    (8.45, (0.14, 0.02, -0.50)), (8.6, (0.0, 0.24, -0.44)), (8.8, (-0.02, 0.28, -0.42)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (9.15, (0.02, 0.18, -0.42)), (9.4, (0.10, 0.10, -0.42)), (9.6, (-0.06, 0.20, -0.42)),
    (9.85, (-0.10, 0.20, -0.30)), (10.25, (-0.06, 0.24, -0.24)), (10.4, (0.0, 0.30, 0.06)),
    (10.5, (0.0, 0.34, 0.28)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (11.3, (-0.06, 0.40, 0.02)), (11.5, (0.0, 0.46, 0.02)), (11.75, (0.0, 0.47, 0.02)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (12.2, (0.05, 0.10, -0.52)), (12.3, (0.14, -0.10, -0.46)), (12.40, (0.42, -0.05, -0.06)),
    (12.48, (0.38, 0.0, 0.24)), (12.58, (0.22, 0.05, 0.42)), (12.88, (0.08, 0.12, 0.44)),
    (13.0, (0.0, 0.42, 0.26)), (13.1, (0.0, 0.50, 0.12)), (13.25, (0.02, 0.47, -0.18)),
    (13.4, (0.02, 0.48, 0.0)), (13.5, (0.0, 0.34, 0.32)), (13.6, (-0.04, 0.14, 0.44)),
    (14.33, (-0.04, 0.14, 0.44)), (14.5, (0.05, 0.10, 0.44)), (14.8, (0.05, 0.10, 0.42)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (15.25, (0.25, 0.28, -0.12)), (15.4, (0.22, 0.25, -0.22)), (15.55, (0.02, 0.25, -0.40)),
    (15.75, (0.05, 0.10, -0.52)), (15.95, (0.16, 0.0, -0.50)), (16.1, (0.32, 0.0, -0.36)),
    (16.25, (0.20, 0.15, -0.40)), (16.5, (0.0, 0.25, -0.32)), (16.7, (-0.10, 0.22, -0.28)),
    (16.85, (0.0, 0.35, 0.0)), (17.0, (0.02, 0.42, 0.06)), (17.6, (0.02, 0.42, 0.06)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (4.25, (0.02, 0.24, -0.02)), (4.75, (0.05, 0.28, 0.02)), (5.0, (0.02, 0.32, 0.08)),
    (5.15, (0.04, 0.30, 0.18)), (5.25, (0.04, 0.22, 0.36)), (5.35, (0.02, 0.20, 0.43)),
    (5.45, (0.02, 0.42, 0.24)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.25, hint: ELBOW_OUT, stops: @[
    (5.55, (0.10, 0.50, 0.06)), (5.66, (0.10, 0.50, 0.06)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.25, hint: ELBOW_OUT, stops: @[
    (6.72, (0.02, 0.50, 0.16)), (6.82, (0.02, 0.52, 0.06)), (6.95, (0.0, 0.50, -0.12)),
    (7.15, (0.0, 0.44, -0.32)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.5, hint: ELBOW_OUT, stops: @[
    (7.7, (0.02, 0.52, -0.06)), (7.85, (0.02, 0.52, -0.06)), (7.95, (0.0, 0.48, -0.24)),
    (8.1, (0.0, 0.46, -0.26)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (10.52, (-0.04, 0.28, -0.36)), (10.85, (0.06, 0.18, -0.42)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (12.25, (-0.05, 0.38, -0.30)), (12.42, (-0.02, 0.24, -0.36)), (12.55, (0.05, 0.36, 0.10)),
    (12.65, (0.06, 0.44, 0.20)), (12.88, (0.06, 0.42, 0.22)), (12.98, (0.30, -0.04, 0.24)),
    (13.1, (0.28, 0.0, 0.16)), (13.22, (0.02, 0.18, -0.25)), (13.36, (0.0, 0.22, -0.20)),
    (13.48, (-0.04, 0.34, 0.20)), (13.6, (-0.04, 0.14, 0.44)), (14.3, (-0.04, 0.14, 0.44)),
    (14.4, (0.30, 0.0, 0.26)), (14.5, (0.47, -0.05, 0.02)), (14.62, (0.30, 0.0, -0.36)),
    (14.75, (-0.04, 0.32, -0.28)), (14.88, (-0.05, 0.38, -0.16)), (15.0, (-0.04, 0.34, -0.18)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (15.45, (0.0, 0.42, 0.02)), (15.8, (-0.02, 0.44, 0.02)), (15.95, (0.02, 0.42, 0.06)),
  ]),
]


func at(marks: seq[Mark], time: float): float =
  ## Read value at any time, on curve through its marks that never passes any of them.
  ##   Slope at mark is harmonic mean of slopes either side, and nought where value turns back.
  var k = 0
  while k < marks.high - 1 and marks[k+1].time <= time: inc k
  let
    (before, after) = (marks[k], marks[k+1])
    span = after.time - before.time
    s = clamp((time - before.time) / span, 0.0, 1.0)
    (s2, s3) = (s * s, s * s * s)

  func slope(i: int): float =
    ## Read slope of curve at one mark.
    if i == 0 or i == marks.high: return 0.0
    let
      last = (marks[i].value - marks[i-1].value) / (marks[i].time - marks[i-1].time)
      next = (marks[i+1].value - marks[i].value) / (marks[i+1].time - marks[i].time)
    if last * next <= 0.0: 0.0 else: 2.0 * last * next / (last + next)
  (2.0 * s3 - 3.0 * s2 + 1.0) * before.value + (s3 - 2.0 * s2 + s) * slope(k) * span +
      (3.0 * s2 - 2.0 * s3) * after.value + (s3 - s2) * slope(k + 1) * span


func initScoreSocial*(rate = 60.0): Score =
  ## Write whole stretch as score, from nought.
  result = Score(rate: rate, stature: STATURES)
  for i in 0..int(round((TIME_TO - TIME_FROM) * rate)):
    let
      time = TIME_FROM + float(i) / rate
      axis = AXES.at(time)
    result.stations.add Station(
      axis: degToRad(axis - 90.0),
      apart: APARTS.at(time),
      turned: [
        degToRad(FACINGS_LEAD.at(time) - axis), degToRad(FACINGS_FOLLOW.at(time) - axis + 180.0)
      ],
    )
  for (link, hand, time_from, time_to) in HELDS:
    result.helds.add Held(
      link: link, hand: hand, time_from: time_from - TIME_FROM, time_to: time_to - TIME_FROM)
  for (arm, bearing, height, time_from, time_to) in RESTEDS:
    result.resteds.add Rested(
      arm: arm,
      site: initSite(degToRad(bearing), height),
      time_from: time_from - TIME_FROM,
      time_to: time_to - TIME_FROM,
    )
  for link in Side:
    for mark in LIFTS[link]:
      result.lifts.add Lift(link: link, time: mark.time - TIME_FROM, height: mark.value)
  for way in WAYS:
    var kept = Kept(arm: way.arm, firm: way.firm * FIRM_CARRY)
    for stop in way.stops:
      kept.stops.add (stop.time - TIME_FROM, carryTo(stop.wrist, way.hint))
    result.kepts.add kept

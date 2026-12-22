## Write down fifteen seconds of social salsa, as read by eye off video, for couple to dance.
##
##   Video is `jiSODAi7g5M` on YouTube: two dancers at Paris International Salsa Congress of 2016.
##     Stretch holds swaps, wraps, blocks, four spins past whole turn, and pass behind lead's back.
##     Video itself is not in repository, and neither is any picture of it.
##   Time is that of video, in seconds, so any line here can be held against its frame.
##   Facings and axis are in degrees about upright, anticlockwise from above.
##     Nought looks at camera, and 90 to right of picture; whole turns are kept.
##     Camera moves with dancers, so each line is read against picture of its own moment.
##     Facing is that of hips: head whips round ahead of them, by some 40 degrees in spin.
##   Follow ducks at 9.3 and dips at 18.3, and trunk here stands upright.
##     So hand that rests there lets go, and arm goes over her head; turn is kept whole.
##   Places of hands are from their own shoulder, out, ahead and up, for `HUMAN` size.
##   Every hand is read at every moment, and each contact at every frame.
##     `PROVENANCE.md`, `Reading a dance off video`, says how, and `tests/test_couple.nim` holds it.
##   What picture hides is inferred: hand that goes behind back and comes out of it was behind it.
##     So are left hand of follow at 7.1 to 7.6 and at 17.5 to 18, right hand of lead at 16.1 to
##         16.7, and both hands that turn follow by her waist from 17.9.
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


func round(bearing, height: float): Place = initPlace(degToRad(bearing), height)
  ## Name place round trunk: degrees from straight ahead, anticlockwise, and height.


const  #  Bound stretch, and set sizes of dancers.
  TIME_FROM* = 4.25  ## Start here in video.
  TIME_TO* = 19.65
  STATURES: array[Dancer, float] = [1.05, 0.97]
  SHOULDER_LEFT = initPlace(Side.Left)
  SHOULDER_RIGHT = initPlace(Side.Right)
  ELBOW_OUT: Vector = (1.0, 0.0, -0.2)  ## Turn elbow of raised or straight arm out to side.
  ELBOW_UP: Vector = (0.4, 0.3, 1.0)  ## Turn elbow up, over hand that hangs from it.
  ELBOW_BACK: Vector = (0.2, -1.0, -0.3)  ## Turn elbow back, as arm reaches out to its side.
  ELBOW_FORE: Vector = (0.0, 0.8, 0.5)  ## Turn elbow up before face, as hand lies on far shoulder.
  ELBOW_WIDE: Vector = (1.0, -0.1, -0.6)  ## Turn elbow out and little down, hand by own head.

const  #  Say which way each dancer faces, where follow stands from lead, and how far.
  FACINGS_LEAD: seq[Mark] = @[
    (4.25, 55.0), (4.58, 65.0), (4.92, 70.0), (5.25, 60.0), (5.58, 60.0), (5.92, 25.0),
    (6.25, -5.0), (6.58, -15.0), (7.0, -10.0), (7.5, -10.0), (8.0, 0.0), (8.25, 20.0), (8.42, 40.0),
    (8.58, 50.0), (8.92, 70.0), (9.25, 85.0), (9.67, 80.0), (9.75, 68.0), (9.92, 35.0),
    (10.42, 22.0), (10.75, 8.0), (11.17, 8.0), (11.33, 25.0), (11.42, 38.0), (11.5, 65.0),
    (11.67, 76.0), (12.0, 80.0), (12.67, 80.0), (12.83, 110.0), (13.0, 165.0), (13.25, 205.0),
    (13.5, 230.0), (13.75, 265.0), (14.0, 325.0), (14.3, 333.0), (14.6, 330.0), (14.83, 310.0),
    (15.0, 300.0), (15.25, 234.0), (15.5, 182.0), (16.0, 186.0), (16.25, 212.0), (16.5, 236.0),
    (16.75, 272.0), (17.0, 325.0), (17.5, 350.0), (17.75, 362.0), (18.0, 365.0), (18.5, 360.0),
    (18.83, 365.0), (19.1, 378.0), (19.3, 388.0), (19.65, 392.0),
  ]
  FACINGS_FOLLOW: seq[Mark] = @[
    (4.25, -62.0), (4.92, -62.0), (5.08, -48.0), (5.25, -18.0), (5.42, 55.0), (5.55, 98.0),
    (5.67, 82.0), (5.75, 40.0), (5.83, -45.0), (5.92, -90.0), (6.0, -150.0), (6.08, -215.0),
    (6.17, -268.0), (6.25, -325.0), (6.33, -360.0), (6.42, -392.0), (6.5, -435.0), (6.58, -490.0),
    (6.67, -540.0), (6.75, -590.0), (6.83, -625.0), (6.92, -638.0), (7.5, -640.0), (7.9, -636.0),
    (8.25, -622.0), (8.33, -592.0), (8.42, -545.0), (8.5, -480.0), (8.58, -410.0), (8.67, -365.0),
    (8.75, -325.0), (8.83, -250.0), (8.92, -182.0), (9.0, -130.0), (9.08, -82.0), (9.17, -45.0),
    (9.25, -32.0), (9.42, -45.0), (9.58, -75.0), (9.75, -75.0), (9.92, -52.0), (10.17, -55.0),
    (10.33, -75.0), (10.45, -85.0), (10.67, -75.0), (10.75, -115.0), (10.83, -170.0),
    (10.92, -198.0), (11.0, -215.0), (11.08, -236.0), (11.17, -262.0), (11.25, -290.0),
    (11.33, -325.0), (11.42, -368.0), (11.5, -383.0), (11.58, -387.0), (11.71, -392.0),
    (11.83, -400.0), (12.0, -415.0), (12.2, -416.0), (12.33, -392.0), (12.5, -398.0),
    (12.62, -415.0), (12.83, -443.0), (13.33, -440.0), (13.5, -428.0), (13.58, -390.0),
    (13.67, -355.0), (13.75, -290.0), (13.83, -215.0), (13.88, -188.0), (13.92, -165.0),
    (14.0, -140.0), (14.04, -118.0), (14.08, -85.0), (14.12, -45.0), (14.17, -10.0), (14.25, 15.0),
    (14.33, 35.0), (14.5, 60.0), (14.75, 82.0), (15.0, 88.0), (15.17, 25.0), (15.33, -38.0),
    (15.5, -38.0), (15.6, -50.0), (15.75, -60.0), (16.0, -65.0), (16.12, -48.0), (16.17, -20.0),
    (16.21, 8.0), (16.25, 38.0), (16.29, 72.0), (16.33, 108.0), (16.38, 143.0), (16.42, 163.0),
    (16.5, 186.0), (16.58, 218.0), (16.62, 245.0), (16.67, 280.0), (16.75, 342.0), (16.83, 395.0),
    (16.92, 425.0), (17.0, 440.0), (17.25, 452.0), (17.38, 450.0), (17.42, 440.0), (17.5, 418.0),
    (17.58, 395.0), (17.67, 380.0), (17.75, 378.0), (17.79, 382.0), (17.83, 395.0), (17.88, 426.0),
    (17.92, 463.0), (17.96, 502.0), (18.0, 535.0), (18.08, 558.0), (18.17, 582.0), (18.33, 600.0),
    (18.5, 605.0), (18.67, 588.0), (18.83, 575.0), (19.0, 578.0), (19.08, 590.0), (19.17, 612.0),
    (19.25, 638.0), (19.33, 668.0), (19.42, 678.0), (19.5, 678.0), (19.65, 660.0),
  ]
  AXES: seq[Mark] = @[
    (4.25, 90.0), (5.08, 88.0), (5.25, 80.0), (5.42, 70.0), (5.58, 45.0), (5.75, -10.0),
    (5.92, -45.0), (6.08, -60.0), (6.42, -75.0), (7.0, -82.0), (7.9, -75.0), (8.08, -65.0),
    (8.25, -35.0), (8.42, 10.0), (8.58, 55.0), (8.75, 70.0), (8.92, 80.0), (9.25, 90.0),
    (9.92, 98.0), (10.17, 108.0), (10.33, 122.0), (10.42, 142.0), (10.5, 168.0), (10.58, 192.0),
    (10.67, 212.0), (10.83, 227.0), (11.0, 225.0), (11.17, 214.0), (11.33, 195.0), (11.42, 165.0),
    (11.5, 132.0), (11.58, 112.0), (11.75, 96.0), (12.0, 90.0), (12.67, 90.0), (12.83, 110.0),
    (12.92, 135.0), (13.0, 168.0), (13.17, 208.0), (13.33, 240.0), (13.5, 260.0), (13.67, 272.0),
    (15.0, 270.0), (15.17, 225.0), (15.33, 160.0), (15.5, 130.0), (15.83, 135.0), (16.0, 170.0),
    (16.17, 212.0), (16.33, 238.0), (16.5, 252.0), (16.83, 270.0), (17.0, 278.0), (17.25, 285.0),
    (17.5, 316.0), (17.58, 338.0), (17.67, 355.0), (17.75, 360.0), (17.83, 376.0), (17.92, 372.0),
    (18.0, 365.0), (18.17, 358.0), (18.33, 345.0), (18.5, 335.0), (18.67, 360.0), (18.83, 393.0),
    (18.92, 407.0), (19.04, 402.0), (19.17, 384.0), (19.33, 370.0), (19.65, 365.0),
  ]
  APARTS: seq[Mark] = @[
    (4.25, 0.80), (4.6, 1.02), (4.88, 1.10), (5.08, 0.80), (5.25, 0.56), (5.42, 0.46), (5.58, 0.46),
    (5.75, 0.52), (5.92, 0.62), (6.6, 0.66), (7.0, 0.70), (7.5, 0.62), (7.9, 0.48), (8.25, 0.47),
    (8.42, 0.47), (8.58, 0.52), (8.75, 0.58), (9.08, 0.65), (9.25, 0.62), (9.42, 0.55),
    (9.58, 0.52), (9.92, 0.60), (10.25, 0.58), (10.42, 0.64), (10.67, 0.74), (10.78, 0.76),
    (10.92, 0.66), (11.25, 0.57), (11.45, 0.52), (11.58, 0.52), (11.75, 0.64), (12.0, 0.90),
    (12.33, 0.80), (12.67, 0.58), (12.83, 0.50), (13.0, 0.52), (13.17, 0.49), (13.5, 0.55),
    (13.83, 0.75), (14.25, 0.86), (14.6, 0.85), (14.83, 0.68), (15.0, 0.48), (15.33, 0.46),
    (15.83, 0.47), (16.17, 0.52), (16.5, 0.55), (16.83, 0.60), (17.17, 0.72), (17.35, 0.62),
    (17.5, 0.48), (17.6, 0.38), (17.75, 0.36), (17.9, 0.36), (18.0, 0.38), (18.2, 0.46),
    (18.5, 0.5), (18.7, 0.48), (18.9, 0.5), (19.05, 0.48), (19.2, 0.42), (19.33, 0.37),
    (19.65, 0.37),
  ]

#  List holds: hand of lead, hand of follow, from and to.
const HELDS = [
  (Side.Right, Side.Left, 4.54, 6.62),
  (Side.Left, Side.Right, 5.04, 10.58),
  (Side.Right, Side.Left, 10.50, 11.36),
  (Side.Left, Side.Right, 10.93, 12.34),
  (Side.Right, Side.Left, 11.80, 12.08),
  (Side.Left, Side.Right, 16.06, 17.36),
]

#  List stretches where palm lies on palm, by hand of lead; elsewhere fingers hook.
const PALMS: array[Side, seq[Slice[float]]] = [
  @[5.04..5.42, 11.98..12.12],
  @[10.50..11.36],
]

#  List hands laid on partner, sliding from place to place.
const RESTEDS = [
  (Arm.LeadRight, @[
    (7.3, round(-45.0, 0.92)), (7.5, round(-60.0, 0.90)), (7.67, round(-70.0, 0.92)),
    (7.75, round(-90.0, 0.98)), (7.85, round(-125.0, 1.08)), (7.95, round(-125.0, 1.10)),
    (8.02, round(-95.0, 1.12)), (8.1, round(-55.0, 1.04)), (8.18, round(-15.0, 1.06)),
  ]),
  (Arm.FollowLeft, @[(7.86, SHOULDER_RIGHT), (8.1, SHOULDER_RIGHT)]),
  (Arm.LeadRight, @[(8.95, SHOULDER_LEFT), (9.24, SHOULDER_LEFT)]),
  (Arm.FollowLeft, @[(11.52, round(-8.0, 1.36)), (11.76, round(-8.0, 1.36))]),
  (Arm.LeadRight, @[
    (12.21, round(15.0, 1.0)), (12.35, round(30.0, 1.0)), (12.46, round(35.0, 0.94)),
    (12.54, round(35.0, 0.90)),
  ]),
  (Arm.FollowRight, @[(12.64, SHOULDER_LEFT), (12.92, SHOULDER_LEFT)]),
  (Arm.LeadLeft, @[
    (13.1, round(40.0, 1.08)), (13.3, round(10.0, 1.06)), (13.5, round(-20.0, 1.04)),
    (13.58, round(-60.0, 1.0)), (13.67, round(-85.0, 0.97)), (13.79, round(-100.0, 0.94)),
    (13.87, round(-100.0, 0.94)),
  ]),
  (Arm.LeadRight, @[
    (14.04, round(100.0, 1.12)), (14.25, round(95.0, 1.15)), (14.45, round(120.0, 1.18)),
    (14.9, round(145.0, 1.18)), (15.2, round(130.0, 1.15)), (15.45, round(100.0, 1.06)),
    (15.85, round(100.0, 1.04)),
  ]),
  (Arm.FollowLeft, @[(14.95, SHOULDER_RIGHT), (15.17, SHOULDER_RIGHT)]),
  (Arm.LeadLeft, @[
    (14.97, round(-60.0, 0.93)), (15.1, round(-85.0, 0.93)), (15.17, round(-95.0, 0.93)),
  ]),
  (Arm.FollowRight, @[(15.02, round(45.0, 1.12)), (15.2, round(85.0, 1.12))]),
  (Arm.FollowRight, @[(15.4, SHOULDER_LEFT), (15.88, SHOULDER_LEFT)]),
  (Arm.LeadRight, @[
    (16.9, round(95.0, 1.2)), (17.3, round(140.0, 1.2)), (17.46, round(150.0, 1.2)),
    (17.55, round(185.0, 1.15)), (17.8, round(195.0, 1.12)), (17.88, round(180.0, 1.08)),
    (17.92, round(150.0, 1.05)), (17.96, round(120.0, 1.02)), (18.0, round(100.0, 1.0)),
    (18.1, round(85.0, 1.0)), (18.2, round(70.0, 1.0)), (18.35, round(32.0, 1.0)),
    (18.5, round(25.0, 1.0)), (18.7, round(45.0, 1.0)), (18.78, round(50.0, 1.0)),
  ]),
  (Arm.FollowLeft, @[(17.13, SHOULDER_RIGHT), (17.46, SHOULDER_RIGHT)]),
  (Arm.LeadLeft, @[
    (17.56, round(10.0, 0.98)), (17.75, round(25.0, 0.98)), (17.88, round(15.0, 0.98)),
    (17.96, round(-20.0, 1.0)), (18.0, round(-40.0, 1.0)), (18.1, round(-70.0, 1.0)),
    (18.3, round(-95.0, 1.0)), (18.5, round(-118.0, 1.0)), (18.83, round(-105.0, 1.0)),
    (19.08, round(-100.0, 1.0)), (19.17, round(-110.0, 1.0)),
  ]),
  (Arm.FollowRight, @[(18.3, SHOULDER_LEFT), (19.15, SHOULDER_LEFT)]),
  (Arm.LeadRight, @[
    (19.27, round(-40.0, 0.98)), (19.42, round(-10.0, 0.98)), (19.7, round(5.0, 0.98)),
  ]),
  (Arm.LeadLeft, @[(19.42, round(120.0, 1.0)), (19.7, round(120.0, 1.0))]),
]

#  List joined hands kept by body: whose, which place, and how far off skin; negative is over it.
#    Follow of video ducks under raised hands, and follow here stands upright.
#      So raised hands are written higher, to keep one pair as far over other as picture has them.
const SEATEDS = [
  (Side.Right, @[
    (5.2, Dancer.Follow, round(-10.0, 1.02), 0.05), (5.33, Dancer.Follow, round(-30.0, 1.0), 0.03),
    (5.5, Dancer.Follow, round(-50.0, 1.0), 0.02), (5.72, Dancer.Follow, round(-60.0, 1.0), 0.03),
    (5.8, Dancer.Follow, round(-75.0, 1.04), 0.08), (5.87, Dancer.Follow, round(-40.0, 1.10), 0.18),
    (5.95, Dancer.Follow, round(-10.0, 1.25), 0.25), (6.05, Dancer.Follow, round(0.0, 1.50), 0.22),
    (6.17, Dancer.Follow, round(0.0, 1.66), 0.12), (6.25, Dancer.Follow, round(0.0, 1.74), 0.0),
    (6.32, Dancer.Follow, round(0.0, 1.79), -0.10),
    (6.42, Dancer.Follow, round(180.0, 1.79), -0.09),
    (6.5, Dancer.Follow, round(185.0, 1.74), 0.0), (6.54, Dancer.Follow, round(193.0, 1.62), 0.08),
    (6.58, Dancer.Follow, round(220.0, 1.55), 0.10),
    (6.62, Dancer.Follow, round(245.0, 1.54), 0.10),
  ]),
  (Side.Left, @[
    (5.46, Dancer.Follow, round(-15.0, 1.60), 0.42),
    (5.54, Dancer.Follow, round(-10.0, 1.52), 0.46),
    (5.67, Dancer.Follow, round(-10.0, 1.42), 0.48),
    (5.74, Dancer.Follow, round(-45.0, 1.52), 0.35),
    (5.8, Dancer.Follow, round(-70.0, 1.68), 0.15), (5.87, Dancer.Lead, round(-80.0, 1.74), 0.24),
    (6.0, Dancer.Lead, round(-54.0, 1.76), 0.22), (6.2, Dancer.Lead, round(-50.0, 1.82), 0.24),
    (6.42, Dancer.Lead, round(-45.0, 1.86), 0.25), (6.5, Dancer.Lead, round(-30.0, 1.86), 0.25),
    (6.6, Dancer.Lead, round(0.0, 1.82), 0.25), (6.67, Dancer.Lead, round(30.0, 1.74), 0.25),
    (6.71, Dancer.Lead, round(42.0, 1.68), 0.27), (6.75, Dancer.Lead, round(50.0, 1.61), 0.30),
    (6.79, Dancer.Lead, round(55.0, 1.52), 0.30), (6.83, Dancer.Lead, round(60.0, 1.42), 0.33),
  ]),
  (Side.Left, @[
    (9.52, Dancer.Follow, round(5.0, 1.02), 0.04), (9.7, Dancer.Follow, round(25.0, 1.02), 0.03),
    (9.82, Dancer.Follow, round(70.0, 0.99), 0.03), (10.3, Dancer.Follow, round(75.0, 0.98), 0.03),
    (10.42, Dancer.Lead, round(100.0, 0.98), 0.05), (10.56, Dancer.Lead, round(140.0, 0.99), 0.04),
  ]),
  (Side.Left, @[
    (10.93, Dancer.Lead, round(180.0, 1.0), 0.04), (11.2, Dancer.Lead, round(170.0, 1.0), 0.04),
    (11.3, Dancer.Lead, round(115.0, 0.98), 0.06), (11.4, Dancer.Lead, round(60.0, 0.95), 0.10),
  ]),
  (Side.Right, @[
    (11.2, Dancer.Lead, SHOULDER_RIGHT, 0.05), (11.36, Dancer.Lead, SHOULDER_RIGHT, 0.05),
  ]),
  (Side.Left, @[
    (16.95, Dancer.Lead, round(10.0, 1.08), 0.08), (17.2, Dancer.Lead, round(15.0, 1.06), 0.10),
    (17.36, Dancer.Lead, round(62.0, 1.06), 0.15),
  ]),
]

const LIFTS: array[Side, seq[Mark]] = [  #  List heights asked of each connection.
  @[
    (5.04, 1.48), (5.17, 1.60), (5.28, 1.80), (5.4, 1.80), (5.48, 1.60), (5.58, 1.42),
    (5.68, 1.42), (5.76, 1.65), (5.85, 1.85), (6.6, 1.70), (6.75, 1.45), (6.92, 1.22),
    (7.05, 0.98), (7.2, 0.85), (7.55, 0.88), (7.67, 1.05), (7.77, 1.35), (7.83, 1.32),
    (7.95, 1.05), (8.08, 1.02), (8.2, 1.30), (8.33, 1.75), (8.45, 1.85), (8.85, 1.60),
    (8.95, 1.35), (9.1, 1.05), (9.25, 0.88), (9.5, 0.95), (9.7, 1.03), (10.42, 0.98),
    (10.93, 0.98), (11.3, 0.95), (11.54, 0.92), (11.67, 1.35), (11.85, 1.38), (11.95, 1.45),
    (12.05, 1.48), (12.17, 1.35), (12.25, 1.12), (12.34, 1.0), (16.06, 1.50), (16.17, 1.85),
    (16.6, 1.75), (16.75, 1.45), (16.85, 1.08),
  ],
  @[
    (4.54, 1.10), (4.75, 1.12), (5.1, 0.98), (5.3, 1.0), (5.72, 1.02), (5.85, 1.15),
    (5.95, 1.30), (6.05, 1.50), (6.17, 1.58), (6.3, 1.75), (6.46, 1.75), (6.54, 1.58), (6.62, 1.50),
    (10.50, 1.70), (10.8, 1.82), (10.95, 1.72), (11.05, 1.55), (11.2, 1.47), (11.36, 1.47),
    (11.80, 1.32), (12.0, 1.05), (12.08, 0.98),
  ],
]

#  List ways of arms that holds and heights leave open.
const WAYS = [
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_UP, stops: @[
    (4.25, (-0.10, 0.36, -0.28)), (4.6, (-0.10, 0.42, -0.14)), (4.9, (-0.06, 0.42, -0.08)),
    (5.0, (-0.02, 0.44, 0.02)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (6.72, (0.30, 0.24, 0.06)), (6.85, (0.30, 0.24, -0.04)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.25, hint: ELBOW_HANGS, stops: @[
    (7.7, (0.28, 0.28, -0.12)), (7.85, (0.28, 0.28, -0.12)), (7.95, (0.16, 0.18, -0.42)),
    (8.1, (0.16, 0.20, -0.42)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.125, hint: ELBOW_HANGS, stops: @[
    (10.48, (0.10, -0.12, -0.40)), (10.62, (-0.08, -0.18, -0.38)),
    (11.18, (-0.10, -0.20, -0.38)), (11.33, (0.05, 0.0, -0.48)), (11.42, (0.0, 0.2, -0.42)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (12.42, (0.02, 0.20, -0.46)), (12.55, (0.04, 0.14, -0.48)), (12.9, (0.05, 0.12, -0.49)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (13.95, (-0.02, 0.40, -0.36)), (14.1, (-0.02, 0.32, -0.40)), (14.7, (0.05, 0.22, -0.44)),
    (14.85, (0.04, 0.38, -0.44)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (15.3, (0.15, 0.25, -0.40)), (15.5, (0.30, 0.12, -0.36)), (15.85, (0.28, 0.20, -0.25)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.25, hint: ELBOW_HANGS, stops: @[
    (16.72, (0.0, 0.44, 0.0)), (16.85, (-0.04, 0.42, -0.20)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (17.42, (0.0, 0.30, -0.45)), (17.5, (-0.02, 0.32, -0.42)),
  ]),
  Way(arm: Arm.LeadLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (19.23, (0.10, 0.24, -0.38)), (19.34, (0.10, 0.24, -0.38)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (18.85, (-0.04, 0.22, -0.42)), (19.1, (-0.04, 0.20, -0.46)), (19.2, (0.0, 0.32, -0.37)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.5, hint: ELBOW_BACK, stops: @[
    (6.35, (0.30, 0.16, 0.22)), (6.46, (0.30, 0.14, 0.20)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_BACK, stops: @[
    (6.72, (0.30, 0.0, -0.10)), (6.85, (0.24, 0.10, -0.20)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (7.02, (0.25, 0.16, -0.30)), (7.1, (0.30, 0.12, -0.42)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (8.3, (0.08, 0.18, -0.42)), (8.5, (0.08, 0.18, -0.42)), (8.65, (-0.10, 0.24, -0.12)),
    (8.8, (-0.05, 0.36, -0.02)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.5, hint: ELBOW_WIDE, stops: @[
    (9.36, (-0.12, 0.46, 0.34)), (9.46, (-0.10, 0.42, 0.30)), (9.54, (-0.08, 0.36, 0.20)),
    (9.62, (-0.05, 0.40, 0.12)), (9.75, (0.0, 0.30, 0.30)), (9.85, (0.12, 0.16, 0.28)),
    (10.0, (0.22, 0.12, 0.24)), (10.45, (0.24, 0.08, 0.28)), (10.6, (0.26, -0.02, 0.34)),
    (10.8, (0.26, -0.04, 0.36)), (10.92, (0.24, 0.02, 0.30)), (11.02, (0.20, 0.12, 0.20)),
    (11.17, (0.08, 0.20, 0.04)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_WIDE, stops: @[
    (11.41, (0.0, 0.17, 0.0)), (11.46, (-0.06, 0.20, -0.05)), (11.55, (-0.16, 0.25, 0.0)),
    (11.72, (-0.14, 0.30, 0.02)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (12.68, (0.07, 0.05, -0.53)), (13.0, (0.08, 0.08, -0.50)), (13.13, (0.12, 0.10, -0.42)),
    (13.38, (0.12, 0.14, -0.38)), (13.6, (0.05, 0.22, -0.36)), (13.8, (-0.02, 0.42, -0.28)),
    (13.95, (0.02, 0.46, -0.24)),
  ]),
  Way(arm: Arm.LeadRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (15.95, (0.22, 0.30, -0.26)), (16.1, (0.16, 0.30, -0.30)), (16.25, (0.06, 0.22, -0.36)),
    (16.6, (0.06, 0.22, -0.36)), (16.8, (0.02, 0.40, -0.16)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.25, hint: ELBOW_FORE, stops: @[
    (6.67, (-0.26, 0.13, 0.06)), (6.8, (-0.27, 0.15, 0.02)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (6.9, (-0.28, 0.17, -0.02)), (6.97, (-0.22, 0.20, -0.05)), (7.1, (0.0, 0.25, -0.10)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (7.35, (0.02, 0.26, -0.10)), (7.54, (0.02, 0.26, -0.08)), (7.65, (0.05, 0.26, 0.16)),
    (7.78, (0.05, 0.26, 0.16)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (8.25, (0.15, 0.0, -0.46)), (8.45, (0.14, 0.02, -0.50)), (8.6, (0.0, 0.24, -0.44)),
    (8.8, (-0.02, 0.28, -0.42)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (9.0, (0.0, 0.22, -0.42)), (9.15, (0.02, 0.18, -0.42)), (9.4, (0.10, 0.10, -0.42)),
    (9.6, (-0.06, 0.20, -0.42)),
    (9.85, (-0.10, 0.20, -0.30)), (10.25, (-0.06, 0.24, -0.24)), (10.4, (0.0, 0.32, 0.12)),
    (10.45, (0.0, 0.34, 0.24)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.25, hint: ELBOW_OUT, stops: @[
    (11.43, (0.0, 0.24, -0.02)), (11.49, (-0.04, 0.34, 0.0)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (12.17, (0.05, 0.10, -0.52)), (12.3, (0.14, -0.10, -0.46)), (12.40, (0.42, -0.05, -0.06)),
    (12.48, (0.38, 0.0, 0.24)), (12.58, (0.22, 0.05, 0.42)), (12.88, (0.08, 0.12, 0.44)),
    (13.0, (0.0, 0.42, 0.26)), (13.1, (0.0, 0.50, 0.12)), (13.25, (0.02, 0.47, -0.18)),
    (13.4, (0.02, 0.48, 0.0)), (13.5, (0.0, 0.34, 0.32)), (13.6, (-0.04, 0.14, 0.44)),
    (14.33, (-0.04, 0.14, 0.44)), (14.5, (-0.02, 0.12, 0.44)), (14.75, (0.0, 0.14, 0.43)),
    (14.95, (-0.02, 0.42, 0.10)), (15.17, (-0.02, 0.42, 0.10)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 2.0, hint: ELBOW_HANGS, stops: @[
    (15.24, (0.44, 0.20, -0.02)), (15.33, (0.50, 0.0, -0.06)), (15.42, (0.44, -0.02, -0.24)),
    (15.5, (0.24, 0.10, -0.44)), (15.6, (0.10, 0.20, -0.48)), (15.72, (0.12, 0.10, -0.51)),
    (15.85, (0.18, 0.0, -0.50)), (15.97, (0.28, 0.0, -0.44)), (16.1, (0.36, 0.0, -0.32)),
    (16.25, (0.20, 0.15, -0.40)), (16.5, (0.0, 0.25, -0.32)), (16.7, (-0.10, 0.22, -0.28)),
    (16.85, (-0.05, 0.30, 0.0)), (17.0, (-0.05, 0.40, 0.05)),
  ]),
  Way(arm: Arm.FollowLeft, firm: 1.25, hint: ELBOW_HANGS, stops: @[
    (17.58, (-0.05, 0.24, -0.14)), (17.78, (-0.05, 0.24, -0.14)), (17.88, (0.10, 0.30, -0.02)),
    (17.96, (0.25, 0.28, 0.0)), (18.03, (0.34, 0.22, -0.05)),
    (18.12, (0.42, 0.10, -0.15)), (18.25, (0.30, 0.25, -0.32)), (18.42, (0.10, 0.20, -0.48)),
    (18.6, (0.08, 0.15, -0.50)), (18.75, (0.18, 0.25, -0.40)), (18.9, (0.25, 0.30, -0.32)),
    (19.05, (0.22, 0.30, -0.36)), (19.17, (0.12, 0.20, -0.46)), (19.33, (0.08, 0.14, -0.50)),
    (19.5, (0.06, 0.25, -0.42)), (19.6, (0.05, 0.40, -0.22)), (19.65, (0.05, 0.44, -0.14)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (4.25, (0.02, 0.24, -0.02)), (4.75, (0.05, 0.28, 0.02)), (5.0, (0.02, 0.32, 0.08)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (5.38, (0.04, 0.22, 0.40)), (5.46, (0.05, 0.38, 0.28)), (5.54, (0.05, 0.42, 0.20)),
    (5.67, (0.0, 0.46, 0.04)), (5.74, (0.20, 0.30, 0.15)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.5, hint: ELBOW_OUT, stops: @[
    (6.62, (0.22, 0.0, 0.28)), (6.71, (0.34, 0.15, 0.28)),
    (6.79, (0.12, 0.48, 0.14)), (6.83, (0.04, 0.52, 0.06)), (6.95, (0.0, 0.50, -0.12)),
    (7.15, (0.0, 0.44, -0.32)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.5, hint: ELBOW_OUT, stops: @[
    (7.7, (0.02, 0.52, -0.06)), (7.85, (0.02, 0.52, -0.06)), (7.95, (0.0, 0.48, -0.24)),
    (8.1, (0.0, 0.46, -0.26)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.25, hint: ELBOW_HANGS, stops: @[
    (10.63, (0.02, 0.18, -0.45)), (10.72, (0.05, 0.08, -0.51)), (10.8, (0.08, 0.03, -0.53)),
    (10.88, (0.16, 0.04, -0.47)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (12.42, (-0.02, 0.24, -0.34)), (12.5, (0.0, 0.24, -0.30)), (12.56, (0.03, 0.34, 0.02)),
  ]),
  Way(arm: Arm.FollowRight, firm: 2.0, hint: ELBOW_HANGS, stops: @[
    (13.0, (0.28, -0.02, 0.22)), (13.1, (0.28, 0.0, 0.16)), (13.22, (0.02, 0.18, -0.25)),
    (13.36, (0.0, 0.22, -0.20)), (13.48, (-0.04, 0.34, 0.20)), (13.6, (-0.04, 0.14, 0.44)),
    (14.3, (-0.04, 0.14, 0.44)), (14.4, (0.32, 0.0, 0.24)), (14.5, (0.48, -0.12, -0.08)),
    (14.6, (0.34, -0.22, -0.36)), (14.67, (0.14, 0.02, -0.50)), (14.74, (0.0, 0.30, -0.36)),
    (14.83, (-0.04, 0.38, -0.22)), (14.92, (-0.05, 0.36, -0.20)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.0, hint: ELBOW_OUT, stops: @[
    (15.93, (0.02, 0.44, 0.08)), (16.0, (0.02, 0.44, 0.10)),
  ]),
  Way(arm: Arm.FollowRight, firm: 2.0, hint: ELBOW_OUT, stops: @[
    (17.25, (0.0, 0.42, -0.25)), (17.38, (0.02, 0.50, -0.08)), (17.46, (0.02, 0.50, -0.08)),
    (17.52, (0.02, 0.47, -0.14)), (17.58, (0.05, 0.38, -0.30)), (17.67, (0.05, 0.20, -0.48)),
    (17.75, (0.05, 0.08, -0.53)), (17.9, (0.06, 0.08, -0.53)), (18.0, (0.22, 0.05, -0.47)),
    (18.08, (0.30, 0.15, -0.36)), (18.2, (0.25, 0.30, 0.0)),
  ]),
  Way(arm: Arm.FollowRight, firm: 1.0, hint: ELBOW_HANGS, stops: @[
    (19.32, (0.02, 0.26, -0.10)), (19.65, (0.02, 0.26, -0.14)),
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
    var held = Held(
      link: link, hand: hand, time_from: time_from - TIME_FROM, time_to: time_to - TIME_FROM)
    for palm in PALMS[link]: held.palms.add palm.a - TIME_FROM .. palm.b - TIME_FROM
    result.helds.add held
  for (arm, stops) in RESTEDS:
    var rested = Rested(arm: arm)
    for (time, place) in stops: rested.stops.add (time - TIME_FROM, place)
    result.resteds.add rested
  for (link, stops) in SEATEDS:
    var seated = Seated(link: link)
    for (time, who, place, off) in stops:
      seated.stops.add (time - TIME_FROM, who, place, off)
    result.seateds.add seated
  for link in Side:
    for mark in LIFTS[link]:
      result.lifts.add Lift(link: link, time: mark.time - TIME_FROM, height: mark.value)
  for way in WAYS:
    var kept = Kept(arm: way.arm, firm: way.firm * FIRM_CARRY)
    for stop in way.stops:
      kept.stops.add (stop.time - TIME_FROM, carryTo(stop.wrist, way.hint))
    result.kepts.add kept

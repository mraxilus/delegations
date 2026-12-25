## List what readers saw in video of `couple/socials/stroll.nim`.

{.experimental: "strictFuncs".}

import ../../couple/figure
import ../watched


const  #  List it by kind.
  FACEDS: array[Dancer, seq[Faced]] = [
    @[
      (2.50, View.Back), (3.40, View.Left), (4.00, View.Front), (4.60, View.Right),
      (5.10, View.Back), (6.40, View.Right), (6.60, View.Front), (8.10, View.Left),
      (9.40, View.Front), (10.40, View.Right), (11.80, View.Back), (14.20, View.Left),
      (15.40, View.Left), (22.40, View.Back), (24.00, View.Right),
    ],
    @[
      (1.20, View.Right), (1.80, View.Front), (2.10, View.Left), (2.40, View.Back),
      (2.80, View.Right), (3.40, View.Front), (3.90, View.Right), (4.10, View.Back),
      (4.20, View.Left), (4.40, View.Front), (4.60, View.Right), (4.80, View.Back),
      (5.40, View.Left), (5.80, View.Front), (6.50, View.Right), (7.00, View.Back),
      (7.90, View.Right), (8.10, View.Front), (8.30, View.Left), (8.50, View.Back),
      (8.60, View.Right), (8.90, View.Front), (10.00, View.Right), (10.10, View.Back),
      (10.30, View.Left), (10.50, View.Front), (10.60, View.Right), (11.00, View.Back),
      (12.00, View.Left), (12.60, View.Front), (13.20, View.Right), (17.70, View.Right),
      (18.00, View.Back), (18.20, View.Left), (18.50, View.Front), (20.00, View.Left),
      (20.20, View.Back), (20.50, View.Right), (21.90, View.Front), (22.20, View.Left),
      (22.50, View.Back), (22.80, View.Right), (24.60, View.Front), (26.20, View.Front),
      (27.80, View.Front), (30.00, View.Front),
    ],
  ]
  CHESTEDS: seq[Chested] = @[
    (3.33, Dancer.Lead, -90.0), (4.43, Dancer.Lead, 90.0), (6.34, Dancer.Lead, 90.0),
    (8.05, Dancer.Lead, -90.0), (10.51, Dancer.Lead, 90.0), (16.06, Dancer.Lead, -90.0),
    (23.80, Dancer.Lead, 90.0), (1.33, Dancer.Follow, 90.0), (2.13, Dancer.Follow, -90.0),
    (3.81, Dancer.Follow, 90.0), (5.43, Dancer.Follow, -90.0), (6.43, Dancer.Follow, 90.0),
    (7.90, Dancer.Follow, 90.0), (8.63, Dancer.Follow, 90.0), (10.63, Dancer.Follow, 90.0),
    (11.93, Dancer.Follow, -90.0), (12.99, Dancer.Follow, 90.0), (13.90, Dancer.Follow, 90.0),
    (16.20, Dancer.Follow, 90.0), (17.71, Dancer.Follow, 90.0), (19.00, Dancer.Follow, 90.0),
    (19.94, Dancer.Follow, -90.0), (22.22, Dancer.Follow, -90.0),
  ]
  LOOKEDS: seq[Chested] = @[
    (1.10, Dancer.Lead, -165.0), (1.70, Dancer.Lead, -140.0), (2.30, Dancer.Lead, -150.0),
    (2.90, Dancer.Lead, -140.0), (3.50, Dancer.Lead, -50.0), (4.60, Dancer.Lead, 115.0),
    (5.20, Dancer.Lead, 160.0), (5.80, Dancer.Lead, -160.0), (6.70, Dancer.Lead, -35.0),
    (7.30, Dancer.Lead, 0.0), (7.90, Dancer.Lead, -40.0), (8.50, Dancer.Lead, -60.0),
    (9.10, Dancer.Lead, -35.0), (9.70, Dancer.Lead, -18.0), (10.70, Dancer.Lead, 140.0),
    (11.27, Dancer.Lead, 154.0), (12.00, Dancer.Lead, 172.0), (12.60, Dancer.Lead, -180.0),
    (13.20, Dancer.Lead, -132.0), (13.80, Dancer.Lead, -105.0), (14.40, Dancer.Lead, -70.0),
    (15.00, Dancer.Lead, -75.0), (15.60, Dancer.Lead, -82.0), (16.20, Dancer.Lead, -80.0),
    (16.80, Dancer.Lead, -95.0), (17.40, Dancer.Lead, -125.0), (18.00, Dancer.Lead, -130.0),
    (18.60, Dancer.Lead, -115.0), (19.20, Dancer.Lead, -90.0), (19.80, Dancer.Lead, -135.0),
    (20.40, Dancer.Lead, -145.0), (21.00, Dancer.Lead, -105.0), (21.60, Dancer.Lead, -95.0),
    (22.20, Dancer.Lead, -165.0), (22.80, Dancer.Lead, 148.0), (23.40, Dancer.Lead, 112.0),
    (24.00, Dancer.Lead, 82.0), (24.60, Dancer.Lead, 50.0), (25.20, Dancer.Lead, 35.0),
    (25.80, Dancer.Lead, 30.0), (26.40, Dancer.Lead, 25.0), (27.00, Dancer.Lead, 30.0),
    (27.60, Dancer.Lead, 30.0), (28.20, Dancer.Lead, 35.0), (28.80, Dancer.Lead, 35.0),
    (29.40, Dancer.Lead, 50.0), (30.00, Dancer.Lead, 50.0), (30.60, Dancer.Lead, 45.0),
    (1.10, Dancer.Follow, 75.0), (1.80, Dancer.Follow, 0.0), (2.60, Dancer.Follow, 90.0),
    (3.20, Dancer.Follow, 35.0), (4.80, Dancer.Follow, -170.0), (5.40, Dancer.Follow, -80.0),
    (6.00, Dancer.Follow, 15.0), (6.70, Dancer.Follow, 140.0), (7.30, Dancer.Follow, -152.0),
    (8.27, Dancer.Follow, -125.0), (8.90, Dancer.Follow, 35.0), (9.50, Dancer.Follow, 35.0),
    (10.80, Dancer.Follow, 170.0), (11.40, Dancer.Follow, -145.0), (12.00, Dancer.Follow, -80.0),
    (12.60, Dancer.Follow, 15.0), (13.20, Dancer.Follow, 85.0), (13.80, Dancer.Follow, 88.0),
    (14.40, Dancer.Follow, 55.0), (15.00, Dancer.Follow, 65.0), (15.60, Dancer.Follow, 77.0),
    (16.20, Dancer.Follow, 85.0), (16.80, Dancer.Follow, 70.0), (17.40, Dancer.Follow, 60.0),
    (18.50, Dancer.Follow, 25.0), (19.20, Dancer.Follow, 70.0), (20.40, Dancer.Follow, 75.0),
    (21.00, Dancer.Follow, 50.0), (21.60, Dancer.Follow, 30.0), (22.80, Dancer.Follow, 88.0),
    (23.40, Dancer.Follow, 30.0), (24.00, Dancer.Follow, 5.0), (24.60, Dancer.Follow, -5.0),
    (25.20, Dancer.Follow, -15.0), (25.80, Dancer.Follow, -15.0), (26.40, Dancer.Follow, -30.0),
    (27.00, Dancer.Follow, -15.0), (27.60, Dancer.Follow, -15.0), (28.20, Dancer.Follow, 15.0),
    (28.80, Dancer.Follow, 15.0), (29.40, Dancer.Follow, 30.0), (30.00, Dancer.Follow, 25.0),
    (30.60, Dancer.Follow, 10.0),
  ]
  WHIRLS: seq[Whirl] = @[
    (3.82, 4.73, {Side.Left}), (6.42, 6.57, {}), (7.82, 8.05, {Side.Left}),
    (8.20, 8.67, {Side.Left}), (9.83, 10.02, {Side.Right}), (10.23, 10.73, {}),
    (17.67, 17.78, {Side.Left, Side.Right}), (18.18, 18.33, {Side.Left}),
    (19.92, 20.10, {Side.Right}), (22.13, 22.27, {Side.Left, Side.Right}),
  ]
  JOINEDS: seq[Joined] = @[
    (Side.Left, Side.Right, 1.00, 1.48),
    (Side.Right, Side.Right, 1.48, 3.42),
    (Side.Left, Side.Left, 1.78, 5.40),
    (Side.Right, Side.Right, 6.63, 7.10),
    (Side.Left, Side.Left, 7.53, 8.80),
    (Side.Right, Side.Left, 8.80, 10.08),
    (Side.Left, Side.Right, 12.48, 19.54),
    (Side.Right, Side.Left, 14.15, 17.85),
    (Side.Right, Side.Right, 19.54, 31.00),
    (Side.Left, Side.Left, 20.58, 31.00),
  ]
  TOUCHEDS: seq[Touched] = @[
    (9.20, 10.37, Arm.LeadLeft, TRUNKS, true),
    (4.50, 5.60, Arm.LeadRight, TRUNKS, false),
    (7.80, 8.33, Arm.LeadRight, TRUNKS, false),
    (8.60, 8.78, Arm.LeadRight, ARMS, false),
    (10.63, 12.63, Arm.LeadRight, TRUNKS, false),
    (1.00, 1.30, Arm.FollowLeft, TRUNKS, true),
    (2.45, 4.35, Arm.FollowLeft, TRUNKS, true),
    (5.41, 5.57, Arm.FollowLeft, NECKS, false),
    (5.67, 5.83, Arm.FollowLeft, SHOULDERS, false),
    (5.83, 6.17, Arm.FollowLeft, ARMS, false),
    (11.27, 11.60, Arm.FollowLeft, NECKS, false),
    (11.60, 12.22, Arm.FollowLeft, TRUNKS, false),
    (12.22, 12.55, Arm.FollowLeft, SHOULDERS, false),
    (18.27, 19.27, Arm.FollowLeft, TRUNKS, true),
    (19.60, 19.97, Arm.FollowLeft, TRUNKS, true),
    (3.42, 3.77, Arm.FollowRight, NECKS, true),
    (8.87, 9.27, Arm.FollowRight, TRUNKS, true),
  ]
  BRUSHEDS: seq[Brushed] = @[
    (3.00, 3.85, Arm.LeadLeft, Lower.Fore), (3.35, 3.70, Arm.LeadRight, Lower.Fore),
    (5.15, 5.60, Arm.LeadRight, Lower.Fore), (11.05, 12.45, Arm.LeadRight, Lower.Fore),
    (23.25, 30.95, Arm.LeadLeft, Lower.Fore),
  ]
  AIREDS: seq[Moment] = @[]
  SEENS: seq[Seen] = @[
    (7.96, Arm.LeadRight, Dancer.Follow, Look.Behind),
  ]
  RAISEDS: seq[Moment] = @[]
  PASSEDS: seq[Moment] = @[]

const WATCHED_STROLL* = Watched(  #  Gather it.
  faceds: FACEDS,
  chesteds: CHESTEDS,
  lookeds: LOOKEDS,
  whirls: WHIRLS,
  joineds: JOINEDS,
  toucheds: TOUCHEDS,
  brusheds: BRUSHEDS,
  aireds: AIREDS,
  seens: SEENS,
  raiseds: RAISEDS,
  passeds: PASSEDS,
)

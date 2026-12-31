## Hold how canvas of page stands and what it shows, read off Chromium 159.0.8154.112 on Linux.
##   Script that drew them stands in comment on repository issue 2025.
##   Browser had scale of screen itself (`--force-device-scale-factor`), as desktop gives it.
##     Scale that Playwright plays goes other way: page rounds in `px` there, and grows after that.

{.experimental: "strictFuncs".}

import ../../src/glazier/extents


type CanvasPage* = object  ## Define what page showed of one picture.
  extent*: Extent  ## Hold size of picture; its pixel `k` is `(k + 1) * 2654435761 shr 8`.
  frame*: FrameLaid
  is_smooth*: bool
  scale*: float
  drawn*: Frame
  lights*: string  ## Hold each pixel as red, green and blue, row by row.

const  #  Hold what page showed.
  BOXES_PAGE*: array[40, tuple[scale: float, laid: FrameLaid, drawn: Frame]] = [
    (1.0, (7.829, 4.715, 33.594, 6.405), (8, 5, 33, 6)),
    (1.0, (91.646, 8.582, 5.726, 26.849), (92, 9, 5, 26)),
    (1.0, (162.675, 9.806, 6.283, 7.264), (163, 10, 6, 7)),
    (1.0, (249.641, 16.883, 8.819, 13.492), (250, 17, 8, 13)),
    (1.0, (333.294, 19.059, 30.124, 21.644), (333, 19, 30, 22)),
    (1.0, (419.573, 2.838, 43.348, 16.612), (420, 3, 43, 16)),
    (1.0, (484.597, 4.12, 17.499, 41.358), (485, 4, 17, 41)),
    (1.0, (565.253, 12.469, 33.029, 20.503), (565, 12, 33, 21)),
    (1.25, (3.273, 15.336, 15.013, 10.673), (4, 19, 19, 13)),
    (1.25, (83.521, 17.143, 43.915, 34.516), (104, 21, 55, 44)),
    (1.25, (167.075, 6.36, 16.774, 24.594), (209, 8, 21, 31)),
    (1.25, (244.836, 10.025, 15.372, 48.204), (306, 13, 19, 60)),
    (1.25, (339.507, 11.847, 14.489, 48.386), (424, 15, 18, 60)),
    (1.25, (407.572, 8.419, 3.05, 20.936), (509, 11, 4, 26)),
    (1.25, (490.544, 11.05, 12.446, 26.723), (613, 14, 16, 33)),
    (1.25, (562.089, 6.755, 7.218, 21.777), (703, 8, 9, 28)),
    (1.5, (16.81, 15.911, 31.541, 18.407), (25, 24, 48, 27)),
    (1.5, (87.752, 8.513, 39.766, 6.714), (132, 13, 59, 10)),
    (1.5, (165.552, 15.552, 14.623, 6.042), (248, 23, 22, 9)),
    (1.5, (242.61, 11.947, 18.311, 49.072), (364, 18, 27, 74)),
    (1.5, (337.903, 19.781, 15.45, 6.952), (507, 30, 23, 10)),
    (1.5, (403.736, 10.973, 36.359, 24.007), (606, 16, 54, 36)),
    (1.5, (486.216, 9.503, 32.154, 34.683), (729, 14, 49, 52)),
    (1.5, (575.464, 17.246, 34.228, 8.695), (863, 26, 52, 13)),
    (2.0, (419.291, 563.357, 32.941, 32.898), (839, 1127, 65, 65)),
    (2.0, (482.514, 572.974, 35.082, 46.78), (965, 1146, 70, 93)),
    (2.0, (652.655, 738.879, 49.097, 25.346), (1305, 1478, 98, 50)),
    (2.0, (18.459, 18.998, 8.034, 12.669), (37, 38, 16, 25)),
    (2.0, (84.015, 2.62, 42.843, 41.165), (168, 5, 86, 83)),
    (2.0, (173.415, 16.851, 32.682, 16.506), (347, 34, 65, 33)),
    (2.0, (243.798, 3.762, 38.596, 12.635), (488, 8, 77, 25)),
    (2.0, (327.744, 9.628, 3.983, 15.065), (655, 19, 8, 30)),
    (3.0, (4.732, 2.28, 3.225, 35.137), (14, 7, 10, 105)),
    (3.0, (84.19, 19.394, 7.143, 43.869), (253, 58, 21, 132)),
    (3.0, (164.321, 2.32, 36.809, 14.387), (493, 7, 110, 43)),
    (3.0, (255.204, 5.373, 5.357, 39.379), (766, 16, 16, 118)),
    (3.0, (334.844, 17.399, 37.297, 6.962), (1005, 52, 111, 21)),
    (3.0, (413.315, 14.766, 24.647, 46.82), (1240, 44, 74, 141)),
    (3.0, (486.573, 19.358, 36.709, 3.536), (1460, 58, 110, 11)),
    (3.0, (562.265, 13.713, 41.415, 6.745), (1687, 41, 124, 20)),
  ]
    ## Hold box in pixels of layout, and pixels of screen that it took.
    ##   Four of them end elsewhere where each edge is rounded from its exact place.

  CANVASES_PAGE* = [
    CanvasPage(
      extent: (5, 3),
      frame: (10.0, 20.0, 16.0, 8.0),
      is_smooth: true,
      scale: 1.0,
      drawn: (10, 20, 16, 8),
      lights: """
79379e 79379e 9b4682 c15864 e86945 d67a5f ac8c90 829dc1 80afcb a6c0ac ccd18d d9ca6f b08c51 864d32
601517 601517 7f389f 7f389f 9d4884 be5965 df6a47 cf7c60 aa8d91 859fc3 83b0cc a4c1ae c5d28f d1cc70
ac8d52 874f34 661618 661618 a340a8 a340a8 a6508d a9616e ac724f a88469 a1959a 9aa7cb 98b8d5 9bc9b6
9edb98 9ed479 97955b 90573c 8a1e21 8a1e21 c848b1 c848b1 af5895 946977 797b58 818c71 989da3 afaed4
aec0dd 93d1bf 78e3a0 6cdc82 839d63 995f45 ae262a ae262a bc50b9 bc50b9 a4609e 88717f 6d8361 75946f
8ca592 a3b7b4 a2c0be 87c3ae 6cc59e 60b98a 77896c 8e594e a22e32 a22e32 8058c2 8058c2 8368a6 867988
898b69 859c63 7ead67 77bf6c 75ba75 789e84 7b8292 7b6a93 745875 6d4656 67363b 67363b 4461cb 4461cb
6270af 838190 a49372 94a457 6fb53d 4ac723 48b32d 69795a 8a3f86 961a9c 71277e 4c335f 2b3f44 2b3f44
3a62cc 3a62cc 5c71b0 828392 a99473 96a555 6cb736 42c817 40b221 667353 8c3484 9a0d9e 711f7f 473061
214045 214045
""",
    ),
    CanvasPage(
      extent: (5, 3),
      frame: (10.0, 20.0, 16.0, 8.0),
      is_smooth: false,
      scale: 1.0,
      drawn: (10, 20, 16, 8),
      lights: """
79379e 79379e 79379e f36e3c f36e3c f36e3c 6da6da 6da6da 6da6da 6da6da e6dd78 e6dd78 e6dd78 601517
601517 601517 79379e 79379e 79379e f36e3c f36e3c f36e3c 6da6da 6da6da 6da6da 6da6da e6dd78 e6dd78
e6dd78 601517 601517 601517 79379e 79379e 79379e f36e3c f36e3c f36e3c 6da6da 6da6da 6da6da 6da6da
e6dd78 e6dd78 e6dd78 601517 601517 601517 da4cb5 da4cb5 da4cb5 538453 538453 538453 cdbbf1 cdbbf1
cdbbf1 cdbbf1 47f38f 47f38f 47f38f c02a2e c02a2e c02a2e da4cb5 da4cb5 da4cb5 538453 538453 538453
cdbbf1 cdbbf1 cdbbf1 cdbbf1 47f38f 47f38f 47f38f c02a2e c02a2e c02a2e 3a62cc 3a62cc 3a62cc b4996a
b4996a b4996a 2dd108 2dd108 2dd108 2dd108 a708a7 a708a7 a708a7 214045 214045 214045 3a62cc 3a62cc
3a62cc b4996a b4996a b4996a 2dd108 2dd108 2dd108 2dd108 a708a7 a708a7 a708a7 214045 214045 214045
3a62cc 3a62cc 3a62cc b4996a b4996a b4996a 2dd108 2dd108 2dd108 2dd108 a708a7 a708a7 a708a7 214045
214045 214045
""",
    ),
    CanvasPage(
      extent: (9, 7),
      frame: (10.0, 20.0, 4.0, 3.0),
      is_smooth: true,
      scale: 1.0,
      drawn: (10, 20, 4, 3),
      lights: """
8a5181 71ce3a 634b73 5fc882 9b33b1 adb034 9e2d59 70aa7c 817660 68937a 65105e 768c97
""",
    ),
    CanvasPage(
      extent: (5, 3),
      frame: (10.3, 20.7, 9.4, 5.5),
      is_smooth: true,
      scale: 1.5,
      drawn: (15, 31, 15, 8),
      lights: """
79379e 79379e a2497d ca5c5d f36e3c c68171 9a93a5 6da6da 95b8b9 becb99 e6dd78 b99a58 8d5837 601517
601517 7f389f 7f389f a24b7f c65d5e e96f3d c28272 9a95a7 73a7db 96babb b9cc9a dcde79 b59c59 8d5939
661618 661618 a340a8 a340a8 a75387 aa6567 ad7846 a68a7b 9e9daf 97afe4 9ac2c3 9dd4a3 a0e782 99a462
916141 8a1e21 8a1e21 c848b1 c848b1 ab5b90 8e6d6f 71804f 8a9283 a2a5b8 bbb7ed 9ecacc 82dcab 65ef8b
7dac6a 96694a ae262a ae262a bc50b9 bc50b9 9f6399 827578 658857 7e9a7c 96ada1 afbfc5 92c2b5 76c4a4
59c794 719473 8a6153 a22e32 a22e32 8058c2 8058c2 836ba1 867d81 8a9060 82a265 7bb569 73c76e 76aa7d
7a8c8d 7d6f9d 765c7c 6e495b 67363b 67363b 4461cb 4461cb 6773aa 8b8589 ae9869 86aa4d 5fbd32 37d017
5a9246 7e5476 a117a6 7a2485 523164 2b3f44 2b3f44 3a62cc 3a62cc 6374ab 8b878b b4996a 87ac49 5abe29
2dd108 568e3d 7e4b72 a708a7 7a1b86 4e2d66 214045 214045
""",
    ),
    CanvasPage(
      extent: (5, 3),
      frame: (10.3, 20.7, 9.4, 5.5),
      is_smooth: false,
      scale: 1.25,
      drawn: (13, 26, 12, 7),
      lights: """
79379e 79379e f36e3c f36e3c f36e3c 6da6da 6da6da e6dd78 e6dd78 e6dd78 601517 601517 79379e 79379e
f36e3c f36e3c f36e3c 6da6da 6da6da e6dd78 e6dd78 e6dd78 601517 601517 da4cb5 da4cb5 538453 538453
538453 cdbbf1 cdbbf1 47f38f 47f38f 47f38f c02a2e c02a2e da4cb5 da4cb5 538453 538453 538453 cdbbf1
cdbbf1 47f38f 47f38f 47f38f c02a2e c02a2e da4cb5 da4cb5 538453 538453 538453 cdbbf1 cdbbf1 47f38f
47f38f 47f38f c02a2e c02a2e 3a62cc 3a62cc b4996a b4996a b4996a 2dd108 2dd108 a708a7 a708a7 a708a7
214045 214045 3a62cc 3a62cc b4996a b4996a b4996a 2dd108 2dd108 a708a7 a708a7 a708a7 214045 214045
""",
    ),
  ]
    ## Hold picture that grows, one that keeps its squares, one that shrinks, and two at scales.

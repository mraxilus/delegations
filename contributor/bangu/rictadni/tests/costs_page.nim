## Hold what routines of `probes_page.nim` cost machine.
##   `tools/guard.nim` of tallier wrote it, so edit nothing here.
##     Write it again where change is meant, or where compiler or tracer moved.

{.experimental: "strictFuncs".}

import tallier/guards_page


const COSTS* = BaselinePage(  ## Hold build, then each routine.
  nim: "2.4.4",
  compiler: "V8 15.3.76.4 --no-opt --no-maglev --no-sparkplug --random-seed=1 --expose-gc " &
    "--min-semi-space-size=512 --max-semi-space-size=512",
  flags: "-d:release",
  tracer: "HeadlessChrome/153.0.8010.12 1280x800 --disable-smooth-scrolling " &
    "" &
    "--font-render-hinting=none",
  costs: @[
    CostPage(name: "askGismu of probes_page", counts: [
      Calls: 4, CallsInside: 217_760, Words: 7_812_288, WordsFirst: 1_953_072,
      WordsMiddle: 1_953_072, WordsMost: 1_953_072, Copies: 22_008, Nodes: 536, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "closeCard of probes_page", counts: [
      Calls: 4, CallsInside: 636, Words: 18_216, WordsFirst: 4_554, WordsMiddle: 4_554,
      WordsMost: 4_554, Copies: 184, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "closeMenu of probes_page", counts: [
      Calls: 4, CallsInside: 84, Words: 7_060, WordsFirst: 1_765, WordsMiddle: 1_765,
      WordsMost: 1_765, Copies: 0, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "findEnglish of probes_page", counts: [
      Calls: 4, CallsInside: 2_039_008, Words: 48_441_684, WordsFirst: 12_110_421,
      WordsMiddle: 12_110_421, WordsMost: 12_110_421, Copies: 35_976, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 160_912, Words: 3_523_728, WordsFirst: 880_932, WordsMiddle: 880_932,
      WordsMost: 880_932, Copies: 5_320, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 384,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 158_012, Words: 3_481_472, WordsFirst: 870_368, WordsMiddle: 870_368,
      WordsMost: 870_368, Copies: 7_176, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 807_448, Words: 24_704_456, WordsFirst: 6_176_114,
      WordsMiddle: 6_176_114, WordsMost: 6_176_114, Copies: 225_880, Nodes: 584, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 583_424, Words: 19_057_624, WordsFirst: 4_764_406,
      WordsMiddle: 4_764_406, WordsMost: 4_764_406, Copies: 170_908, Nodes: 288, Styles: 12,
      Layouts: 8, ElementsStyled: 196,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 622_164, Words: 19_905_584, WordsFirst: 4_976_396,
      WordsMiddle: 4_976_396, WordsMost: 4_976_396, Copies: 173_304, Nodes: 344, Styles: 24,
      Layouts: 16, ElementsStyled: 512,
    ]),
    CostPage(name: "openBoard of probes_page", counts: [
      Calls: 4, CallsInside: 225_225, Words: 5_420_514, WordsFirst: 1_354_566,
      WordsMiddle: 1_355_316, WordsMost: 1_355_316, Copies: 47_092, Nodes: 172, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 521_768, Words: 16_220_440, WordsFirst: 4_055_110,
      WordsMiddle: 4_055_110, WordsMost: 4_055_110, Copies: 207_836, Nodes: 4_092, Styles: 12,
      Layouts: 4, ElementsStyled: 2_796,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 91_453, Words: 3_430_239, WordsFirst: 3_430_239,
      WordsMiddle: 3_430_239, WordsMost: 3_430_239, Copies: 13_339, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 12_144, Words: 344_928, WordsFirst: 86_232, WordsMiddle: 86_232,
      WordsMost: 86_232, Copies: 808, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_828, Words: 333_524, WordsFirst: 83_381, WordsMiddle: 83_381,
      WordsMost: 83_381, Copies: 240, Nodes: 428, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 17_836, Words: 466_533, WordsFirst: 116_637, WordsMiddle: 116_632,
      WordsMost: 116_632, Copies: 2_908, Nodes: 240, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "readMeaning of probes_page", counts: [
      Calls: 4, CallsInside: 12_416, Words: 327_228, WordsFirst: 81_807, WordsMiddle: 81_807,
      WordsMost: 81_807, Copies: 2_116, Nodes: 112, Styles: 20, Layouts: 8, ElementsStyled: 104,
    ]),
    CostPage(name: "readTag of probes_page", counts: [
      Calls: 4, CallsInside: 14_328, Words: 371_608, WordsFirst: 92_902, WordsMiddle: 92_902,
      WordsMost: 92_902, Copies: 2_284, Nodes: 116, Styles: 16, Layouts: 8, ElementsStyled: 116,
    ]),
    CostPage(name: "redoTag of probes_page", counts: [
      Calls: 4, CallsInside: 399_720, Words: 13_734_788, WordsFirst: 3_433_697,
      WordsMiddle: 3_433_697, WordsMost: 3_433_697, Copies: 76_804, Nodes: 272, Styles: 24,
      Layouts: 12, ElementsStyled: 216,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 227_524, Words: 5_269_336, WordsFirst: 1_317_334,
      WordsMiddle: 1_317_334, WordsMost: 1_317_334, Copies: 30_572, Nodes: 636, Styles: 16,
      Layouts: 12, ElementsStyled: 468,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 17_444, Words: 460_148, WordsFirst: 115_037, WordsMiddle: 115_037,
      WordsMost: 115_037, Copies: 3_252, Nodes: 248, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 3_528, Words: 92_840, WordsFirst: 23_210, WordsMiddle: 23_210,
      WordsMost: 23_210, Copies: 688, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "stepWalk of probes_page", counts: [
      Calls: 4, CallsInside: 4_381, Words: 121_514, WordsFirst: 29_816, WordsMiddle: 30_566,
      WordsMost: 30_566, Copies: 1_100, Nodes: 0, Styles: 12, Layouts: 8, ElementsStyled: 20,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 589_432, Words: 19_228_657, WordsFirst: 4_807_168,
      WordsMiddle: 4_807_163, WordsMost: 4_807_163, Copies: 171_496, Nodes: 400, Styles: 20,
      Layouts: 16, ElementsStyled: 324,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 4_528_104, Words: 102_101_743, WordsFirst: 25_499_626,
      WordsMiddle: 25_534_039, WordsMost: 25_534_039, Copies: 589_439, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "takeLetter of probes_page", counts: [
      Calls: 4, CallsInside: 41_700, Words: 1_308_980, WordsFirst: 327_245, WordsMiddle: 327_245,
      WordsMost: 327_245, Copies: 2_424, Nodes: 276, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 112_084, Words: 2_757_724, WordsFirst: 689_431, WordsMiddle: 689_431,
      WordsMost: 689_431, Copies: 28_624, Nodes: 68, Styles: 4, Layouts: 4, ElementsStyled: 128,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 408, Words: 12_825, WordsFirst: 3_210, WordsMiddle: 3_205,
      WordsMost: 3_205, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 114_020, Words: 3_033_372, WordsFirst: 758_343, WordsMiddle: 758_343,
      WordsMost: 758_343, Copies: 29_360, Nodes: 220, Styles: 8, Layouts: 4, ElementsStyled: 192,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 32,
    ]),
    CostPage(name: "undoTag of probes_page", counts: [
      Calls: 4, CallsInside: 402_176, Words: 13_804_396, WordsFirst: 3_451_099,
      WordsMiddle: 3_451_099, WordsMost: 3_451_099, Copies: 77_360, Nodes: 312, Styles: 24,
      Layouts: 12, ElementsStyled: 240,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 577_592, Words: 18_898_948, WordsFirst: 4_724_737,
      WordsMiddle: 4_724_737, WordsMost: 4_724_737, Copies: 169_040, Nodes: 252, Styles: 24,
      Layouts: 12, ElementsStyled: 208,
    ]),
  ],
)

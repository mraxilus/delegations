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
    "--font-render-hinting=none",
  costs: @[
    CostPage(name: "askGismu of probes_page", counts: [
      Calls: 4, CallsInside: 217_760, Words: 7_812_288, WordsFirst: 1_953_072,
      WordsMiddle: 1_953_072, WordsMost: 1_953_072, Copies: 22_008, Nodes: 536, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "closeCard of probes_page", counts: [
      Calls: 4, CallsInside: 648, Words: 18_336, WordsFirst: 4_584, WordsMiddle: 4_584,
      WordsMost: 4_584, Copies: 184, Nodes: 0, Styles: 16, Layouts: 8, ElementsStyled: 44,
    ]),
    CostPage(name: "closeMenu of probes_page", counts: [
      Calls: 4, CallsInside: 96, Words: 7_180, WordsFirst: 1_795, WordsMiddle: 1_795,
      WordsMost: 1_795, Copies: 0, Nodes: 0, Styles: 8, Layouts: 4, ElementsStyled: 216,
    ]),
    CostPage(name: "findEnglish of probes_page", counts: [
      Calls: 4, CallsInside: 2_040_800, Words: 48_488_676, WordsFirst: 12_122_169,
      WordsMiddle: 12_122_169, WordsMost: 12_122_169, Copies: 36_280, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 161_440, Words: 3_539_800, WordsFirst: 884_950, WordsMiddle: 884_950,
      WordsMost: 884_950, Copies: 5_584, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 384,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 158_476, Words: 3_495_720, WordsFirst: 873_930, WordsMiddle: 873_930,
      WordsMost: 873_930, Copies: 7_408, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 807_460, Words: 24_704_576, WordsFirst: 6_176_144,
      WordsMiddle: 6_176_144, WordsMost: 6_176_144, Copies: 225_880, Nodes: 584, Styles: 20,
      Layouts: 12, ElementsStyled: 628,
    ]),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 583_424, Words: 19_057_624, WordsFirst: 4_764_406,
      WordsMiddle: 4_764_406, WordsMost: 4_764_406, Copies: 170_908, Nodes: 288, Styles: 12,
      Layouts: 8, ElementsStyled: 196,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 622_188, Words: 19_906_088, WordsFirst: 4_976_522,
      WordsMiddle: 4_976_522, WordsMost: 4_976_522, Copies: 173_304, Nodes: 344, Styles: 24,
      Layouts: 16, ElementsStyled: 512,
    ]),
    CostPage(name: "openBoard of probes_page", counts: [
      Calls: 4, CallsInside: 225_233, Words: 5_420_642, WordsFirst: 1_354_598,
      WordsMiddle: 1_355_348, WordsMost: 1_355_348, Copies: 47_092, Nodes: 172, Styles: 8,
      Layouts: 4, ElementsStyled: 696,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 521_768, Words: 16_220_440, WordsFirst: 4_055_110,
      WordsMiddle: 4_055_110, WordsMost: 4_055_110, Copies: 207_836, Nodes: 4_092, Styles: 12,
      Layouts: 4, ElementsStyled: 2_796,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 91_453, Words: 3_430_372, WordsFirst: 3_430_372,
      WordsMiddle: 3_430_372, WordsMost: 3_430_372, Copies: 13_339, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 12_156, Words: 345_048, WordsFirst: 86_262, WordsMiddle: 86_262,
      WordsMost: 86_262, Copies: 808, Nodes: 68, Styles: 16, Layouts: 8, ElementsStyled: 260,
    ]),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_844, Words: 333_796, WordsFirst: 83_449, WordsMiddle: 83_449,
      WordsMost: 83_449, Copies: 240, Nodes: 428, Styles: 28, Layouts: 12, ElementsStyled: 988,
    ]),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 17_848, Words: 466_653, WordsFirst: 116_667, WordsMiddle: 116_662,
      WordsMost: 116_662, Copies: 2_908, Nodes: 240, Styles: 8, Layouts: 4, ElementsStyled: 292,
    ]),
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
      Calls: 4, CallsInside: 227_536, Words: 5_269_572, WordsFirst: 1_317_393,
      WordsMiddle: 1_317_393, WordsMost: 1_317_393, Copies: 30_576, Nodes: 636, Styles: 16,
      Layouts: 12, ElementsStyled: 468,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 17_452, Words: 460_276, WordsFirst: 115_069, WordsMiddle: 115_069,
      WordsMost: 115_069, Copies: 3_252, Nodes: 248, Styles: 20, Layouts: 12, ElementsStyled: 912,
    ]),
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
      Calls: 4, CallsInside: 41_720, Words: 1_309_388, WordsFirst: 327_347, WordsMiddle: 327_347,
      WordsMost: 327_347, Copies: 2_424, Nodes: 276, Styles: 24, Layouts: 12, ElementsStyled: 312,
    ]),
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

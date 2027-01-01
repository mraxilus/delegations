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
      Calls: 4, CallsInside: 217_872, Words: 7_775_668, WordsFirst: 1_943_917,
      WordsMiddle: 1_943_917, WordsMost: 1_943_917, Copies: 22_008, Nodes: 536, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "closeCard of probes_page", counts: [
      Calls: 4, CallsInside: 404, Words: 10_784, WordsFirst: 2_696, WordsMiddle: 2_696,
      WordsMost: 2_696, Copies: 112, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "closeMenu of probes_page", counts: [
      Calls: 4, CallsInside: 84, Words: 7_060, WordsFirst: 1_765, WordsMiddle: 1_765,
      WordsMost: 1_765, Copies: 0, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "findEnglish of probes_page", counts: [
      Calls: 4, CallsInside: 1_906_600, Words: 45_591_248, WordsFirst: 11_397_812,
      WordsMiddle: 11_397_812, WordsMost: 11_397_812, Copies: 35_796, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 158_828, Words: 3_470_148, WordsFirst: 867_537, WordsMiddle: 867_537,
      WordsMost: 867_537, Copies: 5_100, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 392,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 155_984, Words: 3_429_348, WordsFirst: 857_337, WordsMiddle: 857_337,
      WordsMost: 857_337, Copies: 6_984, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 60,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 674_980, Words: 19_972_736, WordsFirst: 4_993_184,
      WordsMiddle: 4_993_184, WordsMost: 4_993_184, Copies: 198_908, Nodes: 584, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 461_268, Words: 14_615_072, WordsFirst: 3_653_768,
      WordsMiddle: 3_653_768, WordsMost: 3_653_768, Copies: 148_384, Nodes: 288, Styles: 12,
      Layouts: 8, ElementsStyled: 192,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 499_548, Words: 15_452_956, WordsFirst: 3_863_239,
      WordsMiddle: 3_863_239, WordsMost: 3_863_239, Copies: 151_228, Nodes: 300, Styles: 16,
      Layouts: 12, ElementsStyled: 388,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 484_400, Words: 15_248_868, WordsFirst: 3_812_217,
      WordsMiddle: 3_812_217, WordsMost: 3_812_217, Copies: 189_280, Nodes: 4_092, Styles: 12,
      Layouts: 4, ElementsStyled: 2_813,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 91_579, Words: 3_429_376, WordsFirst: 3_429_376,
      WordsMiddle: 3_429_376, WordsMost: 3_429_376, Copies: 13_450, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_608, Words: 273_896, WordsFirst: 68_474, WordsMiddle: 68_474,
      WordsMost: 68_474, Copies: 724, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_728, Words: 325_688, WordsFirst: 81_422, WordsMiddle: 81_422,
      WordsMost: 81_422, Copies: 204, Nodes: 412, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 17_596, Words: 460_245, WordsFirst: 115_065, WordsMiddle: 115_060,
      WordsMost: 115_060, Copies: 2_788, Nodes: 240, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "readMeaning of probes_page", counts: [
      Calls: 4, CallsInside: 12_164, Words: 318_328, WordsFirst: 79_582, WordsMiddle: 79_582,
      WordsMost: 79_582, Copies: 1_996, Nodes: 112, Styles: 20, Layouts: 8, ElementsStyled: 76,
    ]),
    CostPage(name: "readTag of probes_page", counts: [
      Calls: 4, CallsInside: 12_588, Words: 329_996, WordsFirst: 82_499, WordsMiddle: 82_499,
      WordsMost: 82_499, Copies: 2_088, Nodes: 112, Styles: 16, Layouts: 8, ElementsStyled: 96,
    ]),
    CostPage(name: "redoTag of probes_page", counts: [
      Calls: 4, CallsInside: 298_144, Words: 9_833_388, WordsFirst: 2_458_347,
      WordsMiddle: 2_458_347, WordsMost: 2_458_347, Copies: 65_228, Nodes: 268, Styles: 24,
      Layouts: 12, ElementsStyled: 220,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 225_012, Words: 5_205_812, WordsFirst: 1_301_453,
      WordsMiddle: 1_301_453, WordsMost: 1_301_453, Copies: 30_192, Nodes: 632, Styles: 16,
      Layouts: 12, ElementsStyled: 444,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 16_192, Words: 427_672, WordsFirst: 106_918, WordsMiddle: 106_918,
      WordsMost: 106_918, Copies: 2_976, Nodes: 248, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 3_840, Words: 99_012, WordsFirst: 24_753, WordsMiddle: 24_753,
      WordsMost: 24_753, Copies: 656, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 467_062, Words: 14_780_643, WordsFirst: 3_694_461,
      WordsMiddle: 3_695_394, WordsMost: 3_695_394, Copies: 148_916, Nodes: 400, Styles: 20,
      Layouts: 16, ElementsStyled: 317,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_412, Words: 75_585_443, WordsFirst: 18_873_047,
      WordsMiddle: 18_904_132, WordsMost: 18_904_132, Copies: 497_687, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 164,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 112_116, Words: 2_755_936, WordsFirst: 688_984, WordsMiddle: 688_984,
      WordsMost: 688_984, Copies: 28_636, Nodes: 68, Styles: 4, Layouts: 4, ElementsStyled: 132,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 408, Words: 12_781, WordsFirst: 3_199, WordsMiddle: 3_194,
      WordsMost: 3_194, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 24,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 95_865, Words: 2_552_406, WordsFirst: 634_458, WordsMiddle: 639_316,
      WordsMost: 639_316, Copies: 25_105, Nodes: 204, Styles: 8, Layouts: 4, ElementsStyled: 100,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 36,
    ]),
    CostPage(name: "undoTag of probes_page", counts: [
      Calls: 4, CallsInside: 300_496, Words: 9_900_256, WordsFirst: 2_475_064,
      WordsMiddle: 2_475_064, WordsMost: 2_475_064, Copies: 65_732, Nodes: 308, Styles: 24,
      Layouts: 12, ElementsStyled: 244,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 454_444, Words: 14_436_280, WordsFirst: 3_609_070,
      WordsMiddle: 3_609_070, WordsMost: 3_609_070, Copies: 146_656, Nodes: 248, Styles: 24,
      Layouts: 12, ElementsStyled: 212,
    ]),
  ],
)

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
      Calls: 4, CallsInside: 217_760, Words: 7_812_240, WordsFirst: 1_953_060,
      WordsMiddle: 1_953_060, WordsMost: 1_953_060, Copies: 22_008, Nodes: 536, Styles: 0,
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
      Calls: 4, CallsInside: 1_906_664, Words: 45_592_788, WordsFirst: 11_398_197,
      WordsMiddle: 11_398_197, WordsMost: 11_398_197, Copies: 35_804, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 158_892, Words: 3_471_688, WordsFirst: 867_922, WordsMiddle: 867_922,
      WordsMost: 867_922, Copies: 5_108, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 388,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 156_048, Words: 3_430_888, WordsFirst: 857_722, WordsMiddle: 857_722,
      WordsMost: 857_722, Copies: 6_992, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 674_700, Words: 19_966_940, WordsFirst: 4_991_735,
      WordsMiddle: 4_991_735, WordsMost: 4_991_735, Copies: 198_908, Nodes: 584, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 461_268, Words: 14_615_072, WordsFirst: 3_653_768,
      WordsMiddle: 3_653_768, WordsMost: 3_653_768, Copies: 148_384, Nodes: 288, Styles: 12,
      Layouts: 8, ElementsStyled: 188,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 499_548, Words: 15_452_988, WordsFirst: 3_863_247,
      WordsMiddle: 3_863_247, WordsMost: 3_863_247, Copies: 151_228, Nodes: 300, Styles: 16,
      Layouts: 12, ElementsStyled: 376,
    ]),
    CostPage(name: "openBoard of probes_page", counts: [
      Calls: 4, CallsInside: 225_225, Words: 5_420_514, WordsFirst: 1_354_566,
      WordsMiddle: 1_355_316, WordsMost: 1_355_316, Copies: 47_092, Nodes: 172, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 485_488, Words: 15_276_364, WordsFirst: 3_819_091,
      WordsMiddle: 3_819_091, WordsMost: 3_819_091, Copies: 189_696, Nodes: 4_092, Styles: 12,
      Layouts: 4, ElementsStyled: 2_800,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 91_444, Words: 3_428_953, WordsFirst: 3_428_953,
      WordsMiddle: 3_428_953, WordsMost: 3_428_953, Copies: 13_339, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 12_176, Words: 345_588, WordsFirst: 86_397, WordsMiddle: 86_397,
      WordsMost: 86_397, Copies: 820, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_736, Words: 329_440, WordsFirst: 82_360, WordsMiddle: 82_360,
      WordsMost: 82_360, Copies: 204, Nodes: 428, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 17_596, Words: 460_245, WordsFirst: 115_065, WordsMiddle: 115_060,
      WordsMost: 115_060, Copies: 2_788, Nodes: 240, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "readMeaning of probes_page", counts: [
      Calls: 4, CallsInside: 12_164, Words: 318_328, WordsFirst: 79_582, WordsMiddle: 79_582,
      WordsMost: 79_582, Copies: 1_996, Nodes: 112, Styles: 20, Layouts: 8, ElementsStyled: 68,
    ]),
    CostPage(name: "readTag of probes_page", counts: [
      Calls: 4, CallsInside: 12_588, Words: 329_996, WordsFirst: 82_499, WordsMiddle: 82_499,
      WordsMost: 82_499, Copies: 2_088, Nodes: 112, Styles: 16, Layouts: 8, ElementsStyled: 88,
    ]),
    CostPage(name: "redoTag of probes_page", counts: [
      Calls: 4, CallsInside: 298_212, Words: 9_834_688, WordsFirst: 2_458_672,
      WordsMiddle: 2_458_672, WordsMost: 2_458_672, Copies: 65_236, Nodes: 268, Styles: 24,
      Layouts: 12, ElementsStyled: 208,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 225_204, Words: 5_211_144, WordsFirst: 1_302_786,
      WordsMiddle: 1_302_786, WordsMost: 1_302_786, Copies: 30_272, Nodes: 632, Styles: 16,
      Layouts: 12, ElementsStyled: 432,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 16_388, Words: 433_028, WordsFirst: 108_257, WordsMiddle: 108_257,
      WordsMost: 108_257, Copies: 3_056, Nodes: 248, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 3_528, Words: 92_840, WordsFirst: 23_210, WordsMiddle: 23_210,
      WordsMost: 23_210, Copies: 688, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "stepWalk of probes_page", counts: [
      Calls: 4, CallsInside: 4_313, Words: 119_990, WordsFirst: 29_435, WordsMiddle: 30_185,
      WordsMost: 30_185, Copies: 1_088, Nodes: 0, Styles: 12, Layouts: 8, ElementsStyled: 20,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 467_236, Words: 14_783_161, WordsFirst: 3_695_794,
      WordsMiddle: 3_695_789, WordsMost: 3_695_789, Copies: 148_996, Nodes: 400, Styles: 20,
      Layouts: 16, ElementsStyled: 296,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_412, Words: 75_585_443, WordsFirst: 18_873_047,
      WordsMiddle: 18_904_132, WordsMost: 18_904_132, Copies: 497_687, Nodes: 240, Styles: 4,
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
      Calls: 4, CallsInside: 408, Words: 12_781, WordsFirst: 3_199, WordsMiddle: 3_194,
      WordsMost: 3_194, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 114_020, Words: 3_033_372, WordsFirst: 758_343, WordsMiddle: 758_343,
      WordsMost: 758_343, Copies: 29_360, Nodes: 220, Styles: 8, Layouts: 4, ElementsStyled: 96,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 32,
    ]),
    CostPage(name: "undoTag of probes_page", counts: [
      Calls: 4, CallsInside: 300_564, Words: 9_901_556, WordsFirst: 2_475_389,
      WordsMiddle: 2_475_389, WordsMost: 2_475_389, Copies: 65_740, Nodes: 308, Styles: 24,
      Layouts: 12, ElementsStyled: 232,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 454_444, Words: 14_436_280, WordsFirst: 3_609_070,
      WordsMiddle: 3_609_070, WordsMost: 3_609_070, Copies: 146_656, Nodes: 248, Styles: 24,
      Layouts: 12, ElementsStyled: 200,
    ]),
  ],
)

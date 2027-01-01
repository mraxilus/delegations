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
      Calls: 4, CallsInside: 674_980, Words: 19_972_736, WordsFirst: 4_993_184,
      WordsMiddle: 4_993_184, WordsMost: 4_993_184, Copies: 198_908, Nodes: 584, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 461_268, Words: 14_615_072, WordsFirst: 3_653_768,
      WordsMiddle: 3_653_768, WordsMost: 3_653_768, Copies: 148_384, Nodes: 288, Styles: 12,
      Layouts: 8, ElementsStyled: 188,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 499_548, Words: 15_452_956, WordsFirst: 3_863_239,
      WordsMiddle: 3_863_239, WordsMost: 3_863_239, Copies: 151_228, Nodes: 300, Styles: 16,
      Layouts: 12, ElementsStyled: 376,
    ]),
    CostPage(name: "openBoard of probes_page", counts: [
      Calls: 4, CallsInside: 222_884, Words: 5_337_928, WordsFirst: 1_334_482,
      WordsMiddle: 1_334_482, WordsMost: 1_334_482, Copies: 46_376, Nodes: 168, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 484_400, Words: 15_248_924, WordsFirst: 3_812_231,
      WordsMiddle: 3_812_231, WordsMost: 3_812_231, Copies: 189_280, Nodes: 4_092, Styles: 12,
      Layouts: 4, ElementsStyled: 2_800,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 91_624, Words: 3_434_166, WordsFirst: 3_434_166,
      WordsMiddle: 3_434_166, WordsMost: 3_434_166, Copies: 13_451, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 12_176, Words: 345_588, WordsFirst: 86_397, WordsMiddle: 86_397,
      WordsMost: 86_397, Copies: 820, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_736, Words: 325_760, WordsFirst: 81_440, WordsMiddle: 81_440,
      WordsMost: 81_440, Copies: 204, Nodes: 412, Styles: 0, Layouts: 0, ElementsStyled: 0,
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
      Calls: 4, CallsInside: 225_012, Words: 5_205_812, WordsFirst: 1_301_453,
      WordsMiddle: 1_301_453, WordsMost: 1_301_453, Copies: 30_192, Nodes: 632, Styles: 16,
      Layouts: 12, ElementsStyled: 432,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 16_196, Words: 427_692, WordsFirst: 106_923, WordsMiddle: 106_923,
      WordsMost: 106_923, Copies: 2_976, Nodes: 248, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 3_332, Words: 87_416, WordsFirst: 21_854, WordsMiddle: 21_854,
      WordsMost: 21_854, Copies: 608, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "stepWalk of probes_page", counts: [
      Calls: 4, CallsInside: 3_225, Words: 90_030, WordsFirst: 21_945, WordsMiddle: 22_695,
      WordsMost: 22_695, Copies: 632, Nodes: 0, Styles: 12, Layouts: 8, ElementsStyled: 20,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 467_044, Words: 14_777_829, WordsFirst: 3_694_461,
      WordsMiddle: 3_694_456, WordsMost: 3_694_456, Copies: 148_916, Nodes: 400, Styles: 20,
      Layouts: 16, ElementsStyled: 296,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_412, Words: 75_585_443, WordsFirst: 18_873_047,
      WordsMiddle: 18_904_132, WordsMost: 18_904_132, Copies: 497_687, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "takeLetter of probes_page", counts: [
      Calls: 4, CallsInside: 38_816, Words: 1_196_712, WordsFirst: 299_178, WordsMiddle: 299_178,
      WordsMost: 299_178, Copies: 1_420, Nodes: 272, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 112_360, Words: 2_762_856, WordsFirst: 690_714, WordsMiddle: 690_714,
      WordsMost: 690_714, Copies: 28_700, Nodes: 68, Styles: 4, Layouts: 4, ElementsStyled: 128,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 408, Words: 12_781, WordsFirst: 3_199, WordsMiddle: 3_194,
      WordsMost: 3_194, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 95_937, Words: 2_553_638, WordsFirst: 634_766, WordsMiddle: 639_624,
      WordsMost: 639_624, Copies: 25_105, Nodes: 204, Styles: 8, Layouts: 4, ElementsStyled: 96,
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

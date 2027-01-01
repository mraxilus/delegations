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
      Calls: 4, CallsInside: 1_894_512, Words: 45_349_696, WordsFirst: 11_337_424,
      WordsMiddle: 11_337_424, WordsMost: 11_337_424, Copies: 35_704, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 146_892, Words: 3_231_276, WordsFirst: 807_819, WordsMiddle: 807_819,
      WordsMost: 807_819, Copies: 5_008, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 147_176, Words: 3_253_368, WordsFirst: 813_342, WordsMiddle: 813_342,
      WordsMost: 813_342, Copies: 6_892, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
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
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 483_376, Words: 15_225_208, WordsFirst: 3_806_302,
      WordsMiddle: 3_806_302, WordsMost: 3_806_302, Copies: 189_072, Nodes: 4_092, Styles: 12,
      Layouts: 4, ElementsStyled: 2_793,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 86_155, Words: 3_287_777, WordsFirst: 3_287_777,
      WordsMiddle: 3_287_777, WordsMost: 3_287_777, Copies: 12_264, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_552, Words: 271_420, WordsFirst: 67_855, WordsMiddle: 67_855,
      WordsMost: 67_855, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_728, Words: 323_360, WordsFirst: 80_840, WordsMiddle: 80_840,
      WordsMost: 80_840, Copies: 204, Nodes: 404, Styles: 0, Layouts: 0, ElementsStyled: 0,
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
      Calls: 4, CallsInside: 298_048, Words: 9_830_732, WordsFirst: 2_457_683,
      WordsMiddle: 2_457_683, WordsMost: 2_457_683, Copies: 65_188, Nodes: 268, Styles: 24,
      Layouts: 12, ElementsStyled: 208,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 224_916, Words: 5_203_108, WordsFirst: 1_300_777,
      WordsMiddle: 1_300_777, WordsMost: 1_300_777, Copies: 30_152, Nodes: 632, Styles: 16,
      Layouts: 12, ElementsStyled: 432,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 16_096, Words: 424_960, WordsFirst: 106_240, WordsMiddle: 106_240,
      WordsMost: 106_240, Copies: 2_936, Nodes: 248, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 3_224, Words: 84_644, WordsFirst: 21_161, WordsMiddle: 21_161,
      WordsMost: 21_161, Copies: 568, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 466_966, Words: 14_777_939, WordsFirst: 3_693_785,
      WordsMiddle: 3_694_718, WordsMost: 3_694_718, Copies: 148_876, Nodes: 400, Styles: 20,
      Layouts: 16, ElementsStyled: 305,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_412, Words: 75_585_443, WordsFirst: 18_873_047,
      WordsMiddle: 18_904_132, WordsMost: 18_904_132, Copies: 497_687, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 110_072, Words: 2_700_556, WordsFirst: 675_139, WordsMiddle: 675_139,
      WordsMost: 675_139, Copies: 28_036, Nodes: 68, Styles: 4, Layouts: 4, ElementsStyled: 128,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 408, Words: 12_781, WordsFirst: 3_199, WordsMiddle: 3_194,
      WordsMost: 3_194, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 84_221, Words: 2_239_743, WordsFirst: 556_611, WordsMiddle: 561_044,
      WordsMost: 561_044, Copies: 22_005, Nodes: 196, Styles: 8, Layouts: 4, ElementsStyled: 96,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 32,
    ]),
    CostPage(name: "undoTag of probes_page", counts: [
      Calls: 4, CallsInside: 300_400, Words: 9_897_600, WordsFirst: 2_474_400,
      WordsMiddle: 2_474_400, WordsMost: 2_474_400, Copies: 65_692, Nodes: 308, Styles: 24,
      Layouts: 12, ElementsStyled: 232,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 454_444, Words: 14_436_280, WordsFirst: 3_609_070,
      WordsMiddle: 3_609_070, WordsMost: 3_609_070, Copies: 146_656, Nodes: 248, Styles: 24,
      Layouts: 12, ElementsStyled: 200,
    ]),
  ],
)

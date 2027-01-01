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
      Calls: 4, CallsInside: 392, Words: 10_492, WordsFirst: 2_623, WordsMiddle: 2_623,
      WordsMost: 2_623, Copies: 112, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "closeMenu of probes_page", counts: [
      Calls: 4, CallsInside: 84, Words: 7_060, WordsFirst: 1_765, WordsMiddle: 1_765,
      WordsMost: 1_765, Copies: 0, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "findEnglish of probes_page", counts: [
      Calls: 4, CallsInside: 1_888_688, Words: 45_228_892, WordsFirst: 11_307_223,
      WordsMiddle: 11_307_223, WordsMost: 11_307_223, Copies: 35_520, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 141_076, Words: 3_110_372, WordsFirst: 777_593, WordsMiddle: 777_593,
      WordsMost: 777_593, Copies: 4_824, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 140_984, Words: 3_125_080, WordsFirst: 781_270, WordsMiddle: 781_270,
      WordsMost: 781_270, Copies: 6_708, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 674_976, Words: 19_972_708, WordsFirst: 4_993_177,
      WordsMiddle: 4_993_177, WordsMost: 4_993_177, Copies: 198_908, Nodes: 584, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 461_264, Words: 14_615_044, WordsFirst: 3_653_761,
      WordsMiddle: 3_653_761, WordsMost: 3_653_761, Copies: 148_384, Nodes: 288, Styles: 12,
      Layouts: 8, ElementsStyled: 188,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 499_532, Words: 15_452_636, WordsFirst: 3_863_159,
      WordsMiddle: 3_863_159, WordsMost: 3_863_159, Copies: 151_228, Nodes: 300, Styles: 16,
      Layouts: 12, ElementsStyled: 376,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 479_440, Words: 15_123_152, WordsFirst: 3_780_788,
      WordsMiddle: 3_780_788, WordsMost: 3_780_788, Copies: 188_280, Nodes: 4_068, Styles: 12,
      Layouts: 4, ElementsStyled: 2_777,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 78_414, Words: 3_084_306, WordsFirst: 3_084_306,
      WordsMiddle: 3_084_306, WordsMost: 3_084_306, Copies: 9_852, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_552, Words: 271_420, WordsFirst: 67_855, WordsMiddle: 67_855,
      WordsMost: 67_855, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_652, Words: 317_648, WordsFirst: 79_412, WordsMiddle: 79_412,
      WordsMost: 79_412, Copies: 200, Nodes: 388, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 17_596, Words: 460_245, WordsFirst: 115_065, WordsMiddle: 115_060,
      WordsMost: 115_060, Copies: 2_788, Nodes: 240, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "readMeaning of probes_page", counts: [
      Calls: 4, CallsInside: 12_152, Words: 318_036, WordsFirst: 79_509, WordsMiddle: 79_509,
      WordsMost: 79_509, Copies: 1_996, Nodes: 112, Styles: 20, Layouts: 8, ElementsStyled: 68,
    ]),
    CostPage(name: "readTag of probes_page", counts: [
      Calls: 4, CallsInside: 12_576, Words: 329_704, WordsFirst: 82_426, WordsMiddle: 82_426,
      WordsMost: 82_426, Copies: 2_088, Nodes: 112, Styles: 16, Layouts: 8, ElementsStyled: 88,
    ]),
    CostPage(name: "redoTag of probes_page", counts: [
      Calls: 4, CallsInside: 297_924, Words: 9_827_796, WordsFirst: 2_456_949,
      WordsMiddle: 2_456_949, WordsMost: 2_456_949, Copies: 65_184, Nodes: 268, Styles: 24,
      Layouts: 12, ElementsStyled: 208,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 224_656, Words: 5_196_432, WordsFirst: 1_299_108,
      WordsMiddle: 1_299_108, WordsMost: 1_299_108, Copies: 30_064, Nodes: 632, Styles: 16,
      Layouts: 12, ElementsStyled: 432,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 15_840, Words: 418_272, WordsFirst: 104_568, WordsMiddle: 104_568,
      WordsMost: 104_568, Copies: 2_848, Nodes: 248, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 3_012, Words: 79_016, WordsFirst: 19_754, WordsMiddle: 19_754,
      WordsMost: 19_754, Copies: 480, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 466_706, Words: 14_771_263, WordsFirst: 3_692_116,
      WordsMiddle: 3_693_049, WordsMost: 3_693_049, Copies: 148_788, Nodes: 400, Styles: 20,
      Layouts: 16, ElementsStyled: 305,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_376, Words: 75_582_879, WordsFirst: 18_872_406,
      WordsMiddle: 18_903_491, WordsMost: 18_903_491, Copies: 497_679, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 107_536, Words: 2_639_700, WordsFirst: 659_925, WordsMiddle: 659_925,
      WordsMost: 659_925, Copies: 27_684, Nodes: 68, Styles: 4, Layouts: 4, ElementsStyled: 128,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 408, Words: 12_781, WordsFirst: 3_199, WordsMiddle: 3_194,
      WordsMost: 3_194, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 90_712, Words: 2_284_588, WordsFirst: 571_147, WordsMiddle: 571_147,
      WordsMost: 571_147, Copies: 16_864, Nodes: 180, Styles: 8, Layouts: 4, ElementsStyled: 96,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 32,
    ]),
    CostPage(name: "undoTag of probes_page", counts: [
      Calls: 4, CallsInside: 300_276, Words: 9_894_664, WordsFirst: 2_473_666,
      WordsMiddle: 2_473_666, WordsMost: 2_473_666, Copies: 65_688, Nodes: 308, Styles: 24,
      Layouts: 12, ElementsStyled: 232,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 454_440, Words: 14_436_252, WordsFirst: 3_609_063,
      WordsMiddle: 3_609_063, WordsMost: 3_609_063, Copies: 146_656, Nodes: 248, Styles: 24,
      Layouts: 12, ElementsStyled: 200,
    ]),
  ],
)

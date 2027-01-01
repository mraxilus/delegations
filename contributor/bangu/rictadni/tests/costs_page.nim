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
      Calls: 4, CallsInside: 1_893_016, Words: 45_315_308, WordsFirst: 11_328_827,
      WordsMiddle: 11_328_827, WordsMost: 11_328_827, Copies: 35_548, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 145_316, Words: 3_195_256, WordsFirst: 798_814, WordsMiddle: 798_814,
      WordsMost: 798_814, Copies: 4_852, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 145_216, Words: 3_209_532, WordsFirst: 802_383, WordsMiddle: 802_383,
      WordsMost: 802_383, Copies: 6_736, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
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
      Calls: 4, CallsInside: 499_544, Words: 15_452_928, WordsFirst: 3_863_232,
      WordsMiddle: 3_863_232, WordsMost: 3_863_232, Copies: 151_228, Nodes: 300, Styles: 16,
      Layouts: 12, ElementsStyled: 376,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 483_336, Words: 15_224_656, WordsFirst: 3_806_164,
      WordsMiddle: 3_806_164, WordsMost: 3_806_164, Copies: 189_136, Nodes: 4_092, Styles: 12,
      Layouts: 4, ElementsStyled: 2_793,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 83_528, Words: 3_218_649, WordsFirst: 3_218_649,
      WordsMiddle: 3_218_649, WordsMost: 3_218_649, Copies: 11_473, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_552, Words: 271_420, WordsFirst: 67_855, WordsMiddle: 67_855,
      WordsMost: 67_855, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_668, Words: 322_092, WordsFirst: 80_523, WordsMiddle: 80_523,
      WordsMost: 80_523, Copies: 200, Nodes: 404, Styles: 0, Layouts: 0, ElementsStyled: 0,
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
      Calls: 4, CallsInside: 297_924, Words: 9_827_796, WordsFirst: 2_456_949,
      WordsMiddle: 2_456_949, WordsMost: 2_456_949, Copies: 65_184, Nodes: 268, Styles: 24,
      Layouts: 12, ElementsStyled: 208,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 224_856, Words: 5_201_912, WordsFirst: 1_300_478,
      WordsMiddle: 1_300_478, WordsMost: 1_300_478, Copies: 30_148, Nodes: 632, Styles: 16,
      Layouts: 12, ElementsStyled: 432,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 16_040, Words: 423_752, WordsFirst: 105_938, WordsMiddle: 105_938,
      WordsMost: 105_938, Copies: 2_932, Nodes: 248, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 3_200, Words: 84_156, WordsFirst: 21_039, WordsMiddle: 21_039,
      WordsMost: 21_039, Copies: 564, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 466_906, Words: 14_776_743, WordsFirst: 3_693_486,
      WordsMiddle: 3_694_419, WordsMost: 3_694_419, Copies: 148_872, Nodes: 400, Styles: 20,
      Layouts: 16, ElementsStyled: 305,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_376, Words: 75_582_879, WordsFirst: 18_872_406,
      WordsMiddle: 18_903_491, WordsMost: 18_903_491, Copies: 497_679, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 108_736, Words: 2_673_120, WordsFirst: 668_280, WordsMiddle: 668_280,
      WordsMost: 668_280, Copies: 28_064, Nodes: 68, Styles: 4, Layouts: 4, ElementsStyled: 128,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 408, Words: 12_781, WordsFirst: 3_199, WordsMiddle: 3_194,
      WordsMost: 3_194, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 111_144, Words: 2_827_412, WordsFirst: 706_853, WordsMiddle: 706_853,
      WordsMost: 706_853, Copies: 23_340, Nodes: 196, Styles: 8, Layouts: 4, ElementsStyled: 96,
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

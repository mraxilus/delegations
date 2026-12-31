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
      Calls: 4, CallsInside: 217_868, Words: 7_775_516, WordsFirst: 1_943_879,
      WordsMiddle: 1_943_879, WordsMost: 1_943_879, Copies: 22_008, Nodes: 536, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "closeCard of probes_page", counts: [
      Calls: 4, CallsInside: 8, Words: 176, WordsFirst: 44, WordsMiddle: 44, WordsMost: 44,
      Copies: 0, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "closeMenu of probes_page", counts: [
      Calls: 4, CallsInside: 80, Words: 6_996, WordsFirst: 1_749, WordsMiddle: 1_749,
      WordsMost: 1_749, Copies: 0, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "findEnglish of probes_page", counts: [
      Calls: 4, CallsInside: 1_869_644, Words: 44_896_940, WordsFirst: 11_224_235,
      WordsMiddle: 11_224_235, WordsMost: 11_224_235, Copies: 37_688, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 123_004, Words: 2_801_500, WordsFirst: 700_375, WordsMiddle: 700_375,
      WordsMost: 700_375, Copies: 7_196, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 131_748, Words: 2_988_664, WordsFirst: 747_166, WordsMiddle: 747_166,
      WordsMost: 747_166, Copies: 8_876, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 669_724, Words: 19_823_684, WordsFirst: 4_955_921,
      WordsMiddle: 4_955_921, WordsMost: 4_955_921, Copies: 196_596, Nodes: 492, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 455_108, Words: 14_441_628, WordsFirst: 3_610_407,
      WordsMiddle: 3_610_407, WordsMost: 3_610_407, Copies: 145_712, Nodes: 288, Styles: 8,
      Layouts: 8, ElementsStyled: 192,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 498_012, Words: 15_412_940, WordsFirst: 3_853_235,
      WordsMiddle: 3_853_235, WordsMost: 3_853_235, Copies: 150_804, Nodes: 176, Styles: 8,
      Layouts: 8, ElementsStyled: 140,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 481_404, Words: 15_129_900, WordsFirst: 3_782_475,
      WordsMiddle: 3_782_475, WordsMost: 3_782_475, Copies: 186_992, Nodes: 4_028, Styles: 12,
      Layouts: 4, ElementsStyled: 2_745,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 56_078, Words: 2_507_811, WordsFirst: 2_507_811,
      WordsMiddle: 2_507_811, WordsMost: 2_507_811, Copies: 5_615, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_540, Words: 270_924, WordsFirst: 67_731, WordsMiddle: 67_731,
      WordsMost: 67_731, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 17_584, Words: 459_928, WordsFirst: 114_982, WordsMiddle: 114_982,
      WordsMost: 114_982, Copies: 2_788, Nodes: 240, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "readMeaning of probes_page", counts: [
      Calls: 4, CallsInside: 12_000, Words: 314_684, WordsFirst: 78_671, WordsMiddle: 78_671,
      WordsMost: 78_671, Copies: 1_948, Nodes: 116, Styles: 16, Layouts: 8, ElementsStyled: 108,
    ]),
    CostPage(name: "readTag of probes_page", counts: [
      Calls: 4, CallsInside: 12_216, Words: 320_944, WordsFirst: 80_236, WordsMiddle: 80_236,
      WordsMost: 80_236, Copies: 1_976, Nodes: 116, Styles: 4, Layouts: 4, ElementsStyled: 92,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 223_440, Words: 5_160_996, WordsFirst: 1_290_249,
      WordsMiddle: 1_290_249, WordsMost: 1_290_249, Copies: 29_660, Nodes: 636, Styles: 8,
      Layouts: 8, ElementsStyled: 460,
    ]),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 1_816, Words: 47_404, WordsFirst: 11_851, WordsMiddle: 11_851,
      WordsMost: 11_851, Copies: 136, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 459_354, Words: 14_565_562, WordsFirst: 3_640_687,
      WordsMiddle: 3_641_625, WordsMost: 3_641_625, Copies: 145_720, Nodes: 404, Styles: 8,
      Layouts: 8, ElementsStyled: 309,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_256_180, Words: 75_377_586, WordsFirst: 18_845_739,
      WordsMiddle: 18_843_949, WordsMost: 18_843_949, Copies: 494_548, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 400, Words: 12_528, WordsFirst: 3_132, WordsMiddle: 3_132,
      WordsMost: 3_132, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 28,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 447_480, Words: 14_241_176, WordsFirst: 3_560_294,
      WordsMiddle: 3_560_294, WordsMost: 3_560_294, Copies: 143_820, Nodes: 248, Styles: 16,
      Layouts: 8, ElementsStyled: 188,
    ]),
  ],
)

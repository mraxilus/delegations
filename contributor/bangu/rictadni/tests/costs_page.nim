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
      Calls: 4, CallsInside: 1_883_336, Words: 45_177_948, WordsFirst: 11_294_487,
      WordsMiddle: 11_294_487, WordsMost: 11_294_487, Copies: 37_980, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 136_636, Words: 3_080_980, WordsFirst: 770_245, WordsMiddle: 770_245,
      WordsMost: 770_245, Copies: 7_488, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 139_296, Words: 3_146_680, WordsFirst: 786_670, WordsMiddle: 786_670,
      WordsMost: 786_670, Copies: 9_168, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 669_728, Words: 19_823_668, WordsFirst: 4_955_917,
      WordsMiddle: 4_955_917, WordsMost: 4_955_917, Copies: 196_596, Nodes: 492, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 455_108, Words: 14_441_584, WordsFirst: 3_610_396,
      WordsMiddle: 3_610_396, WordsMost: 3_610_396, Copies: 145_712, Nodes: 288, Styles: 8,
      Layouts: 8, ElementsStyled: 192,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 498_012, Words: 15_412_852, WordsFirst: 3_853_213,
      WordsMiddle: 3_853_213, WordsMost: 3_853_213, Copies: 150_804, Nodes: 176, Styles: 8,
      Layouts: 8, ElementsStyled: 140,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 491_092, Words: 15_377_988, WordsFirst: 3_844_497,
      WordsMiddle: 3_844_497, WordsMost: 3_844_497, Copies: 189_460, Nodes: 4_068, Styles: 12,
      Layouts: 4, ElementsStyled: 2_777,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 71_502, Words: 2_904_921, WordsFirst: 2_904_921,
      WordsMiddle: 2_904_921, WordsMost: 2_904_921, Copies: 8_512, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_540, Words: 270_880, WordsFirst: 67_720, WordsMiddle: 67_720,
      WordsMost: 67_720, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_500, Words: 306_932, WordsFirst: 76_733, WordsMiddle: 76_733,
      WordsMost: 76_733, Copies: 152, Nodes: 280, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 19_106, Words: 496_666, WordsFirst: 151_753, WordsMiddle: 114_971,
      WordsMost: 114_971, Copies: 3_093, Nodes: 241, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "readMeaning of probes_page", counts: [
      Calls: 4, CallsInside: 12_000, Words: 314_640, WordsFirst: 78_660, WordsMiddle: 78_660,
      WordsMost: 78_660, Copies: 1_948, Nodes: 116, Styles: 16, Layouts: 8, ElementsStyled: 108,
    ]),
    CostPage(name: "readTag of probes_page", counts: [
      Calls: 4, CallsInside: 12_216, Words: 320_900, WordsFirst: 80_225, WordsMiddle: 80_225,
      WordsMost: 80_225, Copies: 1_976, Nodes: 116, Styles: 4, Layouts: 4, ElementsStyled: 92,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 224_112, Words: 5_179_748, WordsFirst: 1_294_937,
      WordsMiddle: 1_294_937, WordsMost: 1_294_937, Copies: 29_872, Nodes: 636, Styles: 8,
      Layouts: 8, ElementsStyled: 460,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 15_004, Words: 398_516, WordsFirst: 99_629, WordsMiddle: 99_629,
      WordsMost: 99_629, Copies: 2_672, Nodes: 164, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 19_120, Words: 757_844, WordsFirst: 189_461, WordsMiddle: 189_461,
      WordsMost: 189_461, Copies: 4_336, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 461_733, Words: 14_625_742, WordsFirst: 3_686_839,
      WordsMiddle: 3_646_301, WordsMost: 3_646_301, Copies: 146_287, Nodes: 405, Styles: 8,
      Layouts: 8, ElementsStyled: 309,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_257_702, Words: 75_414_360, WordsFirst: 18_882_519,
      WordsMiddle: 18_843_947, WordsMost: 18_843_947, Copies: 494_853, Nodes: 241, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 104_264, Words: 2_530_556, WordsFirst: 632_639, WordsMiddle: 632_639,
      WordsMost: 632_639, Copies: 26_280, Nodes: 24, Styles: 4, Layouts: 4, ElementsStyled: 36,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 1_525, Words: 38_376, WordsFirst: 29_013, WordsMiddle: 3_121,
      WordsMost: 3_121, Copies: 178, Nodes: 5, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 63_548, Words: 1_579_452, WordsFirst: 394_863, WordsMiddle: 394_863,
      WordsMost: 394_863, Copies: 11_672, Nodes: 112, Styles: 4, Layouts: 4, ElementsStyled: 68,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 28,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 447_672, Words: 14_244_888, WordsFirst: 3_561_222,
      WordsMiddle: 3_561_222, WordsMost: 3_561_222, Copies: 143_836, Nodes: 248, Styles: 16,
      Layouts: 8, ElementsStyled: 188,
    ]),
  ],
)

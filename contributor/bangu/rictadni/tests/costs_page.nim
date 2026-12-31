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
      Calls: 4, CallsInside: 1_869_592, Words: 44_894_396, WordsFirst: 11_223_599,
      WordsMiddle: 11_223_599, WordsMost: 11_223_599, Copies: 37_692, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 122_952, Words: 2_798_956, WordsFirst: 699_739, WordsMiddle: 699_739,
      WordsMost: 699_739, Copies: 7_200, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 131_696, Words: 2_986_120, WordsFirst: 746_530, WordsMiddle: 746_530,
      WordsMost: 746_530, Copies: 8_880, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 669_724, Words: 19_823_640, WordsFirst: 4_955_910,
      WordsMiddle: 4_955_910, WordsMost: 4_955_910, Copies: 196_596, Nodes: 492, Styles: 0,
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
      Calls: 4, CallsInside: 483_764, Words: 15_204_540, WordsFirst: 3_801_135,
      WordsMiddle: 3_801_135, WordsMost: 3_801_135, Copies: 188_604, Nodes: 4_028, Styles: 12,
      Layouts: 4, ElementsStyled: 2_745,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 56_078, Words: 2_507_820, WordsFirst: 2_507_820,
      WordsMiddle: 2_507_820, WordsMost: 2_507_820, Copies: 5_615, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_540, Words: 270_880, WordsFirst: 67_720, WordsMiddle: 67_720,
      WordsMost: 67_720, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 23_672, Words: 607_012, WordsFirst: 151_753, WordsMiddle: 151_753,
      WordsMost: 151_753, Copies: 4_008, Nodes: 244, Styles: 0, Layouts: 0, ElementsStyled: 0,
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
      Calls: 4, CallsInside: 223_440, Words: 5_160_952, WordsFirst: 1_290_238,
      WordsMiddle: 1_290_238, WordsMost: 1_290_238, Copies: 29_660, Nodes: 636, Styles: 8,
      Layouts: 8, ElementsStyled: 460,
    ]),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 18_096, Words: 729_748, WordsFirst: 182_437, WordsMiddle: 182_437,
      WordsMost: 182_437, Copies: 4_088, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 466_182, Words: 14_731_378, WordsFirst: 3_682_141,
      WordsMiddle: 3_683_079, WordsMost: 3_683_079, Copies: 147_140, Nodes: 408, Styles: 8,
      Layouts: 8, ElementsStyled: 309,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_262_268, Words: 75_524_670, WordsFirst: 18_882_510,
      WordsMiddle: 18_880_720, WordsMost: 18_880_720, Copies: 495_768, Nodes: 244, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 4_900, Words: 116_052, WordsFirst: 29_013, WordsMiddle: 29_013,
      WordsMost: 29_013, Copies: 568, Nodes: 8, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 28,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 447_480, Words: 14_241_132, WordsFirst: 3_560_283,
      WordsMiddle: 3_560_283, WordsMost: 3_560_283, Copies: 143_820, Nodes: 248, Styles: 16,
      Layouts: 8, ElementsStyled: 188,
    ]),
  ],
)

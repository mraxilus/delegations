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
      Calls: 4, CallsInside: 1_883_388, Words: 45_180_492, WordsFirst: 11_295_123,
      WordsMiddle: 11_295_123, WordsMost: 11_295_123, Copies: 37_976, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 136_688, Words: 3_083_524, WordsFirst: 770_881, WordsMiddle: 770_881,
      WordsMost: 770_881, Copies: 7_484, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 139_348, Words: 3_149_224, WordsFirst: 787_306, WordsMiddle: 787_306,
      WordsMost: 787_306, Copies: 9_164, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 669_728, Words: 19_823_712, WordsFirst: 4_955_928,
      WordsMiddle: 4_955_928, WordsMost: 4_955_928, Copies: 196_596, Nodes: 492, Styles: 0,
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
      Calls: 4, CallsInside: 488_720, Words: 15_302_964, WordsFirst: 3_825_741,
      WordsMiddle: 3_825_741, WordsMost: 3_825_741, Copies: 187_840, Nodes: 4_068, Styles: 12,
      Layouts: 4, ElementsStyled: 2_777,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 71_649, Words: 2_911_465, WordsFirst: 2_911_465,
      WordsMiddle: 2_911_465, WordsMost: 2_911_465, Copies: 8_442, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_540, Words: 270_924, WordsFirst: 67_731, WordsMiddle: 67_731,
      WordsMost: 67_731, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_500, Words: 306_932, WordsFirst: 76_733, WordsMiddle: 76_733,
      WordsMost: 76_733, Copies: 152, Nodes: 280, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 17_584, Words: 459_913, WordsFirst: 114_982, WordsMiddle: 114_977,
      WordsMost: 114_977, Copies: 2_788, Nodes: 240, Styles: 0, Layouts: 0, ElementsStyled: 0,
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
      Calls: 4, CallsInside: 224_112, Words: 5_179_792, WordsFirst: 1_294_948,
      WordsMiddle: 1_294_948, WordsMost: 1_294_948, Copies: 29_872, Nodes: 636, Styles: 8,
      Layouts: 8, ElementsStyled: 460,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 15_400, Words: 406_716, WordsFirst: 101_679, WordsMiddle: 101_679,
      WordsMost: 101_679, Copies: 2_680, Nodes: 164, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 2_724, Words: 71_000, WordsFirst: 17_750, WordsMiddle: 17_750,
      WordsMost: 17_750, Copies: 360, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 460_026, Words: 14_584_339, WordsFirst: 3_645_385,
      WordsMiddle: 3_646_318, WordsMost: 3_646_318, Copies: 145_932, Nodes: 404, Styles: 8,
      Layouts: 8, ElementsStyled: 309,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_256_180, Words: 75_377_607, WordsFirst: 18_845_748,
      WordsMiddle: 18_843_953, WordsMost: 18_843_953, Copies: 494_548, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 107_520, Words: 2_639_332, WordsFirst: 659_833, WordsMiddle: 659_833,
      WordsMost: 659_833, Copies: 27_684, Nodes: 24, Styles: 4, Layouts: 4, ElementsStyled: 36,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 400, Words: 12_513, WordsFirst: 3_132, WordsMiddle: 3_127,
      WordsMost: 3_127, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 64_252, Words: 1_604_168, WordsFirst: 401_042, WordsMiddle: 401_042,
      WordsMost: 401_042, Copies: 11_472, Nodes: 112, Styles: 4, Layouts: 4, ElementsStyled: 68,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 28,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 447_672, Words: 14_244_932, WordsFirst: 3_561_233,
      WordsMiddle: 3_561_233, WordsMost: 3_561_233, Copies: 143_836, Nodes: 248, Styles: 16,
      Layouts: 8, ElementsStyled: 188,
    ]),
  ],
)

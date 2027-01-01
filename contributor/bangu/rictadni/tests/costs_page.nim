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
      Calls: 4, CallsInside: 1_871_492, Words: 44_877_860, WordsFirst: 11_219_465,
      WordsMiddle: 11_219_465, WordsMost: 11_219_465, Copies: 35_228, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 124_024, Words: 2_762_372, WordsFirst: 690_593, WordsMiddle: 690_593,
      WordsMost: 690_593, Copies: 4_532, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 133_260, Words: 2_962_856, WordsFirst: 740_714, WordsMiddle: 740_714,
      WordsMost: 740_714, Copies: 6_416, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 674_776, Words: 19_967_752, WordsFirst: 4_991_938,
      WordsMiddle: 4_991_938, WordsMost: 4_991_938, Copies: 198_840, Nodes: 492, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 461_068, Words: 14_610_028, WordsFirst: 3_652_507,
      WordsMiddle: 3_652_507, WordsMost: 3_652_507, Copies: 148_316, Nodes: 288, Styles: 8,
      Layouts: 8, ElementsStyled: 192,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 499_284, Words: 15_447_008, WordsFirst: 3_861_752,
      WordsMiddle: 3_861_752, WordsMost: 3_861_752, Copies: 151_160, Nodes: 176, Styles: 8,
      Layouts: 8, ElementsStyled: 140,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 474_180, Words: 14_984_428, WordsFirst: 3_746_107,
      WordsMiddle: 3_746_107, WordsMost: 3_746_107, Copies: 186_976, Nodes: 4_028, Styles: 12,
      Layouts: 4, ElementsStyled: 2_745,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 56_084, Words: 2_508_444, WordsFirst: 2_508_444,
      WordsMiddle: 2_508_444, WordsMost: 2_508_444, Copies: 5_619, Nodes: 0, Styles: 0, Layouts: 0,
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
    CostPage(name: "redoTag of probes_page", counts: [
      Calls: 4, CallsInside: 282_768, Words: 9_463_452, WordsFirst: 2_365_863,
      WordsMiddle: 2_365_863, WordsMost: 2_365_863, Copies: 62_284, Nodes: 248, Styles: 16,
      Layouts: 8, ElementsStyled: 188,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 223_440, Words: 5_161_080, WordsFirst: 1_290_270,
      WordsMiddle: 1_290_270, WordsMost: 1_290_270, Copies: 29_660, Nodes: 636, Styles: 8,
      Layouts: 8, ElementsStyled: 460,
    ]),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 1_816, Words: 47_488, WordsFirst: 11_872, WordsMiddle: 11_872,
      WordsMost: 11_872, Copies: 136, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 465_314, Words: 14_734_046, WordsFirst: 3_682_808,
      WordsMiddle: 3_683_746, WordsMost: 3_683_746, Copies: 148_324, Nodes: 404, Styles: 8,
      Layouts: 8, ElementsStyled: 309,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_291, Words: 75_580_573, WordsFirst: 18_871_243,
      WordsMiddle: 18_903_110, WordsMost: 18_903_110, Copies: 497_647, Nodes: 240, Styles: 4,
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
    CostPage(name: "undoTag of probes_page", counts: [
      Calls: 4, CallsInside: 284_456, Words: 9_514_140, WordsFirst: 2_378_535,
      WordsMiddle: 2_378_535, WordsMost: 2_378_535, Copies: 62_628, Nodes: 288, Styles: 16,
      Layouts: 8, ElementsStyled: 212,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 453_496, Words: 14_411_192, WordsFirst: 3_602_798,
      WordsMiddle: 3_602_798, WordsMost: 3_602_798, Copies: 146_452, Nodes: 248, Styles: 16,
      Layouts: 8, ElementsStyled: 188,
    ]),
  ],
)

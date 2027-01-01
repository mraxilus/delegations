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
      Calls: 4, CallsInside: 217_868, Words: 7_775_592, WordsFirst: 1_943_898,
      WordsMiddle: 1_943_898, WordsMost: 1_943_898, Copies: 22_008, Nodes: 536, Styles: 0,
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
      Calls: 4, CallsInside: 674_856, Words: 19_969_552, WordsFirst: 4_992_388,
      WordsMiddle: 4_992_388, WordsMost: 4_992_388, Copies: 198_860, Nodes: 492, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 461_148, Words: 14_611_900, WordsFirst: 3_652_975,
      WordsMiddle: 3_652_975, WordsMost: 3_652_975, Copies: 148_336, Nodes: 288, Styles: 8,
      Layouts: 8, ElementsStyled: 192,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 499_364, Words: 15_448_880, WordsFirst: 3_862_220,
      WordsMiddle: 3_862_220, WordsMost: 3_862_220, Copies: 151_180, Nodes: 176, Styles: 8,
      Layouts: 8, ElementsStyled: 140,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 474_180, Words: 14_984_428, WordsFirst: 3_746_107,
      WordsMiddle: 3_746_107, WordsMost: 3_746_107, Copies: 186_976, Nodes: 4_028, Styles: 12,
      Layouts: 4, ElementsStyled: 2_745,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 56_099, Words: 2_509_197, WordsFirst: 2_509_197,
      WordsMiddle: 2_509_197, WordsMost: 2_509_197, Copies: 5_625, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_548, Words: 271_344, WordsFirst: 67_836, WordsMiddle: 67_836,
      WordsMost: 67_836, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 17_592, Words: 460_196, WordsFirst: 115_049, WordsMiddle: 115_049,
      WordsMost: 115_049, Copies: 2_788, Nodes: 240, Styles: 0, Layouts: 0, ElementsStyled: 0,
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
      Calls: 4, CallsInside: 296_912, Words: 9_799_644, WordsFirst: 2_449_911,
      WordsMiddle: 2_449_911, WordsMost: 2_449_911, Copies: 64_828, Nodes: 268, Styles: 20,
      Layouts: 12, ElementsStyled: 204,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 223_676, Words: 5_169_024, WordsFirst: 1_292_256,
      WordsMiddle: 1_292_256, WordsMost: 1_292_256, Copies: 29_688, Nodes: 636, Styles: 8,
      Layouts: 8, ElementsStyled: 460,
    ]),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 2_020, Words: 51_668, WordsFirst: 12_917, WordsMiddle: 12_917,
      WordsMost: 12_917, Copies: 140, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 465_518, Words: 14_738_466, WordsFirst: 3_683_913,
      WordsMiddle: 3_684_851, WordsMost: 3_684_851, Copies: 148_348, Nodes: 404, Styles: 8,
      Layouts: 8, ElementsStyled: 309,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_347, Words: 75_582_081, WordsFirst: 18_871_620,
      WordsMiddle: 18_903_487, WordsMost: 18_903_487, Copies: 497_667, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 408, Words: 12_796, WordsFirst: 3_199, WordsMiddle: 3_199,
      WordsMost: 3_199, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 28,
    ]),
    CostPage(name: "undoTag of probes_page", counts: [
      Calls: 4, CallsInside: 299_372, Words: 9_869_468, WordsFirst: 2_467_367,
      WordsMiddle: 2_467_367, WordsMost: 2_467_367, Copies: 65_372, Nodes: 308, Styles: 20,
      Layouts: 12, ElementsStyled: 228,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 453_924, Words: 14_423_944, WordsFirst: 3_605_986,
      WordsMiddle: 3_605_986, WordsMost: 3_605_986, Copies: 146_528, Nodes: 248, Styles: 20,
      Layouts: 12, ElementsStyled: 196,
    ]),
  ],
)

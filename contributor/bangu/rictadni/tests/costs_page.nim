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
      Calls: 4, CallsInside: 356, Words: 9_764, WordsFirst: 2_441, WordsMiddle: 2_441,
      WordsMost: 2_441, Copies: 112, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "closeMenu of probes_page", counts: [
      Calls: 4, CallsInside: 80, Words: 6_996, WordsFirst: 1_749, WordsMiddle: 1_749,
      WordsMost: 1_749, Copies: 0, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "findEnglish of probes_page", counts: [
      Calls: 4, CallsInside: 1_871_480, Words: 44_877_576, WordsFirst: 11_219_394,
      WordsMiddle: 11_219_394, WordsMost: 11_219_394, Copies: 35_224, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 124_012, Words: 2_762_088, WordsFirst: 690_522, WordsMiddle: 690_522,
      WordsMost: 690_522, Copies: 4_528, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 133_248, Words: 2_962_572, WordsFirst: 740_643, WordsMiddle: 740_643,
      WordsMost: 740_643, Copies: 6_412, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 674_968, Words: 19_972_620, WordsFirst: 4_993_155,
      WordsMiddle: 4_993_155, WordsMost: 4_993_155, Copies: 198_908, Nodes: 584, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "keepRead of probes_page", counts: [
      Calls: 4, CallsInside: 461_260, Words: 14_614_968, WordsFirst: 3_653_742,
      WordsMiddle: 3_653_742, WordsMost: 3_653_742, Copies: 148_384, Nodes: 288, Styles: 12,
      Layouts: 8, ElementsStyled: 188,
    ]),
    CostPage(name: "keepSuggested of probes_page", counts: [
      Calls: 4, CallsInside: 499_496, Words: 15_451_844, WordsFirst: 3_862_961,
      WordsMiddle: 3_862_961, WordsMost: 3_862_961, Copies: 151_228, Nodes: 256, Styles: 12,
      Layouts: 8, ElementsStyled: 236,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 474_168, Words: 14_984_144, WordsFirst: 3_746_036,
      WordsMiddle: 3_746_036, WordsMost: 3_746_036, Copies: 186_972, Nodes: 4_028, Styles: 12,
      Layouts: 4, ElementsStyled: 2_745,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 56_268, Words: 2_514_722, WordsFirst: 2_514_722,
      WordsMiddle: 2_514_722, WordsMost: 2_514_722, Copies: 5_689, Nodes: 0, Styles: 0, Layouts: 0,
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
      Calls: 4, CallsInside: 12_120, Words: 317_352, WordsFirst: 79_338, WordsMiddle: 79_338,
      WordsMost: 79_338, Copies: 1_996, Nodes: 112, Styles: 20, Layouts: 8, ElementsStyled: 68,
    ]),
    CostPage(name: "readTag of probes_page", counts: [
      Calls: 4, CallsInside: 12_544, Words: 329_020, WordsFirst: 82_255, WordsMiddle: 82_255,
      WordsMost: 82_255, Copies: 2_088, Nodes: 112, Styles: 16, Layouts: 8, ElementsStyled: 88,
    ]),
    CostPage(name: "redoTag of probes_page", counts: [
      Calls: 4, CallsInside: 296_912, Words: 9_799_644, WordsFirst: 2_449_911,
      WordsMiddle: 2_449_911, WordsMost: 2_449_911, Copies: 64_828, Nodes: 268, Styles: 24,
      Layouts: 12, ElementsStyled: 208,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 223_792, Words: 5_171_644, WordsFirst: 1_292_911,
      WordsMiddle: 1_292_911, WordsMost: 1_292_911, Copies: 29_736, Nodes: 632, Styles: 12,
      Layouts: 8, ElementsStyled: 204,
    ]),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 2_020, Words: 51_668, WordsFirst: 12_917, WordsMiddle: 12_917,
      WordsMost: 12_917, Copies: 140, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 465_842, Words: 14_746_494, WordsFirst: 3_685_920,
      WordsMiddle: 3_686_858, WordsMost: 3_686_858, Copies: 148_460, Nodes: 400, Styles: 20,
      Layouts: 16, ElementsStyled: 305,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_616, Words: 75_589_209, WordsFirst: 18_872_397,
      WordsMiddle: 18_905_604, WordsMost: 18_905_604, Copies: 497_763, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 408, Words: 12_796, WordsFirst: 3_199, WordsMiddle: 3_199,
      WordsMost: 3_199, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 32,
    ]),
    CostPage(name: "undoTag of probes_page", counts: [
      Calls: 4, CallsInside: 299_372, Words: 9_869_468, WordsFirst: 2_467_367,
      WordsMiddle: 2_467_367, WordsMost: 2_467_367, Copies: 65_372, Nodes: 308, Styles: 24,
      Layouts: 12, ElementsStyled: 232,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 454_244, Words: 14_432_420, WordsFirst: 3_608_105,
      WordsMiddle: 3_608_105, WordsMost: 3_608_105, Copies: 146_640, Nodes: 248, Styles: 24,
      Layouts: 12, ElementsStyled: 200,
    ]),
  ],
)

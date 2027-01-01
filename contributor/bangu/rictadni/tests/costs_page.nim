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
      Calls: 4, CallsInside: 1_888_700, Words: 45_229_176, WordsFirst: 11_307_294,
      WordsMiddle: 11_307_294, WordsMost: 11_307_294, Copies: 35_524, Nodes: 44, Styles: 4,
      Layouts: 4, ElementsStyled: 52,
    ]),
    CostPage(name: "findRead of probes_page", counts: [
      Calls: 4, CallsInside: 141_084, Words: 3_110_580, WordsFirst: 777_645, WordsMiddle: 777_645,
      WordsMost: 777_645, Copies: 4_828, Nodes: 56, Styles: 12, Layouts: 4, ElementsStyled: 372,
    ]),
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 140_996, Words: 3_125_364, WordsFirst: 781_341, WordsMiddle: 781_341,
      WordsMost: 781_341, Copies: 6_712, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "keepAll of probes_page", counts: [
      Calls: 4, CallsInside: 674_860, Words: 19_969_564, WordsFirst: 4_992_391,
      WordsMiddle: 4_992_391, WordsMost: 4_992_391, Copies: 198_860, Nodes: 492, Styles: 0,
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
      Calls: 4, CallsInside: 479_448, Words: 15_123_360, WordsFirst: 3_780_840,
      WordsMiddle: 3_780_840, WordsMost: 3_780_840, Copies: 188_284, Nodes: 4_068, Styles: 12,
      Layouts: 4, ElementsStyled: 2_777,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 78_244, Words: 3_078_774, WordsFirst: 3_078_774,
      WordsMiddle: 3_078_774, WordsMost: 3_078_774, Copies: 9_788, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_548, Words: 271_344, WordsFirst: 67_836, WordsMiddle: 67_836,
      WordsMost: 67_836, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 12_500, Words: 314_108, WordsFirst: 78_527, WordsMiddle: 78_527,
      WordsMost: 78_527, Copies: 152, Nodes: 304, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 17_592, Words: 460_181, WordsFirst: 115_049, WordsMiddle: 115_044,
      WordsMost: 115_044, Copies: 2_788, Nodes: 240, Styles: 0, Layouts: 0, ElementsStyled: 0,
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
      Calls: 4, CallsInside: 297_924, Words: 9_827_796, WordsFirst: 2_456_949,
      WordsMiddle: 2_456_949, WordsMost: 2_456_949, Copies: 65_184, Nodes: 268, Styles: 20,
      Layouts: 12, ElementsStyled: 204,
    ]),
    CostPage(name: "refuseTag of probes_page", counts: [
      Calls: 4, CallsInside: 224_512, Words: 5_193_204, WordsFirst: 1_298_301,
      WordsMiddle: 1_298_301, WordsMost: 1_298_301, Copies: 30_016, Nodes: 636, Styles: 8,
      Layouts: 8, ElementsStyled: 460,
    ]),
    CostPage(name: "runLine of probes_page", counts: [
      Calls: 4, CallsInside: 15_688, Words: 414_732, WordsFirst: 103_683, WordsMiddle: 103_683,
      WordsMost: 103_683, Copies: 2_800, Nodes: 164, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "stepMenu of probes_page", counts: [
      Calls: 4, CallsInside: 3_012, Words: 79_016, WordsFirst: 19_754, WordsMiddle: 19_754,
      WordsMost: 19_754, Copies: 480, Nodes: 0, Styles: 4, Layouts: 0, ElementsStyled: 8,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 466_354, Words: 14_762_627, WordsFirst: 3_689_957,
      WordsMiddle: 3_690_890, WordsMost: 3_690_890, Copies: 148_676, Nodes: 404, Styles: 8,
      Layouts: 8, ElementsStyled: 309,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_263_347, Words: 75_582_102, WordsFirst: 18_871_629,
      WordsMiddle: 18_903_491, WordsMost: 18_903_491, Copies: 497_667, Nodes: 240, Styles: 4,
      Layouts: 4, ElementsStyled: 160,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 107_536, Words: 2_639_700, WordsFirst: 659_925, WordsMiddle: 659_925,
      WordsMost: 659_925, Copies: 27_684, Nodes: 24, Styles: 4, Layouts: 4, ElementsStyled: 36,
    ]),
    CostPage(name: "typeName of probes_page", counts: [
      Calls: 4, CallsInside: 408, Words: 12_781, WordsFirst: 3_199, WordsMiddle: 3_194,
      WordsMost: 3_194, Copies: 48, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 20,
    ]),
    CostPage(name: "typeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 90_600, Words: 2_281_520, WordsFirst: 570_380, WordsMiddle: 570_380,
      WordsMost: 570_380, Copies: 16_816, Nodes: 136, Styles: 4, Layouts: 4, ElementsStyled: 80,
    ]),
    CostPage(name: "typeText of probes_page", counts: [
      Calls: 4, CallsInside: 104, Words: 6_964, WordsFirst: 1_741, WordsMiddle: 1_741,
      WordsMost: 1_741, Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 28,
    ]),
    CostPage(name: "undoTag of probes_page", counts: [
      Calls: 4, CallsInside: 300_276, Words: 9_894_664, WordsFirst: 2_473_666,
      WordsMiddle: 2_473_666, WordsMost: 2_473_666, Copies: 65_688, Nodes: 308, Styles: 20,
      Layouts: 12, ElementsStyled: 228,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 454_116, Words: 14_427_700, WordsFirst: 3_606_925,
      WordsMiddle: 3_606_925, WordsMost: 3_606_925, Copies: 146_544, Nodes: 248, Styles: 20,
      Layouts: 12, ElementsStyled: 196,
    ]),
  ],
)

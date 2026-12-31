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
    CostPage(name: "findTag of probes_page", counts: [
      Calls: 4, CallsInside: 121_088, Words: 2_723_076, WordsFirst: 680_769, WordsMiddle: 680_769,
      WordsMost: 680_769, Copies: 6_452, Nodes: 56, Styles: 4, Layouts: 4, ElementsStyled: 56,
    ]),
    CostPage(name: "openMenu of probes_page", counts: [
      Calls: 4, CallsInside: 473_288, Words: 14_944_644, WordsFirst: 3_736_161,
      WordsMiddle: 3_736_161, WordsMost: 3_736_161, Copies: 186_176, Nodes: 4_072, Styles: 12,
      Layouts: 4, ElementsStyled: 3_010,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 56_078, Words: 2_507_820, WordsFirst: 2_507_820,
      WordsMiddle: 2_507_820, WordsMost: 2_507_820, Copies: 5_615, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSample of probes_page", counts: [
      Calls: 4, CallsInside: 11_532, Words: 270_916, WordsFirst: 67_729, WordsMiddle: 67_729,
      WordsMost: 67_729, Copies: 712, Nodes: 68, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "openThing of probes_page", counts: [
      Calls: 4, CallsInside: 25_436, Words: 645_108, WordsFirst: 133_689, WordsMiddle: 170_473,
      WordsMost: 170_473, Copies: 3_733, Nodes: 255, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Styles, Layouts, ElementsStyled}),
    CostPage(name: "readTag of probes_page", counts: [
      Calls: 4, CallsInside: 12_216, Words: 320_900, WordsFirst: 80_225, WordsMiddle: 80_225,
      WordsMost: 80_225, Copies: 1_976, Nodes: 116, Styles: 4, Layouts: 4, ElementsStyled: 92,
    ]),
    CostPage(name: "tagThing of probes_page", counts: [
      Calls: 4, CallsInside: 464_082, Words: 14_676_648, WordsFirst: 3_640_665,
      WordsMiddle: 3_678_661, WordsMost: 3_678_661, Copies: 146_656, Nodes: 407, Styles: 8,
      Layouts: 8, ElementsStyled: 294,
    ]),
    CostPage(name: "takeIndex of probes_page", counts: [
      Calls: 4, CallsInside: 3_285_403, Words: 75_997_102, WordsFirst: 18_978_679,
      WordsMiddle: 19_006_141, WordsMost: 19_006_141, Copies: 498_146, Nodes: 3, Styles: 3,
      Layouts: 3, ElementsStyled: 9,
    ]),
    CostPage(name: "typeLetter of probes_page", counts: [
      Calls: 4, CallsInside: 80, Words: 3_212, WordsFirst: 803, WordsMiddle: 803, WordsMost: 803,
      Copies: 12, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 8,
    ]),
    CostPage(name: "untagThing of probes_page", counts: [
      Calls: 4, CallsInside: 447_480, Words: 14_241_132, WordsFirst: 3_560_283,
      WordsMiddle: 3_560_283, WordsMost: 3_560_283, Copies: 143_820, Nodes: 248, Styles: 16,
      Layouts: 8, ElementsStyled: 188,
    ]),
  ],
)

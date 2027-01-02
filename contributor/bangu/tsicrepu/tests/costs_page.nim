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
    CostPage(name: "clearText of probes_page", counts: [
      Calls: 1, CallsInside: 84, Words: 3_244, WordsFirst: 3_244, WordsMiddle: 3_244,
      WordsMost: 3_244, Copies: 18, Nodes: 1, Styles: 1, Layouts: 1, ElementsStyled: 4,
    ]),
    CostPage(name: "closeCard of probes_page", counts: [
      Calls: 4, CallsInside: 716, Words: 18_304, WordsFirst: 4_576, WordsMiddle: 4_576,
      WordsMost: 4_576, Copies: 224, Nodes: 0, Styles: 12, Layouts: 12, ElementsStyled: 56,
    ]),
    CostPage(name: "closeTimes of probes_page", counts: [
      Calls: 4, CallsInside: 800, Words: 20_684, WordsFirst: 5_171, WordsMiddle: 5_171,
      WordsMost: 5_171, Copies: 248, Nodes: 0, Styles: 20, Layouts: 12, ElementsStyled: 60,
    ]),
    CostPage(name: "copyNif of probes_page", counts: [
      Calls: 1, CallsInside: 167_454, Words: 5_733_432, WordsFirst: 5_733_432,
      WordsMiddle: 5_733_432, WordsMost: 5_733_432, Copies: 26_795, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ]),
    CostPage(name: "drawPiece of probes_page", counts: [
      Calls: 4, CallsInside: 1_376, Words: 64_182, WordsFirst: 16_780, WordsMiddle: 15_311,
      WordsMost: 16_780, Copies: 332, Nodes: 50, Styles: 4, Layouts: 4, ElementsStyled: 24,
    ]),
    CostPage(name: "drawText of probes_page", counts: [
      Calls: 1, CallsInside: 93_573, Words: 4_854_470, WordsFirst: 4_854_470,
      WordsMiddle: 4_854_470, WordsMost: 4_854_470, Copies: 27_982, Nodes: 3_866, Styles: 2,
      Layouts: 2, ElementsStyled: 1_843,
    ]),
    CostPage(name: "openCard of probes_page", counts: [
      Calls: 4, CallsInside: 1_436, Words: 59_805, WordsFirst: 14_952, WordsMiddle: 14_951,
      WordsMost: 14_951, Copies: 372, Nodes: 52, Styles: 20, Layouts: 8, ElementsStyled: 55,
    ]),
    CostPage(name: "openNext of probes_page", counts: [
      Calls: 4, CallsInside: 2_040, Words: 91_208, WordsFirst: 22_802, WordsMiddle: 22_802,
      WordsMost: 22_802, Copies: 332, Nodes: 120, Styles: 16, Layouts: 4, ElementsStyled: 16,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 89, Words: 62_256, WordsFirst: 62_256, WordsMiddle: 62_256,
      WordsMost: 62_256, Copies: 0, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openTimes of probes_page", counts: [
      Calls: 4, CallsInside: 1_602_888, Words: 31_680_330, WordsFirst: 8_229_609,
      WordsMiddle: 7_816_907, WordsMost: 7_816_907, Copies: 420, Nodes: 0, Styles: 20, Layouts: 8,
      ElementsStyled: 52,
    ]),
  ],
)

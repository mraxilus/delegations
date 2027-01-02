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
      Calls: 4, CallsInside: 980, Words: 24_704, WordsFirst: 6_176, WordsMiddle: 6_176,
      WordsMost: 6_176, Copies: 296, Nodes: 0, Styles: 12, Layouts: 12, ElementsStyled: 52,
    ]),
    CostPage(name: "closeTimes of probes_page", counts: [
      Calls: 4, CallsInside: 1_068, Words: 27_144, WordsFirst: 6_786, WordsMiddle: 6_786,
      WordsMost: 6_786, Copies: 320, Nodes: 0, Styles: 20, Layouts: 12, ElementsStyled: 56,
    ]),
    CostPage(name: "copyNif of probes_page", counts: [
      Calls: 1, CallsInside: 167_454, Words: 5_733_432, WordsFirst: 5_733_432,
      WordsMiddle: 5_733_432, WordsMost: 5_733_432, Copies: 26_795, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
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
      Calls: 4, CallsInside: 1_699, Words: 66_279, WordsFirst: 16_656, WordsMiddle: 16_541,
      WordsMost: 16_541, Copies: 444, Nodes: 52, Styles: 20, Layouts: 8, ElementsStyled: 107,
    ]),
    CostPage(name: "openNext of probes_page", counts: [
      Calls: 4, CallsInside: 2_088, Words: 92_572, WordsFirst: 23_143, WordsMiddle: 23_143,
      WordsMost: 23_143, Copies: 356, Nodes: 120, Styles: 16, Layouts: 4, ElementsStyled: 80,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 89, Words: 62_320, WordsFirst: 62_320, WordsMiddle: 62_320,
      WordsMost: 62_320, Copies: 0, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openTimes of probes_page", counts: [
      Calls: 4, CallsInside: 3_156, Words: 486_770, WordsFirst: 431_219, WordsMiddle: 18_517,
      WordsMost: 18_517, Copies: 492, Nodes: 0, Styles: 20, Layouts: 8, ElementsStyled: 84,
    ]),
  ],
)

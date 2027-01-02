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
      Calls: 1, CallsInside: 637, Words: 19_171, WordsFirst: 19_171, WordsMiddle: 19_171,
      WordsMost: 19_171, Copies: 206, Nodes: 2, Styles: 1, Layouts: 1, ElementsStyled: 4,
    ]),
    CostPage(name: "closeCard of probes_page", counts: [
      Calls: 4, CallsInside: 3_229, Words: 86_270, WordsFirst: 21_614, WordsMiddle: 21_552,
      WordsMost: 21_552, Copies: 1_064, Nodes: 0, Styles: 12, Layouts: 12, ElementsStyled: 56,
    ]),
    CostPage(name: "closeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 3_248, Words: 87_440, WordsFirst: 21_860, WordsMiddle: 21_860,
      WordsMost: 21_860, Copies: 1_068, Nodes: 0, Styles: 20, Layouts: 12, ElementsStyled: 52,
    ]),
    CostPage(name: "closeTimes of probes_page", counts: [
      Calls: 4, CallsInside: 24_920, Words: 608_996, WordsFirst: 152_249, WordsMiddle: 152_249,
      WordsMost: 152_249, Copies: 6_156, Nodes: 0, Styles: 20, Layouts: 12, ElementsStyled: 60,
    ]),
    CostPage(name: "copyNif of probes_page", counts: [
      Calls: 1, CallsInside: 168_002, Words: 5_748_492, WordsFirst: 5_748_492,
      WordsMiddle: 5_748_492, WordsMost: 5_748_492, Copies: 26_982, Nodes: 0, Styles: 0, Layouts: 0,
      ElementsStyled: 0,
    ]),
    CostPage(name: "drawPiece of probes_page", counts: [
      Calls: 4, CallsInside: 1_372, Words: 64_142, WordsFirst: 16_770, WordsMiddle: 15_301,
      WordsMost: 16_770, Copies: 332, Nodes: 50, Styles: 4, Layouts: 4, ElementsStyled: 24,
    ]),
    CostPage(name: "drawText of probes_page", counts: [
      Calls: 1, CallsInside: 93_572, Words: 4_854_460, WordsFirst: 4_854_460,
      WordsMiddle: 4_854_460, WordsMost: 4_854_460, Copies: 27_982, Nodes: 3_866, Styles: 2,
      Layouts: 2, ElementsStyled: 1_843,
    ]),
    CostPage(name: "openCard of probes_page", counts: [
      Calls: 4, CallsInside: 1_699, Words: 66_279, WordsFirst: 16_656, WordsMiddle: 16_541,
      WordsMost: 16_541, Copies: 444, Nodes: 52, Styles: 20, Layouts: 8, ElementsStyled: 111,
    ]),
    CostPage(name: "openNext of probes_page", counts: [
      Calls: 4, CallsInside: 2_088, Words: 92_572, WordsFirst: 23_143, WordsMiddle: 23_143,
      WordsMost: 23_143, Copies: 356, Nodes: 120, Styles: 16, Layouts: 4, ElementsStyled: 80,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 8_703, Words: 309_336, WordsFirst: 309_336, WordsMiddle: 309_336,
      WordsMost: 309_336, Copies: 2_387, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 14_006, Words: 450_430, WordsFirst: 114_622, WordsMiddle: 111_936,
      WordsMost: 111_936, Copies: 2_576, Nodes: 384, Styles: 32, Layouts: 12, ElementsStyled: 498,
    ]),
    CostPage(name: "openTimes of probes_page", counts: [
      Calls: 4, CallsInside: 27_030, Words: 1_068_926, WordsFirst: 576_848, WordsMiddle: 163_966,
      WordsMost: 164_146, Copies: 6_322, Nodes: 0, Styles: 20, Layouts: 8, ElementsStyled: 88,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 110_358, Words: 2_747_924, WordsFirst: 687_071, WordsMiddle: 686_891,
      WordsMost: 687_071, Copies: 31_266, Nodes: 4, Styles: 24, Layouts: 8, ElementsStyled: 92,
    ]),
  ],
)

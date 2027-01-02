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
      Calls: 1, CallsInside: 685, Words: 20_423, WordsFirst: 20_423, WordsMiddle: 20_423,
      WordsMost: 20_423, Copies: 222, Nodes: 2, Styles: 1, Layouts: 1, ElementsStyled: 6,
    ]),
    CostPage(name: "closeCard of probes_page", counts: [
      Calls: 4, CallsInside: 3_353, Words: 89_450, WordsFirst: 22_409, WordsMiddle: 22_347,
      WordsMost: 22_347, Copies: 1_100, Nodes: 0, Styles: 16, Layouts: 12, ElementsStyled: 60,
    ]),
    CostPage(name: "closeSettings of probes_page", counts: [
      Calls: 4, CallsInside: 3_372, Words: 90_620, WordsFirst: 22_655, WordsMiddle: 22_655,
      WordsMost: 22_655, Copies: 1_104, Nodes: 0, Styles: 24, Layouts: 12, ElementsStyled: 56,
    ]),
    CostPage(name: "closeTimes of probes_page", counts: [
      Calls: 4, CallsInside: 25_096, Words: 613_480, WordsFirst: 153_370, WordsMiddle: 153_370,
      WordsMost: 153_370, Copies: 6_196, Nodes: 0, Styles: 24, Layouts: 12, ElementsStyled: 64,
    ]),
    CostPage(name: "copyNif of probes_page", counts: [
      Calls: 1, CallsInside: 168_035, Words: 5_749_321, WordsFirst: 5_749_321,
      WordsMiddle: 5_749_321, WordsMost: 5_749_321, Copies: 26_991, Nodes: 0, Styles: 1, Layouts: 0,
      ElementsStyled: 1,
    ]),
    CostPage(name: "drawPiece of probes_page", counts: [
      Calls: 4, CallsInside: 1_492, Words: 67_314, WordsFirst: 17_563, WordsMiddle: 16_094,
      WordsMost: 17_563, Copies: 372, Nodes: 50, Styles: 8, Layouts: 4, ElementsStyled: 28,
    ]),
    CostPage(name: "drawText of probes_page", counts: [
      Calls: 1, CallsInside: 93_602, Words: 4_855_254, WordsFirst: 4_855_254,
      WordsMiddle: 4_855_254, WordsMost: 4_855_254, Copies: 27_992, Nodes: 3_866, Styles: 2,
      Layouts: 1, ElementsStyled: 1_844,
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
      Calls: 1, CallsInside: 8_949, Words: 318_792, WordsFirst: 318_792, WordsMiddle: 318_792,
      WordsMost: 318_792, Copies: 2_455, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "openSettings of probes_page", counts: [
      Calls: 4, CallsInside: 16_214, Words: 516_741, WordsFirst: 131_202, WordsMiddle: 128_513,
      WordsMost: 128_513, Copies: 2_744, Nodes: 662, Styles: 36, Layouts: 12, ElementsStyled: 920,
    ]),
    CostPage(name: "openTimes of probes_page", counts: [
      Calls: 4, CallsInside: 27_206, Words: 1_073_410, WordsFirst: 577_969, WordsMiddle: 165_087,
      WordsMost: 165_267, Copies: 6_362, Nodes: 0, Styles: 24, Layouts: 8, ElementsStyled: 92,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 4, CallsInside: 110_794, Words: 2_757_408, WordsFirst: 689_442, WordsMiddle: 689_262,
      WordsMost: 689_442, Copies: 31_314, Nodes: 4, Styles: 24, Layouts: 8, ElementsStyled: 96,
    ]),
  ],
)

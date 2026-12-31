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
    CostPage(name: "chooseLanguage of probes_page", counts: [
      Calls: 11, CallsInside: 653_564, Words: 23_791_245, WordsFirst: 2_208_015,
      WordsMiddle: 2_149_777, WordsMost: 2_166_869, Copies: 125_389, Nodes: 1_111, Styles: 11,
      Layouts: 11, ElementsStyled: 3_223,
    ]),
    CostPage(name: "drawAttractor of probes_page", counts: [
      Calls: 11, CallsInside: 3_388_259, Words: 222_651_958, WordsFirst: 19_713_237,
      WordsMiddle: 19_713_143, WordsMost: 25_493_118, Copies: 10_206, Nodes: 3, Styles: 1,
      Layouts: 1, ElementsStyled: 11,
    ]),
    CostPage(name: "drawJulia of probes_page", counts: [
      Calls: 11, CallsInside: 7_285_044, Words: 588_110_127, WordsFirst: 53_011_131,
      WordsMiddle: 52_943_599, WordsMost: 58_668_863, Copies: 10_251, Nodes: 2, Styles: 1,
      Layouts: 1, ElementsStyled: 26,
    ]),
    CostPage(name: "drawLace of probes_page", counts: [
      Calls: 45, CallsInside: 129_751, Words: 123_362_328, WordsFirst: 2_598_554,
      WordsMiddle: 2_593_356, WordsMost: 8_420_864, Copies: 16_568, Nodes: 28, Styles: 2,
      Layouts: 2, ElementsStyled: 45,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 11_167_752, Words: 609_127_416, WordsFirst: 609_127_416,
      WordsMiddle: 609_127_416, WordsMost: 609_127_416, Copies: 376_169, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "plantFault of probes_page", counts: [
      Calls: 11, CallsInside: 616_173, Words: 59_149_307, WordsFirst: 5_543_547,
      WordsMiddle: 5_360_258, WordsMost: 5_360_894, Copies: 120_984, Nodes: 44, Styles: 11,
      Layouts: 11, ElementsStyled: 77,
    ]),
    CostPage(name: "turnColours of probes_page", counts: [
      Calls: 11, CallsInside: 70_526, Words: 38_014_202, WordsFirst: 6_123_574,
      WordsMiddle: 2_603_733, WordsMost: 8_425_915, Copies: 10_584, Nodes: 1, Styles: 1,
      Layouts: 11, ElementsStyled: 5,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 11, CallsInside: 2_090_662, Words: 109_026_560, WordsFirst: 9_967_695,
      WordsMiddle: 9_905_025, WordsMost: 9_906_748, Copies: 383_428, Nodes: 77, Styles: 11,
      Layouts: 11, ElementsStyled: 99,
    ]),
  ],
)

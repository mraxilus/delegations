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
      Calls: 11, CallsInside: 782_724, Words: 28_061_078, WordsFirst: 2_605_798,
      WordsMiddle: 2_536_982, WordsMost: 2_554_074, Copies: 149_958, Nodes: 1_111, Styles: 11,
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
      Layouts: 2, ElementsStyled: 51,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 11_177_958, Words: 609_462_105, WordsFirst: 609_462_105,
      WordsMiddle: 609_462_105, WordsMost: 609_462_105, Copies: 378_102, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "plantFault of probes_page", counts: [
      Calls: 11, CallsInside: 746_225, Words: 63_450_000, WordsFirst: 5_989_100,
      WordsMiddle: 5_745_772, WordsMost: 5_746_408, Copies: 145_722, Nodes: 44, Styles: 11,
      Layouts: 11, ElementsStyled: 77,
    ]),
    CostPage(name: "turnColours of probes_page", counts: [
      Calls: 11, CallsInside: 70_526, Words: 38_014_202, WordsFirst: 6_123_574,
      WordsMiddle: 2_603_733, WordsMost: 8_425_915, Copies: 10_584, Nodes: 1, Styles: 1,
      Layouts: 11, ElementsStyled: 5,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 11, CallsInside: 2_228_416, Words: 113_598_428, WordsFirst: 10_392_073,
      WordsMiddle: 10_319_774, WordsMost: 10_321_497, Copies: 409_454, Nodes: 77, Styles: 11,
      Layouts: 11, ElementsStyled: 99,
    ]),
  ],
)

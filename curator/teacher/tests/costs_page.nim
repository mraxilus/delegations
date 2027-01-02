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
      Calls: 11, CallsInside: 771_108, Words: 27_734_873, WordsFirst: 2_576_143,
      WordsMiddle: 2_507_327, WordsMost: 2_524_419, Copies: 147_593, Nodes: 1_067, Styles: 11,
      Layouts: 11, ElementsStyled: 3_157,
    ]),
    CostPage(name: "drawAttractor of probes_page", counts: [
      Calls: 11, CallsInside: 3_388_252, Words: 219_251_764, WordsFirst: 19_713_237,
      WordsMiddle: 19_713_143, WordsMost: 22_092_924, Copies: 10_203, Nodes: 3, Styles: 1,
      Layouts: 1, ElementsStyled: 11,
    ]),
    CostPage(name: "drawJulia of probes_page", counts: [
      Calls: 11, CallsInside: 7_285_044, Words: 584_710_113, WordsFirst: 53_011_131,
      WordsMiddle: 52_943_599, WordsMost: 55_268_849, Copies: 10_251, Nodes: 2, Styles: 1,
      Layouts: 1, ElementsStyled: 26,
    ]),
    CostPage(name: "drawLace of probes_page", counts: [
      Calls: 45, CallsInside: 129_744, Words: 119_962_134, WordsFirst: 2_598_554,
      WordsMiddle: 2_593_356, WordsMost: 5_020_670, Copies: 16_565, Nodes: 28, Styles: 2,
      Layouts: 2, ElementsStyled: 51,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 11_177_133, Words: 606_039_440, WordsFirst: 606_039_440,
      WordsMiddle: 606_039_440, WordsMost: 606_039_440, Copies: 377_909, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "plantFault of probes_page", counts: [
      Calls: 11, CallsInside: 736_711, Words: 25_837_815, WordsFirst: 2_569_855,
      WordsMiddle: 2_326_478, WordsMost: 2_327_114, Copies: 143_643, Nodes: 44, Styles: 11,
      Layouts: 11, ElementsStyled: 77,
    ]),
    CostPage(name: "turnColours of probes_page", counts: [
      Calls: 11, CallsInside: 70_506, Words: 31_213_664, WordsFirst: 2_723_230,
      WordsMiddle: 2_603_733, WordsMost: 5_025_721, Copies: 10_578, Nodes: 1, Styles: 1,
      Layouts: 11, ElementsStyled: 5,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 11, CallsInside: 2_248_643, Words: 77_290_699, WordsFirst: 7_088_849,
      WordsMiddle: 7_009_442, WordsMost: 7_030_928, Copies: 412_141, Nodes: 77, Styles: 11,
      Layouts: 11, ElementsStyled: 99,
    ]),
  ],
)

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
      Calls: 11, CallsInside: 781_472, Words: 28_121_820, WordsFirst: 2_611_460,
      WordsMiddle: 2_542_336, WordsMost: 2_559_736, Copies: 148_528, Nodes: 1_089, Styles: 11,
      Layouts: 11, ElementsStyled: 3_223,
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
      Calls: 45, CallsInside: 129_790, Words: 119_969_562, WordsFirst: 2_598_554,
      WordsMiddle: 2_593_356, WordsMost: 5_020_670, Copies: 16_565, Nodes: 28, Styles: 2,
      Layouts: 2, ElementsStyled: 53,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 11_177_259, Words: 606_046_779, WordsFirst: 606_046_779,
      WordsMiddle: 606_046_779, WordsMost: 606_046_779, Copies: 377_924, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "plantFault of probes_page", counts: [
      Calls: 11, CallsInside: 790_237, Words: 27_889_263, WordsFirst: 2_820_538,
      WordsMiddle: 2_330_118, WordsMost: 2_683_627, Copies: 148_821, Nodes: 55, Styles: 11,
      Layouts: 11, ElementsStyled: 179,
    ]),
    CostPage(name: "turnColours of probes_page", counts: [
      Calls: 11, CallsInside: 70_506, Words: 31_213_664, WordsFirst: 2_723_230,
      WordsMiddle: 2_603_733, WordsMost: 5_025_721, Copies: 10_578, Nodes: 1, Styles: 1,
      Layouts: 11, ElementsStyled: 5,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 11, CallsInside: 2_352_186, Words: 81_205_409, WordsFirst: 7_444_734,
      WordsMiddle: 7_365_322, WordsMost: 7_386_813, Copies: 421_546, Nodes: 77, Styles: 11,
      Layouts: 11, ElementsStyled: 187,
    ]),
  ],
)

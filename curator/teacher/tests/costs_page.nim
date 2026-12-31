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
  tracer: "HeadlessChrome/153.0.8010.12 1280x800",
  costs: @[
    CostPage(name: "chooseLanguage of probes_page", counts: [
      Calls: 11, CallsInside: 731_581, Words: 26_516_215, WordsFirst: 2_455_615,
      WordsMiddle: 2_397_651, WordsMost: 2_414_469, Copies: 143_594, Nodes: 1_100, Styles: 11,
      Layouts: 11, ElementsStyled: 3_223,
    ]),
    CostPage(name: "drawAttractor of probes_page", counts: [
      Calls: 11, CallsInside: 4_017_553, Words: 242_442_877, WordsFirst: 19_713_237,
      WordsMiddle: 19_713_143, WordsMost: 45_284_037, Copies: 393_649, Nodes: 3, Styles: 1,
      Layouts: 1, ElementsStyled: 11,
    ]),
    CostPage(name: "drawJulia of probes_page", counts: [
      Calls: 11, CallsInside: 7_914_338, Words: 607_901_046, WordsFirst: 53_011_131,
      WordsMiddle: 52_943_599, WordsMost: 78_459_782, Copies: 393_694, Nodes: 2, Styles: 1,
      Layouts: 1, ElementsStyled: 26,
    ]),
    CostPage(name: "drawLace of probes_page", counts: [
      Calls: 45, CallsInside: 759_045, Words: 143_153_324, WordsFirst: 2_598_554,
      WordsMiddle: 2_593_356, WordsMost: 28_211_783, Copies: 400_011, Nodes: 28, Styles: 2,
      Layouts: 2, ElementsStyled: 45,
    ]),
    CostPage(name: "openPage of probes_page", counts: [
      Calls: 1, CallsInside: 11_912_735, Words: 650_306_855, WordsFirst: 650_306_855,
      WordsMiddle: 650_306_855, WordsMost: 650_306_855, Copies: 391_734, Nodes: 0, Styles: 0,
      Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "plantFault of probes_page", counts: [
      Calls: 11, CallsInside: 9_268_465, Words: 525_763_011, WordsFirst: 47_951_601,
      WordsMiddle: 47_780_823, WordsMost: 47_781_459, Copies: 293_495, Nodes: 44, Styles: 11,
      Layouts: 11, ElementsStyled: 77,
    ]),
    CostPage(name: "turnColours of probes_page", counts: [
      Calls: 11, CallsInside: 1_479_304, Words: 99_961_066, WordsFirst: 48_279_519,
      WordsMiddle: 2_603_733, WordsMost: 28_216_834, Copies: 408_062, Nodes: 1, Styles: 1,
      Layouts: 11, ElementsStyled: 5,
    ]),
    CostPage(name: "typeLine of probes_page", counts: [
      Calls: 11, CallsInside: 10_640_656, Words: 572_678_350, WordsFirst: 52_091_680,
      WordsMiddle: 52_057_410, WordsMost: 52_059_924, Copies: 541_324, Nodes: 77, Styles: 11,
      Layouts: 11, ElementsStyled: 99,
    ]),
  ],
)

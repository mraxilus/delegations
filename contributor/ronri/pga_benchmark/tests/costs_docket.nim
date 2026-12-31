## Hold what routines of `probes_docket.nim` cost machine.
##   `tools/guard.nim` of tallier wrote it, so edit nothing here.
##     Write it again where change is meant, or where compiler or tracer moved.

{.experimental: "strictFuncs".}

import tallier/guards_page


const COSTS* = BaselinePage(  ## Hold build, then each routine.
  nim: "2.4.4",
  compiler: "V8 16.1.169 --no-opt --no-maglev --no-sparkplug --random-seed=1 --expose-gc " &
    "--min-semi-space-size=512 --max-semi-space-size=512",
  flags: "-d:release",
  tracer: "Chrome/161.0.8219.4 1280x800",
  costs: @[
    CostPage(name: "chooseAlgebra of probes_docket", counts: [
      Calls: 4, CallsInside: 8, Words: 64, WordsFirst: 16, WordsMiddle: 16, WordsMost: 16,
      Copies: 0, Nodes: 636, Styles: 4, Layouts: 4, ElementsStyled: 7_808,
    ]),
    CostPage(name: "openPage of probes_docket", counts: [
      Calls: 1, CallsInside: 2_922, Words: 485_336, WordsFirst: 485_336, WordsMiddle: 485_336,
      WordsMost: 485_336, Copies: 3, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "orderRows of probes_docket", counts: [
      Calls: 4, CallsInside: 8, Words: 64, WordsFirst: 16, WordsMiddle: 16, WordsMost: 16,
      Copies: 0, Nodes: 4, Styles: 4, Layouts: 4, ElementsStyled: 484,
    ]),
    CostPage(name: "pressKeyHiding of probes_docket", counts: [
      Calls: 4, CallsInside: 2_192_312, Words: 42_857_948, WordsFirst: 10_714_487,
      WordsMiddle: 10_714_487, WordsMost: 10_714_487, Copies: 24, Nodes: 4, Styles: 4, Layouts: 4,
      ElementsStyled: 400,
    ]),
    CostPage(name: "pressKeyShowing of probes_docket", counts: [
      Calls: 4, CallsInside: 7_028, Words: 238_384, WordsFirst: 59_596, WordsMiddle: 59_596,
      WordsMost: 59_596, Copies: 12, Nodes: 432, Styles: 4, Layouts: 4, ElementsStyled: 4_712,
    ]),
    CostPage(name: "showTyped of probes_docket", counts: [
      Calls: 4, CallsInside: 8, Words: 64, WordsFirst: 16, WordsMiddle: 16, WordsMost: 16,
      Copies: 0, Nodes: 880, Styles: 4, Layouts: 4, ElementsStyled: 10_204,
    ]),
  ],
)

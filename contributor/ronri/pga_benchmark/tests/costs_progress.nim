## Hold what routines of `probes_progress.nim` cost machine.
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
    CostPage(name: "clearMap of probes_progress", counts: [
      Calls: 4, CallsInside: 26_652, Words: 1_073_344, WordsFirst: 268_336, WordsMiddle: 268_336,
      WordsMost: 268_336, Copies: 32, Nodes: 0, Styles: 4, Layouts: 4, ElementsStyled: 2_948,
    ]),
    CostPage(name: "openPage of probes_progress", counts: [
      Calls: 1, CallsInside: 17, Words: 9_936, WordsFirst: 9_936, WordsMiddle: 9_936,
      WordsMost: 9_936, Copies: 0, Nodes: 0, Styles: 0, Layouts: 0, ElementsStyled: 0,
    ], uncounted: {Nodes, Styles, Layouts, ElementsStyled}),
    CostPage(name: "tapMap of probes_progress", counts: [
      Calls: 4, CallsInside: 712_323, Words: 17_252_397, WordsFirst: 8_840_529,
      WordsMiddle: 2_803_956, WordsMost: 2_803_956, Copies: 25_206, Nodes: 2_204, Styles: 8,
      Layouts: 8, ElementsStyled: 5_664,
    ]),
    CostPage(name: "walkHop of probes_progress", counts: [
      Calls: 4, CallsInside: 32_568, Words: 882_032, WordsFirst: 220_508, WordsMiddle: 220_508,
      WordsMost: 220_508, Copies: 5_060, Nodes: 92, Styles: 4, Layouts: 4, ElementsStyled: 68,
    ]),
  ],
)

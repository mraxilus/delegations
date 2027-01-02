## Hold what routines of `probes_proposals.nim` cost machine.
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
    CostPage(name: "clearCard of probes_proposals", counts: [
      Calls: 40, CallsInside: 80, Words: 640, WordsFirst: 16, WordsMiddle: 16, WordsMost: 16,
      Copies: 0, Nodes: 40, Styles: 40, Layouts: 40, ElementsStyled: 8_128,
    ]),
    CostPage(name: "pickCard of probes_proposals", counts: [
      Calls: 40, CallsInside: 80, Words: 640, WordsFirst: 16, WordsMiddle: 16, WordsMost: 16,
      Copies: 0, Nodes: 2_910, Styles: 40, Layouts: 40, ElementsStyled: 41_271,
    ]),
  ],
)

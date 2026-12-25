## Report project pin no compiler serves, as finding of overseer.
##   Resolution itself, i.e. PATH, else cache, else fetch, is knoller's (`compilers.nim` there),
##       which overseer imports.
##   Finding is overseer's alone, since knoller returns no `Finding`.
##   Cost: one concern spans two projects, since overseer imports knoller and never reverse.
##     Resolution stands there, and its finding here.

{.experimental: "strictFuncs".}

import ./findings


func missing*(directory, pin, bin: string): seq[Finding] =
  ## Report pin no compiler serves, naming cache koch tried, so remedy is visible.
  @[finding(
    directory, 0,
    Check.CompilerMissing,
    "No compiler serves project pin, and fetching one failed; got `" & pin & "`.",
    help = "install it under `" & bin & "`, or make network reachable, then run again",
  )]

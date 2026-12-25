## Measure pga against Lengyel's hand-rolled reference, and keep list of gaps between them.
##   Library under measurement is pinned dependency restored into `dependencies/`. Every module here
##   that imports it takes its algebra from `-d:pga.dimensions` and `-d:pga.is_conformal`.
##   So one source serves every configuration and stubs pick which.
##
##   Bootstrap order, `[needs] -> targets`, one line for each set of needs:
##     [] -> [bound, inspector, markdown, surface, pages/search, reference/scalars]
##     [pga] -> [cells, kinds]
##     [pga, bound, kinds] -> catalogue
##     [pga, catalogue, kinds] -> dense
##     [reference/scalars] -> [reference/rigid3, reference/conformal3]
##     [pga, reference/scalars, reference/rigid3 or reference/conformal3 by algebra] -> widening
##     [pga, kinds, widening] -> pools
##     [catalogue, kinds, pools, surface, widening] -> pga_benchmark
##     [pga, catalogue, kinds, pools, widening] -> measurements
##     [inspector, reference/rigid3, reference/conformal3] -> model
##     [inspector, model] -> report
##     [report] -> [gaps, guard]
##     [guard] -> head
##     [guard, markdown] -> changes
##     [changes, guard, markdown] -> [notes, proposals]
##     [changes, guard, report] -> evaluations
##     [changes, markdown] -> pages/shell
##     [changes, markdown, pages/shell] -> pages/evaluation
##     [gaps, markdown, pages/shell, report] -> pages/docket
##     [changes, markdown, notes, pages/evaluation, pages/shell] -> pages/marginalia
##     [markdown, pages/evaluation, pages/shell, proposals] -> pages/proposal
##     [guard, markdown, pages/shell] -> pages/completion
##     [markdown, pages/shell] -> pages/home
##     [markdown, pages/evaluation, pages/proposal, pages/shell, proposals] -> pages/listing
##     [pages/search] -> pages/find
##     [pga, bound, catalogue, inspector, kinds, report] -> inspect
##     [pga, catalogue, kinds, measurements, pools, report] -> bench
##     [pga, catalogue, kinds, pools, report, tallier] -> batches
##
##   `pga_benchmark` is this umbrella. Program that `evaluations` generates needs `pga` and `cells`.
##   `pages/find` is entry point compiled to JavaScript for docket. `inspect`, `bench` and
##     `batches` are entry points of tool side.
##   Umbrella exports what suites and instruments share. `measurements`, `report` and `bench`
##     stay behind it, since they carry measurement arrays and JSON of tool side.
##   Cost: catalogue names every operation, and suite holds it to library's exported surface.
##     Suite holds every typed measurand to its reference too. So instruments walk list that
##     cannot drift, and measure against forms already proven equal.

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import pga

import ./pga_benchmark/[catalogue, kinds, pools, surface, widening]

export catalogue, kinds, pga, pools, surface, widening


const NAME_ALGEBRA* = (if IS_CONFORMAL: "cga" else: "rga") & $DIMENSIONS & "d"
  ## Name algebra this build measures, e.g. `rga4d`; keys every baseline and bench file.

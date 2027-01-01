## Tell what each stage of program costs, for project that imports this; library umbrella.
##   One import counts copies, fills, allocations and elements, and times each stage importer names.
##     It measures only while tally measures, and it is always built in (#1698D3).
##     It draws nothing and holds no word: readings are data, and importer shows them its own way.
##   |-----------------|--------------------------------------------------------------------|
##   | Module          | Holds                                                              |
##   |-----------------|--------------------------------------------------------------------|
##   | `measures.nim`  | what is measured, how far each count reaches, and figures          |
##   | `clocks.nim`    | clock and its smallest step                                        |
##   | `counters.nim`  | counts of target: `counters_page.nim`, `counters_program.nim` or   |
##   |                 | `counters_absent.nim`                                              |
##   |                 | Stack behind each: `stacks_page.nim`, `stacks_program.nim`         |
##   | `routines.nim`  | names of routines, and callers that ask for work                   |
##   | `readings.nim`  | reading, its rows, and ring of last readings                       |
##   | `tallies.nim`   | stages, units, and `Tally` that importer holds                     |
##   | `pages.nim`     | frames of page, share of browser, and plain objects                |
##   | `symbols.nim`   | routines that file of program names, for stacks and for inspection |
##   |-----------------|--------------------------------------------------------------------|
##   Five modules are imported by themselves, since program that ships needs none of them:
##   |-------------------|------------------------------------------------------------------|
##   | `probes.nim`      | marks that keep work apart, so it can be counted alone           |
##   | `inspections.nim` | what one routine costs machine, by `traces.nim`, `assemblies.nim`|
##   | `scripts.nim`     | how often each line of script of page ran, by count of engine    |
##   | `guards.nim`      | such costs held to baseline, by `walks_tallier.nim` and          |
##   |                   | `allocators.nim`                                                 |
##   | `guards_page.nim` | same for acts of page, by `browsers.nim` and `words.nim`         |
##   |-------------------|------------------------------------------------------------------|
##
##   Order of types, each built from those before it:
##     Measure -> Figures
##     [Measure, Coverage, Gap] -> Instrument
##     Figures -> Row
##     [Figures, Row, Task, Unit] -> Reading
##     Reading -> Ring
##     Routine -> Caller
##     [Instrument, Ring] -> Tally
##
##   Umbrella leaves out what modules share among themselves: cells of ring, reads of counts, and
##       what loop of frames tells tally.
##   No import reaches past standard library, so package installs anywhere its compiler does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./tallier/[measures, readings, routines, tallies]

export measures except Amounts, Coverages, initFigures
export Caller, Part, Reading, Routine, Row, Task, Unit, rest
export tallies except
  Source, UNITS_NAMED, beginNameless, browserTook, countStarts, hear, hearFrames, isFollowed,
  leaveFrameOut, taskTook

when defined(js):
  import ./tallier/pages
  export pages except Followed, Script, listen, nameScript, requestFrame, runLoop

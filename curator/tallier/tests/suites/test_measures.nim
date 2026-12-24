## Test figures: what could not be taken reads as absent, and never as 0.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, unittest]

import ../../src/tallier/measures


suite "Internal: Measures":
  test "figure is absent exactly where its coverage is":
    var values: Amounts
    for measure in Measure: values[measure] = float(ord(measure) + 1)
    for absent in Measure:
      var coverage: Coverages
      for measure in Measure:
        coverage[measure] = if ord(measure) mod 2 == 0: Coverage.Least else: Coverage.Whole
      coverage[absent] = Coverage.Absent
      let figures = initFigures(values, coverage)
      for measure in Measure:
        if measure == absent: check figures[measure].isNone
        else: check figures[measure] == some(values[measure])


  test "zero that was looked for reads as zero, and figure that nobody took does not":
    var coverage: Coverages
    coverage[Measure.Copies] = Coverage.Least
    let figures = initFigures(default(Amounts), coverage)
    check figures[Measure.Copies] == some(0.0)
    check figures[Measure.Elements].isNone
    check default(Figures)[Measure.Copies].isNone

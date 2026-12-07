## Compare computed floats as tests of this project do (Article IV.5, STYLE.md §4).
##
##   Library has no use for it, so it lives with tests (Article IX.11).  Bound with
##     physical margin, such as 0.05 m or ten degrees, is law of its own and stays bound.
##   Tolerance is library's, since `=~` of angle in `measure.nim` takes same one.

{.experimental: "strictFuncs".}

from ../src/dance_ontology/measure import TOLERANCE_ABS

export TOLERANCE_ABS


func `=~`*(a, b: float): bool =
  ## Compare approximate equality between scalars.
  ##   Near zero, tolerance falls to its absolute floor.
  abs(a - b) <= TOLERANCE_ABS * max(1.0, max(abs(a), abs(b)))

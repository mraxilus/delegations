## Draw small list as page does, so that each line of its script runs known times.
##   Signs past ASCII stand before most routines, since engine counts them otherwise than bytes.
##   `test_scripts.nim` counts it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof


type Shape = object  ## Define what is drawn; its list makes each copy deep.
  place: float
  tags: seq[int]


var
  TITLE = "list"
  SHAPES, DRAWN: seq[Shape]
  TOTAL = 0.0


proc keepSigns() = {.emit: "globalThis.SIGNS = '∧ and 𝐦';".}
  ## Hold signs past ASCII in script, and stand before each routine that `main` calls later.


proc `∧`(shape: Shape, by: float): Shape =
  ## Move shape, and never past end.
  result = shape
  result.place += by
  if result.place > 1_000_000.0: result.place = 0.0


proc drawAll() =
  ## Copy each shape, move it, and keep it.
  for index in 0..<SHAPES.len:
    let shape = SHAPES[index]
    DRAWN[index] = shape ∧ 1.0


proc drawLater() =
  ## Add up places once page has nothing else to do.
  for shape in DRAWN: TOTAL += shape.place


proc neverDrawn() =
  ## Stand in program with nobody to call it, but for case that never comes.
  TITLE.add "!"


proc runLater(work: proc()) {.importjs: "setTimeout(#, 0)".}
  ## Give engine work to run once this turn is over.


proc main() =
  ## Draw list once, then add it up in later turn.
  keepSigns()
  for index in 0..<100: SHAPES.add Shape(place: float(index), tags: @[index])
  DRAWN = SHAPES
  drawAll()
  if TITLE.len == 0: neverDrawn()
  TITLE.addInt SHAPES.len  # Runtime works too.
  runLater(drawLater)
  when defined(is_failing): quit(3)


when isMainModule: main()

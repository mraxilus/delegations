## Draw small list as page does, so that each line of its script runs known times.
##   Signs past ASCII stand before most routines, since engine counts them otherwise than bytes.
##   `-d:is_failing` ends it with code, `-d:is_aborting` before engine told anything, and
##       `-d:drawn.pipe=<path>` tells that pipe that it runs, and then runs on for long.
##   `test_scripts.nim` counts it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

when defined(is_failing):
  import std/cmdline


const
  PIPE {.define: "drawn.pipe".} = ""
  CODE_BROUGHT = "function addUp(count) {\r\n  const twice = (number) => {\r\n" &
    "    return 2 * number;\r\n  };\r\n  let sum = 0;\r\n" &
    "  for (let at = 0; at < count; at += 1) sum += twice(at);\r\n" &
    "  if (sum < 0) {\r\n    sum = 0;\r\n  } else if (sum < 1) {\r\n    sum = 1;\r\n  }\r\n" &
    "  for (const at of [1, 2, 3]) { if ('∧' > '') sum += (at > 2 ? 0 : 1 - 1); }\r\n" &
    "  return sum;\r\n}\r\n"
    ## Hold code of page that other hand wrote, whose lines end in two signs.


type Shape = object  ## Define what is drawn; its list makes each copy deep.
  place: float
  tags: seq[int]


var
  TITLE = "list"
  SHAPES, DRAWN: seq[Shape]
  TOTAL = 0.0


proc keepSigns() = {.emit: "globalThis.SIGNS = '∧ and 𝐦';".}
  ## Hold signs past ASCII in script, and stand before each routine that `main` calls later.


{.emit: CODE_BROUGHT.}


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


proc choose(number: int) =
  ## Copy other shape for each of few numbers, and none for rest.
  case number
  of 0: DRAWN[0] = SHAPES[1]
  of 1: DRAWN[0] = SHAPES[2]
  else: discard


proc press() {.exportc: "onPress".} = TOTAL += 1.0
  ## Stand for handler that page calls by name of its own.


proc scale(by: int) = TOTAL += float(by)
  ## Stand beside routine of same name.
proc scale(by: float) = TOTAL += by
  ## Stand beside routine of same name.


proc addUp(count: int): int {.importjs: "addUp(#)".}
  ## Reach code that other hand wrote.
proc abort() {.importjs: "process.kill(process.pid, 'SIGKILL')@".}
  ## End engine at once.
proc tell(path, text: cstring) {.importjs: """
require('node:fs').writeSync(globalThis.PIPE ??= require('node:fs').openSync(#, 'w'), #)""".}
  ## Write text to pipe, which stays open until engine ends.
proc now(): float {.importjs: "performance.now()".}
  ## Read clock of engine.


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
  for number in 0..<10: choose(number)
  for _ in 0..<3: press()
  scale(2)
  for _ in 0..<2: scale(0.5)
  TOTAL += float(addUp(10))
  runLater(drawLater)
  when defined(is_aborting): abort()
  when PIPE.len > 0:
    tell(PIPE, "running\n")
    let ms_start = now()
    while now() - ms_start < 20_000.0: discard
    tell(PIPE, "late\n")
  when defined(is_failing):
    echo "arguments: ", paramCount()
    quit(3)


when isMainModule: main()

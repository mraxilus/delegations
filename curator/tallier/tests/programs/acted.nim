## Run page that guard counts: list of rows that moves in each frame, and button that adds to it.
##   `-d:acted.fault=<name>` plants one fault, each named by what it costs.
##     `Unsteady` adds work to one frame of ten alone, and both builds hold same code.
##   `tests/browser/suite_guards_page.nim` counts it, and puts its script into page.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/dom


type  #  Define faults, and rows of page.
  Fault* {.pure.} = enum  ## Define what page can do that no person asked for.
    None,
    Copied,  # row copied whole
    Called,  # sum taken by routine that holds nothing else
    Walked,  # one turn more over numbers of each row
    LaidOut,  # size read after each write
    Styled,  # colour read after each write, which needs no layout
    Rebuilt,  # text of each row made again, with same words
    Unsteady  # one frame of ten that walks rows ten times

  Row = object  ## Define one row, with numbers that copy of it holds.
    element: Element
    numbers: array[8, float]

const  #  Fix fault of this build, and rows that page opens with.
  FAULT_PLANTED {.define: "acted.fault".} = Fault.None
  COUNT_ROWS = 6

var  #  Hold state of page.
  ROWS: seq[Row]
  FRAMES = 0  ## Count frames drawn; page stands in globals, since browser calls handlers alone.
  WALKS_SLOW = if FAULT_PLANTED == Fault.Unsteady: 10 else: 1

proc widen(element: Element, width: float) {.importjs: "(#.style.width = # + 'px')".}
  ## Write width of element, with no text of Nim that would be copied.

proc readWidth(element: Element) {.importjs: "(#.offsetWidth)".}
  ## Read width of element, which needs layout.

proc readColour(element: Element) {.importjs: "(getComputedStyle(#).color)".}
  ## Read colour of element, which needs its style alone.

proc remake(element: Element) {.importjs: "((e) => e.replaceChildren(e.textContent))(#)".}
  ## Make text of element again, with same words.

func plus(a, b: float): float = a + b
  ## Add number to other one.


proc walkRows() =
  ## Write width of each row, by sum of its numbers.
  for index in 0..<ROWS.len:
    var sum = 0.0
    for at in 0..<8:
      when FAULT_PLANTED == Fault.Called: sum = plus(sum, ROWS[index].numbers[at])
      else: sum = sum + ROWS[index].numbers[at]  # Script calls routine for `+=` on floats.
    when FAULT_PLANTED == Fault.Walked:
      for at in 0..<8: sum = sum + 0 * ROWS[index].numbers[at]
    when FAULT_PLANTED == Fault.Copied:
      let row = ROWS[index]
      sum = sum + 0 * row.numbers[0]
    ROWS[index].element.widen(sum + float(FRAMES mod 7))
    when FAULT_PLANTED == Fault.LaidOut: ROWS[index].element.readWidth
    when FAULT_PLANTED == Fault.Styled: ROWS[index].element.readColour
    when FAULT_PLANTED == Fault.Rebuilt: ROWS[index].element.remake


proc drawFrame(time: float) =
  ## Draw one frame, and ask for next one.
  inc FRAMES
  for _ in 0..<(if FRAMES mod 10 == 5: WALKS_SLOW else: 1): walkRows()
  discard window.requestAnimationFrame(drawFrame)


proc addRow() =
  ## Add row to list, with text that names it.
  let element = document.createElement("p")
  element.textContent = cstring("row " & $ROWS.len)
  document.body.appendChild(element)
  ROWS.add Row(element: element, numbers: [1.0, 2, 3, 4, 5, 6, 7, 0])


proc main() =
  ## Open page with its rows, and draw until it closes.
  for _ in 0..<COUNT_ROWS: addRow()
  document.querySelector("button").addEventListener("click", proc(event: Event) = addRow())
  discard window.requestAnimationFrame(drawFrame)


when isMainModule: main()

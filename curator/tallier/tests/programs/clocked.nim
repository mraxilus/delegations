## Hold probes that need no page: clock that they move, and routines of each shape that mark takes.
##   Program raises where clock breaks its law, so guard then gives no counts.
##   `tests/browser/suite_guards_page.nim` counts it in blank document.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[dom, jsffi]

import ../../src/tallier/probes


type Many = object  ## Define value whose copy script of Nim counts.
  numbers: array[4, float]

const  #  Fix how much garbage calls leave.
  CALLS_LEAVING = 14
    ## Count calls that leave garbage: past tenth one, collection falls into some of them, where
    ##     none ran before (Chromium 159, 2026-12-27).
  NODES_LEFT = 4_000  ## Count nodes that each of them makes, element and text for each two.

var  #  Hold what probes write.
  SEEN: seq[string]  ## List what ran, in order.
  LIST: seq[int]
  JOINED: Many

proc now(): float {.importjs: "performance.now()".}
  ## Read clock of page.

proc nowDate(): float {.importjs: "Date.now()".}
  ## Read clock of dates.

proc nowMade(): float {.importjs: "new Date().getTime()".}
  ## Read clock of dates through date that is made.

proc yearMade(): int {.importjs: "new Date(2020, 1, 1).getFullYear()".}
  ## Read year of date that is given.

proc isDateWhole(): bool {.importjs:
    "(new Date() instanceof Date && typeof Date() === 'string' && " &
    "Date.UTC(1970, 0, 2) === 86400000 && new (class extends Date {})().getTime() === Date.now())".}
  ## Tell whether date is still one of page: made, called, read by its class, and extended.

proc waitIdle(work: proc ()) {.importjs: "requestIdleCallback(#)".}
  ## Ask for work once page has time.

proc askPerson(): bool {.importjs: "confirm('Go on?')".}
  ## Open dialog, which holds page until somebody answers.

proc drawNumber(): float {.importjs: "Math.random()".}
  ## Draw number; each browser starts with same one.


proc note(name: string): proc () =
  ## Give work that writes its name and time.
  result = proc () = SEEN.add name & " " & $int(now())

proc noteFrame(time: float) = SEEN.add "frame " & $int(time)
  ## Write time that frame gets.


proc checkClock() =
  ## Hold clock to its laws: it stands still, and moves by hand alone, in order of time.
  let (started, dated) = (now(), nowDate())
  discard setTimeout(note("late"), 30)
  discard setTimeout(note("early"), 10)
  discard setTimeout(note("same"), 10)
  let
    gone = setTimeout(note("gone"), 5)
    each = setInterval(note("each"), 12)
  clearTimeout(gone)
  discard setTimeout(proc () = discard setTimeout(note("inner"), 5), 20)
  discard window.requestAnimationFrame(noteFrame)
  let frame = window.requestAnimationFrame(proc (time: float) = SEEN.add "gone")
  window.cancelAnimationFrame(frame)
  doAssert SEEN.len == 0 and now() == started, "Clock must stand still."

  # Everything due runs once, each at its own time, then frame once at end.
  passTime(31)
  let base = int(started)
  var expected: seq[string]
  for (name, at) in [("early", 10), ("same", 10), ("each", 12), ("each", 24), ("inner", 25),
      ("late", 30), ("frame", 31)]:
    expected.add name & " " & $(base + at)
  doAssert SEEN == expected, "Work must run in order of its time; got `" & $SEEN & "`."
  clearInterval(each)
  passTime(100)
  doAssert SEEN.len == expected.len, "Work that is gone must not run; got `" & $SEEN & "`."
  doAssert now() == started + 131 and nowDate() == dated + 131 and nowMade() == nowDate()
  doAssert yearMade() == 2020 and isDateWhole()
  waitIdle(note("idle"))
  doAssert SEEN.len == expected.len, "Work that waits for idle page must wait for clock too."
  passTime(1)
  doAssert SEEN.len == expected.len + 1 and SEEN[^1] == "idle " & $(base + 131)
  doAssert not askPerson(), "Dialog must be turned down."


proc fill(list: var seq[int], bound = 3) {.apart.} =
  ## Fill list that caller holds, and leave early for small bound.
  for index in 0..<bound: list.add index
  if bound < 3: return
  list.add bound


proc fill(items: openArray[string]) {.apart.} =
  ## Fill list with length of each text, under name that routine above has too.
  for item in items: LIST.add item.len


proc shown*(given: int, `type` = 1): int {.apart.} = given + `type`
  ## Add numbers, in routine that module exports; second one has name that Nim keeps for itself.


func join(a, b: Many): Many {.apart.} =
  ## Give value, whose copy into caller belongs to nobody's count.
  for index in 0..<4: result.numbers[index] = a.numbers[index] + b.numbers[index]

func first[T](items: seq[T]): T {.apart.} = items[0]
  ## Give first item of any type.

proc countDown(number: int): int {.apart.} = (if number == 0: 0 else: 1 + countDown(number - 1))
  ## Count down through itself, so its outermost call alone counts.

proc makeNodes(count: int) {.importjs: "((most) => { let held = []; " &
    "for (let k = 0; k < most; k += 2) document.createElement('p').textContent = k; " &
    "for (let k = 0; k < 1e6; k += 1) { held.push({ k, list: [k] }); " &
    "if (held.length > 2e5) held = []; } })(#)".}
  ## Make so many nodes that nobody keeps, and garbage of 100 MB beside them.

proc keepLarge() {.importjs: "((globalThis.KEPT ??= []).push(new Array(2e6).fill(1.5)))".}
  ## Keep list of 16 MB for good, so that engine looks for garbage sooner.

proc dirtyPage() {.importjs: "(document.body.append(document.createElement('p'), 'text'))".}
  ## Change page, so that browser has layout to do.

proc leaveNodes() {.apart.} = makeNodes(NODES_LEFT)
  ## Make nodes, and leave them to collection.

proc passNothing() {.apart.} = passTime(0)
  ## Ask clock for nothing, so its own work would be all that counts.


proc walkDrawn() {.apart.} =
  ## Take as many steps as drawn number says, so other number would move count.
  for _ in 0..<int(1_000 * drawNumber()): inc LIST[1]


proc main() =
  ## Hold clock, then call each routine.
  checkClock()
  LIST.fill
  LIST.fill(2)
  fill(["a", "bc"])
  doAssert LIST == @[0, 1, 2, 3, 0, 1, 1, 2]
  JOINED = join(Many(numbers: [1.0, 2, 3, 4]), JOINED)
  doAssert JOINED.numbers[3] == 4.0 and first(@["one", "two"]) == "one"
  doAssert countDown(4) == 4 and shown(1) == 2
  dirtyPage()  # Outside any call, so no count holds its layout.
  passNothing()
  walkDrawn()
  for _ in 0..<CALLS_LEAVING:
    leaveNodes()
    keepLarge()
  probe countUp:
    for _ in 0..<5: inc LIST[0]
  doAssert LIST[0] == 5


when isMainModule: main()

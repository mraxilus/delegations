## Do once what person waits on tallier for, so `koch check-costs` can count it.
##   Person waits on it in each frame of importer that stages its work, measured or not.
##     Person waits for figures of panel too, and for trace that `inspect` and `guard` read.
##     Press that opens panel starts tally again, so that start is probe too.
##   `probes.nim.cfg` gives clock that probes move, so branch on time goes one way in each run.
##     Cost: read of real clock stays unseen here. It takes 0.02 us (`clocks.nim`).

{.experimental: "strictFuncs".}

import std/[options, strutils]
import ../src/tallier
import ../src/tallier/[assemblies, clocks, probes, symbols, traces]


type Stage {.pure.} = enum Update, Place, Draw  ## Define stages of one frame, as importer names.


const  #  Fix one frame, one panel, and one trace.
  TURNS_STAGE = 20  ## Count turns of frame through its three stages, as over parts of picture.
  FRAMES_PANEL = 120  ## Count frames that panel reads its figures from, as one second gives.
  CALLS_TRACED = 200  ## Count calls of routine that trace holds.
  LINES_CALL = 20  ## Count instructions of each call, one load beside each.
  SHIFT = 0x40000'u  ## Load program so far from its file.
  STACK = 0x1ffe000000'u  ## Locate address of return of each call.
  START = 0x1000'u  ## Locate `_start` in file, which holds 10 instructions of 4 bytes.
  WORK = 0x1040'u  ## Locate routine that it calls.
  CODE = "mulsd  %xmm1,%xmm0"  ## Spell each instruction of routine traced.


func textAssembly(): string =
  ## Write machine code of `_start`, then of routine that it calls, as `objdump` prints it.
  for (start, count) in {START: 10, WORK: LINES_CALL}:
    for index in 0..<count:
      result.add "    " & toHex(start + uint(4 * index), 4) & ":\t" & CODE & "\n"


func linesTrace(): seq[string] =
  ## Write trace of program that calls one routine again and again, as `lackey` prints it.

  func run(address: uint): string = "I  " & toHex(address + SHIFT, 8).toLowerAscii & ",4"
    ## Spell one instruction.

  let slot = toHex(STACK, 10).toLowerAscii & ",8"
  for index in 0..<10: result.add run(START + uint(4 * index))
  for _ in 1..CALLS_TRACED:
    result.add " S " & slot
    for index in 0..<LINES_CALL:
      result.add run(WORK + uint(4 * index))
      if index > 0: result.add " L 0421a2c0,8"
    result.add " L " & slot
    for index in 8..<10: result.add run(START + uint(4 * index))  # Loop back to call.


let
  TEXT_ASSEMBLY = textAssembly()  ## Hold machine code, so no probe counts its making.
  LINES_TRACE = linesTrace()  ## Hold trace, for same reason.
  SYMBOLS = @[
    Symbol(start: START, finish: START + 40, name: "_start"),
    Symbol(start: WORK, finish: WORK + uint(4 * LINES_CALL), name: "work"),
  ]  ## Name both routines, as file of program does.
var  #  Hold what probes write, so compiler drops none; mutable since they write it.
  TALLY: Tally[Stage]  ## Hold tally that measures.
  TALLY_STOPPED: Tally[Stage]  ## Hold tally that nobody reads.
  TALLY_AGAIN: Tally[Stage]  ## Hold tally that starts for second time.
  MS_SHOWN = 0.0  ## Hold sum of figures that panel shows.
  CODE_READ: seq[Instruction]
  SHARE_READ: Share


template drawFrame(tally: Tally[Stage]) =
  ## Draw one frame of three stages, each in several turns, whose work takes fixed time.
  tally.run:
    for _ in 1..TURNS_STAGE:
      for stage in Stage.low..Stage.high:
        tally.stage(stage): MS_SIMULATED += 0.01


proc drawMeasured() {.apart.} = TALLY.drawFrame
  ## Draw frame while somebody reads its figures.


proc drawStopped() {.apart.} = TALLY_STOPPED.drawFrame
  ## Draw same frame while nobody reads, as each importer ships it.


proc startAgain() {.apart.} = TALLY_AGAIN.start(is_counting = false)
  ## Start tally that somebody read before, as press that opens panel again does.
  ##   It makes no list. Read of what stage costs stays unseen, since clock stands still here.


proc readPanel() {.apart.} =
  ## Read figures that panel shows for each stage: most, mean and median over last second.
  for stage in Stage.low..Stage.high:
    for figure in [
      TALLY.most(Unit.Run, stage, Measure.Time, count = FRAMES_PANEL),
      TALLY.mean(Unit.Run, stage, Measure.Time, count = FRAMES_PANEL),
      TALLY.median(Unit.Run, stage, Measure.Time, count = FRAMES_PANEL),
    ]: MS_SHOWN += figure.get


proc readCode() {.apart.} = CODE_READ = TEXT_ASSEMBLY.readAssembly
  ## Read machine code of program, as `inspect` and `guard` do once.


proc readTrace() {.apart.} =
  ## Read trace line by line, as `inspect` and `guard` read each program that they run.
  var trace = initTrace(SYMBOLS, CODE_READ)
  for line in LINES_TRACE: trace.read(line)
  trace.finish
  SHARE_READ = trace.share(1)


proc main() =
  ## Run each probe once, and leave by failure where one measures or reads nothing.
  TALLY.keep(Unit.Run, rows = FRAMES_PANEL)
  TALLY.start
  for _ in 1..<FRAMES_PANEL: TALLY.drawFrame
  drawMeasured()
  let ms_measured = MS_SIMULATED
  drawStopped()
  let ms_stopped = MS_SIMULATED - ms_measured
  TALLY_AGAIN.start(is_counting = false)
  TALLY_AGAIN.stop
  startAgain()
  readPanel()
  readCode()
  readTrace()
  let drawn = TALLY.len(Unit.Run)
  TALLY.stop
  if drawn != FRAMES_PANEL: quit "Tally must hold each frame; got `" & $drawn & "`."
  if TALLY_STOPPED.len(Unit.Run) != 0: quit "Stopped tally must hold no frame."
  if ms_stopped <= 0: quit "Frame of stopped tally must do its work."
  if MS_SHOWN <= 0: quit "Panel must show some time."
  if SHARE_READ.calls != CALLS_TRACED:
    quit "Trace must give each call; got `" & $SHARE_READ.calls & "`."
  if SHARE_READ.whole.arithmetics[Arithmetic.Products] != CALLS_TRACED * LINES_CALL:
    quit "Trace must give each product of routine."


main()

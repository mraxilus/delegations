## Keep new program of Nano beside one that runs, and let board start from it next time.
##
##   |------------|---------------------------------------------------------------------|
##   | Code       | Meaning                                                             |
##   |------------|---------------------------------------------------------------------|
##   | isPlaced   | whether starter started this program from slot                      |
##   | running    | slot that holds program that runs now                               |
##   | keep       | write piece of new program into other slot                          |
##   | isReady    | whether all that was kept is as it was sent, and can start board    |
##   | startOther | let that program start from now on, and start board anew            |
##   | stay       | let program that runs start from now on, and say whether it does    |
##   |------------|---------------------------------------------------------------------|
##
##   Program that runs stays whole all along, and nothing is ever copied over it.
##     So power that goes at any moment, or button that somebody presses, costs update at most.
##     `slots` says which slot starts, and `starter` starts it.
##   Sketch that Arduino IDE loads by itself has no starter, and lies where record would.
##     So it takes no program, and writes no record (`isPlaced`).
##   Memory is written by library of board, which stops processor meanwhile: 85 ms for each page.
##   Small board is left out: its bootloader checks program by sum of its own, and nobody tried.
##   Nothing proves who sent program. So band takes one only for two minutes after hand gave it
##       power or pressed its button (`paces.isOpen`).
##     Cost: whoever stands by then, with tool of their own, can load what they like.
##     Rejected: signature. Somebody would have to keep its key for ever, and core of board checks
##       one on closed chip alone, which no emulator has.

{.experimental: "strictFuncs".}

import ../capture/[pieces, slots, updates]


{.push header: "<mbed.h>".}
type Flash {.importcpp: "mbed::FlashIAP".} = object

proc begin(flash: var Flash): cint {.importcpp: "#.init()".}
proc erase(flash: var Flash; start, count: uint32): cint {.importcpp: "#.erase(@)".}
proc write(flash: var Flash; bytes: ptr uint8; start, count: uint32): cint {.
  importcpp: "#.program(@)"
.}
proc startBoard() {.importcpp: "NVIC_SystemReset()", noreturn.}
{.pop.}


var
  MEMORY_BOARD: Flash  ## Reach memory that keeps program without power.
  IS_REACHED: bool  ## Say that it is ready, which it is told once.
  FIRST_WORDS {.importc: "__Vectors", codegenDecl: "extern $# $#".}: uint32
    ## Stand where linker laid this program.


proc isPlaced*(): bool = cast[uint32](addr FIRST_WORDS) in STARTS
  ## Say whether this program was linked for slot, so that starter stands before it.


proc running*(): Slot =
  ## Get slot that holds program that runs now.
  if cast[uint32](addr FIRST_WORDS) == STARTS[Slot.Second]: Slot.Second else: Slot.First


proc reach(): bool =
  ## Make memory ready to write, once.
  if not IS_REACHED: IS_REACHED = MEMORY_BOARD.begin == 0
  IS_REACHED


proc keep*(place: uint32; bytes: ptr uint8; count: uint32): bool =
  ## Write piece of new program at its place in other slot, and say whether memory took it.
  let start = STARTS[running().other]
  if not reach(): return false
  for page in pages(place, count):
    if MEMORY_BOARD.erase(start + page * BYTES_PAGE, BYTES_PAGE) != 0: return false
  MEMORY_BOARD.write(bytes, start + place, count) == 0


proc isReady*(length, checksum: uint32): bool =
  ## Say whether so many bytes that were kept have this checksum, and can start board.
  let
    start = STARTS[running().other]
    bytes = cast[ptr UncheckedArray[byte]](start)
    words = cast[ptr array[2, uint32]](start)
  isBootable(words[0], words[1], start, length) and
    bytes.toOpenArray(0, int(length) - 1).checksum == checksum


proc make(writes: seq[Write]) =
  ## Change record, one word after other, and stop where memory refuses one.
  if writes.len == 0 or not isPlaced() or not reach(): return
  for write in writes:
    var value = write.value
    let code =
      if write.is_erasing: MEMORY_BOARD.erase(write.place, BYTES_PAGE)
      else: MEMORY_BOARD.write(cast[ptr uint8](addr value), write.place, 4)
    if code != 0: return


proc startOther*() =
  ## Let program in other slot start from now on, and start board anew; this never returns.
  make cast[ptr Record](START_RECORD)[].choose(running().other)
  startBoard()


proc stay*(): bool =
  ## Let program that runs start from now on, since it proved itself; no harm to say so again.
  ##   Memory can refuse mark, so record is read again: only then may old program be written over.
  template record: untyped = cast[ptr Record](START_RECORD)[]
    ## Alias record, as memory holds it now.
  make record.prove(running())
  record.isKept(running())

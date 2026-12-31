## Keep new program of Nano beside one that runs, and then put it in place of that.
##
##   |------------|---------------------------------------------------------------------|
##   | Code       | Meaning                                                             |
##   |------------|---------------------------------------------------------------------|
##   | ROOM       | bytes that new program may take                                     |
##   | keep       | write piece of it into upper half of memory                         |
##   | isReady    | whether all that was kept is as it was sent, and can start board    |
##   | isRoomy    | whether running program leaves room for new one                     |
##   | putInPlace | copy it over running program, and start board anew                  |
##   |------------|---------------------------------------------------------------------|
##
##   Memory of board holds both while program takes less than half of it (`isRoomy`).
##   Running program stays whole until new one is checked, so link that breaks costs nothing.
##     Cost: copy itself takes some 12 seconds, expected. Board that loses its power in them, or
##       whose button somebody presses, has no program, and only cable brings one back.
##       Light stands white meanwhile.
##   Copy runs from working memory with all else stopped, since it writes over its own caller.
##   Small board is left out: its bootloader checks program by sum of its own, and nobody tried.
##   Nothing proves who sent program. So band takes one only for two minutes after hand gave it
##       power or pressed its button (`paces.isOpen`).
##     Cost: whoever stands by then, with tool of their own, can load what they like.
##     Rejected: signature. Somebody would have to keep its key for ever, and core of board checks
##       one on closed chip alone, which no emulator has.

{.experimental: "strictFuncs".}

import ../capture/[pieces, updates]


const
  START_PROGRAM = 0x1_0000'u32  ## Hold where bootloader looks for program.
  ROOM* = 0x7_8000'u32  ## Give new program so many bytes: half of what bootloader leaves.
  START_NEW = START_PROGRAM + ROOM
  END_MEMORY = 0x10_0000'u32  ## Hold where memory of board ends.

static: doAssert START_NEW + ROOM == END_MEMORY, "New program fills upper half; got `" &
  $(START_NEW + ROOM) & "` as its end."


{.push header: "<mbed.h>".}
type Flash {.importcpp: "mbed::FlashIAP".} = object

proc begin(flash: var Flash): cint {.importcpp: "#.init()".}
proc erase(flash: var Flash; start, count: uint32): cint {.importcpp: "#.erase(@)".}
proc write(flash: var Flash; bytes: ptr uint8; start, count: uint32): cint {.
  importcpp: "#.program(@)"
.}
{.pop.}

# Copy from working memory, word by word, and start board anew.
#   Compiler of C++ alone puts routine there (Article II.9).
{.emit: """/*INCLUDESECTION*/
#include <mbed.h>
__attribute__((section(".data.copyOver"), noinline))
// Call nothing from it, since it erases what it would call.
__attribute__((optimize("O1", "no-tree-loop-distribute-patterns")))
static void copyOver(volatile uint32_t* to, const volatile uint32_t* from, uint32_t words) {
  __disable_irq();
  MPU->CTRL = 0;  // System forbids to run what stands in working memory.
  __DSB();
  __ISB();
  for (uint32_t i = 0; i < words; i++) {
    if (((uint32_t)(to + i) & 0xFFF) == 0) {
      NRF_NVMC->CONFIG = 2;
      while (!NRF_NVMC->READY) {}
      NRF_NVMC->ERASEPAGE = (uint32_t)(to + i);
      while (!NRF_NVMC->READY) {}
      NRF_NVMC->CONFIG = 1;
      while (!NRF_NVMC->READY) {}
    }
    to[i] = from[i];
    while (!NRF_NVMC->READY) {}
  }
  NRF_NVMC->CONFIG = 0;
  __DSB();
  SCB->AIRCR = 0x05FA0004;  // Start board anew.
  for (;;) {}
}
static void (*volatile COPY_OVER)(volatile uint32_t*, const volatile uint32_t*, uint32_t) =
  copyOver;
""".}
proc copyOver(to, source: ptr uint32; words: uint32) {.importcpp: "COPY_OVER(@)", nodecl.}


var MEMORY_BOARD: Flash  ## Reach memory that keeps program without power.

#  Name what linker puts at end of code, and round values that follow it.
var
  END_CODE {.importc: "__etext", codegenDecl: "extern $# $#".}: uint32
  START_DATA {.importc: "__data_start__", codegenDecl: "extern $# $#".}: uint32
  END_DATA {.importc: "__data_end__", codegenDecl: "extern $# $#".}: uint32


proc keep*(place: uint32; bytes: ptr uint8; count: uint32): bool =
  ## Write piece of new program at its place, and say whether memory took it.
  if place == 0 and MEMORY_BOARD.begin != 0: return false
  for page in pages(place, count):
    if MEMORY_BOARD.erase(START_NEW + page * BYTES_PAGE, BYTES_PAGE) != 0: return false
  MEMORY_BOARD.write(bytes, START_NEW + place, count) == 0


proc isReady*(length, checksum: uint32): bool =
  ## Say whether so many bytes that were kept have this checksum, and can start board.
  let
    bytes = cast[ptr UncheckedArray[byte]](START_NEW)
    words = cast[ptr array[2, uint32]](START_NEW)
  isBootable(words[0], words[1], START_PROGRAM, length) and
    bytes.toOpenArray(0, int(length) - 1).checksum == checksum


proc isRoomy*(): bool =
  ## Say whether running program ends below place of new one, whose pages are erased.
  template place(value: uint32): uint32 = cast[uint32](addr value)
    ## Read where linker put this.
  END_CODE.place + END_DATA.place - START_DATA.place <= START_NEW


proc putInPlace*(length: uint32) =
  ## Copy new program over running one, and start board anew; this never returns.
  copyOver(cast[ptr uint32](START_PROGRAM), cast[ptr uint32](START_NEW), length div 4)

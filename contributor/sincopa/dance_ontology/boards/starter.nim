## Start one of two programs that Nano holds, by record of which one counts (`capture/slots`).
##
##   Bootloader of Arduino starts whatever stands at one address, and this stands there.
##     It takes one page of memory, and only cable ever writes it, so nothing can break it on way.
##   It leaves mark before it starts program that has not proved itself yet.
##     So third start that comes to nothing is last one, and old program comes back.
##   Board starts here with nothing set up: no memory is filled, and no routine of system stands.
##     So this keeps all that it knows on stack, and takes no memory that grows.
##   Where neither slot holds program, board goes back to bootloader, which waits for cable.

{.experimental: "strictFuncs".}

import std/volatile

import ../capture/[slots, updates]


{.emit: """/*TYPESECTION*/
#include <stdint.h>
extern "C" void runStarter(void);
extern "C" void fallOver(void);
// Lay what processor reads first: its stack, and where code begins. Each fault starts board anew.
//   Compiler of C++ alone puts table at start of file (Article II.9).
__attribute__((section(".vectors"), used)) static void (*const VECTORS[16])(void) = {
  (void (*)(void))0x20040000, runStarter, fallOver, fallOver, fallOver, fallOver, fallOver,
  fallOver, fallOver, fallOver, fallOver, fallOver, fallOver, fallOver, fallOver, fallOver
};
// Hand board to program as reset would: its own table, its own stack, and its first instruction.
__attribute__((noreturn)) static void jump(uint32_t place) {
  const uint32_t* const words = (const uint32_t*)place;
  *(volatile uint32_t*)0xE000ED08 = place;
  __asm volatile(
    "dsb\n isb\n movs r2, #0\n msr control, r2\n msr msp, %0\n isb\n bx %1\n"
    : : "r"(words[0]), "r"(words[1]) : "r2");
  __builtin_unreachable();
}
""".}
proc jump(place: uint32) {.importcpp: "jump(@)", nodecl, noreturn.}


const
  READY = 0x4001_E400'u32  ## Read here whether memory has done what it was asked.
  CONFIG = 0x4001_E504'u32  ## Say here whether memory may be written.
  RESET = 0xE000_ED0C'u32  ## Start board anew here.
  RESET_NOW = 0x05FA_0004'u32
  RETAINED = 0x4000_051C'u32  ## Hold byte that outlives start, and that bootloader reads.
  STAY = 0xB0'u32  ## Tell bootloader to wait for cable.


func word(place: uint32): ptr uint32 = cast[ptr uint32](place)
  ## Reach word of memory, or of chip.


proc await() =
  ## Wait until memory has done what it was asked.
  while volatileLoad(READY.word) == 0: discard


proc mark(place: uint32) =
  ## Write mark into record.
  volatileStore(CONFIG.word, 1)
  await()
  volatileStore(place.word, MARK)
  await()
  volatileStore(CONFIG.word, 0)
  await()


proc fallOver() {.exportc, noreturn.} =
  ## Start board anew.
  volatileStore(RESET.word, RESET_NOW)
  while true: discard


proc runStarter() {.exportc, noreturn.} =
  ## Pick program, and hand board to it.
  var is_bootable: array[Slot, bool]
  for slot in Slot:
    let start = STARTS[slot]
    is_bootable[slot] = isBootable(start.word[], word(start + 4)[], start, ROOM)
  if not is_bootable[Slot.First] and not is_bootable[Slot.Second]:
    volatileStore(RETAINED.word, STAY)
    fallOver()
  let (slot, place) = cast[ptr Record](START_RECORD)[].pick(is_bootable)
  if place > 0: mark place
  jump STARTS[slot]

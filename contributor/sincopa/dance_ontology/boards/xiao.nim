## Reach motion chip and lights of Seeed XIAO nRF52840 Sense Plus, and let it sleep.
##
##   Chip is `LSM6DS3TR-C`, and program talks to it by its registers (`registers`).
##     Rejected: driver that maker of board gives. It sets no pin as reading is ready, and reads
##       each count by transfer of its own, which takes twice as long.
##     Values are those of driver that maker of chip gives for its twin (`STM32duino LSM6DSL`).
##   Chip draws its power from pin of processor, so program raises that pin first.
##   Board charges cell from USB, at 100 mA where program asks and at 50 mA otherwise.
##     Cell of 350 mAh takes 100 mA well, and is full in some four hours.
##       Cost: cell of under 200 mAh would age fast, so no band takes one.
##   Band that sleeps draws what chip needs to feel two taps, some 0.15 mA by its data sheet.
##     Memory chip of board and its charger draw some more. Expected, and unmeasured on board.

{.experimental: "strictFuncs".}

import ./[gathering, pins, registers]


{.push header: "<Wire.h>".}
proc begin(wire: var Wire) {.importcpp: "#.begin()".}
proc call(wire: var Wire, address: uint8) {.importcpp: "#.beginTransmission(#)".}
proc write(wire: var Wire, value: uint8) {.importcpp: "#.write(#)".}
proc finish(wire: var Wire, is_last: bool): uint8 {.importcpp: "#.endTransmission(#)".}
proc ask(wire: var Wire; address: uint8; count: csize_t): csize_t {.importcpp: "#.requestFrom(@)".}
proc read(wire: var Wire): cint {.importcpp: "#.read()".}
{.pop.}

{.push header: "<Arduino.h>".}
proc delay(ms: uint32) {.importcpp: "delay(#)".}
var
  POWER_USB {.importcpp: "NRF_POWER->USBREGSTATUS".}: uint32
  POWER_OFF {.importcpp: "NRF_POWER->SYSTEMOFF".}: uint32
{.pop.}


let
  PIN_READY* {.importcpp: "P0_11", nodecl.}: Pin  ## Name pin that chip raises as reading is ready.
  LIGHT_RED* {.importcpp: "P0_26", nodecl.}: Pin  ## Name pin of red light, lit while pin is low.
  LIGHT_GREEN* {.importcpp: "P0_30", nodecl.}: Pin  ## Name pin of green light.
  LIGHT_BLUE* {.importcpp: "P0_6", nodecl.}: Pin  ## Name pin of blue light.
  PIN_POWER {.importcpp: "P1_8", nodecl.}: Pin  # Chip draws its power from it.
  PIN_CHARGE {.importcpp: "P0_13", nodecl.}: Pin  # Cell charges at 100 mA while it is low.



#[ Chip ]#

proc set(settings: openArray[Setting]): bool =
  ## Set registers in order, and say whether chip took each one.
  for setting in settings:
    WIRE_INSIDE.call ADDRESS
    WIRE_INSIDE.write setting.register
    WIRE_INSIDE.write setting.value
    if WIRE_INSIDE.finish(is_last = true) != 0: return false
  true


proc read(register: uint8; bytes: var openArray[uint8]): bool =
  ## Read so many bytes from register on, and say whether chip gave them all.
  WIRE_INSIDE.call ADDRESS
  WIRE_INSIDE.write register
  if WIRE_INSIDE.finish(is_last = false) != 0: return false
  if WIRE_INSIDE.ask(ADDRESS, csize_t(bytes.len)) != csize_t(bytes.len): return false
  for value in bytes.mitems: value = uint8(WIRE_INSIDE.read)
  true


proc beginChip*(): bool =
  ## Give chip its power and start it, and say whether it answered as it should.
  PIN_CHARGE.drive
  PIN_CHARGE.lower
  PIN_POWER.drive
  PIN_POWER.lift
  delay 20  # Chip takes 15 ms to wake.
  WIRE_INSIDE.begin
  WIRE_INSIDE.setClock CLOCK_WIRE
  if not set([FORGETS]): return false
  delay 1
  var identity: array[1, uint8]
  read(IDENTITY.register, identity) and identity[0] == IDENTITY.value and set(READS)


proc fetch*(reading: var Reading): bool =
  ## Fetch reading that is ready, and say whether chip gave it.
  ##   Hot path: runs 208 times each second, and allocates nothing.
  var bytes: array[BYTES_READING, uint8]
  if not read(FIRST_COUNT, bytes): return false
  reading = bytes.toReading
  true



#[ Sleep ]#

proc isPlugged*(): bool = (POWER_USB and 1) != 0
  ## Say whether board draws from USB, where sleep would save nothing and hide it from computer.


proc sleep*() =
  ## Turn board off until two taps, USB power or its button start it anew; this never comes back.
  ##   Chip that takes no setting feels no taps, and then last two alone wake board.
  ##   Thread that talks to chip calls this, since no other one may use its wire meanwhile.
  for _ in 1..3:
    if set(FEELS): break
  for light in [LIGHT_RED, LIGHT_GREEN, LIGHT_BLUE]: light.leave
  PIN_READY.wakeOn
  while true: POWER_OFF = 1

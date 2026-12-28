## Reach motion chip and lights of Seeed XIAO nRF52840 Sense Plus, and let it sleep.
##
##   Chip is `LSM6DS3TR-C`, and program talks to it by its registers.
##     Rejected: driver that maker of board gives. It sets no pin as reading is ready, and reads
##       each count by transfer of its own, which takes twice as long.
##     Values are those of driver that maker of chip gives for its twin (`STM32duino LSM6DSL`).
##   Chip draws its power from pin of processor, so program raises that pin first.
##   Board charges cell from USB, at 100 mA where program asks and at 50 mA otherwise.
##     Cell of 350 mAh takes 100 mA well, and is full in some four hours.
##       Cost: cell of under 200 mAh would age fast, so no band takes one.
##   Band that sleeps draws what chip needs to feel two taps, some 0.2 mA by its data sheet.
##     Expected, and unmeasured on board.

{.experimental: "strictFuncs".}

import ./[counts, gathering, pins]


{.push header: "<Wire.h>".}
type Wire {.importcpp: "TwoWire".} = object
var WIRE_INSIDE {.importcpp: "Wire1".}: Wire  # Chip hangs on second wire.
proc begin(wire: var Wire) {.importcpp: "#.begin()".}
proc setClock(wire: var Wire, hertz: uint32) {.importcpp: "#.setClock(#)".}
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


type Setting = tuple[register, value: uint8]  ## Define what one register of chip is set to.

const
  CLOCK_WIRE = 400_000  ## Run wire to chip so fast: reading then takes some 0.4 ms of 4.8.
  ADDRESS = 0x6A'u8  ## Reach chip by this on its wire.
  IDENTITY: Setting = (0x0F'u8, 0x6A'u8)  ## Tell chip by this answer.
  FIRST_COUNT = 0x22'u8  ## Read counts from this register on.
  READS: array[6, Setting] = [
    (0x12'u8, 0x44'u8),  # Change both bytes of count at once, and go on from register to register.
    (0x0B'u8, 0x80'u8),  # Raise pin for moment alone, so that reading that was missed stops none.
    (0x0D'u8, 0x02'u8),  # Raise first pin as gyroscope has reading.
    (0x10'u8, 0x54'u8),  # Read pull 208 times each second, up to 16 times weight.
    (0x11'u8, 0x5C'u8),  # Read turn 208 times each second, up to 2,000 degrees per second.
    (0x5E'u8, 0x00'u8),  # Raise first pin for nothing else.
  ]
    ## Set chip to read motion.
  FEELS: array[8, Setting] = [
    (0x0D'u8, 0x00'u8),  # Raise first pin for no reading.
    (0x11'u8, 0x00'u8),  # Let gyroscope rest, since it draws most.
    (0x10'u8, 0x60'u8),  # Read pull 416 times each second, up to twice weight, as taps need.
    (0x58'u8, 0x8E'u8),  # Feel taps along each axis.
    (0x59'u8, 0x08'u8),  # Take jolt of half weight as tap.
    (0x5A'u8, 0x8F'u8),  # Let second tap come within 0.6 s of first.
    (0x5B'u8, 0x80'u8),  # Tell two taps from one.
    (0x5E'u8, 0x08'u8),  # Raise first pin at two taps.
  ]
    ## Set chip to feel two taps, and nothing else.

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
  if not set([(0x12'u8, 0x01'u8)]): return false  # Forget what band that slept had set.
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
  ## Turn board off until somebody taps it twice, which starts it anew; so this never comes back.
  ##   Thread that talks to chip calls this, since no other one may use its wire meanwhile.
  discard set(FEELS)
  for light in [LIGHT_RED, LIGHT_GREEN, LIGHT_BLUE]: light.leave
  PIN_READY.wakeOn
  while true: POWER_OFF = 1

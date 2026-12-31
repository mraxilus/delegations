## Reach pins of either board by name that its processor gives them, and wire of its motion chip.
##
##   Name of processor means same pin whatever files of board say.
##     Files of small board number its lights one too high, so its blue light by number is pin that
##       feeds its motion chip. Read in core `Seeeduino:mbed` 2.9.3 on 2026-12-28.

{.experimental: "strictFuncs".}

from ./registers import Setting


{.push header: "<Arduino.h>".}
type Pin* {.importcpp: "PinName".} = object  ## Define pin by name of processor.

proc pinOut*(pin: Pin) {.importcpp: "pinMode(#, OUTPUT)".}
  ## Let program set pin.

proc shine*(pin: Pin, strength: cint) {.importcpp: "analogWrite(#, #)".}
  ## Set how much of time pin is high, up to 255, as light takes it.
{.pop.}

{.push header: "<nrf_gpio.h>".}
proc drive*(pin: Pin) {.importcpp: """nrf_gpio_cfg((uint32_t)#, NRF_GPIO_PIN_DIR_OUTPUT,
  NRF_GPIO_PIN_INPUT_DISCONNECT, NRF_GPIO_PIN_NOPULL, NRF_GPIO_PIN_H0H1, NRF_GPIO_PIN_NOSENSE)""".}
  ## Let program set pin with all current that it has, as pin that feeds chip needs.

proc lift*(pin: Pin) {.importcpp: "nrf_gpio_pin_set((uint32_t)#)".}
  ## Set pin high.

proc lower*(pin: Pin) {.importcpp: "nrf_gpio_pin_clear((uint32_t)#)".}
  ## Set pin low.

proc leave*(pin: Pin) {.importcpp: "nrf_gpio_cfg_default((uint32_t)#)".}
  ## Let go of pin, so that nothing flows through it.

proc wakeOn*(pin: Pin) {.importcpp: """nrf_gpio_cfg_sense_input((uint32_t)#,
  NRF_GPIO_PIN_PULLDOWN, NRF_GPIO_PIN_SENSE_HIGH)""".}
  ## Let pin wake processor that is off, once it is high.
{.pop.}

{.push header: "<Wire.h>".}
type Wire* {.importcpp: "TwoWire".} = object  ## Define wire that chips hang on.

var WIRE_INSIDE* {.importcpp: "Wire1".}: Wire  ## Reach second wire, where motion chip hangs.

proc begin*(wire: var Wire) {.importcpp: "#.begin()".}
  ## Take wire into use.

proc setClock*(wire: var Wire, hertz: uint32) {.importcpp: "#.setClock(#)".}
  ## Set how fast wire runs.

proc call(wire: var Wire, address: uint8) {.importcpp: "#.beginTransmission(#)".}
proc write(wire: var Wire, value: uint8) {.importcpp: "#.write(#)".}
proc finish(wire: var Wire, is_last: bool): uint8 {.importcpp: "#.endTransmission(#)".}
proc ask(wire: var Wire; address: uint8; count: csize_t): csize_t {.importcpp: "#.requestFrom(@)".}
proc read(wire: var Wire): cint {.importcpp: "#.read()".}
{.pop.}


const CLOCK_WIRE* = 400_000  ## Run wire to chip so fast: reading then takes some 0.4 ms of 5.


proc set*(address: uint8, settings: openArray[Setting]): bool =
  ## Set registers of chip in order, and say whether it took each one.
  for setting in settings:
    WIRE_INSIDE.call address
    WIRE_INSIDE.write setting.register
    WIRE_INSIDE.write setting.value
    if WIRE_INSIDE.finish(is_last = true) != 0: return false
  true


proc read*(address, register: uint8; bytes: var openArray[uint8]): bool =
  ## Read so many bytes of chip from register on, and say whether it gave them all.
  WIRE_INSIDE.call address
  WIRE_INSIDE.write register
  if WIRE_INSIDE.finish(is_last = false) != 0: return false
  if WIRE_INSIDE.ask(address, csize_t(bytes.len)) != csize_t(bytes.len): return false
  for value in bytes.mitems: value = uint8(WIRE_INSIDE.read)
  true

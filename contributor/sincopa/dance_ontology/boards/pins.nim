## Reach pins of either board by name that its processor gives them, on system that both run.
##
##   Name of processor means same pin whatever files of board say.
##     Files of small board number its lights one too high, so its blue light by number is pin that
##       feeds its motion chip. Read in core `Seeeduino:mbed` 2.9.3 on 2026-12-28.

{.experimental: "strictFuncs".}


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

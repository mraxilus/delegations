## Reach motion chip and lights of Arduino Nano 33 BLE Sense, of either version.
##
##   One program serves both, and asks as it starts which chip answers.
##     Print on board tells them apart too: newer one says `REV2`.
##   Newer chip is `BMI270`, whose driver Arduino gives (`Arduino_BMI270_BMM150`).
##     Driver sets chip to less than it can do, so `configure` stands in for its own.
##   Older chip is `LSM9DS1`, and program talks to it by its registers (`registers_nano`).
##     No wire tells that its reading is ready, so thread asks each millisecond.
##       Cost: tick of reading comes up to 1.2 ms late, where pin of newer one tells it at once.
##   Board has no way to charge cell, and draws its power from USB or from power bank.
##     So nothing here lets it sleep.

{.experimental: "strictFuncs".}

import ./[gathering, pins, registers, registers_nano]


# Take driver of motion chip from Arduino.
#   Each is external concern (Article II.8), and tools of Arduino fetch it as they build.
{.push header: "<BoschSensorClass.h>".}
type
  Driver {.importcpp: "BoschSensorClass", inheritable, pure.} = object
  Link {.importcpp: "struct bmi2_dev", incompleteStruct.} = object
  Axes {.importcpp: "struct bmi2_sens_axes_data".} = object
    x, y, z: int16
  Sensed {.importcpp: "struct bmi2_sens_data".} = object
    acc, gyr: Axes
  SettingPull {.importcpp: "struct bmi2_accel_config".} = object
    bwp, filter_perf, odr, range: uint8
  SettingTurn {.importcpp: "struct bmi2_gyro_config".} = object
    bwp, filter_perf, odr, ois_range, range: uint8
  Either {.importcpp: "union bmi2_sens_config_types", union.} = object
    acc: SettingPull
    gyr: SettingTurn
  Setting {.importcpp: "struct bmi2_sens_config".} = object
    `type`: uint8
    setting {.importc: "cfg".}: Either
  Way {.importcpp: "struct bmi2_int_pin_cfg".} = object
    input_en, lvl, od, output_en: uint8
  Ways {.importcpp: "struct bmi2_int_pin_config".} = object
    int_latch, pin_type: uint8
    ways {.importc: "pin_cfg".}: array[2, Way]

let
  PULL {.importcpp: "BMI2_ACCEL".}: uint8
  TURN {.importcpp: "BMI2_GYRO".}: uint8
  RATE_200 {.importcpp: "BMI2_ACC_ODR_200HZ".}: uint8  # Gyroscope counts its rates alike.
  RANGE_16 {.importcpp: "BMI2_ACC_RANGE_16G".}: uint8
  RANGE_2000 {.importcpp: "BMI2_GYR_RANGE_2000".}: uint8
  RANGE_OIS {.importcpp: "BMI2_GYR_OIS_2000".}: uint8
  NARROW_PULL {.importcpp: "BMI2_ACC_NORMAL_AVG4".}: uint8
  NARROW_TURN {.importcpp: "BMI2_GYR_NORMAL_MODE".}: uint8
  EXACT {.importcpp: "BMI2_PERF_OPT_MODE".}: uint8
  FIRST_PIN {.importcpp: "BMI2_INT1".}: uint8

func setPin(ways: ptr Ways, link: ptr Link): int8 {.importcpp: "bmi2_set_int_pin_config(@)".}
func mapReady(link: ptr Link): int8 {.importcpp: "bmi2_map_data_int(BMI2_DRDY_INT, BMI2_INT1, #)".}
func setChip(settings: ptr Setting; count: uint8; link: ptr Link): int8 {.
  importcpp: "bmi2_set_sensor_config(@)"
.}
func enable(kinds: ptr uint8; count: uint8; link: ptr Link): int8 {.
  importcpp: "bmi2_sensor_enable(@)"
.}
proc sense(sensed: ptr Sensed, link: ptr Link): int8 {.importcpp: "bmi2_get_sensor_data(@)".}
{.pop.}

{.push header: "<Arduino.h>".}
proc delay(ms: uint32) {.importcpp: "delay(#)".}
{.pop.}

let
  PIN_READY* {.importcpp: "P0_11", nodecl.}: Pin  ## Name pin that chip raises as reading is ready.
  LIGHT_RED* {.importcpp: "P0_24", nodecl.}: Pin  ## Name pin of red light, lit while pin is low.
  LIGHT_GREEN* {.importcpp: "P0_16", nodecl.}: Pin  ## Name pin of green light.
  LIGHT_BLUE* {.importcpp: "P0_6", nodecl.}: Pin  ## Name pin of blue light.


const HERTZ_CHIP* = 238  ## Read motion so many times each second at most: newer chip reads 200.

type Version {.pure.} = enum First, Second  ## Define versions of board, by their motion chip.

type Chip = object of Driver  ## Define motion chip of board, set to its full ranges.

proc initChip(wire: var Wire): Chip {.constructor: "Chip('1 #1): BoschSensorClass(#1)".} = discard
  ## Hang chip on its wire.

proc begin(chip: var Chip): cint {.importcpp: "#.begin(BOSCH_ACCELEROMETER_ONLY)".}

var
  LINK_CHIP: ptr Link  ## Hold way to chip, which its driver tells as it sets chip.
  CHIP_BOARD = initChip(WIRE_INSIDE)
  VERSION_BOARD = Version.Second  ## Hold version that chip gave away as it started.


proc configure(chip: ptr Chip, link: ptr Link): int8 {.virtual: "configure_sensor".} =
  ## Set chip to full ranges and to 200 readings each second, as its driver starts it.
  LINK_CHIP = link
  var
    ways: Ways
    settings: array[2, Setting]
    kinds = [PULL, TURN]
  ways.pin_type = FIRST_PIN
  ways.ways[0].lvl = 1
  ways.ways[0].output_en = 1
  settings[0].`type` = PULL
  settings[0].setting.acc = SettingPull(
    bwp: NARROW_PULL, filter_perf: EXACT, odr: RATE_200, range: RANGE_16)
  settings[1].`type` = TURN
  settings[1].setting.gyr = SettingTurn(
    bwp: NARROW_TURN, filter_perf: EXACT, odr: RATE_200, ois_range: RANGE_OIS, range: RANGE_2000)
  for failure in [
    setPin(addr ways, link), mapReady(link), setChip(addr settings[0], 2, link),
    enable(addr kinds[0], 2, link)]:
    if failure != 0: return failure


proc beginFirst(): bool =
  ## Start chip of older board, and say whether it is one and took what it was told.
  var identity: array[1, uint8]
  if not ADDRESS_NANO.read(IDENTITY_NANO.register, identity): return false
  if identity[0] != IDENTITY_NANO.value or not ADDRESS_NANO.set([FORGETS_NANO]): return false
  delay 10
  ADDRESS_NANO.set(READS_NANO)


proc beginChip*(): bool =
  ## Start chip of whichever version board is, and say whether one answered.
  WIRE_INSIDE.begin
  WIRE_INSIDE.setClock CLOCK_WIRE
  if beginFirst():
    VERSION_BOARD = Version.First
    return true
  result = CHIP_BOARD.begin() != 0
  WIRE_INSIDE.setClock CLOCK_WIRE


proc isTelling*(): bool = VERSION_BOARD == Version.Second
  ## Say whether chip raises its pin as reading is ready, or has to be asked.


proc model*(): Model =
  ## Name board, as packet tells it, by chip that answered.
  if VERSION_BOARD == Version.First: Model.NanoFirst else: Model.NanoSecond


proc isReady*(): bool =
  ## Ask older chip whether it has new reading.
  var state: array[1, uint8]
  ADDRESS_NANO.read(STATE_NANO, state) and (state[0] and IS_NEW_NANO) != 0


proc fetchFirst(reading: var Reading): bool =
  ## Fetch reading of older chip, and say whether chip gave it.
  var turn, pull: array[BYTES_AXES, uint8]
  if not ADDRESS_NANO.read(FIRST_TURN_NANO, turn): return false
  if not ADDRESS_NANO.read(FIRST_PULL_NANO, pull): return false
  reading = toReading(turn, pull)
  true


proc fetch*(reading: var Reading): bool =
  ## Fetch reading that is ready, and say whether chip gave it.
  ##   Hot path: runs some 200 times each second, and allocates nothing.
  if VERSION_BOARD == Version.First: return reading.fetchFirst
  var sensed: Sensed
  if sense(addr sensed, LINK_CHIP) != 0: return false
  reading = Reading(
    turn: [sensed.gyr.x, sensed.gyr.y, sensed.gyr.z],
    pull: [sensed.acc.x, sensed.acc.y, sensed.acc.z])
  true

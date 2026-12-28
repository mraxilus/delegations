## Read motion of limb and loudness of room, and send both over Bluetooth.
##
##   Program runs on Arduino Nano 33 BLE Sense Rev2, strapped to limb.
##     `tools/build.nim boards` turns it into C++, and Arduino's own tools build that.
##   Three things run at once, and each waits for nothing that another does.
##     Chip raises its pin as it has new reading, and interrupt notes tick there and then.
##     Thread of its own fetches that reading, gathers packets and keeps them (`gathering`).
##     Loop hands packets to radio, and stands still for as long as radio takes none.
##       Cost: packets kept take 97 KB of 256 KB that board has.
##   Microphone hands over hundredth of second at time, and interrupt keeps its loudness alone.
##     So no sound that anybody could listen to ever leaves board.
##   Light has colour of limb that recorder told, or white before that.
##     So dancer straps band where its colour says.
##     It blinks while nobody listens, and flickers red where part of board does not start.
##   Axes are those of chip, and nothing here says how band sits on its limb.
##     Recorder learns that from film.

{.experimental: "strictFuncs".}

import ./gathering
import ../capture/bands


# Take driver of motion chip, microphone, radio and system of board from Arduino.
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

{.push header: "<mbed.h>".}
type
  Thread {.importcpp: "rtos::Thread".} = object
  Flags {.importcpp: "rtos::EventFlags".} = object
  Interrupt {.importcpp: "mbed::InterruptIn".} = object
  Pin {.importcpp: "PinName".} = object

let
  PIN_READY {.importcpp: "p11".}: Pin  # Chip raises it as reading is ready.
  FIRST {.importcpp: "osPriorityHigh".}: cint

proc initThread(priority: cint; bytes: uint32): Thread {.
  constructor, importcpp: "rtos::Thread((osPriority)#, #)"
.}
proc start(thread: var Thread, run: proc() {.cdecl.}) {.importcpp: "#.start(#)".}
proc set(flags: var Flags, bits: uint32) {.importcpp: "#.set(#)".}
proc wait(flags: var Flags, bits: uint32) {.importcpp: "#.wait_any(#)".}
proc initInterrupt(pin: Pin): Interrupt {.constructor, importcpp: "mbed::InterruptIn(@)".}
proc rise(interrupt: var Interrupt, run: proc() {.cdecl.}) {.importcpp: "#.rise(#)".}
proc stopOthers() {.importcpp: "core_util_critical_section_enter()".}
proc letOthers() {.importcpp: "core_util_critical_section_exit()".}
{.pop.}

{.push header: "<Arduino.h>".}
let
  LIGHT_RED {.importcpp: "LEDR".}: cint
  LIGHT_GREEN {.importcpp: "LEDG".}: cint
  LIGHT_BLUE {.importcpp: "LEDB".}: cint
  IDENTITY {.importcpp: "NRF_FICR->DEVICEID[0]".}: uint32

proc micros(): uint32 {.importcpp: "micros()".}
proc millis(): uint32 {.importcpp: "millis()".}
proc pinOut(pin: cint) {.importcpp: "pinMode(#, OUTPUT)".}
proc shine(pin: cint, strength: cint) {.importcpp: "analogWrite(#, #)".}
{.pop.}

{.push header: "<Wire.h>".}
type Wire {.importcpp: "TwoWire".} = object
var WIRE_INSIDE {.importcpp: "Wire1".}: Wire  # Chips on board hang on second wire.
proc setClock(wire: var Wire, hertz: uint32) {.importcpp: "#.setClock(#)".}
{.pop.}

{.push header: "<PDM.h>".}
proc hearWith(run: proc() {.cdecl.}) {.importcpp: "PDM.onReceive(#)".}
proc setHearing(bytes: cint) {.importcpp: "PDM.setBufferSize(#)".}
proc hear(channels, rate: cint): cint {.importcpp: "PDM.begin(@)".}
proc hearInto(sound: pointer, bytes: csize_t): cint {.importcpp: "PDM.read(@)".}
{.pop.}

{.push header: "<ArduinoBLE.h>".}
type
  Service {.importcpp: "BLEService".} = object
  Characteristic {.importcpp: "BLECharacteristic".} = object

let
  NOTIFY {.importcpp: "BLENotify".}: uint16
  READ_WRITE {.importcpp: "(BLERead | BLEWrite)".}: uint16

proc initService(uuid: cstring): Service {.constructor, importcpp: "BLEService(@)".}
proc initCharacteristic(uuid: cstring; does: uint16; bytes: cint): Characteristic {.
  constructor, importcpp: "BLECharacteristic(@)"
.}
proc add(service: var Service, characteristic: var Characteristic) {.
  importcpp: "#.addCharacteristic(#)"
.}
proc isHeard(characteristic: var Characteristic): bool {.importcpp: "#.subscribed()".}
proc isWritten(characteristic: var Characteristic): bool {.importcpp: "#.written()".}
proc value(characteristic: var Characteristic): ptr uint8 {.
  importcpp: "const_cast<unsigned char*>(#.value())"
.}
proc write(characteristic: var Characteristic; bytes: ptr uint8; count: cint): cint {.
  importcpp: "#.writeValue(@)"
.}
proc beginRadio(): cint {.importcpp: "BLE.begin()".}
proc nameCall(name: cstring) {.importcpp: "BLE.setLocalName(#)".}
proc nameDevice(name: cstring) {.importcpp: "BLE.setDeviceName(#)".}
proc offer(service: var Service) {.importcpp: "BLE.setAdvertisedService(#)".}
proc hold(service: var Service) {.importcpp: "BLE.addService(#)".}
proc hurry(least, most: uint16) {.importcpp: "BLE.setConnectionInterval(@)".}
proc callOut() {.importcpp: "BLE.advertise()".}
proc isLinked(): bool {.importcpp: "BLE.connected()".}
proc poll() {.importcpp: "BLE.poll()".}
type Listener {.importcpp: "BLEDevice".} = object
proc onLost(run: proc(listener: Listener) {.cdecl.}) {.
  importcpp: "BLE.setEventHandler(BLEDisconnected, #)"
.}
{.pop.}

# Reach count of packets that radio holds, which library keeps to itself and never sets back.
#   Packet that is handed over as link breaks is never counted off, so count grows by one each time.
#     At four, library waits for ever, and band links but tells nothing (`HCI.cpp`, `sendAclPkt`).
#   Library is one that person installs, so it cannot be mended here.
#     Cost: name of library's own field stands here, and later library may have another one.
#       C++ then refuses to build, so nobody meets band that fails in silence.
{.emit: """/*INCLUDESECTION*/
#include <Arduino.h>
#include <ArduinoBLE.h>
#define private public
#include <utility/HCI.h>
#undef private
""".}
var PACKETS_HELD {.importcpp: "HCI._pendingPkt", nodecl.}: uint8


const
  KEPT = 400  ## Keep so many packets: 30 seconds.
  HERTZ_SOUND = 16_000  ## Take so many samples of sound each second.
  SAMPLES = HERTZ_SOUND div 100  ## Take hundredth of second at once.
  CLOCK_WIRE = 400_000  ## Run wire to chip so fast: reading then takes some 0.4 ms of 5.
  STACK = 4096  ## Give thread of chip so many bytes.
  READY = 1'u32  ## Mark new reading of chip.
  MICROS_SOUND = 10_000'u32
    ## Take loudness as so many microseconds older than its interrupt.
    ##   Driver gives buffer before last one: it hands over one that microphone fills just then.


type Chip = object of Driver  ## Define motion chip of board, set to its full ranges.

proc initChip(wire: var Wire): Chip {.constructor: "Chip('1 #1): BoschSensorClass(#1)".} = discard
  ## Hang chip on its wire.

proc begin(chip: var Chip): cint {.importcpp: "#.begin(BOSCH_ACCELEROMETER_ONLY)".}


# Hold what interrupts, thread and loop share, since none of them can hand it to other.
var
  LINK_CHIP: ptr Link  ## Hold way to chip, which its driver tells as it sets chip.
  CHIP_BOARD = initChip(WIRE_INSIDE)
  PIN_CHIP = initInterrupt(PIN_READY)
  THREAD_CHIP = initThread(FIRST, STACK)
  FLAGS_CHIP: Flags
  TICK_READY: uint32  ## Hold tick at which chip had its last reading.
  LEVEL: tuple[level: uint8, tick: uint32]  ## Hold last loudness, and tick at its end.
  LEVELS_HEARD: uint32  ## Count hundredths of second heard.
  SOUND: array[SAMPLES, int16]
  STORE_BAND: Store[KEPT]
  SERVICE_BAND = initService(NAME_SERVICE)
  PACKETS_BAND = initCharacteristic(NAME_PACKETS, NOTIFY, BYTES_MOST)
  LIMB_BAND = initCharacteristic(NAME_LIMB, READ_WRITE, 1)



#[ Chip ]#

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


proc noteReady() {.cdecl.} =
  ## Note tick at which chip has new reading, and wake thread that fetches it.
  TICK_READY = micros()
  FLAGS_CHIP.set READY


proc noteSound() {.cdecl.} =
  ## Keep loudness of hundredth of second that just ended, and nothing else of it.
  let tick = micros()
  discard hearInto(addr SOUND[0], csize_t(sizeof(SOUND)))
  LEVEL = (SOUND.loudness, tick - MICROS_SOUND)
  inc LEVELS_HEARD


proc fetchReadings() {.cdecl.} =
  ## Fetch each reading as it is ready, gather packets, and keep them for radio.
  ##   Hot path: runs 200 times each second, and allocates nothing.
  ##     Constant: one reading, and one packet in fifteen.
  var
    gathering: Gathering
    heard = 0'u32
  while true:
    FLAGS_CHIP.wait READY
    stopOthers()
    let (tick, level, heard_now) = (TICK_READY, LEVEL, LEVELS_HEARD)
    letOthers()
    if heard_now != heard:
      gathering.add(level.level, level.tick)
      heard = heard_now
    var sensed: Sensed
    if sense(addr sensed, LINK_CHIP) != 0: continue
    let packet = gathering.add(Reading(
      turn: [sensed.gyr.x, sensed.gyr.y, sensed.gyr.z],
      pull: [sensed.acc.x, sensed.acc.y, sensed.acc.z]), tick)
    if packet.len == 0: continue
    stopOthers()
    STORE_BAND.keep packet
    letOthers()



#[ Radio ]#

proc shine(limb: Limb, is_on: bool) =
  ## Set light to colour of limb, or to dark; light is on where its pin is low.
  let light = if is_on: LUT_LIGHT_BY_LIMB[limb] else: (0'u8, 0'u8, 0'u8)
  LIGHT_RED.shine 255 - cint(light.red)
  LIGHT_GREEN.shine 255 - cint(light.green)
  LIGHT_BLUE.shine 255 - cint(light.blue)


proc nameBand() =
  ## Name band by end of number that its chip was born with, so that four of them differ.
  const digits = "0123456789ABCDEF"
  var name {.global.} = "Dance band 0000"  # Radio reads it for as long as board is awake.
  for i in 0..3: name[^(i+1)] = digits[int((IDENTITY shr (4 * i)) and 0xF)]
  nameCall(cstring(name))
  nameDevice(cstring(name))


proc noteLost(listener: Listener) {.cdecl.} =
  ## Count packets of link that broke off, so that library waits for none of them.
  PACKETS_HELD = 0


proc NimMain() {.importc.}


proc setup() {.exportc.} =
  ## Start chip, microphone and radio, as board wakes.
  NimMain()
  for pin in [LIGHT_RED, LIGHT_GREEN, LIGHT_BLUE]: pin.pinOut
  shine(Limb.None, is_on = true)
  let is_chip = CHIP_BOARD.begin() != 0
  WIRE_INSIDE.setClock CLOCK_WIRE
  hearWith(noteSound)
  setHearing(cint(sizeof(SOUND)))
  let
    is_sound = hear(1, HERTZ_SOUND) != 0
    is_radio = beginRadio() != 0
  if not (is_chip and is_sound and is_radio):
    # Flicker red and stop, since band with part missing would record half dance.
    LIGHT_GREEN.shine 255
    LIGHT_BLUE.shine 255
    while true: LIGHT_RED.shine(if (millis() div 100) mod 2 == 0: 0 else: 255)
  nameBand()
  SERVICE_BAND.add PACKETS_BAND
  SERVICE_BAND.add LIMB_BAND
  offer(SERVICE_BAND)
  hold(SERVICE_BAND)
  hurry(12, 24)  # Ask for 15 to 30 ms between two talks, in steps of 1.25 ms.
  onLost noteLost
  callOut()
  THREAD_CHIP.start fetchReadings
  PIN_CHIP.rise noteReady


proc loop() {.exportc.} =
  ## Send packets while somebody listens, and show how band stands.
  var
    limb {.global.} = Limb.None
    shown {.global.} = (Limb.None, true)
    waiting {.global.}: Bytes  # Hold packet that radio did not take yet.
    is_heard_before {.global.} = false
  poll()
  if LIMB_BAND.isWritten:
    let told = LIMB_BAND.value[]
    limb = if told <= uint8(ord(Limb.high)): Limb(told) else: Limb.None
  let light = (limb, isLinked() or (millis() div 500) mod 2 == 0)
  if light != shown:
    shown = light
    shine(light[0], is_on = light[1])
  if not isLinked(): PACKETS_HELD = 0  # Last packet may have gone to link that was broken already.
  let is_heard = PACKETS_BAND.isHeard
  if is_heard and not is_heard_before:
    waiting.len = 0
    stopOthers()
    STORE_BAND.rewind REWIND
    letOthers()
  is_heard_before = is_heard
  if not is_heard: return
  if waiting.len == 0:
    stopOthers()
    waiting = STORE_BAND.take
    letOthers()
  if waiting.len > 0 and PACKETS_BAND.write(addr waiting.data[0], cint(waiting.len)) != 0:
    waiting.len = 0

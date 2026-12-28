## Read motion of limb and loudness of room, and send both over Bluetooth.
##
##   Program runs on either of two boards, strapped to limb, which `band.board` names at build.
##     `nano` is Arduino Nano 33 BLE Sense, and `xiao` is Seeed XIAO nRF52840 Sense Plus.
##       Each has module of its name with its motion chip and its lights, and rest is one here.
##     `tools/build.nim boards` turns it into C++, and Arduino's own tools build that.
##   Three things run at once, and each waits for nothing that another does.
##     Chip raises its pin as it has new reading, and interrupt notes tick there and then.
##       Chip of older Nano has no such wire, so thread asks it each millisecond.
##     Thread of its own fetches that reading, gathers packets and keeps them (`gathering`).
##     Loop hands packets to radio, and stands still for as long as radio takes none.
##       Cost: packets kept take 118 KB at most of 256 KB that board has.
##   Radio has thread of its own, inside its library, and loop goes last of all three.
##     Loop never rests, so with equal rank system lets radio in only once loop used its turn up.
##       Beside thread that wakes each millisecond, that never came, and radio stayed silent.
##   Microphone hands over hundredth of second at time, and interrupt keeps its loudness alone.
##     So no sound that anybody could listen to ever leaves board.
##   Light has colour of limb that recorder told, or white before that.
##     So dancer straps band where its colour says.
##     It blinks while nobody listens, and flickers red where part of board does not start.
##   Band on its own cell sleeps once nobody has listened for long, and two taps alone wake it.
##     It waits two hours where somebody listened before, or as long as recorder told it.
##       So dancer can leave phone and come back, and band links again by itself.
##     Cost: dancer who comes back later than that has to tap it.
##   Axes are those of chip, and nothing here says how band sits on its limb.
##     Recorder learns that from film.

{.experimental: "strictFuncs".}

import ./[gathering, pins]
import ../capture/bands


type Board {.pure.} = enum Nano, Xiao  ## Define boards that band can be made of.

const BOARD_BAND {.define: "band.board".} = Board.Nano  ## Name board that this build is for.

when BOARD_BAND == Board.Nano: import ./nano else: import ./xiao


# Take microphone, radio and system of board from Arduino.
#   Each is external concern (Article II.8), and tools of Arduino fetch it as they build.
{.push header: "<mbed.h>".}
type
  Thread {.importcpp: "rtos::Thread".} = object
  Flags {.importcpp: "rtos::EventFlags".} = object
  Interrupt {.importcpp: "mbed::InterruptIn".} = object

let FIRST {.importcpp: "osPriorityHigh".}: cint

proc initThread(priority: cint; bytes: uint32): Thread {.
  constructor, importcpp: "rtos::Thread((osPriority)#, #)"
.}
proc start(thread: var Thread, run: proc() {.cdecl.}) {.importcpp: "#.start(#)".}
proc stepBack() {.importcpp: "osThreadSetPriority(osThreadGetId(), osPriorityBelowNormal)".}
  # Let every other thread go before this one.
proc set(flags: var Flags, bits: uint32) {.importcpp: "#.set(#)".}
proc wait(flags: var Flags; bits, ms: uint32): uint32 {.importcpp: "#.wait_any(@)".}
proc initInterrupt(pin: Pin): Interrupt {.constructor, importcpp: "mbed::InterruptIn(@)".}
proc rise(interrupt: var Interrupt, run: proc() {.cdecl.}) {.importcpp: "#.rise(#)".}
proc stopOthers() {.importcpp: "core_util_critical_section_enter()".}
proc letOthers() {.importcpp: "core_util_critical_section_exit()".}
{.pop.}

{.push header: "<Arduino.h>".}
let IDENTITY {.importcpp: "NRF_FICR->DEVICEID[0]".}: uint32

proc micros(): uint32 {.importcpp: "micros()".}
proc millis(): uint32 {.importcpp: "millis()".}
{.pop.}

{.push header: "<PDM.h>".}
proc hearWith(run: proc() {.cdecl.}) {.importcpp: "PDM.onReceive(#)".}
proc setHearing(bytes: cint) {.importcpp: "PDM.setBufferSize(#)".}
proc hear(channels, rate: cint): cint {.importcpp: "PDM.begin(@)".}
proc hearInto(sound: pointer, bytes: csize_t): cint {.importcpp: "PDM.read(@)".}
proc stopHearing() {.importcpp: "PDM.end()".}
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
  PROGRAM = 4'u32
    ## Tell this program from others; raise it with each change to what band tells, or how.
    ##   Programs up to 3 told no number, and up to 2 left older chip its left-handed axes.
  KEPT = 30 * HERTZ_CHIP div READINGS_MOST  ## Keep so many packets: 30 seconds.
    ##   Limb that whips fills packet with fewer readings, so store then holds less.
  HERTZ_SOUND = 16_000  ## Take so many samples of sound each second.
  SAMPLES = HERTZ_SOUND div 100  ## Take hundredth of second at once.
  STACK = 4096  ## Give thread of chip so many bytes.
  READY = 1'u32  ## Mark new reading of chip.
  SLEEPY = 2'u32  ## Mark that nobody has listened for long.
  NOTHING = 0x8000_0000'u32  ## Tell by this bit that wait ended with no mark.
  MS_LATE = 20'u32  ## Wait so long for reading, four times as long as one takes.
  MS_ASK = 1'u32  ## Ask chip that cannot tell so often: it has new reading each four.
  MS_MINUTE = 60_000'u32  ## Count milliseconds in minute.
  MICROS_SOUND = 10_000'u32
    ## Take loudness as so many microseconds older than its interrupt.
    ##   Driver gives buffer before last one: it hands over one that microphone fills just then.


# Hold what interrupts, thread and loop share, since none of them can hand it to other.
var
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
  REST_BAND = initCharacteristic(NAME_REST, READ_WRITE, 2)



#[ Chip ]#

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
  ##   Hot path: runs some 200 times each second, and allocates nothing.
  ##     Constant: one reading, and one packet in fifteen.
  ##   Chip holds its pin high until reading is fetched, so edge that was missed would stop it.
  ##     So reading that comes too late is fetched and thrown away, since nobody knows its tick.
  ##   Band goes to sleep here, since this thread alone talks to chip.
  var
    gathering = Gathering(model: model(), program: PROGRAM)
    heard = 0'u32
  while true:
    var reading: Reading
    let marks = FLAGS_CHIP.wait(READY or SLEEPY, if isTelling(): MS_LATE else: MS_ASK)
    if (marks and NOTHING) != 0:
      if isTelling():
        discard reading.fetch
        continue
      if not isReady(): continue
      TICK_READY = micros()
    if (marks and SLEEPY) != 0:
      when BOARD_BAND == Board.Xiao: sleep()
    stopOthers()
    let (tick, level, heard_now) = (TICK_READY, LEVEL, LEVELS_HEARD)
    letOthers()
    if heard_now != heard:
      gathering.add(level.level, level.tick)
      heard = heard_now
    if not reading.fetch: continue
    let packet = gathering.add(reading, tick, HERTZ_CHIP)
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
  let is_chip = beginChip()
  hearWith(noteSound)
  setHearing(cint(sizeof(SOUND)))
  let
    is_sound = hear(1, HERTZ_SOUND) != 0
    is_radio = beginRadio() != 0
  if not (is_chip and is_sound and is_radio):
    # Flicker red and do nothing else, since band with part missing would record half dance.
    LIGHT_GREEN.shine 255
    LIGHT_BLUE.shine 255
    while true:
      LIGHT_RED.shine(if (millis() div 100) mod 2 == 0: 0 else: 255)
      when BOARD_BAND == Board.Xiao:  # Cell would run flat, since band has no switch.
        if millis() > MINUTES_NEW * MS_MINUTE and not isPlugged():
          stopHearing()
          sleep()
  nameBand()
  SERVICE_BAND.add PACKETS_BAND
  SERVICE_BAND.add LIMB_BAND
  SERVICE_BAND.add REST_BAND
  offer(SERVICE_BAND)
  hold(SERVICE_BAND)
  hurry(12, 24)  # Ask for 15 to 30 ms between two talks, in steps of 1.25 ms.
  onLost noteLost
  stepBack()  # Loop never rests, and thread of radio would wait on it for ever.
  callOut()
  THREAD_CHIP.start fetchReadings
  if isTelling(): PIN_CHIP.rise noteReady


proc loop() {.exportc.} =
  ## Send packets while somebody listens, and show how band stands.
  var
    limb {.global.} = Limb.None
    shown {.global.} = (Limb.None, true)
    waiting {.global.}: Bytes  # Hold packet that radio did not take yet.
    is_heard_before {.global.} = false
    ms_heard {.global.} = 0'u32  # Hold when somebody last listened, or board woke.
    is_proven {.global.} = false  # Say that somebody has listened since board woke.
    minutes_told {.global.} = 0'u16  # Hold what recorder said of sleep.
  poll()
  if LIMB_BAND.isWritten:
    let told = LIMB_BAND.value[]
    limb = if told <= uint8(ord(Limb.high)): Limb(told) else: Limb.None
  if REST_BAND.isWritten:
    let bytes = cast[ptr array[2, uint8]](REST_BAND.value)
    minutes_told = uint16(bytes[0]) or (uint16(bytes[1]) shl 8)
  let light = (limb, isLinked() or (millis() div 500) mod 2 == 0)
  if light != shown:
    shown = light
    shine(light[0], is_on = light[1])
  let is_heard = PACKETS_BAND.isHeard
  when BOARD_BAND == Board.Xiao:
    is_proven = is_proven or is_heard
    if is_heard or isPlugged(): ms_heard = millis()
    elif millis() - ms_heard > uint32(minutesAwake(is_proven, minutes_told)) * MS_MINUTE:
      stopHearing()
      FLAGS_CHIP.set SLEEPY
  if not isLinked(): PACKETS_HELD = 0  # Last packet may have gone to link that was broken already.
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

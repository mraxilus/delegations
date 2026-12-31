## Read motion of limb and loudness of room, and send both over Bluetooth.
##
##   Program runs on either of two boards, strapped to limb, which `band.board` names at build.
##     `nano` is Arduino Nano 33 BLE Sense, and `xiao` is Seeed XIAO nRF52840 Sense Plus.
##       Each has module of its name with its motion chip and its lights, and rest is one here.
##     `tools/build.nim boards` turns it into C++, and Arduino's own tools build that.
##   Three things run at once, and each waits for nothing that another does.
##     Chip raises its pin as it has new reading, and interrupt notes tick there and then.
##       Chip of older Nano has no such wire, so thread asks it, from shortly before it is due.
##     Thread of its own fetches that reading, gathers packets and keeps them (`gathering`).
##     Loop hands packets to radio, and keeps them for as long as radio takes none.
##       Cost: packets kept take 118 KB at most of 256 KB that board has.
##   Radio has thread of its own, inside its library, and that thread waits without rest.
##     So loop goes before it, and rests millisecond after each pass, which leaves radio its time.
##       Behind radio, loop ran by luck, and stood still for up to 187 ms at times.
##         Reports of radio ran over their 256 bytes, and library waited for ever for lost ones.
##       Beside radio, with equal rank, loop never let it in at all.
##     Library waits for radio within pass too, and radio cannot answer while loop goes first.
##       So thread of chip puts loop behind radio for as long as pass takes longer than usual.
##   Band that stands still for all that, or breaks, starts anew by itself (`startAnew`).
##     Cost: it then loses what it kept, half minute at most.
##     Chip that stops for good is started anew too, with nothing lost but its silence.
##   Radio loses packets that it took, so recorder names those that never came (`NAME_MISSING`).
##     Band sends them again before any new one, from what it still holds.
##   Radio sends each packet in one piece, which band has to ask for (`askWhole`).
##     It cuts each one into ten else, and phone at times grants one piece for each meeting.
##       Band then fell behind on every link of that kind, until phone gave link up.
##   Nano takes new program over radio too, for two minutes after hand started it (`programs`).
##     Old one stays beside it, and comes back where new one never proves itself.
##   Band says each five seconds how it does, to phone that asks and to computer on its cable.
##     Cable takes some letters at time, so computer that never reads it holds nothing up.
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

import ./[gathering, paces, pins]
import ../capture/bands


type Board {.pure.} = enum Nano, Xiao  ## Define boards that band can be made of.

const BOARD_BAND {.define: "band.board".} = Board.Nano  ## Name board that this build is for.

when BOARD_BAND == Board.Nano:
  import std/options

  import ./[nano, programs]
  from ../capture/slots import ROOM, other
  from ../capture/updates import MS_LAST, begin, isWhole, take, toHead, toNumber
else: import ./xiao


# Take microphone, radio and system of board from Arduino.
#   Each is external concern (Article II.8), and tools of Arduino fetch it as they build.
{.push header: "<mbed.h>".}
type
  Thread {.importcpp: "rtos::Thread".} = object
  Flags {.importcpp: "rtos::EventFlags".} = object
  Interrupt {.importcpp: "mbed::InterruptIn".} = object

let
  FIRST {.importcpp: "osPriorityHigh".}: cint
  BEFORE_RADIO {.importcpp: "osPriorityAboveNormal".}: cint
  BEHIND_RADIO {.importcpp: "osPriorityBelowNormal".}: cint

proc initThread(priority: cint; bytes: uint32): Thread {.
  constructor, importcpp: "rtos::Thread((osPriority)#, #)"
.}
proc start(thread: var Thread, run: proc() {.cdecl.}) {.importcpp: "#.start(#)".}
proc own(): pointer {.importcpp: "osThreadGetId()".}
proc rank(thread: pointer; priority: cint) {.
  importcpp: "osThreadSetPriority(#, (osPriority_t)#)"
.}
proc rest(ms: uint32) {.importcpp: "osDelay(#)".}
proc startAnew() {.importcpp: "NVIC_SystemReset()".}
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
proc openCable(rate: cint) {.importcpp: "Serial.begin(#)".}
proc isRead(): bool {.importcpp: "((bool) Serial)".}
proc format(line: cstring; most: csize_t; form: cstring): cint {.
  importcpp: "snprintf(@)", varargs
.}
{.pop.}

{.push header: "<USB/PluggableUSBSerial.h>".}
proc say(letters: ptr uint8; most: uint32; taken: ptr uint32) {.
  importcpp: "_SerialUSB.send_nb(@)"
.}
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
  READ {.importcpp: "BLERead".}: uint16
  READ_WRITE {.importcpp: "(BLERead | BLEWrite)".}: uint16
  WRITE {.importcpp: "BLEWrite".}: uint16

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
proc unlink() {.importcpp: "BLE.disconnect()".}
proc poll() {.importcpp: "BLE.poll()".}
proc command(code: uint16; count: uint8; bytes: pointer): cint {.importcpp: "HCI.sendCommand(@)".}
type Listener {.importcpp: "BLEDevice".} = object
proc onWritten(
  characteristic: var Characteristic,
  run: proc(listener: Listener; characteristic: Characteristic) {.cdecl.}
) {.importcpp: "#.setEventHandler(BLEWritten, #)".}
proc length(characteristic: var Characteristic): cint {.importcpp: "#.valueLength()".}
proc onLost(run: proc(listener: Listener) {.cdecl.}) {.
  importcpp: "BLE.setEventHandler(BLEDisconnected, #)"
.}
{.pop.}

# Reach commands of radio, and count of packets that it holds, which library keeps to itself.
#   Library never sets that count back.
#   Packet that is handed over as link breaks is never counted off, so count grows by one each time.
#     At four, library waits for ever, and band links but tells nothing (`HCI.cpp`, `sendAclPkt`).
#   Library is one that person installs, so it cannot be mended here.
#     Cost: name of library's own field stands here, and later library may have another one.
#       C++ then refuses to build, so nobody meets band that fails in silence.
{.emit: """/*INCLUDESECTION*/
#include <mbed.h>
#include <Arduino.h>
#include <ArduinoBLE.h>
#define private public
#include <utility/HCI.h>
#undef private

// Keep through new start how band ended, since memory of this section outlives it.
//   System would stand still for ever where board breaks, so band starts anew there.
uint32_t ENDED_BAND __attribute__((section(".noinit")));
extern "C" void mbed_error_hook(const mbed_error_ctx*) {
  ENDED_BAND = 0xB0070002;
  NVIC_SystemReset();
}
""".}
var
  PACKETS_HELD {.importcpp: "HCI._pendingPkt", nodecl.}: uint8
  ENDED_BAND {.importcpp: "ENDED_BAND", nodecl.}: uint32


const
  PROGRAM {.define: "band.program".} = PROGRAM_BAND
    ## Tell this program from others; test of updates builds one with other number.
  KEPT = 30 * HERTZ_CHIP div READINGS_MOST  ## Keep so many packets: 30 seconds.
    ##   Limb that whips fills packet with fewer readings, so store then holds less.
  HERTZ_SOUND = 16_000  ## Take so many samples of sound each second.
  SAMPLES = HERTZ_SOUND div 100  ## Take hundredth of second at once.
  STACK = 4096  ## Give thread of chip so many bytes.
  READY = 1'u32  ## Mark new reading of chip.
  SLEEPY = 2'u32  ## Mark that nobody has listened for long.
  NOTHING = 0x8000_0000'u32  ## Tell by this bit that wait ended with no mark.
  MS_LATE = 20'u32  ## Wait so long for reading, four times as long as one takes.
  MS_ASK = 1'u32  ## Ask chip that cannot tell so often, once its reading is nearly due.
  MS_DUE = 3'u32  ## Leave it alone for so long after each reading: next one comes after four.
  MS_HEALTH = 5_000'u32  ## Say so often how band does.
  LETTERS_HEALTH = 220  ## Say it in so many letters at most, which one answer of radio holds.
  MS_PROOF = 10_000'u32
    ## Take program as good once somebody has listened for so long.
    ##   Recorder that hears nothing for eight seconds makes its link anew, so packets came.
  MS_MINUTE = 60_000'u32  ## Count milliseconds in minute.
  FROZE = 0xB007_0001'u32  ## Mark that band started anew since its loop stood still.
  BROKE = 0xB007_0002'u32  ## Mark that it did since board broke; C++ above writes it too.
  STUCK = 0xB007_0003'u32  ## Mark that it did since its link stood on with nobody there.
  DEFAULT_PIECE = 0x2024'u16
    ## Name command of Bluetooth, `LE Write Suggested Default Data Length`.
    ##   It says how long pieces of each later link may be.
  BYTES_WHOLE = 251'u16  ## Let piece hold so many bytes, which is most that Bluetooth allows.
  MICROS_WHOLE = 2120'u16  ## Let it take as long as that many take at megabit each second.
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
  HEALTH_BAND = initCharacteristic(NAME_HEALTH, READ, LETTERS_HEALTH)
  MISSING_BAND = initCharacteristic(NAME_MISSING, READ_WRITE, BYTES_GAPS)
  THREAD_LOOP: pointer  ## Hold thread of loop, for thread of chip to put in its place.
  MS_PASS: uint32  ## Hold when pass of loop began; nought while loop rests.
  IS_BEHIND: bool  ## Say that loop was put behind radio.
  MS_FREE: uint32  ## Hold when radio last let packet go or held none, or when nobody listened.
  HELD_BEFORE: uint8  ## Hold how many packets radio held at end of last pass.
  IS_WHOLE: bool  ## Say that radio sends each packet in one piece.
  IS_BROKEN: bool  ## Say that band broke link off that brings nothing through.
  MS_AGAIN: uint32  ## Hold when band last had to send packet again.
  ENDED: uint32  ## Hold how band ended before it started anew, or nought.
  HEALTH: tuple[readings, sent, again, passes, pause: uint32]
    ## Count readings, packets, those sent again, and passes since band last said how it does.
    ##   It holds longest pause too, in microseconds.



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


proc watchLoop() =
  ## Put loop behind radio while its pass lasts, and start anew where it never ends.
  ##   Library waits for radio within pass, and radio cannot answer while loop goes first.
  case pace(MS_PASS, millis())
  of Pace.Usual: discard
  of Pace.Long:
    if IS_BEHIND: return
    IS_BEHIND = true
    THREAD_LOOP.rank BEHIND_RADIO
  of Pace.Frozen:
    ENDED_BAND = FROZE
    startAnew()


proc fetchReadings() {.cdecl.} =
  ## Fetch each reading as it is ready, gather packets, and keep them for radio.
  ##   Hot path: runs some 200 times each second, and allocates nothing.
  ##     Constant: one reading, and one packet in fifteen.
  ##   Chip holds its pin high until reading is fetched, so edge that was missed would stop it.
  ##     So reading that comes too late is fetched and thrown away, since nobody knows its tick.
  ##   Band goes to sleep here, since this thread alone talks to chip.
  ##   It goes first of all, so it also sees to it that loop gives way to radio.
  var
    gathering = Gathering(model: model(), program: uint32(PROGRAM))
    heard = 0'u32
    is_due = true
    ms_read = millis()  # Hold when chip gave its last reading, or was started.
  while true:
    var reading: Reading
    let marks = FLAGS_CHIP.wait(
      READY or SLEEPY, if isTelling(): MS_LATE elif is_due: MS_ASK else: MS_DUE)
    watchLoop()
    is_due = true
    if isDumb(ms_read, millis()):
      discard beginChip()
      ms_read = millis()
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
    ms_read = millis()
    is_due = false
    inc HEALTH.readings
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


proc askWhole(): bool =
  ## Ask radio to send each packet of later links in one piece, and say whether it will.
  ##   Library never asks, and radio then keeps to pieces of 27 bytes (`LmgrConnInit` of Cordio).
  var wish = [BYTES_WHOLE, MICROS_WHOLE]
  command(DEFAULT_PIECE, uint8(sizeof(wish)), addr wish[0]) == 0


proc startStuck() =
  ## Start anew, since link stands on with nobody there.
  ##   Library that missed end of link takes it as standing for ever, and calls nobody.
  ##   Cost: band loses what it kept, half minute at most, which it would write over anyway.
  ENDED_BAND = STUCK
  startAnew()


proc give(packet: var Bytes) =
  ## Give packet to radio, and leave it empty once radio took it.
  ##   Radio holds few packets at time, or it loses some (`heldMost`).
  ##   Link that brings none through for long is broken off, and phone links anew.
  ##     Count of packets that radio holds is then wrong, or phone is out of reach.
  ##     Band whose link stands on even then starts anew.
  if packet.len == 0: return
  case handing(PACKETS_HELD, heldMost(IS_WHOLE, millis() - MS_AGAIN), millis() - MS_FREE)
  of Handing.Hold: discard
  of Handing.Give:
    if PACKETS_BAND.write(addr packet.data[0], cint(packet.len)) == 0: return
    packet.len = 0
    inc HEALTH.sent
  of Handing.Break:
    if IS_BROKEN: startStuck()
    IS_BROKEN = true
    MS_FREE = millis()
    unlink()


proc sayHealth(is_heard: bool) =
  ## Say how band does, to phone that asks and to computer that reads cable.
  var
    ms_said {.global.} = 0'u32
    line {.global.}: array[LETTERS_HEALTH, char]
    long {.global.} = 0'u32  # Hold how many letters cable has to take.
    told {.global.} = 0'u32  # Hold how many of them it took.
  if told < long and isRead():
    var taken = 0'u32
    say(cast[ptr uint8](addr line[told]), long - told, addr taken)
    told += taken
  let ms = millis() - ms_said
  if ms < MS_HEALTH: return
  ms_said = millis()
  let health = HEALTH
  reset HEALTH
  let
    how = if ENDED == FROZE: cstring("froze") elif ENDED == BROKE: cstring("broke")
      elif ENDED == STUCK: cstring("stuck") else: cstring("plain")
    text = cast[cstring](addr line[0])
    letters = text.format(
      csize_t(sizeof(line)),
      "BAND %lu: awake %lu s, %lu readings and %lu packets a second, %lu again, %lu wait, " &
        "%lu passes, pause %lu us, linked %d, heard %d, radio holds %d of %d, started after: " &
        "%s\r\n",
      culong(PROGRAM), culong(millis() div 1000), culong(health.readings * 1000 div ms),
      culong((health.sent * 1000 + ms div 2) div ms), culong(health.again), culong(STORE_BAND.len),
      culong(health.passes * 1000 div ms), culong(health.pause), cint(isLinked()),
      cint(is_heard), cint(PACKETS_HELD), cint(heldMost(IS_WHOLE, millis() - MS_AGAIN)), how)
  (told, long) = (0'u32, uint32(min(letters, LETTERS_HEALTH - 1)))
  discard HEALTH_BAND.write(cast[ptr uint8](text), cint(long) - 2)  # Phone needs no end of line.


when BOARD_BAND == Board.Nano:
  # Hold what recorder writes new program to, and how far that came.
  var
    UPDATE_BAND = initCharacteristic(NAME_UPDATE, WRITE, BYTES_MOST)
    UPDATED_BAND = initCharacteristic(NAME_UPDATED, READ, 6)
    PROGRESS: updates.Progress
    MS_WHOLE: uint32  ## Hold when it was all there and right.
    IS_OPEN = true  ## Say that band takes new program; it is open once since it woke.


  proc tellUpdate(standing: updates.Standing) =
    ## Tell recorder how band stands, how many bytes came, and which slot takes next program.
    var told = [uint8(ord(standing)), 0, 0, 0, 0, uint8(ord(running().other))]
    for k in 0..3: told[1+k] = uint8((PROGRESS.next shr (8 * k)) and 0xFF)
    discard UPDATED_BAND.write(addr told[0], cint(told.len))


  proc noteUpdate(listener: Listener; characteristic: Characteristic) {.cdecl.} =
    ## Take what recorder writes of new program, and tell how far it came.
    ##   Library calls this as message comes, and answers recorder only after, so none is missed.
    let
      count = UPDATE_BAND.length
      bytes = cast[ptr UncheckedArray[uint8]](UPDATE_BAND.value)
    template message: untyped = bytes.toOpenArray(0, count - 1)
    var refusal = updates.Standing.None
    case (if count > 0 and bytes[0] <= uint8(ord(updates.Act.high)): updates.Act(bytes[0])
      else: updates.Act.None)
    of updates.Act.None: discard
    of updates.Act.Begin:
      let head = bytes.toOpenArray(1, count - 1).toHead
      refusal = updates.Standing.Refused
      # Program that hears this can be replaced, and old one is written over from here on.
      if head.isSome and stay():
        refusal = PROGRESS.begin(  # One program serves both versions of Nano.
          head.get, Model.NanoFirst, uint32(PROGRAM), ROOM,
          is_open = IS_OPEN and isPlaced())
    of updates.Act.Piece:
      if count > 5:
        let place = message.toNumber(1)
        if PROGRESS.take(place, uint32(count - 5)) and
            not keep(place, addr bytes[5], uint32(count - 5)):
          PROGRESS.standing = updates.Standing.Broken
    of updates.Act.End:
      if PROGRESS.isWhole:
        let is_ready = isReady(PROGRESS.head.length, PROGRESS.head.checksum)
        PROGRESS.standing = if is_ready: updates.Standing.Whole else: updates.Standing.Broken
        MS_WHOLE = millis()
    tellUpdate(if refusal == updates.Standing.Refused: refusal else: PROGRESS.standing)


proc NimMain() {.importc.}


proc setup() {.exportc.} =
  ## Start chip, microphone and radio, as board wakes.
  NimMain()
  if ENDED_BAND in [FROZE, BROKE, STUCK]: ENDED = ENDED_BAND  # After power came, memory is noise.
  ENDED_BAND = 0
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
  IS_WHOLE = askWhole()
  nameBand()
  SERVICE_BAND.add PACKETS_BAND
  SERVICE_BAND.add LIMB_BAND
  SERVICE_BAND.add REST_BAND
  SERVICE_BAND.add HEALTH_BAND
  SERVICE_BAND.add MISSING_BAND
  when BOARD_BAND == Board.Nano:
    SERVICE_BAND.add UPDATE_BAND
    SERVICE_BAND.add UPDATED_BAND
    UPDATE_BAND.onWritten noteUpdate
    tellUpdate updates.Standing.None
  var woke = [uint8(ord('w')), uint8(ord('o')), uint8(ord('k')), uint8(ord('e'))]
  discard HEALTH_BAND.write(addr woke[0], cint(woke.len))  # Empty one reads as fault.
  offer(SERVICE_BAND)
  hold(SERVICE_BAND)
  hurry(12, 24)  # Ask for 15 to 30 ms between two talks, in steps of 1.25 ms.
  onLost noteLost
  callOut()
  openCable 115_200
  THREAD_LOOP = own()
  THREAD_LOOP.rank BEFORE_RADIO  # Radio thread waits without rest, so nothing behind it runs.
  THREAD_CHIP.start fetchReadings
  if isTelling(): PIN_CHIP.rise noteReady


proc serve() =
  ## Send packets while somebody listens, and show how band stands.
  var
    limb {.global.} = Limb.None
    shown {.global.} = (Limb.None, true)
    waiting {.global.}: Bytes  # Hold packet that radio did not take yet.
    gaps {.global.}: Gaps  # Hold which packets recorder still misses.
    is_heard_before {.global.} = false
    ms_heard {.global.} = 0'u32  # Hold when somebody last listened, or board woke.
    is_proven {.global.} = false  # Say that somebody has listened since power came.
    minutes_told {.global.} = 0'u16  # Hold what recorder said of sleep.
    ms_called {.global.} = 0'u32  # Hold when band last began to call out, or was linked.
  when BOARD_BAND == Board.Nano:
    var
      ms_listened {.global.} = 0'u32  # Hold when somebody began to listen.
      is_good {.global.} = false  # Say that this program proved itself.
  poll()
  if LIMB_BAND.isWritten:
    let told = LIMB_BAND.value[]
    limb = if told <= uint8(ord(Limb.high)): Limb(told) else: Limb.None
  if REST_BAND.isWritten:
    let bytes = cast[ptr array[2, uint8]](REST_BAND.value)
    minutes_told = uint16(bytes[0]) or (uint16(bytes[1]) shl 8)
  when BOARD_BAND == Board.Nano:  # Leave recorder time to read that all is well.
    IS_OPEN = IS_OPEN and isOpen(millis(), is_by_hand = ENDED == 0)
    if PROGRESS.standing == updates.Standing.Whole and millis() - MS_WHOLE > MS_LAST: startOther()
  if MISSING_BAND.isWritten:
    gaps = cast[ptr array[BYTES_GAPS, uint8]](MISSING_BAND.value)[].toGaps
  let light = (limb, isLinked() or (millis() div 500) mod 2 == 0)
  if light != shown:
    shown = light
    shine(light[0], is_on = light[1])
  let is_heard = PACKETS_BAND.isHeard
  when BOARD_BAND == Board.Nano:
    if not is_heard: ms_listened = millis()
    elif not is_good and millis() - ms_listened > MS_PROOF:
      is_good = true
      discard stay()
  when BOARD_BAND == Board.Xiao:
    is_proven = is_proven or is_heard or ENDED != 0  # Band that freezes was in use.
    if is_heard or isPlugged(): ms_heard = millis()
    elif millis() - ms_heard > uint32(minutesAwake(is_proven, minutes_told)) * MS_MINUTE:
      stopHearing()
      FLAGS_CHIP.set SLEEPY
  if not isLinked():
    PACKETS_HELD = 0  # Last packet may have gone to link that was broken already.
    IS_BROKEN = false
    if millis() - ms_called > MS_CALL:  # Radio that stopped calling out tells nobody.
      ms_called = millis()
      callOut()
  else: ms_called = millis()
  if is_heard and not is_heard_before:
    waiting.len = 0
    gaps.mask = 0
    stopOthers()
    STORE_BAND.rewind REWIND
    letOthers()
  is_heard_before = is_heard
  sayHealth is_heard
  # Answer to phone that just asked to listen is in radio already, and is not stuck there.
  if PACKETS_HELD == 0 or PACKETS_HELD < HELD_BEFORE or not is_heard: MS_FREE = millis()
  if not is_heard: return
  if waiting.len == 0:
    stopOthers()
    waiting = STORE_BAND.close(gaps)
    if waiting.len > 0:
      inc HEALTH.again
      MS_AGAIN = millis()
    else: waiting = STORE_BAND.take
    letOthers()
  give waiting
  HELD_BEFORE = PACKETS_HELD


proc loop() {.exportc.} =
  ## Run one pass, then rest, so that radio gets its time.
  var micros_began {.global.} = 0'u32
  let began = micros()
  if micros_began != 0: HEALTH.pause = max(HEALTH.pause, began - micros_began)
  micros_began = began
  inc HEALTH.passes
  MS_PASS = max(millis(), 1)
  serve()
  MS_PASS = 0
  if IS_BEHIND:
    IS_BEHIND = false
    THREAD_LOOP.rank BEFORE_RADIO
  rest MS_REST

## Let app of Android reach its core: this library, and disk that it writes.
##
##   |---------|-----------------------------------------------------------|
##   | Code    | Meaning                                                   |
##   |---------|-----------------------------------------------------------|
##   | Env     | what Java gives each call, to reach its arrays            |
##   | guarded | body that holds core alone, and that no fault gets out of |
##   | store   | put on disk what waits for it                             |
##   |---------|-----------------------------------------------------------|
##
##   Kotlin calls each routine that is exported here, by name that Java builds (`Core.kt`).
##     Numbers and arrays of numbers cross, and texts cross as bytes, so nothing else is needed.
##     Suite holds both lists of names to each other.
##   Several threads of phone call at once, and core is one, so lock lets one in at time.
##     Disk is written outside of it: slow card then never holds up radio.
##   Fault of core goes to log, and recording goes on: half night is better than none.

{.experimental: "strictFuncs".}

import std/[locks, options, os, strformat, strutils, times]

import ./[cores, disks]
import ../capture/[bundles, forms, recordings]
import ../recorder/words


const NAME_TABLE =
  when defined(android): "struct JNINativeInterface" else: "struct JNINativeInterface_"
  ## Name table of Java's routines, which header of Android calls otherwise than that of others.

{.push header: "<jni.h>".}
type
  Machine {.importc: "JavaVM".} = object  ## Define Java itself, which loads library.
  Handle {.importc: "jobject".} = distinct pointer  ## Define anything that Java holds.
  ByteArray {.importc: "jbyteArray".} = distinct pointer
  ShortArray {.importc: "jshortArray".} = distinct pointer
  FloatArray {.importc: "jfloatArray".} = distinct pointer
  Table {.importc: NAME_TABLE, incompleteStruct.} = object
    get_length {.importc: "GetArrayLength".}: proc(env: Env, held: Handle): cint {.cdecl.}
    get_bytes {.importc: "GetByteArrayRegion".}: proc(
      env: Env; held: ByteArray; at, count: cint; to: ptr int8
    ) {.cdecl.}
    get_shorts {.importc: "GetShortArrayRegion".}: proc(
      env: Env; held: ShortArray; at, count: cint; to: ptr int16
    ) {.cdecl.}
    get_floats {.importc: "GetFloatArrayRegion".}: proc(
      env: Env; held: FloatArray; at, count: cint; to: ptr cfloat
    ) {.cdecl.}
    make_bytes {.importc: "NewByteArray".}: proc(env: Env, count: cint): ByteArray {.cdecl.}
    set_bytes {.importc: "SetByteArrayRegion".}: proc(
      env: Env; held: ByteArray; at, count: cint; source: ptr int8
    ) {.cdecl.}
  Env = ptr ptr Table
{.pop.}


const
  LANGUAGE_APP = Language.English  ## Name language of app, which has one so far.
  LETTERS_DIARY = 400_000  ## Start file of log anew once it is so long.

#  Hold app itself, which each call reaches. `LOCK` guards core, and `DISK` all that goes to disk.
#    Whoever takes both takes `DISK` first.
var
  LOCK, DISK: Lock
  CORE: Core
  FILES: Disk  ## Hold files of recording that are open, and folder that app keeps for itself.
initLock LOCK
initLock DISK


proc read(env: Env, held: ByteArray): seq[byte] =
  ## Copy bytes that Java holds.
  if held.pointer.isNil: return
  result.setLen env[].get_length(env, Handle(held))
  if result.len > 0:
    env[].get_bytes(env, held, 0, cint(result.len), cast[ptr int8](addr result[0]))


proc give(env: Env, bytes: openArray[byte]): ByteArray =
  ## Copy bytes to array that Java holds.
  result = env[].make_bytes(env, cint(bytes.len))
  if bytes.len > 0:
    env[].set_bytes(env, result, 0, cint(bytes.len), cast[ptr int8](unsafeAddr bytes[0]))


template guarded(at: uint64; body: untyped) =
  ## Hold core alone while body runs, and keep each fault of it in log.
  {.cast(gcsafe).}:  # Lock guards what threads share.
    withLock LOCK:
      try: body
      except Exception as fault:
        CORE.diary.note at, "core broke: " & fault.msg & "\n" & fault.getStackTrace


proc NimMain() {.importc.}

proc onLoad(machine: ptr Machine; reserved: pointer): cint
    {.exportc: "JNI_OnLoad", cdecl, dynlib.} =
  ## Start library as Java loads it, and say which version of Java it was made for.
  NimMain()
  0x0001_0006



#[ App ]#

proc open(
  env: Env; class: Handle; at: int64; folder, program: ByteArray; number: cint;
  millis, offset: int64
) {.exportc: "Java_dance_Core_open", cdecl, dynlib.} =
  ## Start app: folder that it keeps for itself, program for bands, and time of day.
  guarded(uint64(at)):
    if FILES.folder.len > 0: return
    FILES.folder = env.read(folder).toText
    var settings = Settings()
    let
      kept = FILES.folder / FILE_SETTINGS
      lines = FILES.folder / FILE_DIARY
    if fileExists(kept):
      let
        text = kept.readFile
        found = text.toOpenArrayByte(0, text.high).toThing(Settings)
      if found.isSome: settings = found.get
    CORE = initCore(env.read(program).toBundle(uint32(number)).get(Bundle()), settings)
    CORE.diary.origin = millis + offset - at div 1_000_000
    if fileExists(lines):
      CORE.diary.add lines.readFile
      if getFileSize(lines) > LETTERS_DIARY: writeFile(lines, CORE.diary.text)


proc tell(
  env: Env; class: Handle; at: int64; event: cint; address: ByteArray; thing, number: cint;
  bytes: ByteArray
) {.exportc: "Java_dance_Core_tell", cdecl, dynlib.} =
  ## Take what phone says happened.
  guarded(uint64(at)):
    if event in 0..ord(Event.high) and thing in 0..ord(Thing.high):
      CORE.tell(
        uint64(at), Event(event), env.read(address).toText, Thing(thing), number, env.read(bytes))


proc next(env: Env; class: Handle; at: int64): ByteArray
    {.exportc: "Java_dance_Core_next", cdecl, dynlib.} =
  ## Get next thing that phone should do; no bytes say that there is none.
  var bytes: seq[byte]
  guarded(uint64(at)): bytes = CORE.next(uint64(at))
  env.give bytes


proc isBusy(env: Env; class: Handle): bool {.exportc: "Java_dance_Core_isBusy", cdecl, dynlib.} =
  ## Say whether phone has to ask again by itself.
  guarded(0): result = CORE.isBusy


proc ask(env: Env; class: Handle; at: int64; line: ByteArray): ByteArray
    {.exportc: "Java_dance_Core_ask", cdecl, dynlib.} =
  ## Take what page asks, and give what it shows.
  var bytes: seq[byte]
  let asked = env.read(line).toThing(Ask)
  guarded(uint64(at)): bytes = CORE.ask(uint64(at), asked.get(Ask())).toForm
  env.give bytes


proc say(env: Env; class: Handle; message: cint): ByteArray
    {.exportc: "Java_dance_Core_say", cdecl, dynlib.} =
  ## Get words that phone itself shows, outside of page.
  let words = LUT_WORDS_BY_MESSAGE[Message(message)][LANGUAGE_APP]
  env.give words.toOpenArrayByte(0, words.high)



#[ Recording ]#

proc begin(env: Env; class: Handle; at, millis, offset: int64)
    {.exportc: "Java_dance_Core_begin", cdecl, dynlib.} =
  ## Start recording, once phone lets it run on with screen off.
  let
    now = fromUnix((millis + offset) div 1000).utc
    file = LANGUAGE_APP.fileShown(
      now.year, ord(now.month), now.monthday, now.hour, now.minute, now.second)
  guarded(uint64(at)): CORE.begin uint64(at), uint64(millis), file.changeFileExt("")


template stored(body: untyped) =
  ## Hold disk alone while body runs.
  {.cast(gcsafe).}:
    withLock DISK: body


template recorded(at: int64; body: untyped) =
  ## Hold core alone while body adds to recording, where one runs.
  guarded(uint64(at)):
    if CORE.night.isSome and CORE.phase in {Phase.Recording, Phase.Waiting}: body


proc listen(env: Env; class: Handle) {.exportc: "Java_dance_Core_listen", cdecl, dynlib.} =
  ## Take that microphone was opened.
  recorded(0): CORE.listen


proc hush(env: Env; class: Handle) {.exportc: "Java_dance_Core_hush", cdecl, dynlib.} =
  ## Take that microphone was closed.
  recorded(0): CORE.night.get.hush


proc hear(env: Env; class: Handle; samples: ShortArray; count: cint)
    {.exportc: "Java_dance_Core_hear", cdecl, dynlib.} =
  ## Keep sound.
  var held = newSeq[int16](count)
  if count <= 0: return
  env[].get_shorts(env, samples, 0, count, addr held[0])
  recorded(0): CORE.night.get.hear held


proc stamp(env: Env; class: Handle; at, count: int64)
    {.exportc: "Java_dance_Core_stamp", cdecl, dynlib.} =
  ## Keep moment by which microphone had taken so many samples.
  recorded(at): CORE.night.get.stamp uint64(at), uint64(count)


proc feel(env: Env; class: Handle; at: int64; gauge: cint; values: FloatArray)
    {.exportc: "Java_dance_Core_feel", cdecl, dynlib.} =
  ## Keep reading of instrument of phone.
  var held: array[3, float32]
  let count = min(env[].get_length(env, Handle(values)), 3)
  env[].get_floats(env, values, 0, count, addr held[0])
  recorded(at): CORE.night.get.feel Gauge(gauge), uint64(at), held.toOpenArray(0, count - 1)


proc locate(
  env: Env; class: Handle; at: int64; latitude, longitude: cdouble; within: cfloat;
  teller: ByteArray
) {.exportc: "Java_dance_Core_locate", cdecl, dynlib.} =
  ## Keep where phone was.
  let place = Location(
    at: uint64(at), latitude: latitude, longitude: longitude, within: within,
    teller: env.read(teller).toText)
  recorded(at): CORE.night.get.locate place


proc isPlaced(env: Env; class: Handle): bool
    {.exportc: "Java_dance_Core_isPlaced", cdecl, dynlib.} =
  ## Say whether person lets recording keep where phone is.
  guarded(0): result = CORE.isPlaced


proc film(env: Env; class: Handle; is_new: bool; turn, held: cint): ByteArray
    {.exportc: "Java_dance_Core_film", cdecl, dynlib.} =
  ## Name next file of film; no name says that no recording runs.
  var name = ""
  recorded(0): name = CORE.night.get.film(is_new, turn, held)
  env.give name.toOpenArrayByte(0, name.high)


proc picture(env: Env; class: Handle; at, along: int64; bytes: cint)
    {.exportc: "Java_dance_Core_picture", cdecl, dynlib.} =
  ## Keep when picture was taken, whose bytes went to file of film.
  recorded(at): CORE.film uint64(at), uint64(along), bytes


proc shoot(
  env: Env; class: Handle; at, exposure, skew: int64; focal, focus, zoom: cfloat;
  lens: FloatArray
) {.exportc: "Java_dance_Core_shoot", cdecl, dynlib.} =
  ## Keep what camera did for picture; lens is empty where camera does not know it.
  var shot = Shot(
    at: uint64(at), exposure: uint64(max(exposure, 0)), skew: uint64(max(skew, 0)), focal: focal,
    focus: focus, zoom: zoom)
  shot.lens.setLen env[].get_length(env, Handle(lens))
  if shot.lens.len > 0:
    env[].get_floats(env, lens, 0, cint(shot.lens.len), addr shot.lens[0])
  recorded(at): CORE.night.get.shoot shot



#[ Disk ]#

proc due(env: Env; class: Handle): ByteArray {.exportc: "Java_dance_Core_due", cdecl, dynlib.} =
  ## Name file that recording needs next, and its kind on line of its own, or nothing.
  var line = ""
  stored:
    guarded(0): line = FILES.due(CORE)
  env.give line.toOpenArrayByte(0, line.high)


proc opened(env: Env; class: Handle; name: ByteArray; handle: cint)
    {.exportc: "Java_dance_Core_opened", cdecl, dynlib.} =
  ## Take file that phone opened, as number that system gave it.
  stored: FILES.open env.read(name).toText, handle


proc store(at: uint64): string =
  ## Put on disk what waits for it, and name each file that is whole now, line by line.
  ##   Core is let go while disk works.
  stored:
    var load: Load
    guarded(at): load = FILES.unload(CORE, at)
    FILES.write load
    guarded(at): FILES.settle CORE, at, load
    result = load.closed.join("\n")


proc store(env: Env; class: Handle; at: int64): ByteArray
    {.exportc: "Java_dance_Core_store", cdecl, dynlib.} =
  ## Put on disk what waits for it, each second and as app goes from screen.
  let names = store(uint64(at))
  env.give names.toOpenArrayByte(0, names.high)


proc broke(env: Env; class: Handle; at: int64; text: ByteArray)
    {.exportc: "Java_dance_Core_broke", cdecl, dynlib.} =
  ## Keep what broke app, on disk at once, since app ends now.
  let line = env.read(text).toText
  guarded(uint64(at)): CORE.diary.note uint64(at), "app broke: " & line
  discard store(uint64(at))

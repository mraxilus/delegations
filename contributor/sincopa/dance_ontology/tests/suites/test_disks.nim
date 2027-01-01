## Hold recording to disk: real files get each byte once, also from disk that takes part or nothing.
##   Phone opens each file itself, so suite opens them here, and hands on their numbers.
##   Disk that is full is file of system that refuses each write, and one that takes part is pipe.

{.experimental: "strictFuncs".}

import std/[options, os, posix, strutils, tempfiles, unittest]

import ../../capture/[recordings, transcripts]
import ../../phone/[cores, disks, stand_ins]


const
  FULL = "/dev/full"  ## Name file of system that refuses each write.
  NAMES = [NAME_NIGHT & ".bands", NAME_NIGHT & " sound 01.flac"]


proc openFile(path: string): cint =
  ## Open file, and get its number, as phone does.
  let mode = if path == FULL: O_WRONLY else: O_WRONLY or O_CREAT or O_TRUNC
  result = posix.open(cstring(path), mode, 0o600)
  doAssert result >= 0, "File opens; got `" & path & "`."


proc readBytes(path: string): seq[byte] =
  ## Read all bytes of file.
  let text = readFile(path)
  @(text.toOpenArrayByte(0, text.high))


proc store(disk: var Disk; core: var Core; at: uint64): seq[string] {.discardable.} =
  ## Put what waits on disk, as `bridge` does, and name files that are whole now.
  var load = disk.unload(core, at)
  disk.write load
  disk.settle core, at, load
  load.closed


proc initApp(): tuple[house: House, disk: Disk] =
  ## Start app with one band, on real disk of its own.
  result = (initHouse(1), Disk(folder: createTempDir("dance_", "_disk")))
  result.house.is_apart = true
  result.house.run 1
  result.house.want Want.Join, ADDRESSES[0]
  result.house.run 3


proc run(house: var House; disk: var Disk; seconds: int; path = "") =
  ## Let time go by, and disk take each second what waits; files open at path where one is given.
  for _ in 0..<seconds:
    house.run 1
    while true:
      let due = disk.due(house.core).splitLines
      if due.len < 2: break
      check due[1].len > 0
      disk.open due[0], openFile(if path.len > 0: path else: disk.folder / due[0])
    disk.store house.core, house.at


suite "Internal: Disk of the app":
  test "each file gets all of its recording, and next recording opens its own":
    var (house, disk) = initApp()
    defer: removeDir disk.folder
    house.want Want.Start
    house.run disk, 5
    house.want Want.Stop
    house.run disk, 5
    let sight = house.want(Want.Look)
    check sight.phase == Phase.Idle and sight.notice == Notice.None and disk.due(house.core) == ""
    let read = (disk.folder / NAMES[0]).readBytes.readRecording
    check read.fault == Fault.None and read.recording.arrivals.len == sight.ended[0].came
    check read.recording.arrivals.len > 60
    var bytes = 0
    for name in NAMES: bytes += int(getFileSize(disk.folder / name))
    check house.core.written == bytes and getFileSize(disk.folder / NAMES[1]) > 1000
    house.want Want.Start
    house.run 1
    check disk.due(house.core).splitLines == @[NAMES[0], KIND_RECORDING]


  test "disk that takes part of file gets rest of it later, in order":
    var (house, disk) = initApp()
    defer: removeDir disk.folder
    var ends: array[2, cint]
    check posix.pipe(ends) == 0
    for final in ends: check fcntl(final, F_SETFL, O_NONBLOCK) == 0
    house.want Want.Start
    house.run 1
    disk.open NAMES[0], ends[1]
    disk.open NAMES[1], openFile(disk.folder / NAMES[1])
    house.run 30
    let whole = house.core.night.get.files[0].bytes
    check whole.len > 70_000  # Pipe holds 65,536 bytes.
    disk.store house.core, house.at
    check house.want(Want.Look).notice == Notice.FileBroke
    check house.core.night.get.files[0].bytes.len in 1..<whole.len
    var
      came: seq[byte]
      part: array[65_536, byte]
    for _ in 0..<4:
      let count = posix.read(ends[0], addr part[0], part.len)
      if count > 0: came.add part.toOpenArray(0, count - 1)
      disk.store house.core, house.at
    check came == whole and house.want(Want.Look).notice == Notice.None
    for final in ends: check final.close == 0


  test "disk that refuses everything is told of, and recording ends once it did so for minute":
    var (house, disk) = initApp()
    defer: removeDir disk.folder
    house.want Want.Start
    house.run disk, 3, path = FULL
    var sight = house.want(Want.Look)
    check sight.notice == Notice.FileBroke and "space" in sight.detail and sight.megabytes == 0
    house.want Want.Stop
    house.run disk, 30, path = FULL
    check house.want(Want.Look).phase == Phase.Saving and house.core.written == 0
    house.run disk, 40, path = FULL
    sight = house.want(Want.Look)
    check sight.phase == Phase.Idle and sight.notice == Notice.FileCut
    # Next recording goes to disk that takes everything again.
    house.want Want.Start
    house.run disk, 3
    check house.want(Want.Look).notice == Notice.None
    check getFileSize(disk.folder / NAMES[0]) > 1000


  test "log and settings reach disk without recording, and log that starts anew replaces old one":
    var (house, disk) = initApp()
    defer: removeDir disk.folder
    writeFile(disk.folder / FILE_DIARY, "line of day before\n")
    disk.store house.core, house.at
    let log = readFile(disk.folder / FILE_DIARY)
    check log.startsWith("line of day before\n") and "look for it" in log
    check fileExists(disk.folder / FILE_SETTINGS)
    house.want Want.Forget
    house.core.diary.note house.at, "line of now"
    disk.store house.core, house.at
    let anew = readFile(disk.folder / FILE_DIARY)
    check anew.count('\n') == 1 and "line of now" in anew
    removeFile(disk.folder / FILE_SETTINGS)
    disk.store house.core, house.at
    check not fileExists(disk.folder / FILE_SETTINGS)  # Nothing changed since.

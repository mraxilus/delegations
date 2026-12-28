## Hold file that page saved under drive to what its stand-ins counted, reading by reading.
##
##   Usage: `heard <file> <seconds>` reads recording, and fails where any reading differs, where
##       one is missing, or where file holds less time than drive let go by.
##   Drive proves page alone, and this proves that its file says what bands said.
##     Page is JavaScript and reader is C, so no fault of one hides in other.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, strutils]

import ../capture/[packets, recordings, transcripts]
import ../recorder/stand_ins



proc main() =
  ## Check each band of file.
  doAssert paramCount() == 2, "Usage: heard <file> <seconds>; got `" & $paramCount() & "`."
  let
    path = paramStr(1)
    seconds = parseInt(paramStr(2))
    file = readFile(path)
    (recording, fault) = file.toOpenArrayByte(0, file.high).readRecording
  doAssert fault == Fault.None, "File should read to its end; got `" & $fault & "`."
  doAssert recording.bands.len == 4,
    "File should hold four bands; got `" & $recording.bands.len & "`."
  var checked = 0
  for wearing in recording.wearings:
    doAssert wearing.lost == 0, "Store of board should cover each gap; got `" & $wearing.lost & "`."
  for arrival in recording.arrivals:
    let
      name = recording.bands[arrival.band].name
      band = parseInt($name[^2])
      packet = arrival.packet.unpack.get
    for i in 0..<packet.count:
      let tick = int(packet.tick) + int(packet.span) * i div max(packet.count - 1, 1)
      doAssert packet.readings[i] == reading(band, (tick - MICROS_AWAKE) div MICROS_READING),
        "Reading should be one that stand-in counted; got other at `" & $tick & "` of `" & name &
        "`."
      inc checked
  doAssert checked >= 4 * seconds * 1_000_000 div MICROS_READING - 4 * 2 * READINGS_MOST,
    "File should hold each reading of `" & $seconds & "` s; got `" & $checked & "`."
  echo "Held ", checked, " readings of saved recording to those that stand-ins counted."


when isMainModule: main()

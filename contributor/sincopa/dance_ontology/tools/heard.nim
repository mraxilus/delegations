## Hold file that page saved under drive to what its stand-ins counted, reading by reading.
##
##   Usage: `heard <file> <seconds> <repeats>` reads recording, and fails where any reading differs,
##       where one is missing, or where file holds less time than drive let go by.
##     It fails too where band has other limb than its card, or where more packets came twice than
##       bands had cause to send: for each link that was lost, and for each late ask.
##   Drive proves page alone, and this proves that its file says what bands said.
##     Page is JavaScript and reader is C, so no fault of one hides in other.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, strutils, tables]

import ../boards/gathering
import ../capture/[bands, clocks, recordings, transcripts]
import ../recorder/stand_ins


const DRIFT_MOST = 1e-4
  ## Let clocks of page and stand-in differ by such share: both are one, and arrival is late by
  ##     time that page takes for it.



proc main() =
  ## Check each band of file.
  doAssert paramCount() == 3,
    "Usage: heard <file> <seconds> <repeats>; got `" & $paramCount() & "`."
  let
    path = paramStr(1)
    (seconds, repeats) = (parseInt(paramStr(2)), parseInt(paramStr(3)))
    file = readFile(path)
    (recording, fault, refused) = file.toOpenArrayByte(0, file.high).readRecording
  doAssert fault == Fault.None and refused == 0,
    "File should read to its end; got `" & $fault & "`, and `" & $refused & "` pieces refused."
  doAssert recording.bands.len == 4,
    "File should hold four bands; got `" & $recording.bands.len & "`."

  # Hold each band to its card, and each wearing to whole of what it read.
  var checked = 0
  for i, band in recording.bands:
    let number = parseInt($band.name[^2])
    doAssert ord(band.limb) == number + 1,
      "Band should have limb of its card; got `" & $band.limb & "` for `" & band.name & "`."
    doAssert recording.wearings[i].band == i and recording.wearings.len == 4,
      "Band should be read as one that never slept; got `" & $recording.wearings.len & "`."
    doAssert recording.wearings[i].lost == 0,
      "Band should send what its radio lost; got `" & $recording.wearings[i].lost & "` lost."
    let clock = recording.wearings[i].marks.initClock
    doAssert clock.isSome and abs(clock.get.drift) < DRIFT_MOST,
      "Page should note each arrival by clock of its stand-in; got other rate for `" & band.name &
      "`."
    checked += recording.wearings[i].motion.len
  doAssert checked >= 4 * seconds * 1_000_000 div MICROS_READING - 4 * 2 * READINGS_MOST,
    "File should hold each reading of `" & $seconds & "` s; got `" & $checked & "`."

  # Hold each packet to stand-in that sent it.
  var came: CountTable[(int, uint32)]
  for arrival in recording.arrivals:
    let
      name = recording.bands[arrival.band].name
      band = parseInt($name[^2])
      packet = arrival.packet.unpack.get
    came.inc (arrival.band, packet.sequence)
    for i in 0..<packet.count:
      let tick = int(packet.tick) + int(packet.span) * i div max(packet.count - 1, 1)
      doAssert packet.readings[i] == reading(band, (tick - MICROS_AWAKE) div MICROS_READING),
        "Reading should be one that stand-in counted; got other at `" & $tick & "` of `" & name &
        "`."
  let again = recording.arrivals.len - came.len
  doAssert again <= repeats * REWIND and came.largest.val <= 1 + repeats,
    "Packet should come twice after lost link or late ask alone; got `" & $again & "` that did."
  let took = float(recording.arrivals[^1].at - recording.arrivals[0].at) / 1e6
  doAssert abs(took - float(seconds)) < 2.0,
    "Arrivals should span `" & $seconds & "` s; got `" & $took & "`."
  echo "Held ", checked, " readings of saved recording to those that stand-ins counted, with ",
      again, " packets that came again."


when isMainModule: main()

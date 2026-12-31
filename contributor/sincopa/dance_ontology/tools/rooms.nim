## Find where phone was all through its recording, off its films and its motion chip.
##
##   Usage: `nim r tools/rooms.nim <file.bands> <file.session>`, from this project.
##     It reads recording and films that stand beside it, and writes session that holds each of its
##         sources, and path of its camera.
##   It judges path itself, by what `capture/verdicts.nim` measures, and says each figure.
##     Path that does not hold is left out of session, and tool ends with 1.
##   Films are read by `ffmpeg`, since decoder is external concern (Article II.8).
##     They are read at half size: whole size took four times as long, and path came out same
##         within 0.5 cm on first real recording.
##   Recording of 30 s with 24 s of film took some 60 s on one core, 2026-12-31.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, osproc, strformat, strutils]
from std/streams import readData

import ../capture/surveys


const SIZE: Size = (960, 540)  ## Read pictures at this size.


proc named(folder, file: string): string =
  ## Find file of recording in folder, also where somebody put words before its name or joined
  ##     its words by `_`, as page that takes files does.
  let plain = file.replace(' ', '_')
  for path in walkFiles(folder / "*"):
    if path.extractFilename.replace(' ', '_').endsWith(plain): return path
  quit &"No file `{file}` stands beside recording in `{folder}`."


proc read(survey: var Survey; film: int; path: string) =
  ## Give pictures of film to survey, each as it comes out of decoder.
  let decoder = startProcess("ffmpeg", args = [
    "-v", "error", "-noautorotate", "-i", path, "-vf",
    &"scale={SIZE.width}:{SIZE.height}:flags=area", "-f", "rawvideo", "-pix_fmt", "gray",
    "-fps_mode", "passthrough", "-"], options = {poUsePath})
  defer: decoder.close
  while true:
    var grey = Grey(
      width: SIZE.width, height: SIZE.height, cells: newSeq[uint8](SIZE.width * SIZE.height))
    let count = decoder.outputStream.readData(addr grey.cells[0], grey.cells.len)
    if count < grey.cells.len: break
    if not survey.isDone and survey.wants.film == film: survey.add grey
  let code = decoder.waitForExit
  if code != 0: quit &"Film `{path}` should decode; `ffmpeg` ended with `{code}`."


proc main(): int =
  ## Read recording, find path, judge it, and write session.
  if paramCount() != 2: quit "Usage: rooms <file.bands> <file.session>", 2
  let
    file = readFile(paramStr(1))
    (recording, fault, refused) = file.toOpenArrayByte(0, file.high).readRecording
  if fault != Fault.None: echo &"Recording ends early: `{fault}`."
  if refused > 0: echo &"Recording holds `{refused}` pieces that no recorder writes."
  var survey = recording.initSurvey(SIZE)
  if survey.takes.len == 0 or survey.felt.isEmpty:
    echo "Recording has no film with its lens, or phone felt nothing, so no path is found."
    writeFile(paramStr(2), recording.toSession)
    return 1
  for film, one in recording.films: survey.read(film, named(paramStr(1).parentDir, one.file))
  let solution = survey.solved

  # Say each figure beside its bound.
  for measure in Measure:
    let
      value = solution.verdict[measure]
      told = if value.isSome: &"{value.get:.4f}" else: "none"
      word = if solution.verdict.isHeld(measure): "holds" else: "breaks"
    echo &"{measure}: {told} {word} bound of {BOUNDS[measure]:.4f}"
  let is_held = solution.verdict.isHeld
  echo &"Path {(if is_held: \"holds\" else: \"does not hold\")}: {solution.room.moments.len} " &
    &"moments, {solution.room.marks.len} marks."
  writeFile(paramStr(2), recording.toSession(
    if is_held: some(survey.pathed(solution.room)) else: none(Stream[Stand, 3])))
  int(not is_held)


when isMainModule:
  quit main()

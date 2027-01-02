## Find where phone was all through its recording, off its films and its motion chip.
##
##   Usage: `nim r tools/rooms.nim <file.bands> <file.session>`, from this project.
##     It reads recording and films that stand beside it, and writes session that holds each of its
##         sources, and path of its camera.
##   It judges path itself, by what `capture/verdicts.nim` measures, and says each figure.
##     Path that does not hold is left out of session, and tool ends with 1.
##   Film that is missing, or that does not decode, is named and left out.
##   Films are read by `ffmpeg`, since decoder is external concern (Article II.8).
##     Decoder drops picture that is damaged, so `ffprobe` tells time of each one that is left.
##     They are read at half size: whole size took four times as long, and path came out same
##         within 0.5 cm on first real recording.
##   Recording of 30 s with 14 s of film took 19 s, 2027-01-01: one core solves, and decoder uses
##       more.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, osproc, strformat, strutils]
from std/streams import readData

import ../capture/surveys


const SIZE: Size = (960, 540)  ## Read pictures at this size.


proc named*(folder, file: string): Option[string] =
  ## Find file of recording in folder, also where somebody put words before its name or joined
  ##     its words by `_`, as page that takes files does.
  let plain = file.replace(' ', '_')
  for path in walkFiles(folder / "*"):
    if path.extractFilename.replace(' ', '_').endsWith(plain): return some(path)


proc times(path: string): seq[float] =
  ## Get seconds at which each picture of film stands that decoder can read.
  ##   Recorder writes first one at nought, so times stand where first one is damaged too.
  ##   Cost: film is decoded twice, since raw pictures carry no time. All cores share that.
  let told = execProcess("ffprobe", args = [
    "-v", "quiet", "-threads", "0", "-select_streams", "v:0", "-show_entries",
    "frame=best_effort_timestamp_time", "-of", "csv=p=0", path], options = {poUsePath})
  for line in told.splitLines:
    let number = line.strip(chars = {',', ' '})
    if number.len == 0: continue
    try: result.add number.parseFloat
    except ValueError: result.add NaN  # Time that nobody knows is no time of any picture.


proc read*(survey: var Survey; film: int; path: string) =
  ## Give pictures of film to survey, each as it comes out of decoder.
  ##   Decoder says nothing of damage, since pipe that nobody reads would fill and hold it up.
  let times = path.times
  var count_read = 0
  let decoder = startProcess("ffmpeg", args = [
    "-v", "quiet", "-nostdin", "-noautorotate", "-i", path, "-vf",
    &"scale={SIZE.width}:{SIZE.height}:flags=area", "-f", "rawvideo", "-pix_fmt", "gray",
    "-fps_mode", "passthrough", "-"], options = {poUsePath})
  defer: decoder.close
  while true:
    var grey = Grey(
      width: SIZE.width, height: SIZE.height, cells: newSeq[uint8](SIZE.width * SIZE.height))
    let count = decoder.outputStream.readData(addr grey.cells[0], grey.cells.len)
    if count < grey.cells.len: break
    if count_read < times.len: survey.add(film, times[count_read], grey)
    inc count_read
  let code = decoder.waitForExit
  if code != 0: echo &"Film `{path}` is damaged: `ffmpeg` ended with `{code}`."
  if count_read != times.len:
    echo &"Film `{path}` gave `{count_read}` pictures and `{times.len}` times, so path goes " &
      "without it."
    survey.leave film


func told*(height: Option[tuple[far, unsure: float]]): string =
  ## Say how high phone stood, or what person can do so that it is known.
  if height.isSome:
    return &"Phone stood {height.get.far:.2f} m over floor, give or take {height.get.unsure:.2f} m."
  "No floor is known. Films show too little of it, or phone moved too little to tell how large " &
    "room is. Move phone for some seconds as film begins, and lay it down then."


proc found*(source, target: string): int =
  ## Read recording, find path, judge it, and write session; give nought where path holds.
  for program in ["ffmpeg", "ffprobe"]:
    if program.findExe.len == 0: quit &"Films are read by `{program}`, which is not here.", 2
  let
    file = readFile(source)
    (recording, fault, refused) = file.toOpenArrayByte(0, file.high).readRecording
  if fault != Fault.None: echo &"Recording ends early: `{fault}`."
  if refused > 0: echo &"Recording holds `{refused}` pieces that no recorder writes."

  # Follow marks through each film that is here.
  var survey = recording.initSurvey(SIZE)
  if survey.passed > 0:
    echo &"Films are long, so last `{survey.passed}` pictures are left out."
  for film, one in recording.films:
    let path = named(source.parentDir, one.file)
    if path.isSome: survey.read(film, path.get)
    else: echo &"Film `{one.file}` does not stand beside recording, so path goes without it."
  survey.finish
  if survey.takes.len == 0 or survey.felt.isEmpty:
    echo "Recording has no film with its lens, or phone felt nothing, so no path is found."
    writeFile(target, recording.toSession)
    return 1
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
  if is_held: echo solution.height.told
  writeFile(target, recording.toSession(
    if is_held: some(survey.pathed(solution.room)) else: none(Stream[Stand, 3])))
  int(not is_held)


proc main() =
  ## Run tool on both files that person named.
  if paramCount() != 2: quit "Usage: rooms <file.bands> <file.session>", 2
  quit found(paramStr(1), paramStr(2))


when isMainModule:
  main()

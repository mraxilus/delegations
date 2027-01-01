discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on -d:release $options $file"
"""
## Drive command that finds path of phone through real films and real decoder.
##
##   `test_rooms.nim` hands pictures over itself. Here they stand in files, as app leaves them, so
##       names of files, times of pictures and end of command are held too.
##   Suite skips itself where `ffmpeg` is missing; runner installs it (`tools/build.nim`).
##   Damage is drawn: bytes in midst of film are turned over, as disk or cut link does.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, osproc, random, sequtils, streams, strutils, unittest]

import ./[chambers, tapes]
import ../capture/surveys
import ../tools/rooms as command


const
  SEED = 11
  BYTES_TURNED = 400  ## Turn over so many bytes of damaged film.
  NAMES = ["film 1.mp4", "film 2.mp4"]


proc write(greys: seq[Grey]; path: string; pace: int) =
  ## Write pictures into film, as large as phone films.
  let coder = startProcess("ffmpeg", args = [
    "-v", "quiet", "-y", "-f", "rawvideo", "-pix_fmt", "gray", "-s", $SIZE[0] & "x" & $SIZE[1],
    "-r", $pace, "-i", "-", "-vf", "scale=1920:1080", "-c:v", "mpeg4", "-q:v", "2",
    "-pix_fmt", "yuv420p", path], options = {poUsePath})
  for grey in greys: coder.inputStream.writeData(addr grey.cells[0], grey.cells.len)
  coder.inputStream.close
  doAssert coder.waitForExit == 0, "Film should be written."
  coder.close


suite "Internal: Films":
  let has_decoder = "ffmpeg".findExe.len > 0 and "ffprobe".findExe.len > 0
  var
    folder = getTempDir() / "dance_films_" & $getCurrentProcessId()
    chamber: Chamber
  if has_decoder:
    #  Lay recording and its films side by side; last film that it names is never there.
    createDir(folder)
    var rng = initRand(SEED)
    chamber = rng.filmed(rng.swayed, is_telling = true)
    for film, name in NAMES:
      chamber.recording.films[film].file = name
      var greys: seq[Grey]
      for i, picture in chamber.recording.pictures:
        if picture.film == film: greys.add chamber.pictures[i]
      greys.write folder / "night_" & name.replace(' ', '_'), 20
    chamber.recording.films.add Film(file: "film 3.mp4", turn: 90)
    writeFile(folder / "night.bands", chamber.recording.written.file)


  test "command writes path into session, though one film is missing":
    if not has_decoder: skip()
    else:
      check found(folder / "night.bands", folder / "night.session") == 0
      let
        file = readFile(folder / "night.session")
        session = file.toOpenArrayByte(0, file.high).readSession.session
      check toSeq(0..<session.len).anyIt(session[it].name == "path of camera")


  test "picture of decoder is found by its time in film":
    if not has_decoder: skip()
    else:
      var survey = chamber.recording.initSurvey((960, 540))
      for film, name in NAMES: survey.read(film, named(folder, name).get)
      survey.finish
      let wide = chamber.recording.shots.countIt(it.focal < 2'f32 and it.zoom >= 1'f32)
      check survey.takes.len == chamber.pictures.len - wide


  test "damaged film ends, and gives no more pictures than it holds":
    if not has_decoder: skip()
    else:
      var
        rng = initRand(SEED)
        bytes = readFile(named(folder, NAMES[1]).get)
      for _ in 1..BYTES_TURNED:
        let i = rng.rand(bytes.len div 8 .. 7 * bytes.len div 8)
        bytes[i] = char(uint8(bytes[i]) xor 0xff'u8)
      createDir(folder / "damaged")
      writeFile(folder / "damaged" / NAMES[1], bytes)
      var survey = chamber.recording.initSurvey((960, 540))
      survey.read(0, named(folder, NAMES[0]).get)
      survey.read(1, named(folder / "damaged", NAMES[1]).get)
      survey.finish
      check survey.takes.countIt(it.film == 0) > 0
      check survey.takes.len <= chamber.pictures.len


  test "recording with no film ends with one, and its session holds no path":
    if not has_decoder: skip()
    else:
      createDir(folder / "alone")
      copyFile(folder / "night.bands", folder / "alone" / "night.bands")
      check found(folder / "alone" / "night.bands", folder / "alone" / "night.session") == 1
      let
        file = readFile(folder / "alone" / "night.session")
        session = file.toOpenArrayByte(0, file.high).readSession.session
      check session.len > 0
      check toSeq(0..<session.len).allIt(session[it].name != "path of camera")

  test "command says how high phone stood, or what person can do so that it is known":
    check some((1.104, 0.021)).told == "Phone stood 1.10 m over floor, give or take 0.02 m."
    check "No floor is known" in none(tuple[far, unsure: float]).told

  if has_decoder: removeDir(folder)

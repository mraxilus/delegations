## Hold that build script gives wave of each recording, and never follows file that names another.
##   `ffmpeg` makes each recording here, so suite skips where machine lacks it; runner has it, since
##       `koch test` installs what `system` prints.
##   Model stays out, since subcommand `drive` fetches it and hears real speech through it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[
  math, monotimes, options, os, osproc, sequtils, strutils, tempfiles, times, unittest
]

import ../../src/tsicrepu
from ../../tools/build import
  ARCHIVE_LIBRARY, MODELS, Model, NAME_LIBRARY, SYMBOLS, VERSION_LIBRARY, chooseModels,
  commandAudio, commandLive, findArchive, findFiles, findNetwork, findRecogniser, findWave,
  removeCopies
from ../../tools/recordings import NAME_RECORDINGS, removeLeft
from ../../tools/speech import PACKAGES_LIBRARY


const  #  Fix recording that each test turns into other formats.
  RATE_FILE = 44_100  ## Fix rate of recording, which each format here can carry.
  SAMPLES_FILE = RATE_FILE  ## Count its samples, i.e. one second.
  PITCH = 440.0  ## Fix its pitch in Hz.
  LOSSLESS = ["a.aiff", "a.au", "a.caf", "a.flac", "a.w64"]
    ## Name file of each format that keeps samples; its ending says format to `ffmpeg`.
  LOSSY = ["a.m4a", "a.mka", "a.mp3", "a.ogg"]  ## Name file of each format that keeps sound alone.


func spell(number, count: int): string =
  ## Spell whole number in `count` bytes, lowest first.
  for i in 0..<count: result.add char((number shr (8 * i)) and 0xFF)


func spellTone(): string =
  ## Spell WAV file of one pitch, in samples of 16 bits.
  var samples = ""
  for i in 0..<SAMPLES_FILE:
    let sample = int(round(16_000 * sin(2 * PI * PITCH * float(i) / RATE_FILE)))
    samples.add spell(sample, 2)
  "RIFF" & spell(36 + samples.len, 4) & "WAVEfmt " & spell(16, 4) & spell(1, 2) & spell(1, 2) &
      spell(RATE_FILE, 4) & spell(2 * RATE_FILE, 4) & spell(2, 2) & spell(16, 2) & "data" &
      spell(samples.len, 4) & samples


proc convert(source, target: string; options: varargs[string]): bool =
  ## Make file of other format from recording, by ending of its name.
  let command = @["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", source] & @options & @[target]
  execCmdEx(command.quoteShellCommand).exitCode == 0

func loudness(wave: Wave): float = wave.levels[20..<80].sum / 60
  ## Give middle loudness of recording, past edges that lossy format smears.



suite "Internal: Build script":
  setup:
    let
      directory = createTempDir("tsicrepu", "")
      plain = directory / "plain.wav"
      heard = directory / "heard" / "heard.wav"
    plain.writeFile spellTone()
    let tone = plain.readFile.toWave

  teardown:
    removeDir(directory)


  test "What stopped run left goes, and that of running one stays":
    for (opening, ending) in {"": ".wav", "measured-": "", "part-": ""}:
      checkpoint opening & ending
      let
        own = directory / (opening & $getCurrentProcessId() & ending)
        left = directory / (opening & $int32.high & ending)  # No process gets so high number.
        other = directory / (opening & "other" & ending)  # Names no process.
      for path in [own, left, other]: writeFile(path, "")
      removeLeft(directory, opening, ending)
      check own.fileExists and other.fileExists
      check not left.fileExists
      # Folder goes with what it holds.
      createDir(left)
      writeFile(left / "trial.onnx", "")
      removeLeft(directory, opening, ending)
      check not left.dirExists
    check plain.fileExists


  test "Copy of recording that stopped run left goes, also one of version before folders":
    let
      copies = directory / "copies"
      own = copies / $getCurrentProcessId() / "0.wav"
      left = copies / $int32.high  # No process gets so high number.
    for path in [own, left / "1.wav", left & ".wav"]:
      createDir(path.parentDir)
      writeFile(path, "")
    removeCopies(copies)
    check own.fileExists
    check not left.dirExists
    check not fileExists(left & ".wav")


  test "WAV of plain samples is heard as it stands":
    check plain.findWave(heard) == some(plain)
    check not heard.fileExists


  test "Recording of each other format becomes WAV with same sound":
    if findExe("ffmpeg") == "": skip()  # Nothing else here turns one format into other.
    else:
      for name in LOSSLESS:
        checkpoint name
        check plain.convert(directory / name)
        check findWave(directory / name, heard) == some(heard)
        check heard.readFile.toWave.samples == tone.samples
      for name in LOSSY:
        checkpoint name
        check plain.convert(directory / name)
        check findWave(directory / name, heard) == some(heard)
        check abs(heard.readFile.toWave.loudness - tone.loudness) < 1


  test "WAV of coding that library does not read goes through `ffmpeg` too":
    if findExe("ffmpeg") == "": skip()  # Nothing else here turns one format into other.
    else:
      for coding in ["pcm_mulaw", "pcm_alaw", "adpcm_ms"]:
        checkpoint coding
        check plain.convert(directory / "coded.wav", "-c:a", coding)
        check findWave(directory / "coded.wav", heard) == some(heard)
        check abs(heard.readFile.toWave.loudness - tone.loudness) < 1


  test "Sample of 24 bits keeps each of its bits":
    if findExe("ffmpeg") == "": skip()  # Nothing else here turns one format into other.
    else:
      let (fine, packed) = (directory / "fine.wav", directory / "fine.flac")
      check plain.convert(fine, "-c:a", "pcm_s24le", "-af", "volume=0.3")
      check fine.convert(packed)
      check packed.findWave(heard) == some(heard)
      check heard.readFile.toWave.samples == fine.readFile.toWave.samples


  test "File that names other files is refused, whatever its name says":
    if findExe("ffmpeg") == "": skip()  # Nothing else here makes such files.
    else:
      for (kind, name) in {"dash": "talk.mpd", "hls": "talk.m3u8"}:
        checkpoint kind
        check plain.convert(directory / name, "-c:a", "aac", "-f", kind)
        for disguise in [name, "talk.ogg", "talk.wav"]:
          if disguise != name: copyFile(directory / name, directory / disguise)
          check findWave(directory / disguise, heard).isNone
          check not heard.fileExists


  test "File that holds no recording gives none, and leaves nothing behind":
    for (name, content) in {"empty.ogg": "", "short.wav": "RIFF", "text.ogg": "coi rodo"}:
      checkpoint name
      writeFile(directory / name, content)
      check findWave(directory / name, heard).isNone
      check not heard.fileExists
    check findWave(directory / "missing.ogg", heard).isNone
    check directory.findWave(heard).isNone


  test "Archive of recordings whose bytes are others is refused":
    # Folder that caller names is where no store has checked it.
    let folder = getEnv("TSICREPU_ASSETS")
    putEnv("TSICREPU_ASSETS", directory)
    defer: putEnv("TSICREPU_ASSETS", folder)
    check findArchive().isNone
    writeFile(directory / NAME_RECORDINGS & ".tar", "coi rodo")
    check findArchive().isNone


  test "Folder that caller names serves each package of trainer, and is refused where it lacks one":
    # Folder with none of them leaves all to store, which no suite asks, since it can fetch 93 MB.
    let folder = getEnv("TSICREPU_ASSETS")
    putEnv("TSICREPU_ASSETS", directory)
    defer: putEnv("TSICREPU_ASSETS", folder)
    for name in PACKAGES_LIBRARY[1..^1]: writeFile(directory / name, "")
    check PACKAGES_LIBRARY.findFiles(should_fall_back = true).len == 0
    writeFile(directory / PACKAGES_LIBRARY[0], "")
    let paths = PACKAGES_LIBRARY.findFiles(should_fall_back = true)
    check paths.len == PACKAGES_LIBRARY.len
    for i, path in paths: check path == directory / PACKAGES_LIBRARY[i]


  test "Library on trial never serves in place of another one":
    # Both archives carry one name, as release does and build of one that somebody tries.
    let
      folder = getEnv("TSICREPU_ASSETS")
      library = directory / NAME_LIBRARY / "lib" / ("libonnxruntime.so." & VERSION_LIBRARY)
    putEnv("TSICREPU_ASSETS", directory)
    defer: putEnv("TSICREPU_ASSETS", folder)
    var unpacked, joined: seq[string]
    defer:  # Leave neither library nor model of test behind.
      for path in unpacked: removeDir(path)
      for path in joined: removeFile(path)
    createDir(library.parentDir)
    for name in [ARCHIVE_LIBRARY, SYMBOLS]: writeFile(directory / name, "")
    for model in Model: writeFile(directory / MODELS[model], $model)
    for content in ["first", "second", "first"]:
      checkpoint content
      writeFile(library, content)
      let command = ["tar", "-czf", directory / ARCHIVE_LIBRARY, "-C", directory, NAME_LIBRARY]
      check execCmd(command.quoteShellCommand) == 0
      let paths = findRecogniser()
      check paths.len == 3 and paths[0].readFile == content
      check paths[1].readFile.startsWith($Model.Taught)
      check findNetwork() == @[paths[0], directory / MODELS[Model.Taught], directory / SYMBOLS]
      let published = findRecogniser(Model.Published)
      check published[1].readFile.startsWith($Model.Published)
      joined.add [paths[1], published[1]]
      unpacked.add paths[0].parentDir.parentDir


  test "Published model teaches each course, and taught one learns where speaker reads":
    check chooseModels(has_readings = false) == (Model.Published, Model.Published)
    check chooseModels(has_readings = true) == (Model.Published, Model.Taught)


  test "Folder that caller names serves model that is asked for, and no other in its place":
    let folder = getEnv("TSICREPU_ASSETS")
    putEnv("TSICREPU_ASSETS", directory)
    defer: putEnv("TSICREPU_ASSETS", folder)
    for model in Model:
      for other in Model: removeFile(directory / MODELS[other])
      for name in [ARCHIVE_LIBRARY, MODELS[model], SYMBOLS]: writeFile(directory / name, "")
      for asked in Model:
        checkpoint $asked & " of folder with " & $model
        let served = [MODELS[asked], SYMBOLS].findFiles.mapIt(it.lastPathPart)
        check served == (if asked == model: @[MODELS[model], SYMBOLS] else: @[])


  test "Recording is played at its own pace, as live samples":
    if findExe("ffmpeg") == "": skip()  # Nothing else here plays recording.
    else:
      check plain.convert(directory / "tone.ogg")
      let
        start = getMonoTime()
        (output, code) = execCmdEx(some(directory / "tone.ogg").commandAudio)
        wave = Wave(samples: output.toSamples)
      check code == 0
      check abs(wave.samples.len - RATE) < RATE div 20  # Recording lasts one second.
      check abs(wave.loudness - tone.loudness) < 1
      check inMilliseconds(getMonoTime() - start) > 300  # Speed is what this holds.


  test "Recording that names other files, or none, gives no live samples":
    if findExe("ffmpeg") == "": skip()  # Nothing else here plays recording.
    else:
      check plain.convert(directory / "talk.mpd", "-c:a", "aac", "-f", "dash")
      copyFile(directory / "talk.mpd", directory / "talk.ogg")
      for name in ["talk.mpd", "talk.ogg", "missing.ogg"]:
        checkpoint name
        check execCmdEx(some(directory / name).commandAudio & " 2>/dev/null").exitCode != 0


  test "Live listening ends well once interrupted, and says what failed else":
    # Audio interrupts its own session, as keyboard does, and then fails, as `ffmpeg` does.
    #   Listener ignores interrupt, as `app/live.nim` does, and hears all that came before it.
    #   Audio waits for file that listener makes, so interrupt never comes before listener is ready.
    #   Shell between is that of `execCmd`, which interrupt would stop.
    let
      path = directory / "ready"
      path_stopped = directory / "stopped"
      (ready, stopped) = (quoteShell(path), quoteShell(path_stopped))
      interrupted = quoteShellCommand(
        [
          "bash", "-c",
          "trap 'touch " & stopped & "; exit 255' INT; echo heard; until [ -e " & ready &
          " ]; do :; done; kill -INT 0",
        ]
      )
      listener = quoteShellCommand(["bash", "-c", "trap '' INT; touch " & ready & "; cat; exit $0"])
    for (audio, code, code_live, text) in [
      (interrupted, 0, 0, "heard"), ("echo heard", 0, 0, "heard"), ("exit 254", 0, 1, ""),
      (interrupted, 1, 1, "heard"), ("echo heard", 1, 1, "heard"), ("exit 254", 1, 1, ""),
      ("echo heard", 139, 1, "heard"),
    ]:
      checkpoint $(audio, code)
      removeFile(path)
      removeFile(path_stopped)
      let
        command = commandLive(audio, listener & " " & $code)
        (output, code_got) = execCmdEx(
          quoteShellCommand(["setsid", "--wait", "sh", "-c", "--", command]))
      check output.strip == text
      check code_got == code_live
      check path_stopped.fileExists == (audio == interrupted)

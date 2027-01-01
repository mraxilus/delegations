## Answer every subcommand of project: `nim r tools/build.nim <command>`, from its directory.
##
##   |---------------|----------------------------------------------------------------------|
##   | Command       | Effect                                                               |
##   |---------------|----------------------------------------------------------------------|
##   | listen <file> | fetch model and library, unpack library under `build/recogniser/`,   |
##   |               | and print syllables of one recording in NIF, with their text on      |
##   |               | error stream (`app/listen.nim`)                                      |
##   | live          | print syllables of microphone so, each as it settles, until          |
##   |               | interrupt from keyboard (`app/live.nim`)                             |
##   | live <file>   | print syllables of recording so, played at its own pace              |
##   | page          | build page that shows how speech becomes text into `build/page/`,    |
##   |               | which hears in browser (`tools/page.nim`)                            |
##   | pack          | build archive of recordings that test hearing, for release that      |
##   |               | serves them (`tools/recordings.nim`)                                 |
##   | drive         | hear archive of recordings through model, and hold how many sounds   |
##   |               | come out right (`tests/measured/hear_recordings.nim`); check         |
##   |               | network that learns (`tests/measured/teach_network.nim`); build      |
##   |               | page, run its suite, hold what its acts cost, and collect what it    |
##   |               | draws in Chromium (`tools/page.nim`)                                 |
##   | recount       | build page, and write what its acts cost to `tests/costs_page.nim`,  |
##   |               | where change of cost is meant (`tools/page.nim`)                     |
##   | passage       | print passage to read aloud, with place and meaning of each sentence |
##   |               | (`app/print_passage.nim`)                                            |
##   | score <file>  | hear one reading of passage through published model, then through    |
##   |               | taught one, and print what became of each pair of sounds             |
##   |               | (`tests/measured/hear_passage.nim`)                                  |
##   | judge <file>  | name each sentence to read again in reading of passage, or of one    |
##   | [<best>       | sentence of it, with what was heard (`app/judge.nim`); keep best of  |
##   | [<words>…]]   | each word that was said again, and write reading so to file `best`;  |
##   |               | each later file holds few words that were read again alone, which    |
##   |               | take place of same words of reading where they are better            |
##   | stress        | teach part of model that tells stress from voices whose stress is    |
##   |               | known, and write it to `app/teaching/stress.txtpb`                   |
##   | teach <steps> | prepare open speech and synthetic voices, teach model so many steps, |
##   | <file>        | and write taught model to file (`tools/speech.nim`); readings of     |
##   | [<reading>…]  | passage by one speaker, oldest first, teach that voice most          |
##   | system        | print packages subcommands need, one per line                        |
##   |---------------|----------------------------------------------------------------------|
##   Exit: 0 done, 1 command failed, 2 usage error.
##
##   Taught model hears and judges, i.e. published one that subcommand `teach` taught (#919D16).
##     Published one stays pinned: `score` compares readings by it, and `teach` starts there.
##     Each one hears with part behind it that tells stress (`tools/parts.nim`).
##   Files come from store of repository, which `koch fetch-assets` serves and checks.
##     Folder that `TSICREPU_ASSETS` names serves them instead, by same names.
##       So machine with no network can hear, and model can be tried before store has it.
##       Folder with no package of library that teaches leaves these to store.
##   Recording is WAV of plain samples, or any of `FORMATS`, which `ffmpeg` turns into it (#919D3).
##   Build script imports no package, since `koch list-packages` runs it before Atlas restores any.
##     So `page`, `recount` and part of `drive` run as own program.
##   Cost: it runs from project directory, since every path here is relative to it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, os, osproc, sequtils, strutils]

import ./[parts, recordings, speech]


type Model* {.pure.} = enum  ## Define models that hear.
  Taught  ## Hold published one that subcommand `teach` taught, which hears best.
  Published  ## Hold one that never changes, so readings scored by same code compare.


const  #  Fix usage, files that recogniser needs, and packages of subcommands.
  USAGE = "Usage: nim r tools/build.nim " &
      "<listen <file>|live [<file>]|page|pack|drive|recount|passage|score <file>|" &
      "judge <file> [<best> [<words>...]]|stress|teach <steps> <file> [<reading>...]|system>\n"
    ## Hold text printed on usage error.
  PATH_KOCH* = "../../../koch.nim"
    ## Name checker of repository, which serves its store and names its pages.
  VARIABLE_ASSETS = "TSICREPU_ASSETS"  ## Name variable that gives folder of files.
  DIRECTORY_COPIES = "build" / "heard"  ## Name folder of copies that hearing makes.
  PATH_LIVE = "build" / "live"  ## Name program that listens live, built before audio starts.
  DIRECTORY_RECOGNISER* = "build" / "recogniser"
    ## Name folder where library is unpacked, and where each model stands with its part of stress.
  VERSION_LIBRARY* = "1.32.0"  ## Fix release of ONNX Runtime.
  NAME_LIBRARY* = "onnxruntime-linux-x64-" & VERSION_LIBRARY  ## Name folder inside archive.
  ARCHIVE_RECORDINGS = NAME_RECORDINGS & ".tar"  ## Name archive of recordings, as store does.
  ARCHIVE_LIBRARY* = NAME_LIBRARY & ".tgz"  ## Name archive of library, as store does.
  MODELS*: array[Model, string] = [
    Model.Taught: "tsicrepu-model-1.0.0.fp16.onnx",
    Model.Published: "zipa-small-crctc-500k.fp16.onnx",
  ]
    ## Name file of each model, as store does.
  SYMBOLS* = "zipa-small-crctc-500k.tokens.txt"
    ## Name list of symbols, which both models share, as store does.
  COMMAND_PAGE = "nim r --hints:off tools/page.nim "
    ## Hold how program of page runs, before name of its command.
  FORMATS =
      "aac,ac3,aiff,amr,ape,asf,au,avi,caf,flac,flv,matroska,mov,mp3,mpeg,mpegts,ogg,tta,voc,w64," &
      "wav,wv"
    ## List formats that `ffmpeg` may read, by its names, each of which holds its audio in one file.
    ##   Playlist and manifest stay out, since `ffmpeg` opens each address that they name.
    ##     Its own list of protocols does not stop that: DASH manifest reached network past it.
  CODINGS_PLAIN = ["\x01\0", "\x03\0"]  ## List codings that library reads: whole and floating.
  READING = [
    "ffmpeg", "-nostdin", "-v", "error", "-y", "-format_whitelist", FORMATS, "-protocol_whitelist",
    "file",
  ]
    ## Hold how `ffmpeg` reads recording, which each subcommand takes before name of file.
  SYSTEM = [
    ("bash", "tells whether `ffmpeg` failed or was stopped, where its audio goes to listener; " &
        "tells whether `protoc` failed, where its bytes go to `cat`"),
    ("coreutils", "`sha256sum` checks each recording that archive takes, and archive itself"),
    ("curl", "fetches each recording that archive takes; posts for false Chromium of `test_drive`"),
    ("ffmpeg", "turns recording of any other format into WAV, and hears microphone"),
    ("g++", "builds each program that calls library that gives slopes"),
    ("gzip", "`tar` reads archive of library through it"),
    ("libbrotli1", "`koch drive` reads `woff2` font face of page through it"),
    ("protobuf-compiler", "`protoc` turns part of model that tells stress from text into bytes"),
    ("tar", "unpacks library that runs model and recordings, and writes archive of these"),
    ("unzip", "unpacks packages of library that gives slopes, and Chromium that `drive` runs"),
    ("util-linux", "`setsid` gives test of live listening session that it may interrupt"),
    ("zstd", "`tar` reads files of each such package through it"),
  ]
    ## Hold packages subcommands need, each with reason (Article II.8); `system` prints names alone.


proc findFiles*(files: openArray[string]; should_fall_back = false): seq[string] =
  ## Give path of each file, from folder caller names, else from store; empty where neither.
  ##   Folder that lacks one is refused, since other model would then serve with no word of it.
  ##     Where it should fall back, folder with none of them leaves all to store, and says so.
  let folder = getEnv(VARIABLE_ASSETS)
  if folder.len > 0 and (not should_fall_back or files.anyIt(fileExists(folder / it))):
    for file in files:
      if not fileExists(folder / file):
        stderr.writeLine "Folder of `" & VARIABLE_ASSETS & "` should hold `" & file & "`; got `" &
            folder & "`."
        return @[]
      result.add folder / file
    return
  if folder.len > 0:
    stderr.writeLine "Store serves `" & files[0] & "` and those beside it, since folder of `" &
        VARIABLE_ASSETS & "` holds none; got `" & folder & "`."
  let (output, code) = execCmdEx(
    "nim r --hints:off --warnings:off " & quoteShell(PATH_KOCH) & " fetch-assets " &
    files.quoteShellCommand
  )
  if code != 0:
    stderr.writeLine "Store should serve each file; got exit `" & $code & "`: `" & output.strip &
        "`."
    return @[]
  # Koch may say more beside paths, so only lines that name files count.
  for line in output.splitLines:
    if line.fileExists: result.add line
  if result.len != files.len:
    stderr.writeLine "Store should print path of each file; got `" & output.strip & "`."
    return @[]


proc findWave*(file, path: string): Option[string] =
  ## Give path of WAV file with audio of `file`: itself, or `path`, which `ffmpeg` writes.
  ##   None on failure, which leaves nothing at `path`.
  ##   WAV of coding that library does not read goes through `ffmpeg` too.
  if not file.fileExists:
    stderr.writeLine "Recording should stand at `" & file & "`."
    return
  var
    head: array[22, char]
    source: File
  if not source.open(file):
    stderr.writeLine "Recording should be readable; got `" & file & "`."
    return
  let count = source.readChars(head)
  source.close
  if count == head.len and head[0..3] == "RIFF" and head[8..15] == "WAVEfmt " and
      head[20..21].join in CODINGS_PLAIN:
    return some(file)

  # Write samples of 32 bits in floating point, which keep all that 24 bits hold.
  createDir(path.parentDir)
  let command = @READING & @["-i", "file:" & file, "-map", "0:a:0", "-c:a", "pcm_f32le", "-f",
      "wav", path]
  if execCmd(command.quoteShellCommand) == 0: return some(path)
  removeFile(path)


proc findNetwork*(model: Model = Model.Taught): seq[string] =
  ## Give path of library, of model as store holds it, and of its symbols; empty on failure.
  let paths = findFiles([ARCHIVE_LIBRARY, MODELS[model], SYMBOLS])
  if paths.len == 0: return

  # Unpack library beside its place, then move it, so stopped run leaves no part of it there.
  #   Folder names digest of archive, so library on trial never serves in place of pinned one.
  let directory = DIRECTORY_RECOGNISER / (NAME_LIBRARY & "-" & paths[0].digest)
  if not directory.dirExists:
    let part = DIRECTORY_RECOGNISER / ("part-" & $getCurrentProcessId())  # Two runs share none.
    removeDir(part)
    createDir(part)
    if execCmd("tar -xzf " & quoteShell(paths[0]) & " -C " & quoteShell(part)) != 0: return
    moveDir(part / NAME_LIBRARY, directory)
    removeDir(part)
  let library = directory / "lib" / ("libonnxruntime.so." & VERSION_LIBRARY)
  @[library.absolutePath, paths[1], paths[2]]


proc findRecogniser*(model: Model = Model.Taught): seq[string] =
  ## Give path of library, of model that tells stress too, and of its symbols; empty on failure.
  result = model.findNetwork
  if result.len == 0: return
  let path = result[1].completeModel(DIRECTORY_RECOGNISER)
  if path.isNone: return @[]
  result[1] = path.get


proc removeCopies*(directory: string) =
  ## Remove copies of recordings that stopped runs left, since recording can be private.
  ##   Each run has folder of its own; before version 0.1.1, each copy was file beside others.
  for ending in ["", ".wav"]: removeLeft(directory, ending = ending)


proc hear(
  program, file: string; models: openArray[Model]; outputs: seq[string] = @[];
  others: seq[string] = @[]
): int =
  ## Run program that hears one recording through each model, and give exit code of what failed.
  ##   Program writes each of `outputs`, and hears each of `others` too.
  ##   Where two hear, name of each stands before what it heard.
  removeCopies(DIRECTORY_COPIES)
  let recognisers = models.mapIt(it.findRecogniser)
  if recognisers.anyIt(it.len == 0): return 1
  let copies = DIRECTORY_COPIES / $getCurrentProcessId()  # Two runs share no folder.
  defer: removeDir(copies)
  var waves: seq[string]
  for i, recording in file & others:
    let wave = recording.findWave(copies / ($i & ".wav"))
    if wave.isNone: return 1
    waves.add wave.get
  for i, recogniser in recognisers:
    if models.len > 1: echo MODELS[models[i]]
    result = execCmd("nim r --hints:off -d:release " & program & " " &
      (recogniser & waves[0] & outputs & waves[1..^1]).quoteShellCommand)
    if result != 0: return


func commandAudio*(file = none(string)): string =
  ## Spell command that gives samples `app/live.nim` reads, from microphone or from `file`.
  ##   Recording comes at its own pace, as microphone would give it.
  ##   PulseAudio names microphone, and PipeWire can take its place.
  ##     It gives pieces of 40 ms, since by its own choice syllables came 1.4 s apart.
  let source =
    if file.isSome: @READING & @["-re", "-i", "file:" & file.get, "-map", "0:a:0"]
    else: @["ffmpeg", "-nostdin", "-v", "error", "-f", "pulse", "-sample_rate", "16000",
      "-channels", "1", "-fragment_size", "1280", "-i", "default"]
  quoteShellCommand(
    source & @["-ac", "1", "-ar", "16000", "-flush_packets", "1", "-f", "s16le", "-"]
  )


func commandLive*(audio, listener: string): string =
  ## Spell command that gives audio to listener, and exits as `Exit` of header says.
  ##   Interrupt from keyboard is how microphone stops, so what it does to audio is no failure.
  ##     `ffmpeg` exits with 255 then, as it can where it fails.
  ##   Shell of `execCmd` gives its place to `bash`, since interrupt would stop that shell.
  "exec bash -c " & quoteShell(
    "stopped=; trap 'stopped=yes' INT; " & audio & " | " & listener &
    "; codes=(${PIPESTATUS[@]}); [ ${codes[1]} = 0 ] && { [ $stopped ] || [ ${codes[0]} = 0 ]; }"
  )


proc live(file: Option[string]): int =
  ## Run live listener on microphone or on recording, and give exit code of what failed.
  if file.isSome and not file.get.fileExists:
    stderr.writeLine "Recording should stand at `" & file.get & "`."
    return 1
  let recogniser = findRecogniser()
  if recogniser.len == 0: return 1
  if execCmd("nim c --hints:off -d:release -o:" & quoteShell(PATH_LIVE) & " app/live.nim") != 0:
    return 1
  execCmd(commandLive(file.commandAudio, (@[PATH_LIVE] & recogniser).quoteShellCommand))


proc findLibrary*(): string =
  ## Give folder of library that gives slopes; empty on failure.
  ##   Folder that `TSICREPU_ASSETS` names has no check of digest, so other library can be on trial.
  let packages = findFiles(PACKAGES_LIBRARY, should_fall_back = true)
  if packages.len > 0: result = packages.unpackLibrary


proc findArchive*(): Option[string] =
  ## Give path of archive of recordings; none where nobody serves it, or its bytes are others.
  ##   Store checks digest too, but folder that `TSICREPU_ASSETS` names has no such check.
  ##     Counts speak of these bytes alone, while library and model may be other ones on trial.
  let archives = findFiles([ARCHIVE_RECORDINGS])
  if archives.len == 0: return
  let digest_got = archives[0].digest
  if digest_got != DIGEST_RECORDINGS:
    stderr.writeLine "Archive should have digest `" & DIGEST_RECORDINGS & "`; got `" & digest_got &
        "`."
    return
  some(archives[0])


proc machine(): string =
  ## Name what can move count with no commit: processor, and release of `ffmpeg`.
  ##   ONNX Runtime and `ffmpeg` pick their code by processor.
  ##   Store pins ONNX Runtime by its digest, while `ffmpeg` is package of machine.
  let path = "/proc/cpuinfo"
  var processor = "unknown"
  if path.fileExists:
    for line in path.lines:
      if line.startsWith("model name"):
        processor = line.split(':', maxsplit = 1)[^1].strip
        break
  "Processor is `" & processor & "`, and decoder is `" &
      execCmdEx("ffmpeg -version").output.splitLines[0] & "`."


proc driveModels(): int =
  ## Measure how well model hears each recording of archive, and check network that learns.
  ##   Both run at once, since neither reads what other writes, so their lines mix.
  ##   Exit code tells whether either one failed.
  ##   Recordings are unpacked and turned into WAV on each run, so none is older than its archive.
  let (recogniser, network) = (findRecogniser(), findNetwork())
  if recogniser.len == 0 or network.len == 0: return 1
  let archive = findArchive()
  if archive.isNone: return 1
  let library = findLibrary()
  if library.len == 0: return 1
  let folder = "build" / ("measured-" & $getCurrentProcessId())  # Two runs share none.
  removeLeft("build", "measured-")
  removeDir(folder)
  createDir(folder)
  defer: removeDir(folder)
  let command = ["tar", "-xf", archive.get, "-C", folder]
  if execCmd(command.quoteShellCommand) != 0: return 1
  let directory = folder / NAME_RECORDINGS

  # Turn each recording into WAV, then hear them while network is checked.
  echo machine()
  for recording in RECORDINGS:
    let path = directory / recording.file
    if path.findWave(path & ".wav").isNone: return 1
  let
    hearing = "nim r --hints:off -d:release tests/measured/hear_recordings.nim " &
        (recogniser & directory).quoteShellCommand
    learning = recogniser.commandNetwork(network[1], library, folder / "trial.onnx")
  ord(execProcesses([hearing, learning], n = 2) != 0)


proc drive(): int =
  ## Measure models, then drive page, and tell whether either one failed.
  ##   One after other, since page hears in real time, which work beside it would slow.
  let code = driveModels()
  if execCmd(COMMAND_PAGE & "drive") != 0: 1 else: code


func chooseModels*(has_readings: bool): tuple[teacher, learner: Model] =
  ## Give model whose chances teach, and model that learns.
  ##   Course of speaker starts from taught one, which also judges readings.
  (Model.Published, if has_readings: Model.Taught else: Model.Published)


proc teachSpeaker(steps, file: string; readings: seq[string]): int =
  ## Run course, on readings of one speaker too where any is given, and give its exit code.
  ##   Readings stay where they stand, and each copy of them goes once course ends (#919D13).
  ##     Stopped run leaves copies, which next one removes first.
  removeDir(DIRECTORY_SPEAKER)
  defer: removeDir(DIRECTORY_SPEAKER)
  let
    models = chooseModels(readings.len > 0)
    (teacher, learner) = (models.teacher.findRecogniser, models.learner.findRecogniser)
    (published, network) = (models.teacher.findNetwork, models.learner.findNetwork)
  if @[teacher, learner, published, network].anyIt(it.len == 0): return 1
  let library = findLibrary()
  if library.len == 0: return 1
  var waves: seq[string]
  for i, reading in readings:
    let wave = reading.findWave(DIRECTORY_WAVES / ($i & ".wav"))
    if wave.isNone: return 1
    waves.add wave.get
  teach(teacher, learner, published[1], network[1], library, steps, file, waves)


proc main(): int =
  ## Dispatch command named as first argument.
  if paramCount() == 0:
    stderr.write USAGE
    return 2
  case paramStr(1)
  of "listen":
    if paramCount() == 2: return hear("app/listen.nim", paramStr(2), [Model.Taught])
    stderr.write USAGE
    2
  of "live":
    if paramCount() == 1: return live(none(string))
    if paramCount() == 2: return live(some(paramStr(2)))
    stderr.write USAGE
    2
  of "page":
    if paramCount() == 1: return execCmd(COMMAND_PAGE & "page")
    stderr.write USAGE
    2
  of "pack":
    if paramCount() == 1: return pack()
    stderr.write USAGE
    2
  of "drive":
    if paramCount() == 1: return drive()
    stderr.write USAGE
    2
  of "recount":
    if paramCount() == 1: return execCmd(COMMAND_PAGE & "recount")
    stderr.write USAGE
    2
  of "passage":
    if paramCount() == 1:
      return execCmd("nim r --hints:off app/print_passage.nim")
    stderr.write USAGE
    2
  of "score":
    if paramCount() == 2:
      return hear(
        "tests/measured/hear_passage.nim", paramStr(2), [Model.Published, Model.Taught]
      )
    stderr.write USAGE
    2
  of "judge":
    if paramCount() >= 2:
      let rest = commandLineParams()[2..^1]
      return hear(
        "app/judge.nim", paramStr(2), [Model.Taught], rest[0..<min(1, rest.len)],
        rest[min(1, rest.len)..^1]
      )
    stderr.write USAGE
    2
  of "stress":
    if paramCount() == 1:
      let network = findNetwork()
      return if network.len == 0: 1 else: network.teachStress(PATH_PART)
    stderr.write USAGE
    2
  of "teach":
    if paramCount() >= 3 and paramStr(2).len in 1..6 and paramStr(2).allCharsInSet(Digits):
      return teachSpeaker(paramStr(2), paramStr(3), commandLineParams()[3..^1])
    stderr.write USAGE
    2
  of "system":
    for (name, _) in SYSTEM: echo name
    0
  else:
    stderr.write USAGE
    2


when isMainModule:
  quit main()

## Run course that teaches published model to hear lojban live, from speech that `prepare` wrote.
##   `nim r tools/build.nim teach <steps> <file>` prepares speech, then runs this in release mode.
##   Course prints both losses as it goes, and those of held speech, which it never learns from.
##   File holds taught model in form of published one, so listener takes it in its place.
##     It is written at each check too, so stopped course leaves its last one.
##   Same seed draws same clips, but library adds numbers in order that its threads take.
##     So two runs differ in last digits of each weight.
##   Exit: 0 done, 1 file would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, random, sequtils, strformat, strutils, times]

import ../src/tsicrepu
import ../src/tsicrepu/recognisers
import ./teaching/[corpora, courses, networks, tensors]


const  #  Fix batches and checks of course.
  CLIPS_PEOPLE = 8  ## Fix clips of people in each step.
  CLIPS_VOICES = 4  ## Fix clips of voices in each step.
  STEPS_PRINT = 50  ## Fix steps between two lines of losses.
  STEPS_CHECK = 200  ## Fix steps between two checks on held speech.
  BATCHES_CHECK = 4  ## Fix batches of each check, which are same ones each time.
  JUDGED = 208..<250  ## Name frames of clip that live listener may judge.
    ##   Its window holds 4.16 s before them, and least audio after them is 0.12 s.
  THREADS_TEACH = 4  ## Fix threads of library.


proc main(): int =
  ## Run course on model that first arguments name, from folder of prepared speech.
  if paramCount() != 5 or paramStr(4).allIt(it in Digits).not:
    stderr.writeLine "Usage: teach <model> <symbols> <folder> <steps> <file>"
    return 2
  let
    (folder, path) = (paramStr(3), paramStr(5))
    count = paramStr(4).parseInt
  setThreads(THREADS_TEACH)
  var
    people, voices, people_held, voices_held: Corpora
    course: Course
    state = initRand(1)
  try:
    for file in walkFiles(folder / "people" / "*.binpb"): people.add file
    for file in walkFiles(folder / "voices" / "*.binpb"): voices.add file
    people_held.add folder / "held" / "people.binpb"
    voices_held.add folder / "held" / "voices.binpb"
    if 0 in [people.len, voices.len, people_held.len, voices_held.len]:
      raise newException(ValueError,
        "Folder should hold speech of each kind; got too little in `" & folder & "`.")
    course = initCourse(paramStr(1), paramStr(2).toPhones)
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1
  echo &"{people.len} speeches of people, {voices.len} of voices."

  # Draw held clips once, so each check hears same ones.
  let
    checks_people = newSeqWith(
      BATCHES_CHECK, newSeqWith(CLIPS_PEOPLE, people_held.drawPeople(false, state)))
    checks_voices = newSeqWith(
      BATCHES_CHECK, newSeqWith(CLIPS_VOICES, voices_held.drawVoices(false, state)))

  proc check(): string =
    ## Give losses of held speech with mean weights, and write model with those.
    course.swapMeans
    trackSlopes(false)
    var losses: array[2, float]
    for clips in checks_people:
      losses[0] += course.lossPeople(clips, JUDGED).number / BATCHES_CHECK
    for clips in checks_voices: losses[1] += course.lossVoices(clips).number / BATCHES_CHECK
    trackSlopes(true)
    course.network.write(path)
    course.swapMeans
    &"held: people {losses[0]:.4f}, voices {losses[1]:.4f}"

  echo "0 ", check()
  let start = epochTime()
  var
    losses: array[2, float]  # Adds losses since last line.
    steps = 0
  for step in 1..count:
    let
      loss_people = course.lossPeople(
        newSeqWith(CLIPS_PEOPLE, people.drawPeople(true, state)), JUDGED)
      loss_voices = course.lossVoices(newSeqWith(CLIPS_VOICES, voices.drawVoices(true, state)))
    trace(loss_people * (CLIPS_PEOPLE / (CLIPS_PEOPLE + CLIPS_VOICES)))
    trace(loss_voices * (CLIPS_VOICES / (CLIPS_PEOPLE + CLIPS_VOICES)))
    course.move(count)
    losses[0] += loss_people.number
    losses[1] += loss_voices.number
    inc steps
    let is_checked = step mod STEPS_CHECK == 0 or step == count
    if step mod STEPS_PRINT == 0 or is_checked:
      echo &"{step} after {epochTime()-start:.0f} s: people {losses[0]/float(steps):.4f}, voices " &
          &"{losses[1]/float(steps):.4f}", if is_checked: "; " & check() else: ""
      stdout.flushFile
      losses.reset
      steps = 0
  0


when isMainModule:
  quit main()

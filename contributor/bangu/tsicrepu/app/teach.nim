## Run course that teaches model to hear lojban live, from speech that `prepare` wrote.
##   `nim r tools/build.nim teach <steps> <file>` prepares speech, then runs this in release mode.
##   Course prints loss of each kind of speech, and those of held speech, which teaches nothing.
##   With readings of speaker, course serves that one voice, at cost of others (#919).
##     It starts from model that open speech taught, and never from published one.
##     Half of its clips are then of speaker, and file keeps weights that heard speaker best.
##     Reason: some minutes of one voice are learned by heart soon, and hearing then gets worse.
##   File holds taught model in form of published one, so listener takes it in its place.
##     It is written as course goes, so stopped course leaves its last one.
##   Same seed draws same clips, but library adds numbers in order that its threads take.
##     So two runs differ in last digits of each weight.
##   Exit: 0 done, 1 file would not open, 2 usage error.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, os, random, sequtils, strformat, strutils, times]

import ../src/tsicrepu
import ../src/tsicrepu/recognisers
import ./teaching/[corpora, courses, networks, tensors]


type  #  Define what teaches.
  Teacher {.pure.} = enum  ## Define kinds of speech, each by its folder.
    People = "people"
    Voices = "voices"
    Speaker = "speaker"

const  #  Fix batches and checks of course.
  CLIPS_OPEN: array[Teacher, int] = [8, 4, 0]
    ## Fix clips of each kind in one step, as trial of 2026-12-24 did.
  CLIPS_SPEAKER: array[Teacher, int] = [3, 3, 6]
    ## Fix them where speaker teaches too: half are of speaker, and rest is shared evenly.
  SHARE_OLDER = 0.5
    ## Fix weight of older reading of sentence beside next newer one (`PROVENANCE.md`, Teaching).
  STEPS_PRINT = 50  ## Fix steps between two lines of losses, so course of 1,200 prints 24.
  STEPS_CHECK: array[bool, int] = [200, 50]
    ## Fix steps between two checks on held speech.
    ##   More often where speaker teaches, since few minutes of voice are soon learned by heart.
  BATCHES_CHECK = 4
    ## Fix batches of each check, which are same ones each time, so losses can be compared.
  THREADS_TEACH = 4  ## Fix threads of library, as `THREADS_PREPARE` of `prepare.nim`.


proc draw(
  corpora: Corpora; teacher: Teacher; count: int; should_spoil: bool; state: var Rand
): seq[Clip] =
  ## Draw clips of one kind.
  for _ in 1..count:
    result.add case teacher
      of Teacher.People: corpora.drawPeople(should_spoil, state)
      of Teacher.Voices, Teacher.Speaker: corpora.drawVoices(should_spoil, state)


proc loss(course: var Course; teacher: Teacher; clips: seq[Clip]): Tensor =
  ## Give loss of clips of one kind.
  case teacher
  of Teacher.People: course.lossPeople(clips, FRAMES_JUDGED)
  of Teacher.Voices, Teacher.Speaker: course.lossVoices(clips)


func spell(losses: array[Teacher, float], clips: array[Teacher, int]): string =
  ## Spell loss of each kind that course has.
  for teacher in Teacher:
    if clips[teacher] == 0: continue
    if result.len > 0: result.add ", "
    result.add &"{teacher} {losses[teacher]:.4f}"


proc main(): int =
  ## Run course on model that first arguments name, from folder of prepared speech.
  if paramCount() notin 5..6 or paramStr(4).len notin 1..6 or
      not paramStr(4).allCharsInSet(Digits):
    stderr.writeLine "Usage: teach <model> <symbols> <folder> <steps> <file> [<folder of speaker>]"
    return 2
  let
    (folder, path) = (paramStr(3), paramStr(5))
    count = paramStr(4).parseInt
    has_speaker = paramCount() == 6
    clips = if has_speaker: CLIPS_SPEAKER else: CLIPS_OPEN
  setThreads(THREADS_TEACH)
  var
    taught, held: array[Teacher, Corpora]
    course: Course
    state = initRand(1)
  try:
    for teacher in [Teacher.People, Teacher.Voices]:
      for file in walkFiles(folder / $teacher / "*.binpb"): taught[teacher].add file
      held[teacher].add folder / "held" / ($teacher & ".binpb")
    if 0 in [Teacher.People, Teacher.Voices].mapIt(min(taught[it].len, held[it].len)):
      raise newException(ValueError,
        "Folder should hold speech of each kind; got too little in `" & folder & "`.")
    if has_speaker:
      var
        weight = 1.0
        age = 0
      while fileExists(paramStr(6) / ($age & ".binpb")):
        taught[Teacher.Speaker].add(paramStr(6) / ($age & ".binpb"), weight)
        weight *= SHARE_OLDER
        inc age
      held[Teacher.Speaker].add paramStr(6) / "held.binpb"
      if min(taught[Teacher.Speaker].len, held[Teacher.Speaker].len) == 0:
        raise newException(ValueError, "Speaker should have right readings; got none.")
    course = initCourse(paramStr(1), paramStr(2).readFile.toPhones)
  except IOError, OSError, ValueError:
    stderr.writeLine getCurrentExceptionMsg()
    return 1
  for teacher in Teacher:
    if clips[teacher] > 0: echo &"{teacher}: {taught[teacher].len} speeches."

  # Draw held clips once, so each check hears same ones.
  var checks: array[Teacher, seq[seq[Clip]]]
  for teacher in Teacher:
    if clips[teacher] > 0:
      checks[teacher] = newSeqWith(
        BATCHES_CHECK, held[teacher].draw(teacher, clips[teacher], false, state))
  var best = Inf  # Least loss of held speech of speaker so far.

  proc check(): string =
    ## Give losses of held speech with mean weights, and write model with those.
    ##   Where speaker teaches, only weights that hear held sentences better are written.
    course.swapMeans
    trackSlopes(false)
    var losses: array[Teacher, float]
    for teacher in Teacher:
      for batch in checks[teacher]:
        losses[teacher] += course.loss(teacher, batch).number / BATCHES_CHECK
    trackSlopes(true)
    let is_better = losses[Teacher.Speaker] < best
    if is_better: best = losses[Teacher.Speaker]
    if is_better or not has_speaker: course.network.write(path, is_of_speaker = has_speaker)
    course.swapMeans
    "held: " & losses.spell(clips) & (if has_speaker and is_better: ", kept" else: "")

  echo "0 ", check()
  let start = epochTime()
  var
    losses: array[Teacher, float]  # Adds losses since last line.
    steps = 0
  for step in 1..count:
    for teacher in Teacher:
      if clips[teacher] == 0: continue
      let loss = course.loss(teacher, taught[teacher].draw(teacher, clips[teacher], true, state))
      trace(loss * (clips[teacher] / clips.sum))
      losses[teacher] += loss.number
    course.move(count)
    inc steps
    let is_checked = step mod STEPS_CHECK[has_speaker] == 0 or step == count
    if step mod STEPS_PRINT == 0 or is_checked:
      for loss in losses.mitems: loss /= float(steps)
      echo &"{step} after {int(epochTime() - start)} s: ", losses.spell(clips),
        if is_checked: "; " & check() else: ""
      stdout.flushFile
      losses.reset
      steps = 0
  if course.skipped > 0: echo &"{course.skipped} steps moved nothing, for slope that is no number."
  0


when isMainModule:
  quit main()

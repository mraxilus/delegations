## Record every kept file of simulation in one pool.
##   Pool keeps rig viewer's stills and sweeps, and Reference's badges.
##   It keeps rig suite's answers and report's readings too.
##   Every job of four recordings is in one queue, slowest first.
##     Each result is kept as it comes, so restarted run asks only what has no result yet.
##
##   One queue: worker takes next job as it ends last one.
##     So no worker waits while another still holds several.
##     Each verb split its own jobs by worker, `k`, `k + cores` onward.
##       One worker then held rig 5.7 h where three ended at 3.1 to 3.8 h.
##       Modelled then took 3.0 h after it.
##       Estimated 2026-10-03 from job times of one run.
##   One run asks each question once (`walk.keepAnswers`).
##     Report walks every hold rig sweeps, so rig takes each walk report walked.
##     Rig and modelled stand same stills, so each reads what first job answered.
##   Slowest first (`SLOWEST`): last job to start is short, so every worker ends near same time.
##     Order is measured and goes stale as simulation changes.
##     Wrong order costs time and never changes answer.
##   Idle workers lend their cores (`walk.SPARE`).
##     As queue empties, search of its last jobs walks distances on cores others left.
##   Resumable: each result is written under its recording's stamp as it comes (`build/record/`).
##     Restart asks only jobs with no result, and directory goes once its kept file is written.
##     Artifact, never committed.
##     File is renamed into place, so worker stopped mid-write leaves no result.
##     Intended, since no law stops worker mid-write.
##   Same bytes: kept file is assembled from results in recording's own order.
##     So recording made in two parts is recording made in one (`suites/test_record.nim`).
##   Workers share plain values alone (`Task`): each lists jobs for itself.
##     One list of strings read by four threads raced on its counts.
##     Verb then died inside engine every other run.
##
##   Usage: record [rig] [modelled] [answers] [verdicts]   writes kept file of each
##                                    recording named, or of all four

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, atomics, cpuinfo, json, os, strformat, strutils, tables, times,
            typedthreads]

import ../simulation/[answers, readings, verdicts, walk]
import ./[modelled, rig, rig_recording]


type  #  Define recordings, jobs of one queue, and what answers one job.
  Recording* {.pure.} = enum  ## Define kept file one job belongs to.
    Rig, Modelled, Answers, Verdicts

  Task* = tuple[recording: Recording, index: int]
    ## Define one job, by its recording and its place in that recording's own list.

  Ask* = proc(task: Task): string {.gcsafe, nimcall.}
    ## Define how one job is answered as text: what its result file keeps.


const SLOWEST = ["rig D01", "modelled hc_la", "rig C01", "rig C02", "modelled hw_la_0",
                  "modelled pc_la", "modelled pw_la_0"]
  ## List jobs slowest first, by their times in full run of 2026-10-04 that set this order.
  ##   Times, four at once: rig D01 391 s, modelled hc_la 379 s, rig C01 365 s and C02 227 s.
  ##     Then modelled hw_la_0 152 s, modelled pc_la 88 s and pw_la_0 76 s.
  ##   Each still plans 32 paths on every core (`walk.planAhead`).
  ##     Modelled's planned questions find them kept.
  ##   C07 and C06 take C01 and C02 reflected (`walk.twinAnswering`).
  ##   D07 takes D01's paths kept.
  ##     So those three follow in order of `wanted`, as every other job does.
  ##     Report comes first, whose sweeps walk every distance.

#  Keep mutable and global: thread takes no argument, so workers read queue and what answers it.
var
  QUEUE: seq[Task]  ## List every job to ask, in order asked.
  NEXT: Atomic[int]  ## Hold place in `QUEUE` of next job to take.
  ROOT: string  ## Name directory results are kept under.
  STAMPS: array[Recording, string]
    ## Hold stamp of each recording: results of other stamp are other.
  ASKED: Ask  ## Hold what answers one job.



#[ Queue ]#

func pathResult*(root: string, stamps: array[Recording, string], task: Task): string =
  ## Name where one job's result is kept: under its recording and that recording's stamp.
  root / &"{task.recording}-{stamps[task.recording]}" / &"{task.index}.txt"

func orderSlowestFirst*(
  tasks: seq[Task], names: seq[string], slowest: openArray[string]
): seq[Task] =
  ## Sort jobs, those named in `slowest` first in its order, then every other in order given.
  ##   `names[i]` names `tasks[i]`.
  var first: seq[(int, Task)]
  for i, task in tasks:
    let rank = slowest.find(names[i])
    if rank >= 0: first.add (rank, task)
    else: result.add task
  first.sort(proc(a, b: (int, Task)): int = cmp(a[0], b[0]))
  var lead: seq[Task]
  for (_, task) in first: lead.add task
  lead & result

proc work() {.thread.} =
  ## Take next job from queue until none is left; keep each result as it comes.
  {.cast(gcsafe).}:
    while true:
      let k = NEXT.fetchAdd(1)
      if k >= QUEUE.len:
        discard SPARE.fetchAdd(1)
        break
      let path = pathResult(ROOT, STAMPS, QUEUE[k])
      if fileExists(path): continue
      let text = ASKED(QUEUE[k])
      writeFile(path & ".part", text)
      moveFile(path & ".part", path)

proc runQueue*(
  tasks: seq[Task], root: string, stamps: array[Recording, string], workers: int, ask: Ask
) =
  ## Ask every job of `tasks` that has no result under `root`, in order given.
  ##   Ask on `workers` threads, and keep each result as it comes.
  for task in tasks: createDir(root / &"{task.recording}-{stamps[task.recording]}")
  (QUEUE, ROOT, STAMPS, ASKED) = (tasks, root, stamps, ask)
  NEXT.store(0)
  SPARE.store(0)
  var threads = newSeq[Thread[void]](workers)
  for worker in 0..<workers: createThread(threads[worker], work)
  joinThreads(threads)



#[ Every Recording ]#

var  #  Keep mutable and global: render lists report's readings once, before threads start.
  SWEEPS_READ: seq[SweepAsk]  ## List sweeps report lacks, plain values each worker copies.
  RUNGS_READ: seq[RungAsk]  ## List rungs report lacks; their jobs come first.

proc nameTask(task: Task): string =
  ## Name of one job, as `SLOWEST` names it.
  case task.recording
  of Recording.Rig: "rig " & nameJob(jobs()[task.index])
  of Recording.Modelled: "modelled " & questions()[task.index].key
  of Recording.Answers: &"answers {tasks()[task.index]}"
  of Recording.Verdicts:
    if task.index < RUNGS_READ.len: &"verdicts rung {key(RUNGS_READ[task.index])}"
    else: &"verdicts sweep {key(SWEEPS_READ[task.index - RUNGS_READ.len])}"

proc answerTask(task: Task): string =
  ## Answer one job as its result file keeps it, and say so with its time.
  ##   Rig job keeps its line of what it found first, then its text.
  ##   Report's readings are read from lists set before any thread starts, and only read.
  {.cast(gcsafe).}:
    let start = epochTime()
    case task.recording
    of Recording.Rig:
      let (note, text) = recordJob(jobs()[task.index])
      result = note & "\n" & text
      echo &"{nameTask(task)}: {note} ({epochTime() - start:.0f} s)"
      return
    of Recording.Modelled: result = $isAnswered(questions()[task.index])
    of Recording.Answers: result = taskText(tasks()[task.index])
    of Recording.Verdicts:
      result = (if task.index < RUNGS_READ.len: rungText(RUNGS_READ[task.index])
                else: sweepText(SWEEPS_READ[task.index-RUNGS_READ.len]))
    echo &"{nameTask(task)}: {result.len} bytes ({epochTime() - start:.0f} s)"

proc isKept(path, stamp: string): bool =
  ## Tell whether kept file already carries this stamp, so nothing need be asked again.
  fileExists(path) and parseFile(path){"stamp"}.getStr == stamp



proc main() =
  ## Record each recording named on command line, or all four, from one queue.
  ##   Assemble each kept file too.
  let asked = commandLineParams()
  var wanted: seq[Recording]
  for word in asked:
    var is_known = false
    for recording in Recording:
      if word == toLowerAscii($recording):
        wanted.add recording
        is_known = true
    if not is_known:
      quit("Usage: record [rig] [modelled] [answers] [verdicts]; got `" &
           asked.join(" ") & "`.", 2)
  if wanted.len == 0:
    # Report first: it walks every hold rig sweeps, so rig takes those walks kept.  Rig's
    # stills before modelled's, which ask same stills again.
    wanted = @[Recording.Verdicts, Recording.Rig, Recording.Answers, Recording.Modelled]
  (SWEEPS_READ, RUNGS_READ) = verdicts.wanted()
  let
    stamps: array[Recording, string] = [stampRig(), stampModelled(), answers.stamp(), physics()]
    counts: array[Recording, int] = [jobs().len, questions().len, tasks().len,
                                     RUNGS_READ.len + SWEEPS_READ.len]
    root = "build" / "record"
  # Report renders every time, and reads only readings it lacks.
  var is_due: array[Recording, bool]
  is_due[Recording.Rig] = not isKept(PATH_RIG, stamps[Recording.Rig])
  is_due[Recording.Modelled] = not isKept(PATH_MODELLED, stamps[Recording.Modelled])
  is_due[Recording.Answers] = not isKept(answers.KEPT, stamps[Recording.Answers])
  is_due[Recording.Verdicts] = true
  var
    tasks_all: seq[Task]
    names: seq[string]
  for recording in wanted:
    if not is_due[recording]:
      echo &"{recording} is up to date: {stamps[recording]}"
      continue
    for i in 0..<counts[recording]:
      tasks_all.add (recording, i)
      names.add nameTask((recording, i))
  echo &"{tasks_all.len} jobs to ask"
  keepAnswers()
  let queue = orderSlowestFirst(tasks_all, names, SLOWEST)
  runQueue(queue, root, stamps, max(1, countProcessors()), answerTask)

  # Assemble each kept file in its recording's own order, then drop its results.
  for recording in wanted:
    if not is_due[recording]: continue
    var texts: seq[string]
    for i in 0..<counts[recording]: texts.add readFile(pathResult(root, stamps, (recording, i)))
    case recording
    of Recording.Rig:
      var bodies: seq[string]
      for text in texts: bodies.add text[text.find('\n')+1..^1]
      writeFile(PATH_RIG, assembleRig(stamps[recording], bodies))
    of Recording.Modelled:
      var told = initOrderedTable[string, bool]()
      for i, question in questions(): told[question.key] = texts[i] == "true"
      writeFile(PATH_MODELLED, assembleModelled(stamps[recording], told))
    of Recording.Answers: writeFile(answers.KEPT, answers.assembled(texts))
    of Recording.Verdicts:
      writeFile(
        "simulation/verdicts.md",
        verdicts.assembled(
          SWEEPS_READ, texts[RUNGS_READ.len..^1], RUNGS_READ, texts[0..<RUNGS_READ.len]),
      )
    removeDir(root / &"{recording}-{stamps[recording]}")
    echo &"wrote {recording}"


when isMainModule:
  main()

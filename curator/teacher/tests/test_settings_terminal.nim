discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestAbortOnError:on $options $file"
matrix: "-d:teacher.modulus=5"
"""
## Verify that terminal program runs what page saved, and refuses file that it cannot read whole.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, random, sequtils, strutils, tempfiles, unittest]

import ../app/[
  options as asked,
  picks,
  settings,
  settings_terminal,
]
import ../src/works


const SAMPLES = 200  ## Count random picks that page saves.


proc read(text: string): auto =
  ## Read text as file that person names.
  let (file, path) = createTempFile("teacher_", ".nif.txt")
  file.write text
  file.close
  defer: removeFile(path)
  readFileSettings(path)


randomize(0)



suite "Settings of terminal":
  test "file of page gives its picture and its faults, and names those of browser":
    for _ in 0..<SAMPLES:
      var picks = Picks(work: rand(WorkDrawn.low..WorkDrawn.high))
      for fault in Fault:
        if rand(3) == 0: picks.faults.incl fault
      let before = initSettings[Setting]()
      var after = before
      after.put(picks)
      after.chosen.incl Setting.Picture
      let (ask, left_out, unread) = TEXT_FIRST.withSettings(ROOT, before, after).read
      check unread.len == 0
      check ask.works == {Work(picks.work)}
      check ask.faults == picks.faults * FAULTS_WORK
      check left_out == picks.faults * FAULTS_BROWSER
      check (ask.rounds, ask.texts) == (initAsk().rounds, initAsk().texts)


  test "file without picture leaves every work in run":
    check "(teacher 1 (copied on))".read.ask.works == {Work.low..Work.high}


  test "program reads file whatever its spaces are":
    check "(teacher 1\f(copied\von))".read.ask.faults == {Fault.Copied}


  test "option goes over file, and fault joins those of file":
    let start = "(teacher 1 (picture julia) (copied on))".read.ask
    check readAsk([], start).ask == start
    let ask = readAsk(["--work:lace", "--fault:overrun", "--rounds:7"], start).ask
    check (ask.works, ask.faults, ask.rounds) == ({Work.Lace}, {Fault.Copied, Fault.Overrun}, 7)


  test "each line that nobody can read is told with its words, in order":
    let unread = "(teacher 1\n  (turn 9)\n  (picture jula)\n  (nothing on)\n)\n".read.unread
    check unread.mapIt(it.line) == @[2, 3, 4]
    check unread.mapIt(it.source) == @["  (turn 9)", "  (picture jula)", "  (nothing on)"]
    check unread[2].words == "No action is called `nothing`."
    check lineUnread("a", unread) == "Refused: lines 2, 3, 4 of `a`."
    check lineUnread("a", unread[0..0]) == "Refused: line 2 of `a`."
    check "no list".read.unread.len == 1


  test "line that counts for nothing is told too, so that none goes in silence":
    let unread = "(teacher 1\n  (copied on)\n  note\n  (copied off)\n)\n(grown on)\n".read.unread
    check unread.mapIt(it.line) == @[3, 4, 6]
    check unread[1].words == "`copied` stands more than once, and this one counts."
    check unread[2].words == "This stands outside the list of `teacher`."


  test "lines are told in order where file holds no list of page too":
    let unread = "\n(copied on)\n# note\n".read.unread
    check unread.mapIt(it.line) == @[1, 3]
    check unread[0].words == "No `(teacher ...)` stands here."


  test "file that is not there is refused too":
    let unread = readFileSettings("nowhere" / "none.nif").unread
    check unread.mapIt((it.line, it.source)) == @[(0, "")]
    check lineUnread("a", unread) == "Refused: `a` cannot be read."


  test "line names each fault that page alone has":
    check lineLeftOut(FAULTS_BROWSER).endsWith("laidout, rebuilt, blurred, readback.")

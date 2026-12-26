## Search for each change of height out of each state, and keep what is found.
##   Instrument run, and not build: each run goes on from where last one stopped.
##     Route that file keeps is walked again, and stays where it still goes all way.
##     Rise with no route is asked from as many ways of standing more, and trees are grown for it.
##       Remove `couple/rises.json` to begin anew, as after change of ends of joints.
##   Rises are shared between cores, and each has chance of its own, so run gives same file on any.
##   Writes `couple/rises.json`, start of each route, which `tests/test_rises.nim` walks again.
##   Writes `couple/rises.md`, same for people to read.

{.experimental: "strictFuncs".}

import std/[atomics, cpuinfo, options, os, strformat]

import ../couple/[grow, rise, settle, states]


const
  COUPLE = currentSourcePath.parentDir / ".." / "couple"  ## Locate folder of both files.
  GROWN_RISE = 30_000  ## Grow so many poses more, for each state that rise can lead to.

var  # Shared by threads: each takes next rise, and writes that one alone.
  RISES: seq[Rise]
  NEXT: Atomic[int]


proc search(desk: var Desk; rise: var Rise; seed: int) =
  ## Walk route of rise again, or look further for one.
  let lasts = rise.first.raised(rise.link)
  if rise.start.isSome:
    if desk.walk(rise.first, rise.last, rise.off, rise.start.get).is_whole: return
    (rise.start, rise.lays, rise.grown) = (none(Start), 0, 0)
  if rise.lays == 0:
    var off = none(Off)
    for last in lasts:
      if off.isNone: off = desk.facing(rise.first, last)
    if off.isNone: return  # Rise that no way was tried for is one whose states stand nowhere alike.
    rise.off = off.get
  let before = rise
  rise = desk.rise(rise.first, rise.link, rise.off, rise.lays ..< rise.lays + LAYS_RISE)
  rise.grown = before.grown
  for last in lasts:
    if rise.start.isSome: return
    let (strand, count) = desk.grown(
      rise.first, last, rise.link, rise.off, GROWN_RISE, seed + before.grown)
    rise.grown += count
    if strand.len == 0: continue
    rise.last = last
    rise.start = some(Start(strand: strand))


proc work() {.thread.} =
  ## Take one rise after other until none is left.
  {.cast(gcsafe).}:
    var desk: Desk
    while true:
      let place = NEXT.fetchAdd(1)
      if place >= RISES.len: return
      template rise: untyped = RISES[place]
        ## Alias rise that is asked.
      let is_new = rise.start.isNone
      desk.search(rise, place)
      if not is_new and rise.start.isSome: continue
      echo &"{rise.first.name}: {rise.first.nameLink(rise.link)} up, off {rise.off}: ",
        (if rise.start.isSome: &"found, strand {rise.start.get.strand.len}" else: "none") &
        &", {rise.lays} ways, {rise.grown} poses"


proc main() =
  ## Look for each rise, say each as it is done, and write both files.
  let path = COUPLE / "rises.json"
  if fileExists(path): RISES = readRises(readFile(path))
  else:
    for (first, link) in asked():
      RISES.add Rise(first: first, last: first.raised(link)[0], link: link)
  var threads = newSeq[Thread[void]](countProcessors())
  for thread in threads.mitems: createThread(thread, work)
  joinThreads(threads)
  writeFile(path, RISES.toJson)
  writeFile(COUPLE / "rises.md", RISES.report)


when isMainModule: main()

## Search for each change of height out of each state, and keep what is found.
##   Instrument run, and not build: each run goes on from where last one stopped.
##     Route that file keeps is walked again, and stays where it still goes all way.
##     Rise with no route is asked from as many ways of standing more, some 20 min in all.
##       Remove `couple/rises.json` to begin anew, as after change of ends of joints.
##   Writes `couple/rises.json`, start of each route, which `tests/test_rises.nim` walks again.
##   Writes `couple/rises.md`, same for people to read.

{.experimental: "strictFuncs".}

import std/[options, os, strformat]

import ../couple/[rise, settle, states]


const COUPLE = currentSourcePath.parentDir / ".." / "couple"  ## Locate folder of both files.


proc main() =
  ## Look for each rise, say each as it is done, and write both files.
  let path = COUPLE / "rises.json"
  var
    desk: Desk
    rises = if fileExists(path): readRises(readFile(path)) else: @[]
    place = 0
  for (first, link) in asked():
    if place == rises.len: rises.add Rise(first: first, link: link)
    template rise: untyped = rises[place]
      ## Alias rise that is asked.
    if rise.start.isSome and not desk.walk(first, rise.last, rise.start.get).is_whole:
      (rise.start, rise.lays) = (none(Start), 0)
    if rise.start.isNone:
      rise = desk.rise(first, link, rise.lays ..< rise.lays + LAYS_RISE)
      echo &"{first.name}: {first.nameLink(link)} up: ",
        (if rise.start.isSome: "found" else: &"none in {rise.lays}")
    inc place
  writeFile(path, rises.toJson)
  writeFile(COUPLE / "rises.md", rises.report)


when isMainModule: main()

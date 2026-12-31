## Run drive of tag page (`tools/drive.nim`) on false Chromium, and hold how each run ends.
##   False Chromium is program of shell, since no case here reads page.
##     It posts end of run through `curl`, as page would.
##   CLL covers no drive, so suite is `Internal:`, tests named by behaviour (Article IX.10).
##   Each case gives false Chromium fresh directory under `getTempDir`, and removes it at end.
##   Sibling: `ricysoho/tests/suites/test_drive.nim`, whose first test this file takes.
##     Second test comes from file of same name in `rictaigau` (II.9).
##   Each project drives its own pages, as D1 on #1058 ruled.
##   Copy takes fix of original when pin of `ricysoho` moves.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, unittest]
from std/posix import kill, Pid, SIGKILL

import ../../tools/drive


const  #  Fix directory of false Chromium, and each program that stands in for it.
  PREFIX_DIRECTORY = "rictadni_suite_drive_"  ## Hold opening of temporary directory name.
  NAME_CHROMIUM = "chromium"  ## Hold name of file of false Chromium.
  NAME_RECORD = "descendant"
    ## Hold name of file that false Chromium writes id of its descendant into.
  CHROMIUM_LEAVING = """#!/bin/sh
# Leave process two levels down that never ends, and record its id, under process that waits on it.
#   Leave process that writes into profile until that one ends.
#   Post end of run once both work.
for argument; do
  case $argument in --user-data-dir=*) profile=${argument#--user-data-dir=} ;; esac
  address=$argument
done
record=$(dirname "$profile")/descendant
sh -c 'sh -c "echo \$\$ > \"\$0.part\" && mv \"\$0.part\" \"\$0\" && exec sleep infinity" "$0" &
  wait' "$record" &
until [ -s "$record" ]; do :; done
sh -c 'while kill -0 "$(cat "$1")" 2> /dev/null; do : > "$0/late"; done' "$profile" "$record" &
until [ -e "$profile/late" ]; do :; done
curl -s -X POST --data 0 "${address}done" > /dev/null
exec sleep infinity
"""
    ## Hold false Chromium that leaves processes behind, as real one does.
    ##   Address of page is its last argument.
  CHROMIUM_TALKING = """#!/bin/sh
# Write more than pipe holds, then post whether that write ended.
for argument; do address=$argument; done
if timeout 60 head -c 1000000 /dev/zero; then code=0; else code=1; fi
curl -s -X POST --data "$code" "${address}done" > /dev/null
exec sleep infinity
"""
    ## Hold false Chromium that writes 1,000,000 bytes, where pipe of Linux holds 65,536.
    ##   `timeout` ends write that nobody reads, so such drive fails after 60 s, not `TIMEOUT_PAGE`.
    ##   Drive that reads takes about 0.3 s, so slow machine reaches same verdict.


proc toDirectory(program, name: string): string =
  ## Write false Chromium into fresh directory, as file `chromium`; that directory.
  result = getTempDir() / (PREFIX_DIRECTORY & name & "_" & $getCurrentProcessId())
  let path = result / NAME_CHROMIUM
  removeDir(result)
  createDir(result)
  writeFile(path, program)
  setFilePermissions(path, {fpUserExec, fpUserRead, fpUserWrite})



suite "Internal: Drive":
  test "run ends each process Chromium starts, and removes profile, before it gives report":
    let directory = CHROMIUM_LEAVING.toDirectory("leaving")
    var
      run: RunPage
      is_alive = false
    try: run = runPage(directory / NAME_CHROMIUM, "", directory)
    finally:  # Drive that raises leaves processes too, so test ends them before it fails.
      let descendant = Pid(readFile(directory / NAME_RECORD).strip.parseInt)
      # `kill` finds process that ended and that nobody waited for too, so it holds each wait.
      is_alive = kill(descendant, 0) == 0
      if is_alive: discard kill(descendant, SIGKILL)  # Its end ends process that writes profile.
    check:
      run.code == 0
      not is_alive
      not dirExists(directory / "profile")
    removeDir(directory)


  test "run reads what Chromium writes, so full pipe stops no page":
    let directory = CHROMIUM_TALKING.toDirectory("talking")
    check runPage(directory / NAME_CHROMIUM, "", directory).code == 0
    removeDir(directory)

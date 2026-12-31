## Run drive of page of speech (`tools/drive.nim`) on false Chromium, and hold how each run ends.
##   False Chromium is program of shell, since no case here reads page.
##     It posts end of run through `curl`, as page would.
##     Each process that it starts ends itself after 60 s, so faulty drive hangs no test for good.
##   CLL covers no drive, so suite is `Internal:`, tests named by behaviour (Article IX.10).
##   Each case gives false Chromium fresh directory under `getTempDir`, and removes it at end.
##   Copy of file of same name in `rictadni` (#2142), as each project drives its own pages (II.9).
##     First test comes from `ricysoho/tests/suites/test_drive.nim`, and second from file of same
##         name in `rictaigau` (#2107).
##     Copy takes fix of any of them by hand, as no pin holds `rictadni` or `rictaigau`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, unittest]
from std/posix import kill, Pid, SIGKILL

import ../../tools/drive


const  #  Fix directory of false Chromium, and each program that stands in for it.
  PREFIX_DIRECTORY = "tsicrepu_suite_drive_"  ## Hold opening of temporary directory name.
  NAME_CHROMIUM = "chromium"  ## Hold name of file of false Chromium.
  NAME_RECORD = "process"
    ## Hold name of file that false Chromium writes id of process into that run must end.
  NAME_ENDED = NAME_RECORD & ".ended"
    ## Hold name of file that process writes where it ends itself, since no run ended it.
  NAME_UNREADABLE = "unreadable"  ## Hold name of file that drive finds and cannot read.
  CHROMIUM_LEAVING = """#!/bin/sh
# Leave process two levels down, and record its id, under process that waits on it.
#   Leave process that writes into profile until that one ends.
#   Post end of run once both work.
for argument; do
  case $argument in --user-data-dir=*) profile=${argument#--user-data-dir=} ;; esac
  address=$argument
done
record=$(dirname "$profile")/process
sh -c 'sh -c "echo \$\$ > \"\$0.part\" && mv \"\$0.part\" \"\$0\" && sleep 60
    : > \"\$0.ended\"" "$0" &
  wait' "$record" &
until [ -s "$record" ]; do :; done
sh -c 'while kill -0 "$(cat "$1")" 2> /dev/null; do : > "$0/late"; done' "$profile" "$record" &
until [ -e "$profile/late" ]; do :; done
curl -s -m 60 -X POST --data 0 "${address}done" > /dev/null
exec sleep 60
"""
    ## Hold false Chromium that leaves processes behind, as real one does.
    ##   Address of page is its last argument.
  CHROMIUM_TALKING = """#!/bin/sh
# Write more than pipe holds, then post whether that write ended.
for argument; do address=$argument; done
if timeout 60 head -c 1000000 /dev/zero; then code=0; else code=1; fi
curl -s -m 60 -X POST --data "$code" "${address}done" > /dev/null
exec sleep 60
"""
    ## Hold false Chromium that writes 1,000,000 bytes, where pipe of Linux holds 65,536.
    ##   `timeout` ends write that nobody reads, so such drive fails after 60 s, not `TIMEOUT_PAGE`.
    ##   Drive that reads takes about 0.3 s, so slow machine reaches same verdict.
  CHROMIUM_ASKING = """#!/bin/sh
# Record its own id, then ask for file that drive cannot read, so that drive raises.
for argument; do address=$argument; done
echo $$ > "$(dirname "$0")/process"
curl -s -m 60 "${address}unreadable" > /dev/null
exec sleep 60
"""
    ## Hold false Chromium whose request makes drive raise.


proc toDirectory(program, name: string): string =
  ## Write false Chromium into fresh directory, as file `NAME_CHROMIUM`; that directory.
  result = getTempDir() / (PREFIX_DIRECTORY & name & "_" & $getCurrentProcessId())
  let path = result / NAME_CHROMIUM
  removeDir(result)
  createDir(result)
  writeFile(path, program)
  setFilePermissions(path, {fpUserExec, fpUserRead, fpUserWrite})


proc isRecordedAlive(directory: string): bool =
  ## Test process whose id false Chromium recorded is alive, and end it where it is.
  ##   `kill` finds process that ended and that nobody waited for too, so it holds each wait.
  let process = Pid(readFile(directory / NAME_RECORD).strip.parseInt)
  result = kill(process, 0) == 0
  if result: discard kill(process, SIGKILL)  # Its end ends process that writes profile too.



suite "Internal: Drive":
  test "run ends each process Chromium starts, and removes profile, before it gives report":
    let directory = CHROMIUM_LEAVING.toDirectory("leaving")
    defer: removeDir(directory)
    let run = runPage(directory / NAME_CHROMIUM, "", directory)
    check:
      run.code == 0
      not directory.isRecordedAlive
      not fileExists(directory / NAME_ENDED)
      not dirExists(directory / "profile")


  test "run reads what Chromium writes, so full pipe stops no page":
    let directory = CHROMIUM_TALKING.toDirectory("talking")
    defer: removeDir(directory)
    check runPage(directory / NAME_CHROMIUM, "", directory).code == 0


  test "run that raises ends Chromium and removes profile too":
    let directory = CHROMIUM_ASKING.toDirectory("asking")
    defer: removeDir(directory)
    createSymlink("/proc/self/mem", directory / NAME_UNREADABLE)  # Its first byte is unmapped.
    expect IOError: discard runPage(directory / NAME_CHROMIUM, "", directory)
    check:
      not directory.isRecordedAlive
      not dirExists(directory / "profile")

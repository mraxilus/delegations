## cipra lo du'u le samtci po'u `tools/drive.nim` noi jitro lo cipra cu sisti ro pruce poi
##     `Chromium` rinka lo nu ke'a cfari ku'o pu lo nu le nu cipra cu vimcu le vreji pe vo'a gi'e
##     jarco lo selsku be le papri
##   .i ki'u bo lo pruce pe `Chromium` ciska fi le vreji ba lo nu le pamoi pruce cu sisti
##   .i se ki'u bo lo nu vimcu le vreji ca lo nu su'o pruce cu jmive cu fliba
##   .i ja le vreji cu rapselzba
##
## ni'o lo mupli cu terfa'i de'i `2026-11-11` bu'u lo jimca be `git` be'o pe le samtci pe lo
##     mivyselci'a
##   .i `LOJBAN_CHROMIUM` cmene `Chrome for Testing 153.0.8010.12` noi mulno
##   .i `Chrome` cu pu ciska `Default/TransportSecurity` ba lo nu le pamoi pruce cu sisti
##   .i `removeDir` pe le vreji cu pu fliba gi'e jarco `Directory not empty`
##
## ni'o le cipra cu cipra ro pruce pe `Chromium` ge'u zi'e poi jmive ba lo nu le pamoi pruce cu
##     sisti
##   .i lo ni le pruce cu condi cu na vajni
##   .i le fukpi cu zbasu pa pruce poi ciska fi le vreji ca ro lo nu ke'a zasti ku'o ta'i `Chrome`
##       gi'e zbasu pa pruce poi lo rirni be lo rirni be ke'a cu du le fukpi
##
## ni'o le fukpi be `Chromium` cu selci'a fi `shell`
##   .i se ki'u bo le cipra cu pilno no tcidu be lo papri
##   .i lo fukpi cu cusku lo fanmo be le nu cipra sepi'o `curl` ta'i lo papri

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strutils, unittest]
from std/posix import Pid, SIGKILL, kill

import ../../tools/drive


const  # lo stodi pe le cipra pe le minde po'u `drive`
  DIRECTORY_FAKE = "build" / "drive" / "fake"
    ## lo vasru poi le fukpi be `Chromium` cu gunka ne'i ke'a
    ##   .i `runPage` sabji le vasru
  PATH_FAKE = DIRECTORY_FAKE / "chromium"  ## lo datnyvei be le fukpi be `Chromium`
  PATH_PROFILE = DIRECTORY_FAKE / "profile"  ## le vreji poi `runPage` cu zbasu gi'e vimcu ke'a
  PATH_RECORD = DIRECTORY_FAKE / "descendant"
    ## lo namcu poi cmene pa pruce poi `runPage` cu bilga lo nu sisti ke'a
    ##   .i le fukpi cu ciska le namcu
  PATH_ENDED = PATH_RECORD & ".ended"
    ## lo datnyvei poi le pruce cu zbasu ke'a va'o lo nu no da cu sisti ri
  PATH_UNREADABLE = DIRECTORY_FAKE / "unreadable"
    ## lo datnyvei poi `runPage` cu facki gi'e na ka'e tcidu ke'a
  FAKE_CHROMIUM = """#!/bin/sh
# Fake of Chromium: leave process two levels down, in session of its own, that runs for 60 s, and
# record its id, under process that waits on it; leave process that writes profile till that one
# ends; report end of run.
for argument; do
  case $argument in --user-data-dir=*) profile=${argument#--user-data-dir=} ;; esac
  address=$argument
done
record=$(dirname "$profile")/descendant
sh -c 'setsid sh -c "echo \$\$ > \"\$0.part\" && mv \"\$0.part\" \"\$0\" && sleep 60
    : > \"\$0.ended\"" "$0" &
  wait' "$record" &
until [ -s "$record" ]; do :; done
sh -c 'while kill -0 "$(cat "$1")" 2> /dev/null; do : > "$0/late"; done' "$profile" "$record" &
until [ -e "$profile/late" ]; do :; done
curl -s -m 60 -X POST --data 0 "${address}done" > /dev/null
exec sleep 60
"""
    ## le fukpi be `Chromium`
    ##   .i `runPage` benji lo judri be le papri le fukpi ta'i le romoi sumti
    ##   .i le pruce poi le fukpi cu ciska le namcu be ke'a cu jatna pa girzu pe vo'a ta'i pa pruce
    ##       pe `Chrome` noi mulno
    ##   .i no nu denpa pe ro fukpi cu temci za'u `60 s`
    ##   .i se ki'u bo lo nu `runPage` cu denpa lo fanmo be pa fukpi cu fanmo
  FAKE_TALKING = """#!/bin/sh
# Fake of Chromium: write more than pipe of system holds, then report whether write ended.
for argument; do address=$argument; done
if timeout 60 head -c 1000000 /dev/zero; then code=0; else code=1; fi
curl -s -m 60 -X POST --data $code "${address}done" > /dev/null
exec sleep 60
"""
    ## le fukpi poi ciska li 1000000
    ##   .i pa tubnu pe `Linux` cu vasru li 65536
    ##   .i `timeout` cu fanmo le nu ciska va'o lo nu no da cu tcidu le tubnu
    ##   .i se ki'u bo pa srera cu fliba gi'e na denpa `TIMEOUT_PAGE`
    ##   .i va'o lo nu da tcidu le tubnu kei le nu ciska cu temci ji'i `0.3 s`
    ##   .i se ki'u bo pa masno skami cu dunda le mintu jalge
  FAKE_ASKING = """#!/bin/sh
# Fake of Chromium: record its own id, then ask for file that drive cannot read, so drive raises.
for argument; do address=$argument; done
echo $$ > "$(dirname "$0")/descendant"
curl -s -m 60 "${address}unreadable" > /dev/null
exec sleep 60
"""
    ## le fukpi poi cpedu pa datnyvei poi `runPage` na ka'e tcidu ke'a
  FAKE_ENDING = """#!/bin/sh
# Fake of Chromium: name cause on second stream and end at once, as real one that lacks library.
echo "lacks library" >&2
exit 3
"""
    ## le fukpi poi sisti pu lo nu cpedu le papri



proc writeFake(program: string) =
  ## ciska le fukpi be `Chromium` ne'i pa cnino vasru
  removeDir(DIRECTORY_FAKE)
  createDir(DIRECTORY_FAKE)
  writeFile(PATH_FAKE, program)
  setFilePermissions(PATH_FAKE, {fpUserExec, fpUserRead, fpUserWrite})


proc isRecordedAlive(): bool =
  ## jdice lo du'u xu kau le pruce poi le fukpi cu ciska le namcu be ke'a cu jmive gi'e sisti ri
  ##   .i `kill` jdice lo du'u lo pruce poi morsi zi'e poi no da cpacu lo fanmo be ke'a cu jmive
  ##   .i ki'u bo `runPage` cu cpacu lo fanmo be ro pruce poi ri cu sisti ke'a
  let descendant = Pid(PATH_RECORD.readFile.strip.parseInt)
  result = kill(descendant, 0) == 0
  if result: discard kill(descendant, SIGKILL)  # le ciska be fi le vreji cu sisti ji'a



suite "Internal: Backend of driven checks":
  test "Run ends each process Chromium starts, and removes profile, before it gives report":
    writeFake(FAKE_CHROMIUM)
    let run = runPage(PATH_FAKE, "", DIRECTORY_FAKE)
    check run.code == 0
    check not isRecordedAlive()
    check not fileExists(PATH_ENDED)
    check not dirExists(PATH_PROFILE)


  test "Run reads what Chromium writes, so full pipe stops no page":
    writeFake(FAKE_TALKING)
    check runPage(PATH_FAKE, "", DIRECTORY_FAKE).code == 0


  test "Run whose Chromium ends at once reports its exit code and what it wrote":
    writeFake(FAKE_ENDING)
    let run = runPage(PATH_FAKE, "", DIRECTORY_FAKE)
    check run.code == -1
    check run.lines.len == 1
    check "li 3 " in run.lines[0]
    check "`lacks library`" in run.lines[0]


  test "Run whose Chromium cannot start removes profile too":
    writeFake(FAKE_CHROMIUM)
    expect OSError: discard runPage(DIRECTORY_FAKE / "absent", "", DIRECTORY_FAKE)
    check not dirExists(PATH_PROFILE)


  test "Run that raises ends Chromium and removes profile too":
    writeFake(FAKE_ASKING)
    createSymlink("/proc/self/mem", PATH_UNREADABLE)  # no da cu zvati le pamoi stuzi be ri
    expect IOError: discard runPage(PATH_FAKE, "", DIRECTORY_FAKE)
    check not isRecordedAlive()
    check not dirExists(PATH_PROFILE)

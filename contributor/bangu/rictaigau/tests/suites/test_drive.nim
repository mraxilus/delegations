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
##       gi'e zbasu pa pruce poi lo rirni be lo rirni be ke'a cu du le fukpi ku'o zi'e poi no roi
##       sisti
##
## ni'o le fukpi be `Chromium` cu selci'a fi `shell`
##   .i se ki'u bo le cipra cu pilno no tcidu be lo papri
##   .i le fukpi cu cusku lo fanmo be le nu cipra sepi'o `curl` ta'i lo papri
##
## ni'o pa fukpi cu denpa lo nu pa drata cu cfari
##   .i se ki'u bo le cipra pe lo nu so'i papri cu se cipra ca pa temci cu fliba va'o lo nu
##       `runPages` cu cipra ro papri ba lo fanmo be lo pu papri
##
## ni'o ti fukpi `tests/suites/test_drive.nim` pe `ricysoho` to `Article II.9` toi
##   .i ro selgu'a cu jitro lo papri pe vo'a po'o to `D1 a` pe `#1058` toi
##   .i ca lo nu `atlas.lock` cenba kei ti cpacu ro nu cikre le se fukpi

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, os, sequtils, strutils, unittest]
from std/posix import Pid, SIGKILL, kill

import ../../tools/drive


const  # lo stodi pe le cipra pe le minde po'u `drive`
  DIRECTORY_FAKE = "build" / "drive" / "fake"
    ## lo vasru poi le fukpi be `Chromium` cu gunka ne'i ke'a
    ##   .i `runPage` sabji le vasru
  PATH_RECORD = DIRECTORY_FAKE / "descendant"
    ## lo namcu poi cmene lo pruce poi lo rirni be lo rirni be ke'a cu du le fukpi
    ##   .i le fukpi cu ciska le namcu
  FAKE_CHROMIUM = """#!/bin/sh
# Fake of Chromium: leave process two levels down that never ends, and record its id, under
# process that waits on it; leave process that writes profile till it ends; report end of run.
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
    ## le fukpi be `Chromium`
    ##   .i `runPage` benji lo judri be le papri le fukpi ta'i le romoi sumti
  FAKE_TALKING = """#!/bin/sh
# Fake of Chromium: write more than pipe of system holds, then report whether write ended.
for argument; do address=$argument; done
if timeout 10 head -c 1000000 /dev/zero; then code=0; else code=1; fi
curl -s -X POST --data $code "${address}done" > /dev/null
exec sleep infinity
"""
    ## le fukpi poi ciska li 1000000
    ##   .i pa tubnu pe `Linux` cu vasru li 65536
    ##   .i `timeout` cu fanmo le nu ciska va'o lo nu no da cu tcidu le tubnu
    ##   .i se ki'u bo pa srera cu fliba gi'e na denpa `TIMEOUT_PAGE`
  FAKE_FAILING = """#!/bin/sh
# Fake of Chromium: record own id, then ask for file that no one can read.
for argument; do address=$argument; done
echo $$ > "$(dirname "$0")/descendant"
curl -s "${address}memory" > /dev/null
exec sleep infinity
"""
    ## le fukpi poi rinka lo nu `runPage` fliba
    ##   .i no da ka'e tcidu le krasi be `/proc/self/mem`
  FAKE_WAITING = """#!/bin/sh
# Fake of Chromium: wait until second fake started, then report page as line and as code of end.
for argument; do address=$argument; done
: > "$(dirname "$0")/started-$$"
if timeout 10 sh -c 'until [ "$(ls "$0" | grep -c started-)" -ge 2 ]; do :; done' "$(dirname "$0")"
then line=beside; else line=alone; fi
code=$(curl -s "$address")
curl -s -X POST --data "$line $code" "${address}log" > /dev/null
curl -s -X POST --data "$code" "${address}done" > /dev/null
exec sleep infinity
"""
    ## le fukpi poi denpa lo nu pa drata fukpi cu cfari
    ##   .i le fukpi cu tcidu le papri gi'e cusku ri ta'i ge pa linji gi le famna'u
    ##   .i `timeout` cu fanmo le nu denpa va'o lo nu no drata cu cfari
    ##   .i se ki'u bo pa srera cu fliba gi'e na denpa `TIMEOUT_PAGE`
  CODES_WAITING = [0, 3, 0, 5]  ## le papri poi `FAKE_WAITING` tcidu ke'a ku'o ta'i le famna'u



proc profiles(): seq[string] = walkDirs(DIRECTORY_FAKE / "profile*").toSeq
  ## dunda ro vreji poi `runPages` cu zbasu ke'a ne'i le vasru pe le fukpi gi'e na vimcu



suite "Internal: Backend of driven checks":
  test "Run ends each process Chromium starts, and removes profile, before it gives report":
    removeDir(DIRECTORY_FAKE)
    createDir(DIRECTORY_FAKE)
    let fake = DIRECTORY_FAKE / "chromium"
    writeFile(fake, FAKE_CHROMIUM)
    setFilePermissions(fake, {fpUserRead, fpUserWrite, fpUserExec})
    var
      run: RunPage
      is_alive = false
    try:
      run = runPage(fake, "", DIRECTORY_FAKE)
    finally:  # no pruce cu stali ba lo nu cipra poi fliba gi'a renro lo nafmupli
      let descendant = Pid(PATH_RECORD.readFile.strip.parseInt)
      # `kill` jdice lo du'u lo pruce poi morsi zi'e poi no da cpacu lo fanmo be ke'a cu jmive
      #   .i ki'u bo le nu cipra cu cpacu lo fanmo be ro pruce poi le nu cipra cu sisti ke'a
      is_alive = kill(descendant, 0) == 0
      if is_alive: discard kill(descendant, SIGKILL)  # le ciska be fi le vreji cu sisti ji'a
    check run.code == 0
    check not is_alive
    check profiles().len == 0


  test "Run reads what Chromium writes, so full pipe stops no page":
    removeDir(DIRECTORY_FAKE)
    createDir(DIRECTORY_FAKE)
    let fake = DIRECTORY_FAKE / "chromium"
    writeFile(fake, FAKE_TALKING)
    setFilePermissions(fake, {fpUserRead, fpUserWrite, fpUserExec})
    check runPage(fake, "", DIRECTORY_FAKE).code == 0


  test "Run that fails still ends process of Chromium":
    removeDir(DIRECTORY_FAKE)
    createDir(DIRECTORY_FAKE)
    let fake = DIRECTORY_FAKE / "chromium"
    writeFile(fake, FAKE_FAILING)
    setFilePermissions(fake, {fpUserRead, fpUserWrite, fpUserExec})
    createSymlink("/proc/self/mem", DIRECTORY_FAKE / "memory")
    expect IOError: discard runPage(fake, "", DIRECTORY_FAKE)
    let process = Pid(PATH_RECORD.readFile.strip.parseInt)
    check kill(process, 0) != 0
    discard kill(process, SIGKILL)


  test "Runs go beside each other, at most as many as asked, and each gives own lines and code":
    removeDir(DIRECTORY_FAKE)
    createDir(DIRECTORY_FAKE)
    let fake = DIRECTORY_FAKE / "chromium"
    writeFile(fake, FAKE_WAITING)
    setFilePermissions(fake, {fpUserRead, fpUserWrite, fpUserExec})
    var
      places: seq[int]
      counts: seq[int]  # lo ni lo drata nu cipra cu fasnu ca lo fanmo be pa nu cipra
    fake.runPages(CODES_WAITING.mapIt(PassPage(page: $it)), DIRECTORY_FAKE, count = 2,
        proc(place: int, run: RunPage) =
      places.add place
      counts.add profiles().len
      check run.lines == @["beside " & $CODES_WAITING[place]]
      check run.code == CODES_WAITING[place])
    check places.sorted == toSeq(0..CODES_WAITING.high)
    check counts.max == 1  # da'i no jimte cu dunda li 3
    check profiles().len == 0

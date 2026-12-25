## Replicate waits check as koch prints it.
##   Fixed wait in drive code is reported, by kind and by place, article where sentence ends.
##   Nim cases of rule itself are held in `curator/knoller/tests/suites/test_waits.nim`.

{.experimental: "strictFuncs".}

import std/[sequtils, unittest]
import ../../src/[findings, kinds, waits]


const  #  Name folder of drive code, and hold sample of it.
  DIRECTORIES = ["contributor/ronri/viewer"]
  DRIVE_NIM = """
proc settle(page: Page) {.async.} =
  sleep(50)
  # sleep(5) in comment is unread.
  await page.waitForTimeout(300)
"""
  DRIVE_TYPESCRIPT = """
// page.waitForTimeout(5) in comment is unread.
await page.waitForTimeout(300);
const sleep = (milliseconds: number) => new Promise((done) => setTimeout(done, milliseconds));
await sleep(50);
"""



suite "Internal":
  test "drive code is read under tests and tools of each project":
    check "contributor/ronri/viewer/tests/test_view.nim".isCodeDrive(DIRECTORIES)
    check "contributor/ronri/viewer/tools/drive/main.ts".isCodeDrive(DIRECTORIES)
    check not "contributor/ronri/viewer/src/view.nim".isCodeDrive(DIRECTORIES)
    check not "contributor/ronri/viewer/design/shot.nim".isCodeDrive(DIRECTORIES)
    check not "contributor/ronri/other/tests/test_view.nim".isCodeDrive(DIRECTORIES)


  test "Nim fixed wait reads as koch prints it, article where sentence ends":
    let found = checkWaits("viewer/tests/test_view.nim", DRIVE_NIM, Kind.Nim)
    check found.mapIt(it.line) == @[2, 4]  # comment unread
    check found.mapIt(it.brief) == @[
      "fixed wait reads real clock; wait on condition, or advance clock check moves (IX.12); " &
      "got `sleep`; help: wait on condition, or advance clock check moves",
      "fixed wait reads real clock; wait on condition, or move page's clock with " &
      "`clock.runFor` (IX.12); got `waitForTimeout`; help: wait on condition, or move page's " &
      "clock with `clock.runFor`",
    ]  # replacement is help too
    check checkWaits("viewer/tests/a.nims", "sleep(1)\n", Kind.NimScript).len == 1  # every Nim


  test "TypeScript fixed wait reported, and drive's own sleep helper left alone":
    let found = checkWaits("viewer/tools/drive/main.ts", DRIVE_TYPESCRIPT, Kind.TypeScript)
    check found.mapIt(it.line) == @[2]  # line 1 is comment; line 4 helper rides page's clock
    check found[0].brief == "fixed wait reads real clock; wait on condition, or move page's " &
        "clock with `clock.runFor` (IX.12); got `waitForTimeout`; help: wait on condition, or " &
        "move page's clock with `clock.runFor`"  # same words as Nim


  test "document is never read":
    check checkWaits("viewer/tests/README.md", "Never `waitForTimeout(5)`.", Kind.Markdown)
      .len == 0

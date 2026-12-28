## Choose pace at which page hears live speech, by time that model took for its last windows.
##   Window of `Pace.Quick` brings 0.48 s of new speech, so model that takes longer falls behind.
##   Change takes several windows in row, so single one that waits for other work moves nothing.
##   Bounds of both changes lie apart, so machine of one speed takes one pace and keeps it.
##     Cost: machine between them keeps pace that it had, i.e. that of its first window.
##   Rejected: pace chosen once, as model opens.
##     First window of runner read slower than later ones (`PROVENANCE.md`, `Pace of the page`).
##     Phone that gets warm would fall behind until person loads page again.
##     Cost: two visits need not hear same speech alike, though as much of it comes right.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../../src/tsicrepu/listening


const  #  Fix when pace changes; each time is that of window at quick pace.
  MILLISECONDS_QUICK* = 300.0
    ## Fix most time of window that asks for quick pace, which leaves third of its 480 ms free.
  MILLISECONDS_STEADY* = 400.0
    ## Fix time past which window asks for steady pace, while sixth of its 480 ms is still free.
    ##   It is third more than `MILLISECONDS_QUICK`, so times may vary by 14% and move nothing.
  WINDOWS_CHANGE* = 3
    ## Count windows in row that change pace, i.e. 1.4 s of speech at quick pace; choice.

type Pacer* = object  ## Define what chooses pace.
  pace*: Pace  ## Give pace that machine keeps up with.
  count: int  ## Count last windows in row that ask for other pace.


func initPacer*(milliseconds: float): Pacer =
  ## Choose first pace, by time of one window.
  Pacer(pace: if milliseconds <= MILLISECONDS_QUICK: Pace.Quick else: Pace.Steady)


func weigh*(pacer: var Pacer, milliseconds: float) =
  ## Take time of next window, and change pace once enough of them ask for that.
  let is_other =
    case pacer.pace
    of Pace.Quick: milliseconds > MILLISECONDS_STEADY
    of Pace.Steady: milliseconds <= MILLISECONDS_QUICK
  pacer.count = if is_other: pacer.count + 1 else: 0
  if pacer.count < WINDOWS_CHANGE: return
  pacer = Pacer(pace: if pacer.pace == Pace.Quick: Pace.Steady else: Pace.Quick)

## Choose pace at which page hears live speech, by time that model took for its last windows.
##   Window of `Pace.Quick` brings 0.48 s of new speech, so model that takes longer falls behind.
##   Change takes several windows in row, so single one that waits for other work moves nothing.
##   Bounds of both changes lie apart, so machine whose speed stays changes pace once at most.
##     Cost: machine between them keeps pace that it had.
##   Quick pace runs model twice as often, and machine can get slower by that alone.
##     So way back takes twice as many windows after each fall, and such machine rests at steady
##         pace.
##   Rejected: pace chosen once, as model opens.
##     First window of runner read slower than later ones (`PROVENANCE.md`, `Pace of the page`).
##     Phone that gets warm would fall behind until person loads page again, as is expected of it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ../../src/tsicrepu/listening


const  #  Fix when pace changes; each time is that of window at quick pace.
  MILLISECONDS_QUICK* = 300.0
    ## Fix most time of window that asks for quick pace, which leaves 0.18 s free of its 0.48 s.
  MILLISECONDS_STEADY* = 400.0
    ## Fix time past which window asks for steady pace, while sixth of its 480 ms is still free.
    ##   It is third more than `MILLISECONDS_QUICK`.
    ##     So machine whose times vary by 14% never changes pace twice.
  WINDOWS_CHANGE* = 3
    ## Count windows in row that change pace, i.e. 1.4 s of speech at quick one; choice.
  FALLS_MOST* = 5
    ## Bound falls that double way back to quick pace, which then takes 96 windows, i.e. 92 s.
    ##   Choice: machine that got cool again waits no longer than that.
  SECONDS_BEHIND* = 0.5
    ## Fix how much live speech may wait while it takes quick pace, i.e. about one window of it,
    ##   which comes while model hears one before.

type Pacer* = object  ## Define what chooses pace.
  pace: Pace  ## Hold pace that machine keeps up with.
  count: int  ## Count last windows in row that ask for other pace.
  count_falls: int  ## Count changes from quick pace to steady one.


func initPacer*(milliseconds: float): Pacer =
  ## Choose first pace, by time of one window.
  Pacer(pace: if milliseconds <= MILLISECONDS_QUICK: Pace.Quick else: Pace.Steady)


func pace*(pacer: Pacer; seconds_waiting: float): Pace =
  ## Give pace of live speech, of which so much waits: that of machine, or steady one to catch up.
  if seconds_waiting <= SECONDS_BEHIND: pacer.pace else: Pace.Steady


func weigh*(pacer: var Pacer; milliseconds: float) =
  ## Take time of next window, and change pace once enough of them ask for that.
  let (is_other, needed) =
    case pacer.pace
    of Pace.Quick: (milliseconds > MILLISECONDS_STEADY, WINDOWS_CHANGE)
    of Pace.Steady:
      (milliseconds <= MILLISECONDS_QUICK, WINDOWS_CHANGE shl min(pacer.count_falls, FALLS_MOST))
  pacer.count = if is_other: pacer.count + 1 else: 0
  if pacer.count < needed: return
  pacer.count = 0
  if pacer.pace == Pace.Quick: inc pacer.count_falls
  pacer.pace = if pacer.pace == Pace.Quick: Pace.Steady else: Pace.Quick

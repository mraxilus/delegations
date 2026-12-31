## Say when loop of band gives way to radio, and when radio gets next packet.
##
##   |----------|----------------------------------------------------------------------|
##   | Code     | Meaning                                                              |
##   |----------|----------------------------------------------------------------------|
##   | Pace     | how long loop takes for pass that it is in                           |
##   | pace     | that, by moment at which pass began                                  |
##   | Handing  | what loop does with packet that waits for radio                      |
##   | handing  | that, by how many packets radio holds, and since when it let none go |
##   | heldMost | how many packets radio may hold, by when one was last lost           |
##   | isDumb   | whether chip has stopped, by when it gave its last reading           |
##   | isOpen   | whether band takes new program now                                   |
##   |----------|----------------------------------------------------------------------|
##
##   Module holds each decision that `band` makes by its clock, so suite drives them on any machine.
##     Program itself runs on board alone, and `band` says why it decides so.
##   Clock of board counts milliseconds in 32 bits, and starts anew after 49.7 days.
##     So each time here is difference of two moments, which that turn leaves right.

{.experimental: "strictFuncs".}


const
  MS_REST* = 1'u32  ## Let loop rest so long after each pass.
  MS_USUAL* = 5'u32  ## Put loop behind radio once pass takes longer: usual one takes under one.
  MS_FROZEN* = 10_000'u32  ## Start anew once pass takes so long: library waits second at most.
  MS_STUCK* = 5_000'u32  ## Break link on which radio brought no packet through for so long.
  MS_TRUST* = 10_000'u32  ## Give radio one packet at time for so long after it lost one.
  MS_CALL* = 10_000'u32  ## Let band that is alone call out anew so often.
  MS_DUMB* = 2_000'u32  ## Start chip anew that gave no reading for so long.
  MS_OPEN* = 120_000'u32  ## Let band take new program for so long after hand started it.


type
  Pace* {.pure.} = enum  ## Define how long loop takes for pass that it is in.
    Usual,
    Long,  ## Say that library waits for radio, which loop has to let in.
    Frozen  ## Say that pass never ends, so that band has to start anew.

  Handing* {.pure.} = enum  ## Define what loop does with packet that waits for radio.
    Hold,
    Give,
    Break  ## Say that link brings none through, so that phone has to link anew.


func pace*(began, now: uint32): Pace =
  ## Say how long pass takes that began then; loop rests where that is nought.
  if began == 0: return Pace.Usual
  let lasts = now - began
  if lasts >= 1'u32 shl 31: Pace.Usual  # It began just after moment that was read.
  elif lasts > MS_FROZEN: Pace.Frozen
  elif lasts > MS_USUAL: Pace.Long
  else: Pace.Usual


func heldMost*(is_whole: bool; ms_since: uint32): uint8 =
  ## Say how many packets radio may hold, where one last had to go again so long ago.
  ##   Radio that sends each packet whole takes two at time.
  ##     Phone that grants one piece for each time that they meet then gets packet each time.
  ##       With one at time, every second meeting carries none.
  ##   First real band lost every second packet while its radio held more, and nobody knows why.
  ##     It cut each packet into ten pieces then, so whole ones may fare better (unresolved).
  ##     So band goes back to one at time as soon as one is lost, and phone asks for that one.
  if is_whole and ms_since > MS_TRUST: 2 else: 1


func handing*(held, most: uint8; ms_since: uint32): Handing =
  ## Say what to do with packet, where radio holds so many already, and may hold so many.
  ##   Radio last let one go, or held none, so many milliseconds ago.
  ##   Library waits where radio is full, which holds four, and so never is here.
  if held < most: Handing.Give elif ms_since > MS_STUCK: Handing.Break else: Handing.Hold


func isDumb*(last, now: uint32): bool = now - last > MS_DUMB
  ## Say whether chip has stopped that gave its last reading then.


func isOpen*(awake: uint32; is_by_hand: bool): bool = is_by_hand and awake <= MS_OPEN
  ## Say whether band takes new program after it was awake for so long.
  ##   Hand gave it power or pressed its button then; band that fault started anew takes none.
  ##   Start after update counts as one by hand, so band is open for two minutes more.
  ##   Caller takes no for answer once: clock comes round after 49 days, and would open band anew.

## Say when loop of band gives way to radio, and when radio gets next packet.
##
##   |---------|-----------------------------------------------------------------------|
##   | Code    | Meaning                                                               |
##   |---------|-----------------------------------------------------------------------|
##   | Pace    | how long loop takes for pass that it is in                            |
##   | pace    | that, by moment at which pass began                                   |
##   | Handing | what loop does with packet that waits for radio                       |
##   | handing | that, by how many packets radio holds, and since when it took none    |
##   | isDumb  | whether chip has stopped, by when it gave its last reading            |
##   | isOpen  | whether band takes new program now                                    |
##   |---------|-----------------------------------------------------------------------|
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


func handing*(held: uint8; ms_since: uint32): Handing =
  ## Say what to do with packet, where radio holds so many already.
  ##   Radio last held none so many milliseconds ago.
  ##   One packet goes at time. First real band lost every second one while its radio held more.
  ##     Library also waits where radio is full, and so never is now.
  ##     Cost: radio carries one packet for each time that it meets phone, some 30 to 60 per second.
  if held == 0: Handing.Give elif ms_since > MS_STUCK: Handing.Break else: Handing.Hold


func isDumb*(last, now: uint32): bool = now - last > MS_DUMB
  ## Say whether chip has stopped that gave its last reading then.


func isOpen*(awake: uint32; is_by_hand: bool): bool = is_by_hand and awake <= MS_OPEN
  ## Say whether band takes new program after it was awake for so long.
  ##   Hand gave it power or pressed its button then; band that fault started anew takes none.
  ##   Start after update counts as one by hand, so band is open for two minutes more.
  ##   Caller takes no for answer once: clock comes round after 49 days, and would open band anew.

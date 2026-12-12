## Hold how long outcome of last action stands, for time both front-ends hold it.
##
## Outcome of action is reported same way by either build.
##   It is one short sentence, over scene, gone again by itself.
## Sentence is `wording`'s, with every other word reader sees; what stays here is its life.
##   Life was written twice: `3200` in `state.ts`, against nothing at all in window.
##     Window's line simply stood until something replaced it.
##     It was seeded with "Ready." that was outcome of no action at all.
##
## Shared by desktop (`panel.nim`) and browser (`bridge.nim`, then `state.ts`).

{.experimental: "strictFuncs".}



#[ How Long It Stands ]#

const  #  Bound length of outcome, and how long it stands and fades.
  MESSAGE_MAX* = 96
    ## Bound length of outcome reported after action.
    ##   Window copies sentence into storage this wide and marks anything longer with ellipsis.
    ##   Suite holds every sentence here under it, so none is ever cut off.

  SECONDS_MESSAGE* = 3.2
    ## Hold outcome on screen this long, then take it away.
    ##   Long enough to read short sentence twice.
    ##   Short enough to be gone before next action wants to say its own.
    ##   Read by page through `nimMessageSeconds` rather than written there again.

  SECONDS_MESSAGE_FADE* = 0.35
    ## Dim outcome away over this long once it has stood its time.
    ##   Same 350 ms `--anim` gives every other transition on page.



func messageFade*(age: float): float =
  ## Report how much of outcome is still on screen `age` seconds after it was said.
  ##   One while it stands, falling to nothing across `SECONDS_MESSAGE_FADE`.
  ##   Nothing after that, which is whole point.
  ##     Window's own line had no age at all and stood until something else replaced it.
  ##     So scene carried outcome of action taken minutes ago as if it had just happened.
  ##   Stated here rather than in `panel.nim` so it can be held to by suite, which cannot
  ##   reach drawing.
  if age <= SECONDS_MESSAGE: 1.0
  elif age >= SECONDS_MESSAGE + SECONDS_MESSAGE_FADE: 0.0
  else: 1.0 - (age - SECONDS_MESSAGE) / SECONDS_MESSAGE_FADE

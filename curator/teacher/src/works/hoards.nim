## Keep past states of work that nobody reads, which is `Fault.Hoarded` alone.
##   Undo timeline is such list where it keeps whole states: each collection of memory walks it.
##   State of many small objects costs collection its walk, and state of plain numbers none.
##     So one fault shows as pause in attractor, and as memory alone in Julia set and lace.
##   Storage grows at runtime here, against Article IV.6, since growth is fault itself.
##     Frame without that fault drops what hoard keeps, so fault ends with its pick.

{.experimental: "strictFuncs".}

const  #  Bound hoard, and pace it.
  STATES_MAX = 32  ## Bound states that hoard keeps, as undo timeline of page did (#1698).
  FRAMES_STATE = 4  ## Count frames from one kept state to next.

type Hoard*[T] = object  ## Define past states, newest over oldest once hoard is full.
  states*: seq[T]
  frames*: int  ## Count frames that asked hoard to keep state.


func keep*[T](hoard: var Hoard[T], state: T): int =
  ## Keep copy of state at each `FRAMES_STATE`th frame; copy is no step, so it counts none.
  let place = hoard.frames div FRAMES_STATE mod STATES_MAX
  if hoard.frames mod FRAMES_STATE == 0:
    if place < hoard.states.len: hoard.states[place] = state
    else: hoard.states.add state
  inc hoard.frames


func drop*[T](hoard: var Hoard[T]) =
  ## Drop each state that hoard keeps, so that no later frame pays for them.
  if hoard.states.len == 0: return
  hoard.states.reset
  hoard.frames = 0

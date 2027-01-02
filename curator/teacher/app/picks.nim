## Hold what person picked, behind one door that each change and each restore passes.
##   Page derives its figures from picks, and keys them on revision that this module gives.
##     Revision only rises, and restore takes new one too, since figures of old one are gone.
##       So no two states that page showed share one (Article II.6).
##     Turn of colours takes none, as figures cover frame whatever its colours are.
##   Picks are one plain value, so undo and later file keep them whole and copy them.

{.experimental: "strictFuncs".}

import ../src/works


const  #  Fix how far one act and one frame go, so that page and window go alike.
  TURN_LEAST* = 1e-6  ## Give least turn of colours that person can ask for; less is rounding.
  TURN_STEP* = 0.05  ## Turn colours by this at each step of key, and at each notch of wheel.
  SECONDS_FRAME_MOST* = 0.1
    ## Bound time that one frame moves picture by, so that late one shows no leap.

type  #  Define what person picked, and state that holds it behind one door.
  Picks* = object  ## Define what person picked.
    work*: WorkDrawn
    faults*: Faults  ## Hold faults that each frame takes; none makes it lean.
    turns*: array[WorkDrawn, float]  ## Hold place of slider for each picture, in whole turns.

  Picked* = object  ## Define picks that page shows now.
    picks: Picks
    count_changes: int  ## Count changes of picture or faults, restores among them.

func now*(picked: Picked): Picks = picked.picks
  ## Give copy of picks that hold now, for act that changes one of them.
  ##   Page reads one pick through routine of its own, since call that returns whole value makes
  ##       new one on page each time, `lent` too.

func work*(picked: Picked): WorkDrawn = picked.picks.work
  ## Read picked picture.

func faults*(picked: Picked): lent Faults = picked.picks.faults
  ## Read picked faults in place, since frame reads them and page copies set that it returns.

func turn*(picked: Picked): float = picked.picks.turns[picked.picks.work]
  ## Read place of slider for picked picture, in whole turns.

func revision*(picked: Picked): int = picked.count_changes
  ## Give revision that figures of picture and faults are keyed on.


func put*(picked: var Picked, picks: Picks) =
  ## Put picks in place of those before; each act and each restore passes here.
  let is_other = picks.work != picked.picks.work or picks.faults != picked.picks.faults
  if is_other: inc picked.count_changes
  picked.picks = picks

func turnTo*(picked: var Picked, place: float) = picked.picks.turns[picked.picks.work] = place
  ## Turn colours of picture to place of slider, in place.
  ##   Slider calls it at each move, and copy of picks there would show on panel as fault.

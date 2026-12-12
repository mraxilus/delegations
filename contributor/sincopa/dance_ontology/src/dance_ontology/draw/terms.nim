## Name what drawing of couple is made of: sides, levels, holds.
##
##   This is vocabulary that rules speak in, and drawing replicates.
##     Explorer and workbench both draw with it.
##       So words stand where drawing is, and ledger stays where argument is.
##       Ledger is `design/rules.nim`, which re-exports this.
##   Settle table encodes rules 4 and 5, and Architect's high lock, once.
##     Where hand lands is derived from it, never restated.
##     So is which way it winds there, and which way its line goes round.
##     Cost of one table: reader of `body` or `route` follows lookup here
##         to see what dance says.  Accepted -- alternative is same
##         fact written twice, where one copy can break rule other keeps.
##   `Dancer`, `Level` and `Modifier`, with their words, are model's (`../rotation`).
##     This re-exports them, so drawing and model hold one of each.
##     Cost: drawing, and so Explorer's script, compiles `rotation` to read three enums.
##       Accepted -- alternative is copy of each, kept in step by hand (Article II.9).
##   `draw/scene` imports only this one, and reaches model through `frame`.
##     It translates model's `Side` and `Site` into `Arm` for frame picture.
##     So does `map` for its inks, and workbench where it reads Explorer's frames.

{.experimental: "strictFuncs".}

import std/options

import ../measure

from ../rotation import Dancer, Level, Modifier, word

export Dancer, Level, Modifier, word


type  #  Define words of rules: sides, slots, settles, and holds of each lead hand.
  Arm* {.pure.} = enum  ## Define side of body, and so one hand of dancer.
    Left = "L", Right = "R"  ## Spell each side as markup's own key letter: `$` gives it.
  Slot* {.pure.} = enum  ## Define one of three spots hand can settle on side.
    Front,  ## Settle hand slightly towards dancer's own front.
    Default,  ## Settle hand where arm hangs.
    Back  ## Settle hand slightly towards dancer's own back.
  Whose* {.pure.} = enum  ## Define which dancer's side settling hand lands on.
    Own, Other
  Sends* {.pure.} = enum  ## Define which way round body hold sends its line.
    FrontWay, BackWay
  Settle* = tuple  ## Define what one lock or wrap does to its hand and its line.
    whose: Whose  ## Hold whose side hand settles on.
    slot: Slot  ## Hold how far round that side it sits.
    sends: Option[Sends]
      ## Hold which way round body line goes; none where no rule sends it, and line goes short way.

  Holds* = array[Arm, Option[Arm]]
    ## Define what each lead hand holds: follow's own side, where one is held.
    ##   Both hands are `Arm`, where model keeps them apart as `Side` and `Site`.
    ##     Cost: compiler takes follow's hand where lead's is meant, as model's types refuse.
    ##     Accepted for now: drawing and workbench index both by side of body.
    ##       They do so wherever they read `Holds`.
    ##       Two distinct enums are open (Article IV.2, `PROVENANCE.md`, Rules deferred).
  Levels* = array[Arm, Option[Level]]
    ## Define level of each held connection, where one has been said.
  Modifiers* = array[Arm, Option[Modifier]]
    ## Define whether each connection locks or wraps, where that has been said.


func settleHold*(level: Option[Level], modifier: Option[Modifier]): Option[Settle] =
  ## Get what this hold does to its hand and its line.
  ##   Result stands only where rules 4 and 5, or Architect's high lock, say anything.
  ##   Rules 4 and 5 name *other* hand.
  ##   High lock folds arm in front, hand on top of same shoulder (Architect, 2026-10-22).
  ##     So its hand settles in front slot of its own side, and no rule sends its line.
  ##   Hold that names no level, or level without lock or wrap, has no settle.
  ##     There is no knowing which spot it means (rule 2's reading).
  ##   `above` never locks or wraps (rule 8), so it has no settle either.
  if level.isNone or modifier.isNone:
    return none(Settle)
  let settled: Option[Settle] =
    case level.get
    of Level.Low:
      case modifier.get
      of Modifier.Wrap: some (Whose.Other, Slot.Front, some(Sends.FrontWay))  # rule 4
      of Modifier.Lock: some (Whose.Other, Slot.Back, some(Sends.BackWay))  # rule 5
    of Level.High:
      case modifier.get
      of Modifier.Wrap: some (Whose.Other, Slot.Front, some(Sends.FrontWay))  # rule 4
      of Modifier.Lock: some (Whose.Own, Slot.Front, none(Sends))  # Architect, 2026-10-22
    of Level.Above:
      none(Settle)  # rule 8
  settled


func isMadeRoundBody*(level: Option[Level], modifier: Option[Modifier]): bool =
  ## Test whether this lock or wrap is made by its line going round body.
  ##   Rule 7 asks that of every lock and wrap but high lock (rule 41).
  ##   High lock folds arm at elbow, elbow in front of shoulder and hand on top of same shoulder.
  ##     So no line round body makes it (Architect, 2026-10-22).
  settleHold(level, modifier).isSome and
      not (level == some(Level.High) and modifier == some(Modifier.Lock))

const WRAP_MIN* = 170'deg
  ## Set least angle line must hug body for lock or wrap to be one at all.
  ##   Rule 7 asks for `"no less than just under 1/2 of the circumference"`, of every lock
  ##       and wrap but high lock (rule 41, `isMadeRoundBody`).
  ##   Larger arc of each single hold falls at one of seven angles, at each quarter turn of follow.
  ##     They are 0, 51, 90, 132, 135, 141 and 180 degrees.
  ##   So any threshold between 141 and 180 picks out same set.
  ##     Value 170 sits squarely in that gap, and `checks` asserts gap holds.


func other*(arm: Arm): Arm =
  ## Get opposite side.
  if arm == Arm.Left: Arm.Right else: Arm.Left


func word*(slot: Slot): string =
  ## Write slot as pages say it.
  case slot
  of Slot.Front: "front"
  of Slot.Default: "default"
  of Slot.Back: "back"


func nameHand*(arm: Arm): string =
  ## Write follow's hand as hold names it.
  ##   Lower case, because case carries meaning across whole project:
  ##       lead's hands are `Left` and `Right`, follow's `left` and `right`.
  if arm == Arm.Left: "left" else: "right"

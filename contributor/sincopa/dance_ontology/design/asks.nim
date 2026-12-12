## List what each still card of Reference asks of body simulation.
##   Each card asks which hands are joined, who turns, and how far from rest.
##   So it asks whose crown joined hands are carried over.
##
##   One list, so card is asked same question wherever it is asked.
##     `design/modelled` reads it to answer each card, and `design/rig` to record each.
##     Second place enumerating cards would be second place to get one wrong.
##   Keyed by question, never by card's own name.
##     Page folds duplicate pictures together and hands out identifiers, and it alone does that.

{.experimental: "strictFuncs".}

import std/[options, strformat]

import ../simulation/[body, hold]
import ../src/dance_ontology/frame
import ../src/dance_ontology/draw/terms
from ../src/dance_ontology/draw/pose import About
from ../src/dance_ontology/draw/route import isSwanFaceToBack, armOver, straightArm
from ../src/dance_ontology/measure import `'deg`, `'turns`, `*`, `-`, `=~`, Turns, TurnsSimulation
import ./parts


type  #  Define rest simulation is told, and one still card it is asked.
  Rest* {.pure.} = enum  ## Define rest simulation stands couple at: no other is asked.
    FaceToFace, FaceToBack

  StillAsk* = object  ## Define one still card, as simulation is asked it.
    key*: string  ## Hold question's key, as page keys its own pictures.
    links*: seq[Link]
    turns*: TurnsSimulation  ## Hold how far `who` turns from where hold rests.
    rest*: Rest  ## Name rest hold stands at (`parts.facingRest`), as simulation is told it.
    who*: Body  ## Name who simulation turns: dancer at centre of turn.
    head*: Body  ## Name whose crown joined hands go over: one who turns.
                    ##   Connection goes round dancer whose facing turns against it.
    is_either_way*: bool  ## Tell whether couple may be wound to this facing either way about:
                    ##     card that draws same picture turned either way fixes neither.
    over*: Option[body.Arm]  ## Name lead's arm card lays over at lead's crossing, or none.
                             ##   Still holds only where pose lays it so (`walk.standsAt`).
    straight*: Option[body.Arm]
      ## Name lead's arm swan's card draws straight through other's hoop, or none.
      ##   Still holds only where pose winds hoop so (`walk.standsAt`)
      ##       and plan draws it there (`plan`).


func toBodySimulation(who: terms.Dancer): Body =
  ## Convert `terms`' `Dancer` to dancer of body simulation.
  ##   Two enums are named `Dancer` in this tree, `terms`' and `rotation`'s.
  ##   `parts.MANNERS` carries `terms`' one, beside `rotation`'s `About`.
  if ord(who) == ord(terms.Dancer.Lead): Body.One else: Body.Two


func otherThan(who: Body): Body =
  ## Name other dancer of two.
  if ord(who) == ord(Body.One): Body.Two else: Body.One


func toArm*(arm: terms.Arm): body.Arm =
  ## Translate drawing's arm into simulation's.
  if ord(arm) == ord(terms.Arm.Left): body.Arm.Left else: body.Arm.Right


func toLinks*(holds: Holds): seq[Link] =
  ## Read `parts`'s hold table: index is lead's arm, value is follow's it joins.
  for lead, follow in holds.pairs:
    if follow.isSome:
      result.add Link(ends: [(Body.One, terms.Arm(lead).toArm), (Body.Two, follow.get.toArm)])

func toTurnsSimulation*(wind: Turns): TurnsSimulation = TurnsSimulation(-float(wind))
  ## Read page's turn as simulation's.
  ##   Page counts clockwise seen from above (`rotation.wayTurn`, "how drawings see couple").
  ##   Simulation counts anticlockwise (`body.turned`).
  ##   Every wind is flipped here, in one place, before it is asked.
  ##     Held at build time: no slot of `TurnsSimulation` takes `Turns` (Article IV.2).
  ##     Rejected: flipping for chains alone, which stands every other card as its picture's mirror.


func toRest*(facing: Facing): Rest =
  ## Convert facing hold rests at to rest simulation is told: Face-to-face, or Face-to-back.
  ##   Simulation stands couple at no other rest, and no card asks one: any other is defect.
  case facing
  of Facing.FaceToFace: Rest.FaceToFace
  of Facing.FaceToBack: Rest.FaceToBack
  else: raise newException(Defect, &"Simulation rests couple at no `{facing.name}`.")


func toFacing*(rest: Rest): Facing =
  ## Convert rest simulation is told back to facing page names.
  case rest
  of Rest.FaceToFace: Facing.FaceToFace
  of Rest.FaceToBack: Facing.FaceToBack

func isRestAway*(rest: Rest): bool = rest == Rest.FaceToBack
  ## Say rest as simulation is told it: follow turned half, which simulation calls `away`.

func isRestAway*(ask: StillAsk): bool = isRestAway(ask.rest)
  ## Say card's rest as simulation is told it.


func turner*(manner: Manner, amount: Turns): tuple[who: Body, turns: TurnsSimulation] =
  ## Find who simulation turns for this manner, and how far in its own sense.
  ##   Page turns manner's own dancer `amount` turns clockwise.
  ##   Axis turn is walker's own: they turn on spot, and partner stays where they stand.
  ##   Orbit keeps walker facing centre (rule 32).
  ##     So walker's relation to connection never changes, and centre dancer's does.
  ##     Physically, dancer at centre turns other way about.
  ##     Architect's reading.
  ##     Simulation turns that dancer, and connection goes round them and over their crown.
  ##     Card draws same: orbit lands on picture partner's axis turn reaches
  ##         (`parts.LUT_ROUND_BY_MANNER`).
  let walker = MANNERS[manner].who.toBodySimulation
  if MANNERS[manner].about == About.Axis: (walker, toTurnsSimulation(amount))
  else: (otherThan(walker), toTurnsSimulation(-amount))


func stillAsks*(): seq[StillAsk] =
  ## List every still card, in page's own order.
  ##   Order: standard diagram, single-hand positions, then both chains.

  # Ask `A`, standard diagram: eight frames, each drawn at two facings.
  #   `twist` names facing *drawn*, and not half turns from frame's own rest.
  #     Nought is Face-to-face, and one is Face-to-back.
  #     Frame that rests Face-to-back is therefore at rest at twist of one.
  #     It is half turn from rest at nought.
  #     A10 and A12 read "at rest" for that reason.
  #     Rejected: reading `twist` as half turns from rest, which calls A10 and A12 unreachable.
  #   A17 is last frame drawn turned other way about, and is asked so.
  #   Card whose picture is same turned either way fixes neither way.
  #     It is asked either way (`either`).
  #     Half turn from rest is half turn whichever way couple took it.
  #     Same reading page makes when it decides whether to draw frame turned other way at all (A17).
  func amountFor(target: Frame, twist: int): Turns =
    ## Say how far frame winds from its rest to facing `twist` draws: nought or half turn.
    if facingTwist(twist) == some(facingRest(target)): 0'turns else: 0.5'turns

  #   Frame that names one connection over turns whichever way puts that one over.
  #     Chain names its positions same way (`route.armOver`): left over at positive wind.
  #     So frame fixes way about, though it draws same picture either way.
  #     Drawing puts frame's own connection over whichever way couple turned.
  #     Rejected: asking it either way, which stands A11 in A09's crossing, left over right.
  func sense(target: Frame): float =
    ## Say which way frame's half turn goes: right over winds other way.
    if target.over.isSome and target.over.get == Side.Right: -1.0 else: 1.0

  #   Wound frame of two connections lays one over at first crossing, by its wind.
  #     Chain does same (`route.armOver`).
  #     Frame that names its own winds whichever way puts it over.
  func armOverFrame(target: Frame, wind: Turns): Option[body.Arm] =
    ## Say which of lead's arms card lays over, or none where it names none.
    ##   Reads `route.armOver`, which names arm of chain, for card's own frame.
    if wind =~ 0'turns or target.toHolds.toLinks.len < 2: none(body.Arm)
    else: some(armOver(wind).toArm)

  for i, target in FRAMES:
    for twist in [0, 1]:
      let amount = amountFor(target, twist)
      result.add StillAsk(
        key: &"A{i * 2 + twist + 1:02}",
        links: target.toHolds.toLinks,
        turns: toTurnsSimulation(sense(target) * amount),
        rest: toRest(facingRest(target)),
        who: Body.Two,
        head: Body.Two,
        is_either_way: not (amount =~ 0'turns) and target.over.isNone and isDrawnEitherWay(target),
        over: armOverFrame(target, sense(target) * amount),
      )
  block:
    let target = FRAMES[^1]
    result.add StillAsk(
      key: "A17",
      links: target.toHolds.toLinks,
      turns: toTurnsSimulation(-amountFor(target, 1)),
      rest: toRest(facingRest(target)),
      who: Body.Two,
      head: Body.Two,
      over: armOverFrame(target, -amountFor(target, 1)),
    )
  # Ask `B`: four single-hand holds, four manners, four quarters.
  #   Page turns every manner's own dancer clockwise (`parts.quarterPose`).
  #   Simulation turns whoever `turner` says, so each card stands as drawn.
  #     Lead who turned has follow at their side.
  #   Rejected: turning follow alone, which stands lead's turn with follow ahead.
  #     It also stands orbit with hands over walker's crown.
  #     So twin cards of one picture stand two poses.
  for single_index, single in SINGLES:
    for manner in Manner:
      for quarter in 0..<QUARTERS_ROUND:
        let (who, turns) = turner(manner, float(quarter) / float(QUARTERS_ROUND) * 1'turns)
        result.add StillAsk(
          key: &"st_{MANNERS[manner].tag}_{single_index}_{quarter}",
          links: single.holds.toLinks,
          turns: turns,
          rest: toRest(facingRest(single.holds)),
          who: who,
          head: who,
          over: none(body.Arm),
        )
  # Ask `C` and `D`: two chains, seven positions each, half turn apart.  Each wound position names
  #     lead's arm on top at first crossing by its wind (`route.armOver`).  Swan, each end of
  #     chain, names arm it draws straight too, as its facing sets it (`route.straightArm`).
  for (tag, arms) in [("C", HAND_TO_HAND), ("D", PAIRED)]:
    for i, wind in STEPS:
      result.add StillAsk(
        key: &"{tag}{i + 1:02}",
        links: arms.toLinks,
        turns: toTurnsSimulation(wind),
        rest: toRest(facingRest(arms)),
        who: Body.Two,
        head: Body.Two,
        over: (if wind =~ 0'turns: none(body.Arm) else: some(armOver(wind).toArm)),
        straight: (if i in [STEPS.low, STEPS.high]:
                     some(straightArm(wind, isSwanFaceToBack(arms)).toArm)
                   else: none(body.Arm)),
      )

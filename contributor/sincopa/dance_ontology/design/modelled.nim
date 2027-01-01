## Ask body simulation about every card Reference draws, and write down which it agrees with.
##
##   Reference carries two badges on each cell.  `approved` is Architect's, given by eye
##       on floor.  Other is simulation's, and `modelled.json` records what it reads: whether
##       simulation reaches each card.  Goal is both at hundred per cent, and gap between them
##       is work left.
##     Simulation's badge reads *not modelled* where simulation misses any of card.
##     It reads *unconfirmed* where it reaches card whole.
##     It reads *modelled* only once card's name is in `CONFIRMED` too (`reference_page`).
##   Written here rather than on page because asking simulation costs minutes and page is
##       markup.
##   Badge must not touch snapshots.  `reference_page.drawing` cuts cards back out of built
##       page by collecting their `svg` elements alone.  So badge outside drawing changes no
##       snapshot, and no approved card is re-drawn by adding this.
##   Answers are keyed by question, never by card's own name.  Page already folds
##       duplicate pictures together and hands out identifiers.  Second place doing
##       that would be second place to get it wrong.
##   Four manners are two motions.  Orbit keeps walker facing centre, so it is physically
##       turn of dancer at centre, other way about.  Architect's reading, and it is what
##       `simulation/rigid` is asked (`asks.turner`).  Connection goes round dancer who
##       turns, so hands go over their crown, orbit or not.
##   Card simulation has not been asked about is absent, and gets no badge.  So unasked reads as
##       unasked rather than as disagreement.
##   Answers are kept with stamp of physics, questions and this verb (`design/stamps`).
##     Verb whose stamp is unchanged asks nothing again.  Its questions share one queue with
##         rig's jobs (`design/record`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, options, os, sequtils, strformat, tables]

import ../simulation/[body, hold, rig, walk]
from ../src/dance_ontology/draw/route import isSwanFaceToBack, straightArm
from ../src/dance_ontology/draw/terms import Holds
from ../src/dance_ontology/measure import `'turns`, `*`, `<`, `=~`, abs, Turns, TurnsSimulation
import ./[asks, parts, stamps]


const  #  Name file of answers, and band every card is asked over.
  PATH_MODELLED* = currentSourcePath().parentDir / "modelled.json"
    ## Name file where answers are kept, with their stamp.
  CROWN = Band.Crown
    ## Ask every card over crown band.
    ##   Sections `B` to `G` are drawn over crown.  `design/parts` picks `ABOVE_BOTH` for
    ##       chains and `ABOVE_ONE`/`ABOVE_OTHER` for singles.  Section `A` draws no level, and
    ##       is asked over crown too, so no card asks about any other band.

type Question* = object  ## Define one card's question, as data, so threads may share it.
  key*: string
  links*: seq[Link]
  is_away*: bool
  is_still*: bool  ## Mark still card: whether pose holds; else whether couple carry.
  turns*: TurnsSimulation  ## Hold how far `who` turns: to still, or carried.
  is_either_way*: bool  ## Mark still that fixes no way about: wound either way.
  who*, head*: Body  ## Name who turns, and whose crown hands go over: one dancer.
  over*: Option[Arm]  ## Name lead's arm still card lays over, or none.
  straight*: Option[Arm]  ## Name lead's arm swan's card draws straight, or none.


func askMoving(
  key: string, links: seq[Link], is_away: bool, manner: Manner, amount: Turns, straight = none(Arm)
): Question =
  ## Ask whether this hold carries this far under this manner.
  ##   Page turns manner's own dancer `amount` turns clockwise (`asks.turner`).
  ##   Couple stand for turn they are about to take, so question goes straight to
  ##       `walk.reaches`.  It asks it of every distance couple may stand at, and
  ##       answers at first that carries it.  Sweeping once and reading several
  ##       answers off it would be cheaper.  But it would pin whole manner to one
  ##       distance again, which is what Architect ruled against.
  ##   Card that ends at swan names pair its card draws straight (`straightAtSwan`).
  ##     It asks for that swan where turn ends (`isAnswered`).
  let (who, turns) = turner(manner, amount)
  Question(
    key: key,
    links: links,
    is_away: is_away,
    is_still: false,
    turns: turns,
    who: who,
    head: who,
    over: none(Arm),
    straight: straight,
  )


func straightAtSwan(holds: Holds, wind: Turns): Option[Arm] =
  ## Name lead's arm that card of swan draws straight, or none (`route.straightArm`).
  ##   Arm is named where chain wound to page's `wind` ends at swan, its end (rule 31).
  ##   Page's wind and not turn of manner's own dancer.
  ##     Every manner reaches same seven positions (rule 32).
  ##     So swan at end is still of that wind (`asks.stillAsks`).
  if abs(wind) =~ abs(STEPS[^1]): some(straightArm(wind, isSwanFaceToBack(holds)).toArm)
  else: none(Arm)


func questions*(): seq[Question] =
  ## List every card simulation can be asked about, in page's own order.
  ##   Key each as page keys its own pictures.
  # Ask every still, as `asks` lists them: wound to its facing and asked whether
  #     pose holds there.
  for ask in stillAsks():
    result.add Question(
      key: ask.key,
      links: ask.links,
      is_away: ask.isRestAway,
      is_still: true,
      turns: ask.turns,
      is_either_way: ask.is_either_way,
      who: ask.who,
      head: ask.head,
      over: ask.over,
      straight: ask.straight,
    )

  # Ask `B` and `E`: four single-hand holds, four manners, four quarters, moving.  Page walks
  #     every manner's own dancer clockwise, one quarter per card (`parts.singleTurnParts`).
  #   Rejected: turning by chain's sense.  It walks lead's own turn and lead's orbit
  #       anticlockwise where caption says clockwise.
  for connection, single in SINGLES:
    let links = single.holds.toLinks
    for manner in Manner:
      let tag = MANNERS[manner].tag
      for quarter in 0..<QUARTERS_ROUND:
        result.add askMoving(
          &"tr_{tag}_{connection}_{quarter}_{(quarter + 1) mod QUARTERS_ROUND}",
          links,
          isRestAway(facingRest(single.holds).toRest),
          manner,
          float(quarter + 1) / float(QUARTERS_ROUND) * 1'turns,
        )
      result.add askMoving(
        &"rd_{tag}_{connection}",
        links,
        isRestAway(facingRest(single.holds).toRest),
        manner,
        1'turns,
      )

  # Ask `F` and `G`: each chain under each manner, whole chain and each half of it.
  #   These are moving cards.  So they are asked whether couple carry along them
  #       rather than whether pose stands there.
  for (key, arms) in [("h", HAND_TO_HAND), ("p", PAIRED)]:
    let
      links = arms.toLinks
      is_away = isRestAway(facingRest(arms).toRest)
    for manner in Manner:
      let
        tag = MANNERS[manner].tag
        sense = windSense(manner)
      # Page walks chain by manner's own dancer, `windSense` half turns per step
      #     (`parts.chainTurnParts`).
      result.add askMoving(&"{key}c_{tag}", links, is_away, manner, sense * STEPS[^1],
                        straightAtSwan(arms, STEPS[^1]))
      for i in 0 ..< STEPS.len - 1:
        # Ask each edge at its *furthest* wound end, with its own sign, since edge is walked entire.
        #   Rejected: asking where edge finishes.  It reads edge leaving far swan as easy as its
        #       near end.  It reads its mirror, arriving at other swan, as hard as its far one.
        let far = (if abs(STEPS[i]) > abs(STEPS[i+1]): STEPS[i]
                   else: STEPS[i+1])
        result.add askMoving(&"{key}w_{tag}_{i}", links, is_away, manner, sense * far,
                          straightAtSwan(arms, far))


proc isAnswered*(question: Question): bool =
  ## Tell whether simulation models one card.
  ##   Carried walk asks first, since it answers most cards in seconds.
  ##   Planned way asks only where walk stops, since that pays minutes per card.
  if question.is_still:
    isHoldingAt(
      HUMAN,
      CROWN,
      question.links,
      question.turns,
      question.is_away,
      question.head,
      is_either_way = question.is_either_way,
      who = question.who,
      over = question.over,
      straight = question.straight,
    ) or isPlannedHolding(
      HUMAN,
      CROWN,
      question.links,
      question.turns,
      question.is_away,
      question.head,
      is_either_way = question.is_either_way,
      who = question.who,
      over = question.over,
      straight = question.straight,
    )
  else:
    # Ask moving card that ends at swan for that swan where turn ends.
    let swan =
      if question.straight.isSome: some((straight: question.straight.get, turns: question.turns))
      else: none(Swan)
    isReaching(
      HUMAN,
      CROWN,
      question.links,
      question.turns,
      is_away = question.is_away,
      who = question.who,
      head = question.head,
      swan = swan,
    ) or isPlannedReaching(
      HUMAN,
      CROWN,
      question.links,
      question.turns,
      is_away = question.is_away,
      who = question.who,
      head = question.head,
      swan = swan,
    )

proc stampModelled*(): string = stampRecording(currentSourcePath(), questions().mapIt($it))
  ## Stamp answers carry: physics, this verb, and every question.


func assembleModelled*(stamp: string, told: OrderedTable[string, bool]): string =
  ## Format recording as file keeps it: stamp, then each card's answer in page's order.
  var said = newJObject()
  for id, is_modelled in told:
    said[id] = %is_modelled
  pretty(%*{"stamp": stamp, "answers": said}) & "\n"

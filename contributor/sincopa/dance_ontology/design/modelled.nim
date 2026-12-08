## Ask body simulation about every card Reference draws, and write down which it agrees with.
##
##   Reference carries two badges on each cell.  `kept` is Architect's, given by eye
##     on floor.  Other is simulation's, and `modelled.json` records what it reads: whether
##     simulation reaches each card.  Goal is both at hundred per cent, and gap between them
##     is work left.
##     Simulation's badge reads *not modelled* where simulation misses any of card,
##       *unconfirmed* where it reaches card whole, and *modelled* only once card's name is
##       in `CONFIRMED` too (`reference_page`).
##   Written here rather than on page because asking simulation costs minutes and page is
##     markup.
##   Badge must not touch fixtures.  `reference_page.drawing` cuts cards back out of built
##     page by collecting their `svg` elements alone, so badge outside drawing changes no
##     fixture, and no kept card is re-drawn by adding this.
##   Answers are keyed by question, never by card's own name: page already folds
##     duplicate pictures together and hands out identifiers, and second place doing
##     that would be second place to get it wrong.
##   Four manners are two motions.  Orbit keeps walker facing centre, so it is physically
##     turn of dancer at centre, other way about.  Architect's reading, and it is what
##     `simulation/rigid` is asked (`asks.turner`).  Connection goes round dancer who
##     turns, so hands go over their crown, orbit or not.
##   Card simulation has not been asked about is absent, and gets no badge: unasked reads as
##     unasked rather than as disagreement.
##   Answers are kept with stamp of physics, questions and this verb (`design/stamps`), and
##     verb whose stamp is unchanged asks nothing again.  Its questions share one queue with
##     rig's jobs (`design/record`).

{.experimental: "strictFuncs".}

when compileOption("profiler"): import std/nimprof

import std/[json, options, os, sequtils, strformat, tables]

import ../simulation/[body, hold, rig, walk]
from ../src/dance_ontology/draw/route import isSwanFaceToBack, straightArm
from ../src/dance_ontology/draw/terms import Holds
from ../src/dance_ontology/measure import `'turns`, `*`, `<`, `=~`, abs, Turns
import ./[asks, parts, stamps]


const KEPT_MODELLED* = currentSourcePath().parentDir / "modelled.json"
  ## Name file where answers are kept, with their stamp.


const CROWN = Band.Crown
  ## Ask every card over crown band.
  ##   Sections `B` to `G` are drawn over crown: `design/parts` picks `ABOVE_BOTH` for
  ##     chains and `ABOVE_ONE`/`ABOVE_OTHER` for singles.  Section `A` draws no level, and
  ##     is asked over crown too, so no card asks about any other band.


type Question* = object  ## Define one card's question, as data, so threads may share it.
  key*: string
  links*: seq[Link]
  is_away*: bool
  is_still*: bool  ## Mark still card: whether pose holds; else whether couple carry.
  turns*: Turns  ## Hold how far `who` turns, simulation's own sense: to still, or carried.
  is_either_way*: bool  ## Mark still that fixes no way about: wound either way.
  who*, head*: Body  ## Name who turns, and whose crown hands go over: one dancer.
  over*: Option[Arm]  ## Name lead's arm still card lays over, or none.
  straight*: Option[Arm]  ## Name lead's arm swan's card draws straight, or none.


func moving(
  key: string, links: seq[Link], is_away: bool, manner: Manner, amount: Turns, straight = none(Arm)
): Question =
  ## Ask whether this hold carries this far under this manner, page turning manner's own
  ##   dancer `amount` turns clockwise (`asks.turner`).
  ##   Couple stand for turn they are about to take, so question goes straight to
  ##     `walk.reaches`, which asks it of every distance couple may stand at and
  ##     answers at first that carries it.  Sweeping once and reading several
  ##     answers off it would be cheaper, but it would pin whole manner to one
  ##     distance again, which is what Architect ruled against.
  ##   Card that ends at swan names pair its card draws straight (`straightAtSwan`), and asks
  ##     for that swan where turn ends (`answered`).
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
  ## Name lead's arm that card of swan draws straight, where chain wound to page's `wind`
  ##   ends at swan, its end (rule 31), or none (`route.straightArm`).
  ##   Page's wind and not turn of manner's own dancer, since every manner reaches same seven
  ##     positions (rule 32): swan at end is still of that wind (`asks.stillAsks`).
  if abs(wind) =~ abs(STEPS[^1]): some(straightArm(wind, isSwanFaceToBack(holds)).toArm)
  else: none(Arm)

func questions*(): seq[Question] =
  ## List every card simulation can be asked about, keyed as page keys its own pictures, in
  ##   page's own order.
  # Every still, as `asks` lists them: wound to its facing and asked whether
  # pose holds there.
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

  # `B` and `E`: four single-hand holds, four manners, four quarters, moving.  Page walks
  # every manner's own dancer clockwise, one quarter per card (`parts.singleTurnParts`).
  #   Turned by chain's sense instead, lead's own turn and lead's orbit went anticlockwise
  #     where caption says clockwise.
  for connection, single in SINGLES:
    let links = single.holds.toLinks
    for manner in Manner:
      let tag = MANNERS[manner].tag
      for quarter in 0..<QUARTERS_ROUND:
        result.add moving(
          &"tr_{tag}_{connection}_{quarter}_{(quarter + 1) mod QUARTERS_ROUND}",
          links,
          isRestAway(facingRest(single.holds)),
          manner,
          float(quarter + 1) / float(QUARTERS_ROUND) * 1'turns,
        )
      result.add moving(
        &"rd_{tag}_{connection}",
        links,
        isRestAway(facingRest(single.holds)),
        manner,
        1'turns,
      )

  # `F` and `G`: each chain under each manner, whole chain and each half of it.
  #   These are moving cards, so they are asked whether couple carry along them
  #   rather than whether pose stands there.
  for (key, arms) in [("h", HAND_TO_HAND), ("p", PAIRED)]:
    let
      links = arms.toLinks
      is_away = isRestAway(facingRest(arms))
    for manner in Manner:
      let
        tag = MANNERS[manner].tag
        sense = windSense(manner)
      # Page walks chain by manner's own dancer, `windSense` half turns per step
      # (`parts.chainTurnParts`).
      result.add moving(&"{key}c_{tag}", links, is_away, manner, sense * STEPS[^1],
                        straightAtSwan(arms, STEPS[^1]))
      for i in 0 ..< STEPS.len - 1:
        # Edge is walked entire, so what it asks of couple is its *furthest*
        # wound end, kept with its own sign, and not where it happens to
        # finish.  Chain runs from swan in to frame and out to other swan, so
        # magnitude falls then rises: asking destination alone made first edge,
        # which leaves far swan, read as easy as its near end, while last edge,
        # which arrives at other swan, read as hard as its far one.  Architect
        # saw it at once -- they are same edge mirrored.
        let far = (if abs(STEPS[i]) > abs(STEPS[i+1]): STEPS[i]
                   else: STEPS[i+1])
        result.add moving(&"{key}w_{tag}_{i}", links, is_away, manner, sense * far,
                          straightAtSwan(arms, far))

# Mutable and global: thread takes one argument, so workers write into slots allotted here.
proc answered*(question: Question): bool =
  ## Tell whether simulation models one card: carried walk first, since it answers most cards in
  ##   seconds, and planned way only where it stops, since that pays minutes per card.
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


proc modelledStamp*(): string = stampRecording(currentSourcePath(), questions().mapIt($it))
  ## Stamp answers carry: physics, this verb, and every question.


func kept*(stamp: string, told: OrderedTable[string, bool]): string =
  ## Format recording as file keeps it: stamp, then each card's answer in page's order.
  var said = newJObject()
  for id, is_modelled in told:
    said[id] = %is_modelled
  pretty(%*{"stamp": stamp, "answers": said}) & "\n"

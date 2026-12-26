## Describe rotation axis of ontology, which is not finished.
##
## Workbook has twelve turn sheets, and all twelve are empty.
##   Each is one combination of who turns, which way, and how far.
##     Who turns is lead or follow, and way is left or right.
##     How far is half, one, or one-and-a-half turns.
##   This module is what hand-to-hand model says about them before any of
##       them is filled in.
##   Kept separate so that nothing uncertain leaks into `frame.nim` or
##       `transition.nim`.
##     Cost of separation: turned couple is `StateFrame`, not `Frame`.
##       So every consumer of turning joins two models at seam `rest` marks.
##       Accepted -- certain half stays checkable against workbook while
##           this half is still being measured.
##
## Quantity rotation adds is *twist*: how far follow's body has turned
##     relative to lead's.
##   It is one number for couple rather than one per arm.
##     Both bodies are rigid, so both arms see same relative rotation.
##     Cost of one number for couple: model cannot say which dancer's motion stored twist.
##       It can say only how much is stored.
##       Accepted -- half of workbook's twelve sheets land where other half do.
##         So sheets do not say either.
##   Two consequences follow without any measurement:
##     Rotation of whole couple stores no twist.
##       So couple can travel round floor all night without unwinding.
##     Parity of twist decides geometry hand-to-hand model rests on.
##       At half turn follow's back is to lead, and their left hand is now on lead's left.
##       Every connection that was crossed is then parallel.
##
## This is also where hand on partner's body belongs.
##   It does not add frame: it takes turn away.
##     Arm already around partner has no twist left to give.
##   And it is what wound arm ends up on, which is what vocabulary's `wrap`
##       and `lock` name.
##
## Above, rules say how far couple turn, so nothing there is measured.
##   Single hand held above turns for ever (rule 16, read through rule 17).
##     Hand turns in grip and stores nothing, so it keeps its orientation alone.
##   Pair held above stands on its chain (rules 28, 30 and 31).
##     Chain is seven frame states half turn apart, from swan to swan.
##     They are counted from neutral of its hold.
##   Low and high keep counts of their blocks: measured low, assumed high (`CAPACITY_ARM`).
##     How far they turn waits on Architect (issue #796, D3).

{.experimental: "strictFuncs".}

import std/[math, options, strutils]

import ./[frame, measure]

export measure



#[ Concepts ]#

type  #  Define turning: who turns, what holds it, where couple land, and why not.
  Dancer* {.pure.} = enum  ## Define one of couple; each rotates independently.
    Lead, Follow

  Level* {.pure.} = enum  ## Define height connection is held at, and so arm is carried at.
    ##   Every level is height (rule 36 of `design/README.md`).
    ##   Which arm passes over which is wrap's business, not level's (rule 38).
    Low,  ## Hold joined hands below shoulders, about torso.
    High,  ## Hold them above shoulders, and below top of head.
    Above  ## Hold connection above head, on axis couple turns about.

  Way* {.pure.} = enum  ## Define which way dancer turns, seen from above.
    Clockwise,
    ClockwiseAnti

  SiteBody* {.pure.} = enum  ## Define place on body arm rests on or wraps around.
    Waist, Torso, Shoulder, Neck

  Modifier* {.pure.} = enum  ## Define what wound arm ends in, which stops it carrying more twist.
    Lock,
      ## Mark arm bent behind back (low), or folded at elbow in front of shoulder (high).
      ##   High lock puts hand on top of same shoulder (Architect, 2026-10-22).
    Wrap
      ## Mark arm crossed round front of body, under (low) or over (high) other arm (rule 38).

  Turn* = object  ## Define one rotation of couple, one entry for each dancer.
    turns*: array[Dancer, HalfTurns]  ## Count half turns, positive to that dancer's right.

  Contact* = object  ## Define one lead hand resting on follow's body.
    side*: Side  ## Name lead hand that rests.
    where*: SiteBody  ## Name place it rests on.

  StateFrame* = object  ## Define frame together with rotation stored in it.
    frame*: Frame
    level*: array[Side, Level]  ## Hold height each arm is carried at.
    contact*: Option[Contact]  ## Hold hand resting on follow's body, which stops turn.
    twist*: HalfTurns  ## Hold follow's rotation less lead's, in half turns.

  Seen* {.pure.} = enum  ## Define where dancer sees other, from their own front.
    ##   Quarter turns clockwise, so turning on spot steps through them in order.
    Ahead, Right, Behind, Left

  Facing* {.pure.} = enum  ## Define sixteen states two dancers stand in to one another.
    ##   One is read off where each sees other (`facing`), which is side each turns to other.
    ##     That side is face, starboard, back or port.
    ##     Name gives Lead's side, then Follow's (`name`), as `GLOSSARY.md` does.
    ##   Lead's side runs slowest, each in order `Seen` runs, so state is its index.
    FaceToFace, FaceToStarboard, FaceToBack, FaceToPort,
    StarboardToFace, StarboardToStarboard, StarboardToBack, StarboardToPort,
    BackToFace, BackToStarboard, BackToBack, BackToPort,
    PortToFace, PortToStarboard, PortToBack, PortToPort

  Refusal* {.pure.} = enum  ## Define what stops turn that cannot be taken.
    Hold,  ## Refuse turn, since what joins couple cannot give that much turn away.
    Arm  ## Refuse turn, since arm cannot carry that much, wherever it has wound up.

  Offer* = object  ## Define one turn out of frame state, taken or refused.
    who*: Dancer  ## Name dancer who turns; other holds their facing.
    amount*: HalfTurns  ## Count half turns, positive to that dancer's right.
    to*: StateFrame  ## Hold where it lands, or would land if it could.
    refused*: Option[Refusal]  ## Say why it cannot be taken, where it cannot.

const  #  Set how far each hold, and each arm, lets couple turn before it binds.
  TURNS_UNBOUNDED* = high(HalfTurns)
    ## Say capacity that limits nothing, as value on capacity axis.
    ##   Named saturation rather than `Option`: capacity is compared with `<=` everywhere.
    ##     Plus infinity is honest answer for "nothing joins bodies", not absence.
    ##     Cost of saturation constant: reader must learn that one value of
    ##         axis means never.  Accepted -- alternative wraps every
    ##         comparison in unwrap for no prevented mistake.
  CAPACITY_SINGLE* = HalfTurns.whole
    ## Hold one full turn on one hand-to-hand connection, low or high.
  CAPACITY_PAIR* = HalfTurns.half  ## Hold half turn on two hand-to-hand connections, low or high.
  END_CHAIN* = 3'ht
    ## Hold turn and half either way of neutral on two connections above: swan, end of chain.
    ##   Glossary's `Chain` is seven frame states half turn apart, with ends and never cycle:
    ##       swan, diamond, cross, neutral, cross, diamond, swan (rules 28, 30 and 31).
    ##   Block of hold, not of arm: arm above runs out of nothing (`capacityArm`).
  CAPACITY_CONTACT* = HalfTurns.nought  ## Hold nothing while hand rests on partner's body.
  CAPACITY_WRAP_LOW* = HalfTurns.half
    ## Hold half turn while arm is wrapped low.  Measured, not derived.
    ##   Jointed-arm simulation is independent witness, not derivation.
    ##     It turns body, and lets arms take most comfortable pose that holds.
    ##     Answers print in `simulation/verdicts.md`, in `The floor's claim` and `Both hands held`.
    ##     Where row disagrees with floor, ruling is Architect's.
  CAPACITY_ARM* = HalfTurns.whole
    ## Hold full turn while arm is anywhere else.
    ##   Measured for low lock; assumed for two high ones, which is next thing to dance.
    ##   Jointed-arm simulation is witness, not derivation.
    ##     Answers print in `simulation/verdicts.md`, in `The floor's claim` and `Both hands held`.
    ##     Where row disagrees with floor, ruling is Architect's.



#[ Geometry ]#

func isFacing*(twist: HalfTurns): bool = twist mod 2 == 0
  ## Test whether partners still face each other after rotation.


func siteCrossed*(side: Side, twist: HalfTurns): Site =
  ## Get follow hand this lead hand reaches only across midline, after
  ##     rotation.
  ##   This is whole of hand-to-hand model's dependence on rotation.
  ##   At half turn follow has turned their back.
  ##     So hand that was across midline is now near one, and every reading of frame flips with it.
  ##     Frames do not change; way they are read does.
  if isFacing(twist): siteCrossed(side) else: siteParallel(side)


func siteParallel*(side: Side, twist: HalfTurns): Site =
  ## Get follow hand this lead hand reaches without crossing, after rotation.
  if isFacing(twist): siteParallel(side) else: siteCrossed(side)



#[ Facings ]#

const LUT_SIDE_BY_SEEN: array[Seen, string] = ["Face", "Starboard", "Back", "Port"]
  ## Hold glossary's word for side dancer turns to other, by where they see other.
  ##   Port and starboard name sides of body, so facing never reads as hold,
  ##       such as `Right-to-left`.
  ##   Copied as `SIDES` in `simulation/words.nim`, which does not import this module.


func sides*(facing: Facing): array[Dancer, Seen] =
  ## Get where each dancer sees other in this facing.
  [Seen(ord(facing) div 4), Seen(ord(facing) mod 4)]


func name*(facing: Facing): string =
  ## Spell facing as glossary does: Lead's side capitalised, then Follow's.
  let seen = sides(facing)
  LUT_SIDE_BY_SEEN[seen[Dancer.Lead]] & "-to-" &
      LUT_SIDE_BY_SEEN[seen[Dancer.Follow]].toLowerAscii


func facing*(seen: array[Dancer, Seen]): Facing =
  ## Name state two dancers stand in, from where each sees other.
  Facing(ord(seen[Dancer.Lead]) * 4 + ord(seen[Dancer.Follow]))


func seenAfter*(turned: array[Dancer, QuarterTurns]): array[Dancer, Seen] =
  ## Get where each sees other after each turns on spot from Face-to-face.
  ##   Turns count quarter turns to that dancer's right.  Dancer turning on
  ##       spot moves nobody, so what each sees follows from own turn alone:
  ##       quarter to right puts other at left.
  for who in Dancer:
    result[who] = Seen(floorMod(-int(turned[who]), 4))



#[ Capacity ]#

func capacityArm*(modifier: Option[Modifier], level: Level): HalfTurns =
  ## Get how much twist arm itself can carry, wherever it has ended up.
  ##   Measured on `Left to left`, one hand: low wrap holds half turn and
  ##       everything else holds full one.
  ##     Arm has to cross torso to wrap low, and it runs out of length before hold does.
  ##     Carried behind back, or up at shoulder or neck, it has further to go.
  ##   This is second of two blocks, and reason there are two.
  ##     First is property of what joins couple, and this one of what arm is doing.
  ##     Which of them binds is what tells wrap from lock -- see `modifier`.
  ##   Arm above head is on axis couple turns about.
  ##     So it has nothing to wind round and nothing to run out of.
  ##     Pair held above stops all same, at swan: that is block of its hold
  ##         (`capacity`), and not of arm.
  if level == Level.Above:
    return TURNS_UNBOUNDED
  if modifier == some(Modifier.Wrap) and level == Level.Low:
    CAPACITY_WRAP_LOW
  else:
    CAPACITY_ARM


func isHeldAbove*(state: StateFrame): bool =
  ## Tell whether some arm holds, and every arm that holds is carried above.
  ##   There rules, and not measurement, say how far couple turn.
  if state.frame.countHolds == 0:
    return false
  for side in Side:
    if state.frame.hold[side].isSome and state.level[side] != Level.Above:
      return false
  true


func isKeepingTwist*(state: StateFrame): bool =
  ## Tell whether frame state keeps how far couple have turned.
  ##   Single hand held above does not: it turns in grip and stores nothing.
  ##     So its orientation is all of its state (rules 16 and 27 of `design/README.md`).
  not (state.frame.countHolds == 1 and state.isHeldAbove)


func offsetNeutral*(target: Frame): HalfTurns =
  ## Get half turns frame stands from neutral of its hold, partners Face-to-face.
  ##   Hand to hand runs parallel Face-to-face, so it rests there: nought.
  ##   Same-name pair crosses once Face-to-face, one arm over other.
  ##     So frame stands at cross, and its rest is Face-to-back (rule 31; glossary's `Rest`).
  ##   Left over right stands on clockwise side of neutral, and its mirror twin on other side.
  ##     That is as Reference names chain (`design/parts.chainFor`).
  if not target.isOverlapping: HalfTurns.nought
  elif target.over == some(Side.Left): HalfTurns.half
  else: -HalfTurns.half


func fromNeutral*(state: StateFrame, twist: HalfTurns): HalfTurns =
  ## Get how far twist stands from neutral, as hold's block counts it (`capacity`).
  ##   Pair held above counts from neutral of its chain (`offsetNeutral`).  Every other
  ##       hold counts from its frame, as it was measured (issue #796, D3).
  if state.isHeldAbove and state.frame.countHolds == 2: twist + state.frame.offsetNeutral
  else: twist


func capacity*(state: StateFrame): HalfTurns =
  ## Get how far from neutral frame state can stand before couple must change it
  ##     (`fromNeutral`).
  ##   Hand on follow's body gives no turn away: it is already around them.
  ##     This is what closed position is.
  ##       So follow's turn out of it needs lead's right hand to leave back first.
  ##   Single hand-to-hand connection is roomiest.
  ##     Both dancers can share turn between their two arms.
  ##   Pair binds at half that, which is why wrap is led from two hands and lock from one.
  ##   Above, rules say it: single hand turns for ever, and pair stops at swan.
  if state.contact.isSome:
    return CAPACITY_CONTACT
  case state.frame.countHolds
  of 0: TURNS_UNBOUNDED  # Nothing joins bodies, so nothing limits turn.
  of 1: (if state.isHeldAbove: TURNS_UNBOUNDED else: CAPACITY_SINGLE)
  else: (if state.isHeldAbove: END_CHAIN else: CAPACITY_PAIR)


func modifier*(twist: HalfTurns): Option[Modifier] =
  ## Get what arms are doing at given twist.
  ##   Size decides, not direction: half turn wraps and full turn locks,
  ##       whichever way it is danced.
  ##   Two cells of `rotations` sheet fit it, and it follows from measured one.
  ##     Low wrap holds half turn and no more (`capacityArm`).
  ##       So arm carried low that is asked for full turn cannot still be wrapped.
  ##       It has to have gone behind back, which is lock.
  ##     Size of turn decides because arm runs out at some size.
  ##   Rejected: rule where direction decides, at either size.
  ##     One way carries arm across front and so wraps.
  ##     Other way carries it behind back and so locks.
  ##     It fits two cells as well, but says nothing of why low wrap binds tighter than low lock.
  ##     It makes wrap and lock two different motions rather than two depths of one.
  ##     Measured `CAPACITY_WRAP_LOW` is what tells two rules apart.
  case int(abs(twist))
  of 0: none(Modifier)
  of 1: some(Modifier.Wrap)
  else: some(Modifier.Lock)


func modifierArm*(twist: HalfTurns, level: Level): Option[Modifier] =
  ## Get what blocks arm at given twist, at height it is carried.
  ##   Only low or high arm is wound round anything.
  ##     Arm over head is on axis.
  ##       So there is nothing for it to be across front of or behind line of.
  ##       It carries no modifier however far couple turns.
  if level == Level.Above: none(Modifier) else: modifier(twist)


func capacityArms*(state: StateFrame, twist: HalfTurns): HalfTurns =
  ## Get how much twist arms of frame state carry between them.
  ##   Tightest arm binds.
  ##     Couple is held together by all of its connections at once.
  ##       So first arm to run out is one that stops turn.
  ##     Only arms that are holding count.
  ##       Free arm is carrying nothing and has nothing to run out of.
  ##   With no arm holding at all, there is nothing to run out.
  ##     Two people who are not touching can each face wherever they like.
  result = TURNS_UNBOUNDED
  for side in Side:
    if state.frame.hold[side].isSome:
      result = min(result, capacityArm(modifierArm(twist, state.level[side]), state.level[side]))


func around*(modifier: Modifier, level: Level): Option[SiteBody] =
  ## Get place on body wound arm is carried around.
  ##   Workbook asks whether upper and lower wrap are separate modifiers.
  ##     They are not: level at which arm is already carried decides where it lands.
  ##       So body site is derived rather than named.
  ##     Vocabulary's own definitions read so:
  ##       Low lock is behind back, and high lock is at shoulder of same arm.
  ##       Low wrap crosses torso, and high wrap goes round neck.
  ##   Nothing, for arm over head: it is on axis rather than around anything.
  ##     So it carries no modifier to begin with.
  if level == Level.Above:
    return none(SiteBody)
  case modifier
  of Modifier.Wrap:
    case level
    of Level.Low: some(SiteBody.Torso)
    of Level.High: some(SiteBody.Neck)
    of Level.Above: none(SiteBody)
  of Modifier.Lock:
    case level
    of Level.Low: some(SiteBody.Waist)
    of Level.High: some(SiteBody.Shoulder)
    of Level.Above: none(SiteBody)



#[ Turning ]#

func rest*(target: Frame): StateFrame =
  ## Get frame state of frame that has not turned, which is where hand-to-hand
  ##     ontology lives.
  StateFrame(
    frame: target, level: [Level.Low, Level.Low], contact: none(Contact), twist: HalfTurns.nought
  )


func rests*(state: StateFrame, side: Side, where: SiteBody): StateFrame =
  ## Lay one lead hand on follow's body, which takes turn away.
  result = state
  result.contact = some(Contact(side: side, where: where))


func rotates*(who: Dancer, amount: HalfTurns): Turn =
  ## Form turn where one dancer rotates and other holds their facing.
  result.turns[who] = amount


func together*(amount: HalfTurns): Turn =
  ## Form turn where couple rotates as one, which stores no twist.
  Turn(turns: [amount, amount])


func stored*(state: StateFrame, motion: Turn): HalfTurns =
  ## Get twist that turn would leave stored, whether or not it can be.
  ##   Turn is taken as one motion rather than as one dancer after other.
  ##     Couple does not pass through state where only one of them has moved.
  state.twist + motion.turns[Dancer.Follow] - motion.turns[Dancer.Lead]


func isHolding*(state: StateFrame, twist: HalfTurns): bool =
  ## Test whether frame state can stand at given twist.
  ##   Two blocks, and frame state has to be under both.
  ##     What joins couple can only give away so much turn.
  ##     Arm can only carry so much wherever it has wound up.
  ##     One definition, so that everything that refuses turn refuses it for
  ##         same reason.
  ##   On hold that has been measured, neither block is slack.
  ##     Arm's is what makes full turn into lock rather than wrap.
  ##     Hold's is what refuses one-and-a-half.
  abs(state.fromNeutral(twist)) <= state.capacity and abs(twist) <= state.capacityArms(twist)


func canonical*(state: StateFrame): StateFrame =
  ## Write frame state as model writes its arrangement, so no arrangement has two.
  ##   Single hand held above keeps orientation alone: half turn or none (`isKeepingTwist`).
  ##   Same-name pair held above stands on one chain from either of its frames.
  ##     Each frame state is written from frame on its own side of neutral.
  ##     Neutral is written from left over right (`offsetNeutral`).
  ##     So whole turn from one cross lands on other.
  ##   Every other frame state is written as it stands.
  result = state
  if not state.isKeepingTwist:
    result.twist = HalfTurns(floorMod(int(state.twist), 2))
  elif state.isHeldAbove and state.frame.isOverlapping:
    let away = state.fromNeutral(state.twist)
    result.frame.over = some(if away >= HalfTurns.nought: Side.Left else: Side.Right)
    result.twist = away - result.frame.offsetNeutral


func turn*(state: StateFrame, motion: Turn): Option[StateFrame] =
  ## Turn couple, refusing turn that arms cannot hold.
  ##   Refusal is what matters: turn beyond frame state's capacity is not turn couple can do.
  ##     It is turn plus change of frame, and change of frame has to be led.
  let reached = state.stored(motion)
  if not state.isHolding(reached):
    return none(StateFrame)
  var turned = state
  turned.twist = reached
  some(turned.canonical)



#[ Frame State Inventory ]#

const  #  Bound turns offered from frame state, and list ways each can go.
  TURN_MOST* = 3'ht
    ## Set largest turn workbook's sheets record, in half turns.
    ##   One-and-a-half turns.
    ##   Not claim that nothing larger is dancable, only that nothing larger is written down.
    ##     So it is where enumerating stops.
  WAYS_TURN* = [1, -1]  ## List ways to turn: to turning dancer's right, then to their left.


func normalised*(state: StateFrame): StateFrame =
  ## Put arms that are not holding back down.
  ##   Height of free arm cannot stop turn.
  ##     So two frame states differing only in where free hand is carried are one frame state.
  ##     Enumerating without this would count each of them twice and claim more states than
  ##         there are.
  result = state
  for side in Side:
    if state.frame.hold[side].isNone:
      result.level[side] = Level.Low


func statesFrame*(): seq[StateFrame] =
  ## Get every frame state that model derives.
  ##   That is frame, heights it is held at, and every twist those two can stand at.
  ##   Hand-to-hand half has `FRAMES`, and this is its opposite number.
  ##     Rotation views are built on it as frame views are built on that.
  ##   Hand resting on body is left out: it gives whole turn away.
  ##     So it adds no frame state that turning can reach.
  ##   Each arrangement once, as model writes it (`canonical`).
  ##     Frame states of same-name pair above come from both its frames.
  # One loop for each axis of data: frame, left level, right level, twist.
  # Split would hide its shape.
  for target in FRAMES:
    for left in Level:
      for right in Level:
        let held = normalised(
          StateFrame(
            frame: target, level: [left, right], contact: none(Contact), twist: HalfTurns.nought
          ),
        )
        if held.level != [left, right]:
          continue
        for twist in -TURN_MOST..TURN_MOST:
          if not held.isHolding(twist):
            continue
          var stood = held
          stood.twist = twist
          stood = stood.canonical
          if stood notin result:
            result.add stood


func refusal*(state: StateFrame, twist: HalfTurns): Option[Refusal] =
  ## Say which block refuses twist, if either does.
  ##   Hold is named first where both would refuse.
  ##     It is one that dancer can do something about.
  ##     Letting hand go changes hold, and nothing changes how far arm reaches.
  if abs(state.fromNeutral(twist)) > state.capacity:
    some(Refusal.Hold)
  elif abs(twist) > state.capacityArms(twist):
    some(Refusal.Arm)
  else:
    none(Refusal)


func turnsOffered*(state: StateFrame): seq[Offer] =
  ## Get every turn out of frame state, refused ones included.
  ##   Every turn workbook has sheet for: either dancer, either way, by half,
  ##       whole or one-and-a-half.
  ##     Twelve of them, which is twelve sheets.
  ##     Half of them land where other half do.
  ##       Turn is stored as one number for couple, and it does not care which of them moved.
  ##   Refused ones are carried rather than dropped.
  ##     Page that listed only what can be danced would be menu.
  ##       What makes it more than menu is that it can say what cannot be danced, and why.
  ##   On axis only.
  ##     Dancer can also turn about couple's centre of mass rather than their own: orbit.
  ##       How much twist that stores is not something this model has been told.
  ##     Offering orbit before knowing that would be page inventing move.
  ##       That is one thing it is for not doing.
  for who in Dancer:
    for way in WAYS_TURN:
      for size in HalfTurns.half..TURN_MOST:
        let
          amount = way * size
          motion = rotates(who, amount)
          reached = state.stored(motion)
        var landing = state
        landing.twist = reached
        result.add Offer(
          who: who,
          amount: amount,
          to: landing.canonical,
          refused: state.refusal(reached),
        )



#[ Naming ]#

const LUT_WORD_BY_COUNT: array[1..9, string] =
  ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
  ## Spell each count of whole turns up to nine; larger counts read as digits.


func nameSize*(amount: HalfTurns): string =
  ## Name size of turn alone, as workbook's sheets name it up to `TURN_MOST`.
  ##   Those names are `half a turn`, `one turn` and `one and a half turns`.
  ##   Past it, same form by halves, with digits past nine whole turns, which is project's own form.
  ##   Size reads in unsigned, so lowest `int` keeps its size.
  let
    size = if amount < HalfTurns.nought: 0'u - cast[uint](amount) else: cast[uint](amount)
    whole = size div 2
    half = if size mod 2 == 1: " and a half" else: ""
  if whole == 0:
    return if half.len > 0: "half a turn" else: "no turn"
  if whole == 1 and half.len == 0:
    return "one turn"
  let count =
    if whole <= uint(LUT_WORD_BY_COUNT.high): LUT_WORD_BY_COUNT[int(whole)] else: $whole
  count & half & " turns"


func wayTurn*(amount: HalfTurns): Way =
  ## Get which way turn of this sign goes.
  ##   Clockwise seen from above, which is how drawings see couple.
  ##     Unlike dancer's own right and left, it means same thing whichever of them is turning.
  if amount >= HalfTurns.nought: Way.Clockwise else: Way.ClockwiseAnti


func nameWay*(way: Way): string =
  ## Name way round as vocabulary names it.
  case way
  of Way.Clockwise: "clockwise"
  of Way.ClockwiseAnti: "anticlockwise"


func nameTurn*(amount: HalfTurns): string =
  ## Name turn by its size and way it goes.
  if amount == HalfTurns.nought:
    return "no turn"
  nameSize(amount) & " " & nameWay(wayTurn(amount))


func nameTurnKept*(state: StateFrame, amount: HalfTurns): string =
  ## Name turn as frame state keeps it: by size and way.
  ##   Hold that keeps orientation alone is named by size alone (`isKeepingTwist`).
  ##     Either way reaches it.
  if state.isKeepingTwist: nameTurn(amount) else: nameSize(amount)


func word*(level: Level): string =
  ## Write level as rules and pages say it.
  case level
  of Level.Low: "low"
  of Level.High: "high"
  of Level.Above: "above"


func word*(modifier: Modifier): string =
  ## Write modifier as rules and pages say it.
  case modifier
  of Modifier.Lock: "lock"
  of Modifier.Wrap: "wrap"


func nameArm*(state: StateFrame): string =
  ## Name what arms are doing, where they are doing anything.
  ##   Height comes first because it is what decides how far arm can go.
  ##     Low wrap and high wrap are one modifier at two heights.
  ##       It is height that says which of them runs out first.
  ##   Read off each held arm at its own height (`modifierArm`).
  ##     So arm above names none and lends no height.
  ##     Mirror twins name one modifier.
  ##   Every arm that carries modifier carries same one, since size of twist decides it
  ##       (`modifier`).
  var
    what = none(Modifier)
    heights: seq[string] = @[]
  for side in Side:
    let carried = modifierArm(state.twist, state.level[side])
    if state.frame.hold[side].isNone or carried.isNone:
      continue
    what = carried
    if word(state.level[side]) notin heights:
      heights.add word(state.level[side])
  if what.isNone:
    return ""
  (if heights.len == 1: heights[0] & " " else: "") & word(what.get)


func describe*(state: StateFrame): string =
  ## Name frame state: frame it is held in, and what turning has done to it.
  if state.twist == HalfTurns.nought:
    return state.frame.describe
  result = state.frame.describe & ", " & state.nameTurnKept(state.twist)
  let arms = state.nameArm
  if arms.len > 0:
    result.add ", " & arms

const LUT_LETTER_BY_LEVEL: array[Level, char] = ['L', 'H', 'A']
  ## Spell each level as letter of its own in frame state key.
  ##   One table that `key` writes and `fromKeyStateFrame` reads, so two cannot spell level
  ##       differently.


func key*(state: StateFrame): string =
  ## Form identifier for frame state, for page to name one by.
  ##   Each level takes letter of its own (`LUT_LETTER_BY_LEVEL`).
  ##     So no two frame states share key: round trip in `test_rotation` holds it.
  result = state.frame.key & ":"
  for side in Side:
    result.add LUT_LETTER_BY_LEVEL[state.level[side]]
  result.add ":" & $state.twist


func fromKeyStateFrame*(key: string): Option[StateFrame] =
  ## Decode frame state identifier, rejecting anything model does not derive.
  ##   Rejecting will be what matters, as it is for frame.
  ##     Frame state model does not stand at could not then be reached by asking for it in link.
  ##   No page decodes frame state key yet: this is `key`'s inverse.
  ##     It is written with it so two cannot drift before they are needed.
  ##   Letter that `LUT_LETTER_BY_LEVEL` holds for no level is refused, not read as
  ##       some level.
  ##   Key of arrangement model writes under other key is refused too (`canonical`).

  func level(letter: char): Option[Level] =
    ## Read one letter of key as level, where it spells one.
    for candidate in Level:
      if LUT_LETTER_BY_LEVEL[candidate] == letter:
        return some(candidate)
    none(Level)

  let parts = key.split(':')
  if parts.len != 3 or parts[1].len != 2:
    return none(StateFrame)
  let target = fromKey(parts[0])
  if target.isNone:
    return none(StateFrame)
  var stood = target.get.rest
  for index, side in [Side.Left, Side.Right]:
    let read = level(parts[1][index])
    if read.isNone:
      return none(StateFrame)
    stood.level[side] = read.get
  var twist: HalfTurns
  try:
    twist = HalfTurns(parseInt(parts[2]))
  except ValueError:
    return none(StateFrame)
  stood = normalised(stood)
  if not stood.isHolding(twist):
    return none(StateFrame)
  stood.twist = twist
  if stood.canonical != stood:
    return none(StateFrame)
  some(stood)

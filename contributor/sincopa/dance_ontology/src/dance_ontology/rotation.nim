## Describe rotation axis of ontology, which is not finished.
##
## Workbook has twelve turn sheets, one for each combination of who turns
## (lead or follow), which way (left or right) and how far (half, one, or
## one-and-a-half turns), and all twelve are empty.
##   This module is what hand-to-hand model says about them before any of
##     them is filled in.
##   Kept separate so that nothing uncertain leaks into `frame.nim` or
##     `transition.nim`.
##     Cost of separation: turned couple is `FrameState`, not `Frame`, so every
##       consumer of turning joins two models at seam `rest` marks.
##       Accepted -- certain half stays checkable against workbook while
##       this half is still being measured.
##
## Quantity rotation adds is *twist*: how far follow's body has turned
## relative to lead's.
##   It is one number for couple rather than one per arm, because both
##     bodies are rigid, so both arms see same relative rotation.
##     Cost of one number for couple: model cannot say which dancer's motion
##       stored twist, only how much is stored.  Accepted -- half of
##       workbook's twelve sheets land where other half do, so sheets do not
##       say either.
##   Two consequences follow without any measurement:
##     Rotation of whole couple stores no twist, which is why couple can
##       travel round floor all night without unwinding.
##     Parity of twist decides geometry hand-to-hand model rests on.  At
##       half turn follow's back is to lead, their left hand is now on
##       lead's left, and every connection that was crossed is parallel.
##
## This is also where hand on partner's body belongs.
##   It does not add frame: it takes turn away, because arm already around
##     partner has no twist left to give.
##   And it is what wound arm ends up on, which is what vocabulary's `wrap`
##     and `lock` name.
##
## Above, rules say how far couple turn, so nothing there is measured.
##   Single hand held above turns for ever (rule 16, read through rule 17): hand
##     turns in grip and stores nothing, so it keeps its orientation alone.
##   Pair held above stands on its chain (rules 28, 30 and 31): seven frame states
##     half turn apart, from swan to swan, counted from neutral of its hold.
##   Low and high keep counts they had before rules reached them; how far they turn
##     waits on Architect (issue #796, D3).

{.experimental: "strictFuncs".}

import std/[math, options, strutils]

import ./[frame, measure]

export measure



#[ Concepts ]#

type
  Dancer* {.pure.} = enum  ## Define two roles, which rotate independently.
    Lead, Follow

  Level* {.pure.} = enum  ## Define height arm is carried at.
    ##   Every level is height (rule 36 in `design/rules`): low is below
    ##     shoulder about torso, high above it about neck, above is over head.
    ##   Earlier reading had low and high relative -- which arm lies over which
    ##     -- and that was wrong: over-under of two arms is what *wrap* says
    ##     (under other arm low, over it high), not what level says.
    Low,  ## Carry arm below shoulder, about torso.
    High,  ## Carry arm above shoulder, about neck.
    Above  ## Carry arm above head, on axis couple turns about.

  Way* {.pure.} = enum  ## Define which way dancer turns, seen from above.
    Clockwise,
    Anticlockwise

  About* {.pure.} = enum  ## Define what dancer turns around.
    Axis,  ## Turn around their own axis, so their facing changes where they stand.
    Orbit  ## Turn around couple's centre of mass, so they travel around it.

  BodySite* {.pure.} = enum  ## Define place on body arm rests on or wraps around.
    Waist, Torso, Shoulder, Neck

  Blocker* {.pure.} = enum  ## Define what stops arm carrying any more twist.
    Wrap,  ## Mark arm carried across front of body.
    Lock  ## Mark arm carried behind line of body.

  Turn* = object  ## Define one rotation of couple, one entry for each dancer.
    turns*: array[Dancer, HalfTurns]  ## Count half turns, positive to that dancer's right.

  Contact* = object  ## Define one lead hand resting on follow's body.
    side*: Side  ## Name lead hand that rests.
    where*: BodySite  ## Name place it rests on.

  FrameState* = object  ## Define frame together with rotation stored in it.
    frame*: Frame
    level*: array[Side, Level]  ## Hold height each arm is carried at.
    contact*: Option[Contact]  ## Hold hand resting on follow's body, which stops turn.
    twist*: HalfTurns  ## Hold follow's rotation less lead's, in half turns.

  Seen* {.pure.} = enum  ## Define where dancer sees other, from their own front.
    ##   Quarter turns clockwise, so turning on spot steps through them in order.
    Ahead, Right, Behind, Left

  Facing* {.pure.} = enum  ## Define sixteen states two dancers stand in to one another.
    ##   One is read off where each sees other (`facing`), which is side each turns
    ##     to other: face, starboard, back or port.  Name gives Lead's side, then
    ##     Follow's (`name`), as `GLOSSARY.md` does.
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
    to*: FrameState  ## Hold where it lands, or would land if it could.
    refused*: Option[Refusal]  ## Say why it cannot be taken, where it cannot.


const
  UNBOUNDED_TURNS* = high(HalfTurns)
    ## Say capacity that limits nothing, as value on capacity axis.
    ##   Named saturation rather than `Option`: capacity is compared with
    ##     `<=` everywhere, and plus infinity is honest answer for "nothing
    ##     joins bodies", not absence.
    ##     Cost of saturation constant: reader must learn that one value of
    ##       axis means never.  Accepted -- alternative wraps every
    ##       comparison in unwrap for no prevented mistake.
  CAPACITY_SINGLE* = WHOLE_TURN  ## Hold one full turn on one hand-to-hand connection, low or high.
  CAPACITY_PAIR* = HALF_TURN  ## Hold half turn on two hand-to-hand connections, low or high.
  CHAIN_END* = 3'ht
    ## Hold turn and half either way of neutral on two connections above: swan, end of chain.
    ##   Glossary's `Chain` is seven frame states half turn apart, with ends and never cycle:
    ##     swan, diamond, cross, neutral, cross, diamond, swan (rules 28, 30 and 31).
    ##   Block of hold, not of arm: arm above runs out of nothing (`armCapacity`).
  CAPACITY_CONTACT* = NO_TURN  ## Hold nothing while hand rests on partner's body.
  CAPACITY_WRAP_LOW* = HALF_TURN
    ## Hold half turn while arm is wrapped low.  Measured, not derived.
    ##   Earlier body simulation claimed to derive this and did not: it priced wound
    ##     half turn at half of torso's girth by assumption, so arithmetic
    ##     only returned measurement it was fitted to.  Jointed-arm simulation,
    ##     which turns body and lets arms take most comfortable pose that
    ##     holds, is independent witness, not derivation: `simulation/verdicts.md`
    ##     prints its answers in `The floor's claim` and `Both hands held`.  Where
    ##     row disagrees with floor, ruling is Architect's.
  CAPACITY_ARM* = WHOLE_TURN
    ## Hold full turn while arm is anywhere else.
    ##   Measured for low lock; assumed for two high ones, which is next thing to dance.
    ##   Jointed-arm simulation is witness, not derivation: `simulation/verdicts.md` prints
    ##     its answers in `The floor's claim` and `Both hands held`.  Where row disagrees
    ##     with floor, ruling is Architect's.



#[ Geometry ]#

func isFacing*(twist: HalfTurns): bool = twist mod 2 == 0
  ## Test whether partners still face each other after rotation.


func crossedSite*(side: Side, twist: HalfTurns): Site =
  ## Get follow hand this lead hand reaches only across midline, after
  ##   rotation.
  ##
  ## This is whole of hand-to-hand model's dependence on rotation.  At half
  ## turn follow has turned their back, so hand that was across midline is
  ## now near one and every reading of frame flips with it.  Frames do not
  ## change; way they are read does.
  if isFacing(twist): crossedSite(side) else: parallelSite(side)


func parallelSite*(side: Side, twist: HalfTurns): Site =
  ## Get follow hand this lead hand reaches without crossing, after rotation.
  if isFacing(twist): parallelSite(side) else: crossedSite(side)



#[ Facings ]#

const SIDES: array[Seen, string] = ["Face", "Starboard", "Back", "Port"]
  ## Hold glossary's word for side dancer turns to other, by where they see other.
  ##   Port and starboard name sides of body, so facing never reads as hold,
  ##     such as `Right-to-left`.


func sides*(facing: Facing): array[Dancer, Seen] =
  ## Get where each dancer sees other in this facing.
  [Seen(ord(facing) div 4), Seen(ord(facing) mod 4)]


func name*(facing: Facing): string =
  ## Spell facing as glossary does: Lead's side capitalised, then Follow's.
  let seen = sides(facing)
  SIDES[seen[Dancer.Lead]] & "-to-" & SIDES[seen[Dancer.Follow]].toLowerAscii


func facing*(seen: array[Dancer, Seen]): Facing =
  ## Name state two dancers stand in, from where each sees other.
  Facing(ord(seen[Dancer.Lead]) * 4 + ord(seen[Dancer.Follow]))


func seenAfter*(turned: array[Dancer, QuarterTurns]): array[Dancer, Seen] =
  ## Get where each sees other after each turns on spot from Face-to-face.
  ##   Turns count quarter turns to that dancer's right.  Dancer turning on
  ##     spot moves nobody, so what each sees follows from own turn alone:
  ##     quarter to right puts other at left.
  for who in Dancer:
    result[who] = Seen(floorMod(-int(turned[who]), 4))



#[ Capacity ]#

func armCapacity*(blocker: Option[Blocker], level: Level): HalfTurns =
  ## Get how much twist arm itself can carry, wherever it has ended up.
  ##   Measured on `Left to left`, one hand: low wrap holds half turn and
  ##     everything else holds full one.
  ##     Arm has to cross torso to wrap low, and it runs out of length before
  ##       hold does; carried behind back, or up at shoulder or neck, it has
  ##       further to go.
  ##   This is second of two blocks, and reason there are two: first is
  ##     property of what joins couple, this one of what arm is doing.
  ##     Which of them binds is what tells wrap from lock -- see `blocker`.
  ##   Arm above head is on axis couple turns about, so it has nothing to
  ##     wind round and nothing to run out of.
  ##     Pair held above stops all same, at swan: that is block of its hold
  ##       (`capacity`), and not of arm.
  if level == Level.Above:
    return UNBOUNDED_TURNS
  if blocker == some(Blocker.Wrap) and level == Level.Low:
    CAPACITY_WRAP_LOW
  else:
    CAPACITY_ARM


func isHeldAbove*(state: FrameState): bool =
  ## Tell whether some arm holds, and every arm that holds is carried above: where rules,
  ##   and not measurement, say how far couple turn.
  if state.frame.countHolds == 0:
    return false
  for side in Side:
    if state.frame.hold[side].isSome and state.level[side] != Level.Above:
      return false
  true


func isKeepingTwist*(state: FrameState): bool =
  ## Tell whether frame state keeps how far couple have turned.
  ##   Single hand held above does not: it turns in grip and stores nothing, so its
  ##     orientation is all of its state (rule 16; `design/rules.nim`, rule 27).
  not (state.frame.countHolds == 1 and state.isHeldAbove)


func offsetNeutral*(target: Frame): HalfTurns =
  ## Get half turns frame stands from neutral of its hold, partners Face-to-face.
  ##   Hand to hand runs parallel Face-to-face, so it rests there: nought.  Same-name pair
  ##     crosses once Face-to-face, one arm over other, so frame stands at cross and its
  ##     rest is Face-to-back (rule 31; glossary's `Rest`).
  ##   Left over right on clockwise side of neutral, as Reference names chain
  ##     (`design/parts.chainFor`), and its mirror twin on other side.
  if not target.isOverlapping: NO_TURN
  elif target.over == some(Side.Left): HALF_TURN
  else: -HALF_TURN


func fromNeutral*(state: FrameState, twist: HalfTurns): HalfTurns =
  ## Get how far twist stands from neutral, as hold's block counts it (`capacity`).
  ##   Pair held above counts from neutral of its chain (`offsetNeutral`).  Every other
  ##     hold counts from its frame, as it was measured (issue #796, D3).
  if state.isHeldAbove and state.frame.countHolds == 2: twist + state.frame.offsetNeutral
  else: twist


func capacity*(state: FrameState): HalfTurns =
  ## Get how far from neutral frame state can stand before couple must change it
  ##   (`fromNeutral`).
  ##
  ## Hand on follow's body gives no turn away: it is already around them.
  ## This is what closed position is, and it is why follow's turn out of it
  ## needs lead's right hand to leave back first.  Single hand-to-hand
  ## connection is roomiest, because both dancers can share turn between
  ## their two arms.  Pair binds at half that, which is why wrap is led from
  ## two hands and lock from one.
  ##   Above, rules say it: single hand turns for ever, and pair stops at swan.
  if state.contact.isSome:
    return CAPACITY_CONTACT
  case state.frame.countHolds
  of 0: UNBOUNDED_TURNS  # Nothing joins bodies, so nothing limits turn.
  of 1: (if state.isHeldAbove: UNBOUNDED_TURNS else: CAPACITY_SINGLE)
  else: (if state.isHeldAbove: CHAIN_END else: CAPACITY_PAIR)


func blocker*(twist: HalfTurns): Option[Blocker] =
  ## Get what arms are doing at given twist.
  ##   Size decides, not direction: half turn wraps and full turn locks,
  ##     whichever way it is danced.
  ##   This was fitted to two cells of `rotations` sheet and is now
  ##     consequence of measured one.
  ##     Low wrap holds half turn and no more (`armCapacity`), so arm carried
  ##       low that is asked for full turn cannot still be wrapped -- it has
  ##       to have gone behind back, which is lock.
  ##     Size of turn decides because arm runs out at some size.
  ##   Rejected: rule where direction decides -- one way carrying arm across
  ##     front and so wrapping, other way behind back and so locking, at
  ##     either size.
  ##     Two cells were equally well fitted by it, but it has nothing to say
  ##       about why low wrap should bind tighter than low lock, and it makes
  ##       wrap and lock two different motions rather than two depths of one.
  ##       Measurement is what chose between them.
  case int(abs(twist))
  of 0: none(Blocker)
  of 1: some(Blocker.Wrap)
  else: some(Blocker.Lock)


func blockerArm*(twist: HalfTurns, level: Level): Option[Blocker] =
  ## Get what blocks arm at given twist, at height it is carried.
  ##
  ## Only low or high arm is wound round anything: arm over head is on axis,
  ## so there is nothing for it to be across front of or behind line of, and
  ## it carries no blocker however far couple turns.
  if level == Level.Above: none(Blocker) else: blocker(twist)


func armsCapacity*(state: FrameState, twist: HalfTurns): HalfTurns =
  ## Get how much twist arms of frame state carry between them.
  ##   Tightest arm binds.
  ##     Couple is held together by all of its connections at once, so first
  ##       arm to run out is one that stops turn -- and only arms that are
  ##       holding count, because free arm is carrying nothing and has
  ##       nothing to run out of.
  ##   With no arm holding at all there is nothing to run out: two people who
  ##     are not touching can each face wherever they like.
  if state.frame.countHolds == 0:
    return UNBOUNDED_TURNS
  result = UNBOUNDED_TURNS
  for side in Side:
    if state.frame.hold[side].isSome:
      result = min(result, armCapacity(blockerArm(twist, state.level[side]), state.level[side]))


func around*(blocker: Blocker, level: Level): Option[BodySite] =
  ## Get place on body wound arm is carried around.
  ##   Workbook asks whether upper and lower wrap are separate modifiers.
  ##     They are not: level at which arm is already carried decides where
  ##     it lands, so body site is derived rather than named.
  ##     Reading vocabulary's own definitions, low lock is behind back and
  ##       high lock is at shoulder of same arm; low wrap crosses torso and
  ##       high wrap goes round neck.
  ##   Nothing, for arm over head: it is on axis rather than around anything,
  ##     which is why it carries no blocker to begin with.
  if level == Level.Above:
    return none(BodySite)
  case blocker
  of Blocker.Wrap:
    case level
    of Level.Low: some(BodySite.Torso)
    of Level.High: some(BodySite.Neck)
    of Level.Above: none(BodySite)
  of Blocker.Lock:
    case level
    of Level.Low: some(BodySite.Waist)
    of Level.High: some(BodySite.Shoulder)
    of Level.Above: none(BodySite)



#[ Turning ]#

func rest*(target: Frame): FrameState =
  ## Get frame state of frame that has not turned, which is where hand-to-hand
  ##   ontology lives.
  FrameState(frame: target, level: [Level.Low, Level.Low], contact: none(Contact), twist: NO_TURN)


func rests*(state: FrameState, side: Side, where: BodySite): FrameState =
  ## Lay one lead hand on follow's body, which takes turn away.
  result = state
  result.contact = some(Contact(side: side, where: where))


func rotates*(who: Dancer, amount: HalfTurns): Turn =
  ## Form turn where one dancer rotates and other holds their facing.
  result.turns[who] = amount


func together*(amount: HalfTurns): Turn =
  ## Form turn where couple rotates as one, which stores no twist.
  Turn(turns: [amount, amount])


func stored*(state: FrameState, motion: Turn): HalfTurns =
  ## Get twist that turn would leave stored, whether or not it can be.
  ##
  ## Turn is taken as one motion rather than as one dancer after other,
  ## because couple does not pass through state where only one of them has
  ## moved.
  state.twist + motion.turns[Dancer.Follow] - motion.turns[Dancer.Lead]


func isHolding*(state: FrameState, twist: HalfTurns): bool =
  ## Test whether frame state can stand at given twist.
  ##   Two blocks, and frame state has to be under both: what joins couple can
  ##     only give away so much turn, and arm can only carry so much wherever
  ##     it has wound up.
  ##     One definition, so that everything that refuses turn refuses it for
  ##       same reason.
  ##   On hold that has been measured neither block is slack: arm's is what
  ##     makes full turn into lock rather than wrap, and hold's is what
  ##     refuses one-and-a-half.
  abs(state.fromNeutral(twist)) <= state.capacity and abs(twist) <= state.armsCapacity(twist)


func canonical*(state: FrameState): FrameState =
  ## Write frame state as model writes its arrangement, so no arrangement has two.
  ##   Single hand held above keeps orientation alone: half turn or none (`isKeepingTwist`).
  ##   Same-name pair held above stands on one chain from either of its frames.  Each
  ##     frame state is written from frame on its own side of neutral, and neutral from
  ##     left over right (`offsetNeutral`).  So whole turn from one cross lands on other.
  ##   Every other frame state is written as it stands.
  result = state
  if not state.isKeepingTwist:
    result.twist = HalfTurns(floorMod(int(state.twist), 2))
  elif state.isHeldAbove and state.frame.isOverlapping:
    let away = state.fromNeutral(state.twist)
    result.frame.over = some(if away >= NO_TURN: Side.Left else: Side.Right)
    result.twist = away - result.frame.offsetNeutral


func turn*(state: FrameState, motion: Turn): Option[FrameState] =
  ## Turn couple, refusing turn that arms cannot hold.
  ##
  ## Refusal is what matters: turn beyond frame state's capacity is not turn
  ## couple can do, it is turn plus change of frame, and change of frame has
  ## to be led.
  let reached = state.stored(motion)
  if not state.isHolding(reached):
    return none(FrameState)
  var turned = state
  turned.twist = reached
  some(turned.canonical)



#[ Frame State Inventory ]#

const
  MOST_TURN* = 3'ht
    ## Set largest turn workbook's sheets record, in half turns.
    ##
    ## One-and-a-half turns.  Not claim that nothing larger is dancable, only
    ## that nothing larger is written down, so it is where enumerating stops.
  TURN_WAYS* = [1, -1]  ## List ways to turn: to turning dancer's right, then to their left.


func normalised*(state: FrameState): FrameState =
  ## Put arms that are not holding back down.
  ##
  ## Height of free arm cannot stop turn, so two frame states differing only in
  ## where free hand is carried are one frame state.  Enumerating without this
  ## would count each of them twice and claim more states than there are.
  result = state
  for side in Side:
    if state.frame.hold[side].isNone:
      result.level[side] = Level.Low


func frameStates*(): seq[FrameState] =
  ## Get every frame state that model derives: frame, heights it is held at, and
  ##   every twist those two can stand at.
  ##
  ## Hand-to-hand half has `FRAMES`; this is its opposite number, and
  ## rotation views are built on it as frame views are built on that.  Hand
  ## resting on body is left out: it gives whole turn away, so it adds no
  ## frame state that turning can reach.
  ##   Each arrangement once, as model writes it (`canonical`): frame states of
  ##     same-name pair above come from both its frames.
  # One loop for each axis of data: frame, left level, right level, twist.
  # Split would hide its shape.
  for target in FRAMES:
    for left in Level:
      for right in Level:
        let held = normalised(
          FrameState(frame: target, level: [left, right], contact: none(Contact), twist: NO_TURN),
        )
        if held.level != [left, right]:
          continue
        for twist in -MOST_TURN..MOST_TURN:
          if not held.isHolding(twist):
            continue
          var stood = held
          stood.twist = twist
          stood = stood.canonical
          if stood notin result:
            result.add stood


func refusal*(state: FrameState, twist: HalfTurns): Option[Refusal] =
  ## Say which block refuses twist, if either does.
  ##
  ## Hold is named first where both would refuse, because it is one that
  ## dancer can do something about: letting hand go changes hold, and
  ## nothing changes how far arm reaches.
  if abs(state.fromNeutral(twist)) > state.capacity:
    some(Refusal.Hold)
  elif abs(twist) > state.armsCapacity(twist):
    some(Refusal.Arm)
  else:
    none(Refusal)


func turnsOffered*(state: FrameState): seq[Offer] =
  ## Get every turn out of frame state, refused ones included.
  ##   Every turn workbook has sheet for: either dancer, either way, by half,
  ##     whole or one-and-a-half.
  ##     Twelve of them, which is twelve sheets -- and half of them land where
  ##       other half do, because turn is stored as one number for couple
  ##       and it does not care which of them moved.
  ##   Refused ones are carried rather than dropped.
  ##     Page that listed only what can be danced would be menu; what makes
  ##       it more than menu is that it can say what cannot be danced, and why.
  ##   On axis only.
  ##     Dancer can also turn about couple's centre of mass rather than their
  ##       own -- `About.Orbit` -- and how much twist that stores is not
  ##       something this model has been told.
  ##     Offering orbit before knowing that would be page inventing move,
  ##       which is one thing it is for not doing.
  for who in Dancer:
    for way in TURN_WAYS:
      for size in HALF_TURN..MOST_TURN:
        let
          amount = way * size
          motion = rotates(who, amount)
          reached = state.stored(motion)
        var landing = state
        landing.twist = reached
        result.add Offer(
          who: who, amount: amount, to: landing.canonical, refused: state.refusal(reached),
        )



#[ Naming ]#

const COUNT_WORDS = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
  ## Spell each count of whole turns up to nine; larger counts read as digits.


func sizeName*(amount: HalfTurns): string =
  ## Name size of turn alone: `half a turn`, `one turn` and `one and a half turns` to `MOST_TURN`,
  ##   as workbook's sheets name them.  Past it, same form by halves, with digits past nine whole
  ##   turns, which is project's own form.
  ##   Size reads in unsigned, so lowest `int` keeps its size.
  let
    size = if amount < NO_TURN: 0'u - cast[uint](amount) else: cast[uint](amount)
    whole = size div 2
    half = if size mod 2 == 1: " and a half" else: ""
  if whole == 0:
    return if half.len > 0: "half a turn" else: "no turn"
  if whole == 1 and half.len == 0:
    return "one turn"
  let count = if whole <= uint(COUNT_WORDS.len): COUNT_WORDS[int(whole) - 1] else: $whole
  count & half & " turns"


func wayTurn*(amount: HalfTurns): Way =
  ## Get which way turn of this sign goes.
  ##
  ## Clockwise seen from above, which is how drawings see couple, and unlike
  ## dancer's own right and left it means same thing whichever of them is
  ## turning.
  if amount >= NO_TURN: Way.Clockwise else: Way.Anticlockwise


func wayName*(way: Way): string =
  ## Name way round as vocabulary names it.
  case way
  of Way.Clockwise: "clockwise"
  of Way.Anticlockwise: "anticlockwise"


func turnName*(amount: HalfTurns): string =
  ## Name turn by its size and way it goes.
  if amount == NO_TURN:
    return "no turn"
  sizeName(amount) & " " & wayName(wayTurn(amount))


func turnNameKept*(state: FrameState, amount: HalfTurns): string =
  ## Name turn as frame state keeps it: by size and way, or for hold that keeps orientation
  ##   alone, by size alone, since either way reaches it (`isKeepingTwist`).
  if state.isKeepingTwist: turnName(amount) else: sizeName(amount)


func aboutName*(about: About): string =
  ## Name what dancer turns around, as vocabulary names it.
  ##   No page speaks these words yet; design workbench words its own
  ##     captions.  Kept for page that stands frame states in links, which this
  ##     module exists ahead of.
  case about
  of About.Axis: "on axis"
  of About.Orbit: "on orbit"


func levelName*(level: Level): string = ($level).toLowerAscii
  ## Name height arm is carried at.


func armName*(state: FrameState): string =
  ## Name what arms are doing, where they are doing anything.
  ##
  ## Height comes first because it is what decides how far arm can go: low
  ## wrap and high wrap are one blocker at two heights, and it is height that
  ## says which of them runs out first.
  ##   Read off each held arm at its own height (`blockerArm`), so arm above names none
  ##     and lends no height, and mirror twins name one modifier.
  ##   Every arm that carries modifier carries same one, since size of twist decides it
  ##     (`blocker`).
  var
    what = none(Blocker)
    heights: seq[string] = @[]
  for side in Side:
    let carried = blockerArm(state.twist, state.level[side])
    if state.frame.hold[side].isNone or carried.isNone:
      continue
    what = carried
    if levelName(state.level[side]) notin heights:
      heights.add levelName(state.level[side])
  if what.isNone:
    return ""
  (if heights.len == 1: heights[0] & " " else: "") &
      ($what.get).toLowerAscii


func describe*(state: FrameState): string =
  ## Name frame state: frame it is held in, and what turning has done to it.
  if state.twist == NO_TURN:
    return state.frame.describe
  result = state.frame.describe & ", " & state.turnNameKept(state.twist)
  let arms = state.armName
  if arms.len > 0:
    result.add ", " & arms


const LUT_LETTER_BY_LEVEL: array[Level, char] = ['L', 'H', 'A']
  ## Spell each level as letter of its own in frame state key.
  ##   One table that `key` writes and `fromFrameStateKey` reads, so two cannot spell level
  ##     differently.


func key*(state: FrameState): string =
  ## Form identifier for frame state, for page to name one by.
  ##   Each level takes letter of its own (`LUT_LETTER_BY_LEVEL`), so no two frame states
  ##     share key: round trip in `test_rotation` holds it.
  result = state.frame.key & ":"
  for side in Side:
    result.add LUT_LETTER_BY_LEVEL[state.level[side]]
  result.add ":" & $state.twist


func fromFrameStateKey*(key: string): Option[FrameState] =
  ## Decode frame state identifier, rejecting anything model does not derive.
  ##
  ## Rejecting will be what matters, as it is for frame: frame state that model
  ## does not stand at could not then be arrived at by asking for it in link.
  ## No page decodes frame state key yet -- this is `key`'s inverse, written with
  ## it so two cannot drift before they are needed.
  ##   Letter that `LUT_LETTER_BY_LEVEL` holds for no level is refused, not read as
  ##     some level.
  ##   Key of arrangement model writes under other key is refused too (`canonical`).
  func level(letter: char): Option[Level] =
    ## Read one letter of key as level, where it spells one.
    for candidate in Level:
      if LUT_LETTER_BY_LEVEL[candidate] == letter:
        return some(candidate)
    none(Level)

  let parts = key.split(':')
  if parts.len != 3 or parts[1].len != 2:
    return none(FrameState)
  let target = fromKey(parts[0])
  if target.isNone:
    return none(FrameState)
  var stood = target.get.rest
  for index, side in [Side.Left, Side.Right]:
    let read = level(parts[1][index])
    if read.isNone:
      return none(FrameState)
    stood.level[side] = read.get
  var twist: HalfTurns
  try:
    twist = HalfTurns(parseInt(parts[2]))
  except ValueError:
    return none(FrameState)
  stood = normalised(stood)
  if not stood.isHolding(twist):
    return none(FrameState)
  stood.twist = twist
  if stood.canonical != stood:
    return none(FrameState)
  some(stood)

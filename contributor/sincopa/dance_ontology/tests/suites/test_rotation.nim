## Test part of rotation axis that does not need measurement.
##
## Calibrated numbers are hypotheses, checked only against two sentences they came from.
##   Geometry and bookkeeping are checked as laws, because they follow from bodies being rigid.

{.experimental: "strictFuncs".}

import std/[options, os, sequtils, strutils, unittest]

import ../../src/dance_ontology/[frame, rotation]

const HALVES_NAMED = 4 * TURN_MOST
  ## Bound sizes of turn naming law reads: twice widest landing.
  ##   That is turn of `TURN_MOST` from stored twist of `TURN_MOST`.



suite "Internal: Twist":
  test "a rotation of the whole couple stores nothing":
    # Couple travels round floor without unwinding.
    #   So shared rotation cannot be counted as turn of each dancer in turn.
    let pair = fromKey("rl.").get.rest
    check pair.turn(together(2'ht)) == some(pair)
    check pair.turn(together(-3'ht)) == some(pair)


  test "a turn one dancer takes alone is stored as twist":
    let hand_to_hand = fromKey("l-.").get.rest
    check hand_to_hand.turn(rotates(Dancer.Follow, 1'ht)).get.twist == 1'ht
    check hand_to_hand.turn(rotates(Dancer.Lead, 1'ht)).get.twist == -1'ht


  test "a turn beyond what the arms hold is refused":
    let hand_to_hand = fromKey("l-.").get.rest
    check hand_to_hand.turn(rotates(Dancer.Follow, 2'ht)).isSome
    check hand_to_hand.turn(rotates(Dancer.Follow, 3'ht)).isNone
    check hand_to_hand.turn(rotates(Dancer.Lead, 3'ht)).isNone


  test "turning is reversible inside the capacity":
    let
      pair = fromKey("rl.").get.rest
      turned = pair.turn(rotates(Dancer.Follow, 1'ht))
    check turned.isSome
    check turned.get.turn(rotates(Dancer.Follow, -1'ht)) == some(pair)


  test "each size of turn takes a name of its own, with a half only where it has one":
    # Landing of turn from stored twist of three halves reaches six halves, and page names it.
    #   Red with sizes past three named as three, read 2026-12-06: four, five and six halves
    #       each read `one and a half turns`.
    var names: seq[string] = @[]
    for size in HalfTurns.nought..HALVES_NAMED:
      for way in [1, -1]:
        let name = nameTurn(way * size)
        check name notin names or size == HalfTurns.nought
        check ("half" in name) == (size mod 2 == 1)
        names.add name


  test "a turn is named by its count of whole turns, then its half":
    # Workbook's names to `TURN_MOST`, same form past it, digits past nine whole turns, and both
    #     ends of `int`.
    check nameSize(1'ht) == "half a turn" and nameSize(2'ht) == "one turn"
    check nameSize(3'ht) == "one and a half turns" and nameSize(4'ht) == "two turns"
    check nameSize(18'ht) == "nine turns" and nameSize(20'ht) == "10 turns"
    check nameSize(low(HalfTurns)) == "4611686018427387904 turns"
    check nameSize(high(HalfTurns)) == "4611686018427387903 and a half turns"
    for whole in 2..int(HALVES_NAMED):
      check nameSize(HalfTurns(2 * whole + 1)) ==
          nameSize(HalfTurns(2 * whole)).replace(" turns", " and a half turns")


  test "a count of quarters, or a plain integer, is refused where a count of halves is meant":
    # Article IV.2: one grain does not pass for other, and literal says its grain.  Calls that
    #     compile stand beside each refusal, so refusal is of grain, and not of call.
    check not compiles(isFacing(1'qt)) and not compiles(isFacing(1))
    check not compiles(seenAfter([HalfTurns.nought, HalfTurns.half]))
    check compiles(isFacing(1'ht)) and compiles(seenAfter([0'qt, 2'qt]))



suite "Internal: Capacity":
  test "one full turn is comfortable on one hand-to-hand connection":
    check fromKey("l-.").get.rest.capacity == 2'ht
    check fromKey("-r.").get.rest.capacity == 2'ht


  test "held low, a pair of connections binds at half a turn":
    check fromKey("rl.").get.rest.capacity == 1'ht
    check fromKey("lrL").get.rest.capacity == 1'ht


  test "a hand resting on the body gives no turn away":
    # This is what closed position is.
    #   So turn out of it needs lead's right hand to leave follow's back first.
    let closed = fromKey("r-.").get.rest.rests(Side.Right, SiteBody.Torso)
    check closed.capacity == 0'ht
    check closed.turn(rotates(Dancer.Follow, 1'ht)).isNone
    check closed.turn(together(2'ht)) == some(closed)



suite "Internal: Geometry":
  test "half a turn exchanges the crossed and the parallel hand":
    for side in Side:
      check siteCrossed(side, 0'ht) == siteCrossed(side)
      check siteParallel(side, 0'ht) == siteParallel(side)
      check siteCrossed(side, 1'ht) == siteParallel(side)
      check siteParallel(side, 1'ht) == siteCrossed(side)
      check siteCrossed(side, 2'ht) == siteCrossed(side)
      check siteCrossed(side, -1'ht) == siteParallel(side)
    check isFacing(0'ht) and isFacing(2'ht) and isFacing(-2'ht)
    check not isFacing(1'ht) and not isFacing(-1'ht)



suite "the rotations sheet":
  #  Mirror sheet of rotations in Architect's workbook, which says where arm held low ends (IX.1).
  test "a low wrap holds half a turn, and a low lock holds a whole one":
    # `Left to left`, one hand, danced.
    check capacityArm(some(Modifier.Wrap), Level.Low) == 1'ht  # rotations: low wrap, half turn
    check capacityArm(some(Modifier.Lock), Level.Low) == 2'ht  # rotations: low lock, full turn


  test "what a high wrap and a high lock hold is assumed, since no cell gives it":
    check capacityArm(some(Modifier.Wrap), Level.High) == 2'ht  # assumed, see `CAPACITY_ARM`
    check capacityArm(some(Modifier.Lock), Level.High) == 2'ht  # assumed, see `CAPACITY_ARM`


  test "the two filled cells of the rotations sheet are reproduced":
    # `Left to left` held low: half turn left wraps, full turn right locks.
    check modifier(0'ht).isNone
    check modifier(-1'ht) == some(Modifier.Wrap)  # rotations: half turn left wraps
    check modifier(2'ht) == some(Modifier.Lock)  # rotations: full turn right locks



suite "Internal: What the arm can carry":
  test "a low wrap is the one thing that binds tighter than its hold":
    # Which is whole finding: limit is no property of what joins couple.
    #   It is property of what arm is doing.
    let low = fromKey("l-.").get.rest
    for twist in -2'ht..2'ht:
      let arm = capacityArm(modifier(twist), low.level[Side.Left])
      if modifier(twist) == some(Modifier.Wrap):
        check arm < low.capacity
      else:
        check arm >= low.capacity


  test "held low, half a turn wraps and a full turn locks, either way":
    # And not because rule says so: low wrap cannot hold full turn.
    #   So arm carried low that has turned that far has gone behind back.
    let low = fromKey("l-.").get.rest
    for way in [HalfTurns.half, -HalfTurns.half]:
      let half = low.turn(rotates(Dancer.Follow, way))
      check half.isSome
      check modifier(half.get.twist) == some(Modifier.Wrap)
      let full = low.turn(rotates(Dancer.Follow, 2 * way))
      check full.isSome
      check modifier(full.get.twist) == some(Modifier.Lock)


  test "one and a half turns is refused, and the hold is what refuses it":
    let low = fromKey("l-.").get.rest
    for way in [HalfTurns.half, -HalfTurns.half]:
      check low.turn(rotates(Dancer.Follow, 3 * way)).isNone
      # Past hold's block, which is one that binds there: arm is
      #     lock by then, and lock is roomier of two.
      check 3'ht > low.capacity
      check capacityArm(modifier(3 * way), Level.Low) == CAPACITY_ARM


  test "a frame state stands only where both blocks allow it":
    # Hold low and high alone to literal bounds, and not to blocks `isHolding` reads.
    #   Above, hold alone binds, and suite `Above` holds where.
    #   Low wrap binds at its half turn, which one hand reaches and holds there, so it moves no
    #       bound.
    #   So arm block never binds alone here, and law catches it tightened, never loosened.
    for target in FRAMES:
      for level in [Level.Low, Level.High]:
        var state = target.rest
        state.level = [level, level]
        let most = case state.frame.countHolds
          of 0: 4'ht  # Nothing joins bodies, so each twist read here stands.
          of 1: 2'ht  # rotations: low lock holds full turn; high assumed (`CAPACITY_ARM`)
          else: 1'ht  # Pair binds at half of one hand (`CAPACITY_PAIR`): no cell measures it.
        for twist in -4'ht..4'ht:
          check state.isHolding(twist) == (abs(twist) <= most)


  test "only an arm that is holding can be the one that runs out":
    # Free arm carries nothing, so height it happens to be at cannot stop
    #     turn.  Raising hand that is not holding changes nothing.
    for target in FRAMES:
      for side in Side:
        if target.hold[side].isSome:
          continue
        var
          lowered = target.rest
          raised = target.rest
        raised.level[side] = Level.High
        for twist in -4'ht..4'ht:
          check lowered.isHolding(twist) == raised.isHolding(twist)


  test "with nobody holding, nothing limits the turn":
    # Two people who are not touching can each face wherever they like.
    let apart = fromKey("--.").get.rest
    for twist in -6'ht..6'ht:
      check apart.isHolding(twist)


func isHoldingAbove(state: StateFrame): bool =
  ## Tell whether some arm holds, and every arm that holds is carried above.
  state.frame.countHolds > 0 and
      [Side.Left, Side.Right].allIt(state.frame.hold[it].isNone or state.level[it] == Level.Above)


func isOneHandAbove(state: StateFrame): bool =
  ## Tell whether one hand holds, carried above.
  state.frame.countHolds == 1 and state.isHoldingAbove


func heldAbove*(target: Frame): StateFrame =
  ## Get frame at rest, each arm that holds carried above.
  ##   Exported for `test_axle.nim`, which stands each frame of axle so.
  result = target.rest
  for side in Side:
    if target.hold[side].isSome:
      result.level[side] = Level.Above


func written(state: StateFrame): StateFrame =
  ## Get frame state as model writes it: its frame at its heights, turned by its twist.
  ##   One arrangement has one frame state, so mirror twin is compared as model writes it:
  ##       neutral of same-name pair above is one frame state, reached from either cross.
  var rested = state
  rested.twist = HalfTurns.nought
  rested.turn(rotates(Dancer.Follow, state.twist)).get


func reflect(state: StateFrame): StateFrame =
  ## Mirror frame state through plane between bodies, as `frame.reflect` mirrors frame.
  ##   Each connection goes to other arm at its height, and twist turns other way: glossary's
  ##       mirror twin.  No frame state of `statesFrame` rests hand on body, so contact is kept.
  result = state
  result.frame = state.frame.reflect
  for side in Side:
    result.level[other(side)] = state.level[side]
  result.twist = -state.twist



suite "Internal: Modifiers":
  test "a wrap is reachable from a pair and a lock is not":
    check modifier(fromKey("rl.").get.rest.capacity) == some(Modifier.Wrap)
    check modifier(fromKey("l-.").get.rest.capacity) == some(Modifier.Lock)


  test "the level an arm is carried at decides where it lands":
    check around(Modifier.Wrap, Level.Low) == some(SiteBody.Torso)
    check around(Modifier.Wrap, Level.High) == some(SiteBody.Neck)
    check around(Modifier.Lock, Level.Low) == some(SiteBody.Waist)
    check around(Modifier.Lock, Level.High) == some(SiteBody.Shoulder)


  test "an arm over the head is around nothing, and blocks on nothing":
    # It lies on axis couple turns about, so it is across front of nothing and behind no line.
    #   That is why it does not run out.
    #   Pair held above stops at swan all same: block of its hold, not of its arm (suite `Above`).
    for what in Modifier:
      check around(what, Level.Above).isNone
    for twist in -6'ht..6'ht:
      check modifierArm(twist, Level.Above).isNone
      check capacityArm(modifierArm(twist, Level.Above), Level.Above) ==
          TURNS_UNBOUNDED


  test "only an arm that holds below the head names a modifier":
    # Glossary's `Above` carries no modifier, and arm that holds nothing is wound round nothing.
    #   Red with modifier read off left arm, held or not, measured 2026-10-22 (issue #698).
    #     `Right to left` held above at one turn anticlockwise named `above lock`.
    #     And `free` at one-and-a-half turns named `lock`.
    var checked = 0
    for stood in statesFrame():
      var is_held_below = false
      for side in Side:
        if stood.frame.hold[side].isSome and stood.level[side] != Level.Above:
          is_held_below = true
      if is_held_below:
        continue
      inc checked
      checkpoint stood.key & ": " & stood.describe
      check stood.nameArm == ""
    check checked >= FRAMES.len  # Floor: every frame, held above at rest.


  test "a frame state and its mirror twin name one modifier":
    # Reflection is symmetry of physics (`frame.reflect`), so it cannot change what arm winds into.
    #   Red with modifier read off left arm (issue #698).
    #     `Right to left` held above at one turn anticlockwise named `above lock`.
    #     Its twin named none.
    let states = statesFrame()
    for stood in states:
      let twin = stood.reflect.written
      checkpoint stood.key & " against " & twin.key
      check twin in states
      check stood.nameArm == twin.nameArm



suite "Internal: Above":
  test "a single hand held above turns without end, either way":
    # Rule 16, read through rule 17: held above, it can turn for ever.
    #   Red with one full turn on one connection, measured 2026-11-03 (issue #698, D-5):
    #       one-and-a-half turns refused on every single hand.
    for target in FRAMES:
      if target.countHolds != 1:
        continue
      let stood = target.heldAbove
      checkpoint stood.key
      for twist in -6'ht..6'ht:
        check stood.isHolding(twist)
      for offer in turnsOffered(stood):
        check offer.refused.isNone


  test "a single hand held above keeps its orientation alone, so a whole turn lands where it began":
    # Hand turns in grip and stores nothing (rules 16 and 27 of `design/README.md`).
    #   So how far it has turned is no part of its state.
    #   Two frame states: rest, and half turn from it, either way.
    for target in FRAMES:
      if target.countHolds != 1:
        continue
      let stood = target.heldAbove
      checkpoint stood.key
      for who in Dancer:
        for way in [HalfTurns.half, -HalfTurns.half]:
          check stood.turn(rotates(who, 2 * way)) == some(stood)
          check stood.turn(rotates(who, 3 * way)) == stood.turn(rotates(who, way))
      check stood.turn(rotates(Dancer.Follow, 1'ht)) == stood.turn(rotates(Dancer.Follow, -1'ht))
      check statesFrame().countIt(it.frame == target and it.level == stood.level) == 2


  test "a pair held above stands on its chain: seven frame states, swan to swan":
    # Rules 28, 30 and 31, and glossary's `Chain`: places half turn apart, with ends.
    #   Swan, diamond, cross, neutral, cross, diamond, swan.
    #   Red with half turn on two connections, measured 2026-11-03 (issue #698, D-5).
    #     Three frame states for hand to hand, and three for each frame of same-name pair.
    for keys in [@["rl."], @["lrL", "lrR"]]:
      checkpoint $keys
      check statesFrame().countIt(it.frame.key in keys and
          it.level == [Level.Above, Level.Above]) == 7
    let hand = fromKey("rl.").get.heldAbove
    for twist in -3'ht..3'ht:
      check hand.isHolding(twist)
    for twist in [-4'ht, 4'ht]:
      check not hand.isHolding(twist)


  test "the same-name pair rests at neutral Face-to-back, so each of its frames stands at a cross":
    # Rule 31: both patterns are one chain, half turn apart.
    #   Glossary's `Rest` is where hold stands at neutral.
    #   Face-to-face, same-name pair crosses once, one arm over other: cross either side of neutral.
    #   Whole turn passes it from one cross to other, through neutral, with no cut.
    #   Left over right on clockwise side, as Reference names chain (`design/parts.chainFor`).
    let
      left_over = fromKey("lrL").get.heldAbove
      right_over = fromKey("lrR").get.heldAbove
      neutral = left_over.turn(rotates(Dancer.Follow, -1'ht))
    check neutral.isSome
    check neutral == right_over.turn(rotates(Dancer.Follow, 1'ht))
    check left_over.turn(rotates(Dancer.Follow, -2'ht)) == some(right_over)
    check right_over.turn(rotates(Dancer.Follow, 2'ht)) == some(left_over)
    # Wound on past each cross to its diamond and its swan, and no further.
    #   Back past neutral to other diamond.
    for (stood, way) in [(left_over, HalfTurns.half), (right_over, -HalfTurns.half)]:
      checkpoint stood.key
      check stood.turn(rotates(Dancer.Follow, way)).isSome
      check stood.turn(rotates(Dancer.Follow, 2 * way)).isSome
      check stood.turn(rotates(Dancer.Follow, 3 * way)).isNone
      check stood.turn(rotates(Dancer.Follow, -3 * way)).isSome



suite "Internal: What there is":
  test "every frame state stands, and no frame state is counted twice":
    var seen: seq[StateFrame] = @[]
    for stood in statesFrame():
      check stood.isHolding(stood.twist)
      check stood notin seen
      seen.add stood
    check statesFrame().len > FRAMES.len


  test "a free hand's height is not a frame state of its own":
    # Two frame states differing only in height of hand holding nothing are one frame state.
    #   That height cannot stop turn.
    for stood in statesFrame():
      check stood == normalised(stood)


  test "every frame at rest is a frame state, and is where its turns start from":
    for target in FRAMES:
      check target.rest in statesFrame()


  test "a frame state survives a round trip through its key":
    # Red with every level but high spelled `L`, measured 2026-10-22 (issue #698).
    #   It gave 148 frame states 83 keys.
    #   `Right to left` held above at one turn anticlockwise read back as held low, `-l.:LL:-2`.
    var keys: seq[string] = @[]
    for stood in statesFrame():
      check fromKeyStateFrame(stood.key) == some(stood)
      keys.add stood.key
    check keys.deduplicate.len == keys.len


  test "a key is refused where model writes its frame state another way":
    # One arrangement has one key.  Each refused key, then key model writes for it.
    check fromKeyStateFrame("l-.:AL:2").isNone  # single hand above keeps no turn: `l-.:AL:0`
    check fromKeyStateFrame("l-.:AL:-1").isNone  # nor which way: `l-.:AL:1`
    check fromKeyStateFrame("lrR:AA:1").isNone  # neutral of same-name pair: `lrL:AA:-1`
    check fromKeyStateFrame("lrL:AA:-2").isNone  # other cross: `lrR:AA:0`
    for key in ["l-.:AL:0", "l-.:AL:1", "lrL:AA:-1", "lrR:AA:0"]:
      check fromKeyStateFrame(key).isSome


  test "a key is refused where a letter spells no level":
    # Red with every letter but `H` read back as low (issue #698), so `l-.:XL:0` read as
    #     `Left to left` at rest.  Letters that keys write are read off keys themselves.
    check fromKeyStateFrame("l-.:XL:0").isNone
    var written: set[char] = {}
    for stood in statesFrame():
      for letter in stood.key.split(':')[1]:
        written.incl letter
    var (tried, refused) = (0, 0)
    for stood in statesFrame():
      let parts = stood.key.split(':')
      for index in 0..<parts[1].len:
        for letter in {'!'..'~'} - written:
          var levels = parts[1]
          levels[index] = letter
          inc tried
          if fromKeyStateFrame([parts[0], levels, parts[2]].join(":")).isNone:
            inc refused
    check tried > 0
    check refused == tried


  test "the twelve turns offered are six":
    # Turn is stored as one number for couple, and that number does not care which of them moved.
    #   Lead turning one way and follow turning other leave couple in same frame state.
    #   So half of twelve turns are other half read backwards.
    #   Single hand above keeps orientation alone (rule 16).
    #     So its six land in two places: half turn away, and back where it began.
    for stood in statesFrame():
      let offers = turnsOffered(stood)
      check offers.len == 12
      for offer in offers:
        if offer.who == Dancer.Lead:
          check offers.anyIt(it.who == Dancer.Follow and it.amount == -offer.amount and
              it.to == offer.to)
      var landings: seq[StateFrame] = @[]
      for offer in offers:
        if offer.to notin landings:
          landings.add offer.to
      checkpoint stood.key
      check landings.len == (if stood.isOneHandAbove: 2 else: 6)
    let lone = fromKey("l-.").get.rest
    for size in HalfTurns.half..TURN_MOST:
      check lone.turn(rotates(Dancer.Lead, size)) ==
          lone.turn(rotates(Dancer.Follow, -size))


  test "a turn is offered exactly when it is not refused":
    for stood in statesFrame():
      for offer in turnsOffered(stood):
        let taken = stood.turn(rotates(offer.who, offer.amount))
        check taken.isSome == offer.refused.isNone
        if offer.refused.isNone:
          check taken.get == offer.to


  test "a refusal names the block that refuses, and the hold comes first":
    for stood in statesFrame():
      for offer in turnsOffered(stood):
        if offer.refused.isNone:
          continue
        if stood.isHoldingAbove:
          # Arm above runs out of nothing, so what refuses is hold, at swan (suite `Above`).
          check offer.refused == some(Refusal.Hold)
          continue
        let over = offer.to.twist
        case offer.refused.get
        of Refusal.Hold: check abs(over) > stood.capacity
        of Refusal.Arm:
          # Named only where hold would have allowed it, so reason given
          #     is reason, and not merely one of two.
          check abs(over) <= stood.capacity
          check abs(over) > stood.capacityArms(over)


  test "held low on one hand, the hold refuses and the arm never does":
    # Finding, read back out of offers from `Left to left` held low.
    #   Arm's block makes full turn into lock, not refusal, so arm refuses nothing.
    #   What refuses is hold, at three halves.
    let offers = turnsOffered(fromKey("l-.").get.rest)
    check offers.allIt(it.refused != some(Refusal.Arm))
    let widest = offers.filterIt(abs(it.to.twist) == 3'ht)
    check widest.len > 0 and widest.allIt(it.refused == some(Refusal.Hold))


const RULED: array[Seen, array[Seen, string]] = [
  ["Face-to-face", "Face-to-starboard", "Face-to-back", "Face-to-port"],
  ["Starboard-to-face", "Starboard-to-starboard", "Starboard-to-back", "Starboard-to-port"],
  ["Back-to-face", "Back-to-starboard", "Back-to-back", "Back-to-port"],
  ["Port-to-face", "Port-to-starboard", "Port-to-back", "Port-to-port"]]
  ## Hold Architect's table of sixteen names (issue #289).
  ##   Row is where Lead sees Follow, column where Follow sees Lead.
  ##   Written out, not built, so law holds model to ruling rather than to itself.


proc glossarySides(): seq[string] =
  ## Read sides glossary's entry `Facing` lists, in its own words and order.
  let
    said = readFile(currentSourcePath().parentDir.parentDir.parentDir / "GLOSSARY.md").replace(
      '\n',
      ' ',
    )
    entry = said.find("**Facing**:")
    opens = said.find(':', said.find("to the other", entry)) + 1
  for word in said[opens..<said.find('.', opens)].replace(" or ", ", ").split(','):
    result.add word.strip


func inHalves(quarters: array[Dancer, QuarterTurns]): Turn =
  ## Get turn of each dancer in half turns, from its count in quarter turns.
  for who in Dancer:
    doAssert int(quarters[who]) mod 2 == 0, "Turn of quarters reads in halves only when even."
    result.turns[who] = HalfTurns(int(quarters[who]) div 2)



suite "Internal: Facings":
  test "each of the sixteen states carries the name the Architect ruled":
    for lead in Seen:
      for follow in Seen:
        check facing([lead, follow]).name == RULED[lead][follow]


  test "no two states share a name":
    var names: seq[string]
    for named in Facing:
      check named.name notin names
      names.add named.name
    check names.len == 16


  test "each name gives the Lead's side, then the Follow's, in the glossary's words":
    # Glossary lists sides in order each is met turning on spot to right:
    #     face, starboard, back, port.
    let words = glossarySides()
    check words == @["face", "starboard", "back", "port"]
    for named in Facing:
      let
        seen = named.sides
        halves = named.name.split("-to-")
      check halves.len == 2
      check halves[0] == words[ord(seen[Dancer.Lead])].capitalizeAscii
      check halves[1] == words[ord(seen[Dancer.Follow])]
      check facing(seen) == named


  test "a dancer who turns on the spot shows the side the name gives":
    # Quarter to one's right puts what was ahead at one's left: port.
    for who in Dancer:
      for (way, side) in [(1'qt, Seen.Left), (-1'qt, Seen.Right), (2'qt, Seen.Behind)]:
        var turned: array[Dancer, QuarterTurns]
        turned[who] = way
        let seen = facing(seenAfter(turned)).sides
        check seen[who] == side
        check seen[if who==Dancer.Lead: Dancer.Follow else: Dancer.Lead] == Seen.Ahead
    # Ruling's own examples (issue #289).
    check facing(seenAfter([0'qt, 2'qt])).name == "Face-to-back"  # Lead behind Follow.
    check facing(seenAfter([0'qt, 1'qt])).name == "Face-to-port"  # Lead at Follow's left.
    check facing(seenAfter([-1'qt, 1'qt])).name == "Starboard-to-port"  # Side by side, one way.
    check facing(seenAfter([2'qt, 1'qt])).name == "Back-to-port"  # Lead's back at Follow's left.


  test "twist cannot tell Face-to-face from Back-to-back, so a facing needs both turns":
    # Twist is follow's turn less lead's, so half turn each stores same twist as none.
    let (face, back) = ([0'qt, 0'qt], [2'qt, 2'qt])  # Quarter turns of each, from Face-to-face.
    check FRAMES[0].rest.stored(inHalves(face)) == FRAMES[0].rest.stored(inHalves(back))
    check FRAMES[0].rest.stored(Turn(turns: [HalfTurns.nought, HalfTurns.half])) !=
        FRAMES[0].rest.stored(Turn(turns: [HalfTurns.nought, HalfTurns.nought]))
    check facing(seenAfter(face)) != facing(seenAfter(back))

## Name each state couple can hold, and say which one half turn leads to.
##
##   State is hold, height of each connection, facing of couple, and how each held arm lies.
##   Connection held low or high goes round body of each dancer, and how far tells how arm lies.
##     Open arm goes short way: quarter of way round own body, and it is at partner.
##     Wound arm goes other way: three quarters, and it is at same place.
##       With partner behind, it crosses own front there, which is wrap.
##       With partner ahead, it goes round own back: low that is lock.
##         High it would lie behind own neck, and no state has such arm (`isBehindNeck`).
##     So at half turns every arm is open or wound one way, and facing says which one.
##       Rule 40 has both for one hold low: wrap by half turn one way, lock by whole turn other way.
##       Expected of every other hold and height, since bodies are same.
##     High lock is none of these: it folds arm at elbow, with hand on own shoulder, and goes round
##       nothing (rules 37 and 41).  So it is no state here, and map tries it on each (`map.fold`).
##     Angle is measured off pose (`round`), so no picture is judged by eye.
##   Half turn adds half way round to every arm of dancer who turns, all of them same way.
##     So state it leads to follows from count alone (`turned`), and walk has only to arrive there.
##     Arm that would go further than its modifier leads to no state: Architect stops it there.
##   Connection held above goes over heads, so it lies round nobody, and none of its arms is wound.
##     Two of them are chain, and how far chain is wound tells its states apart (`braid`).
##   No dancer has two modifiers (rule 39).
##   Mirror twin of state, and state with two dancers' parts exchanged, are same question.
##     Bodies are alike and mirror-true, so one of each four is asked (`canonical`).
##     Cost: what guide asks of dancer who turns is not quite alike, and nobody asks both.
##
##   |-------------|---------------------------------------|-----------------------|
##   | Code        | Authority                             | Meaning               |
##   |-------------|---------------------------------------|-----------------------|
##   | `Lie`       | glossary: Open, Wrap, Lock when low   | what held arm ends in |
##   | `ROUND_…`   | rule 7: just under half round body    | how far arm goes      |
##   | `is_away`   | glossary: Facing, back and face alone | partner is behind     |
##   | `HALVES_…`  | glossary: Chain, Swan                 | end of chain          |
##   |-------------|---------------------------------------|-----------------------|

{.experimental: "strictFuncs".}

import std/[algorithm, math, options, sequtils, strformat, strutils]

import ../simulation/vector
import ./[ask, braid, figure, limits, settle, trace, turn]


type  #  Define state, how its arms lie, and pose found for it.
  Lie* {.pure.} = enum  ## Define how held arm goes round its own body to partner.
    Open,
    Wrap,
    Lock  ## Mark arm behind own back, held low.

  State* = object  ## Define what couple hold, at which heights, how they face and how arms lie.
    hold*: Hold
    level*: array[Side, Level]  ## Hold height of each connection, by hand of lead.
    is_away*: array[Dancer, bool]  ## Say of each dancer whether partner is behind.
    is_wound*: array[Arm, bool]  ## Say of each held arm whether it goes long way round own body.
    crossed*: int  ## Count half turns chain above is wound, anticlockwise; nought off chain.

  Stand* = object  ## Define pose that holds state, and how near its joints stand to their ends.
    pose*: Pose
    cost*: float  ## Say how uneasy it is, as `settle` weighs it.
    signed*: int  ## Count how often two connections cross from above, by sense.
    room*: float  ## Hold how far inside its end nearest joint of held arm stands, in radians.
    turned*: array[Dancer, float]  ## Hold how far each dancer has turned in it.
    off*: float  ## Hold how far dancers stand off half turn: larger of two, in radians.
    joint*: tuple[arm: Arm, joint: Joint]  ## Name that joint.

const  #  Measure how far arm goes round, and bound search.
  ROUND_OPEN = 0.25  ## Take open arm so far round own body, in turns: from shoulder to partner.
  ROUND_GIVE = 0.375
    ## Let measured angle miss by this: partner stands off straight ahead, but never beside.
    ##   Next way round lies whole turn away, so nothing is near this bound.
  HALVES_CHAIN* = 3  ## End chain at its swan, by half turns from neutral (rule 30).
  STARTS_STAND* = 40  ## Lay arms out so many ways to find state from nothing.
  STANDS_MOST = 6  ## Keep so many poses of state, easiest first.
  STARTS_OFF = 16  ## Lay arms out so many ways for each way dancers stand off half turn.
  STARTS_SOUGHT = 100  ## Lay them out so many ways there before state is refused.
  STEP_OFF* = degToRad(15.0)
  STEPS_OFF* = 2
    ## Let each dancer stand so many steps off half turn: 30 degrees.
    ##   Next facing is nearer from 45 on, so couple are still in this one.
    ##   `map.fold` walks same steps.
  APART_STANDS = 0.05  ## Take two poses as one where no point stands further apart than this.
  PIECES_ROUND = 12  ## Lay arm round body in so many straight pieces.
  PLACES_OUT: Carry = ((0.45, -0.08, 1.34), (0.69, -0.15, 1.36))
    ## Lay elbow and wrist so where arm goes out to side to partner behind, in metres off dancer.
  PLACES_OVER: Carry = ((0.33, 0.03, 1.66), (0.13, -0.07, 1.56))
    ## Lay them so where hand comes over own shoulder from above, with elbow up.
  NEAR* = MARGIN + degToRad(2.0)
    ## Take joint as pressed from here on: what solver keeps, and what it may give of that.
    ##   Room of states runs on past it with no gap, so state just over it is much like one under.
  WIDER* = NEAR - MARGIN + GIVE_TURN
    ## Ask for this much more than margin, so that `NEAR` is left once solver gives what it may.
  WHOLE = 2.0 * (UPPER + FORE + DEPTH)  ## Measure connection from shoulder to shoulder.
  HOLDS_TWIN: array[4, Hold] = [
    [some(Side.Left), none(Side)],
    [some(Side.Right), none(Side)],
    [some(Side.Right), some(Side.Left)],
    [some(Side.Left), some(Side.Right)],
  ]  ## List one hold of each pair of mirror twins.


func isAbove*(state: State): bool = Ask(hold: state.hold, level: state.level).isAbove
  ## Say whether every connection is held above.


func isRound*(state: State, arm: Arm): bool =
  ## Say whether arm holds low or high, so that it lies round own body.
  let link = state.hold.link(arm)
  link.isSome and state.level[link.get] != Level.Above


func lie*(state: State, arm: Arm): Lie =
  ## Say how held arm lies.
  if not state.is_wound[arm]: Lie.Open
  elif state.is_away[arm.dancer]: Lie.Wrap
  else: Lie.Lock


func isBehindNeck(state: State, arm: Arm): bool =
  ## Say whether state asks held arm to lie behind own neck, which no state does.
  ##   From below, hand climbs own back, which Architect calls painful (issue 796, 2026-12-26).
  ##   From above, arm wraps behind own head, which nobody lets it do (issue 130).
  ##     Expected: ruling speaks of arm that wraps, and it is read here for each arm held high.
  ##   Sheet has no name for it: its high lock lays hand on own shoulder, with elbow in front.
  state.is_wound[arm] and not state.is_away[arm.dancer] and state.isRound(arm) and
    state.level[state.hold.link(arm).get] == Level.High


func roundAsked(arm: Arm, is_away, is_wound: bool): float =
  ## Say how far arm goes round own body to partner, in turns, anticlockwise from above.
  let open = ROUND_OPEN * (if is_away: -arm.hand else: arm.hand)
  if is_wound: open - float(sgn(open)) else: open


func sideBeside(state: State, arm: Arm): float =
  ## Say on which side of own head joined hand of arm lies, where it is behind it: `hand` of side.
  ##   Open arm keeps to own side, and arm in wrap comes round front to other one.
  if state.is_wound[arm]: -arm.hand else: arm.hand


func toAsk*(state: State): Ask =
  ## Say state in terms solver is asked in: turn of each dancer from Face-to-face.
  ##   Chain is wound by both turns together, so follow is given what lead leaves.
  ##     Lead who is turned goes same way as chain is wound, so neither turns further than need be.
  ##   Hands held above are over heads at each facing, since state is named by where they are.
  ##   Hands held high keep to side of own head that arm reaches partner by.
  result = Ask(hold: state.hold, level: state.level, is_raised: true)
  for who in Dancer: result.turned[who] = PI * float(ord(state.is_away[who]))
  for arm in Arm: result.beside[arm] = state.sideBeside(arm)
  if not (state.isAbove and state.hold.isTwo): return
  if state.crossed < 0: result.turned[Dancer.Lead] = -result.turned[Dancer.Lead]
  result.turned[Dancer.Follow] =
    PI * float(state.crossed) + state.hold.rest - result.turned[Dancer.Lead]


func isDouble(state: State, who: Dancer): bool =
  ## Say whether one dancer has two modifiers, which rule 39 leaves out.
  state.is_wound[arm(who, Side.Left)] and state.is_wound[arm(who, Side.Right)]


func toAskTurn*(state: State; who: Dancer; target: State): Ask =
  ## Say state in those terms where dancer turns out of it by half turn, into target.
  ##   Hand held high keeps to side of head that end with partner behind asks for.
  result = state.toAsk
  if target.is_away[who]: result.beside = target.toAsk.beside


func turned*(state: State, who: Dancer, way: int): Option[State] =
  ## Say which state half turn of one dancer leads to: anticlockwise where `way` is 1, or other way.
  ##   None where arm would go further round than its modifier, or chain further than its swan.
  ##   None where arm would lie behind own neck.
  ##   None where dancer would have two modifiers.
  var next = state
  next.is_away[who] = not state.is_away[who]
  if state.isAbove and state.hold.isTwo:
    next.crossed += way
    if abs(next.crossed) > HALVES_CHAIN: return
  for side in Side:
    let arm = arm(who, side)
    if not state.isRound(arm): continue
    let at = roundAsked(arm, state.is_away[who], state.is_wound[arm]) - 0.5 * float(way)
    next.is_wound[arm] = abs(at - roundAsked(arm, next.is_away[who], false)) > ROUND_GIVE
    if abs(at - roundAsked(arm, next.is_away[who], next.is_wound[arm])) > ROUND_GIVE: return
    if next.isBehindNeck(arm): return
  if not next.isDouble(who): result = some(next)



#[ Enumeration ]#

func mirrored*(state: State): State =
  ## Name mirror twin of state.
  for link in Side:
    let twin = Side(1 - ord(link))
    if state.hold[link].isSome: result.hold[twin] = some(Side(1 - ord(state.hold[link].get)))
    result.level[twin] = state.level[link]
  result.is_away = state.is_away
  for arm in Arm:
    result.is_wound[arm(arm.dancer, Side(1 - ord(arm.side)))] = state.is_wound[arm]
  result.crossed = -state.crossed


func exchanged*(state: State): State =
  ## Name state where each dancer stands and holds as other did.
  ##   Turns of two dancers add up in chain, so it stays wound as it was.
  for link in Side:
    if state.hold[link].isNone: continue
    result.hold[state.hold[link].get] = some(link)
    result.level[state.hold[link].get] = state.level[link]
  for who in Dancer: result.is_away[Dancer(1 - ord(who))] = state.is_away[who]
  for arm in Arm: result.is_wound[arm(Dancer(1 - ord(arm.dancer)), arm.side)] = state.is_wound[arm]
  result.crossed = state.crossed


func rank(state: State): int =
  ## Write state as one number, so that one of four that are same question comes first.
  func push(rank: var int; digit, base: int) = rank = rank * base + digit
    ## Put one more digit at end, in base of its own.
    ##   One base of eight for all would pass 32 bits, which is all whole number has in browser.
  for link in Side:
    result.push((if state.hold[link].isSome: ord(state.hold[link].get) else: 2), base = 3)
    result.push(ord(state.level[link]), base = Level.toSeq.len)
  for who in Dancer: result.push(ord(state.is_away[who]), base = 2)
  for arm in Arm: result.push(ord(state.is_wound[arm]), base = 2)
  result.push(HALVES_CHAIN - state.crossed, base = 2 * HALVES_CHAIN + 1)


func twins*(state: State, arms: set[Arm]): seq[set[Arm]] =
  ## List sets of arms of state that are same question as this one, itself included, in one order.
  ##   State that is its own mirror twin, or its own exchange, asks same of two sets or of four.
  func mirrored(arm: Arm): Arm = arm(arm.dancer, Side(1 - ord(arm.side)))
    ## Name same arm in mirror.
  func exchanged(arm: Arm): Arm = arm(Dancer(1 - ord(arm.dancer)), arm.side)
    ## Name same arm of other dancer.
  func mapped(arms: set[Arm], change: proc (arm: Arm): Arm {.nimcall, noSideEffect.}): set[Arm] =
    ## Change each arm of set.
    for arm in arms: result.incl arm.change
  func rank(arms: set[Arm]): int =
    ## Write set as one number, so that one of four comes first.
    for arm in arms: result += 1 shl ord(arm)
  result.add arms
  if state.mirrored == state: result.add arms.mapped(mirrored)
  if state.exchanged == state: result.add arms.mapped(exchanged)
  if state.mirrored.exchanged == state: result.add arms.mapped(mirrored).mapped(exchanged)
  result.sort proc (a, b: set[Arm]): int = cmp(a.rank, b.rank)


func canonical*(state: State): State =
  ## Name one of four states that are same question: itself, its twin, and both exchanged.
  ##   Hand that holds nothing is carried at no height, so it is written as low.
  var held = state
  for link in Side:
    if held.hold[link].isNone: held.level[link] = Level.Low
  result = held
  for other in [held.mirrored, held.exchanged, held.mirrored.exchanged]:
    if other.rank < result.rank: result = other


func crossing*(state: State, signed: int): int =
  ## Say crossing of two connections as canonical state sees it, so that two poses compare.
  ##   Mirror turns every crossing over, and exchange of dancers keeps each.
  ##     State that is its own mirror twin has either sense, so size alone is left.
  let
    wanted = state.canonical
    is_straight = wanted in [state, state.exchanged]
    is_mirrored = wanted in [state.mirrored, state.mirrored.exchanged]
  if is_straight and is_mirrored: abs(signed) elif is_straight: signed else: -signed


func isWoundRight(state: State): bool =
  ## Say whether chain is wound as its facing has it, and hold that is no chain is not wound.
  let halves = state.crossed + ord(state.hold.isSame) + ord(state.is_away[Dancer.Lead]) +
    ord(state.is_away[Dancer.Follow])
  if state.isAbove and state.hold.isTwo: halves mod 2 == 0 else: state.crossed == 0


func states*(): seq[State] =
  ## List each state once, by hold and then by height.
  # One loop for each axis of data: hold, two heights, two facings, arms, chain.
  for hold in HOLDS_TWIN:
    for left in Level:
      for right in Level:
        if hold[Side.Right].isNone and right != Level.Low: continue
        for lead in [false, true]:
          for follow in [false, true]:
            for wounds in 0..<(1 shl 4):
              for crossed in countdown(HALVES_CHAIN, -HALVES_CHAIN):
                var
                  state = State(
                    hold: hold, level: [left, right], is_away: [lead, follow], crossed: crossed)
                  is_state = true
                for arm in Arm:
                  state.is_wound[arm] = (wounds shr ord(arm) and 1) == 1
                  if state.is_wound[arm] and not state.isRound(arm): is_state = false
                  if state.isBehindNeck(arm): is_state = false
                for who in Dancer:
                  if state.isDouble(who): is_state = false
                if not state.isWoundRight: is_state = false
                if is_state and state == state.canonical: result.add state


func raised*(state: State, link: Side): seq[State] =
  ## Say which states one connection leads to, held one height further up.
  ##   Each dancer stands still, so arm keeps its way round its own body from low to high.
  ##     Arm in lock has no state held high, where hand would climb own back (`isBehindNeck`).
  ##       So it is asked straight over heads.
  ##   Over heads connection goes round nobody, so arm that was wound is not.
  ##     Two connections there are chain, and each winding that its facing allows is one to ask.
  if state.hold[link].isNone or state.level[link] == Level.Above: return
  let arms = [arm(Dancer.Lead, link), arm(Dancer.Follow, state.hold[link].get)]
  var next = state
  next.level[link] = succ(state.level[link])
  if arms.anyIt(state.lie(it) == Lie.Lock): next.level[link] = Level.Above
  if next.level[link] != Level.Above: return @[next]
  for arm in arms: next.is_wound[arm] = false
  if not (next.isAbove and next.hold.isTwo): return @[next]
  for crossed in -HALVES_CHAIN..HALVES_CHAIN:
    next.crossed = crossed
    if next.isWoundRight: result.add next



#[ Naming ]#

const  #  Name positions of chain, and joiner of sheet.
  POSITIONS* = ["neutral", "cross", "diamond", "swan"]
    ## Name positions of chain, by half turns it is wound either way (glossary: Chain).
  TO = "–to–"  ## Join two hands of connection, as sheet of Architect writes it.


func brief*(arm: Arm): string =
  ## Name arm by letter of its side, and capital says that it is lead's: `L` and `l`.
  let letter = ($arm.side)[0]
  if arm.dancer == Dancer.Lead: $letter else: $toLowerAscii(letter)


func nameLink*(state: State, link: Side): string =
  ## Name one connection by its two hands alone, as `L–to–r`.
  arm(Dancer.Lead, link).brief & TO & arm(Dancer.Follow, state.hold[link].get).brief


func nameLinks(state: State, folded: set[Arm]): string =
  ## Name each connection as sheet does, with modifier and its height behind each arm that has one.
  ##   Arm in `folded` is in high lock, which is no part of state.
  ##   Connection with no modifier shows its height at its end: list of sheet has no column for it.
  var
    names, heights: seq[string]
    is_plain = true
  for link in Side:
    if state.hold[link].isNone: continue
    let (lead, follow) = (arm(Dancer.Lead, link), arm(Dancer.Follow, state.hold[link].get))
    func named(state: State, arm: Arm): string =
      ## Name one arm: `L-Lock-Low`, or `L` where it is open.
      result = arm.brief
      if not state.is_wound[arm] and arm notin folded: return
      let
        lie = if arm in folded: Lie.Lock else: state.lie(arm)
        words = &"-{lie}-{state.level[state.hold.link(arm).get]}"
      result.add (if arm.dancer == Dancer.Lead: words else: toLowerAscii(words))
    names.add state.named(lead) & TO & state.named(follow)
    let is_open = [lead, follow].allIt(not state.is_wound[it] and it notin folded)
    heights.add (if is_open: " " & toLowerAscii($state.level[link]) else: "")
    if not is_open: is_plain = false
  if is_plain and heights.deduplicate.len == 1: return names.join(" and ") & heights[0]
  for i in 0..names.high: names[i].add heights[i]
  names.join(" and ")


func nameHeld*(state: State): string =
  ## Name hold as sheet does, with height of each connection: `Left-to-left low and ...`.
  let joiner = if state.hold.isTwo: "-to-" else: " to "
  for link in Side:
    if state.hold[link].isNone: continue
    if result.len > 0: result.add " and "
    let hand = toLowerAscii($state.hold[link].get)
    result.add &"{link}{joiner}{hand} {toLowerAscii($state.level[link])}"


func nameFacing*(state: State): string =
  ## Name facing by side that each dancer turns to other, as `Face-to-back`.
  ##   Chain above names its position too, which its twist gives (glossary: Chain).
  func side(who: Dancer): string = (if state.is_away[who]: "Back" else: "Face")
    ## Name side of one dancer.
  result = &"{side(Dancer.Lead)}-to-{toLowerAscii(side(Dancer.Follow))}"
  if state.isAbove and state.hold.isTwo: result.add &", {POSITIONS[abs(state.crossed)]}"


func name*(state: State, folded: set[Arm] = {}): string =
  ## Name state as sheet of Architect does, then its facing: `L-Lock-Low–to–l, Face-to-back`.
  &"{state.nameLinks(folded)}, {state.nameFacing}"



#[ Standing ]#

func round*(figure: Figure, arm: Arm): float =
  ## Measure how far connection goes round axis of one dancer, from own shoulder to partner.
  ##   In turns, anticlockwise from above.
  let
    link = figure.hold.link(arm).get
    strand = figure.strand(link).get
    own = figure.chests[arm.dancer].root
    partner = figure.chests[Dancer(1 - ord(arm.dancer))].root
  func bearing(at: Vector): float = arctan2(at.y - own.y, at.x - own.x)
    ## Read bearing of place from axis of dancer.
  template at(i: int): Vector =
    ## Read point of strand, counted from own shoulder.
    strand[if arm.dancer == Dancer.Lead: i else: strand.high - i]
  for i in 1..strand.high: result += wrapped(at(i).bearing - at(i - 1).bearing)
  result += wrapped(partner.bearing - at(strand.high).bearing)
  result /= TAU


func isBehindHead(figure: Figure; state: State; arm: Arm; at: Vector): bool =
  ## Decide whether joined hand held high lies behind own head, or past it.
  ##   Dancers hold it on side that arm reaches partner by, further out than half breadth of head.
  ##     Of 1,083 joined hands behind line of head, 97 in 100 lay so, and 3 in 1,000 past head.
  ##       Those are 18 dancers of CoMPAS3D, with partner behind and hand held high (2026-12-27).
  ##   Read off middle of own body, whose head looks way that chest does.
  let own = figure.chests[arm.dancer].toOwn(at)
  own.y < 0.0 and own.x * state.sideBeside(arm) < RADIUS_HEAD * figure.stature[arm.dancer]


func isIn*(figure: Figure, pose: Pose, state: State): bool =
  ## Decide whether couple as placed hold this state: arms lie as it says, and hands at its levels.
  ##   Hand held high lies beside own head, and never behind it.
  if state.isAbove and state.hold.isTwo and not figure.isState(state.toAsk): return false
  for arm in Arm:
    let link = state.hold.link(arm)
    if link.isNone: continue
    if figure.level(pose[link.get.grip+2]) != state.level[link.get]: return false
    if not state.isRound(arm): continue
    if state.level[link.get] == Level.High:
      if figure.isBehindHead(state, arm, pose.point(link.get.grip)): return false
    let asked = roundAsked(arm, state.is_away[arm.dancer], state.is_wound[arm])
    if abs(figure.round(arm) - asked) > ROUND_GIVE: return false
  true


func sown(n, k: int): float =
  ## Read fraction for one measure of n-th try: tries spread evenly, and none repeats soon.
  const steps = [0.7548776662, 0.5698402910, 0.6180339887, 0.4142135624, 0.7320508076]
  let at = 0.5 + float(n) * steps[k]
  at - floor(at)


func laid*(state: State, n: int): Pose =
  ## Lay state out n-th way, so that solver starts with each arm round its body as asked.
  ##   Connection runs out of shoulder, round own body to near partner, and so from both ends.
  ##     Joints are put on it by their share of its length, and solver makes links right.
  ##   Connection above goes straight to its seat over heads.
  ##   Odd tries put one connection over other, and even ones put it under.
  let
    ask = state.toAsk
    guide = ask.guide
    lean = (20.0 + 60.0 * sown(n, 3)) / 360.0
    way_over = if n mod 2 == 0: 1.0 else: -1.0
  # Free arms hang as they do in still of same turns.
  result = laid(ask, layout(ask, n))
  result[APART] = 0.36 + 0.50 * sown(n, 0)
  for link in Side:
    if state.hold[link].isNone: continue
    let (lead, follow) = (arm(Dancer.Lead, link), arm(Dancer.Follow, state.hold[link].get))
    if state.level[link] == Level.Above:
      let seat = guide.seat[link]
      result.setPoint(link.grip, seat)
      for arm in [lead, follow]: result.reachTo(arm, seat, ask.turned, guide.stoops)
      continue
    let
      is_low = state.level[link] == Level.Low
      out_by = if is_low: 0.22 + 0.12 * sown(n, 4) else: 0.15 + 0.14 * sown(n, 4)
      aside = if state.hold.isTwo: way_over * lead.hand * (0.02 + 0.06 * sown(n, 2)) else: 0.0
      height =
        (if is_low: 0.98 + 0.27 * sown(n, 1) else: 1.42 + 0.20 * sown(n, 1)) + aside

    # Run line from each shoulder round own body, up to where it leaves for partner.
    var line: array[2 * PIECES_ROUND + 2, Vector]
    for arm in [lead, follow]:
      let
        who = arm.dancer
        chest = result.chest(who, ask.turned, guide.stoops, 1.0)
        shoulder = chest.toRoom((OUT_SHOULDER * arm.hand, 0.0, UP_SHOULDER))
        first = arctan2(shoulder.y - chest.root.y, shoulder.x - chest.root.x)
        asked = roundAsked(arm, state.is_away[who], state.is_wound[arm])
      for i in 0..PIECES_ROUND:
        let
          share = float(i) / PIECES_ROUND
          bearing = first + TAU * (asked - lean * float(sgn(asked))) * share
          along = min(1.0, 2.0 * share)
          out_at = OUT_SHOULDER + (out_by - OUT_SHOULDER) * along
        line[if who == Dancer.Lead: i else: line.high - i] = (
          chest.root.x + out_at * cos(bearing),
          chest.root.y + out_at * sin(bearing),
          UP_SHOULDER + (height - UP_SHOULDER) * along,
        )

    # Put joints on it by their share of two arms' length.
    var length = 0.0
    for i in 1..line.high: length += distance(line[i-1], line[i])
    for (at, share) in [
      (lead.elbow, UPPER / WHOLE), (lead.wrist, (UPPER + FORE) / WHOLE), (link.grip, 0.5),
      (follow.wrist, 1.0 - (UPPER + FORE) / WHOLE), (follow.elbow, 1.0 - UPPER / WHOLE)
    ]:
      var left = share * length
      for i in 1..line.high:
        let piece = distance(line[i-1], line[i])
        if left > piece and i < line.high:
          left -= piece
          continue
        result.setPoint(at, line[i-1] + (line[i] - line[i-1]) * (left / max(piece, 1e-9)))
        break

    # Lay open arm held high to partner behind otherwise in half of tries: low elbow would have
    #   hand climb own back. So arm goes straight out, or hand comes over own shoulder from above.
    if n mod 4 < 2: continue
    let places = if n mod 8 < 4: PLACES_OUT else: PLACES_OVER
    for arm in [lead, follow]:
      if state.is_wound[arm] or not state.is_away[arm.dancer] or is_low: continue
      let chest = result.chest(arm.dancer, ask.turned, guide.stoops, 1.0)
      for (at, place) in [(arm.elbow, places.elbow), (arm.wrist, places.wrist)]:
        result.setPoint(at, chest.toRoom((place.x * arm.hand, place.y, place.z)))


func initStand*(
  figure: Figure;
  settled: Settled;
  turned: array[Dancer, float];
  is_folded = default(array[Arm, bool]);
): Stand =
  ## Read pose that couple are placed in: how near its end each joint of held arm stands.
  ##   Elbow and wrist of arm in high lock are left out, since that shape itself folds both.
  result = Stand(
    pose: settled.pose,
    cost: settled.cost,
    signed: figure.crossings.signed,
    room: Inf,
    turned: turned,
  )
  for arm in Arm:
    if figure.hold.link(arm).isNone: continue
    var rooms = figure.roomJoints(settled.pose, arm)
    if is_folded[arm]: (rooms[Joint.Bend], rooms[Joint.Wrist]) = (Inf, Inf)
    let (joint, room) = rooms.worst
    if room < result.room: (result.room, result.joint) = (room, (arm, joint))


func tried*(
  desk: var Desk; figure: var Figure; state: State; guide: Guide; start: Pose
): Option[Stand] =
  ## Settle from one start, and read pose where it stands and holds state.
  ##   Map tries high locks through it too (`map.fold`).
  let settled = desk.settle(figure, guide, start, start)
  if not settled.is_standing: return
  figure.place(guide.turned, settled.pose)
  if figure.isIn(settled.pose, state):
    result = some(initStand(figure, settled, guide.turned, guide.is_folded))


func stands*(desk: var Desk, state: State): seq[Stand] =
  ## Find poses that hold state, from nothing, easiest first.
  ##   Two connections that cross otherwise are kept beside easier ones, since turn needs its own.
  ##   Where each pose has some joint pressed, solver is asked again for one that leaves more room.
  ##     It stops at its margin otherwise, so pressed pose shows nothing of what state allows.
  let ask = state.toAsk
  var
    guide = ask.guide
    figure = initFigure(state.hold)
    founds: seq[Stand]
  func keep(founds: var seq[Stand], stand: Stand) =
    ## Keep pose, and only roomier one of two that are alike.
    for found in founds.mitems:
      if stride(found.pose, stand.pose) >= APART_STANDS: continue
      if stand.room > found.room: found = stand
      return
    founds.add stand
  if state.isAbove:
    for settled in desk.stills(figure, ask, STANDS_MOST):
      figure.place(ask.turned, settled.pose)
      founds.keep initStand(figure, settled, ask.turned)
  else:
    for n in 0..<STARTS_STAND:
      let stand = desk.tried(figure, state, guide, state.laid(n))
      if stand.isSome: founds.keep stand.get

  # Ask for room from each pose found, and from nothing, until one leaves enough.
  guide.wider = WIDER
  let starts = founds.mapIt(it.pose) & (0..<STARTS_STAND).mapIt(state.laid(it))
  for start in starts:
    if founds.anyIt(it.room >= NEAR): break
    let stand = desk.tried(figure, state, guide, start)
    if stand.isSome: founds.keep stand.get
  founds.sort proc (first, last: Stand): int = cmp(first.cost, last.cost)

  # Take one with most room, then easiest of each way to cross, then easiest of rest.
  #   Easiest poses alone can leave out pose with most room, and state then reads as pressed.
  var is_taken = newSeq[bool](founds.len)
  if founds.len > 0:
    var roomiest = 0
    for i, found in founds:
      if found.room > founds[roomiest].room: roomiest = i
    is_taken[roomiest] = true
    result.add founds[roomiest]
  for is_new_only in [true, false]:
    for i, found in founds:
      if is_taken[i] or result.len == STANDS_MOST: continue
      if is_new_only and result.anyIt(it.signed == found.signed): continue
      is_taken[i] = true
      result.add found
  result.sort proc (first, last: Stand): int = cmp(first.cost, last.cost)


proc standsLaid*(desk: var Desk; state: State; ways: Slice[int]): seq[Stand] =
  ## Find pose of state from each way of laying it out, and none twice.
  let guide = state.toAsk.guide
  var figure = initFigure(state.hold)
  for n in ways:
    let stand = desk.tried(figure, state, guide, state.laid(n))
    if stand.isNone or result.anyIt(stride(it.pose, stand.get.pose) < APART_STANDS): continue
    result.add stand.get


iterator facings*(state: State, ring: int): tuple[ask: Ask, off: float] =
  ## Yield state with each dancer turned some steps off half turn, larger of two being `ring` steps.
  for lead in -ring..ring:
    for follow in -ring..ring:
      if max(abs(lead), abs(follow)) != ring: continue
      var ask = state.toAsk
      ask.turned[Dancer.Lead] += STEP_OFF * float(lead)
      ask.turned[Dancer.Follow] += STEP_OFF * float(follow)
      yield (ask, STEP_OFF * float(ring))


proc standOff*(desk: var Desk; state: State; stands: seq[Stand]): Option[Stand] =
  ## Find pose of state with most room, where each dancer may stand some way off half turn.
  ##   Couple whose joint is pressed at exact half turn may turn their feet, as dancers do.
  ##     Nearest ring of facings that gives room enough is last one looked at.
  ##   Solver is asked for room first, and for any pose at all only where no facing leaves it.
  ##     First pose found is enough where state would be refused without it.
  var figure = initFigure(state.hold)
  for wider in [WIDER, 0.0]:
    for ring in 1..STEPS_OFF:
      for (ask, off) in state.facings(ring):
        var guide = ask.guide
        guide.wider = wider
        for n in 0 ..< stands.len + STARTS_OFF:
          let start = if n < stands.len: stands[n].pose else: state.laid(n - stands.len)
          var stand = desk.tried(figure, state, guide, start)
          if stand.isNone: continue
          stand.get.off = off
          if result.isNone or stand.get.room > result.get.room: result = stand
      if result.isSome and result.get.room >= NEAR: return
  if result.isSome or stands.len > 0: return
  for ring in 1..STEPS_OFF:
    for (ask, off) in state.facings(ring):
      for n in STARTS_OFF..<STARTS_SOUGHT:
        result = desk.tried(figure, state, ask.guide, state.laid(n))
        if result.isNone: continue
        result.get.off = off
        return

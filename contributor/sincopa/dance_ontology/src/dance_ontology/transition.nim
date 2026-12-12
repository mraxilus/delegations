## Derive every change of frame from moves, helpers that change one connection.
##
## Ontology names six helpers, and marks two of them with asterisk.
##   `place*` is "collect then drop" and `cut*` is "drop then collect", each
##       keeping contact through trace.  Asterisks are right, so neither is
##       move here.
##   Of remaining four, `flick` is `drop` led with momentum, and changes no frame.
##   Helper `trace` slides hand along partner's body, which needs place on body to slide to.
##     So it waits for rotation axis.
##   That leaves two moves, `collect` and `drop`, and one relation.
##     Two frames are one move apart exactly when one connection separates them.
##
## `place` and `cut` are kept as *compound moves*.
##   Because lead thinks of each as one move, even though arms do two.
##   Because workbook writes them in single cells.
##   Cost of keeping compound moves beside moves: compound move is not `Move`.
##     So consumers carry second reading.
##       That is `wayCompound`, `nameCompound`, `phraseCompound` beside `moves`, `label`, `phrase`.
##     Accepted -- dropping either register would misname something vocabulary or arms insist on.
##
## Nothing here is table of moves.
##   Move exists between two frames exactly when difference between them is one connection.
##     So transition relation is *classified* rather than listed.
##     Matrix in workbook becomes something to check against rather than source of truth.
##   Cost of classifying instead of listing: each question of what moves exist scans `FRAMES`.
##     No such question is lookup.
##     Accepted -- written table could silently disagree with physics it claims to record.
##
## Every move and compound move is reversible: `collect` undoes `drop`, and `place`
##     and `cut` undo themselves.
##   Relation is therefore symmetric, which is strongest law module offers
##       for testing.

{.experimental: "strictFuncs".}

import std/[algorithm, options, strutils]

import ./frame



#[ Concepts ]#

type  #  Define relation: moves, compound moves, and one move as taken.
  Helper* {.pure.} = enum  ## Define move: way one connection of frame changes.
    Collect,  ## Form connection with free hand.
    Drop  ## Break connection, releasing hand.

  Compound* {.pure.} = enum  ## Define compound move: pair of moves lead leads as one.
    Place,  ## Move one connection over to other lead hand.
    Cut  ## Re-route arm around arm in its way.

  Move* = object  ## Define one move: change of one connection of frame.
    helper*: Helper  ## Name helper that carries change.
    side*: Side  ## Name lead hand that acts: receiver for place, arm that ends on top for cut.
    to*: Frame  ## Hold frame couple arrives in.


const LUT_SYNONYM_BY_HELPER*: array[Helper, string] = [
  Helper.Collect: "",
  Helper.Drop: "flick when led with momentum",
]  ## Give workbook's other word for move, where it has one.


func name*(helper: Helper): string = ($helper).toLowerAscii
  ## Name move as ontology writes it.

func name*(compound: Compound): string = ($compound).toLowerAscii
  ## Name compound move as ontology writes it.


func manner*(helper: Helper): string =
  ## Name move together with workbook's other word for it.
  if LUT_SYNONYM_BY_HELPER[helper].len == 0:
    helper.name
  else:
    helper.name & ", or " & LUT_SYNONYM_BY_HELPER[helper]


func inverse*(helper: Helper): Helper =
  ## Get move that undoes this one.
  case helper
  of Helper.Collect: Helper.Drop
  of Helper.Drop: Helper.Collect



#[ Classification ]#

func classify*(a, b: Frame): Option[Helper] =
  ## Get move taking one frame to another, where single one does.
  if not a.isValid or not b.isValid:
    return none(Helper)
  let
    is_moved_left = a.hold[Side.Left] != b.hold[Side.Left]
    is_moved_right = a.hold[Side.Right] != b.hold[Side.Right]
  if not is_moved_left and not is_moved_right:
    # Same connections: same frame, or only arm order differs, which is `cut`.
    #   Arm underneath has to be released and re-taken over other one.
    return none(Helper)
  if is_moved_left != is_moved_right:
    let side = if is_moved_left: Side.Left else: Side.Right
    if a.hold[side].isNone:
      return some(Helper.Collect)
    if b.hold[side].isNone:
      return some(Helper.Drop)
    # One hand has moved from one hand of follow to other.
    #   That is trace with nothing to trace along: space between follow's hands is empty air.
    #   It becomes move once arms and body are places to hold.
    return none(Helper)
  none(Helper)


func compound*(a, b: Frame): Option[Compound] =
  ## Get compound move joining two frames, where ontology names one.
  ##   Both are two moves with name.
  ##     `place` hands one connection to lead's other hand; `cut` hands one
  ##         arm over other.
  ##   `place` is routed through free frame, letting go and taking again.
  ##     It is not routed through moment where both hands of lead hold one hand of follow.
  ##     That moment is same ambiguity ontology already refuses in `Left-to-all`.
  ##       There one hand is joined to two things.
  ##       So it is refused in this direction too.
  ##     Lead who keeps contact through hand-off is dancing quality workbook means by
  ##         `"maintaining a connection via a trace"`.
  ##     Frames either side of it are same either way.
  if a == b or not a.isValid or not b.isValid:
    return none(Compound)
  if a.hold == b.hold:
    return some(Compound.Cut)
  if a.countHolds != 1 or b.countHolds != 1:
    return none(Compound)
  let
    source = if a.hold[Side.Left].isSome: a.hold[Side.Left] else: a.hold[Side.Right]
    destination = if b.hold[Side.Left].isSome: b.hold[Side.Left] else: b.hold[Side.Right]
  if source == destination:
    return some(Compound.Place)
  none(Compound)


func sideActing*(a, b: Frame): Side =
  ## Get lead hand that carries change of frame.
  ##   Frames alone decide it, so caller passes no move.
  if a.hold[Side.Left] != b.hold[Side.Left]: Side.Left else: Side.Right



#[ Moves ]#

func compare(a, b: Move): int =
  ## Order moves by helper, then by acting hand, for stable display.
  if a.helper != b.helper:
    return cmp(ord(a.helper), ord(b.helper))
  if a.side != b.side:
    return cmp(ord(a.side), ord(b.side))
  cmp(a.to.key, b.to.key)


func moves*(source: Frame): seq[Move] =
  ## Get every frame one move away, with move that reaches it.
  ##   This is whole answer to "what can we do from here".
  ##     Frame absent from result is not reachable without intermediate frame.
  for destination in FRAMES:
    let helper = classify(source, destination)
    if helper.isNone:
      continue
    result.add Move(helper: helper.get, side: sideActing(source, destination), to: destination)
  result.sort(compare)


func phrase*(source: Frame, move: Move): string =
  ## Say move as teacher would call it, naming both hands.
  ##   Which dancer each hand belongs to is said by its case and by nothing else (`nameLead`):
  ##     `collect Right to left` is lead's right hand taking follow's left.
  let hand = nameLead(move.side)
  case move.helper
  of Helper.Collect:
    result = "collect " & hand & " to " & nameFollow(move.to.hold[move.side].get)
    if move.to.isOverlapping:
      result.add ", " & (if move.to.over.get == move.side: "over" else: "under") &
          " the " & nameLead(other(move.side)) & " arm"
  of Helper.Drop:
    result = "drop " & hand & " from " & nameFollow(source.hold[move.side].get)


func sideCompound*(source, destination: Frame): Option[Side] =
  ## Get hand of lead that moves when compound move is led.
  ##   For `cut` it is arm that ends up on top, because that is one that let go and came back
  ##       over other.
  ##   For `place` it is hand that ends up holding, because that is one that took what other
  ##       let go of.
  let named = compound(source, destination)
  if named.isNone:
    return none(Side)
  case named.get
  of Compound.Cut: destination.over
  of Compound.Place:
    some(if destination.hold[Side.Left].isSome: Side.Left else: Side.Right)


func nameCompound*(source, destination: Frame): string =
  ## Name compound move and hand of follow it moves, as `label` names move.
  let
    named = compound(source, destination)
    side = sideCompound(source, destination)
  if named.isNone or side.isNone:
    return ""
  named.get.name & " " & nameFollow(destination.hold[side.get].get)


func wayCompound*(source, destination: Frame): seq[Move] =
  ## Get two moves compound move is led as, in order lead leads them.
  ##   Not `route`, which takes any shortest path and takes first one it finds.
  ##     `cut` has two of those: either arm can let go and come back over other.
  ##     Only one of them is one vocabulary means.
  ##       Arm that ends up on top lets go and comes back.
  ##     Page might dance `route`'s answer while printing this one's.
  ##       It would then be doing one thing and saying another.
  ##       For Explorer, that is whole of what it must not do.
  let
    named = compound(source, destination)
    taking = sideCompound(source, destination)
  if named.isNone or taking.isNone:
    return @[]
  # Cut is one arm letting go and coming back on other side of other arm, so
  #     same arm does both.  Place is hand passed between two arms, so one that
  #     is holding lets go and one that is not takes.
  let leaving =
    case named.get
    of Compound.Cut: taking.get
    of Compound.Place: other(taking.get)
  var away = source
  away.hold[leaving] = none(Site)
  away.over = none(Side)
  if away == source or not away.isValid:
    return @[]
  @[Move(helper: Helper.Drop, side: leaving, to: away),
    Move(helper: Helper.Collect, side: taking.get, to: destination)]


func phraseCompound*(source, destination: Frame): string =
  ## Say compound move as teacher would call it, with every hand named.
  let named = compound(source, destination)
  if named.isNone:
    return ""
  let
    side = sideCompound(source, destination).get
    hand = nameFollow(destination.hold[side].get)
  case named.get
  of Compound.Cut:
    "cut " & hand & ": drop " & nameLead(side) & ", then collect it back over " &
        "the " & nameLead(other(side)) & " arm"
  of Compound.Place:
    "place " & hand & " from " & nameLead(other(side)) & " into " &
        nameLead(side)


func label*(source: Frame, move: Move): seq[string] =
  ## Name move in fewest words that still say what to do, line by line.
  ##   `collect` has to say which hand of follow it takes.
  ##     Same hand of lead can reach either.
  ##   It has to say over or under where both arms cross.
  ##     That is whole difference between two frames it could arrive in.
  ##   `drop` says which hand it lets go of, for same reason read other way
  ##       round.
  ##     Not bare `drop`, though lead's acting hand holds one thing only.
  ##       Reader of drawing sees which of lead's hands acts only by reading ink.
  ##       So bare `drop` would leave them to work out what is released.
  ##     So every label names hand, and `collect left` and `drop left` are two directions of
  ##         one line.
  ##   Hand named is follow's, and is said to be by its case alone.
  ##     Hand `left` is follow's where `Left` would be lead's, throughout ontology.
  ##     Which hand of *lead* acts is left to ink words are written in.
  ##       Drawing has that ink, and sentence does not.
  ##   Lines are short so that words fit where drawing has room for them.
  ##     That room is usually beside line rather than along it.
  case move.helper
  of Helper.Collect:
    result = @["collect " & nameFollow(move.to.hold[move.side].get)]
    if move.to.isOverlapping:
      result.add(if move.to.over.get == move.side: "over" else: "under")
  of Helper.Drop:
    # Frame being left is where hold still exists, which is why this reads
    #     `source` where collect reads `to`.
    result = @["drop " & nameFollow(source.hold[move.side].get)]



#[ Routes ]#

func route*(source, destination: Frame): seq[Move] =
  ## Get shortest sequence of moves joining two frames, if one exists.
  ##   Workbook records cells of two helpers, such as `place, collect`.
  ##     Transition of length greater than one is same thing, derived instead of written down.
  if source == destination or source.indexFrame.isNone or
      destination.indexFrame.isNone:
    return @[]

  # Search breadth first, in storage of one slot for each frame, bound by `queued`.
  #   Falling out of search leaves `result` empty: no way joins two frames.
  let home = source.indexFrame.get
  var
    reached: array[FRAMES.len, bool]
    arrival: array[FRAMES.len, Move]
    origin: array[FRAMES.len, int]
    queue: array[FRAMES.len, int]
    (head, queued) = (0, 1)
  queue[0] = home
  reached[home] = true
  while head < queued:
    let current = queue[head]
    inc head
    for move in moves(FRAMES[current]):
      # Move's destination is always valid frame.
      #   So absence here is internal impossibility, and unwrap is assertion.
      let next = move.to.indexFrame.get
      if reached[next]:
        continue
      reached[next] = true
      arrival[next] = move
      origin[next] = current
      if move.to != destination:
        queue[queued] = next
        inc queued
        continue

      # Walk back from destination to count way, then write it from its end.
      var (step, count) = (next, 0)
      while step != home:
        inc count
        step = origin[step]
      result = newSeq[Move](count)
      step = next
      for index in countdown(count - 1, 0):
        result[index] = arrival[step]
        step = origin[step]
      return

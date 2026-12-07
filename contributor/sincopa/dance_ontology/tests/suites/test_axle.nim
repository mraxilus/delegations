## Hold axle drawing to its own claims.
##
## Axle has no page yet -- Explorer's Dance view is graph-first and
## rotation exploration lives in design workbench -- so these laws are
## what keeps it from rotting while it waits: drawing still says what
## its header says it says.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils, unittest]

import ../../src/dance_ontology



func attribute(element, name: string): int =
  ## Read one whole-number attribute of drawn element, which law cannot read without.
  let
    key = " " & name & "=\""
    at = element.find(key)
  doAssert at >= 0, "Element should carry `" & name & "`; got `" & element & "`."
  parseInt(element[at + key.len ..< element.find('"', at + key.len)])


func heldAbove(target: Frame): FrameState =
  ## Get frame at rest, each arm that holds carried above.
  result = target.rest
  for side in Side:
    if target.hold[side].isSome:
      result.level[side] = Level.Above



suite "Internal: The axle":
  test "the axle is one line: a twist's place is affine in the twist":
    # Placed by twist itself rather than by index, so distance between two frame states on
    #   drawing is size of turn between them, wherever it is taken.
    #   Read over every frame state, since there are few of them (`frameStates`).
    var gap = 0
    for stood in frameStates():
      let places = standing(stood)
      check places.len > 1
      for i in 1..<places.len:
        let
          (prev_x, prev_y) = centre(stood, places[i-1])
          (curr_x, curr_y) = centre(stood, places[i])
        check curr_x > prev_x  # Laid out in order they are turned into.
        check prev_y == curr_y  # One line, one row.
        if gap == 0: gap = (curr_x - prev_x) div int(places[i] - places[i-1])
        check curr_x - prev_x == gap * int(places[i] - places[i-1])


  test "the couple stand on one frame state, and each landing is drawn as its turns say":
    # Header's claim: drawing can show turn and refuse it in same breath.  One arc stands for
    #   every turn that lands at its place, so those turns agree, and arc says what they say.
    #   Read over every frame state; count of refused places keeps law from passing on none.
    var refused_seen = 0
    for stood in frameStates():
      var refused, open: seq[HalfTurns]
      for offer in turnsOffered(stood):
        let place = placed(stood, stood.stored(rotates(offer.who, offer.amount)))
        if place == stood.twist: continue
        if offer.refused.isSome:
          if place notin refused: refused.add place
        elif place notin open: open.add place
      check not refused.anyIt(it in open)
      let drawn = renderAxle(stood)
      check drawn.count("class=\"node here\"") == 1
      check drawn.count("class=\"turn refused\"") == refused.len
      check drawn.count("class=\"turn\"") == open.len
      refused_seen += refused.len
    check refused_seen > 0


  test "every frame state on the axle stands inside its width":
    # Read off drawing, its width and each plate, so axle that cuts off its end node fails.
    const plate = "<rect class=\"node-plate\""
    for stood in frameStates():
      let drawn = renderAxle(stood)
      check ("viewBox=\"0 0 " & $axleWidth() & " ") in drawn
      var at = drawn.find(plate)
      check at >= 0
      while at >= 0:
        let element = drawn[at .. drawn.find('>', at)]
        check element.attribute("x") >= 0
        check element.attribute("x") + element.attribute("width") <= axleWidth()
        at = drawn.find(plate, at + 1)


  test "an arc names its turn clockwise or anticlockwise, and never right or left":
    # One arc stands for two landings, follow's turn one way and lead's turn other, so right
    # or left is wrong for half of what it names.  Frame states on axle are named from above
    # too (`turnName`).  Red with arcs named right and left, measured 2026-10-22
    # (issue #698): `Right to left` at rest drew `half a turn right`.
    #   Single hand above keeps orientation alone (rule 16): its one arc stands for half turn
    #     and turn and half, either way, so it names size alone.
    var told: seq[string] = @[]
    for stood in frameStates():
      for chunk in renderAxle(stood).split("class=\"turn-name\"")[1 .. ^1]:
        let
          said = chunk[0..<chunk.find("</text>")]
          name = said[said.find('>') + 1 .. ^1]
        if name notin told:
          told.add name
    let ways = told.filterIt(it.split(' ')[^1] in ["clockwise", "anticlockwise"])
    check ways.len == 2 * int(MOST_TURN)  # Every size of turn, either way.
    check told.filterIt(it notin ways) == @["half a turn"]
    for name in told:
      let words = name.split(' ')
      check "right" notin words
      check "left" notin words


  test "held above, a single hand stands two frame states and a pair its chain":
    # Single hand keeps orientation alone, so its axle holds rest and half turn from it.
    #   Hand to hand stands all seven of its chain.  Same-name pair stands six: its far swan
    #   is two turns from its cross, past every turn workbook offers.  Red with one full turn
    #   on one connection and half turn on two, measured 2026-11-03 (issue #698, D-5).
    for target in FRAMES:
      let stood = target.heldAbove
      checkpoint stood.key
      case target.countHolds
      of 1: check standing(stood) == @[0'ht, 1'ht]
      of 2: check standing(stood).len == (if target.isOverlapping: 6 else: 7)
      else: discard

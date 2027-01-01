## Test that close drawing shows where couple are and nothing further.
##
## Map of everything can afford to be wrong about detail and still be useful.
##   This drawing cannot: it is answer to "what can I do now".
##   So frame on it that is not reachable would be claim ontology does not make.

{.experimental: "strictFuncs".}

import std/[math, options, strutils, unittest]

import ../../src/dance_ontology
from ../../src/dance_ontology/spokes {.all.} import CENTRE_X, CENTRE_Y

const MIDDLE = (CENTRE_X, CENTRE_Y)  ## Hold one place frame being held is drawn, in every frame.


# Order and compare spans in suite, since library only adds and writes them (IX.11).
func `<`(a, b: Milliseconds): bool {.borrow.}
func `<=`(a, b: Milliseconds): bool {.borrow.}
func `==`(a, b: Milliseconds): bool {.borrow.}



suite "Internal: The spokes":
  test "a frame has one spoke per move and one per compound move, and no others":
    for here in FRAMES:
      var named = 0
      for target in FRAMES:
        if compound(here, target).isSome:
          inc named
      check spokesFrame(here).len == moves(here).len + named


  test "every spoke arrives somewhere the ontology derives":
    for here in FRAMES:
      for spoke in spokesFrame(here):
        if spoke.is_compound:
          check compound(here, spoke.to).isSome
          check route(here, spoke.to).len == 2
        else:
          check classify(here, spoke.to).isSome
        check spoke.lines.len > 0


  test "no two spokes of a frame arrive in the same place":
    for here in FRAMES:
      var
        seen: seq[Frame] = @[]
        places: seq[(int, int)] = @[]
      for spoke in spokesFrame(here):
        check spoke.to notin seen
        check endSpoke(spoke) notin places
        seen.add spoke.to
        places.add endSpoke(spoke)


  test "a collect points up, a drop points down, and a compound move goes aside":
    # Hasse diagram is built upwards, so taking hand climbs and letting one go
    #     falls.  Screen's y grows downwards, so climbing is negative rise.
    for here in FRAMES:
      for spoke in spokesFrame(here):
        let rise = -cos(spoke.angle.toRadians)
        if spoke.is_compound:
          check abs(rise) < 0.5
        elif classify(here, spoke.to) == some(Helper.Collect):
          check rise < 0
        else:
          check rise > 0



suite "Internal: The space and the window":
  test "every frame is drawn inside the one space":
    # Space is what lets node travel.
    #   Coordinate has to mean same place in frame arrived at as it did in frame left behind.
    let (bounds_x, bounds_y, bounds_width, bounds_height) = BOUNDS_SPOKES
    for here in FRAMES:
      let (x, y, width, height) = windowFrame(here)
      check x >= bounds_x
      check y >= bounds_y
      check x + width <= bounds_x + bounds_width
      check y + height <= bounds_y + bounds_height


  test "a window holds the whole of the frame it is cut for":
    for here in FRAMES:
      let (x, y, width, height) = windowFrame(here)
      for spoke in spokesFrame(here):
        let (end_x, end_y) = endSpoke(spoke)
        check end_x > x and end_x < x + width
        check end_y > y and end_y < y + height
        let (label_x, label_y) = labelAt(spoke)
        check label_x > x and label_x < x + width
        check label_y > y and label_y < y + height


  test "a window is cut to its frame rather than to the widest one":
    # Every frame in one set of bounds would leave frames with ways out one way only mostly empty.
    #   That is whole reason window moves at all.
    var sizes: seq[(int, int)] = @[]
    for here in FRAMES:
      let (_, _, width, height) = windowFrame(here)
      if (width, height) notin sizes:
        sizes.add (width, height)
    check sizes.len > 1
    for here in FRAMES:
      let (_, _, width, height) = windowFrame(here)
      check width <= BOUNDS_SPOKES[2]
      check height <= BOUNDS_SPOKES[3]


  test "`free` fans four ways out, and its window is widest of all, at 728 units":
    # Hold figure that doc of `app.centreOnHeld` gives for scrolling drawing to frame held.
    let free = fromKey("--.").get
    check spokesFrame(free).len == 4
    for here in FRAMES:
      check windowFrame(here)[2] <= windowFrame(free)[2]
    check windowFrame(free)[2] == 728  # `app/app.nim`, `centreOnHeld`


  test "the middle is inside every window, with the drawing around it":
    for here in FRAMES:
      let (x, y, width, height) = windowFrame(here)
      check MIDDLE[0] > x and MIDDLE[0] < x + width
      check MIDDLE[1] > y and MIDDLE[1] < y + height



suite "Internal: The moving":
  test "the style sheet declares each time of the drawing":
    let declared = styleClose()
    for (name, time) in {"--pass-at": TEMPO_CLOSE.pass_at,
        "--pass": TEMPO_CLOSE.pass, "--fold-spread": SPREAD_FOLD,
        "--fold-lag": LAG_FOLD, "--fold-leaf": TIME_FOLD_LEAF,
        "--fold-branch": TIME_FOLD_BRANCH, "--shrink-at": START_SHRINK,
        "--shrink": TIME_SHRINK, "--centre-at": START_CENTRE,
        "--centre": TIME_CENTRE, "--grow-delay": DELAY_GROW,
        "--grow-spread": SPREAD_GROW, "--leaf-delay": DELAY_LEAF,
        "--grow": TIME_GROW}:
      check declared.contains(name & ": " & $time & "ms")


  test "the move is told one clause at a time, in the one order":
    # Ways not taken go first, so that what mark does next is only thing moving.
    #   Frame left behind goes only once mark has left it.
    #   Drawing recentres only once that frame has gone.
    check TEMPO_CLOSE.pass_at >= SPREAD_FOLD + LAG_FOLD + TIME_FOLD_BRANCH
    check TEMPO_CLOSE.pass_at >= SPREAD_FOLD + TIME_FOLD_LEAF
    check START_SHRINK >= TEMPO_CLOSE.pass_at + TEMPO_CLOSE.pass
    check START_CENTRE >= START_SHRINK + TIME_SHRINK
    # Leaf folds before its own branch, so way out goes leaf first.
    check TIME_FOLD_LEAF <= LAG_FOLD + TIME_FOLD_BRANCH


  test "nothing is still moving when the drawing is replaced":
    # Animation's clock starts frame or two after page asks for phase.
    #   So anything timed to end exactly on time ends late, and is cut off wherever it got to.
    #   That is what seam looks like.
    check MARGIN_SEAM > 0'ms
    check START_CENTRE + TIME_CENTRE + MARGIN_SEAM <= TEMPO_CLOSE.timeLeave
    check TEMPO_CLOSE.timeMove > TEMPO_CLOSE.timeLeave
    check TEMPO_CLOSE.timeLeadOn >= TEMPO_CLOSE.timeMove


  test "a plain integer is no span of time":
    # Refuse count with no unit, so no span reads as pixels or beats.
    check not compiles(MARGIN_SEAM + 1)
    check not compiles(Tempo(pass: 60))
    check compiles(MARGIN_SEAM + 1'ms)
    check compiles(Tempo(pass: 60'ms))


  test "the drawing is sized in numbers, so the room it has can be divided by it":
    # Length cannot be divided by length.
    #   One thing style sheet has to work out is room it has over width drawing wants.
    #   So drawing hands over numbers and takes back unit to multiply them by.
    #   Everything drawing is made of is multiple of that one unit.
    for here in FRAMES:
      let
        picture = renderSpokes(here)
        (_, _, width, height) = windowFrame(here)
      check picture.contains("--w: " & $width & "; --h: " & $height & ";")
      check not picture.contains("--w: " & $width & "px")
      check picture.contains("--bw: " & $BOUNDS_SPOKES[2] & "; --bh: " &
          $BOUNDS_SPOKES[3])
    # What is read inside picture stays length: those are its own units,
    #     and they scale with it already.
    check renderSpokes(FRAMES[0]).contains("--ox: " & $MIDDLE[0] & "px")


  test "a drawing may shrink to fit, but never past reading its own names":
    # Whole drawing shrinks together, names included.
    #   So fitting it into any room at all would mean fitting it into room where it says nothing.
    #   Floor is tied to size name is drawn at, so two cannot drift.
    #   Read back off style sheet, so floor page applies is checked, not formula that writes it.
    check SIZE_LABEL_LEAST < SIZE_LABEL
    const key = "--least-unit: "
    let
      style = styleClose()
      at = style.find(key)
    require at >= 0
    let shuts = style.find("px", at)
    require shuts > at
    let
      unit = parseFloat(style[at+key.len..<shuts])
      rounding = 0.5 * pow(10.0, -float(PLACES_UNIT))  # Most that writing to its places moves it.
    check abs(unit * SIZE_LABEL - SIZE_LABEL_LEAST) <= rounding * SIZE_LABEL


  test "the map says a move in less time, having less to say":
    # Both drawings pass same mark along same move, and that is all map has to do.
    #   Made to keep close drawing's time, it would stand there finished.
    #   That is read as page having stopped rather than as move.
    check TEMPO_WIDE.timeLeave < TEMPO_CLOSE.timeLeave
    check TEMPO_WIDE.timeMove < TEMPO_CLOSE.timeMove
    # Nothing is built or torn down on map.
    #   So mark leaves at once, and nothing is left running once it lands.
    check TEMPO_WIDE.pass_at == 0'ms
    check TEMPO_WIDE.grown == 0'ms
    check TEMPO_WIDE.settle == MARGIN_SEAM
    # Both declare same two times to their style sheets, in same words.
    check stylePass(TEMPO_WIDE).contains("--pass: ")
    check styleClose().contains("--pass: ")


  test "a stagger is shared out, so a crowded frame still finishes on time":
    for here in FRAMES:
      let picture = renderSpokes(here)
      # Last way out is given whole budget and no more, however many ways there are.
      #   Step per way would run past end of phase.
      check picture.count("--turn: 0") >= 1
      if spokesFrame(here).len > 1:
        check picture.contains("--turn: 1.000")


  test "every phase names itself to the style sheet, distinctly":
    var named: seq[string] = @[]
    for moving in Motion:
      check phase(moving).len > 0
      check phase(moving) notin named
      named.add phase(moving)


  test "while leaving, the way taken is marked and every other is folding":
    for here in FRAMES:
      for spoke in spokesFrame(here):
        let picture = renderSpokes(here, Motion.Leaving, some(spoke.to))
        check picture.count("spoke taken") + picture.count("spoke two taken") == 1
        check picture.count(" taken\"") == 1
        check picture.count(" going\"") == spokesFrame(here).len - 1


  test "a frame standing still is neither taking nor folding":
    for here in FRAMES:
      let picture = renderSpokes(here)
      check not picture.contains(" taken\"")
      check not picture.contains(" going\"")


  test "every leaf is grown from the place it occupies":
    for here in FRAMES:
      let picture = renderSpokes(here)
      for spoke in spokesFrame(here):
        let (x, y) = endSpoke(spoke)
        check picture.contains("--lx: " & $x & "px; --ly: " & $y & "px")
      # Branch grows from middle, and middle is one place for them all.
      check picture.count("--ox: ") == 1


  test "a move ends on the very drawing the frame reached is given at rest":
    # This is whole of why swap cannot be seen.
    #   What leaving drawing recentres on has to be, to pixel, what frame reached is drawn as.
    #   That is frame standing still: same window, same place on screen.
    for here in FRAMES:
      for spoke in spokesFrame(here):
        let
          leaving = renderSpokes(here, Motion.Leaving, some(spoke.to))
          resting = renderSpokes(spoke.to)
          (_, _, width, height) = windowFrame(spoke.to)
          (pan_x, pan_y) = pan(windowFrame(spoke.to))
          (end_x, end_y) = endSpoke(spoke)
        # Window it ends in is window frame reached is given.
        check leaving.contains("--to-w: " & $width & "; --to-h: " & $height)
        check resting.contains("--w: " & $width & "; --h: " & $height)
        # And it ends panned so that frame reached is left exactly where middle will be.
        #   That frame stands out where its way out put it.
        check leaving.contains(
          "--to-px: " & $(pan_x + MIDDLE[0] - end_x) & "; --to-py: " & $(pan_y + MIDDLE[1] - end_y),
        )
        check resting.contains("--px: " & $pan_x & "; --py: " & $pan_y)


  test "the mark carries the distance from the frame held to the one chosen":
    for here in FRAMES:
      for spoke in spokesFrame(here):
        let
          picture = renderSpokes(here, Motion.Leaving, some(spoke.to))
          (end_x, end_y) = endSpoke(spoke)
        check picture.contains("--mx: " & $(end_x - MIDDLE[0]) & "px; --my: " &
            $(end_y - MIDDLE[1]) & "px")
    # Standing still it goes nowhere.
    check renderSpokes(FRAMES[0]).contains("--mx: 0px; --my: 0px")



suite "Internal: The close drawing":
  test "only the frame held and the frames it reaches are drawn":
    for here in FRAMES:
      let picture = renderSpokes(here)
      for target in FRAMES:
        let
          is_drawn = picture.contains("data-frame=\"" & target.key & "\"")
          is_reachable = target == here or classify(here, target).isSome or
              compound(here, target).isSome
        check is_drawn == is_reachable


  test "the frame held is the one in the middle":
    for here in FRAMES:
      let picture = renderSpokes(here)
      # Drawn at middle of space, whatever window that frame is seen
      #     through: window moves, middle does not.
      check picture.contains(
        "<g class=\"core\"><g class=\"node held\" " & "data-frame=\"" & here.key & "\">",
      )


  test "one frame is marked, and it is the frame being held":
    for here in FRAMES:
      let picture = renderSpokes(here)
      check picture.count("class=\"mark\"") == 1
      check picture.count("class=\"core\"") == 1

## Draw only where couple are and where they can go next.
##
##   Map of everything answers "what is there"; this answers "what now".
##     Frame couple hold sits in middle, and every move away
##         from it is spoke: nothing else is drawn.
##     Cost of drawing nothing else: whole ontology is not visible here
##         -- map keeps that job.  Accepted -- everything else is
##         distraction from one decision being made.
##   Spokes keep map's sense of direction.
##     Move `collect` takes hand, so it points up; `drop` releases one, so it points down.
##     Compound move is two moves and goes out to side.
##     Dancer who has read one drawing can read other.
##   Frame couple came from is remembered so that drawing can start it where it was.
##     Drawing then lets it arrive: spoke that was taken becomes middle.
##       That is what taking it means.
##   Every frame is drawn in one fixed space.
##     So coordinate means same place whichever frame is held.
##     Node can travel from where it was to where it is.
##     What changes between frames is *window* on that space, cut to what that frame needs.
##       Frame whose ways out all point up has nothing below it.
##         It is seen through shorter window than one with ways out both ways.
##     Cost of one space for every frame: any one frame fills corner of it.
##       So each must be seen through its own window.
##       Window and drawing have to move together.
##         That is what makes change of frame one movement rather than cut.

{.experimental: "strictFuncs".}

import std/[math, options, strutils]

import ./[diagram, frame, map, measure, motion, transition]
import ./draw/[geometry, style]



#[ Layout ]#

const  #  Lay out spokes: middle, nodes, length and spread of spokes, and names.
  CENTRE_X = 330
  CENTRE_Y = 268
  WIDTH_NODE = 112
    ## Set width every frame in drawing is drawn at, one held included.
    ##   One size for all of them.
    ##     Frame chosen stays on screen across moment drawing is replaced.
    ##     Drawn at two sizes, it would have to be scaled from one to other.
    ##       Node's plate and its name do not scale with its width.
    ##       So two would never quite line up.
    ##     Which frame is held is said by mark around it instead of by its size.
  RADIUS_SPOKE = 240  ## Set length of lone spoke; crowded one reaches further.
  STEP_SPOKE = 40'deg  ## Set angle between two spokes of same kind.
  EXTENT_CROWDED = 30  ## Set how much further fan reaches for each spoke it holds past first.
  SIZE_LABEL* = 11  ## Set size name is drawn at, in drawing's own units.
  SIZE_LABEL_LEAST* = 8
    ## Set smallest name may end up on screen, once drawing has been
    ##     shrunk.
  PLACES_UNIT* = 3  ## Count decimal places style sheet writes least unit to.
    ##   Drawing shrinks to whatever room there is.
    ##     Whole of it shrinks together, names included.
    ##   Past this, names are shapes rather than words.
    ##     Drawing of your options whose options cannot be read is not worth fitting.
    ##     Below it, drawing keeps its size and scrolls instead.
  ROOM_NAME = 24  ## Set room frame's own name takes above it.
  OFFSET_LABEL = 6  ## Leave gap between frame and name of move that reaches it.
    ##   Move is named under frame it arrives in rather than along line that leads there.
    ##     Along line, four names leaving one middle crowd each other however far out they are put.
    ##     Under frames, they are as far apart as frames are.
  UP = 0'deg  ## Set bearing collect points along, clockwise from up as `bearing` of drawing reads.
  DOWN = 180'deg  ## Set bearing drop points along.
  ASIDE = 90'deg  ## Set bearing compound move points along.



#[ Tempo ]#

const  #  Set time of folding and growing of ways, in milliseconds.
  SPREAD_FOLD* = 60'ms  ## Set budget for starting one way folding after another.
  LAG_FOLD* = 50'ms  ## Set how far behind its own leaf branch begins to fold.
  TIME_FOLD_LEAF* = 120'ms  ## Set time of folding one leaf away: leaf growing, run backwards.
  TIME_FOLD_BRANCH* = 110'ms
    ## Set time of folding one branch back into middle: branch growing, run backwards.
  TIME_SHRINK* = 140'ms  ## Set time of shrinking away frame left behind, once mark has left it.
  TIME_CENTRE* = 340'ms
    ## Set time of recentring drawing on frame reached, which is now all there is.
  DELAY_GROW* = 50'ms  ## Wait after drawing is replaced before first new way grows.
  SPREAD_GROW* = 90'ms  ## Set budget for starting one way growing after another.
  DELAY_LEAF* = 100'ms
    ## Wait between branch growing and its own leaf.
    ##   That makes drawing read as branches first and leaves after, rather than as one bloom.
  TIME_GROW* = 170'ms  ## Set time of growing one branch, or one leaf once its branch has arrived.


const TEMPO_CLOSE* = Tempo(
  ## Hold how long this drawing takes to say move.
  ##   It has most to do of any of them.
  ##     Ways not taken have to be out of way before mark can move.
  ##     Ways out of frame reached have to be built afterwards.
  ##     So mark sets off late, and drawing is still working long after it has arrived.
  pass_at: SPREAD_FOLD + LAG_FOLD + TIME_FOLD_BRANCH,
  pass: 200'ms,
  settle: TIME_SHRINK + TIME_CENTRE + MARGIN_SEAM,
  grown: DELAY_GROW + SPREAD_GROW + DELAY_LEAF + TIME_GROW,
)


const  #  Set when frame left behind goes, and when drawing recentres.
  START_SHRINK* = TEMPO_CLOSE.pass_at + TEMPO_CLOSE.pass
    ## Compute when frame left behind starts to go, which is once mark has left.
  START_CENTRE* = START_SHRINK + TIME_SHRINK
    ## Compute when drawing starts recentring on one frame left in it.


type  #  Define one way out of frame, as spoke draws it.
  Spoke* = object  ## Define one way out of frame couple are holding.
    to*: Frame  ## Hold frame it arrives in.
    side*: Side  ## Name arm that acts, which is ink it is drawn in.
    lines*: seq[string]  ## Hold name of move, line by line.
    is_compound*: bool  ## Tell whether it is two moves rather than one.
    back*: Option[Side]  ## Name arm that acts coming other way, where they differ.
    angle*: Degrees  ## Hold bearing it leaves middle along, clockwise from up.
    radius*: int  ## Hold how far out it puts frame it arrives in.
    turn*: int  ## Hold its place in order ways grow and fold.


func styleClose*(): string =
  ## Write this drawing's own times onto it, beside ones every drawing has.
  stylePass(TEMPO_CLOSE) & "; --fold-spread: " & $SPREAD_FOLD &
      "ms; --fold-lag: " & $LAG_FOLD & "ms; --fold-leaf: " & $TIME_FOLD_LEAF &
      "ms; --fold-branch: " & $TIME_FOLD_BRANCH & "ms; --shrink-at: " & $START_SHRINK &
      "ms; --shrink: " & $TIME_SHRINK & "ms; --centre-at: " & $START_CENTRE &
      "ms; --centre: " & $TIME_CENTRE & "ms; --grow-delay: " & $DELAY_GROW &
      "ms; --grow-spread: " & $SPREAD_GROW & "ms; --leaf-delay: " & $DELAY_LEAF &
      "ms; --grow: " & $TIME_GROW & "ms" &
    # Drawing is laid out in numbers rather than lengths.
    #   So style sheet can divide room it has by them.
    # These are what it multiplies them back up by, and how far down it may go.
    "; --least-unit: " & formatFloat(SIZE_LABEL_LEAST / SIZE_LABEL, ffDecimal, PLACES_UNIT) &
    "px"



#[ Concepts ]#

func fanned(spokes: seq[Spoke], base: Degrees): seq[Spoke] =
  ## Place spokes of one kind about `base`, `STEP_SPOKE` apart.
  ##   Crowded fan reaches further out, so that its spokes end up as far apart
  ##       as pair of them would be.
  for index, spoke in spokes:
    var placed = spoke
    placed.angle = base + (float(index) - float(spokes.len - 1) / 2) * STEP_SPOKE
    placed.radius = RADIUS_SPOKE + (spokes.len - 1) * EXTENT_CROWDED
    result.add placed


func spokesFrame*(here: Frame): seq[Spoke] =
  ## Get every way out of frame, in order they are drawn.
  ##   Collects, then drops, then compound moves: order eye reads them in.
  ##     That is up page, then down it, then out to side.
  for helper in [Helper.Collect, Helper.Drop]:
    var same_kind: seq[Spoke] = @[]
    for move in moves(here):
      if move.helper != helper:
        continue
      same_kind.add Spoke(
        to: move.to,
        side: move.side,
        lines: label(here, move),
        is_compound: false,
      )
    result.add fanned(same_kind, if helper == Helper.Collect: UP else: DOWN)

  var named: seq[Spoke] = @[]
  for target in FRAMES:
    let compounded = compound(here, target)
    if compounded.isNone:
      continue
    # Compound move has arm going out and different one coming back.
    #   That is arm that ends up holding, for `place`, or on top, for `cut` (`sideCompound`).
    # Drawing is inked in both: one arm for line that only ever means one.
    named.add Spoke(
      to: target,
      side: sideCompound(here, target).get,
      back: sideCompound(target, here),
      lines: @[nameCompound(here, target), "two moves"],
      is_compound: true,
    )
  result.add fanned(named, ASIDE)

  for index in 0..<result.len:
    result[index].turn = index


func endSpoke*(spoke: Spoke): (int, int) =
  ## Get where spoke puts frame it arrives in.
  let point = polar(float(CENTRE_X), float(CENTRE_Y), float(spoke.radius), spoke.angle)
  (int(round(point.x)), int(round(point.y)))


func labelAt*(spoke: Spoke): (int, int) =
  ## Get where name of spoke sits, under frame it arrives in.
  let (x, y) = endSpoke(spoke)
  (x, y + heightFrame(WIDTH_NODE) div 2 + OFFSET_LABEL +
    spanPlate(spoke.lines)[1] div 2)



#[ Ink ]#

# Arm inks come from `map.colourArm`, and quiet ink from `draw/style`.
#   Label plates come from `map.stack`.
#   This drawing shares them rather than repeats them.
#   Two views draw one ontology, and reader moves between them.
#     So line that changed hue on way, or name that changed its plate, would be saying something.


func textHalf(lines: seq[string]): int = spanPlate(lines)[0] div 2
  ## Get how far plate of lines reaches either side of point it is centred on.


func naming(x, y: int; lines: seq[string]; colour: string): string =
  ## Draw name of spoke, over plate so that it reads across its line.
  ##   `map.stack`, in this drawing's own font and ink: one plate rule, worn
  ##       by both views.
  stack(x, y, lines, fontLabel(SIZE_LABEL) & "; fill: " & colour, "spoke-plate")



#[ Space And Window ]#

func windowFrame*(here: Frame, ways: seq[Spoke]): (int, int, int, int) =
  ## Get window one frame is seen through: bounds it and its ways out need, and no more.
  ##   Frame with only collects has nothing below it, and frame with only drops has nothing above.
  ##     So bounds that hold one frame are not bounds that hold another.
  ##     This is what window is cut to; it is not what frame is drawn in.
  ##   Window is cut to drawing and drawing slides under it, which is why
  ##       both have to move together.
  ##   `ways` are `spokesFrame(here)`, which caller that has them hands in.
  const pad = 14
  # Frame's name is often wider than frame it names, and name is part of drawing.
  #   Bounds measured to pictures alone would cut words off.
  let plate = reachPlate(WIDTH_NODE)
  var
    left = CENTRE_X - max(plate.across, textHalf(@[here.describe]))
    right = CENTRE_X + max(plate.across, textHalf(@[here.describe]))
    top = CENTRE_Y - heightFrame(WIDTH_NODE) div 2 - ROOM_NAME
    bottom = CENTRE_Y + plate.down
  for spoke in ways:
    let
      (x, y) = endSpoke(spoke)
      (_, label_y) = labelAt(spoke)
      # Measured at size way out grows to when it is one taken.
      #   It grows where it stands, and window cut any tighter would clip it.
      half = max(textHalf(spoke.lines & spoke.to.describe), plate.across)
    left = min(left, x - half)
    right = max(right, x + half)
    top = min(top, y - heightFrame(WIDTH_NODE) div 2 - ROOM_NAME)
    bottom = max(
      bottom,
      max(label_y + spanPlate(spoke.lines)[1] div 2, y + heightFrame(WIDTH_NODE) div 2),
    )
  (left - pad, top - pad, right - left + 2 * pad, bottom - top + 2 * pad)


func windowFrame*(here: Frame): (int, int, int, int) = windowFrame(here, spokesFrame(here))
  ## Get window one frame is seen through, for its own ways out.


func boundsSpokes(): (int, int, int, int) {.compileTime.} =
  ## Get one space every frame is drawn in: bounds that hold them all.
  ##   Fitting space to each frame would move middle from frame to frame.
  ##     Node would then travel in from where it was.
  ##       It would be travelling in coordinate system that had changed under it.
  ##   One space for all of them means place is place, and window does fitting instead.
  var (left, top, right, bottom) = (CENTRE_X, CENTRE_Y, CENTRE_X, CENTRE_Y)
  for here in FRAMES:
    let (x, y, width, height) = windowFrame(here)
    left = min(left, x)
    top = min(top, y)
    right = max(right, x + width)
    bottom = max(bottom, y + height)
  (left, top, right - left, bottom - top)


const BOUNDS_SPOKES* = boundsSpokes()
  ## Hold space every frame is drawn in, as `x`, `y`, `width`, `height`.


func pan*(window: (int, int, int, int)): (int, int) =
  ## Get where drawing sits behind window, so window shows that part.
  (BOUNDS_SPOKES[0] - window[0], BOUNDS_SPOKES[1] - window[1])



#[ Drawing ]#

func classSpoke(spoke: Spoke, motion: Motion, taken: Option[Frame]): string =
  ## Say what one way out of frame is doing while couple move.
  result = "spoke" & (if spoke.is_compound: " two" else: "")
  if motion != Motion.Leaving:
    return
  result.add(if taken == some(spoke.to): " taken" else: " going")


func renderSpokes*(here: Frame, motion = Motion.Still, taken = none(Frame)): string =
  ## Draw frame couple hold, every way out of it, and move being
  ##     made.
  ##   While move is being told, this draws frame it is being made *from*.
  ##     Whole sentence happens in this one drawing, without page touching it again.
  ##     Ways not taken fold, and mark passes along way taken.
  ##     Frame left behind goes, and drawing recentres on frame reached.
  ##   What that leaves at end is one frame, marked, in middle of window cut for it.
  ##     Nothing is around it.
  ##     That is exactly drawing this function returns for that frame standing still.
  ##     So page can replace one with other there, and no reader can tell.
  let
    (bounds_x, bounds_y, bounds_width, bounds_height) = BOUNDS_SPOKES
    is_leaving = motion == Motion.Leaving and taken.isSome
    ways = spokesFrame(here)
    window = windowFrame(here, ways)
    (pan_x, pan_y) = pan(window)
  # Where drawing has to end up for frame reached to be sitting where frame it is holding sits.
  #   That is its own window, shifted by distance from middle.
  #     Distance runs out to wherever along drawing that frame is standing now.
  var
    reached = window
    (landing_pan_x, landing_pan_y) = (pan_x, pan_y)
    (shift_x, shift_y) = (0, 0)
  if is_leaving:
    for spoke in ways:
      if spoke.to != taken.get:
        continue
      let (end_x, end_y) = endSpoke(spoke)
      reached = windowFrame(taken.get)
      let (reached_pan_x, reached_pan_y) = pan(reached)
      (landing_pan_x, landing_pan_y) = (
        reached_pan_x + CENTRE_X - end_x,
        reached_pan_y + CENTRE_Y - end_y,
      )
      (shift_x, shift_y) = (end_x - CENTRE_X, end_y - CENTRE_Y)

  # Every number animation spends is written here.
  #   So style sheet holds shape of movement, and this holds its size.
  # Window and pan are bare numbers, not lengths.
  #   Style sheet has to divide room it has by width drawing wants.
  #   Length cannot be divided by length.
  #   So drawing hands over numbers, and takes back one unit to multiply them by.
  #   Everything drawing is made of is multiple of that one unit.
  #     So scaling it is one value changing.
  #
  # `--mx`, `--my`, `--ox` and `--oy` stay lengths.
  #   They are read inside picture, in its own units, and scale with it already.
  result = "<div class=\"viewport " & phase(motion) & "\" style=\"" &
      styleClose() & "; --bw: " & $bounds_width & "; --bh: " & $bounds_height &
      "; --w: " & $window[2] & "; --h: " & $window[3] &
      "; --px: " & $pan_x & "; --py: " & $pan_y &
      "; --to-w: " & $reached[2] & "; --to-h: " & $reached[3] &
      "; --to-px: " & $landing_pan_x & "; --to-py: " & $landing_pan_y &
      "; --mx: " & $shift_x & "px; --my: " & $shift_y &
      "px; --ox: " & $CENTRE_X & "px; --oy: " & $CENTRE_Y & "px\">"
  result.add "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"" & $bounds_x & " " &
      $bounds_y & " " & $bounds_width & " " & $bounds_height & "\" width=\"" & $bounds_width &
      "\" height=\"" & $bounds_height &
      "\" class=\"spokes\" role=\"img\">" &
      "<title>" & here.describe & ", and every move away from it</title>"

  # Each way out in turn: its branch from middle, then frame and
  #     name it carries.
  for spoke in ways:
    let
      (x, y) = endSpoke(spoke)
      (label_x, label_y) = labelAt(spoke)
      colour = colourArm(spoke.side)
      # Stagger is share of one budget rather than step of its own.
      #   So last way out finishes when phase does, however many there are.
      share =
        if ways.len < 2: "0"
        else: formatFloat(spoke.turn / (ways.len - 1), ffDecimal, 3)
    result.add "<g class=\"" & classSpoke(spoke, motion, taken) &
        "\" style=\"--turn: " & share & "; --lx: " & $x & "px; --ly: " & $y &
        "px\">"
    # Branch grows out of middle and leaf out of its own place.
    #   So each carries point it moves about, rather than borrowing drawing's.
    result.add "<g class=\"branch\">"
    if spoke.back.isSome and spoke.back.get != spoke.side:
      # Two moves, two arms.
      #   Inked from middle out in arm that acts coming back.
      #   Inked from halfway out in arm that acts going.
      let (halfway_x, halfway_y) = ((CENTRE_X + x) div 2, (CENTRE_Y + y) div 2)
      result.add "<line class=\"spoke-line\" x1=\"" & $CENTRE_X & "\" y1=\"" &
          $CENTRE_Y & "\" x2=\"" & $halfway_x & "\" y2=\"" & $halfway_y & "\" style=\"stroke: " &
          colourArm(spoke.back.get) & "\"/>"
      result.add "<line class=\"spoke-line\" x1=\"" & $halfway_x & "\" y1=\"" & $halfway_y &
          "\" x2=\"" & $x & "\" y2=\"" & $y & "\" style=\"stroke: " & colour &
          "\"/>"
    else:
      result.add "<line class=\"spoke-line\" x1=\"" & $CENTRE_X & "\" y1=\"" &
          $CENTRE_Y & "\" x2=\"" & $x & "\" y2=\"" & $y & "\" style=\"stroke: " &
          colour & "\"/>"
    result.add "</g>"
    result.add "<g class=\"leaf\">"
    result.add "<g class=\"bud\">" & nodeAt(spoke.to, x, y, WIDTH_NODE,
      (if spoke.is_compound: "two" else: "reachable")) & "</g>"
    result.add "<g class=\"tag\">" & naming(label_x, label_y, spoke.lines,
      (if spoke.is_compound: DIM else: colour)) & "</g>"
    result.add "</g></g>"

  # Frame held, and then mark on it.
  #   Mark is drawn last so that it reads over whatever it is marking.
  #   It can then leave without taking it along.
  result.add "<g class=\"core\">" &
      nodeAt(here, CENTRE_X, CENTRE_Y, WIDTH_NODE, "held") & "</g>"
  result.add markAt(CENTRE_X, CENTRE_Y, WIDTH_NODE)
  result.add "</svg></div>"

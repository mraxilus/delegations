## Fit selection or hover outline to its object, in screen pixels.
##
## Outline says "this one", and says it best when its path echoes thing it surrounds.
##   Ring reads as *that point*, pair of rails as *that line*, circle lying on plane as
##   *that plane*.
##   One screen-space circle for all three said only "something here".
##   On plane it said it in wrong place: centred on support disc is not drawn around.
## Every outline keeps same clear space between object's drawn edge and its path.
##   Space is `GAP_OUTLINE` pixels, so three read as one family.
##   Gap is measured from sizes object is drawn at, so changing draw size moves outline with it.
##     Sizes are `mesh.radiusPixelsAt`, `mesh.WIDTH_LINE_OBJECT` and `mesh.EXTENT_PLANE_F`.
##
##   |------------------|---------------------------------------------------------------|
##   | Kind             | Outline                                                       |
##   |------------------|---------------------------------------------------------------|
##   | Point            | `Ring`: circle in screen space, about drawn point.            |
##   | Line             | `Rails`: two screen-space segments flanking its projection.   |
##   | Plane            | `Loop`: circle lying *on plane*, outside its own rim.         |
##   | Horizon line     | `Bands`: two small circles on sky flanking great circle       |
##   |                  |   line itself is drawn as.                                    |
##   | Horizon plane    | `Frame`: boundary around whole viewport, since object it      |
##   |                  |   marks is whole sky.                                         |
##   | Horizon point    | `Ring`, about star it is drawn as.                            |
##   |------------------|---------------------------------------------------------------|
##
## Last two draw fixed to eye rather than around point in scene.
##   What outline surrounds is *whatever is drawn*, and both are drawn: great circle and
##   whole sky.
## Every place reckoned here is about view origin, as frame's eye and transform are.
##   Geometry is world's, so its anchor is read about it once (`euclid.toView`).
##   Line is joined with eye as line through that anchor.
##     Join with world line far out lands on world's step, at eye that stands metre off line.
## Outlines are described here, and drawn by each render path's foreground layer.
##   Layers are `main.drawSelectionOutline` and browser scripts's SVG overlay.
##   Outlines are never drawn as scene geometry.
##     Loop lying exactly on plane would z-fight with its fill.
##     Outline occluded by object it marks is not outline.
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import pga
import ./[boundary, camera, picking, tessellate]



#[ Outline Configuration ]#

const  #  Fix gap, width and opacity of outline, and size and margins of its label.
  GAP_OUTLINE* = 6.0
    ## Set clear space between object's drawn edge and its outline, in pixels.
    ##   One number for all three shapes.
    ##     Consistent band of untouched background is what makes selection legible.
    ##   Held tight: wide band reads as second object.
    ##     On several selected objects bands become busiest thing on screen.
  HEIGHT_OUTLINE_LABEL* = 16.0
    ## Set nominal height of selected object's name label, in pixels.
    ##   Label's centre is placed half this above outline's top.
    ##     So text box sits clear of path whichever font face each front-end sets.
    ##     Font faces differ, metrics stay theirs.
    ##   Fourteen is comfortable floor glanceable on-screen text research puts on font face size.
    ##     It read small over scene; sixteen asked for by eye, at semibold weight.
  WIDTH_OUTLINE_LABEL_HALO* = 2.0
    ## Set width of halo around label's letters, in pixels.
    ##   Halo wears scene's backdrop colour, not outline's white.
    ##     Halo that blends with ground knocks surroundings out of letters.
    ##     One that contrasts dominates them (cartographic label practice).
    ##   Two pixels clears disc under label without thickening strokes.
  ALPHA_OUTLINE_LABEL_HALO* = 0.85'f32
    ## Set halo's opacity.
    ##   Solid enough to clear, soft enough to keep object's edge showing beside letters.
  MARGIN_LABEL_VIEW* = 40.0
    ## Set how far in from view's edge line's label anchor is held, in pixels, along line.
    ##   Support off screen slides anchor along visible stretch.
    ##     Anchor stops this far from edge it left through.
    ##   Whole label then stays readable rather than half cut.
  MARGIN_LABEL_EDGE* = 4.0
    ## Keep label's whole box this far inside view's edge, in pixels; see `labelInView`.
    ##   Room for halo's stroke, `WIDTH_OUTLINE_LABEL_HALO`, and one pixel of air.
  MARGIN_LABEL_FOOT* = 40.0
    ## Stand frame's label's box this far above view's bottom edge, in pixels.
    ##   Scale bar sits in that corner, 14 in from edge and 19 tall, so its top is 33 up;
    ##   `GAP_OUTLINE` of air over it. Both front-ends draw that bar there, so both put one
    ##   label in one place.
  MARGIN_LABEL_HORIZON* = 12.0
    ## Stand horizon line's and horizon plane's labels this far in from view's edge, in pixels.
    ##   Distance lies beyond push `clearanceBeside` gives off their anchor.
    ##   Name flush against edge or corner read as cut off.
  PIXELS_TIE_LEFTMOST* = 0.5
    ## Treat path points this close in x as one column, and take higher; see
    ##   `placeLabelAboveLeftmost`. Under what any screen draws.
  WIDTH_OUTLINE_COMET* = 3.5'f32
    ## Widen comet to this thickness at head, in pixels, tapering to `WIDTH_OUTLINE`.
    ##   Thicker than `WIDTH_OUTLINE`, whole of how it reads: weight separates lit part from rest.
    ##     Outline is already pure white, with nowhere brighter to go.
    ##   Tail meets line at *exactly* its width, so only head is edge.
    ##   One width for orientation pulse and drag band alike: same mark saying same thing.
  WIDTH_OUTLINE* = 1.5'f32
    ## Set thickness of every outline, and of drag rubber-band, in pixels.
    ##   Thinner than object it marks (`WIDTH_LINE_OBJECT`), so outline reads as
    ##   annotation rather than heavier geometry.
  ALPHA_BAND* = 0.85'f32  ## Draw drag rubber-band this much of full opacity.
  ALPHA_OUTLINE_SELECTED* = 0.9'f32
    ## Draw selection's outline this much of full opacity.
    ##   Short of full: pure white at full strength is brighter than any object it surrounds.
    ##     That inverts emphasis.
    ##   Hair of transparency settles it behind geometry.
  ALPHA_OUTLINE_HOVER* = 0.6'f32
    ## Draw hover's outline this much of full opacity.
    ##   Hover wears same outline selection does.
    ##     So hovering line previews exactly rails selecting it would draw.
    ##   Weight alone tells two apart.
  SEGMENTS_OUTLINE_LOOP* = 64
    ## Cut plane's outline circle into this many pieces before projecting.
    ##   Fewer than rim's `SEGMENTS_CIRCLE_HORIZON`: thin overlay whose corners fall below
    ##   pixel well before visible.

const  #  Fix how rails, bands, frame and pulse are cut, placed, timed and lit.
  SEGMENTS_OUTLINE_RAILS* = 4
    ## Bound how many segments line's rails come to.
    ##   One each side, each cut into two halves `tessellate.addLine` draws line as.
  OFFSET_OUTLINE_RAIL* = 0.5 * float(WIDTH_LINE_OBJECT) + GAP_OUTLINE
    ## Place each of line's rails this far from line, in pixels.
    ##   Exactly, everywhere along it, at every orientation and distance.
    ##     Offset is applied in screen space rather than as world step.
    ##     See `outlineRails`.
    ##   World offset read well in common case, parallel lines sharing vanishing point.
    ##     But *rate* of convergence was perspective's.
    ##     Along half whose far point lies behind eye it was flare, not convergence.
    ##     Measured over three cameras on demo's line; figures in `PROVENANCE.md`.
    ##     With screen offset every flat half reads stated gap at every sample.
    ##     Converging halves still close on vanishing point.
    ##   Ceiling on gap *at support* alone left flare along half untouched.
  PASSES_OUTLINE_RAIL* = 4
    ## Fix how many times line's rails settle toward gap they may read.
    ##   Each pass narrows offset by factor last reading was over by.
    ##     Narrowing moves where each rail leaves viewport, so extent shifts under answer.
    ##   Measured over camera sweep: two passes settle every camera exactly.
    ##     Four because loop stops when reading is inside ceiling, so spare passes cost
    ##     nothing.
  CLEARANCE_OUTLINE_TOUCH* = 54.5
    ## Push every outline outward by up to this many pixels partway through touch hold.
    ##   Settles back as hold completes.
    ##   Fingertip covers what it presses, so outline filling underneath says nothing to
    ##   person filling it.
    ##   Sized from far end: point's ring reaches about twice thumb's contact patch at peak.
    ##     That holds in framebuffer pixels and CSS pixels alike.
    ##     See browser scripts on two layers.
    ##   Added in pixels rather than multiplied.
    ##     So it means one thing on point's ring and on rim hundreds of pixels across.
    ##   Mouse never sees it: cursor hides nothing.
  SEGMENTS_OUTLINE_BANDS* = 48
    ## Cut each of horizon line's two flanking circles into this many pieces.
    ##   Fewer than `SEGMENTS_CIRCLE_HORIZON`, for reason `SEGMENTS_OUTLINE_LOOP` gives.
  POINTS_OUTLINE_BAND* = SEGMENTS_OUTLINE_BANDS + 2
    ## Bound points one band is drawn through, sampling and cut ends together.
    ##   Two past sampling: band edge of view cuts carries crossing point at each end.
  SEGMENTS_OUTLINE_FRAME* = 64
    ## Cut horizon plane's boundary into this many even angular steps.
    ##   Four corner directions are merged in on top.
    ##   Multiple of four, so four edge midpoints are sampled exactly rather than straddled.
    ##     Those are first places expanding circle meets screen.
  CORNERS_OUTLINE_FRAME* = 4
    ## Sample this many corner directions on top of even steps.
    ##   Corner missed by fraction of step is corner visibly cut off finished frame.
    ##   Points on straight edge lie *on* it by construction.
  SEGMENTS_OUTLINE_PULSE* = 16
    ## Cut travelling pulse's spine into this many points.
    ##   Enough for run to bend with curved path.
    ##     Coarse spine reads as steps rather than thinning once run tapers.
  SEGMENTS_OUTLINE_CAP* = 3
    ## Round pulse's head with this many points between its two sides.
    ##   Head is one end that is edge, and flat cut at `WIDTH_OUTLINE_COMET` reads as run
    ##   chopped. Tail needs none: it ends at path's own width.
  POINTS_OUTLINE_PULSE* = 2 * SEGMENTS_OUTLINE_PULSE + SEGMENTS_OUTLINE_CAP
    ## Bound points in one run's finished path: both sides of spine, plus head's cap.
  SEGMENTS_OUTLINE_ARC* = 180
    ## Step whole turn of ring that fills in this many.
    ##   Chord then stands 0.01 pixel inside ring that finger holds, 65 pixels wide.
  SLACK_OUTLINE_ARC = 1e-9  ## Let sweep fall this share of step past one before it takes another.
  SEGMENTS_OUTLINE_PATH* = SEGMENTS_OUTLINE_LOOP
    ## Bound segments of any path pulse may be laid along.
    ##   Plane's loop is longest. Sized here because `samplePulse` measures whatever it is
    ##   handed; assertion below keeps that true.
  RUNS_OUTLINE_PULSE* = 2
    ## Bound how many separate runs one outline's pulse comes in.
    ##   Two, because shapes drawn in pieces are drawn in two.
    ##     Line's pair of rails, horizon line's pair of bands.
    ##   Both pieces pulse, or still one reads as broken.
    ##   Rail's halves are walked as one path.
    ##     Pulsing each half separately put four comets at four unrelated places.
  LENGTH_OUTLINE_COMET* = 64.0
    ## Set length of line lit into head, in pixels, measured back from head.
    ##   Pixels rather than share of what it runs along.
    ##     Share made mark's size property of thing it annotates.
    ##       Mark was short along rail against long round plane's circle seen close.
    ##       Both came from one constant.
    ##   Line shorter than this lights all of itself; see `FRACTION_OUTLINE_PULSE`.
  FRACTION_OUTLINE_PULSE* = 0.35
    ## Bound how much of path pulse may cover.
    ##   Cap, not size: on outline smaller than run, fixed length lights most of path.
    ##     Nothing plain is left to read against.
    ##     Run lapping own tail states no direction.
  FALLOFF_OUTLINE_COMET* = 1.2
    ## Shrink comet down its tail on this power of distance from head.
    ##   Above 1, so run loses width slowly near head and quickly at tail, making head
    ##   read as front. Sharper powers put nearly all width in first fifth.
  SPEED_OUTLINE_PULSE* = 60.0
    ## Carry pulse along its path at this many pixels per second.
    ##   Speed, not lap time.
    ##     One lap per fixed time makes how fast mark *moves* property of path.
    ##     Drift on one shape and scurry on another.
    ##   Sixty is speed lap was chosen at over 300 px specimens.
    ##     Slow enough to read as circulation rather than spinner; *direction* is whole
    ##     message.
  ANGLE_OUTLINE_BANDS_OPEN* = 0.5 * PI
    ## Start horizon line's bands this far off it, in radians, at zero progress.
    ##   Quarter turn is pole of sphere line's great circle runs around, reliably outside
    ##   any field of view.
    ##   Bands are single points there and open into rings as they close.
    ##     That reads as arriving from outside: horizon line has no support to grow from.

static:
  doAssert GAP_OUTLINE > 0, &"Outline clearance must be positive; got `{GAP_OUTLINE}`."
  doAssert WIDTH_OUTLINE < WIDTH_LINE_OBJECT,
    &"An outline must draw thinner than the line it marks; got `{WIDTH_OUTLINE}` >= " &
    &"`{WIDTH_LINE_OBJECT}`."
  doAssert ALPHA_OUTLINE_HOVER < ALPHA_OUTLINE_SELECTED,
    &"Hover must read fainter than a selection; got `{ALPHA_OUTLINE_HOVER}` >= " &
    &"`{ALPHA_OUTLINE_SELECTED}`."
  doAssert SEGMENTS_OUTLINE_LOOP >= 12,
    &"A plane's outline needs 12 segments to read as a circle; got " &
    &"`{SEGMENTS_OUTLINE_LOOP}`."
  doAssert SEGMENTS_OUTLINE_FRAME mod 4 == 0,
    &"A frame's steps must land on the four edge midpoints; got " &
    &"`{SEGMENTS_OUTLINE_FRAME}`."
  doAssert POINTS_OUTLINE_BAND <= SEGMENTS_OUTLINE_PATH,
    &"A pulse must fit every path it rides; bands are `{POINTS_OUTLINE_BAND}` against " &
    &"`{SEGMENTS_OUTLINE_PATH}`."
  doAssert FRACTION_OUTLINE_PULSE < 0.5,
    &"A pulse covering half its path states no direction; got " &
    &"`{FRACTION_OUTLINE_PULSE}`."



#[ Type Definitions ]#

type  #  Define kind of outline, outline ready to draw, and where its pulse travels from.
  OutlineKind* {.pure.} = enum  ## Define which shape outline is drawn as.
    Ring,  ## Mark circle in screen space, for point.
    Rails,  ## Mark pair of world-space lines flanking line, converging as it does.
    Loop,  ## Mark polyline lying on plane in world space, projected, for plane.
    Bands,  ## Mark pair of circles on sky flanking horizon line's great circle.
    Frame,  ## Mark boundary around whole viewport, for whole sky horizon plane is.
      ##   Circle while it expands, viewport's rectangle once it arrives.

  Outline* = object  ## Define one object's outline, ready to draw on foreground layer.
    anchors_pulse*: array[RUNS_OUTLINE_PULSE, ScreenPosition]  ## Record where each run below
      ##   measured its travel from, in screen space.
      ##   Reported as `lap` is: fact about outline only shaping knew.
      ##     It decides whether comet holds still under moving camera.
      ##     Unasserted from outside is how sliding comet shipped twice.
    lap*: float  ## Measure distance pulse travels before it is back where it began, in pixels.
      ##   0 where nothing pulses.
      ##   Not length of path: rail's drawn length is viewport-clip artefact.
      ##     Line's two rails are clipped hundreds to one apart.
      ##     This is stretch both lap against, shorter one, which lets `selection.PulseClock`
      ##       reduce travel it cannot measure itself.
    lap_behind*: float  ## Measure part of `lap` behind anchor, in pixels.
      ##   Travel runs from minus this, so clock reduces it about anchor; see `travelAdvanced`.
    count_run_pulse*: int  ## Count runs used of `pulses` below; 0 where nothing pulses.
    counts_pulse*: array[RUNS_OUTLINE_PULSE, int]  ## Count path points used of each run.
    has_label*: bool  ## Tell whether `label_at` holds place for object's name.
      ##   False where path has no top to sit above: rails with both supports cut away.
    label_at*: ScreenPosition  ## Mark where name label is centred, in screen space.
      ##   `GAP_OUTLINE` plus half `HEIGHT_OUTLINE_LABEL` above path's top at object's own place.
      ##     Ring's top, and loop's true top on disc's column.
      ##     Bands' leftmost point, which is where band leaves view through its left edge.
      ##   Frame is whole view, so its label stands `MARGIN_LABEL_FOOT` up inside its bottom-left
      ##     corner instead.
      ##   Both horizon labels stand `MARGIN_LABEL_HORIZON` in from edge.
      ##   Rails, bands and frame: anchor *on* path instead, with label pushed off it.
      ##     See `is_label_beside`.
      ##   Decided here with rest of outline so both front-ends agree by construction.
      ##     Each centres its own text on it.
    is_label_beside*: bool  ## Tell whether `label_at` is anchor on path, label pushed off it.
      ##   Rails: `label_at` lies on line at its support, clamped into view.
      ##     Front-end sets centre `clearanceBeside` along `label_away_x`/`label_away_y`,
      ##       measured with its own text box.
      ##   Bands and frame: `label_at` lies `MARGIN_LABEL_HORIZON` in from view's left edge.
      ##     It is pushed rightward same way, so text starts clear of edge whatever its width.
      ##   False elsewhere: `label_at` is centre itself.
    label_away_x*, label_away_y*: float  ## Give unit direction label is pushed along, on screen.
      ##   Line's own left, from its direction as projected: side fixed by geometry, not by screen.
      ##     That is what makes it continuous through every turn.
      ##     See `placeLabelBesideLine`.
      ##   Bands and frame: screen's right, off view's left edge.
    pulses*: array[
      RUNS_OUTLINE_PULSE, array[POINTS_OUTLINE_PULSE, ScreenPosition]
    ]  ## Hold short runs travelling along outline's path, in screen space.
      ##   Render paths *fill* them over path.
      ##   Which way they travel is object's orientation: what plane's normal shaft used to say.
      ##     It is said only about object asked about.
      ##   Each run is one closed path, not spine: run tapers, and stroke carries one width.
      ##     Shaped here because ribbon worked out twice drifts.
      ##     Neither Dear ImGui nor SVG offers varying-width stroke.
      ##   Points rather than index span into path.
      ##     `Rails` is segments, while `Loop`, `Bands` and `Frame` are polylines.
      ##   Common to every kind: what pulses varies, that outline may pulse does not.
    case kind * : OutlineKind
    of OutlineKind.Ring:
      centre*: ScreenPosition  ## Mark where point itself projects.
      radius*: float  ## Measure ring radius, in pixels.
      fraction*: float  ## Set how much of circle to stroke, clockwise from twelve, in 0 .. 1.
        ##   Whole ring at 1; less only while hold is filling it.
        ##   Clockwise from top because that is how every other progress dial is drawn.
    of OutlineKind.Rails:
      count_segment*: int  ## Count segments used of `segments` below.
      segments*: array[SEGMENTS_OUTLINE_RAILS, array[2, ScreenPosition]]
        ## Hold endpoints of each drawn piece.
        ##   One rail each side, each in up to two halves line itself is drawn as.
        ##   Fewer where half was clipped away.
    of OutlineKind.Loop:
      count_point*: int  ## Count points used of `points` below.
      is_closed*: bool  ## Tell whether last point joins back to first.
        ##   False where part of circle fell behind eye and was cut away.
        ##     Closed loop drawn through cut would run straight across view.
      points*: array[SEGMENTS_OUTLINE_LOOP, ScreenPosition]
        ## Hold circle's points, in order around plane, already projected.
    of OutlineKind.Bands:
      counts_band*: array[2, int]  ## Count points used of each band below.
      are_closed_band*: array[2, bool]  ## Tell whether each band joins back to own first point.
        ##   False where eye or edge of view cut it into arc: `Loop`'s rule, one cut further.
      points_band*: array[2, array[POINTS_OUTLINE_BAND, ScreenPosition]]
        ## Hold each band's points, in order around sky, projected.
        ##   Only stretch inside viewport.
    of OutlineKind.Frame:
      count_frame*: int  ## Count points used of `points_frame` below.
      points_frame*: array[
        SEGMENTS_OUTLINE_FRAME+CORNERS_OUTLINE_FRAME, ScreenPosition
      ]  ## Hold boundary's points, in order around centre of view.
        ##   Screen space throughout: sky has no place in scene to surround, so outline surrounds
        ##     view.
        ##   Always closed.

  PulseTrack* = object  ## Define where pulse's travel is measured from along path.
    ##   Also how far it may run either way before it laps.
    ##   `origin` names view-independent feature of object, not whichever point was emitted first.
    ##     Such feature is line's support, or circle's angle zero.
    ##     Path's first point is cut: rail's is where it crosses window edge.
    ##       Cut ring's is wherever eye plane sliced it.
    ##     Measuring from cut lets camera decide where comet is, fault this type removes.
    origin*: int  ## Give index of point travel is measured from.
    behind*: float  ## Measure path available before that point, in pixels.
    ahead*: float  ## Measure path available after it, in pixels.



#[ Outline Storage ]#

func initOutlineInto(outline: var Outline, kind: OutlineKind) =
  ## Clear `outline` into fresh one of `kind`, as `Outline(kind: kind)` would read.
  ##   Builds whole only where kind changes.
  ##     On JS that literal allocates 314 points of every kind, and copies 302 (read in emitted JS).
  ##   Same kind zeroes every count, flag and lone point in place.
  ##     Arrays keep points past their counts, which no reader walks past (Art. IV.6).
  ##     Held by suite: outline shaped into used storage reads as one shaped fresh.
  if outline.kind != kind:
    outline = Outline(kind: kind)
    return
  for run in 0..<RUNS_OUTLINE_PULSE:
    outline.anchors_pulse[run].setTo(0.0, 0.0, 0.0)
    outline.counts_pulse[run] = 0
  outline.lap = 0.0
  outline.lap_behind = 0.0
  outline.count_run_pulse = 0
  outline.has_label = false
  outline.label_at.setTo(0.0, 0.0, 0.0)
  outline.is_label_beside = false
  outline.label_away_x = 0.0
  outline.label_away_y = 0.0
  case outline.kind
  of OutlineKind.Ring:
    outline.centre.setTo(0.0, 0.0, 0.0)
    outline.radius = 0.0
    outline.fraction = 0.0
  of OutlineKind.Rails: outline.count_segment = 0
  of OutlineKind.Loop:
    outline.count_point = 0
    outline.is_closed = false
  of OutlineKind.Bands:
    for side in 0..1:
      outline.counts_band[side] = 0
      outline.are_closed_band[side] = false
  of OutlineKind.Frame: outline.count_frame = 0



#[ Orientation Pulse ]#

func lengthPath*(points: openArray[ScreenPosition], count: int, is_closed: bool): float =
  ## Measure path right round, in screen pixels.
  ##   Primitive `trackAlong` is built from, and what caller needs for how far pulse may
  ##   run before it laps.
  ##   `samplePulse` walks same points again for its own table.
  ##     That is price of lap being caller's to say, or line's two rails would keep own clocks.
  if count < 2: return
  let last = if is_closed: count else: count - 1
  for i in 0..<last:
    let after = points[(i+1) mod count]
    result += hypot(after.x - points[i].x, after.y - points[i].y)


func lap*(track: PulseTrack): float = track.behind + track.ahead
  ## Report distance after which pulse on this track is back where it started.


func trackAlong*(
  points: openArray[ScreenPosition], count: int, is_closed: bool, origin = 0
): PulseTrack =
  ## Measure path either side of point travel is anchored at, in screen pixels.
  ##   Closed path laps on itself, so all of it lies `ahead`.
  ##     Origin decides only where lap zero begins.
  ##   Open one is cut arc with genuine before and after.
  if count < 2 or origin < 0 or origin >= count: return
  result.origin = origin
  if is_closed:
    result.ahead = lengthPath(points, count, true)
    return
  for i in 0 ..< count - 1:
    let step = hypot(points[i+1].x - points[i].x, points[i+1].y - points[i].y)
    if i < origin: result.behind += step else: result.ahead += step


func originAfterCut*(count_ring, start, count_emitted: int; count_before = 0): int =
  ## Say where ring's angle-zero point sits in arc that survived cut.
  ##   Cut ring is emitted from `start`, first point whose predecessor was cut.
  ##     So emitted index zero is wherever eye sliced it: camera's answer.
  ##   Angle zero is generated from object's own frame and is anchor pulse measures from.
  ##     So this walks it back.
  ##   Falls back to arc's start where angle zero was cut, behind eye or outside view.
  ##     No view-independent point is then left on screen.
  ##     Comet is anchored to cut for as long as that lasts, so it travels with view, not object.
  ##     Where angle zero returns to view, anchor goes back to it, and head jumps by arc between.
  ##   `count_before` counts points placed ahead of surviving samples.
  ##     Such point is band's crossing point at edge it enters through.
  ##     They shift every sample along without being samples.
  ##   `count_emitted` stays count of samples.
  if count_ring <= 0 or count_emitted <= 0: return
  result = (count_ring - start) mod count_ring
  if result >= count_emitted: return 0
  result += count_before


func shared*(track: PulseTrack; behind, ahead: float): PulseTrack =
  ## Put track on extents shared with another piece of same outline.
  ##   Line's two rails are clipped to window on own, lengths differing hundreds to one.
  ##     Lapping each against own puts two heads at different places, so both take one reach.
  ##   Shorter of two, so neither rail is asked for path it lacks.
  ##     Longer, on theory that rail near edge shrinks shared lap.
  ##       Measured as changing nothing over four orbit rates.
  PulseTrack(
    origin: track.origin,
    behind: min(track.behind, behind),
    ahead: min(track.ahead, ahead),
  )


func travelAdvanced*(travelled, lap, lap_behind, seconds: float): float =
  ## Carry pulse's travel forward by `seconds`, reduced into `[-lap_behind, lap - lap_behind)`.
  ##   Advance, not position, and step in pixels rather than laps.
  ##     Position read off clock is `frac(now·speed ÷ around)`.
  ##       It is thrown most of lap by one-percent change in path length while orbiting.
  ##     Carried *fraction* still had to be multiplied by view-dependent length, sliding
  ##     head again.
  ##     `seconds*SPEED_OUTLINE_PULSE` mentions no camera quantity, so screen pace is exact.
  ##   Reducing every step keeps this from being first fault again.
  ##     Unbounded travel modulo lap amplifies change in lap by laps gone by; travel
  ##     below one lap by one.
  ##   Signed about anchor, negative behind it, so head past wrap is still measured from anchor.
  ##     Travel in `[0, lap)` put that head at `travel - lap`, and lap is clipped anew each frame.
  ##       So head moved at pace less change of lap (`test_outline.nim`).
  ##   Unchanged for path of no length. `selection.PulseClock` owns travel this
  ##   returns.
  if lap <= 0.0: return travelled
  let carried = travelled + seconds * SPEED_OUTLINE_PULSE + lap_behind
  carried - floor(carried / lap) * lap - lap_behind


func ribbonAlong(
  spine: openArray[ScreenPosition];
  count: int;
  width_head, width_tail: float;
  path: var openArray[ScreenPosition];
): int =
  ## Wrap `count` points of run's spine in one closed path; report points filled.
  ##   Tapers from `width_head` at `spine[0]` to `width_tail` at last point.
  ##   Ribbon rather than stroke because width changes along run.
  ##     No stroke either render path offers does that.
  ##   Taper is spread over whatever length run came out at.
  ##     So run cut short is shorter comet rather than front half of one.
  ##   Each point's normal comes from own neighbours on spine.
  ##     Not second sample guessed step away, which at either end falls off run.
  if count < 2 or path.len < 2 * count + SEGMENTS_OUTLINE_CAP: return
  var
    normal_x = 0.0
    normal_y = 0.0
  for i in 0..<count:
    # Read neighbours by index, never bound whole: each such `let` is copy on JS (read in JS).
    let
      (before, after) = (max(0, i - 1), min(count - 1, i + 1))
      offset_x = spine[after].x - spine[before].x
      offset_y = spine[after].y - spine[before].y
      span = hypot(offset_x, offset_y)
    if span > 0.0:
      normal_x = -offset_y / span
      normal_y = offset_x / span
    let
      falling = pow(1.0 - float(i) / float(count - 1), FALLOFF_OUTLINE_COMET)
      half = 0.5 * (width_tail + (width_head - width_tail) * falling)
    # Fill both sides at once, far one from back.
    #   Path then closes as one loop rather than crossing itself at tail.
    path[i].setTo(spine[i].x + normal_x * half, spine[i].y + normal_y * half, spine[i].depth)
    path[2*count-1-i].setTo(
      spine[i].x - normal_x * half, spine[i].y - normal_y * half, spine[i].depth
    )
  result = 2 * count

  # Round head, sweeping from far side through straight ahead to near one.
  let
    offset_x = spine[0].x - spine[1].x
    offset_y = spine[0].y - spine[1].y
    ahead = hypot(offset_x, offset_y)
  var
    forward_x = 0.0
    forward_y = 0.0
  if ahead > 0.0:
    forward_x = offset_x / ahead
    forward_y = offset_y / ahead
  let half_head = 0.5 * width_head
  # Recover head normal from path's first point rather than variable kept across walk.
  let
    head_x = (path[0].x - spine[0].x) / half_head
    head_y = (path[0].y - spine[0].y) / half_head
  for j in 1..SEGMENTS_OUTLINE_CAP:
    let
      turn = PI * float(j) / float(SEGMENTS_OUTLINE_CAP + 1)
      swing_x = -head_x * cos(turn) + forward_x * sin(turn)
      swing_y = -head_y * cos(turn) + forward_y * sin(turn)
    path[result].setTo(
      spine[0].x + swing_x * half_head, spine[0].y + swing_y * half_head, spine[0].depth
    )
    inc result


func samplePulse(
  points: openArray[ScreenPosition],
  count: int,
  is_closed: bool,
  track: PulseTrack,
  travelled: float,
  run: var array[SEGMENTS_OUTLINE_PULSE, ScreenPosition],
): int =
  ## Lay pulse along `count` points of path; report how many of `run` were used.
  ##   `travelled` pixels from `track`'s anchor.
  ##   Walks stored order, whole mechanism.
  ##     Plane's loop is generated around own frame.
  ##     So *projection decides* whether order comes out clockwise on screen.
  ##     Pulse reverses of own accord as camera crosses plane.
  ##     Nothing here computes sense.
  ##   Run trails *behind* leading point, so path it just covered is lit.
  ##     Head with tail reads as travel, even band as gap.
  ##   Measured from `track.origin`, not path's first point; see `PulseTrack`.
  ##   Head wraps and tail clamps.
  ##     Wrapping tail too puts spine points at both ends of open arc.
  ##       `ribbonAlong` joins consecutive points, drawing chord across view.
  ##     Clamping shortens run to nothing as head crosses wrap and grows it back.
  ##       That reads as comet leaving one edge and re-entering at other.
  ##   Reports 0 where too little survives to draw.
  ##   Walked by pixels along path, not by index.
  ##     Stepping by index makes run's length share of path.
  ##     That share stretches wherever perspective bunches points.
  if count < 2 or count > SEGMENTS_OUTLINE_PATH: return

  # Tabulate where each segment starts, measured along path, whole length last.
  var starts: array[SEGMENTS_OUTLINE_PATH+1, float]
  let last = if is_closed: count else: count - 1
  for i in 0..<last:
    let after = points[(i+1) mod count]
    starts[i+1] = starts[i] + hypot(after.x - points[i].x, after.y - points[i].y)
  let total = starts[last]
  if total <= 0.0: return

  # Size run against track's stretch, not whole path.
  #   Ring eye has cut carries near-plane segment of enormous projected length.
  let window = track.lap
  if window <= 0.0 or track.origin < 0 or track.origin >= count: return
  let
    reach = min(LENGTH_OUTLINE_COMET, FRACTION_OUTLINE_PULSE * window)
    begin = starts[track.origin] - track.behind
    carried = travelled + track.behind
    head = begin + (carried - floor(carried / window) * window)
  for i in 0..<SEGMENTS_OUTLINE_PULSE:
    var along = head - reach * (float(i) / float(SEGMENTS_OUTLINE_PULSE - 1))
    if is_closed: along = along - floor(along / total) * total
    # Stop at first sample off run: `along` only decreases.
    elif along < begin or along > total: break
    var segment = last - 1
    for j in 0..<last:
      if along < starts[j+1]:
        segment = j
        break
    let width = starts[segment+1] - starts[segment]
    points[segment].towardsInto(
      points[(segment+1) mod count],
      (if width > 0.0: (along - starts[segment]) / width else: 0.0),
      run[result],
    )
    inc result
  if result < 2: result = 0  # Too little left of it to read as anything.


func addPulse(
  outline: var Outline,
  points: openArray[ScreenPosition],
  count: int,
  is_closed: bool,
  track: PulseTrack,
  travelled: float,
) =
  ## Add one run of pulse to `outline`, taken along `count` points of one path.
  ##   Silently adds nothing where run came out too short, or where outline has room for no more.
  ##     No more to say here, not failures.
  if outline.count_run_pulse >= RUNS_OUTLINE_PULSE: return
  var spine: array[SEGMENTS_OUTLINE_PULSE, ScreenPosition]
  let sampled = samplePulse(points, count, is_closed, track, travelled, spine)
  if sampled == 0: return
  let used = ribbonAlong(
    spine,
    sampled,
    float(WIDTH_OUTLINE_COMET),
    float(WIDTH_OUTLINE),
    outline.pulses[outline.count_run_pulse],
  )
  if used == 0: return
  outline.anchors_pulse[outline.count_run_pulse].setTo(points[track.origin])
  outline.counts_pulse[outline.count_run_pulse] = used
  inc outline.count_run_pulse



#[ Drag Comet ]#

func cometFor*(tail, head: ScreenPosition): Option[array[POINTS_OUTLINE_PULSE, ScreenPosition]] =
  ## Form head of drag band running `tail` -> `head` as closed path, in pixels.
  ##   Render path fills it over band.
  ##   Drag is not symmetric: `a ∨ b` and `b ∨ a` differ, and bare line draws
  ##   identically for either. Head says which way round pair is taken, at end where
  ##   answer lands.
  ##   Band swelling into own last stretch.
  ##     It is same shape orientation pulse wears through same `ribbonAlong`.
  ##     So reader meets one vocabulary for direction.
  ##   None where two coincide: cursor resting on own source, ordinary moment.
  let
    offset_x = head.x - tail.x
    offset_y = head.y - tail.y
    length = hypot(offset_x, offset_y)
  if length <= 0.0: return
  # Light all of band shorter than comet, rather than reaching past its source.
  let reach = min(LENGTH_OUTLINE_COMET, length)
  var spine: array[SEGMENTS_OUTLINE_PULSE, ScreenPosition]
  for i in 0..<SEGMENTS_OUTLINE_PULSE:
    let back = reach * float(i) / float(SEGMENTS_OUTLINE_PULSE - 1)
    spine[i] = ScreenPosition(
      x: head.x - offset_x / length * back,
      y: head.y - offset_y / length * back,
      depth: head.depth,
    )
  var path: array[POINTS_OUTLINE_PULSE, ScreenPosition]
  let used = ribbonAlong(
    spine, SEGMENTS_OUTLINE_PULSE, float(WIDTH_OUTLINE_COMET), float(WIDTH_OUTLINE), path
  )
  if used == 0: return
  some(path)



#[ Touch Clearance ]#

func clearanceTouch*(swell: float, is_touch: bool): float =
  ## Measure how far outward to push outline, in pixels, at this much of swell.
  ##   Plain scaling of `CLEARANCE_OUTLINE_TOUCH`; *shape* of swell is caller's
  ##   (`interaction.swellHold`, four phases).
  ##     Half sine over fill had outline back to true size exactly as selection landed.
  ##   Zero for mouse: cursor hides nothing.
  if not is_touch: return 0.0
  CLEARANCE_OUTLINE_TOUCH * clamp(swell, 0.0, 1.0)



#[ Point And Line ]#

func placeLabelAbove(outline: var Outline; x, top: float) =
  ## Place name label centred `GAP_OUTLINE` and half its height above path's top at `x`.
  outline.has_label = true
  outline.label_at.setTo(x, top - GAP_OUTLINE - 0.5 * HEIGHT_OUTLINE_LABEL, 1.0)


func clearanceBeside*(away_x, away_y, half_width: float): float =
  ## Measure how far label's centre stands off line along `away`, for label pushed beside.
  ##   Rail, gap, then label's own box's half-extent in that direction.
  ##     Wide name beside steep line clears it, where fixed lift put letters across it.
  ##   `half_width` is front-end's measured text, half; height is nominal one shared.
  OFFSET_OUTLINE_RAIL + GAP_OUTLINE + abs(away_x) * half_width +
      abs(away_y) * 0.5 * HEIGHT_OUTLINE_LABEL


func labelInView*(x, y, half_width, width, height: float): (float, float) =
  ## Hold label's centre where its box stands wholly inside view, `MARGIN_LABEL_EDGE` in.
  ##   Box is front-end's measured text, `half_width` each side, by nominal
  ##       `HEIGHT_OUTLINE_LABEL` tall.
  ##   Applied by both front-ends after any push beside line, each with its own measured text.
  ##     Page reaches it through `nimLabelInView`.
  ##   Box wider or taller than view is centred.
  ##   Every placement lands label where geometry puts it.
  ##     Geometry alone can put it past edge: bands' label is centred on view's left edge itself.
  let
    half_height = 0.5 * HEIGHT_OUTLINE_LABEL
    (min_x, max_x) = (MARGIN_LABEL_EDGE + half_width, width - MARGIN_LABEL_EDGE - half_width)
    (min_y, max_y) = (MARGIN_LABEL_EDGE + half_height, height - MARGIN_LABEL_EDGE - half_height)
    held_x = if min_x > max_x: 0.5 * width else: clamp(x, min_x, max_x)
    held_y = if min_y > max_y: 0.5 * height else: clamp(y, min_y, max_y)
  (held_x, held_y)


func clipToView(tail, head: ScreenPosition; width, height: int): Option[(float, float)] =
  ## Clip screen segment to viewport, as fractions along it; none where it misses.
  ##   Liang–Barsky, both ends free, where `fractionLeavingView` clips outward from tail
  ##   already inside.
  var (fraction_enter, fraction_leave) = (0.0, 1.0)
  let (offset_x, offset_y) = (head.x - tail.x, head.y - tail.y)
  for (rate, room) in [
    (-offset_x, tail.x), (offset_x, float(width) - tail.x),
    (-offset_y, tail.y), (offset_y, float(height) - tail.y),
  ]:
    if rate == 0.0:
      if room < 0.0: return
      continue
    let f = room / rate
    if rate < 0.0:
      if f > fraction_leave: return
      if f > fraction_enter: fraction_enter = f
    else:
      if f < fraction_enter: return
      if f < fraction_leave: fraction_leave = f
  some((fraction_enter, fraction_leave))


func cutToView(
  tail, head: ScreenPosition; width, height: int
): Option[(ScreenPosition, ScreenPosition)] =
  ## Cut screen segment to viewport, still running from tail to head; none where it misses.
  ##   Fractions are read from end nearer view's middle.
  ##     Near-plane cut of eye far off line projects 1e17 px out.
  ##     Fraction read from there loses whole pixels (#767).
  ##   Depth at each cut is perspective-correct, since reciprocal of depth runs linear on screen.
  ##     Depth where line enters view is what `outlineRails` states gap at.
  ##   End standing in view is kept to its bit, as `towards` keeps end of fraction one.
  let
    (middle_x, middle_y) = (0.5 * float(width), 0.5 * float(height))
    is_tail_nearer =
      hypot(tail.x - middle_x, tail.y - middle_y) <= hypot(head.x - middle_x, head.y - middle_y)
    (near_end, far_end) = if is_tail_nearer: (tail, head) else: (head, tail)
    cut = clipToView(near_end, far_end, width, height)
  if cut.isNone: return

  # Step fraction of way from near end, depth by reciprocal, and either end itself where reached.
  template at(fraction: float): ScreenPosition =
    ## Read screen point `fraction` of way from near end to far end, depth by reciprocal.
    if fraction <= 0.0: near_end
    elif fraction >= 1.0: far_end
    else:
      ScreenPosition(
        x: near_end.x + fraction * (far_end.x - near_end.x),
        y: near_end.y + fraction * (far_end.y - near_end.y),
        depth: 1.0 / ((1.0 - fraction) / near_end.depth + fraction / far_end.depth),
      )

  let (enter, leave) = (at(cut.get[0]), at(cut.get[1]))
  if is_tail_nearer: some((enter, leave)) else: some((leave, enter))


func placeLabelBesideLine(
  outline: var Outline;
  anchor: Position;
  axis: Direction;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
) =
  ## Place line's label on line at its support, clamped into view, pushed to line's left.
  ##   Left of line's *own* direction, as projected.
  ##     Choice of side on unoriented line cannot be continuous (it flips at vertical).
  ##     Side of oriented one is.
  ##   Label may stand below line after half turn, and never hops.
  ##   Anchor is support's projection while that is in view, `MARGIN_LABEL_VIEW` inside.
  ##     Past that it slides along visible stretch.
  ##     Support behind eye anchors at near-plane crossing, nearest visible point to it.
  ##   Both ends of line in front of eye are found as `railsAt` finds rails'.
  ##     Each is found through `clipToEyeSide`; nothing visible leaves label off.
  ##   Chosen over four others on animated mock-ups.
  ##     Above upper rail hopped at vertical and overlapped steep line.
  ##     Upward side sliding through line overlapped at vertical.
  ##     Visible midpoint followed viewport rather than line.
  ##     Text along line flipped.
  let
    anchor_point = anchor.toMultivector
    axis_point = axis.toMultivector
  var
    ends: array[2, Option[(ScreenPosition, ScreenPosition)]]  #  Hold (tail, head) per half.
  for index_half, reach in [-scale.radiusHorizon, scale.radiusHorizon]:
    let clipped = clipToEyeSide(
      anchor, pointFrom(add(scale.eye_point, wedge(reach, axis_point))), scale.plane_near
    )
    if clipped.isNone: continue
    let
      tail = projectToScreen(view_projection, width, height, clipped.get[0])
      head = projectToScreen(view_projection, width, height, clipped.get[1])
    if tail.isInFront and head.isInFront: ends[index_half] = some((tail, head))
  if ends[0].isNone and ends[1].isNone: return
  # Order stretch along `axis`, and note where support, or nearest point to it, falls.
  var (a, b, at_support) = (ScreenPosition(), ScreenPosition(), ScreenPosition())
  if ends[0].isSome and ends[1].isSome:
    (a, b, at_support) = (ends[0].get[1], ends[1].get[1], ends[1].get[0])
  elif ends[1].isSome: (a, b, at_support) = (ends[1].get[0], ends[1].get[1], ends[1].get[0])
  else: (a, b, at_support) = (ends[0].get[1], ends[0].get[0], ends[0].get[0])
  let
    (offset_x, offset_y) = (b.x - a.x, b.y - a.y)
    length = sqrt(offset_x * offset_x + offset_y * offset_y)
  if length < 1.0e-6: return
  let clipped = clipToView(a, b, width, height)
  if clipped.isNone: return
  let
    (f0, f1) = clipped.get
    inset = min(MARGIN_LABEL_VIEW / length, 0.5 * (f1 - f0))
    f_support = ((at_support.x - a.x) * offset_x + (at_support.y - a.y) * offset_y) /
        (length * length)
    f = clamp(f_support, f0 + inset, f1 - inset)
  outline.has_label = true
  outline.is_label_beside = true
  outline.label_at.setTo(a.x + f * offset_x, a.y + f * offset_y, 1.0)
  (outline.label_away_x, outline.label_away_y) = (offset_y / length, -offset_x / length)


func placeLabelAboveTopmost(outline: var Outline, points: openArray[ScreenPosition], count: int) =
  ## Place name label centred above highest of `count` path points, keeping any higher one.
  ##   Called once per run, so bands' two runs settle on higher of their two tops.
  for i in 0..<count:
    if not outline.has_label or
        points[i].y < outline.label_at.y + GAP_OUTLINE + 0.5 * HEIGHT_OUTLINE_LABEL:
      outline.placeLabelAbove(points[i].x, points[i].y)


func placeLabelAboveLeftmost(outline: var Outline, points: openArray[ScreenPosition], count: int) =
  ## Place name label centred above leftmost of `count` path points, keeping any further left.
  ##   Called once per run, so bands' two runs settle on further left of their two ends.
  ##   Run leaving view through its left edge ends exactly on that edge (`placeCrossing`).
  ##     So label rides crossing as camera turns, and `labelInView` then holds its box in.
  ##   Tie within `PIXELS_TIE_LEFTMOST` goes to higher point.
  ##     Both bands leave through one edge, one above other, and label stands above upper.
  ##   Not highest point: on level horizon, side crossings tie within pixel and swap each frame.
  for i in 0..<count:
    let top = outline.label_at.y + GAP_OUTLINE + 0.5 * HEIGHT_OUTLINE_LABEL
    if not outline.has_label or points[i].x < outline.label_at.x - PIXELS_TIE_LEFTMOST or
        (abs(points[i].x - outline.label_at.x) <= PIXELS_TIE_LEFTMOST and points[i].y < top):
      outline.placeLabelAbove(points[i].x, points[i].y)


func topmostOnCircleInto*(
  centre: Position;
  arm_first, arm_second: Direction;
  view_projection: Matrix4;
  width, height: int;
  top: var ScreenPosition;
): bool =
  ## Solve highest screen point of world circle `centre + cos·arm_first + sin·arm_second`.
  ##   Writes it into `top`, and reports whether there is one.
  ##   Closed form, so label above plane's circle glides as camera orbits.
  ##     Highest of sampled vertices hopped segment by segment, label with it.
  ##   Clip y and clip w are affine in (cos, sin): `N = a·cos + b·sin + c`,
  ##       `D = d·cos + e·sin + f`.
  ##   Screen y is monotone in `N/D`.
  ##     It is stationary where `(b·d - a·e) + (c·d - a·f)·sin + (b·f - c·e)·cos = 0`.
  ##     That is `R·cos + Q·sin = -P`.
  ##     So angle is `atan2(Q, R) ± arccos(-P/√(Q²+R²))`: top and bottom.
  ##     Whichever is in front and higher is taken.
  ##   Continuous in camera, so caller's label glides; its height alone is read where
  ##   flip matters, see `outlineLoop`.
  ##   False where circle is degenerate on screen (`√(Q²+R²)` vanishing) or neither candidate is
  ##       in front of eye.
  ##     Caller falls back to sampled top.
  ##   Writes field by field, holding no `Option`: plane's outline asks each frame it is drawn.

  template rowDot(row: int, d: Direction): float =
    ## Apply row `row` of `view_projection` to direction `d`, with no translation.
    float(view_projection.at(row, 0)) * d.x + float(view_projection.at(row, 1)) * d.y +
        float(view_projection.at(row, 2)) * d.z

  template rowAt(row: int, p: Position): float =
    ## Apply row `row` of `view_projection` to position `p`, translation included.
    float(view_projection.at(row, 0)) * p.x + float(view_projection.at(row, 1)) * p.y +
        float(view_projection.at(row, 2)) * p.z + float(view_projection.at(row, 3))

  let
    (a, b, c) = (rowDot(1, arm_first), rowDot(1, arm_second), rowAt(1, centre))
    (d, e, f) = (rowDot(3, arm_first), rowDot(3, arm_second), rowAt(3, centre))
    (p, q, r) = (b * d - a * e, c * d - a * f, b * f - c * e)
    reach = sqrt(q * q + r * r)
  if reach < 1.0e-12: return
  let
    phase = arctan2(q, r)
    spread = arccos(clamp(-p / reach, -1.0, 1.0))
  var
    place: Position
    at: ScreenPosition
  for angle in [phase + spread, phase - spread]:
    onCircleAtInto(centre, arm_first, arm_second, cos(angle), sin(angle), place)
    projectToScreenInto(view_projection, width, height, place, at)
    if not at.isInFront: continue
    if not result or at.y < top.y:
      top.setTo(at)
      result = true


func outlineRing(
  placed: Placement;
  radius: float;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  progress, clearance: float;
  outline: var Outline;
): bool =
  ## Build point's ring, about wherever that point is drawn and just outside its disc.
  ##   Fills caller's `outline` and reports whether one was shaped; see `outlineFor`.
  ##   Screen-space rather than world circle facing camera: point has no orientation to echo.
  ##     Every facing looks same from one angle it is seen from.
  ##   `radius` is object's drawn radius, in world units.
  ##   Ring sits `GAP_OUTLINE` outside pixels that spans at point's depth.
  ##     So it hugs wide disc and dot alike.
  ##   `progress` sweeps ring rather than growing it.
  ##     Ring growing outward reads as point swelling, inward collides with it.
  ##   Drawn point is placement's place, or its star about eye; see `tessellate.anchorFor`.
  ##   Written into `outline` in place, centre projected straight into it.
  ##     Built whole each frame, outline would cost 302 copies on JS; see `initOutlineInto`.
  let anchor = anchorFor(placed, scale)
  if anchor.isNone: return
  outline.initOutlineInto(OutlineKind.Ring)
  projectToScreenInto(view_projection, width, height, anchor.get, outline.centre)
  if not outline.centre.isInFront: return
  outline.radius = radiusPixelsAt(radius, anchor.get, scale.scale) + GAP_OUTLINE + clearance
  outline.fraction = progress
  outline.placeLabelAbove(outline.centre.x, outline.centre.y - outline.radius)
  true


func countArc*(outline: Outline): int =
  ## Count points of ring that is part swept; none of whole one, which is circle.
  ##   Sweep that ends on step takes no step more for rounding: two points would stand as one.
  if outline.fraction <= 0.0 or outline.fraction >= 1.0: 0
  else: 1 + max(1, int(ceil(outline.fraction * float(SEGMENTS_OUTLINE_ARC) - SLACK_OUTLINE_ARC)))


func pointArc*(outline: Outline, index: int): ScreenPosition =
  ## Place one of those points, clockwise from twelve o'clock, last where sweep ends.
  ##   Points rather than arc of each front-end: browser rounds arc by rule of its own.
  let turn = TAU * min(float(index) / float(SEGMENTS_OUTLINE_ARC), outline.fraction)
  ScreenPosition(
    x: outline.centre.x + outline.radius * sin(turn),
    y: outline.centre.y - outline.radius * cos(turn),
  )


func offsetOutlineRail(depth: float, scale: DrawExtent, clearance = 0.0): float =
  ## Measure how far to each side of line its rails stand, in world units.
  ##   *World* offset, so rails are lines genuinely parallel to one they flank.
  ##     They share its vanishing points, each one straight line.
  ##     Screen offset bought flat gap at price of bend where rail's halves met; see
  ##     `outlineRails`.
  ##   Reads as `OFFSET_OUTLINE_RAIL` pixels at `depth`, where reader first sees line.
  ##     It reads less further off.
  ##   Caller does not take figure as final, see `apartWidest`.
  ##   `clearance` widens pair by that many further pixels, for touch hold.
  (OFFSET_OUTLINE_RAIL + clearance) * worldPerPixelAtDepth(depth, scale)


func directionAcross(geometry: Multivector, eye: Position): Option[Direction] =
  ## Resolve which way to step off line so rails land either side on screen.
  ##   Join of line with eye is one plane containing both.
  ##     Its normal is perpendicular to line and to every sight ray reaching it.
  ##     That direction shows as sideways.
  ##   Perpendicular to sight ray reaching line rather than camera's axis.
  ##     So rails straddle plane line's projection is, symmetric from any angle.
  ##     Cost is step tilting hair out of plane perspective divides by, under pixel.
  ##   None where eye lies on line itself, edge-on with no side to flank.
  ##     Join is then rounding of zero against line and eye (`isRounding`), whatever line's own
  ##         scale.
  let
    eye_point = eye.toMultivector
    plane = geometry ∧ eye_point
  if plane.isRounding(geometry.coefficientLargest * eye_point.coefficientLargest): return
  directionNormal(plane)


func awayFromScreen*(point, first, second: ScreenPosition): float =
  ## Measure perpendicular distance from screen point to infinite line through two others.
  ##   Gap at that point, when two others are line's projection.
  ##     Straight world line projects to straight screen line.
  ##   Never distance between two rails' drawn endpoints.
  ##     `fractionLeavingView` cuts each at own fraction, so those measure nothing.
  let
    (offset_x, offset_y) = (second.x - first.x, second.y - first.y)
    length = hypot(offset_x, offset_y)
  if length <= 0.0: return hypot(point.x - first.x, point.y - first.y)
  abs((point.x - first.x) * offset_y - (point.y - first.y) * offset_x) / length


func fractionLeavingView*(tail, head: ScreenPosition; width, height: int): float =
  ## Say how far along `tail` -> `head` segment is still inside viewport, in 0 .. 1.
  ##   Takes 1 where it ends inside.
  ##   What growing outline measures itself against.
  ##     Rail runs to vanishing point, not useful screen distance.
  ##       One half's projected length can be hundreds of times other's.
  ##       So growing each by fraction of own length finished one far sooner.
  ##       It put both off screen in first percent.
  ##     Bounding reach at edge makes halves comparable and whole growth visible.
  ##   Zero where segment heads away from viewport it already left.
  result = 1.0
  let (offset_x, offset_y) = (head.x - tail.x, head.y - tail.y)

  # Bound parameter at each edge only where segment crosses it *outward*.
  template limit(rate, room: float) =
    ## Reduce `result` to `room / rate` where `rate` carries segment out through edge.
    if rate > 0.0: result = min(result, room / rate)

  limit(-offset_x, tail.x)
  limit(offset_x, float(width) - tail.x)
  limit(-offset_y, tail.y)
  limit(offset_y, float(height) - tail.y)
  result = max(result, 0.0)


func isWithinView*(point: ScreenPosition; width, height: int): bool =
  ## Say whether projected point stands inside viewport it was projected for.
  ##   In front of eye as well as within bounds.
  ##     Point behind eye projects through negative divide.
  ##     Where it lands says nothing about where it would be seen.
  ##   Bounds closed, matching `fractionLeavingView`.
  point.isInFront and
      point.x >= 0.0 and point.x <= float(width) and
      point.y >= 0.0 and point.y <= float(height)


func placeAtScreen(
  anchor: Position;
  axis: Direction;
  at: ScreenPosition;
  view_projection: Matrix4;
  width, height: int;
): Option[Position] =
  ## Find point of line through `anchor` along `axis` that projects onto `at`, on its image.
  ##   Line's clip coordinates run linear in its parameter, so one division answers.
  ##     It divides by x where that moves faster along line, else by y.
  ##   Depth along segment toward rails' shared head is no line's depth.
  ##     That head is not on line.
  ##   None where line stands square on, and projects to one point.
  template clip(row: int, place: Position): float =
    ## Apply row `row` of `view_projection` to `place`, translation included.
    float(view_projection.at(row, 0)) * place.x + float(view_projection.at(row, 1)) * place.y +
      float(view_projection.at(row, 2)) * place.z + float(view_projection.at(row, 3))
  template clipToward(row: int, way: Direction): float =
    ## Apply row `row` of `view_projection` to direction `way`, with no translation.
    float(view_projection.at(row, 0)) * way.x + float(view_projection.at(row, 1)) * way.y +
      float(view_projection.at(row, 2)) * way.z
  let
    (ndc_x, ndc_y) = (2.0 * at.x / float(width) - 1.0, 1.0 - 2.0 * at.y / float(height))
    rate_x = clipToward(0, axis) - ndc_x * clipToward(3, axis)
    rate_y = clipToward(1, axis) - ndc_y * clipToward(3, axis)
  if rate_x == 0.0 and rate_y == 0.0: return
  let along =
    if abs(rate_x) >= abs(rate_y): (ndc_x * clip(3, anchor) - clip(0, anchor)) / rate_x
    else: (ndc_y * clip(3, anchor) - clip(1, anchor)) / rate_y
  some(anchor + along * axis)


func railsAt(
  anchor: Position;
  axis, across: Direction;
  offset: float;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  progress: float;
  outline: var Outline;
  walks: var array[2, array[3, Option[ScreenPosition]]];
) =
  ## Lay both rails out at one world offset.
  ##   Drawn screen segments, and walk each rail is read along for its pulse.
  ##   Own routine because `outlineRails` runs it twice.
  ##     Once to find how wide pair comes out on screen, once at offset that answer asks for.
  ##   Each rail is one straight world line.
  ##     Halves start from same offset support and run to two vanishing points.
  ##     They meet at no angle.
  outline.count_segment = 0
  walks = default(array[2, array[3, Option[ScreenPosition]]])
  # Hoist rail frame: anchor point, across arm and axis arm as multivectors, once per call.
  let
    anchor_point = anchor.toMultivector
    across_point = across.toMultivector
    axis_point = axis.toMultivector
  for index_side, side in [offset, -offset]:
    let rail_base = pointFrom(add(anchor_point, wedge(side, across_point)))
    for index_half, reach in [scale.radiusHorizon, -scale.radiusHorizon]:
      let clipped = clipToEyeSide(
        rail_base,
        pointFrom(add(scale.eye_point, wedge(reach, axis_point))),
        scale.plane_near,
      )
      if clipped.isNone: continue
      let (position_tail, position_head) = clipped.get
      let
        tail = projectToScreen(view_projection, width, height, position_tail)
        head = projectToScreen(view_projection, width, height, position_head)
      if not (tail.isInFront and head.isInFront): continue
      # Cut to view before anything reads it.
      #   Tail cut at near plane, with eye far off line, projects past any bound renderer draws to.
      #   Pair sized there falls on one line.
      let shown = cutToView(tail, head, width, height)
      if shown.isNone: continue
      let
        (tail_shown, head_shown) = shown.get
        drawn = [tail_shown, tail_shown.towards(head_shown, progress)]
      outline.segments[outline.count_segment] = drawn
      inc outline.count_segment
      # Order along line: `-axis` end, support, then `+axis` end.
      walks[index_side][1] = some(drawn[0])  # Same point for either half.
      walks[index_side][if index_half==0: 2 else: 0] = some(drawn[1])


func apartWidest(walks: array[2, array[3, Option[ScreenPosition]]]): float =
  ## Report widest pair reads apart anywhere reader can see it, in pixels.
  ##   One rail against other, gap reader sees, rather than either against line between.
  ##     All three meet at same vanishing point.
  ##       So measures differ by few percent where they converge hardest.
  ##   Each rail's drawn points against infinite line through other's.
  ##     Distance between two straight screen lines is linear along either.
  ##       So its greatest value over drawn stretch is at one of that stretch's ends.
  var
    points: array[2, array[3, ScreenPosition]]
    counts: array[2, int]
  for side in 0..1:
    for at in walks[side]:
      if at.isNone: continue
      points[side][counts[side]] = at.get
      inc counts[side]
  if counts[0] < 2 or counts[1] < 2: return
  for side in 0..1:
    let other = 1 - side
    for i in 0..<counts[side]:
      result = max(
        result,
        awayFromScreen(
          points[side][i],
          points[other][0],
          points[other][counts[other]-1],
        ),
      )


func outlineRails(
  placed: Placement;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  progress, clearance: float;
  travel: Option[float];
  outline: var Outline;
): bool =
  ## Build line's pair of rails: two straight screen lines flanking it.
  ##   Hold `OFFSET_OUTLINE_RAIL` pixels of clear space and close only on vanishing point
  ##   reader can see.
  ##   Offset in screen pixels, not world units.
  ##     World offset hands *rate* of convergence to perspective.
  ##       That stretches it to nothing at one end and flares at other; see `OFFSET_OUTLINE_RAIL`.
  ##     Gap is stated in units it is read in.
  ##   Still meets vanishing point, where there is one.
  ##     Each half runs to `eye ± radius_horizon*axis`, and exactly one lies in front of
  ##     eye unless line is square on.
  ##     Half that has one sheds offset at head; half whose head is near-plane cut stays
  ##     dead parallel. Line square on stays parallel both ways: no visible vanishing
  ##     point.
  ##   `progress` runs both rails out from support toward each horizon.
  ##     Measured against edge of view; see `fractionLeavingView`.
  ##     Shortened *after* projection, along screen segment.
  ##       Scaling world reach walks head back to camera.
  ##   `travel` places one pulse along each rail, in line's direction.
  ##     Each rail is *drawn* as two halves but *walked* as one path.
  ##       Path runs from far horizon through support to near one.
  ##       So line wears one comet rather than four.
  ##     Measured from support, lapped against shorter rail.
  ##       So camera restretching rails does not move comet, and pair cannot drift apart.
  ##     None leaves rails still.
  ##   None where line collapses to point on screen.
  ##   Support and direction are placement's; each read in place (`placed.toward`).
  # Read support about view origin, and join eye with line through it.
  let
    anchor = placed.at.toView(scale.origin)
    across = directionAcross(anchor.toMultivector ∧ placed.toward.toMultivector, scale.eye)
  if across.isNone: return

  outline.initOutlineInto(OutlineKind.Rails)
  var
    walks: array[2, array[3, Option[ScreenPosition]]]
    rails: array[2, array[3, ScreenPosition]]  #  Hold each side compacted to what survived.
    counts: array[2, int]  #  Count how many of each side's three points that was.
    origins: array[2, int]  #  Mark where support landed in each, for pulse to measure on.
    tracks: array[2, PulseTrack]  #  Measure each side's reach either way from that support.
  # Start rails where reader first sees line: at support while it stands ahead of eye.
  #   Behind eye, depth there clamps to near plane, so gap stated there read as no pixel.
  #   Rails then ran from support to their shared head, shedding offset on way (#767).
  #   There they start at line's own point where its image enters view, nearest eye.
  var base = anchor
  if dot(anchor - scale.eye, scale.forward) <= scale.depthNear:
    railsAt(
      anchor,
      placed.toward,
      across.get,
      0.0,
      scale,
      view_projection,
      width,
      height,
      1.0,
      outline,
      walks,
    )
    if walks[0][1].isNone: return
    let entering =
      placeAtScreen(anchor, placed.toward, walks[0][1].get, view_projection, width, height)
    if entering.isNone or dot(entering.get - scale.eye, scale.forward) <= scale.depthNear:
      return
    base = entering.get
  let offset_stated = offsetOutlineRail(dot(base - scale.eye, scale.forward), scale, clearance)
  # Settle against finished rail, then draw at progress asked for.
  #   Settling against partial rail made gap widen as hold filled, pair breathing
  #   sideways.
  railsAt(
    base,
    placed.toward,
    across.get,
    offset_stated,
    scale,
    view_projection,
    width,
    height,
    1.0,
    outline,
    walks,
  )
  if outline.count_segment == 0: return

  # Size by widest pair reads, not gap at support.
  #   Stated figure becomes ceiling, and offset is scaled until widest reading meets it.
  #   Only ever narrows, with no floor under narrowing: floor let splay through.
  #   Ceiling on *widest* reading is itself guarantee of visibility.
  #   Settled over passes because narrowing moves where rail leaves viewport; see
  #   `PASSES_OUTLINE_RAIL`.
  let ceiling = 2.0 * (OFFSET_OUTLINE_RAIL + clearance)
  var offset = offset_stated
  for _ in 0..<PASSES_OUTLINE_RAIL:
    let widest = apartWidest(walks)
    if widest <= ceiling: break
    offset = offset * ceiling / widest
    railsAt(
      base,
      placed.toward,
      across.get,
      offset,
      scale,
      view_projection,
      width,
      height,
      1.0,
      outline,
      walks,
    )
    if outline.count_segment == 0: return

  if progress < 1.0:
    railsAt(
      base,
      placed.toward,
      across.get,
      offset,
      scale,
      view_projection,
      width,
      height,
      progress,
      outline,
      walks,
    )
    if outline.count_segment == 0: return

  for index_side in 0..1:
    let (end_before, support, end_after) =
      (walks[index_side][0], walks[index_side][1], walks[index_side][2])
    # Walk rail as one path ordered along line, from `-axis` end through support to `+axis`.
    #   Either end may be clipped away.
    #   Support's position is recorded by place in source triple, never by comparing points.
    #   Two can coincide.
    for index_source, point in [end_before, support, end_after]:
      if point.isNone: continue
      if index_source == 1: origins[index_side] = counts[index_side]
      rails[index_side][counts[index_side]] = point.get
      inc counts[index_side]
    if counts[index_side] >= 2:
      tracks[index_side] = trackAlong(
        rails[index_side], counts[index_side], is_closed = false, origins[index_side]
      )

  # Label beside line on its own left, anchored at support clamped into view.
  outline.placeLabelBesideLine(anchor, placed.toward, scale, view_projection, width, height)

  if travel.isSome:
    # Lap both rails against one shared reach either way; see `shared`.
    var (behind, ahead) = (Inf, Inf)
    for index_side in 0..1:
      if counts[index_side] < 2: continue
      behind = min(behind, tracks[index_side].behind)
      ahead = min(ahead, tracks[index_side].ahead)
    if behind < Inf and ahead < Inf:
      # Two stores, not tuple: JS backend builds object for pair each frame (read in JS).
      outline.lap = behind + ahead
      outline.lap_behind = behind
      for index_side in 0..1:
        if counts[index_side] < 2: continue
        outline.addPulse(
          rails[index_side],
          counts[index_side],
          is_closed = false,
          tracks[index_side].shared(behind, ahead),
          travel.get,
        )
  true



#[ Plane ]#

func radiusOutlineLoop*(
  centre: Position, scale: DrawExtent, placement: Camera, height: int, clearance = 0.0
): float =
  ## Choose radius of plane's outline circle so gap reads as `GAP_OUTLINE` pixels at disc's depth.
  ##   Circle lies on plane, so clearance is world distance worth one pixel count at one depth.
  ##     That depth is disc's centre.
  ##     Elsewhere gap foreshortens as disc does.
  ##     Constant pixel ring would sit off plane and read as floating.
  ##   `clearance` widens gap through same conversion, so swollen circle still lies on
  ##   plane.
  EXTENT_PLANE_F + (GAP_OUTLINE + clearance) * worldPerPixelAt(centre, scale)


let  #  Hold fixed rings of angles of plane's outline circle and of horizon line's bands.
  UNIT_RING_LOOP* = unitRing[SEGMENTS_OUTLINE_LOOP](SEGMENTS_OUTLINE_LOOP)
    ## Hold plane's outline circle's fixed ring of angles, from `euclid.unitRing`.
    ##   No entry past wrap: outline's path closes on own first point rather than
    ##   emitting last segment.
  UNIT_RING_BANDS* = unitRing[SEGMENTS_OUTLINE_BANDS](SEGMENTS_OUTLINE_BANDS)
    ## Hold horizon line's outline bands' ring, by same rule.


proc outlineLoop(
  placed: Placement;
  scale: DrawExtent;
  placement: Camera;
  view_projection: Matrix4;
  width, height: int;
  progress, clearance: float;
  travel: Option[float];
  outline: var Outline;
): bool =
  ## Build plane's outline circle, concentric with disc actually drawn.
  ##   Centred on placement's place, override applied as `tessellate.tessellateObject` reads it.
  ##     So outline is concentric with drawn disc rather than plane's support.
  ##   Cuts circle to what stays in front of eye and reports remainder as arc.
  ##     Camera close to large plane puts part of rim behind eye, exactly when selection
  ##     needs saying.
  ##   `progress` scales circle's radius, in world units on plane.
  ##     So filling hold opens it outward from disc's centre while every intermediate circle lies
  ##         on plane.
  ##   `travel` places pulse round circle, anticlockwise on screen exactly when plane's
  ##   normal points at eye.
  ##     Points are generated around plane's frame, and projection answers which way
  ##     that order reads. None leaves circle still.
  ##   Frame is placement's (`placed.axes`), read in place.
  ##   Steps round circle twice, holding no point of it.
  ##     First walk reads depth alone, and keeps which points stand in front.
  ##     Second projects each kept point straight into `outline.points`.
  ##     Held, each point cost seven copies on JS, 448 per frame (measured; see
  ##         `PROVENANCE.md`, Algebra boundary).
  ##     Cost: one more step round circle for each point kept.
  ##     Suite holds each point to walk that held whole ring, bit for bit.

  template stepTo(i: int, place: var Position) =
    ## Step round circle to its point `i`, into `place`.
    onCircleAtInto(
      anchor,
      arm_first,
      arm_second,
      UNIT_RING_LOOP[i].cos_angle,
      UNIT_RING_LOOP[i].sin_angle,
      place,
    )

  # Read anchor about view origin, as transform reads it.
  let anchor = placed.at.toView(scale.origin)

  # Keep which points of circle stand in front of eye.
  let
    radius_loop = progress * radiusOutlineLoop(anchor, scale, placement, height, clearance)
    arm_first = radius_loop * placed.axes.axis_first
    arm_second = radius_loop * placed.axes.axis_second
  var
    place: Position
    are_in_front: array[SEGMENTS_OUTLINE_LOOP, bool]
    count_in_front = 0
  for i in 0..<SEGMENTS_OUTLINE_LOOP:
    stepTo(i, place)
    are_in_front[i] = view_projection.isInFront(place)
    if are_in_front[i]: inc count_in_front
  if count_in_front == 0: return

  outline.initOutlineInto(OutlineKind.Loop)
  outline.is_closed = count_in_front == SEGMENTS_OUTLINE_LOOP
  # Start arc at first point whose predecessor was cut.
  #   Surviving run is then emitted unbroken instead of wrapping cut and drawing chord
  #   across view.
  var start = 0
  if not outline.is_closed:
    for i in 0..<SEGMENTS_OUTLINE_LOOP:
      let before = (i + SEGMENTS_OUTLINE_LOOP - 1) mod SEGMENTS_OUTLINE_LOOP
      if are_in_front[i] and not are_in_front[before]:
        start = i
        break
  for step in 0..<SEGMENTS_OUTLINE_LOOP:
    let i = (start + step) mod SEGMENTS_OUTLINE_LOOP
    if not are_in_front[i]: break
    stepTo(i, place)
    projectToScreenInto(view_projection, width, height, place, outline.points[outline.count_point])
    inc outline.count_point
  # Place label on disc centre's column, at height of circle's true top.
  #   Both continuous in camera, so label glides, and passes flip unseen.
  #   Far rim's top and near rim's top part in x for disc off sight axis.
  #   Centre's column does not.
  #   Sampled top only where true top is cut away.
  var top, centre: ScreenPosition
  let is_top = topmostOnCircleInto(
    anchor, arm_first, arm_second, view_projection, width, height, top
  )
  projectToScreenInto(view_projection, width, height, anchor, centre)
  if is_top and centre.isInFront: outline.placeLabelAbove(centre.x, top.y)
  else: outline.placeLabelAboveTopmost(outline.points, outline.count_point)
  if travel.isSome:
    # Anchor at circle's angle zero, walked back through cut; see `originAfterCut`.
    let track = trackAlong(
      outline.points,
      outline.count_point,
      outline.is_closed,
      originAfterCut(SEGMENTS_OUTLINE_LOOP, start, outline.count_point),
    )
    outline.lap = track.lap  # Two stores, not tuple, as rails take them.
    outline.lap_behind = track.behind
    outline.addPulse(outline.points, outline.count_point, outline.is_closed, track, travel.get)
  true



#[ Horizon ]#

func angleOutlineBands*(scale: DrawExtent; progress, clearance: float): float =
  ## Measure how far off horizon line its two bands stand, in radians, at this progress.
  ##   Closes from `ANGLE_OUTLINE_BANDS_OPEN` (pole of sky, outside any view).
  ##     It closes in to separation reading as `OFFSET_OUTLINE_RAIL` pixels.
  ##     That is gap *finite* line's rails keep.
  ##     Two kinds of line wear same outline; only arrival differs.
  ##   Angle rather than screen offset because horizon geometry is placed by direction:
  ##   `radiansPerPixel` converts pixel gap, holding under any camera.
  let angle_closed = (OFFSET_OUTLINE_RAIL + clearance) * radiansPerPixel(scale)
  angle_closed + (1.0 - clamp(progress, 0.0, 1.0)) * (ANGLE_OUTLINE_BANDS_OPEN - angle_closed)


func runShownLongest*(ring: openArray[ScreenPosition], are_shown: openArray[bool]): (int, int) =
  ## Find longest unbroken stretch of sampled ring that is shown.
  ##   As index it starts at and how many samples it runs for.
  ##   Cyclic, so stretch straddling sample zero counts as one.
  ##   Longest, not first: ring can cross viewport more than once.
  ##     Band seen nearly end on enters and leaves screen twice.
  ##     One path per band is what `points_band` holds.
  ##   Longest in screen pixels, not samples.
  ##     Samples are even in angle and wildly uneven projected.
  ##     They are tiny across middle against enormous near vanishing point.
  ##   `(0, 0)` where nothing is shown, whole ring where all of it is.
  let count = are_shown.len
  var count_shown = 0
  for shown in are_shown:
    if shown: inc count_shown
  if count_shown == 0: return (0, 0)
  if count_shown == count: return (0, count)
  var
    found_stretch = false
    length_best = 0.0
  for start in 0..<count:
    # Find each stretch once, from sample whose predecessor was cut.
    if not are_shown[start] or are_shown[(start+count-1) mod count]: continue
    var
      length = 0.0
      taken = 0
    while taken < count and are_shown[(start+taken) mod count]:
      if taken > 0:
        let
          at = ring[(start+taken) mod count]
          before = ring[(start+taken-1) mod count]
        length += hypot(at.x - before.x, at.y - before.y)
      inc taken
    if not found_stretch or length > length_best:
      found_stretch = true
      length_best = length
      result = (start, taken)


proc outlineBands(
  placed: Placement;
  scale: DrawExtent;
  view_projection: Matrix4;
  width, height: int;
  progress, clearance: float;
  travel: Option[float];
  outline: var Outline;
): bool =
  ## Build horizon line's pair of bands: two circles on sky, one each side of great circle.
  ##   Each band is *small* circle of same sphere.
  ##     Centre is stepped along great circle's normal, radius shrunk to stay on sphere.
  ##     That is what parallel to great circle means there.
  ##     Built from placement's normal and arms (`placed.axes`), same pair great circle is
  ##     drawn from.
  ##   Cuts each band to what stays in front of eye and inside viewport.
  ##     Reports remainder as arc: half sky is behind camera at all times.
  ##     Second cut is what `fractionLeavingView` does for rail.
  ##       Uncut band laps in hundreds of times pixels on screen.
  ##       Comet is then visible few frames in thousand.
  ##   `travel` places pulse round both bands, sense from great circle's normal as
  ##   `outlineLoop`'s from plane's. Both bands, or one still reads as broken.
  let
    angle = angleOutlineBands(scale, progress, clearance)
    radius = scale.radiusHorizon * cos(angle)
    offset = scale.radiusHorizon * sin(angle)

  outline.initOutlineInto(OutlineKind.Bands)
  var tracks: array[2, PulseTrack]  # Measure each band's track, lapped together after.
  # Place each band's centre through algebra, eye stepped along normal, and ring off table.
  #   Two rings of multivector sums per frame was cost before.
  let
    normal_point = placed.axes.normal.toMultivector
    arm_first = radius * placed.axes.axis_first
    arm_second = radius * placed.axes.axis_second
  for side in 0..1:
    let centre = pointFrom(add(
      scale.eye_point, wedge((if side == 0: offset else: -offset), normal_point)
    ))
    var
      ring: array[SEGMENTS_OUTLINE_BANDS, ScreenPosition]
      are_shown: array[SEGMENTS_OUTLINE_BANDS, bool]
    for i in 0..<SEGMENTS_OUTLINE_BANDS:
      ring[i] = projectToScreen(
        view_projection,
        width,
        height,
        onCircleAt(
          centre,
          arm_first,
          arm_second,
          UNIT_RING_BANDS[i].cos_angle,
          UNIT_RING_BANDS[i].sin_angle,
        ),
      )
      are_shown[i] = ring[i].isWithinView(width, height)
    # Emit one unbroken stretch, so arc does not wrap cut and draw chord across view.
    let (start, count_shown) = runShownLongest(ring, are_shown)
    if count_shown == 0: continue

    outline.are_closed_band[side] = count_shown == SEGMENTS_OUTLINE_BANDS
    # Reach edge band leaves through, rather than stopping up to whole step short of it.
    #   Only where sample past edge is in front of eye.
    template placeCrossing(inside, outside: int) =
      ## Add band's point where it leaves view from `inside` toward `outside`, if in front.
      if ring[outside].isInFront:
        outline.points_band[side][outline.counts_band[side]] = ring[inside].towards(
          ring[outside], fractionLeavingView(ring[inside], ring[outside], width, height)
        )
        inc outline.counts_band[side]
    if not outline.are_closed_band[side]:
      placeCrossing(start, (start + SEGMENTS_OUTLINE_BANDS - 1) mod SEGMENTS_OUTLINE_BANDS)
    let count_before = outline.counts_band[side]
    for step in 0..<count_shown:
      let i = (start + step) mod SEGMENTS_OUTLINE_BANDS
      outline.points_band[side][outline.counts_band[side]] = ring[i]
      inc outline.counts_band[side]
    if not outline.are_closed_band[side]:
      placeCrossing(
        (start + count_shown - 1) mod SEGMENTS_OUTLINE_BANDS,
        (start + count_shown) mod SEGMENTS_OUTLINE_BANDS,
      )
    if travel.isSome:
      # Anchor each band at own angle zero, fixed from geometry alone.
      tracks[side] = trackAlong(
        outline.points_band[side],
        outline.counts_band[side],
        outline.are_closed_band[side],
        originAfterCut(SEGMENTS_OUTLINE_BANDS, start, count_shown, count_before),
      )

  # Lap both bands against one shared reach either way, as rails do; see `shared`.
  #   Lapping against first band alone put second past its own wrap while first was not.
  #   Band of fewer than two points has no track, as rail has none; no option boxes it.
  if travel.isSome:
    var (behind, ahead) = (Inf, Inf)
    for side in 0..1:
      if outline.counts_band[side] < 2: continue
      behind = min(behind, tracks[side].behind)
      ahead = min(ahead, tracks[side].ahead)
    if behind < Inf and ahead < Inf:
      outline.lap = behind + ahead
      outline.lap_behind = behind
      for side in 0..1:
        if outline.counts_band[side] < 2: continue
        outline.addPulse(
          outline.points_band[side],
          outline.counts_band[side],
          outline.are_closed_band[side],
          tracks[side].shared(behind, ahead),
          travel.get,
        )
  if outline.counts_band[0] == 0 and outline.counts_band[1] == 0: return
  for side in 0..1:
    outline.placeLabelAboveLeftmost(outline.points_band[side], outline.counts_band[side])
  # Pushed off its band and `MARGIN_LABEL_HORIZON` in from edge.
  #   Rule is same that pushes rails' label off its rail; see `is_label_beside`.
  #   Not centred on crossing itself, which `labelInView` held flush against edge.
  #     Name read as cut off there.
  if outline.has_label:
    outline.is_label_beside = true
    (outline.label_away_x, outline.label_away_y) = (1.0, 0.0)
    outline.label_at.x += MARGIN_LABEL_HORIZON
  true


func radiusToEdge(half_width, half_height, angle: float): float =
  ## Measure how far edge of axis-aligned rectangle stands from its centre along `angle`.
  ##   Whichever bound ray reaches sooner.
  ##   Ray straight along axis never reaches pair parallel to it.
  ##     So that term is dropped rather than divided by zero.
  let (across, down) = (abs(cos(angle)), abs(sin(angle)))
  if across <= 0.0: return half_height / down
  if down <= 0.0: return half_width / across
  min(half_width / across, half_height / down)


func outlineFrame(width, height: int; progress, clearance: float; outline: var Outline): bool =
  ## Build horizon plane's frame: boundary around viewport.
  ##   Expands from centre as circle and settles as viewport's rectangle.
  ##   Horizon plane is whole sky, drawn as dome filling every direction, so honest
  ##   outline surrounds view. It does not move with camera; what it marks does not either.
  ##   `progress` sets one reach in pixels.
  ##     Each direction's boundary point stands at that reach *or* screen edge, whichever is nearer.
  ##     Circle while it fits, then edge piece by piece: midpoints first, corners last.
  ##     Rectangle scaled about centre read as shrunken copy of screen.
  ##     Full reach is half-diagonal, corners' distance.
  ##   `clearance` pushes it outward past inset: frame is never under finger, and
  ##   shrinking would read as retreating.
  ##   No pulse: pulse's message is orientation, and horizon plane has none.
  ##     `frame`, `directionNormal` and `direction` all report nothing, negated or not.
  ##   None only for viewport too small to hold inset.
  let
    inset = GAP_OUTLINE - clearance
    (centre_x, centre_y) = (0.5 * float(width), 0.5 * float(height))
    (half_width, half_height) = (centre_x - inset, centre_y - inset)
  if half_width <= 0.0 or half_height <= 0.0: return
  let
    reach = clamp(progress, 0.0, 1.0) * hypot(half_width, half_height)
    turn_corner = arctan2(half_height, half_width)
    # Ascending; corners are only directions even sampling cannot be trusted to land on.
    turns_corner = [
      turn_corner, PI - turn_corner, PI + turn_corner, 2.0 * PI - turn_corner
    ]
  outline.initOutlineInto(OutlineKind.Frame)

  template emit(angle: float) =
    ## Add boundary point at `angle`, at reach or at edge of view, whichever is nearer.
    let radius = min(reach, radiusToEdge(half_width, half_height, angle))
    outline.points_frame[outline.count_frame].setTo(
      centre_x + radius * cos(angle), centre_y + radius * sin(angle), 1.0
    )
    inc outline.count_frame

  # Merge two ascending runs of angles into one, so boundary strokes as simple closed path.
  var next_corner = 0
  for step in 0..<SEGMENTS_OUTLINE_FRAME:
    let angle = (2.0 * PI * float(step)) / float(SEGMENTS_OUTLINE_FRAME)
    while next_corner < CORNERS_OUTLINE_FRAME and turns_corner[next_corner] <= angle:
      # Skip corner landing exactly on step, which step itself emits.
      if turns_corner[next_corner] < angle: emit(turns_corner[next_corner])
      inc next_corner
    emit(angle)
  while next_corner < CORNERS_OUTLINE_FRAME:
    emit(turns_corner[next_corner])
    inc next_corner
  # Inside bottom-left corner: frame is whole view, and above it is off screen.
  #   Anchor stands `MARGIN_LABEL_HORIZON` in from frame's left edge.
  #   It stands `MARGIN_LABEL_FOOT` and that margin up.
  #   Pushed rightward by front-end's own measured text, as line's label is pushed off its rail.
  #     See `is_label_beside`.
  #   Not inside top edge, centred, where it stood under chip row's controls.
  #   Not in corner itself, where name read as cut off.
  outline.has_label = true
  outline.is_label_beside = true
  (outline.label_away_x, outline.label_away_y) = (1.0, 0.0)
  outline.label_at.setTo(
    inset + MARGIN_LABEL_HORIZON,
    float(height) - MARGIN_LABEL_FOOT - MARGIN_LABEL_HORIZON - 0.5 * HEIGHT_OUTLINE_LABEL,
    1.0,
  )
  true



#[ Shape Tally ]#

var  #  Count outlines shaped, behind gate.
  IS_COUNTING_SHAPED = false
    ## Say whether anyone reads how many outlines `outlineFor` shapes.
    ##   Mutable global because it is instrument, as `boundary.IS_COUNTING_POINTS_READ` is:
    ##   gated on its reader, never on build flag (Art. VII.4). Closed, each shaping pays one
    ##   load and one branch.
    ##   Driven check opens it through bridge's `nimSetCountingShaped`; desktop never does.
  COUNT_SHAPED = 0  ## Count outlines shaped since `setCountingShaped` last opened gate.


proc setCountingShaped*(is_counting: bool) =
  ## Open or close tally of outlines `outlineFor` shapes; opening zeroes count.
  ##   Pins cost where clock cannot: count reads same on every machine, and load never
  ##   moves it.
  if is_counting: COUNT_SHAPED = 0
  IS_COUNTING_SHAPED = is_counting


proc countShaped*(): int = COUNT_SHAPED
  ## Report how many outlines `outlineFor` shaped since tally last opened.



#[ Outline Dispatch ]#

proc outlineFor*(
  placed: Placement;
  radius: float;
  scale: DrawExtent;
  placement: Camera;
  view_projection: Matrix4;
  width, height: int;
  outline: var Outline;
  progress = 1.0;
  is_touch = false;
  travel = none(float);
  swell = 0.0;
): bool =
  ## Form outline for one placed object, dispatching on what its placement says it is.
  ##   Fills caller's `outline` and reports whether one was shaped, not `Option[Outline]`.
  ##     `Outline` reserves every kind's fixed arrays.
  ##     On JS backend each return, `get` and assignment walked all of it through `nimCopy`
  ##         (Art. VII.1).
  ##     On `false` storage holds nothing readable.
  ##   `placed` is frame's placement of object, plane's creation anchor applied.
  ##     It is as `tessellate.tessellateObject` draws it.
  ##     What object is and where was settled once in frame.
  ##     So outline classifies nothing and reads no anchor out of algebra again.
  ##     Read in place, never copied (read in emitted JS).
  ##   `radius` is object's drawn radius, used for point and ignored otherwise, likewise.
  ##   `progress` draws outline part-built, for press maturing into selection; 1 is
  ##   finished outline.
  ##     How partial outline is shaped is each path's business.
  ##       Ring sweeps, rails run outward, circle opens.
  ##       Bands close inward, frame opens from middle.
  ##   `is_touch` says hold is finger's, and `swell` how far clear every path is pushed.
  ##     See `clearanceTouch` and `interaction.swellHold`.
  ##   `travel` places orientation pulse round path.
  ##     It is what caller passes to say object is selected: hover and keyboard focus pass none.
  ##     Distance in screen pixels from path's anchor, from `selection.PulseClock`.
  ##     None where object has no orientation: point, and horizon plane (see
  ##     `outlineFrame`).
  ##   None only where object has no drawable geometry. Every drawn shape has outline.
  ##   Tallied while driven check counts; see `setCountingShaped`.
  if IS_COUNTING_SHAPED: inc COUNT_SHAPED
  let clearance = clearanceTouch(swell, is_touch)
  case placed.kind
  of Case.Nothing: false
  # Ring horizon point about fixed star `anchorFor` places, so it needs no branch.
  #   Great circle and whole sky are drawn with no anchor.
  of Case.PointAt, Case.PointToward:
    outlineRing(placed, radius, scale, view_projection, width, height, progress, clearance, outline)
  of Case.LineThrough:
    outlineRails(
      placed,
      scale,
      view_projection,
      width,
      height,
      progress,
      clearance,
      travel,
      outline,
    )
  of Case.LineAcross:
    outlineBands(
      placed,
      scale,
      view_projection,
      width,
      height,
      progress,
      clearance,
      travel,
      outline,
    )
  of Case.PlaneOn:
    outlineLoop(
      placed,
      scale,
      placement,
      view_projection,
      width,
      height,
      progress,
      clearance,
      travel,
      outline,
    )
  of Case.PlaneEverywhere: outlineFrame(width, height, progress, clearance, outline)


proc outlineFor*(
  geometry: Multivector;
  anchor_override: Option[Position];
  radius: float;
  scale: DrawExtent;
  placement: Camera;
  view_projection: Matrix4;
  width, height: int;
  outline: var Outline;
  progress = 1.0;
  is_touch = false;
  travel = none(float);
  swell = 0.0;
): bool =
  ## Form outline for object standing outside any frame's placements, placing it first.
  ##   For caller holding multivector alone: preview, and suite. Frame's readers hand
  ##   placement over instead; see twin above.
  ##   `anchor_override` is object's stored creation anchor, used for plane and ignored otherwise.
  ##     `tessellate.placeObject` treats it so.
  let placed = placeObject(geometry, anchor_override)
  outlineFor(
    placed,
    radius,
    scale,
    placement,
    view_projection,
    width,
    height,
    outline,
    progress,
    is_touch,
    travel,
    swell,
  )

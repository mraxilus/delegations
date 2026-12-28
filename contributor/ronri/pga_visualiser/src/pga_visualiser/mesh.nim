## Turn RGA objects into records and vertices renderer can draw, natively or in browser.
##
## Finite objects are tessellated about support point, i.e. point nearest origin.
##   Line becomes segment along its attitude.
##     It runs `DrawExtent.radiusHorizon` backward from support, same radius forward from eye.
##     So forward end lands exactly on `eye + radius_horizon*axis`.
##     Horizon marker for its attitude would be drawn there.
##   Plane becomes flat translucent disc at fixed radius (`EXTENT_PLANE`), spanned by own frame.
##     Rim marks its edge.
##     Fixed rather than camera-relative.
##       So plane holds one size in world units as camera dollies or orbits.
## Object in horizon (infinitely far, no support point) is drawn fixed to `DrawExtent.eye`.
##   It stands at `DrawExtent.radiusHorizon`, near far clip plane.
##   Point becomes marker standing in fixed direction.
##   Line becomes great circle of directions its pencil spans.
##   Plane becomes dome over entire sky.
##     It is unique universal whole-sky object every plane at horizon is.
##   Fixed to eye rather than origin.
##     So orbiting or dollying leaves each in same apparent direction, as real stars would.
## World furniture (picked planes' lattices, world axes) reaches `DrawExtent.extentFurniture`.
##   Tied to far clip distance rather than orbit distance (`extentFurnitureFor`), so it
##   reads as extending indefinitely.
##   Drawn as fog about eye (`fogFurnitureFor`): solid nearby, faded to nothing at that reach.
##     Laid wherever camera has flown.
##   Finite *line object* reaches same extent from own support, since it is content and
##   not reference.
## Storage is fixed and owned by caller: meshes are cleared and refilled every frame.
## Every place handed in is about frame's view origin (`DrawScale.origin`), and records store
## it as handed, in `float32`.
##   Near eye `float32` then holds what eye looks at, wherever eye stands.
##     About world origin, it carried tenth of unit million units out.
##   Callers read each world place about that origin once; see `tessellate`.
##
##   |--------|-----------------------|----------------------------------------------|
##   | Kind   | Crosses wire as       | Carries                                      |
##   |--------|-----------------------|----------------------------------------------|
##   | Ribbon | `RibbonRecord` x1     | Lines, plane rims, horizon circles, axes,    |
##   |        |                       | lattices.                                    |
##   | Disc   | `DiscRecord` x1       | Finite plane's translucent fill.             |
##   | Dome   | `DomeRecord` x1       | Horizon plane's whole-sky veil.              |
##   | Point  | `Vertex` per point    | Points, stars.                               |
##   |--------|-----------------------|----------------------------------------------|
##
## Every kind but point is one compact record per shape, widened into triangles by own
## vertex shader.
##   Each record type's doc states expansion.
##   `expand*` reference proc beside it is what suite pins and shaders are checked against.
## Line is drawn as ribbon, quad sized to width in screen pixels, never `GL_LINES`.
##   Line width is hint pivot may ignore: most WebGL implementations clamp it to one
##   pixel. See `addSegment`.
##   Ribbons draw apart from veils because state differs: ribbon writes depth,
##   translucent veil does not.
##
## Shared by desktop (`main.nim`) and browser (`bridge.nim`) render paths.

{.experimental: "strictFuncs".}

import std/[math, options, strformat]

import ./euclid



#[ Mesh Configuration ]#

#  Allow caller to resize plane's drawn radius and vertex storage without editing source.
#    E.g. `--define:visualiser.extent_plane=20 --define:visualiser.vertices_max=32768`.
#    `.define` takes only integers, bools or strings, so plain ratios below stay ordinary
#      constants.
const
  EXTENT_PLANE* {.define: "visualiser.extent_plane".} = 8
    ## Fix how far plane's disc and rim reach from support point, in world units.
    ##   Independent of camera, so plane holds one size as camera dollies or orbits.
  FRACTION_HORIZON* = 0.9
    ## Place horizon geometry this fraction of way to far clip plane.
    ##   Star, great circle, whole sky.
    ##   Reads as farthest thing without being clipped away.
  FRACTION_FURNITURE* = 0.95
    ## Reach world axes, lattices and every finite line this far toward far clip plane.
    ##   Tied to that depth rather than orbit distance, so all three read as extending
    ##   indefinitely.
  FRACTION_GRID_FADE_START* = 0.06
    ## Hold lattice lines at full alpha out to this fraction of reach.
    ##   Rest fades toward `FRACTION_GRID_FADE_END`.
    ##     Past that, cells crowd into few pixels under perspective and read as aliasing noise.
    ##   Measured by rendering: fog is about eye, which stands whole orbit distance from content.
    ##     Smaller fraction left lattice under pivot already fading.
    ##     0.06 of reach is 1.14 orbit distances, pivot inside solid core.
  FRACTION_GRID_FADE_END* = 0.20
    ## Cut lattice lines off entirely at this fraction of reach.
    ##   Faint line still aliases, so fix is to stop drawing it, not dim it further.
    ##   0.20 of reach is 3.8 orbit distances, fog's edge about 2.8 distances beyond
    ##   pivot.
  RIBBONS_MAX* {.define: "visualiser.ribbons_max".} = 20161
    ## Bound how many ribbon segments one frame holds.
    ##   Binding case is scene filled to `scene.OBJECTS_MAX` with *lines*.
    ##     Each takes two segments `tessellate.addLine` steps out.
    ##     Every one is selected and drawn twice, plus preview.
    ##   Furniture set, sharing this cap, wants `2*LINES_GRID_MAX` lattice lines for each picked
    ##     plane that is ruled, and axes; `framing.LATTICES_MAX` bounds those planes by it.
    ##   `scene.nim` carries `static` check tying this to `OBJECTS_MAX`, which this module
    ##   cannot see. Overflow is `doAssert`, dead page rather than dropped triangle.
  VERTICES_MAX* {.define: "visualiser.vertices_max".} = 10080
    ## Bound how many vertices point mesh holds, per frame.
    ##   Points are all that is left in vertex form; every other kind is record bounded
    ##   by own cap.
    ##   Binding case: scene filled with points, every one selected, drawn twice.
  DISCS_MAX* {.define: "visualiser.discs_max".} = 10081
    ## Bound how many disc records one frame holds.
    ##   Binding case: scene filled with finite planes, every one selected and drawn
    ##   twice, plus preview.
  RINGS_MAX* {.define: "visualiser.rings_max".} = 10081
    ## Bound how many ring records one frame holds, by same worst case as `DISCS_MAX`.
    ##   Plane draws fill and rim together, so two caps move as pair.
  DOMES_MAX* {.define: "visualiser.domes_max".} = 10081
    ## Bound how many dome records one frame holds, by same worst case as `DISCS_MAX`.
    ##   With every horizon plane.
  ANIMATION_MILLISECONDS* {.define: "visualiser.animation_milliseconds".} = 350
    ## Set how long freshly added object takes to grow and fade fully into view.
    ##   Milliseconds rather than seconds, as `.define` takes integer.
  DIAMETER_POINT_LEAST* = 6.0'f32
    ## Bound smallest diameter point is drawn at, in pixels.
    ##   Point carries world radius and shrinks with distance (see `radiusDrawnAt`).
    ##     This floor keeps distant one readable dot rather than sub-pixel flicker.
    ##   Both front-ends read it: desktop as uniform, browser through
    ##   `nimRenderLineWidths`.
  RADIUS_OBJECT_DEFAULT* = 0.08
    ## Set drawn radius, in world units, object takes when nothing chose one.
    ##   What nine-pixel dot every point once wore spans at opening camera.
    ##     Opening camera has 19 units of orbit over 900 pixels of height.
    ##     So old scenes and fresh constructions look as they did from there and only gain
    ##         perspective.
  RADIUS_OBJECT_LEAST* = 1.0e-9
    ## Bound smallest radius either editor lets reader type, in world units; see `radiusHeld`.
    ##   Model refuses only zero and below; this is floor editor states.
    ##   Also size body with no radius on record is drawn at.
    ##     Demo's neighbour stars and planets are such bodies, whose catalogues carry none.
    ##   Under least on-screen dot from camera further off than about 360 times it.
    ##     So what is shown there is dot claiming no size.
    ##     Nearer, which `camera.DISTANCE_LIMIT_NEAR` allows, it is drawn at this stand-in.
    ##     Frame rule holds point picked alone where it fills frame.
  FRACTION_AMBIENT_SHADE* = 0.25'f32
    ## Set how bright point's underside is drawn, as fraction of its colour.
    ##   Rest is Lambert's cosine toward world's up, `camera.UP_WORLD`.
    ##     Point's vertex shader, `shaders.SOURCE_VERTEX_POINT`, turns it into camera's basis.
    ##     Every point is shaded from it.
    ##     One direction for every point rather than one carried per point.
    ##       Light is presentation that gives disc its sphere, not property of anything in scene.
    ##   Quarter: underside still reads as body in its own hue, not hole in field.
    ##   Both front-ends read it as uniform, browser through `nimShadeAmbient`.
  RADIUS_OBJECT_MOST* = 1.0e6
    ## Bound largest radius either editor lets reader type; see `radiusHeld`.
    ##   Desktop's drag widget takes no upper bound as no bounds at all, so one is named.
    ##     It is far past any scene here, which spans about 3,000 units.
  WIDTH_LINE_FURNITURE* = 1.5'f32
    ## Set width of lattices and world axes, in pixels.
    ##   Thinner than scene line object (`WIDTH_LINE_OBJECT`), so reference recedes
    ##   behind content.
  WIDTH_LINE_OBJECT* = 2.5'f32
    ## Set width of scene line object, in pixels.
    ##   Wider than furniture, so it reads as content.

static:
  doAssert EXTENT_PLANE > 0, &"Plane radius must be positive; got `{EXTENT_PLANE}`."
  doAssert FRACTION_HORIZON > 0 and FRACTION_HORIZON < 1.0,
    &"Horizon fraction must fall strictly between 0 and 1; got `{FRACTION_HORIZON}`."
  doAssert FRACTION_FURNITURE > 0 and FRACTION_FURNITURE < 1.0,
    &"Furniture fraction must fall strictly between 0 and 1; got `{FRACTION_FURNITURE}`."
  doAssert FRACTION_GRID_FADE_START > 0 and FRACTION_GRID_FADE_START < 1.0,
    &"Grid fade start fraction must fall strictly between 0 and 1; got " &
    &"`{FRACTION_GRID_FADE_START}`."
  doAssert FRACTION_GRID_FADE_END > FRACTION_GRID_FADE_START and FRACTION_GRID_FADE_END <= 1.0,
    &"Grid fade end fraction must exceed the start fraction and fall within 0 and 1; " &
    &"got `{FRACTION_GRID_FADE_END}`."
  doAssert VERTICES_MAX >= 1024, &"Vertex storage must hold 1024; got `{VERTICES_MAX}`."
  doAssert ANIMATION_MILLISECONDS > 0,
    &"Appear animation must take positive time; got `{ANIMATION_MILLISECONDS}` ms."
  doAssert WIDTH_LINE_OBJECT > WIDTH_LINE_FURNITURE,
    &"Object line width must exceed furniture's; got `{WIDTH_LINE_OBJECT}` <= " &
    &"`{WIDTH_LINE_FURNITURE}`."


const  #  Convert configured extent of plane and length of animation to floats.
  EXTENT_PLANE_F* = float(EXTENT_PLANE)
    ## Hold `EXTENT_PLANE` as float.
    ##   `.define` cannot take float literal, and every use wants float.

  ANIMATION_SECONDS* = float(ANIMATION_MILLISECONDS) / 1000.0
    ## Convert configured duration to seconds `animationProgress` works in.

const  #  Set size of lattice and horizon, cut ribbons at guard, and fix opacity and mute of colour.
  SIZE_CELL_GRID* = 10.0
    ## Set lattice's cell size, in world units, at every reach.
    ##   One size: grid stepping its cell with reach re-scaled plane silently under reader.
    ##     So no distance read off it was comparable with last.
    ##     Fixed cell is ruler; stepping one is not.
    ##   `sizeCellGridFor` steps it by decades past 1,200 units of lattice reach, where
    ##   alternative is no lattice at all.
    ##   Ten rather than hundred, measured by rendering both.
    ##     At opening placement hundred-unit cell put at most one line in view.
  CELLS_GRID_HALF_MAX* = 120
    ## Bound how many cells lattice lays between camera and edge of reach, each way.
    ##   Reach follows far clip plane, which follows orbit distance.
    ##     So unbounded reach multiplies lines without limit as camera pulls back.
    ##   `sizeCellGridFor` spends this on cell, not reach.
    ##     Cutting *reach* against it left camera past 1,200 units with lattice stopping short.
    ##     Past twice that it left black void.
    ##     Stepping cell keeps same line count across reach camera has.
    ##   Sized by rendering: fewer cells left grid patch floating in near field at orbit
    ##   distance 300.
  ALPHA_GRID* = 0.75'f32
    ## Scale lattice's opacity by this, on top of `alphaGridFade`.
    ##   Width alone was not carrying difference from drawn line; readers read ruled
    ##   plane as content.
    ##   Quarter off rather than half: grid colour already sits close to backdrop.
    ##     Half off rendered lattice that read as absent.
    ##   Applied where grid is built rather than to `Ink.Grid`, which is also `INK_POOL_FREE`.
    ##     Dimming entry would make that object translucent.
  LINES_GRID_MAX* = 2 * CELLS_GRID_HALF_MAX + 1
    ## Bound how many lattice lines one grid family lays, also how many ribbon records.
    ##   Line is one record spanning whole chord of fog disc, faded per fragment.
    ##   Per-fragment fade needs no piece boundaries and is exact.
    ##     Cutting each line into pieces to sample fade cost boundary sums per moving frame.
  FACTOR_GUARD* = 8.0
    ## Cut every ribbon to pyramid through eye this many half-views wide, across and up alike.
    ##   Ribbon crossing near plane close by eye projects its cut end million pixels off screen.
    ##   Uncut, GPU's interpolation over so stretched quad runs colour off ink.
    ##     It also puts depth 55% too near.
    ##   End cut here stands few thousand pixels out, where both are exact.
    ##   Across reads vertical half-view too.
    ##     So frame up to eight times wider than tall lies inside, and nothing inside frame moves.
  SEGMENTS_CIRCLE_HORIZON* = 96
    ## Set segment count in horizon line's great circle, or finite plane's rim.
    ##   Dense enough to read as circular.
  POINTS_SCRATCH_MAX* = SEGMENTS_CIRCLE_HORIZON + 1
    ## Bound places tessellation step may assemble before emitting them.
    ##   Horizon line's great circle is largest.
    ##     Plus one extra boundary.
    ##       So closing segment ends on place stepped at angle loop would have used.
  LATITUDES_HORIZON* = 12
  LONGITUDES_HORIZON* = 24  ## Set band counts in horizon plane's whole-sky dome.
  ORIGIN_WORLD* = Position(x: 0, y: 0, z: 0)
    ## Set world origin, which objects through it are drawn about.
  ALPHA_VEIL* = 0.16'f32
    ## Set opacity of finite plane's fill.
    ##   Flat across disc, since rim marks edge.
    ##   Low enough that whatever sits behind, including crossing plane, stays legible.
  ALPHA_VEIL_SKY* = 0.22'f32
    ## Set opacity of horizon plane's sky dome.
    ##   No edge to fade toward, covering whole sphere.
    ##     So it must read as coloured sky without overwhelming what depth test lets show through.
  FRACTION_DIMMED_ALPHA* = 0.55'f32
    ## Scale non-focal constructed object's alpha by this.
    ##   Stays legible as context while receding behind what step showcases.
  MUTE_DESATURATION* = 0.6'f32
    ## Blend muted object's colour this far toward own grayscale, short of replacing it.
    ##   Dulled hint of hue rather than every muted object converging to one grey.
  MUTE_AXIS_TOWARD_GREY* = 0.45'f32
    ## Blend world axis's colour this far toward own grayscale, no alpha change.
    ##   Permanent palette entry, unlike `muted()`.
    ##   Enough that red/green/blue trio stops competing with categorical colours.
    ##   Not so much that axes stop reading as axes; readers once took axes for drawn lines.
    ##   Read by `axisTinted`, which builds three palette entries from it.
    ##     Hand-applied blend in literals drifted from number describing it.
  SCALE_AXIS_LUMINANCE* = 0.50'f32
    ## Scale world axis's blended colour down by this, after grey blend.
    ##   Desaturating alone leaves three mid-grey lines as conspicuous as objects.
    ##   Together these put axes between lattice and drawn object in weight.

static:
  doAssert SIZE_CELL_GRID > 0, &"Grid cell size must be positive; got `{SIZE_CELL_GRID}`."
  doAssert CELLS_GRID_HALF_MAX > 0,
    &"Grid must lay at least one cell each way; got `{CELLS_GRID_HALF_MAX}`."
  doAssert ALPHA_GRID > 0 and ALPHA_GRID < 1.0,
    &"Grid opacity must fall strictly between 0 and 1; got `{ALPHA_GRID}`."
  doAssert FRACTION_DIMMED_ALPHA > 0 and FRACTION_DIMMED_ALPHA < 1.0,
    &"Dimmed alpha fraction must fall strictly between 0 and 1; got `{FRACTION_DIMMED_ALPHA}`."
  doAssert MUTE_DESATURATION > 0 and MUTE_DESATURATION <= 1.0,
    &"Mute desaturation must fall between 0 and 1; got `{MUTE_DESATURATION}`."
  doAssert MUTE_AXIS_TOWARD_GREY > 0 and MUTE_AXIS_TOWARD_GREY <= 1.0,
    &"Axis mute fraction must fall between 0 and 1; got `{MUTE_AXIS_TOWARD_GREY}`."
  doAssert SCALE_AXIS_LUMINANCE > 0 and SCALE_AXIS_LUMINANCE <= 1.0,
    &"Axis luminance scale must fall between 0 and 1; got `{SCALE_AXIS_LUMINANCE}`."



#[ Type Definitions ]#

type  #  Define palette, outcome, uploaded records and their meshes, and scale of frame.
  Ink* {.pure.} = enum  ## Define palette index, so every colour in output lives in one table.
    # Structural inks, spent on furniture of drawing itself.
    Backdrop,  ## Mark colour framebuffer is cleared to.
    AxisX,  ## Mark world x axis through origin; standard convention is red.
    AxisY,  ## Mark world y axis through origin; standard convention is green.
    AxisZ,  ## Mark world z axis through origin; standard convention is blue.
    Grid,  ## Mark lattice ruled on picked plane.
    Guide,  ## Mark construction helper, e.g. plane normal.
    Outline,  ## Mark selection outline drawn around highlighted object.
      ##   Never cycled to, only drawn where caller names object as highlighted.
      ##     See `main.drawSelectionMarker`.
    Invalid,  ## Mark ink reserved for object that is wrong rather than merely coloured.
      ##   Magenta no object may be assigned, so seeing it always means something is invalid.
      ##     Worn by rubber-band of drag over pair that makes nothing (`interaction.inkOfDrag`),
      ##       warning arriving before release.
      ##     Never leaned on alone: magenta reads as blue under deuteranopia, so that drag also
      ##       shows no preview.
    # Categorical inks, spent by caller on telling one object from another.
    #   Named by hue rather than role, as caller alone knows what objects mean.
    #     Grade is legible from shape, so colour carries identity.
    #   Declared in this order for cycling: consecutive names sit far apart on wheel.
    #     So two objects added one after another read as different even under colour-vision
    #         deficiency.
    #   Five inks, not sixteen and not eight.
    #     Sixteen were packed into band clear of three axis colours.
    #       That left every ink reading as shade of teal, blue, violet or magenta.
    #     Reserving magenta for `Invalid` cost three more.
    #     Adding hues back was measured and reproduced sixteen-ink failure.
    #       See `LUT_RGBA_BY_INK`.
    Rose, Copper, Olive, Jade, Cobalt,

  Outcome* {.pure.} = enum  ## Define what became of object once drawn.
    Finite,  ## Mark object that had finite extent and was drawn where it stands.
    Horizon,  ## Mark object that lay wholly in horizon; only its direction could be drawn.
    Empty,  ## Mark multivector that carried no drawable geometry at all.

  Rgba* = object  ## Define colour channels, in 0 .. 1.
    red*, green*, blue*, alpha*: float32

  Vertex* = object  ## Define one point record exactly as it is uploaded.
    ##   One instance per point: vertex shader fans it into camera-facing quad of `pointCorners`.
    ##     Fragment stage rounds quad into disc; see `radiusDrawnAt`.
    x*, y*, z*: float32
    radius*: float32  ## Carry drawn radius, in world units.
    red*, green*, blue*, alpha*: float32

  MarkOverlay* = distinct int  ## Define where overlay run begins, if mesh has one.
    ##   Holds index plus one, so zero is none: default of mesh nobody cleared draws nothing over.
    ##     `var` of object takes no field default on either backend (probed on 2.4.4).
    ##   Scalar rather than `Option[int]`: frame clears and marks four meshes.
    ##     Each `Option` assigned is two copies on JS backend (read in emitted JS).
    ##   Index is read through `get` alone, which fails at once where none was marked.
    ##     So it fails as `Option.get` does.

  Mesh* = object  ## Define point vertices, in storage fixed at compile time.
    ##   One shape still uploaded as vertices; every widened kind crosses wire as records.
    vertices*: array[VERTICES_MAX, Vertex]
    count_vertices*: int
    index_overlay*: MarkOverlay  ## Mark where overlay run begins, if this mesh has one.
      ##   Vertices below it are drawn against depth buffer.
      ##   Rest are drawn after against depth cleared first.
      ##     They land over whatever is there, and in depth order among themselves.
      ##     `markOverlay` sets it, and each render path draws two runs as two calls.
      ##       See `renderer.drawRun`.
      ##   None where nothing asked to be drawn over; zero means whole mesh is overlay.
      ##   Watermark rather than second `Meshes`, since set reserves whole storage for run that
      ##     is usually one object.
      ##     Order already decides buckets (see `main.assembleMeshes`), so index into order
      ##       costs nothing.

  RibbonRecord* = object  ## Define one line segment exactly as it is uploaded.
    ##   Vertex shader's input, not vertex.
    ##     Each record is drawn as one instance of six corners.
    ##     Shader clips to near plane, and derives across as `cross(head - tail, eye - tail)`.
    ##     It steps each corner off by half width of own end's world-per-pixel.
    ##       `expandRibbon` states that work in Nim, and reference shaders are held to it.
    ##     Sixteen floats against forty-two for six expanded vertices, and no arithmetic on CPU.
    tail_x*, tail_y*, tail_z*: float32
    head_x*, head_y*, head_z*: float32
    width*: float32
    fog*: float32  ## Tell whether fragment shader fades this record by distance from eye.
      ##   1 for world furniture, 0 otherwise.
      ##   `alphaGridFade` states fade; flag on record lets fogged and unfogged ribbons share
      ##     one buffer in any order.
    tail_red*, tail_green*, tail_blue*, tail_alpha*: float32
    head_red*, head_green*, head_blue*, head_alpha*: float32

  RibbonMesh* = object  ## Define every ribbon segment of one frame, in fixed storage.
    records*: array[RIBBONS_MAX, RibbonRecord]
    count*: int
    index_overlay*: MarkOverlay  ## Mark where overlay run begins; see `Mesh.index_overlay`.

  DiscRecord* = object  ## Define one filled disc exactly as it is uploaded.
    ##   Disc-fill vertex shader's input, not vertex.
    ##     Each record is drawn as one instance of static quad, `discCorners`.
    ##     Shader places quad's corners on box of disc's sphere.
    ##       Box is tightened to rim's own picture where whole rim stands ahead.
    ##       It is turned to plane and stopped at its vanishing line.
    ##     Fragment stage casts its own ray at plane.
    ##     `viewBoxOfDisc` and `hitDiscAlong` state both in Nim.
    ##     Thirteen floats against fanned vertices, and no per-frame trigonometry on CPU.
    ##   Arms arrive already scaled by radius, so record needs no radius.
    centre_x*, centre_y*, centre_z*: float32
    arm_first_x*, arm_first_y*, arm_first_z*: float32
    arm_second_x*, arm_second_y*, arm_second_z*: float32
    fill_red*, fill_green*, fill_blue*, fill_alpha*: float32

  DiscBox* = object  ## Define box disc's veil spans, on view turned to its plane.
    ##   Disc-fill vertex shader's own reckoning, stated in Nim; see `viewBoxOfDisc`.
    corner_min*, corner_max*: (float, float)
      ## Place opposite corners, in fractions of turned view's own half extents, across and up.
    step_across*, step_up*: (float, float)
      ## Give view fractions one turned fraction across, or up, moves by; they place box on view.

  DomeRecord* = object  ## Define one whole-sky sphere exactly as it is uploaded.
    ##   Dome vertex shader's input, not vertex.
    ##     Each record is drawn as one instance of static lat/long sphere of unit directions.
    ##     `expandDomeVertex` states where shader places every corner: `centre + radius*direction`.
    ##   Orientation is not field because full sphere has none (see `tessellate.addPlane`).
    centre_x*, centre_y*, centre_z*, radius*: float32
    red*, green*, blue*, alpha*: float32

  DiscMesh* = object  ## Define every disc record of one frame, in fixed storage.
    records*: array[DISCS_MAX, DiscRecord]
    count*: int

  RingRecord* = object  ## Define one plane's rim exactly as it is uploaded.
    ##   Ring vertex shader's input, not vertex.
    ##     `DiscRecord` with width: same centre and same two radius-scaled arms.
    ##       Drawn as one instance of `SEGMENTS_CIRCLE_HORIZON` quads rather than fan of triangles.
    ##   Record that took rim off CPU.
    ##     Rim stepped and emitted as ninety-six separate ribbons per plane.
    ##       That was nearly all ribbon traffic on scene of planes.
    ##     One record now, and rim costs what fill costs.
    ##   Width is *pixel* width, so shader widens each segment in screen space exactly as ribbon.
    ##     `ribbonOfRing` derives very `RibbonRecord` segment would have been.
    ##     `expandRingVertex` is `expandRibbon` of it.
    centre_x*, centre_y*, centre_z*: float32
    arm_first_x*, arm_first_y*, arm_first_z*: float32
    arm_second_x*, arm_second_y*, arm_second_z*: float32
    red*, green*, blue*, alpha*: float32
    width*: float32

  RingMesh* = object  ## Define every ring record of one frame, in fixed storage.
    records*: array[RINGS_MAX, RingRecord]
    count*: int
    index_overlay*: MarkOverlay  ## Mark where overlay run begins; see `Mesh.index_overlay`.
      ##   Rim needs own split as line does.
      ##     Selected plane is tessellated second time after `markOverlay`.
      ##     Without mark, second rim draws behind own translucent fill, exactly highlight it
      ##       exists to draw.

  DomeMesh* = object  ## Define every dome record of one frame, in fixed storage.
    records*: array[DOMES_MAX, DomeRecord]
    count*: int

  VeilKind* {.pure.} = enum  ## Define which record array one veil run draws from.
    Disc, Dome

  VeilRun* = object  ## Define one stretch of same-kind veil records, drawn as one call.
    kind*: VeilKind
    first*: int32  ## Give index of run's first record, within own kind's array.
    count*: int32

  VeilRuns* = object  ## Define frame's veil draw order, across both record kinds.
    ##   Translucent pass's memory of scene order.
    ##     Discs and domes land in two arrays, but two veils crossing still blend in order scene
    ##       emitted them.
    ##     Each append extends current run where it can and opens new one where kind changes.
    ##     Each render path walks runs in sequence.
    ##     Usually one run per object, of one record.
    runs*: array[DISCS_MAX+DOMES_MAX, VeilRun]
    count*: int
    index_overlay*: MarkOverlay  ## Give index of first *run* of overlay pass.
      ##   `Mesh.index_overlay`'s rule at run grain, since run never straddles mark.
      ##     `markOverlay` seals current run, and append refuses to extend across it.

  Meshes* = object  ## Define everything one frame draws: vertices and every record kind.
    ##   Points are one shape still assembled as vertices; rest cross wire as records.
    points*: Mesh
    ribbons*: RibbonMesh
    discs*: DiscMesh
    rings*: RingMesh
    domes*: DomeMesh
    veils*: VeilRuns

  DrawScale* = object  ## Define how far this frame's geometry reaches, and from where.
    ##   Euclidean half of frame's camera.
    ##     Everything ribbon needs to hold constant width on screen.
    ##     Everything picture is measured against.
    ##     Algebra's reading of same camera lives beside it in `tessellate.DrawExtent`.
    ##       `DrawExtent` carries this whole record and adds multivector twins.
    ##     This module cannot name those, point of split.
    extent_furniture*: float  ## Measure how far lattices and world axes extend.
      ##   Tied to orbit distance via `extentFurnitureFor`, twenty of them.
      ##     So furniture reads as reaching indefinitely at any zoom.
      ##     Its cell follows reader, not scene.
    origin*: Position  ## Give view origin, as world position: point every place of frame is about.
      ##   Camera's own, which follows eye every frame; see `camera.moveOriginView`.
      ##   Reader of world place reads it about this, once (`euclid.toView`).
    eye*: Position  ## Place camera's eye position about `origin`, horizon geometry is anchored to.
      ##   Stays in fixed apparent direction as camera pans or dollies.
      ##   Line is drawn and picked from its point nearest it; see `tessellate`.
    radius_horizon*: float  ## Measure how far from `eye` horizon geometry is drawn.
    forward*: Direction  ## Give camera's sight axis, depth is measured along.
    axis_right*: Direction  ## Give camera's screen-right axis; point's disc spans it.
    axis_up*: Direction  ## Give camera's screen-up axis; point's disc spans it.
    tangent_half_view*: float  ## Give tangent of half vertical field of view.
    height_pixels*: int  ## Measure framebuffer height, which vertical field of view spans.
    depth_near*: float  ## Give camera's near clip distance, depth is clamped at.
      ##   Nothing nearer is drawn.
      ##   Without clamp segment past eye reads negative depth and turns ribbon inside out.
    depth_log*: float  ## Give scale depth's logarithm maps by; see `camera.depthClip`.

  RibbonPiece* = object
    ## Define one ribbon segment, fully resolved: where it runs, and colour of each end.
    ##   Record algebra hands picture.
    ##     Assembling whole family into these first and emitting after makes seam line in code.
    ##       Seam line in code rather than claim in comment lets panel say what each side cost.
    ##   Everything here is Euclidean.
    tail*, head*: Position
    tint_tail*, tint_head*: Rgba

  DrawScratch* = object
    ## Define working space tessellation step assembles into before it emits anything.
    ##   One object rather than buffer per shape, so caller supplies scratch once.
    ##     Desktop carves this from frame arena and browser holds one.
    ##     Neither allocates per frame, and suite's copy is same shape.
    ##   Both members are written and read within single step.
    ##     So they carry nothing between callers and need no clearing.
    ribbons*: array[LINES_GRID_MAX, RibbonPiece]  ## Hold one piece per lattice line or axis chord.
      ##   Sized for larger grid family.
    places*: array[POINTS_SCRATCH_MAX, Position]



#[ Camera-Relative Scale ]#

func radiansPerPixel*(tangent_half_view: float, height_pixels: int): float =
  ## Measure how much of camera's angular field one pixel of height spans.
  ##   Small-angle reading of `worldPerPixelAt` at unit depth.
  ##     Right unit for anything placed by *direction*.
  ##       Horizon geometry sits on sphere about eye, where pixel is angle and not distance.
  2.0 * tangent_half_view / float(max(height_pixels, 1))


func radiansPerPixel*(scale: DrawScale): float =
  ## Measure same of frame's own scale.
  radiansPerPixel(scale.tangentHalfView, scale.heightPixels)


func worldPerPixelAtDepth*(depth: float, scale: DrawScale): float =
  ## Measure how much world distance one screen pixel spans at `depth` along sight axis.
  ##   For caller already holding depth: marker states rails' gap where line enters view.
  ##   Clamped at near plane: depth goes negative behind eye.
  ##     Negative half-width folds ribbon over on itself.
  2.0 * max(depth, scale.depthNear) * scale.tangentHalfView / float(max(scale.heightPixels, 1))


func worldPerPixelAt*(place: Position, scale: DrawScale): float =
  ## Measure how much world distance one screen pixel spans at `place`'s depth.
  ##   Turns width or clearance stated in pixels into world offset, wherever anchored.
  ##     Every ribbon's half-width and every marker's clearance come through here.
  ##   Depth along sight axis, not distance from eye: perspective divides by former.
  ##     Two differ by cosine of off-axis angle, over percent even near middle of frame.
  ##   Clamped at near plane, as `worldPerPixelAtDepth` is.
  worldPerPixelAtDepth(dot(place - scale.eye, scale.forward), scale)


const  #  Fix length and steps of scale bar.
  PIXELS_RULER_WANTED* = 130.0
    ## Aim scale bar at about this length on screen, in pixels.
    ##   Span is stepped 1-2-5 by decade to land near it, way every map scale is stepped.
    ##     Bar tied to one length runs off screen close in and shrinks to nothing far out.
    ##       Length steps by decades while projection does not.
  STEPS_RULER = [1.0, 2.0, 5.0]  ## Name steps within each decade scale bar may claim.


func spanRulerFor*(world_per_pixel: float): float =
  ## Choose length scale bar claims, in world units, for pixel spanning `world_per_pixel`.
  ##   Largest 1-2-5 step at or under what `PIXELS_RULER_WANTED` spans.
  ##     Bar that overshoots crowds corner it sits in.
  ##     One that undershoots is only harder to read against.
  ##   One rule both front-ends draw by. Zero where pixel spans nothing to measure.
  if not (world_per_pixel > 0.0) or world_per_pixel == Inf: return 0.0
  let
    wanted = PIXELS_RULER_WANTED * world_per_pixel
    decade = pow(10.0, floor(log10(wanted)))
  result = decade
  for step in STEPS_RULER:
    if step * decade <= wanted: result = step * decade


func radiusHeld*(radius: float): float =
  ## Hold radius that reader typed inside `RADIUS_OBJECT_LEAST` to `_MOST`.
  ##   Both front-ends' fields write it through here, so object never takes one it refuses.
  ##   Entry that is no number lands on least one, since it compares as true with nothing.
  if radius >= RADIUS_OBJECT_LEAST: min(radius, RADIUS_OBJECT_MOST) else: RADIUS_OBJECT_LEAST


func radiusDrawnAt*(radius: float, place: Position, scale: DrawScale): float =
  ## Measure radius point is drawn at, in world units.
  ##   Its own, or least on-screen size where that is larger.
  ##   Rule point's vertex shader applies, stated once here for marker and pick to follow.
  ##     Shader is `shaders.SOURCE_VERTEX_POINT`.
  ##     Change to either is not finished until other is checked.
  ##   Perspective alone: radius stays fixed and disc shrinks as depth grows.
  ##     Floor `DIAMETER_POINT_LEAST` then holds it at readable dot.
  max(radius, 0.5 * float(DIAMETER_POINT_LEAST) * worldPerPixelAt(place, scale))


func radiusPixelsAtDepth*(radius: float, depth: float, scale: DrawScale): float =
  ## Measure radius point at `depth` along sight axis is drawn at, in pixels.
  ##   `radiusDrawnAt` divided back out, for caller already holding depth.
  ##     Pick reads it off projection for every point.
  ##     Building position's offset from eye per point per walk allocated on JS backend.
  ##   Same clamp at near plane as `worldPerPixelAt`.
  let per_pixel =
    2.0 * max(depth, scale.depthNear) * scale.tangentHalfView / float(max(scale.heightPixels, 1))
  max(radius / per_pixel, 0.5 * float(DIAMETER_POINT_LEAST))


func radiusPixelsAt*(radius: float, place: Position, scale: DrawScale): float =
  ## Measure radius point is drawn at, in pixels; `radiusDrawnAt` divided back out.
  ##   For marker's ring and pick's disc, both measured on screen.
  radiusPixelsAtDepth(radius, dot(place - scale.eye, scale.forward), scale)


func radiusHorizonFor*(distance_far: float): float =
  ## Compute how far from eye horizon geometry sits this frame, given far clip distance.
  ##   Infinitely far sits near renderer's outer depth limit at any orbit distance.
  distance_far * FRACTION_HORIZON


func alphaGridFade*(radius, radius_fade_start, radius_end: float): float =
  ## Give grid's alpha, fading from full at `radius_fade_start` to none at `radius_end`.
  ##   Past fade start grid cells crowd into few pixels under perspective.
  ##     Fading them trades aliasing noise for clean horizon.
  ##   `radius` is distance from eye, bounds from `fogFurnitureFor`.
  ##     One schedule for all furniture (grid, axes), so reference ends
  ##     at one horizon.
  ##   Reference fog half of ribbon's fragment shader is held to.
  ##     Same fog runs once in GLSL, in `shaders.SOURCE_FRAGMENT_RIBBON`.
  ##       Both front-ends compile it.
  ##       Change to either is not finished until other is checked.
  ##     Runs per fragment there against interpolated world position.
  ##       It is exact where per-piece sampling was piecewise-linear.
  1.0 - clamp((radius - radius_fade_start) / (radius_end - radius_fade_start), 0.0, 1.0)


func radiusFogGoneFor*(extent: float): float = FRACTION_GRID_FADE_END * extent
  ## Solve where world furniture has faded wholly, as distance from eye; see `fogFurnitureFor`.


func radiusFogFullFor*(extent: float): float =
  ## Solve where world furniture's fog begins, as distance from eye; see `fogFurnitureFor`.
  ##   Inner radius is held as ratio of outer, so two keep same proportion at any reach.
  radiusFogGoneFor(extent) * (FRACTION_GRID_FADE_START / FRACTION_GRID_FADE_END)


func fogFurnitureFor*(extent: float): tuple[radius_full, radius_gone: float] =
  ## Solve where world furniture's fog begins and ends, as distances from eye.
  ##   Grid line or axis holds full strength within `radius_full` and has faded by `radius_gone`.
  ##     There `addGrid` and `addAxes` cut geometry off.
  ##   Fog rather than halo about world origin.
  ##     Halo made origin place reader may not leave: pan hundred units away and ground
  ##     was gone. Measured from eye so what is near reader is solid whichever way they
  ##     look.
  ##   Uncapped: outer radius stopping at `CELLS_GRID_HALF_MAX` cells left camera far out
  ##   in black void, axes included.
  ##     Line count is bounded by `sizeCellGridFor` stepping *cell* instead.
  ##   Each radius has reader of its own below, which frame calls several times.
  ##     Tuple returned is copy on JS backend (read in emitted JS).
  (radius_full: radiusFogFullFor(extent), radius_gone: radiusFogGoneFor(extent))


func sizeCellGridFor*(radius_ground: float): float =
  ## Choose lattice's cell size for disc fog leaves on its plane, of `radius_ground`.
  ##   `SIZE_CELL_GRID` wherever that lays no more than `CELLS_GRID_HALF_MAX` cells across radius.
  ##   Ten times it for every further factor of ten needed.
  ##   Stepping cell, which `SIZE_CELL_GRID` argues against, and argument holds where
  ##   made.
  ##     Answered here is case that rule left with nothing.
  ##       That is reach past which fixed cell lays tens of thousands of lines.
  ##       Choice there is stepped cell or no lattice.
  ##   Decades, so coarser grid's lines are finer grid's lines: step coarsens without
  ##   moving anything. 1-2-5 sequence does not nest.
  ##   First step at 1,200 units of lattice reach, about orbit distance 316.
  ##     That is far past anything reader reads distances off.
  ##   `SIZE_CELL_GRID` itself for disc of no radius.
  let radius_cells = float(CELLS_GRID_HALF_MAX) * SIZE_CELL_GRID
  if radius_ground <= radius_cells: return SIZE_CELL_GRID
  SIZE_CELL_GRID * pow(10.0, ceil(log10(radius_ground / radius_cells)))


func extentFurnitureFor*(distance_scaled: float): float =
  ## Compute how far lattices and world axes reach this frame.
  ##   Given far clip's scaled half, `FACTOR_CLIP_FAR` orbit distances, not far clip itself.
  ##     Far clip also reaches scene's farthest object.
  ##     Scene reaching millions of units pushed grid's cell to hundred thousand.
  ##       That left no line under any camera inside it.
  ##   Twenty orbit distances reads as extending indefinitely at every zoom.
  ##     Cell follows reader.
  ##   Lines and horizon still reach far clip; see `radiusHorizonFor`.
  distance_scaled * FRACTION_FURNITURE



#[ Palette ]#

func axisTinted(base: Rgba): Rgba =
  ## Tint one full-strength axis hue down into reference mark it should read as.
  ##   Blends toward luminance-grey by `MUTE_AXIS_TOWARD_GREY`.
  ##     Blend uses `muted()`'s 0.299/0.587/0.114 weights.
  ##   Then scales by `SCALE_AXIS_LUMINANCE`.
  ##   Alpha untouched: permanent palette entry, not per-frame dim.
  ##   Evaluated at compile time into table below, so axes *are* what constants say.
  let grey = 0.299 * base.red + 0.587 * base.green + 0.114 * base.blue

  func softened(channel: float32): float32 =
    ## Blend `channel` toward luminance-grey, then scale it by `SCALE_AXIS_LUMINANCE`.
    SCALE_AXIS_LUMINANCE*((1.0'f32 - MUTE_AXIS_TOWARD_GREY) * channel +
      MUTE_AXIS_TOWARD_GREY * grey)

  Rgba(
    red: softened(base.red),
    green: softened(base.green),
    blue: softened(base.blue),
    alpha: base.alpha,
  )


const LUT_RGBA_BY_INK: array[Ink, Rgba] = [
  Ink.Backdrop: Rgba(red: 0.063, green: 0.075, blue: 0.102, alpha: 1.0),
  # Soften standard convention at full strength through `axisTinted`.
  #   Hue says which axis; softening keeps it from saying drawn object.
  Ink.AxisX: axisTinted(Rgba(red: 0.85, green: 0.22, blue: 0.22, alpha: 1.0)),
  Ink.AxisY: axisTinted(Rgba(red: 0.26, green: 0.80, blue: 0.26, alpha: 1.0)),
  # Lean z axis 2.6 degrees of hue from standard blue toward violet, at same lightness and chroma.
  #   `Cobalt` then clears it by 20.4 degrees, floor 2; at standard blue it reads 17.0.
  #   Cost: tinted axis moves 0.4 to typical vision and 0.5 under tritanopia, on scale of floors.
  #     CSS Color 4 calls step of 2 noticeable.
  Ink.AxisZ: axisTinted(Rgba(red: 0.274, green: 0.412, blue: 0.900, alpha: 1.0)),
  Ink.Grid: Rgba(red: 0.180, green: 0.204, blue: 0.259, alpha: 1.0),
  Ink.Guide: Rgba(red: 0.286, green: 0.322, blue: 0.400, alpha: 1.0),
  Ink.Outline: Rgba(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
  Ink.Invalid: Rgba(red: 0.612, green: 0.000, blue: 0.722, alpha: 1.0),
  Ink.Rose: Rgba(red: 0.690, green: 0.090, blue: 0.373, alpha: 1.0),
  Ink.Copper: Rgba(red: 0.812, green: 0.451, blue: 0.275, alpha: 1.0),
  Ink.Olive: Rgba(red: 0.341, green: 0.431, blue: 0.000, alpha: 1.0),
  Ink.Jade: Rgba(red: 0.133, green: 0.655, blue: 0.478, alpha: 1.0),
  Ink.Cobalt: Rgba(red: 0.357, green: 0.565, blue: 0.780, alpha: 1.0),
]  ## Map palette index to colour: five assignable hues, magenta `Invalid` held out of run.
  ##   Held to floors record states by `test_mesh.nim`, which reads this table itself:
  ##   typical vision, red-green deficiency, tritanopia, and every hue against `Invalid`
  ##   and each axis.
  ##     One declared exception, `Jade`/`Cobalt` under tritanopia, argued in record.
  ##   Every assignable hue is held clear of `Invalid`.
  ##     Fine as categorical peer is not fine once magenta means wrong.
  ##     Blue and magenta converge under deuteranopia.
  ##   Do not fill remaining arc back to eight.
  ##     Seven-hue set measured two greens indistinguishable under deficiency.
  ##   Five is what fits honestly.


const  #  Count inks, and name where categorical run begins.
  COUNT_INK* = ord(Ink.high) + 1  ## Count inks palette holds, structural and categorical alike.

  INK_CATEGORICAL_FIRST* = Ink.Rose
    ## Name where categorical run begins.
    ##   Everything before it is structural.
    ##     Offering one as object's colour would let object wear backdrop, world axis or outline.

  COUNT_INK_CATEGORICAL* = ord(Ink.high) - ord(INK_CATEGORICAL_FIRST) + 1
    ## Count inks colour picker may offer.
    ##   Callers walk run as one contiguous block, so `Ink`'s declaration order is load-bearing.
    ##     Every categorical ink follows every structural one.
    ##     `static` assertion below enforces it.

static:
  doAssert COUNT_INK_CATEGORICAL == 5,
    &"Categorical inks must stay one contiguous run of five ending at Ink.high, " &
    &"or a colour picker offers a different run; got `{COUNT_INK_CATEGORICAL}`."


func inkCategorical*(index: int): Ink = Ink(ord(INK_CATEGORICAL_FIRST) + index)
  ## Read ink at position within categorical run.


func categoricalIndex*(ink: Ink): int = ord(ink) - ord(INK_CATEGORICAL_FIRST)
  ## Read ink's position within categorical run. Negative for structural ink.


when defined(js):
  template colour*(ink: Ink): Rgba =
    ## Read colour of ink, in place in its table.
    ##   Template on JS backend, as `scene.geometryAt` is: `lent` func there builds its default.
    ##     Default is fresh `Rgba` for each call; frame reads about one for each object drawn.
    ##   Table is `const`, so write through it fails to compile with no `block`.
    ##     JS hands slot on uncopied, and `let` of it aliases (read in JS).
    LUT_RGBA_BY_INK[ink]
else:
  func colour*(ink: Ink): lent Rgba = LUT_RGBA_BY_INK[ink]
    ## Read colour of ink.
    ##   Borrowed, not returned by value: `lent` on C backend is pointer, and builds nothing.


func setTo*(tint: var Rgba, source: Rgba) =
  ## Write `source`'s channels into `tint`, one by one; see `euclid.setTo`.
  tint.red = source.red
  tint.green = source.green
  tint.blue = source.blue
  tint.alpha = source.alpha


when defined(js):
  template fade*(base: Rgba, opacity: float32): Rgba =
    ## Rewrite colour's opacity, leaving its hue alone.
    ##   Template on JS backend: func returning `Rgba` copies it there, once for each object drawn.
    ##     `let` of constructor it expands to binds it uncopied (read in JS).
    ##   `base` is read three times, so caller hands name or slot, never call.
    ##   Parameter is not `alpha`: template would put it in place of field name too.
    Rgba(red: base.red, green: base.green, blue: base.blue, alpha: opacity)
else:
  func fade*(base: Rgba, opacity: float32): Rgba =
    ## Rewrite colour's opacity, leaving its hue alone.
    Rgba(red: base.red, green: base.green, blue: base.blue, alpha: opacity)


func muted*(base: Rgba): Rgba =
  ## Blend colour partway toward own grayscale, cutting opacity to `FRACTION_DIMMED_ALPHA`.
  ##   For constructed object not in focus: shown as context rather than hidden.
  ##   Blended toward own luminance, not replaced by `Ink.Grid.colour`.
  ##     Fading every hue to one grey made muted line indistinguishable from grid and lost identity.
  let luminance = 0.299'f32 * base.red + 0.587'f32 * base.green + 0.114'f32 * base.blue
  Rgba(
    red: base.red + (luminance - base.red) * MUTE_DESATURATION,
    green: base.green + (luminance - base.green) * MUTE_DESATURATION,
    blue: base.blue + (luminance - base.blue) * MUTE_DESATURATION,
    alpha: base.alpha * FRACTION_DIMMED_ALPHA,
  )



#[ Appear Animation ]#

func easeOutCubic*(t: float): float =
  ## Ease progress toward 1, quickly at first then settling, for materialising feel.
  let u = 1.0 - clamp(t, 0.0, 1.0)
  1.0 - u * u * u


func animationProgress*(now, born: float): float =
  ## Report how much of appear animation object born at `born` has completed by `now`.
  ##   Clamped and eased, so caller may pass any `now - born` and always get value to
  ##   scale or fade by.
  easeOutCubic((now - born) / ANIMATION_SECONDS)



#[ Vertex Assembly ]#

const MARK_OVERLAY_NONE = MarkOverlay(0)
  ## Hold mark of mesh nothing asked to be drawn over.


func initMarkOverlay(index: int): MarkOverlay = MarkOverlay(index + 1)
  ## Mark overlay run as beginning at `index`.


func isSome*(mark: MarkOverlay): bool = int(mark) > 0
  ## Report whether overlay run was marked.


func isNone*(mark: MarkOverlay): bool = int(mark) == 0
  ## Report whether no overlay run was marked.


func get*(mark: MarkOverlay): int =
  ## Read index overlay run begins at.
  ##   Fails at once where none was marked, as `Option.get` does.
  doAssert mark.isSome, "Overlay index must be read off mark that was set; got none."
  int(mark) - 1


func clearMeshes*(meshes: var Meshes) =
  ## Drop every vertex and record assembled so far, so frame may be rebuilt from scratch.
  meshes.points.count_vertices = 0
  meshes.points.index_overlay = MARK_OVERLAY_NONE
  meshes.ribbons.count = 0
  meshes.ribbons.index_overlay = MARK_OVERLAY_NONE
  meshes.discs.count = 0
  meshes.rings.count = 0
  meshes.rings.index_overlay = MARK_OVERLAY_NONE
  meshes.domes.count = 0
  meshes.veils.count = 0
  meshes.veils.index_overlay = MARK_OVERLAY_NONE


func markOverlay*(meshes: var Meshes) =
  ## Say that everything appended from here on is drawn over what came before.
  ##   Called once, between ordinary objects and selected ones.
  ##   Calling twice moves boundary rather than adding second one.
  ##     Assembly order decides what is over what.
  meshes.points.index_overlay = initMarkOverlay(meshes.points.count_vertices)
  meshes.ribbons.index_overlay = initMarkOverlay(meshes.ribbons.count)
  meshes.rings.index_overlay = initMarkOverlay(meshes.rings.count)
  meshes.veils.index_overlay = initMarkOverlay(meshes.veils.count)


func addMarker*(meshes: var Meshes, at: Position, radius: float, tint: Rgba, alpha: float32) =
  ## Append point marking single position at `radius`, in `tint`'s hue at `alpha`.
  ##   Shaded as sphere lit from world's up by shaders; see `FRACTION_AMBIENT_SHADE`.
  ##   Alpha apart from tint so caller fading point need not build faded `Rgba` first.
  ##     `fade` per point was two allocations and copy, once per point per frame.
  ##   `radius` is world units; shader floors it at `DIAMETER_POINT_LEAST` on screen.
  let count = meshes.points.count_vertices
  doAssert count < VERTICES_MAX,
    &"Mesh holds at most {VERTICES_MAX} vertices, raise `--define:visualiser.vertices_max`; " &
    &"got `{count}`."
  # Write fields in place.
  #   `Vertex` literal assigned here was deep copy per point on JS backend (Art. VII.1).
  template vertex: untyped = meshes.points.vertices[count]
  vertex.x = float32(at.x)
  vertex.y = float32(at.y)
  vertex.z = float32(at.z)
  vertex.radius = float32(radius)
  vertex.red = tint.red
  vertex.green = tint.green
  vertex.blue = tint.blue
  vertex.alpha = alpha
  meshes.points.count_vertices = count + 1


func steppedFrom(near, far: Position; fraction: float): Position =
  ## Place point `fraction` of way from `near` to `far`, stepping from end it stands nearer.
  ##   Step from far end is difference of two places decades apart where end is horizon's.
  ##     `float32` cancels that difference; see `expandRibbon`.
  if fraction < 0.5: near + fraction * (far - near) else: far + (fraction - 1.0) * (far - near)


func blend*(first, second: Rgba; fraction: float): Rgba =
  ## Read colour fraction of way between two tints.
  ##   For ribbon end that near clip has moved, and for control whose colours fade (`panel.nim`).
  ##   At module scope rather than nested in `addSegment`.
  ##     JS backend materialises nested routine on every call of its parent.
  ##       That is thousands of times per frame.
  let (a, b) = (1.0 - fraction, fraction)
  Rgba(
    red: float32(a * float(first.red) + b * float(second.red)),
    green: float32(a * float(first.green) + b * float(second.green)),
    blue: float32(a * float(first.blue) + b * float(second.blue)),
    alpha: float32(a * float(first.alpha) + b * float(second.alpha)),
  )


func directionAcross*(tail, head, eye: Position): Option[Direction] =
  ## Resolve which way to step off segment so its two edges land either side on screen.
  ##   Perpendicular to segment and to sight ray reaching it: cross product of two edges
  ##   leaving `tail`.
  ##   Picture's quantity, not geometry's.
  ##     Join `directionNormal(tail ∧ head ∧ eye)` ran per segment per moving frame.
  ##       It walked 16x16 coefficient pairs through `nimCopy` on JS backend.
  ##     Suite holds this cross equal to that join, sign included.
  ##   None where eye lies on segment's line, or segment has no length.
  ##     Judged in world units, scale one, as tests of `expandRibbon` are.
  ##       Segment's size is picture's, records about view origin, never geometry's own.
  normalize(cross(head - tail, eye - tail), scale = 1.0)


func expandRibbon*(record: RibbonRecord, scale: DrawScale): array[6, Vertex] =
  ## Expand one ribbon record into six vertices shader will make of it.
  ##   Reference implementation of ribbon vertex shader; nothing else runs it.
  ##     Same arithmetic runs in GLSL in `shaders.SOURCE_VERTEX_RIBBON`.
  ##       And in `shaders.SOURCE_VERTEX_RING` for rim, whose body copies ribbon's.
  ##       Both front-ends compile it.
  ##       Change to either is not finished until other is checked.
  ##     Suite holds this against algebra, so chain runs shader ≡ this ≡ algebra.
  ##       Near clip is held equal to `clipToEyeSide`.
  ##       Across is held equal to join through `directionAcross`.
  ##   Quad rather than `GL_LINES` because line width is *hint* both pivots may ignore.
  ##   Each end is offset by half width of *its own* world-per-pixel.
  ##     So ribbon narrows with distance as line does.
  ##     Two parallel lines keep shared vanishing point.
  ##   Clipped to near plane first.
  ##     World offset proportional to depth gives constant screen width only on one condition.
  ##       Quad's edges must interpolate depth linear along segment.
  ##       That is false once one end stands behind eye.
  ##       Unclipped world axis drew twenty pixels wide near origin.
  ##     Crossing is stepped from end it stands nearer, never from end cut away.
  ##       Line reaches its vanishing point half million units out.
  ##       So step from far end is difference of two places decades apart.
  ##         `float32` cancels it to whole units at plane whose own pixel spans billionths.
  ##   Then cut to guard pyramid, `FACTOR_GUARD` half-views wide, for reason that constant
  ##   gives.
  ##   Three kinds of segment come back as six coincident zero-alpha vertices.
  ##     Segment entirely behind eye, one eye stands on, and one wholly outside guard pyramid.
  ##     Those six vertices are quad rasterising nothing, as shader leaves it.
  let
    tail = Position(x: record.tail_x, y: record.tail_y, z: record.tail_z)
    head = Position(x: record.head_x, y: record.head_y, z: record.head_z)
    tint_tail = Rgba(red: record.tail_red, green: record.tail_green,
      blue: record.tail_blue, alpha: record.tail_alpha)
    tint_head = Rgba(red: record.head_red, green: record.head_green,
      blue: record.head_blue, alpha: record.head_alpha)
    depth_tail = dot(tail - scale.eye, scale.forward)
    depth_head = dot(head - scale.eye, scale.forward)
    across = directionAcross(tail, head, scale.eye)
  if (depth_tail < scale.depthNear and depth_head < scale.depthNear) or across.isNone:
    return

  var
    (near, far) = (tail, head)
    (tint_near, tint_far) = (tint_tail, tint_head)
  if min(depth_tail, depth_head) < scale.depthNear:
    let
      toward_head = (scale.depthNear - depth_tail) / (depth_head - depth_tail)
      crossing =
        if toward_head < 0.5: tail + toward_head * (head - tail)
        else: head + (toward_head - 1.0) * (head - tail)
      tint_crossing = blend(tint_tail, tint_head, toward_head)
    if depth_tail < scale.depthNear:
      (near, tint_near) = (crossing, tint_crossing)
    else:
      (far, tint_far) = (crossing, tint_crossing)

  # Cut to guard pyramid, stepping each cut from end it stands nearer, as near crossing is.
  let
    slope = FACTOR_GUARD * scale.tangentHalfView
    (off_near, off_far) = (near - scale.eye, far - scale.eye)
  var (fraction_in, fraction_out) = (0.0, 1.0)
  for normal in [
    slope * scale.forward + -scale.axis_right, slope * scale.forward + scale.axis_right,
    slope * scale.forward + -scale.axis_up, slope * scale.forward + scale.axis_up,
  ]:
    let (room_near, room_far) = (dot(off_near, normal), dot(off_far, normal))
    if room_near < 0.0 and room_far < 0.0: return
    if room_near < 0.0: fraction_in = max(fraction_in, room_near / (room_near - room_far))
    elif room_far < 0.0: fraction_out = min(fraction_out, room_near / (room_near - room_far))
  if fraction_in >= fraction_out: return
  (near, far) = (steppedFrom(near, far, fraction_in), steppedFrom(near, far, fraction_out))
  (tint_near, tint_far) = (
    blend(tint_near, tint_far, fraction_in), blend(tint_near, tint_far, fraction_out)
  )

  let
    offset_near = 0.5 * float(record.width) * worldPerPixelAt(near, scale) * across.get
    offset_far = 0.5 * float(record.width) * worldPerPixelAt(far, scale) * across.get
    corners = [
      near - offset_near, far - offset_far, far + offset_far, near + offset_near,
    ]
    tints = [tint_near, tint_far, tint_far, tint_near]
  for i, index in [0, 1, 2, 0, 2, 3]:
    result[i] = Vertex(
      x: float32(corners[index].x),
      y: float32(corners[index].y),
      z: float32(corners[index].z),
      red: tints[index].red,
      green: tints[index].green,
      blue: tints[index].blue,
      alpha: tints[index].alpha,
    )


func addRibbon*(
  meshes: var Meshes;
  tail, head: Position;
  tint_tail, tint_head: Rgba;
  width: float32;
  is_fogged = false;
) =
  ## Append one line segment as ribbon record, for vertex shader to widen.
  ##   No camera needed: near clip, across direction and screen-constant width all moved
  ##   to GPU (see `expandRibbon`).
  ##   `is_fogged` says whether fragment shader also fades record by distance from eye
  ##   (see `RibbonRecord.fog`).
  ##   Emit half of boundary is sixteen-float copy.
  let count = meshes.ribbons.count
  doAssert count < RIBBONS_MAX,
    &"Frame holds at most {RIBBONS_MAX} ribbons, raise `--define:visualiser.ribbons_max`; " &
    &"got `{count}`."
  # Write record field by field: `RibbonRecord` built and assigned is copy on JS backend.
  #   Copy is one call for record and one for each of its sixteen fields.
  template record: untyped = meshes.ribbons.records[count]
    ## Name free slot of ribbon records, so each field writes in place.
  record.tail_x = float32(tail.x)
  record.tail_y = float32(tail.y)
  record.tail_z = float32(tail.z)
  record.head_x = float32(head.x)
  record.head_y = float32(head.y)
  record.head_z = float32(head.z)
  record.width = width
  record.fog = (if is_fogged: 1.0'f32 else: 0.0'f32)
  record.tail_red = tint_tail.red
  record.tail_green = tint_tail.green
  record.tail_blue = tint_tail.blue
  record.tail_alpha = tint_tail.alpha
  record.head_red = tint_head.red
  record.head_green = tint_head.green
  record.head_blue = tint_head.blue
  record.head_alpha = tint_head.alpha
  meshes.ribbons.count = count + 1


func addRibbonPieces*(
  meshes: var Meshes, pieces: openArray[RibbonPiece], width: float32, is_fogged = false
) =
  ## Append every assembled piece as ribbon record.
  ##   Emit half of seam: no multivector is named here, and none can be.
  for piece in pieces:
    meshes.addRibbon(piece.tail, piece.head, piece.tint_tail, piece.tint_head, width, is_fogged)


func addSegment*(meshes: var Meshes; tail, head: Position; tint: Rgba; width: float32) =
  ## Append ribbon of one tint end to end.
  meshes.addRibbon(tail, head, tint, tint, width)


let UNIT_CIRCLE_RIM* = unitRing[SEGMENTS_CIRCLE_HORIZON+1](SEGMENTS_CIRCLE_HORIZON)
  ## Hold rim's fixed ring of angles, resolved once at start-up by `euclid.unitRing`.
  ##   One boundary past wrap rather than reuse of first entry.
  ##     So closing segment ends on value `cos(2*PI)` takes, hair off `cos(0)`'s.
  ##   Exported for other walkers of same ring.
  ##     They are horizon line's great circle (through `addRing`) and `picking`'s sampling of it.
  ##     Sampling must step very angles drawn one does.


proc ribbonOfRing*(record: RingRecord, segment: int): RibbonRecord =
  ## Report ribbon one segment of ring *is*: one place ring becomes line.
  ##   Ring is closed walk of `SEGMENTS_CIRCLE_HORIZON` segments.
  ##     They go around circle its centre and arms describe.
  ##     Each is ordinary ribbon of ring's tint and width.
  ##   Stating it as derivation keeps ring shader honest.
  ##     `expandRingVertex` is `expandRibbon` of this.
  ##       So build has exactly one screen-space widening.
  ##   `proc` rather than `func` only because it reads `UNIT_CIRCLE_RIM`, which
  ##   `strictFuncs` counts as effect.
  let
    centre = Position(x: record.centre_x, y: record.centre_y, z: record.centre_z)
    arm_first = Direction(x: record.arm_first_x, y: record.arm_first_y, z: record.arm_first_z)
    arm_second = Direction(x: record.arm_second_x, y: record.arm_second_y, z: record.arm_second_z)
    at_tail = UNIT_CIRCLE_RIM[segment]
    at_head = UNIT_CIRCLE_RIM[segment+1]
    tail = onCircleAt(centre, arm_first, arm_second, at_tail.cos_angle, at_tail.sin_angle)
    head = onCircleAt(centre, arm_first, arm_second, at_head.cos_angle, at_head.sin_angle)
  RibbonRecord(
    tail_x: float32(tail.x),
    tail_y: float32(tail.y),
    tail_z: float32(tail.z),
    head_x: float32(head.x),
    head_y: float32(head.y),
    head_z: float32(head.z),
    width: record.width,
    fog: 0.0,
    tail_red: record.red,
    tail_green: record.green,
    tail_blue: record.blue,
    tail_alpha: record.alpha,
    head_red: record.red,
    head_green: record.green,
    head_blue: record.blue,
    head_alpha: record.alpha,
  )


proc expandRingVertex*(record: RingRecord, segment: int, scale: DrawScale): array[6, Vertex] =
  ## Expand one segment of ring into six vertices shader will make of it.
  ##   Reference implementation of ring vertex shader; nothing else runs it.
  ##     Same arithmetic runs in GLSL in `shaders.SOURCE_VERTEX_RING`.
  ##       Rule `expandRibbon` states holds it.
  ##   `expandRibbon` of `ribbonOfRing`, and nothing more: ring adds *where* segment is,
  ##   nothing to how line is widened.
  expandRibbon(ribbonOfRing(record, segment), scale)


func addRing*(
  meshes: var Meshes;
  centre: Position;
  axis_first, axis_second: Direction;
  radius: float;
  tint: Rgba;
  width: float;
) =
  ## Append one plane's rim as single record: circle `addDisc` fills, outlined.
  ##   Arms arrive already scaled by radius, as `addDisc`'s do.
  doAssert meshes.rings.count < RINGS_MAX,
    &"Ring storage holds {RINGS_MAX} records, raise `--define:visualiser.rings_max`; got " &
    &"`{meshes.rings.count}`."
  let
    arm_first = radius * axis_first
    arm_second = radius * axis_second

  template record: untyped = meshes.rings.records[meshes.rings.count]
    ## Name free slot of ring records, so each field writes in place.

  # Write fields in place.
  #   `RingRecord` constructor assigned to slot is deep copy per plane per frame on JS backend
  #   (read in emitted JS). Every field written, so slot keeps nothing of record before.
  record.centre_x = float32(centre.x)
  record.centre_y = float32(centre.y)
  record.centre_z = float32(centre.z)
  record.arm_first_x = float32(arm_first.x)
  record.arm_first_y = float32(arm_first.y)
  record.arm_first_z = float32(arm_first.z)
  record.arm_second_x = float32(arm_second.x)
  record.arm_second_y = float32(arm_second.y)
  record.arm_second_z = float32(arm_second.z)
  record.red = float32(tint.red)
  record.green = float32(tint.green)
  record.blue = float32(tint.blue)
  record.alpha = float32(tint.alpha)
  record.width = float32(width)
  inc meshes.rings.count


const TANGENT_BOUND = 1.0e6
  ## Stand in for tangent past quarter turn in `viewBoxOfDisc`.
  ##   Limb past quarter turn closes that whole side of view.
  ##   Any bound beyond view's edge is clamped to it, so magnitude only has to exceed one.


func tanBounded(angle: float): float =
  ## Compute tangent of `angle`, bounded past quarter turn either way; see `TANGENT_BOUND`.
  if angle >= 0.5 * PI: return TANGENT_BOUND
  if angle <= -0.5 * PI: return -TANGENT_BOUND
  tan(angle)


const  #  Bound lead and margin of disc's box about its rim.
  FACTOR_RIM_AHEAD = 1.001
    ## Lead centre's depth needs over rim's depth swing for `viewBoxOfDisc` to bound rim.
    ##   Swing is how far rim's depth runs either side of centre's.
    ##     So rim's nearest point then leads eye by thousandth of swing.
    ##   Nearer, rim's picture runs toward infinity.
    ##     Closed form's `float32` rounding grows as lead shrinks.
    ##   Measured by `float32` emulation over 1.5 million views.
    ##     Under 1e-4 of half extent at thousandth, 2.3e-3 at hundred-thousandth.
  MARGIN_BOX_RIM = 2.0e-3
    ## Pad rim's bound keeps past its picture each way, in turned view's half extents.
    ##   Twenty times worst `float32` rounding measured at `FACTOR_RIM_AHEAD`, and 0.9 px of
    ##   900 px tall view.


func viewBoxOfDisc*(
  record: DiscRecord;
  eye: Position;
  axis_right, axis_up, forward: Direction;
  tangent_half_view, aspect: float;
): DiscBox =
  ## Bound disc's picture on view turned to its plane, and stop it at plane's vanishing line.
  ##   Reference disc's vertex shader is held to, as `expandRibbon` is.
  ##     Shader is `shaders.SOURCE_VERTEX_DISC`, which both front-ends compile.
  ##     Change to either is not finished until other is checked.
  ##   View is turned about sight axis until plane's normal, as view sees it, points up.
  ##     Vanishing line, where sight ray runs along plane, then runs across turned view.
  ##       Every ray meeting plane in front of eye stands above it.
  ##     Unturned where normal lies along sight, since line then stands nowhere on view.
  ##     Turned view's half extents bound view's own, so `-1 .. 1` each way holds whole view.
  ##   Box of disc's bounding sphere, radius being arm's length.
  ##   Each turned axis is bounded by sphere's limb in that axis's plane with sight axis.
  ##     Bound is centre's bearing plus and minus half-angle sphere subtends.
  ##       Its tangent is bounded past quarter turn.
  ##       It is taken over turned view's half extent, clamped to it.
  ##   Whole turned view where eye stands within radius of centre in either plane.
  ##     Sphere then holds eye.
  ##   Empty box where sphere stands behind eye.
  ##   Box then tightens to rim's own picture where whole rim stands in front of eye.
  ##     That holds where centre's depth passes `FACTOR_RIM_AHEAD` times rim's depth swing.
  ##     Disc then stands ahead too, and its picture is convex hull of rim's.
  ##       So rim's extremes along each turned axis bound disc.
  ##       They are roots of one quadratic, padded by `MARGIN_BOX_RIM`.
  ##     Sphere's box at opening stance spans 50 degrees of view's height, ground's disc 21.
  ##     Elsewhere sphere's box stands, since rim reaching behind eye has picture without
  ##     bound.
  ##   Box's floor then rises to vanishing line.
  ##     No ray below it meets plane in front of eye, so clip is exact.
  ##     Every fragment it removes was cast and discarded.
  ##     Empty box where eye stands in plane, or where whole view looks past line.
  ##   Not fan of corners on plane itself: clipper's sliver of corner behind eye grazes to nothing.
  ##   Box is filled by fragment stage casting its own ray, `hitDiscAlong`, exact at any grazing
  ##   angle.

  func slopesOnRim(offset, depth: float; arms, swings: (float, float)): (float, float) =
    ## Find least and most slope, lateral over depth, rim's picture reaches along one axis.
    ##   Rim stands `offset + arms·(cos, sin)` along axis, and `depth + swings·(cos, sin)` deep.
    ##   Slope `t` is extreme where its line touches rim, `(offset - t*depth)²` being
    ##   `|arms - t*swings|²`: `a*t² - 2*b*t + c = 0`.
    ##   `a` is nearest rim depth times farthest, positive while whole rim stands ahead.
    ##     So least root takes minus.
    ##   Discriminant is floored at zero against rounding alone.
    let
      a = depth * depth - swings[0] * swings[0] - swings[1] * swings[1]
      b = offset * depth - arms[0] * swings[0] - arms[1] * swings[1]
      c = offset * offset - arms[0] * arms[0] - arms[1] * arms[1]
      root = sqrt(max(b * b - a * c, 0.0))
    ((b - root) / a, (b + root) / a)

  # Turn view so plane's normal, signed toward eye's side of plane, points up on it.
  let
    arm_first = Direction(
      x: float(record.arm_first_x),
      y: float(record.arm_first_y),
      z: float(record.arm_first_z),
    )
    arm_second = Direction(
      x: float(record.arm_second_x),
      y: float(record.arm_second_y),
      z: float(record.arm_second_z),
    )
    to_centre = Direction(
      x: float(record.centre_x) - eye.x,
      y: float(record.centre_y) - eye.y,
      z: float(record.centre_z) - eye.z,
    )
    normal = cross(arm_first, arm_second)
    radius = norm(arm_first)
    distance = dot(to_centre, normal)
    side = (if distance > 0.0: 1.0 elif distance < 0.0: -1.0 else: 0.0)
    lateral = (side * dot(normal, axis_right), side * dot(normal, axis_up))
    reach_lateral = hypot(lateral[0], lateral[1])
    turn_up =
      if reach_lateral > 0.0: (lateral[0] / reach_lateral, lateral[1] / reach_lateral)
      else: (0.0, 1.0)
    turn_across = (turn_up[1], -turn_up[0])
    wide = tangent_half_view * aspect
    tall = tangent_half_view
    extent = (
      abs(turn_across[0]) * wide + abs(turn_across[1]) * tall,
      abs(turn_up[0]) * wide + abs(turn_up[1]) * tall,
    )
  result.step_across = (turn_across[0] * extent[0] / wide, turn_across[1] * extent[0] / tall)
  result.step_up = (turn_up[0] * extent[1] / wide, turn_up[1] * extent[1] / tall)

  # Bound sphere's picture along each turned axis.
  let
    right_turned = turn_across[0] * axis_right + turn_across[1] * axis_up
    up_turned = turn_up[0] * axis_right + turn_up[1] * axis_up
    across = dot(to_centre, right_turned)
    rise = dot(to_centre, up_turned)
    depth = dot(to_centre, forward)
    reach_across = hypot(across, depth)
    reach_up = hypot(rise, depth)
  if min(reach_across, reach_up) <= radius:
    result.corner_min = (-1.0, -1.0)
    result.corner_max = (1.0, 1.0)
  else:
    let
      bearing_across = arctan2(across, depth)
      spread_across = arcsin(radius / reach_across)
      bearing_up = arctan2(rise, depth)
      spread_up = arcsin(radius / reach_up)
    result.corner_min = (
      clamp(tanBounded(bearing_across - spread_across) / extent[0], -1.0, 1.0),
      clamp(tanBounded(bearing_up - spread_up) / extent[1], -1.0, 1.0),
    )
    result.corner_max = (
      clamp(tanBounded(bearing_across + spread_across) / extent[0], -1.0, 1.0),
      clamp(tanBounded(bearing_up + spread_up) / extent[1], -1.0, 1.0),
    )

  # Tighten box to rim's own picture, padded, where whole rim stands in front of eye.
  let swings = (dot(arm_first, forward), dot(arm_second, forward))
  if depth > FACTOR_RIM_AHEAD * hypot(swings[0], swings[1]):
    let
      (least_across, most_across) = slopesOnRim(
        across,
        depth,
        (dot(arm_first, right_turned), dot(arm_second, right_turned)),
        swings,
      )
      (least_up, most_up) = slopesOnRim(
        rise,
        depth,
        (dot(arm_first, up_turned), dot(arm_second, up_turned)),
        swings,
      )
    result.corner_min = (
      max(result.corner_min[0], clamp(least_across / extent[0] - MARGIN_BOX_RIM, -1.0, 1.0)),
      max(result.corner_min[1], clamp(least_up / extent[1] - MARGIN_BOX_RIM, -1.0, 1.0)),
    )
    result.corner_max = (
      min(result.corner_max[0], clamp(most_across / extent[0] + MARGIN_BOX_RIM, -1.0, 1.0)),
      min(result.corner_max[1], clamp(most_up / extent[1] + MARGIN_BOX_RIM, -1.0, 1.0)),
    )

  # Raise floor to vanishing line, or past view where none crosses it.
  #   Two either way is past view; bound keeps shaders' `float` finite at near-zero reach.
  let
    facing = side * dot(normal, forward)
    line_vanishing =
      if reach_lateral > 0.0: clamp(-facing / (reach_lateral * extent[1]), -2.0, 2.0)
      elif facing > 0.0: -2.0
      else: 2.0
  result.corner_min[1] = min(max(result.corner_min[1], line_vanishing), result.corner_max[1])


func expandDiscCorner*(box: DiscBox; corner_across, corner_up: float): (float, float) =
  ## Place one static corner on box `viewBoxOfDisc` gave, in view fractions.
  ##   Box's middle plus corner, -1 or 1 each way, scaled by box's half extents.
  ##     Then turned back by box's steps.
  ##     So quad of `discCorners` covers box exactly, and nothing past it.
  ##   Reference disc's vertex shader is held to, as `viewBoxOfDisc` is.
  ##     Shader is `shaders.SOURCE_VERTEX_DISC`, which both front-ends compile.
  ##     Change to either is not finished until other is checked.
  let turned = (
    0.5 * (box.corner_min[0] + box.corner_max[0]) +
    0.5 * corner_across * (box.corner_max[0] - box.corner_min[0]),
    0.5 * (box.corner_min[1] + box.corner_max[1]) +
    0.5 * corner_up * (box.corner_max[1] - box.corner_min[1]),
  )
  (
    turned[0] * box.step_across[0] + turned[1] * box.step_up[0],
    turned[0] * box.step_across[1] + turned[1] * box.step_up[1],
  )


func rayThroughView*(
  view_x, view_y: float; axis_right, axis_up, forward: Direction; tangent_half_view,
  aspect: float
): Direction =
  ## Cast sight ray through view fraction `(view_x, view_y)`, -1 .. 1 across and up.
  ##   Sight axis plus lateral step, unnormalised, so distance along it is view depth.
  let
    across = view_x * aspect * tangent_half_view
    up = view_y * tangent_half_view
  Direction(
    x: forward.x + across * axis_right.x + up * axis_up.x,
    y: forward.y + across * axis_right.y + up * axis_up.y,
    z: forward.z + across * axis_right.z + up * axis_up.z,
  )


func hitDiscAlong*(record: DiscRecord, eye: Position, ray: Direction): Option[float] =
  ## Cast `ray` from `eye` at disc; report view depth where it lands inside disc.
  ##   Reference disc's fragment shader is held to, `shaders.SOURCE_FRAGMENT_DISC`.
  ##     Same rule as `viewBoxOfDisc`.
  ##   `ray` is `rayThroughView`'s, so depth along it is view depth.
  ##   None where ray runs along plane, meets it behind eye, or lands past rim.
  ##     Inside is where hit's coordinate on each arm, over arm's own square, sums under one.
  ##   Nearer than near plane is still hit: that band is what clipper cut.
  ##     Depth written for it rests on buffer's floor.
  ##   Same meet `picking.rayPlaneHit` reads through algebra, so pixel and pick agree.
  let
    arm_first = Direction(
      x: float(record.arm_first_x),
      y: float(record.arm_first_y),
      z: float(record.arm_first_z),
    )
    arm_second = Direction(
      x: float(record.arm_second_x),
      y: float(record.arm_second_y),
      z: float(record.arm_second_z),
    )
    to_centre = Direction(
      x: float(record.centre_x) - eye.x,
      y: float(record.centre_y) - eye.y,
      z: float(record.centre_z) - eye.z,
    )
    normal = cross(arm_first, arm_second)
    rate = dot(ray, normal)
  if rate == 0.0: return
  let depth = dot(to_centre, normal) / rate
  if depth <= 0.0: return
  let
    hit = Direction(
      x: depth * ray.x - to_centre.x,
      y: depth * ray.y - to_centre.y,
      z: depth * ray.z - to_centre.z,
    )
    first = dot(hit, arm_first) / dot(arm_first, arm_first)
    second = dot(hit, arm_second) / dot(arm_second, arm_second)
  if first * first + second * second > 1.0: return
  some(depth)


func expandDomeVertex*(record: DomeRecord, unit: Direction): Vertex =
  ## Widen one dome record into sphere corner given unit direction stands for.
  ##   Reference dome's vertex shader is held to, `shaders.SOURCE_VERTEX_DOME`.
  ##     Same rule as `viewBoxOfDisc`.
  ##   One statement: centre plus unit direction scaled by radius.
  ##     Sum `spherePoint` walked through algebra before sphere became static geometry.
  ##       Suite still holds this equal to that sum.
  Vertex(
    x: float32(float(record.centre_x) + float(record.radius) * unit.x),
    y: float32(float(record.centre_y) + float(record.radius) * unit.y),
    z: float32(float(record.centre_z) + float(record.radius) * unit.z),
    red: record.red,
    green: record.green,
    blue: record.blue,
    alpha: record.alpha,
  )


const COUNT_CORNERS_DISC* = 6
  ## Count corners disc quad is drawn from: two triangles over its box.
  ##   Triangles rather than strip: disc and dome share one instanced veil draw, which
  ##   draws triangles.


func discCorners*(): seq[float32] =
  ## Emit disc quad's static corner buffer: `(across, up)` in -1 .. 1, two triangles.
  ##   `expandDiscCorner` lands each on corner of box `viewBoxOfDisc` gave, so quad is box.
  ##   One source for both front-ends, so neither carries hand-copied table.
  ##     Desktop uploads from Nim and browser through `nimDiscCorners`.
  @[
    -1.0'f32, -1.0'f32, 1.0'f32, -1.0'f32, 1.0'f32, 1.0'f32,
    -1.0'f32, -1.0'f32, 1.0'f32, 1.0'f32, -1.0'f32, 1.0'f32,
  ]


const COUNT_CORNERS_POINT* = 4
  ## Count corners point quad is drawn from: one triangle strip.
  ##   Strip rather than two triangles: third less vertex work per point.
  ##     Instanced strips restart per instance, so quads never join.


const  #  Count corners of ribbon, and of dome's and ring's static buffers.
  COUNT_CORNERS_RIBBON* = 6
    ## Count corners ribbon quad is drawn from: two triangles over (end, side).
  COUNT_CORNERS_DOME* = 6 * LATITUDES_HORIZON * LONGITUDES_HORIZON
    ## Count corners dome's static buffer holds.
    ##   `domeCorners` emits exactly this many unit directions.
  COUNT_CORNERS_RING* = 6 * SEGMENTS_CIRCLE_HORIZON
    ## Count corners ring's static buffer holds, whole rim at six per segment.
    ##   `ringCorners` emits exactly this many six-float entries.


func countCorners*(meshes: Meshes): int =
  ## Count vertices that GPU shades for this frame: corners of each record of every kind.
  ##   Vertices drawn, and not floats carried: record is one instance of its kind's corners.
  COUNT_CORNERS_POINT * meshes.points.count_vertices + COUNT_CORNERS_RIBBON * meshes.ribbons.count +
      COUNT_CORNERS_DISC * meshes.discs.count + COUNT_CORNERS_RING * meshes.rings.count +
      COUNT_CORNERS_DOME * meshes.domes.count


proc pointCorners*(): seq[float32] =
  ## Emit point's static corner buffer: `(across, up)` in -1 .. 1, strip order.
  ##   Vertex shader steps `across*radius` along `DrawScale.axis_right` from record's centre.
  ##     It steps `up*radius` along `axis_up` from same centre.
  ##   Fragment stage discards outside unit circle of same pair; see `radiusDrawnAt`.
  ##   One source for both front-ends, as `discCorners` is.
  @[-1.0'f32, -1.0'f32, 1.0'f32, -1.0'f32, -1.0'f32, 1.0'f32, 1.0'f32, 1.0'f32]


proc ringCorners*(): seq[float32] =
  ## Emit ring's static corner buffer.
  ##   Six floats per corner.
  ##     They are tail angle's `(cos, sin)`, head angle's `(cos, sin)`, then `(end, side)`.
  ##     `(end, side)` is pair `expandRibbon`'s six corners are wound in.
  ##   Six corners per rim segment, all segments laid end to end.
  ##   Every ring instance draws whole buffer, so one `RingRecord` becomes entire rim in
  ##   one draw.
  ##     `expandRingVertex` states what shader does with each corner, and this table is
  ##     only *where* on circle each sits.
  ##   Angles come off `UNIT_CIRCLE_RIM`, so drawn circle is unchanged.
  ##   One source for both front-ends, as `discCorners` is.
  const winding = [(0.0'f32, -1.0'f32), (1.0'f32, -1.0'f32), (1.0'f32, 1.0'f32),
    (0.0'f32, -1.0'f32), (1.0'f32, 1.0'f32), (0.0'f32, 1.0'f32)]
  result = newSeq[float32](6 * 6 * SEGMENTS_CIRCLE_HORIZON)
  var at = 0
  for segment in 0..<SEGMENTS_CIRCLE_HORIZON:
    let
      tail = UNIT_CIRCLE_RIM[segment]
      head = UNIT_CIRCLE_RIM[segment+1]
    for (which_end, side) in winding:
      result[at+0] = float32(tail.cos_angle)
      result[at+1] = float32(tail.sin_angle)
      result[at+2] = float32(head.cos_angle)
      result[at+3] = float32(head.sin_angle)
      result[at+4] = which_end
      result[at+5] = side
      at += 6


func domeCorners*(): seq[float32] =
  ## Emit dome's static corner buffer.
  ##   One unit direction per corner, six corners per lat/long quad, wound as CPU quads
  ##   were. `expandDomeVertex` says what each becomes.
  ##   One source for both front-ends, as `discCorners` is.
  result = newSeq[float32](3 * 6 * LATITUDES_HORIZON * LONGITUDES_HORIZON)
  var at = 0
  for lat in 0..<LATITUDES_HORIZON:
    for lon in 0..<LONGITUDES_HORIZON:
      # Wind quad's four unit directions [0, 1, 2, 0, 2, 3] as `addQuad` wound it.
      var corners: array[4, tuple[theta, phi: float]]
      corners[0] = (theta: PI * float(lat) / float(LATITUDES_HORIZON),
        phi: 2.0 * PI * float(lon) / float(LONGITUDES_HORIZON))
      corners[1] = (theta: PI * float(lat) / float(LATITUDES_HORIZON),
        phi: 2.0 * PI * float(lon + 1) / float(LONGITUDES_HORIZON))
      corners[2] = (theta: PI * float(lat + 1) / float(LATITUDES_HORIZON),
        phi: 2.0 * PI * float(lon + 1) / float(LONGITUDES_HORIZON))
      corners[3] = (theta: PI * float(lat + 1) / float(LATITUDES_HORIZON),
        phi: 2.0 * PI * float(lon) / float(LONGITUDES_HORIZON))
      for index in [0, 1, 2, 0, 2, 3]:
        let (theta, phi) = corners[index]
        result[at+0] = float32(sin(theta) * cos(phi))
        result[at+1] = float32(sin(theta) * sin(phi))
        result[at+2] = float32(cos(theta))
        at += 3


func appendVeilRun(meshes: var Meshes, kind: VeilKind) =
  ## Note one more record of `kind` in veil draw order.
  ##   Extends current run where it is same kind and this side of overlay mark, opens
  ##   new one otherwise. See `VeilRuns`.
  let
    count = meshes.veils.count
    is_overlay_here = meshes.veils.index_overlay.isSome and meshes.veils.index_overlay.get == count
  if count > 0 and meshes.veils.runs[count-1].kind == kind and not is_overlay_here:
    meshes.veils.runs[count-1].count += 1
    return
  doAssert count < len(meshes.veils.runs),
    &"Frame holds at most {len(meshes.veils.runs)} veil runs; got `{count}`."
  # Write run field by field: `VeilRun` built and assigned is copy on JS backend.
  template run: untyped = meshes.veils.runs[count]
    ## Name free slot of veil runs, so each field writes in place.
  run.kind = kind
  run.first = int32(if kind == VeilKind.Disc: meshes.discs.count else: meshes.domes.count)
  run.count = 1
  meshes.veils.count = count + 1


func addDisc*(
  meshes: var Meshes;
  center: Position;
  axis_first, axis_second: Direction;
  radius: float;
  tint: Rgba;
) =
  ## Append flat, uniformly translucent disc record filling circle `addRing` outlines.
  ##   For disc-fill vertex shader to span over its box.
  ##   Flat rather than faded toward rim, since rim marks boundary.
  ##     Tilt still reads through foreshortened ellipse.
  ##     Low constant alpha keeps whatever sits behind legible.
  let count = meshes.discs.count
  doAssert count < DISCS_MAX,
    &"Frame holds at most {DISCS_MAX} discs, raise `--define:visualiser.discs_max`; got " &
    &"`{count}`."
  meshes.appendVeilRun(VeilKind.Disc)
  let
    arm_first = radius * axis_first
    arm_second = radius * axis_second
  # Write fields in place.
  #   `DiscRecord` constructor assigned to slot is deep copy per plane per frame on JS backend
  #   (read in emitted JS). Every field written, so slot keeps nothing of record before.
  template record: untyped = meshes.discs.records[count]
  record.centre_x = float32(center.x)
  record.centre_y = float32(center.y)
  record.centre_z = float32(center.z)
  record.arm_first_x = float32(arm_first.x)
  record.arm_first_y = float32(arm_first.y)
  record.arm_first_z = float32(arm_first.z)
  record.arm_second_x = float32(arm_second.x)
  record.arm_second_y = float32(arm_second.y)
  record.arm_second_z = float32(arm_second.z)
  record.fill_red = tint.red
  record.fill_green = tint.green
  record.fill_blue = tint.blue
  record.fill_alpha = tint.alpha
  meshes.discs.count = count + 1


func addDome*(meshes: var Meshes, center: Position, radius: float, tint: Rgba) =
  ## Append whole-sky sphere record around `center`, for dome vertex shader to widen.
  ##   Horizon plane is unique universal whole-sky object.
  ##     It is same regardless of which points produced it (see `directionNormalHorizon`).
  ##     So only `radius` and `tint` decide its shape.
  ##   Every direction camera can see sky in shows it, looking down across ground
  ##   included.
  ##     Dome stopped at eye's horizontal cut off sky camera genuinely sees.
  ##     Occlusion against nearer things is depth test's job.
  let count = meshes.domes.count
  doAssert count < DOMES_MAX,
    &"Frame holds at most {DOMES_MAX} domes, raise `--define:visualiser.domes_max`; got " &
    &"`{count}`."
  meshes.appendVeilRun(VeilKind.Dome)
  # Write record field by field, as `addRibbon` does.
  template record: untyped = meshes.domes.records[count]
    ## Name free slot of dome records, so each field writes in place.
  record.centre_x = float32(center.x)
  record.centre_y = float32(center.y)
  record.centre_z = float32(center.z)
  record.radius = float32(radius)
  record.red = tint.red
  record.green = tint.green
  record.blue = tint.blue
  record.alpha = tint.alpha
  meshes.domes.count = count + 1

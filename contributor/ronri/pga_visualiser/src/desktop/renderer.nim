## Create OpenGL resources, and draw meshes through them.
##
## One program per record kind, and plain one for points.
##   Each record type in `mesh` has vertex shader in `shaders`, widening it over static corners.
##     See each `SOURCE_VERTEX_*` there, and reference proc it names.
##   Every shader compiles at start, before any program links, so one run names each that fails.
##   CPU hands over compact records and no per-frame expansion.
## Buffers are reuploaded whole each frame rather than tracked for changes.
##   Upload is far below any frame's own reach, and nothing can be stale after user edits
##   coefficient.
## Draw order is opaque first, translucent second, with depth writes off for translucent.
##   Ribbons and points occlude correctly against each other.
##   Plane veils never occlude anything, so objects stay visible through them.
##   Cost is that two veils crossing look order-dependent.
## Scene is drawn on canvas of its own, of several samples to pixel, then averaged into window.
##   Window's own framebuffer has them only where display offers such visual, and Xvfb offers none.
##     So lines would be smooth on one machine and ragged on next.
##   Cost is one copy of view for each frame, which display makes itself where it holds samples.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}

import std/[options, strformat]

import glazier/opengl as gl
import ../pga_visualiser/[camera, look, mesh, shaders]



#[ Renderer Configuration ]#

# Read `DIAMETER_POINT_LEAST`, `WIDTH_LINE_FURNITURE` and `WIDTH_LINE_OBJECT` from `mesh`.
#   `outline` derives selection outline's clearance from them.
#     It cannot import module binding straight to OpenGL.
#   One home, read by both render paths.
const LOG_MAX = 1024  ## Bound how much of driver's compile log is reported.


const SAMPLES_MULTISAMPLE* = 4
  ## Give each pixel of canvas this many samples.
  ##   Every line is thin quad: at four, thin ribbon reads as line, and with none as dotted.
static:
  doAssert SAMPLES_MULTISAMPLE in 1..4,
    "Samples should be in range 1..4, which each OpenGL 3.3 offers; got `" &
    $SAMPLES_MULTISAMPLE & "`."


const NANOSECONDS_FRAME_MOST = 1_000_000_000'u64
  ## Wait no longer than this for one frame, so driver that never ends one stops no program.


#  Open each shader's source in desktop's dialect, once, at compile time (Article II.2).
#    Sources are `shaders`', one for both front-ends; prelude of `Dialect.Core` opens each.
const LUT_SOURCE_CORE_BY_SHADER = block:
  var lut: array[Shader, string]
  for shader in Shader: lut[shader] = shader.source(Dialect.Core)
  lut


const CORNERS_RIBBON: array[12, float32] = [
  0.0'f32, -1.0, 1.0, -1.0, 1.0, 1.0, 0.0, -1.0, 1.0, 1.0, 0.0, 1.0,
]  ## List six (end, side) corners of one ribbon instance, in `expandRibbon`'s winding.



#[ Type Definitions ]#

type  #  Define every OpenGL name renderer allocates, and one view over buffer.
  Renderer* = object  ## Define every OpenGL name visualiser allocates.
    program: gl.Uint
    location_view_projection: gl.Int
    location_point_eye: gl.Int
    location_point_forward: gl.Int
    location_point_right: gl.Int
    location_point_up: gl.Int
    location_point_depth_near: gl.Int
    location_point_tangent: gl.Int
    location_point_height: gl.Int
    location_point_diameter_least: gl.Int
    location_point_ambient: gl.Int
    location_point_depth_log: gl.Int
    array_points: gl.Uint
    buffer_point_corners: gl.Uint
    buffer_points: gl.Uint
    program_ribbon: gl.Uint
    location_ribbon_view_projection: gl.Int
    location_ribbon_eye: gl.Int
    location_ribbon_forward: gl.Int
    location_ribbon_depth_near: gl.Int
    location_ribbon_tangent: gl.Int
    location_ribbon_height: gl.Int
    location_ribbon_fog_full: gl.Int
    location_ribbon_fog_gone: gl.Int
    location_ribbon_depth_log: gl.Int
    location_ribbon_right: gl.Int
    location_ribbon_up: gl.Int
    location_ribbon_factor_guard: gl.Int
    array_ribbon: gl.Uint
    buffer_ribbon_corners: gl.Uint
    buffer_ribbon_records: gl.Uint
    program_disc: gl.Uint
    location_disc_depth_near: gl.Int
    location_disc_depth_log: gl.Int
    location_disc_eye: gl.Int
    location_disc_forward: gl.Int
    location_disc_right: gl.Int
    location_disc_up: gl.Int
    location_disc_tangent: gl.Int
    location_disc_aspect: gl.Int
    array_disc: gl.Uint
    buffer_disc_corners: gl.Uint
    buffer_disc_records: gl.Uint
    program_dome: gl.Uint
    location_dome_view_projection: gl.Int
    location_dome_depth_near: gl.Int
    location_dome_depth_log: gl.Int
    array_dome: gl.Uint
    buffer_dome_corners: gl.Uint
    buffer_dome_records: gl.Uint
    program_ring: gl.Uint
    location_ring_view_projection: gl.Int
    location_ring_eye: gl.Int
    location_ring_forward: gl.Int
    location_ring_depth_near: gl.Int
    location_ring_tangent: gl.Int
    location_ring_height: gl.Int
    location_ring_depth_log: gl.Int
    location_ring_right: gl.Int
    location_ring_up: gl.Int
    location_ring_factor_guard: gl.Int
    array_ring: gl.Uint
    buffer_ring_corners: gl.Uint
    buffer_ring_records: gl.Uint
    framebuffer: gl.Uint
    buffer_colour: gl.Uint
    buffer_depth: gl.Uint
    width: gl.Int  ## Hold size that canvas has storage for, zero before first frame.
    height: gl.Int
    mark_frame_last: gl.Sync  ## Hold mark behind last frame, nil before first one.
    count_frames_awaited*: int  ## Count frames that program waited for, for driven run.
    is_seen: bool  ## Tell whether somebody looks at frame under way, which is then drawn there.

  AttributeView = tuple[name: cstring, index: gl.Uint, floats: gl.Int, offset: int]
    ## Define one attribute's window onto record, i.e. name, location, float count and first float.
    ##   Name is source's own, bound to location before link; see `linkProgram`.



#[ Program Construction ]#

proc compileShaders(): array[Shader, gl.Uint] =
  ## Compile every shader in desktop's dialect, naming each that fails with driver's diagnosis.
  ##   Every one compiles before any failure is reported.
  ##     So one run names every shader whose construct prelude of `Dialect.Core` cannot map.
  var failures: string
  for shader in Shader:
    let kind = if shader.stage == Stage.Vertex: gl.VERTEX_SHADER else: gl.FRAGMENT_SHADER
    var
      text = cstring(LUT_SOURCE_CORE_BY_SHADER[shader])
      status: gl.Int
      log: array[LOG_MAX, char]
    result[shader] = gl.createShader(kind)
    gl.shaderSource(result[shader], 1, addr text, nil)
    gl.compileShader(result[shader])
    gl.getShaderiv(result[shader], gl.COMPILE_STATUS, addr status)
    if status != 0: continue
    gl.getShaderInfoLog(result[shader], LOG_MAX, nil, addr log[0])
    if failures.len > 0: failures.add ", "
    failures.add &"`{cast[cstring](addr log[0])}` for `{shader}`"

  # Name every shader that failed, in one report.
  doAssert failures.len == 0,
    &"Every shader must compile in dialect `{Dialect.Core}`; got {failures}."


proc linkProgram(
  shaders: array[Shader, gl.Uint];
  vertex, fragment: Shader;
  views_corner, views_record: openArray[AttributeView]
): gl.Uint =
  ## Link two compiled stages into program, binding each attribute to its view's location.
  ##   Bound by name before link, since source names no location.
  ##   Each location is read back by name after link.
  ##     Name source lacks, or attribute linker dropped, fails there rather than drawing garbage.
  ##   Stages stay with caller, since plain fragment stage serves two programs.
  result = gl.createProgram()
  gl.attachShader(result, shaders[vertex])
  gl.attachShader(result, shaders[fragment])
  for view in views_corner: gl.bindAttribLocation(result, view.index, view.name)
  for view in views_record: gl.bindAttribLocation(result, view.index, view.name)
  gl.linkProgram(result)

  # Report driver's diagnosis where program fails to link.
  var status: gl.Int
  gl.getProgramiv(result, gl.LINK_STATUS, addr status)
  if status == 0:
    var log: array[LOG_MAX, char]
    gl.getProgramInfoLog(result, LOG_MAX, nil, addr log[0])
    let named = &"`{vertex}` and `{fragment}`"
    doAssert false, &"Program of {named} must link; got `{cast[cstring](addr log[0])}`."

  # Read each location back by name, so binding that took nothing fails here.
  for view in views_corner:
    let found = gl.getAttribLocation(result, view.name)
    doAssert found == gl.Int(view.index),
      &"Attribute `{view.name}` must sit at location {view.index}; got `{found}`."
  for view in views_record:
    let found = gl.getAttribLocation(result, view.name)
    doAssert found == gl.Int(view.index),
      &"Attribute `{view.name}` must sit at location {view.index}; got `{found}`."



#[ Renderer Lifetime ]#

const  #  Hold views of each record and corner buffer, by attribute name and location.
  VIEWS_POINT: array[3, AttributeView] = [
    (cstring"in_centre", gl.Uint(1), gl.Int(3), 0),
    (cstring"in_radius", gl.Uint(2), gl.Int(1), 3),
    (cstring"in_colour", gl.Uint(3), gl.Int(4), 4),
  ]  ## Hold point record's three views over `mesh.Vertex`.
    ##   Centre, radius then colour, after corner's one at location zero.
  VIEWS_CORNER_FLAT: array[1, AttributeView] = [(cstring"in_corner", gl.Uint(0), gl.Int(2), 0)]
    ## Hold one view over corner buffer of `(end, side)` pairs, ribbon's and disc's alike.
  VIEWS_CORNER_DOME: array[1, AttributeView] = [(cstring"in_unit", gl.Uint(0), gl.Int(3), 0)]
    ## Hold one view over dome's corner buffer of unit-sphere points.
  VIEWS_CORNER_RING: array[2, AttributeView] = [
    (cstring"in_arc", gl.Uint(0), gl.Int(4), 0),
    (cstring"in_corner", gl.Uint(1), gl.Int(2), 4),
  ]  ## Hold two views on one ring corner entry: segment's two angles, then `(end, side)`.
  VIEWS_RIBBON: array[6, AttributeView] = [
    (cstring"in_tail", gl.Uint(1), gl.Int(3), 0),
    (cstring"in_head", gl.Uint(2), gl.Int(3), 3),
    (cstring"in_width", gl.Uint(3), gl.Int(1), 6),
    (cstring"in_fog", gl.Uint(4), gl.Int(1), 7),
    (cstring"in_tint_tail", gl.Uint(5), gl.Int(4), 8),
    (cstring"in_tint_head", gl.Uint(6), gl.Int(4), 12),
  ]  ## Hold record's six views, `mesh.RibbonRecord`'s field order.
  VIEWS_DISC: array[4, AttributeView] = [
    (cstring"in_centre", gl.Uint(1), gl.Int(3), 0),
    (cstring"in_arm_first", gl.Uint(2), gl.Int(3), 3),
    (cstring"in_arm_second", gl.Uint(3), gl.Int(3), 6),
    (cstring"in_fill", gl.Uint(4), gl.Int(4), 9),
  ]  ## Hold record's four views, `mesh.DiscRecord`'s field order.
  VIEWS_RING: array[5, AttributeView] = [
    (cstring"in_centre", gl.Uint(2), gl.Int(3), 0),
    (cstring"in_arm_first", gl.Uint(3), gl.Int(3), 3),
    (cstring"in_arm_second", gl.Uint(4), gl.Int(3), 6),
    (cstring"in_fill", gl.Uint(5), gl.Int(4), 9),
    (cstring"in_width", gl.Uint(6), gl.Int(1), 13),
  ]  ## Hold record's five views, `mesh.RingRecord`'s field order, after corner's two.
  VIEWS_DOME: array[2, AttributeView] = [
    (cstring"in_centre_radius", gl.Uint(1), gl.Int(4), 0),
    (cstring"in_tint", gl.Uint(2), gl.Int(4), 4),
  ]  ## Hold record's two views, `mesh.DomeRecord`'s field order.


proc pointViews(stride: gl.Sizei, views: openArray[AttributeView], is_instanced: bool, base = 0) =
  ## Aim each view at its floats within current buffer, `base` bytes in.
  ##   `is_instanced` advances view once per instance rather than once per vertex.
  ##   Called at build with `base` zero, and per run at draw time with run's first byte.
  ##     So one table serves both.
  for view in views:
    gl.enableVertexAttribArray(view.index)
    gl.vertexAttribPointer(view.index, view.floats, gl.FLOAT_TYPE, gl.FALSE, stride,
      cast[pointer](base + view.offset * sizeof(float32)))
    if is_instanced: gl.vertexAttribDivisor(view.index, 1)


proc uploadCorners(buffer: gl.Uint, corners: openArray[float32]) =
  ## Upload static corner geometry every instance of one record kind shares.
  gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
  gl.bufferData(
    gl.ARRAY_BUFFER,
    gl.Sizeiptr(len(corners) * sizeof(float32)),
    unsafeAddr corners[0],
    gl.STATIC_DRAW,
  )


proc initPointProgram(renderer: var Renderer, shaders: array[Shader, gl.Uint]) =
  ## Build point program over `mesh.pointCorners`, same source `gl.ts` uploads.
  ##   One record per point, fanned into quad by vertex shader.
  ##   Program takes ribbon program's camera uniforms and camera's two screen axes besides.
  renderer.program = linkProgram(
    shaders, Shader.VertexPoint, Shader.FragmentPoint, VIEWS_CORNER_FLAT, VIEWS_POINT
  )
  renderer.location_view_projection =
    gl.getUniformLocation(renderer.program, "view_projection")
  renderer.location_point_eye = gl.getUniformLocation(renderer.program, "eye")
  renderer.location_point_forward = gl.getUniformLocation(renderer.program, "forward")
  renderer.location_point_right = gl.getUniformLocation(renderer.program, "axis_right")
  renderer.location_point_up = gl.getUniformLocation(renderer.program, "axis_up")
  renderer.location_point_depth_near = gl.getUniformLocation(renderer.program, "depth_near")
  renderer.location_point_tangent =
    gl.getUniformLocation(renderer.program, "tangent_half_view")
  renderer.location_point_height = gl.getUniformLocation(renderer.program, "height_pixels")
  renderer.location_point_diameter_least =
    gl.getUniformLocation(renderer.program, "diameter_least")
  renderer.location_point_ambient = gl.getUniformLocation(renderer.program, "ambient")
  renderer.location_point_depth_log = gl.getUniformLocation(renderer.program, "depth_log")
  gl.genVertexArrays(1, addr renderer.array_points)
  gl.genBuffers(1, addr renderer.buffer_point_corners)
  gl.genBuffers(1, addr renderer.buffer_points)
  gl.bindVertexArray(renderer.array_points)
  let corners = pointCorners()
  doAssert len(corners) == 2 * COUNT_CORNERS_POINT,
    &"Point corner buffer must hold {2*COUNT_CORNERS_POINT} floats; got `{len(corners)}`."
  uploadCorners(renderer.buffer_point_corners, corners)
  pointViews(gl.Sizei(2 * sizeof(float32)), VIEWS_CORNER_FLAT, is_instanced = false)
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_points)
  pointViews(gl.Sizei(sizeof(Vertex)), VIEWS_POINT, is_instanced = true)
  gl.bindVertexArray(0)


proc initRibbonProgram(renderer: var Renderer, shaders: array[Shader, gl.Uint]) =
  ## Build ribbon program, its six shared corners, and one record buffer beside them.
  renderer.program_ribbon = linkProgram(
    shaders, Shader.VertexRibbon, Shader.FragmentRibbon, VIEWS_CORNER_FLAT, VIEWS_RIBBON
  )
  renderer.location_ribbon_view_projection =
    gl.getUniformLocation(renderer.program_ribbon, "view_projection")
  renderer.location_ribbon_eye = gl.getUniformLocation(renderer.program_ribbon, "eye")
  renderer.location_ribbon_forward =
    gl.getUniformLocation(renderer.program_ribbon, "forward")
  renderer.location_ribbon_depth_near =
    gl.getUniformLocation(renderer.program_ribbon, "depth_near")
  renderer.location_ribbon_tangent =
    gl.getUniformLocation(renderer.program_ribbon, "tangent_half_view")
  renderer.location_ribbon_height =
    gl.getUniformLocation(renderer.program_ribbon, "height_pixels")
  renderer.location_ribbon_fog_full =
    gl.getUniformLocation(renderer.program_ribbon, "fog_radius_full")
  renderer.location_ribbon_fog_gone =
    gl.getUniformLocation(renderer.program_ribbon, "fog_radius_gone")
  renderer.location_ribbon_depth_log =
    gl.getUniformLocation(renderer.program_ribbon, "depth_log")
  renderer.location_ribbon_right =
    gl.getUniformLocation(renderer.program_ribbon, "axis_right")
  renderer.location_ribbon_up =
    gl.getUniformLocation(renderer.program_ribbon, "axis_up")
  renderer.location_ribbon_factor_guard =
    gl.getUniformLocation(renderer.program_ribbon, "factor_guard")
  gl.genVertexArrays(1, addr renderer.array_ribbon)
  gl.genBuffers(1, addr renderer.buffer_ribbon_corners)
  gl.genBuffers(1, addr renderer.buffer_ribbon_records)
  gl.bindVertexArray(renderer.array_ribbon)
  uploadCorners(renderer.buffer_ribbon_corners, CORNERS_RIBBON)
  pointViews(gl.Sizei(2 * sizeof(float32)), VIEWS_CORNER_FLAT, is_instanced = false)
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_ribbon_records)
  pointViews(gl.Sizei(sizeof(RibbonRecord)), VIEWS_RIBBON, is_instanced = true)
  gl.bindVertexArray(0)


proc initDiscProgram(renderer: var Renderer, shaders: array[Shader, gl.Uint]) =
  ## Build disc program over `mesh.discCorners`, same source `gl.ts` uploads.
  renderer.program_disc = linkProgram(
    shaders, Shader.VertexDisc, Shader.FragmentDisc, VIEWS_CORNER_FLAT, VIEWS_DISC
  )
  renderer.location_disc_depth_near = gl.getUniformLocation(renderer.program_disc, "depth_near")
  renderer.location_disc_depth_log = gl.getUniformLocation(renderer.program_disc, "depth_log")
  renderer.location_disc_eye = gl.getUniformLocation(renderer.program_disc, "eye")
  renderer.location_disc_forward = gl.getUniformLocation(renderer.program_disc, "forward")
  renderer.location_disc_right = gl.getUniformLocation(renderer.program_disc, "axis_right")
  renderer.location_disc_up = gl.getUniformLocation(renderer.program_disc, "axis_up")
  renderer.location_disc_tangent =
    gl.getUniformLocation(renderer.program_disc, "tangent_half_view")
  renderer.location_disc_aspect = gl.getUniformLocation(renderer.program_disc, "aspect")
  gl.genVertexArrays(1, addr renderer.array_disc)
  gl.genBuffers(1, addr renderer.buffer_disc_corners)
  gl.genBuffers(1, addr renderer.buffer_disc_records)
  gl.bindVertexArray(renderer.array_disc)
  let corners = discCorners()
  doAssert len(corners) == 2 * COUNT_CORNERS_DISC,
    &"Disc corner buffer must hold {2*COUNT_CORNERS_DISC} floats; got `{len(corners)}`."
  uploadCorners(renderer.buffer_disc_corners, corners)
  pointViews(gl.Sizei(2 * sizeof(float32)), VIEWS_CORNER_FLAT, is_instanced = false)
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_disc_records)
  pointViews(gl.Sizei(sizeof(DiscRecord)), VIEWS_DISC, is_instanced = true)
  gl.bindVertexArray(0)


proc initRingProgram(renderer: var Renderer, shaders: array[Shader, gl.Uint]) =
  ## Build ring program over `mesh.ringCorners`, same source `gl.ts` uploads.
  ##   Takes ribbon program's camera uniforms too, because widening it runs is ribbon's.
  renderer.program_ring = linkProgram(
    shaders, Shader.VertexRing, Shader.Fragment, VIEWS_CORNER_RING, VIEWS_RING
  )
  renderer.location_ring_view_projection =
    gl.getUniformLocation(renderer.program_ring, "view_projection")
  renderer.location_ring_eye = gl.getUniformLocation(renderer.program_ring, "eye")
  renderer.location_ring_forward = gl.getUniformLocation(renderer.program_ring, "forward")
  renderer.location_ring_depth_near =
    gl.getUniformLocation(renderer.program_ring, "depth_near")
  renderer.location_ring_tangent =
    gl.getUniformLocation(renderer.program_ring, "tangent_half_view")
  renderer.location_ring_height =
    gl.getUniformLocation(renderer.program_ring, "height_pixels")
  renderer.location_ring_depth_log = gl.getUniformLocation(renderer.program_ring, "depth_log")
  renderer.location_ring_right = gl.getUniformLocation(renderer.program_ring, "axis_right")
  renderer.location_ring_up = gl.getUniformLocation(renderer.program_ring, "axis_up")
  renderer.location_ring_factor_guard =
    gl.getUniformLocation(renderer.program_ring, "factor_guard")
  gl.genVertexArrays(1, addr renderer.array_ring)
  gl.genBuffers(1, addr renderer.buffer_ring_corners)
  gl.genBuffers(1, addr renderer.buffer_ring_records)
  gl.bindVertexArray(renderer.array_ring)
  let corners = ringCorners()
  doAssert len(corners) == 6 * COUNT_CORNERS_RING,
    &"Ring corner buffer must hold {6*COUNT_CORNERS_RING} floats; got `{len(corners)}`."
  uploadCorners(renderer.buffer_ring_corners, corners)
  pointViews(gl.Sizei(6 * sizeof(float32)), VIEWS_CORNER_RING, is_instanced = false)
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_ring_records)
  pointViews(gl.Sizei(sizeof(RingRecord)), VIEWS_RING, is_instanced = true)
  gl.bindVertexArray(0)


proc initDomeProgram(renderer: var Renderer, shaders: array[Shader, gl.Uint]) =
  ## Build dome program over `mesh.domeCorners`, same source `gl.ts` uploads.
  renderer.program_dome = linkProgram(
    shaders, Shader.VertexDome, Shader.Fragment, VIEWS_CORNER_DOME, VIEWS_DOME
  )
  renderer.location_dome_view_projection =
    gl.getUniformLocation(renderer.program_dome, "view_projection")
  renderer.location_dome_depth_near = gl.getUniformLocation(renderer.program_dome, "depth_near")
  renderer.location_dome_depth_log = gl.getUniformLocation(renderer.program_dome, "depth_log")
  gl.genVertexArrays(1, addr renderer.array_dome)
  gl.genBuffers(1, addr renderer.buffer_dome_corners)
  gl.genBuffers(1, addr renderer.buffer_dome_records)
  gl.bindVertexArray(renderer.array_dome)
  let corners = domeCorners()
  doAssert len(corners) == 3 * COUNT_CORNERS_DOME,
    &"Dome corner buffer must hold {3*COUNT_CORNERS_DOME} floats; got `{len(corners)}`."
  uploadCorners(renderer.buffer_dome_corners, corners)
  pointViews(gl.Sizei(3 * sizeof(float32)), VIEWS_CORNER_DOME, is_instanced = false)
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_dome_records)
  pointViews(gl.Sizei(sizeof(DomeRecord)), VIEWS_DOME, is_instanced = true)
  gl.bindVertexArray(0)


proc initRenderer*(): Renderer =
  ## Build every program, point vertex buffer, and each record kind's instanced array.
  ##   Each array carries its static corner geometry.
  ##   OpenGL context must already be current.
  ##   Every shader compiles first, so one run names each that fails; see `compileShaders`.
  let shaders = compileShaders()
  result.initPointProgram(shaders)
  result.initRibbonProgram(shaders)
  # Build veil and rim programs on one shape.
  #   Each has static corner geometry from `mesh`'s generators.
  #     It is same source `gl.ts` uploads through `nim*Corners`.
  #   Each has one record buffer of divisor-one instance attributes beside it.
  result.initDiscProgram(shaders)
  result.initRingProgram(shaders)
  result.initDomeProgram(shaders)
  # Release every stage once each program holds its own link.
  #   Plain fragment stage serves two programs, so none goes before last one links.
  for shader in shaders: gl.deleteShader(shader)

  gl.enable(gl.DEPTH_TEST)
  gl.depthFunc(gl.LESS)
  gl.enable(gl.BLEND)
  gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA)
  gl.enable(gl.PROGRAM_POINT_SIZE)
  # Smooth ribbon edges by multisampling, on canvas that `beginFrame` gives storage.
  #   Ribbon is ordinary triangle pair.
  #     So nothing smooths its edges as `GL_LINE_SMOOTH` smoothed line's.
  #   Without this thin grid ribbon rasterises only where it covers pixel centre.
  #     Whole grid then reads as dotted.
  #   Browser asks `antialias: true`.
  gl.enable(gl.MULTISAMPLE)
  gl.genFramebuffers(1, addr result.framebuffer)
  gl.genRenderbuffers(1, addr result.buffer_colour)
  gl.genRenderbuffers(1, addr result.buffer_depth)



#[ Frame Drawing ]#

proc storeCanvas(renderer: var Renderer; width, height: gl.Int) =
  ## Give canvas storage of this size, and attach it.
  (renderer.width, renderer.height) = (width, height)
  for (buffer, format, attachment) in [
    (renderer.buffer_colour, gl.RGB8, gl.COLOR_ATTACHMENT0),
    (renderer.buffer_depth, gl.DEPTH_COMPONENT24, gl.DEPTH_ATTACHMENT),
  ]:
    gl.bindRenderbuffer(gl.RENDERBUFFER, buffer)
    gl.renderbufferStorageMultisample(
      gl.RENDERBUFFER, gl.Sizei(SAMPLES_MULTISAMPLE), format, width, height
    )
    gl.framebufferRenderbuffer(gl.FRAMEBUFFER, attachment, gl.RENDERBUFFER, buffer)
  let status = gl.checkFramebufferStatus(gl.FRAMEBUFFER)
  doAssert status == gl.FRAMEBUFFER_COMPLETE,
    &"Canvas of {width} by {height} must be complete; got status `{status:#x}`."


proc beginFrame*(renderer: var Renderer; width, height: int; is_seen: bool) =
  ## Open canvas for scene, cleared to backdrop, and store it anew where window changed.
  ##   Window that is minimised can report no size, and canvas has one pixel at least.
  ##   Frame that nobody looks at, as most of scripted run, is handed over whole all same, and
  ##       driver throws each shape away before it fills any pixel.
  ##     Pixels cost graphics card little, but software GL of such run most of its time.
  let
    backdrop = Ink.Backdrop.colour
    (width_least, height_least) = (gl.Int(max(width, 1)), gl.Int(max(height, 1)))
  renderer.is_seen = is_seen
  if is_seen: gl.disable(gl.RASTERIZER_DISCARD) else: gl.enable(gl.RASTERIZER_DISCARD)
  gl.bindFramebuffer(gl.FRAMEBUFFER, if is_seen: renderer.framebuffer else: 0)
  if is_seen and (width_least, height_least) != (renderer.width, renderer.height):
    renderer.storeCanvas(width_least, height_least)
  gl.viewport(0, 0, width_least, height_least)
  gl.clearColor(backdrop.red, backdrop.green, backdrop.blue, 1.0)
  gl.clear(gl.COLOR_BUFFER_BIT or gl.DEPTH_BUFFER_BIT)


proc endFrame*(renderer: Renderer) =
  ## Average samples of canvas into window's framebuffer, which interface then draws over.
  if not renderer.is_seen: return
  let (width, height) = (renderer.width, renderer.height)
  gl.bindFramebuffer(gl.READ_FRAMEBUFFER, renderer.framebuffer)
  gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, 0)
  gl.blitFramebuffer(0, 0, width, height, 0, 0, width, height, gl.COLOR_BUFFER_BIT, gl.NEAREST)
  gl.bindFramebuffer(gl.FRAMEBUFFER, 0)


proc awaitFrame*(renderer: var Renderer) =
  ## Wait until GPU is done with frame before this one; call once buffers are swapped.
  ##   Driver may take several frames ahead of display, and swap then returns at once.
  ##     Without this, it waits inside whichever later call fills its queue, and row of that call
  ##         wears time of display (repository issue 1984).
  ##   One frame stays under way, so program and GPU still work side by side.
  ##     Rejected: wait for this very frame, which lets each work only while other rests.
  let mark = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0)
  if renderer.mark_frame_last != nil:
    discard gl.clientWaitSync(
      renderer.mark_frame_last, gl.SYNC_FLUSH_COMMANDS_BIT, NANOSECONDS_FRAME_MOST
    )
    inc renderer.count_frames_awaited
    gl.deleteSync(renderer.mark_frame_last)
  renderer.mark_frame_last = mark


proc uploadPoints(renderer: Renderer, meshes: Meshes) =
  ## Upload point records to driver whole, ready to be drawn as one run or two.
  ##   Separate from drawing because two runs are issued in different passes; see
  ##   `drawMeshes`.
  ##   Mesh uploaded twice per frame would be one real cost of that split.
  let count = meshes.points.count_vertices
  if count == 0: return
  gl.bindVertexArray(renderer.array_points)
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_points)
  gl.bufferData(
    gl.ARRAY_BUFFER,
    gl.Sizeiptr(count * sizeof(Vertex)),
    unsafeAddr meshes.points.vertices[0],
    gl.DYNAMIC_DRAW,
  )


proc uploadRibbons(renderer: Renderer, meshes: Meshes) =
  ## Upload this frame's ribbon records to driver whole; shader does rest.
  if meshes.ribbons.count == 0: return
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_ribbon_records)
  gl.bufferData(
    gl.ARRAY_BUFFER,
    gl.Sizeiptr(meshes.ribbons.count * sizeof(RibbonRecord)),
    unsafeAddr meshes.ribbons.records[0],
    gl.DYNAMIC_DRAW,
  )


proc uploadVeils(renderer: Renderer, meshes: Meshes) =
  ## Upload this frame's disc, ring and dome records to driver whole; shaders fan them.
  ##   Rings ride along on same upload schedule, not because rim is veil: it is drawn
  ##   opaque, with lines.
  if meshes.rings.count > 0:
    gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_ring_records)
    gl.bufferData(
      gl.ARRAY_BUFFER,
      gl.Sizeiptr(meshes.rings.count * sizeof(RingRecord)),
      unsafeAddr meshes.rings.records[0],
      gl.DYNAMIC_DRAW,
    )
  if meshes.discs.count > 0:
    gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_disc_records)
    gl.bufferData(
      gl.ARRAY_BUFFER,
      gl.Sizeiptr(meshes.discs.count * sizeof(DiscRecord)),
      unsafeAddr meshes.discs.records[0],
      gl.DYNAMIC_DRAW,
    )
  if meshes.domes.count > 0:
    gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_dome_records)
    gl.bufferData(
      gl.ARRAY_BUFFER,
      gl.Sizeiptr(meshes.domes.count * sizeof(DomeRecord)),
      unsafeAddr meshes.domes.records[0],
      gl.DYNAMIC_DRAW,
    )


func runOfRibbons(ribbons: RibbonMesh, is_overlay: bool): tuple[first, count: int] =
  ## Say which stretch of ribbon records belongs to which pass; `runMesh`'s rule.
  let split =
    if ribbons.index_overlay.isSome: clamp(ribbons.index_overlay.get, 0, ribbons.count)
    else: ribbons.count
  if is_overlay: (first: split, count: ribbons.count - split)
  else: (first: 0, count: split)


proc drawRibbonRun(renderer: Renderer, meshes: Meshes, is_overlay: bool) =
  ## Draw one run of already-uploaded ribbon records as instanced triangle pairs.
  ##   GL 3.3 has no base instance.
  ##     So run not starting at first record re-points five instance attributes at its first byte.
  ##     Same pointers `initRenderer` set, offset by run's start.
  let run = runOfRibbons(meshes.ribbons, is_overlay)
  if run.count == 0: return
  gl.bindVertexArray(renderer.array_ribbon)
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_ribbon_records)
  pointViews(
    gl.Sizei(sizeof(RibbonRecord)),
    VIEWS_RIBBON,
    is_instanced = true,
    base = run.first * sizeof(RibbonRecord),
  )
  gl.drawArraysInstanced(gl.TRIANGLES, 0, gl.Sizei(COUNT_CORNERS_RIBBON), gl.Sizei(run.count))


func runOfRings(rings: RingMesh, is_overlay: bool): tuple[first, count: int] =
  ## Say which stretch of ring records belongs to which pass; `runMesh`'s rule.
  let split =
    if rings.index_overlay.isSome: clamp(rings.index_overlay.get, 0, rings.count)
    else: rings.count
  if is_overlay: (first: split, count: rings.count - split)
  else: (first: 0, count: split)


proc drawRingRun(renderer: Renderer, meshes: Meshes, is_overlay: bool) =
  ## Draw one run of already-uploaded ring records, each instance whole plane rim.
  ##   Re-points instance attributes at run's first byte, `drawRibbonRun`'s rule.
  ##   Mirrors `gl.ts`'s `drawRings`.
  let run = runOfRings(meshes.rings, is_overlay)
  if run.count == 0: return
  gl.bindVertexArray(renderer.array_ring)
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_ring_records)
  pointViews(
    gl.Sizei(sizeof(RingRecord)),
    VIEWS_RING,
    is_instanced = true,
    base = run.first * sizeof(RingRecord),
  )
  gl.drawArraysInstanced(gl.TRIANGLES, 0, gl.Sizei(COUNT_CORNERS_RING), gl.Sizei(run.count))


func runMesh(mesh: Mesh, is_overlay: bool): tuple[first, count: int] =
  ## Say which stretch of one mesh belongs to depth-tested run or to overlay run.
  ##   Empty where mesh has no such run, ordinary case for overlay; see
  ##   `mesh.Mesh.index_overlay`.
  let split =
    if mesh.index_overlay.isSome: clamp(mesh.index_overlay.get, 0, mesh.count_vertices)
    else: mesh.count_vertices
  if is_overlay: (first: split, count: mesh.count_vertices - split)
  else: (first: 0, count: split)


proc drawPointRun(renderer: Renderer, meshes: Meshes, is_overlay: bool) =
  ## Draw one run of already-uploaded point records, each instance one disc.
  ##   Re-points instance attributes at run's first byte, `drawRibbonRun`'s rule.
  ##   Mirrors `gl.ts`'s `drawPoints`.
  let run = runMesh(meshes.points, is_overlay)
  if run.count == 0: return
  gl.bindVertexArray(renderer.array_points)
  gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_points)
  pointViews(
    gl.Sizei(sizeof(Vertex)),
    VIEWS_POINT,
    is_instanced = true,
    base = run.first * sizeof(Vertex),
  )
  gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, gl.Sizei(COUNT_CORNERS_POINT), gl.Sizei(run.count))


func runsOfVeils(veils: VeilRuns, is_overlay: bool): tuple[begin, until: int] =
  ## Say which stretch of veil runs belongs to which pass: `runMesh`'s rule at run grain.
  ##   Run never straddles mark; see `mesh.VeilRuns`.
  let split =
    if veils.index_overlay.isSome: clamp(veils.index_overlay.get, 0, veils.count)
    else: veils.count
  if is_overlay: (begin: split, until: veils.count)
  else: (begin: 0, until: split)


proc drawVeilRun(renderer: Renderer, run: VeilRun) =
  ## Draw one run of veils through its kind's program.
  ##   Re-points instance views at run's first byte, as `drawRibbonRun` does.
  case run.kind
  of VeilKind.Disc:
    gl.useProgram(renderer.program_disc)
    gl.bindVertexArray(renderer.array_disc)
    gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_disc_records)
    pointViews(
      gl.Sizei(sizeof(DiscRecord)),
      VIEWS_DISC,
      is_instanced = true,
      base = int(run.first) * sizeof(DiscRecord),
    )
    gl.drawArraysInstanced(gl.TRIANGLES, 0, gl.Sizei(COUNT_CORNERS_DISC), gl.Sizei(run.count))
  of VeilKind.Dome:
    gl.useProgram(renderer.program_dome)
    gl.bindVertexArray(renderer.array_dome)
    gl.bindBuffer(gl.ARRAY_BUFFER, renderer.buffer_dome_records)
    pointViews(
      gl.Sizei(sizeof(DomeRecord)),
      VIEWS_DOME,
      is_instanced = true,
      base = int(run.first) * sizeof(DomeRecord),
    )
    gl.drawArraysInstanced(gl.TRIANGLES, 0, gl.Sizei(COUNT_CORNERS_DOME), gl.Sizei(run.count))


proc drawVeilRuns(renderer: Renderer, meshes: Meshes, is_overlay: bool) =
  ## Walk one pass's stretch of veil draw order, drawing each run through its program.
  ##   Two veils then blend in order scene emitted them.
  ##   Mirrors `gl.ts`'s `drawVeilRuns`.
  let (begin, until) = runsOfVeils(meshes.veils, is_overlay)
  for i in begin..<until: renderer.drawVeilRun(meshes.veils.runs[i])


func isHoldingOverlay(meshes: Meshes): bool =
  ## Report whether anything in this set asked to be drawn over rest of it.
  if runOfRibbons(meshes.ribbons, is_overlay = true).count > 0: return true
  if runOfRings(meshes.rings, is_overlay = true).count > 0: return true
  if runMesh(meshes.points, is_overlay = true).count > 0: return true
  let (begin, until) = runsOfVeils(meshes.veils, is_overlay = true)
  until > begin


proc drawMeshes*(
  renderer: Renderer, meshes: Meshes, view_projection: Matrix4, scale: DrawScale, aspect: float
) =
  ## Draw every mesh, opaque kinds before translucent ones, then overlay over both.
  ##   Takes frame's `DrawScale` because ribbon program needs camera.
  ##     Widening, near clip and screen-constant width run in its vertex shader, fed by
  ##     fields `mesh.expandRibbon` reads.
  ##   Takes `aspect`, width over height, because disc program spans its box in view.
  ##   Overlay is second pass over every kind, not tail on each one.
  ##     Tail leaves selected line over other lines and still tinted by plane's veil.
  ##       Veil is later kind, and overlay run writes no depth for it to be rejected against.
  ##   Overlay is drawn against depth buffer cleared first, not with test off.
  ##     Nothing unselected is left to reject against.
  ##       So selected object shows through whatever stands before it.
  ##     Selected objects still reject one another by depth.
  # Matrix as `float32` once; eye is about view origin, as records are: its remainder.
  let
    flat = view_projection.flattened
    eye = scale.eye
  gl.useProgram(renderer.program_ribbon)
  gl.uniformMatrix4fv(renderer.location_ribbon_view_projection, 1, gl.FALSE, unsafeAddr flat[0])
  gl.uniform3f(renderer.location_ribbon_eye, gl.Float(eye.x), gl.Float(eye.y), gl.Float(eye.z))
  gl.uniform3f(renderer.location_ribbon_forward,
    gl.Float(scale.forward.x), gl.Float(scale.forward.y), gl.Float(scale.forward.z))
  gl.uniform1f(renderer.location_ribbon_depth_near, gl.Float(scale.depthNear))
  gl.uniform1f(renderer.location_ribbon_tangent, gl.Float(scale.tangentHalfView))
  gl.uniform1f(renderer.location_ribbon_height, gl.Float(scale.heightPixels))
  # Set furniture fog's two radii, for fragment stage's fade.
  #   One schedule per frame, from same rule placement cuts chords with.
  let fog = fogFurnitureFor(scale.extentFurniture)
  gl.uniform1f(renderer.location_ribbon_fog_full, gl.Float(fog.radius_full))
  gl.uniform1f(renderer.location_ribbon_fog_gone, gl.Float(fog.radius_gone))
  gl.uniform1f(renderer.location_ribbon_depth_log, gl.Float(scale.depthLog))
  # Camera's own axes and guard's width, which ribbon is cut to; see `mesh.FACTOR_GUARD`.
  gl.uniform3f(renderer.location_ribbon_right, gl.Float(scale.axis_right.x),
    gl.Float(scale.axis_right.y), gl.Float(scale.axis_right.z))
  gl.uniform3f(renderer.location_ribbon_up, gl.Float(scale.axis_up.x),
    gl.Float(scale.axis_up.y), gl.Float(scale.axis_up.z))
  gl.uniform1f(renderer.location_ribbon_factor_guard, gl.Float(FACTOR_GUARD))
  renderer.uploadRibbons(meshes)

  # Give point program ribbon program's camera and both screen axes.
  #   Disc is spanned across them at centre's depth; see `mesh.radiusDrawnAt`.
  gl.useProgram(renderer.program)
  gl.uniformMatrix4fv(renderer.location_view_projection, 1, gl.FALSE, unsafeAddr flat[0])
  gl.uniform3f(renderer.location_point_eye, gl.Float(eye.x), gl.Float(eye.y), gl.Float(eye.z))
  gl.uniform3f(renderer.location_point_forward,
    gl.Float(scale.forward.x), gl.Float(scale.forward.y), gl.Float(scale.forward.z))
  gl.uniform3f(renderer.location_point_right,
    gl.Float(scale.axis_right.x), gl.Float(scale.axis_right.y), gl.Float(scale.axis_right.z))
  gl.uniform3f(renderer.location_point_up,
    gl.Float(scale.axis_up.x), gl.Float(scale.axis_up.y), gl.Float(scale.axis_up.z))
  gl.uniform1f(renderer.location_point_depth_near, gl.Float(scale.depthNear))
  gl.uniform1f(renderer.location_point_tangent, gl.Float(scale.tangentHalfView))
  gl.uniform1f(renderer.location_point_height, gl.Float(scale.heightPixels))
  gl.uniform1f(
    renderer.location_point_diameter_least,
    gl.Float(DIAMETER_POINT_LEAST * scaleScreen()),  # Height below is counted in pixels of screen.
  )
  gl.uniform1f(renderer.location_point_ambient, gl.Float(FRACTION_AMBIENT_SHADE))
  gl.uniform1f(renderer.location_point_depth_log, gl.Float(scale.depthLog))
  renderer.uploadPoints(meshes)

  # Give both veil programs this frame's matrix before run walk.
  #   Walk switches between them per run.
  gl.useProgram(renderer.program_disc)
  gl.uniform1f(renderer.location_disc_depth_near, gl.Float(scale.depthNear))
  gl.uniform1f(renderer.location_disc_depth_log, gl.Float(scale.depthLog))
  gl.uniform3f(renderer.location_disc_eye, gl.Float(eye.x), gl.Float(eye.y), gl.Float(eye.z))
  gl.uniform3f(renderer.location_disc_forward,
    gl.Float(scale.forward.x), gl.Float(scale.forward.y), gl.Float(scale.forward.z))
  gl.uniform3f(renderer.location_disc_right,
    gl.Float(scale.axis_right.x), gl.Float(scale.axis_right.y), gl.Float(scale.axis_right.z))
  gl.uniform3f(renderer.location_disc_up,
    gl.Float(scale.axis_up.x), gl.Float(scale.axis_up.y), gl.Float(scale.axis_up.z))
  gl.uniform1f(renderer.location_disc_tangent, gl.Float(scale.tangentHalfView))
  gl.uniform1f(renderer.location_disc_aspect, gl.Float(aspect))
  gl.useProgram(renderer.program_dome)
  gl.uniformMatrix4fv(renderer.location_dome_view_projection, 1, gl.FALSE, unsafeAddr flat[0])
  gl.uniform1f(renderer.location_dome_depth_near, gl.Float(scale.depthNear))
  gl.uniform1f(renderer.location_dome_depth_log, gl.Float(scale.depthLog))
  # Give ring program ribbon program's whole camera.
  #   Rim is widened in screen space by very rule line is.
  gl.useProgram(renderer.program_ring)
  gl.uniformMatrix4fv(renderer.location_ring_view_projection, 1, gl.FALSE, unsafeAddr flat[0])
  gl.uniform3f(renderer.location_ring_eye, gl.Float(eye.x), gl.Float(eye.y), gl.Float(eye.z))
  gl.uniform3f(renderer.location_ring_forward,
    gl.Float(scale.forward.x), gl.Float(scale.forward.y), gl.Float(scale.forward.z))
  gl.uniform1f(renderer.location_ring_depth_near, gl.Float(scale.depthNear))
  gl.uniform1f(renderer.location_ring_tangent, gl.Float(scale.tangentHalfView))
  gl.uniform1f(renderer.location_ring_height, gl.Float(scale.heightPixels))
  gl.uniform1f(renderer.location_ring_depth_log, gl.Float(scale.depthLog))
  gl.uniform3f(renderer.location_ring_right, gl.Float(scale.axis_right.x),
    gl.Float(scale.axis_right.y), gl.Float(scale.axis_right.z))
  gl.uniform3f(renderer.location_ring_up, gl.Float(scale.axis_up.x),
    gl.Float(scale.axis_up.y), gl.Float(scale.axis_up.z))
  gl.uniform1f(renderer.location_ring_factor_guard, gl.Float(FACTOR_GUARD))
  renderer.uploadVeils(meshes)

  # Draw opaque kinds first, so they own depth buffer.
  gl.useProgram(renderer.program_ribbon)
  renderer.drawRibbonRun(meshes, is_overlay = false)
  gl.useProgram(renderer.program_ring)
  renderer.drawRingRun(meshes, is_overlay = false)
  gl.useProgram(renderer.program)
  renderer.drawPointRun(meshes, is_overlay = false)

  # Draw veils without writing depth, so objects stay visible through them.
  gl.depthMask(gl.FALSE)
  renderer.drawVeilRuns(meshes, is_overlay = false)
  gl.depthMask(gl.TRUE)

  # Draw overlay over all of it, against depth cleared first.
  #   With test off, emission order decided among selected objects.
  #     Planet selected after its moon buried moon standing in front of it.
  #   Veils write no depth here either, as above.
  if meshes.isHoldingOverlay:
    gl.clear(gl.DEPTH_BUFFER_BIT)
    gl.useProgram(renderer.program_ribbon)
    renderer.drawRibbonRun(meshes, is_overlay = true)
    gl.useProgram(renderer.program_ring)
    renderer.drawRingRun(meshes, is_overlay = true)
    gl.useProgram(renderer.program)
    renderer.drawPointRun(meshes, is_overlay = true)
    gl.depthMask(gl.FALSE)
    renderer.drawVeilRuns(meshes, is_overlay = true)
    gl.depthMask(gl.TRUE)
  gl.bindVertexArray(0)



#[ Frame Capture ]#

proc capturePixels*(width, height: int; pixels: var openArray[uint8]) =
  ## Read framebuffer back as tightly packed RGB triples, first row nearest bottom.
  ##   Caller owns fixed storage, sized to largest export this build allows.
  ##   Window resized past that bound fails loudly rather than silently reallocating.
  ##   Frame that nobody was to look at holds no pixel, so reading one fails loudly too.
  let count = width * height * 3
  doAssert gl.isEnabled(gl.RASTERIZER_DISCARD) == gl.FALSE,
    "Frame that is read must be drawn as one that somebody looks at; got one thrown away."
  doAssert len(pixels) >= count,
    &"Readback buffer must hold {count} bytes; got `{len(pixels)}`."
  gl.pixelStorei(gl.PACK_ALIGNMENT, 1)
  gl.readPixels(0, 0, gl.Sizei(width), gl.Sizei(height), gl.RGB, gl.UNSIGNED_BYTE, addr pixels[0])

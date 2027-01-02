## Do once what person waits on visualiser for, so `koch check-costs` can count it.
##   Frame, hover and edit run over largest demo, which is slowest scene that button opens.
##   Demo itself, search and frames after pick run over default demo.
##     Each does same work for each object, and largest demo asked 50 million instructions of them.
##     Cost: work that only larger scene starts, as past some bound, stays unseen.
##   Frame here is walk of `main.renderFrame` with its `assembleMeshes`, and of
##       `bridge.nimBuildFrame` with its outlines.
##     None of them runs without window or page, so probe makes their calls itself.
##     Cost: step that front-end alone takes stays unseen: layout, upload, flattening, text.
##     Cost: so do three small steps of both: focus dropped with its object, drag, and outline of
##         hover and hold.
##   Each probe takes same scene, place of eye and time, so it does same work in each run.
##   Cost: page runs JavaScript of these calls, and nothing here counts that.
##     Drive counts what page does in frame (`tools/drive/counted.ts`).
##   Scene file is left out, since probe reads no path.
##   Routines of `glazier` are left out, since each asks OpenGL or window, and no probe opens one.
##     `--timings` times whole frame of window, system and driver among it.
##     Unprobed: attachShader, bindAttribLocation, bindBuffer, bindFramebuffer: call of OpenGL.
##     Unprobed: bindRenderbuffer, bindVertexArray, blendFunc, blitFramebuffer: call of OpenGL.
##     Unprobed: bufferData, checkFramebufferStatus, clear, clearColor: call of OpenGL.
##     Unprobed: clientWaitSync, compileShader, createProgram, createShader: call of OpenGL.
##     Unprobed: deleteShader, deleteSync, depthFunc, depthMask, disable: call of OpenGL.
##     Unprobed: drawArraysInstanced, enable, enableVertexAttribArray, fenceSync: call of OpenGL.
##     Unprobed: framebufferRenderbuffer, genBuffers, genFramebuffers: call of OpenGL.
##     Unprobed: genRenderbuffers, genVertexArrays, getAttribLocation: call of OpenGL.
##     Unprobed: getProgramInfoLog, getProgramiv, getShaderInfoLog, getShaderiv: call of OpenGL.
##     Unprobed: getUniformLocation, isEnabled, linkProgram, pixelStorei: call of OpenGL.
##     Unprobed: readPixels, renderbufferStorageMultisample, shaderSource: call of OpenGL.
##     Unprobed: uniform1f, uniform3f, uniformMatrix4fv, useProgram: call of OpenGL.
##     Unprobed: vertexAttribDivisor, vertexAttribPointer, viewport: call of OpenGL.
##     Unprobed: followScale, handle, present, scale, sizeDrawn, sizeLaid: window, each frame.
##     Unprobed: takeEvent: window, each frame.
##     Unprobed: context, fit, openWindow, setHint, show, waitScreen: window, once as it opens.
##     Unprobed: answer, ask, getModState, setClipboardText, setMarkedText: act of person.
##     Unprobed: touchDevice: act of person.
##     Unprobed: add, finish, initFilm, initSave, writePng: file, once for each save.
##     Unprobed: getWindowSize, postEvent, pushEvent, resize, setModState, windowId: scripted run.

{.experimental: "strictFuncs".}

import std/[options, strformat]

import pga
import tallier/probes

import ../src/pga_visualiser/[
  camera, framing, history, interaction, mesh, orrery, outline, picking, scene, selection,
  tessellate, wording,
]


const  #  Fix size of view, time of frames and letters typed.
  (WIDTH, HEIGHT) = (1280, 800)  ## Set size of view, in pixels: window opens so.
  SECONDS_GROWN = 100.0  ## Set time of each frame, long after last object grew to its size.
  SECONDS_FRAME = 1.0 / 60.0  ## Set time that comet of each pick travels since last frame.
  QUERY = "e"  ## Give first letter that person types to search, which leaves most rows.


var  #  Hold state of front-end in globals, since their size would cross stack; probes write it.
  SCENE_PROBED: Scene
  CAMERA_PROBED = initCameraDefault(WIDTH, HEIGHT)
  POINTER = none(PointerPick)
  TIMELINE: History
  INTERACTION_PROBED = Interaction(is_enabled: true)
  PICKED: Selection
  TWEEN: CameraTween
  PULSE: PulseClock
  PLACED: PlacementsWhole
  SCALE: DrawExtent
  VIEW: Matrix4
  MESHES_FURNITURE, MESHES_SCENE: Meshes
  SCRATCH: DrawScratch
  MARKS: array[OBJECTS_MAX, bool]
  HANDLES: array[OBJECTS_MAX, int]
  OUTLINE_SHAPED: Outline
  COUNT_MARKED, COUNT_FOUND = 0  # Count what frame marked, and what search kept.


proc drawWhereSeen(handle: int, bounds: ViewBounds) =
  ## Emit one object as frame placed it, where view holds any of it.
  if not PLACED[handle].isPointInView(SCENE_PROBED.radiusAt(handle), bounds): return
  discard MESHES_SCENE.tessellateObject(
    PLACED[handle],
    SCENE_PROBED.inkAt(handle).colour,
    SCALE,
    animationProgress(SECONDS_GROWN, SCENE_PROBED.bornAt(handle)),
    SCENE_PROBED.radiusAt(handle),
  )


proc drawFrame(now: float) =
  ## Make records and outlines of one frame at time `now`, as window orders them.
  ##   Page makes matrix after records, and same work of it.
  ##   Extent, matrix and placements end in globals of frame, as each reader of frame takes them.
  let aspect = WIDTH / HEIGHT
  COUNT_MARKED = 0

  # Carry camera on toward what was picked, then place each object and measure view.
  TWEEN.advance(CAMERA_PROBED, now, easeOutCubic)
  PLACED.placeEvery(SCENE_PROBED)
  let reach_scene = PLACED.reachFar(SCENE_PROBED)
  var (eye, frame) = CAMERA_PROBED.moveOriginView
  CAMERA_PROBED.reach_near = PLACED.reachNear(
    SCENE_PROBED, CAMERA_PROBED.viewSidesFor(eye, frame, aspect, HEIGHT)
  )
  SCALE = CAMERA_PROBED.drawExtentFor(eye, frame, HEIGHT, reach_scene)
  let motor_offered = CAMERA_PROBED.motor
  TWEEN.offerAim(
    CAMERA_PROBED,
    SCENE_PROBED,
    PICKED,
    none(Preview),
    SCALE,
    WIDTH,
    HEIGHT,
    now,
    ANIMATION_SECONDS,
    POINTER,
    placed = PLACED,
  )
  if CAMERA_PROBED.motor != motor_offered: (eye, frame) = CAMERA_PROBED.sight
  VIEW = CAMERA_PROBED.initMatrixViewProjection(eye, frame, aspect)
  let bounds = CAMERA_PROBED.viewBoundsFor(eye, frame, aspect, HEIGHT, reach_scene)

  # Lay grids and axes, which stand under scene.
  MESHES_FURNITURE.clearMeshes
  MESHES_FURNITURE.addLatticesPicked(SCRATCH, SCALE, SCENE_PROBED, PICKED, PLACED)
  MESHES_FURNITURE.addAxes(SCRATCH, SCALE.extentFurniture, SCALE)

  # Emit whole sky, then each other object that view holds, then picks over them.
  MESHES_SCENE.clearMeshes
  PICKED.markOnto(MARKS)
  for is_sky in [true, false]:
    for handle in 0..<SCENE_PROBED.bound:
      if not SCENE_PROBED.isAlive(handle) or MARKS[handle]: continue
      if (PLACED[handle].kind == Case.PlaneEverywhere) == is_sky: handle.drawWhereSeen(bounds)
  MESHES_SCENE.markOverlay
  for position in 0..<PICKED.len: PICKED.at(position).drawWhereSeen(bounds)
  PICKED.markOnto(MARKS, is_marked = false)

  # Shape outline of each pick, whose comet travels on.
  for position in 0..<PICKED.len:
    let handle = PICKED.at(position)
    if not outlineFor(
      PLACED[handle],
      SCENE_PROBED.radiusAt(handle),
      SCALE,
      CAMERA_PROBED,
      VIEW,
      WIDTH,
      HEIGHT,
      OUTLINE_SHAPED,
      travel = some(PULSE.travelAt(handle)),
    ): continue
    PULSE.advance(handle, OUTLINE_SHAPED, SECONDS_FRAME)
    inc COUNT_MARKED


proc drawWhole() {.apart.} = drawFrame(SECONDS_GROWN)
  ## Draw frame with nothing picked, as each frame of demo is until person picks.


proc drawPicked() {.apart.} = drawFrame(SECONDS_GROWN)
  ## Draw first frame after person picked every object: it aims camera at all, and marks each.
  ##   No grid stands in it, since last planes picked are too far off to show any.


proc drawEasing() {.apart.} = drawFrame(SECONDS_GROWN + 0.5 * ANIMATION_SECONDS)
  ## Draw frame halfway on camera's way to plane just picked, whose grid it lays.


proc hoverSol() {.apart.} =
  ## Find object under pointer, where most objects stand under it.
  INTERACTION_PROBED.updateHover(SCENE_PROBED, CAMERA_PROBED, SCALE, VIEW, WIDTH, HEIGHT, PLACED)


proc joinObjects() {.apart.} =
  ## Join two points to line, preview it, add it, and record step to undo.
  let joined = SCENE_PROBED.previewApplying(Operation.Wedge, 0, 1).get
  SCENE_PROBED.addObject(joined.geometry, "m", SCENE_PROBED.inkNext, SECONDS_GROWN, joined.anchor)
  TIMELINE.record(SCENE_PROBED, CAMERA_PROBED)


proc undoJoin() {.apart.} = TIMELINE.undo(SCENE_PROBED, CAMERA_PROBED, PICKED)
  ## Take step back with every object picked, so each pick is read against both scenes.


proc searchObjects() {.apart.} =
  ## Find each object whose name or kind holds letter typed, as list does after each key.
  COUNT_FOUND = SCENE_PROBED.handlesMatching(QUERY, LANGUAGE_DEFAULT, HANDLES, []).count_matched


proc openDemo() {.apart.} = SCENE_PROBED.showOrrery(CAMERA_PROBED, WIDTH, HEIGHT)
  ## Build default demo and stand camera before it, as its button does.


proc pickEvery() =
  ## Pick each object of scene, as key that picks all does.
  PICKED.clear
  for handle in 0..<SCENE_PROBED.bound:
    if SCENE_PROBED.isAlive(handle): PICKED.toggle handle


proc handlePlane(): int =
  ## Find first plane that stands somewhere, as last frame placed it.
  for handle in 0..<SCENE_PROBED.bound:
    if SCENE_PROBED.isAlive(handle) and PLACED[handle].kind == Case.PlaneOn: return handle
  quit "Demo must hold plane that stands somewhere."


proc main() =
  ## Run each probe once, and leave by failure where one leaves no trace of its work.
  # Draw, hover and edit largest demo.
  SCENE_PROBED.showOrrery(CAMERA_PROBED, WIDTH, HEIGHT, ScaleOrrery.Catalogue)
  TIMELINE.initHistory(SCENE_PROBED, CAMERA_PROBED)
  drawWhole()
  if MESHES_SCENE.countCorners == 0: quit "Frame must draw some object."
  let ribbons_axes = MESHES_FURNITURE.ribbons.count
  INTERACTION_PROBED.updateCursor(WIDTH / 2, HEIGHT / 2)
  hoverSol()
  if INTERACTION_PROBED.index_hover.isNone: quit "Pointer must stand over some object."
  joinObjects()
  if SCENE_PROBED.len != countObjects(ScaleOrrery.Catalogue) + 1 or not TIMELINE.isUndoable:
    quit &"Join must add one line, and step to undo; got `{SCENE_PROBED.len}` objects."
  pickEvery()
  undoJoin()
  if PICKED.len != countObjects(ScaleOrrery.Catalogue):
    quit &"Step back must drop joined line from picks; got `{PICKED.len}` picks."

  # Open default demo, then search it and pick each object of it.
  openDemo()
  if SCENE_PROBED.len != countObjects(SCALE_ORRERY_DEFAULT):
    quit &"Demo must open whole; got `{SCENE_PROBED.len}` objects."
  searchObjects()
  if COUNT_FOUND == 0: quit "Search must find some object."
  pickEvery()
  drawPicked()
  if COUNT_MARKED == 0: quit "Frame must mark some pick."

  # Pick one plane, draw frame that aims camera at it, then one on its way there.
  PICKED.clear
  PICKED.toggle handlePlane()
  drawFrame(SECONDS_GROWN)
  let motor_aimed = CAMERA_PROBED.motor
  drawEasing()
  if CAMERA_PROBED.motor == motor_aimed: quit "Frame must carry camera on its way."
  if MESHES_FURNITURE.ribbons.count <= ribbons_axes: quit "Frame must lay grid of picked plane."


main()

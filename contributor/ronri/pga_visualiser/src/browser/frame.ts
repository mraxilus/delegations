// Frame loop driving upload and draw; not Nim because these reach browser APIs Nim's JS backend
//   does not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Frame loop -- pull one frame's tessellated vertices and view-projection */
/* matrix out of compiled Nim module and upload them straight to GL.       */
/* ---------------------------------------------------------------------- */

let ms_refresh_ui = 0;

/** Measure stages while their rows show, and both sides while their branch stands open too.
 *
 *  Asked last in each frame, once page asked for its next one: loop that hears what browser did
 *    must run after page's own callback; see `followFrames` in bridge.
 */
function measureShown() {
  const is_shown = isDiagnosticsShown();
  nimMeasureStages(is_shown);
  nimMeasureSides(is_shown && isPhaseShown('placing'));
}

// Draw one frame, and nothing else. Split out of `frame()` so PNG button can draw and.
//   read back **inside its own click**, without also re-running per-tick simulation that
//   frame() does around it. Mirrors `main.renderFrame`, which is split same way and
//   for same reason: desktop's storyboard capture drives it directly too.
function renderFrame(now_seconds: number) {
  resize();
  const aspect = canvas.width / canvas.height;

  const data = nimBuildFrame(
    aspect, now_seconds, canvas.height, is_axes_shown, is_grid_shown,
  );
  // Keep how many objects of each kind frame drew, for count beside each row's name.
  //   Latest rather than mean: mean count would lag deletion, and read as scene that still
  //   holds what it no longer does.
  for (const name in COUNTS_DIAGNOSTIC) {
    const field = COUNTS_DIAGNOSTIC[name];
    if (field === undefined) continue;
    count_phase[name] = data[field] as number;
  }
  count_points_culled = data.count_points_culled;

  // **Every frame builds, uploads and draws, still or moving.** Still frame could skip all.
  //   three where nothing moved, and reader would rather still and moving frames cost alike
  //   than have still ones cheap; see `PROVENANCE.md`, Render paths.
  nimEnterStage(StageFrame.Upload);
  const ratio_pixel = ratioPixel();
  gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);

  // Ribbon program's camera, once frame:
  //   widening runs in its vertex shader now, fed by exactly DrawScale fields mesh.expandRibbon
  //   reads.
  gl.useProgram(program_ribbon);
  gl.uniformMatrix4fv(ribbon_uniforms.model_view_projection, false, data.view_projection);
  gl.uniform3f(ribbon_uniforms.eye, data.camera_eye_x, data.camera_eye_y, data.camera_eye_z);
  gl.uniform3f(ribbon_uniforms.forward,
    data.camera_forward_x, data.camera_forward_y, data.camera_forward_z);
  gl.uniform1f(ribbon_uniforms.depth_near, data.camera_depth_near);
  gl.uniform1f(ribbon_uniforms.tangent, data.camera_tangent_half_view);
  gl.uniform1f(ribbon_uniforms.height, data.camera_height_pixels);
  // Furniture fog's two radii, for fragment stage's fade of fogged records.
  gl.uniform1f(ribbon_uniforms.fog_full, data.fog_radius_full);
  gl.uniform1f(ribbon_uniforms.fog_gone, data.fog_radius_gone);
  gl.uniform1f(ribbon_uniforms.depth_log, data.camera_depth_log);
  // Camera's own axes and guard's width, which ribbon is cut to; see `mesh.FACTOR_GUARD`.
  gl.uniform3f(ribbon_uniforms.right,
    data.camera_right_x, data.camera_right_y, data.camera_right_z);
  gl.uniform3f(ribbon_uniforms.up, data.camera_up_x, data.camera_up_y, data.camera_up_z);
  gl.uniform1f(ribbon_uniforms.factor_guard, FACTOR_GUARD);

  // World furniture first, with normal depth test/write.
  //   Mirrors renderer.nim's own drawMeshes(MESHES_FURNITURE, ...) call exactly.
  const count_furniture =
    uploadBuffer(data.furniture_ribbon_vertices, buffers.ribbon_furniture, 16);
  drawRibbons(buffers.ribbon_furniture, count_furniture, 0, false);

  // Draw scene objects last, opaque kinds before translucent veils.
  //   Depth writes off for veils, so translucent plane never occludes line or point
  //   that happens to sit behind it; it only tints over whatever was already drawn
  //   there.
  //   Mirrors renderer.nim's own drawMeshes(MESHES_SCENE, ...) call exactly.
  const count_ribbon = uploadBuffer(data.ribbon_vertices, buffers.ribbon, 16);
  drawRibbons(buffers.ribbon, count_ribbon, data.ribbon_over, false);
  // Draw plane rims, one record each, straight after lines they are drawn like.
  //   Widening is ribbon program's own, so this program takes same six camera uniforms
  //   and same pass.
  gl.useProgram(program_ring);
  gl.uniformMatrix4fv(ring_uniforms.model_view_projection, false, data.view_projection);
  gl.uniform3f(ring_uniforms.eye, data.camera_eye_x, data.camera_eye_y, data.camera_eye_z);
  gl.uniform3f(ring_uniforms.forward,
    data.camera_forward_x, data.camera_forward_y, data.camera_forward_z);
  gl.uniform1f(ring_uniforms.depth_near, data.camera_depth_near);
  gl.uniform1f(ring_uniforms.tangent, data.camera_tangent_half_view);
  gl.uniform1f(ring_uniforms.height, data.camera_height_pixels);
  gl.uniform1f(ring_uniforms.depth_log, data.camera_depth_log);
  gl.uniform3f(ring_uniforms.right, data.camera_right_x, data.camera_right_y, data.camera_right_z);
  gl.uniform3f(ring_uniforms.up, data.camera_up_x, data.camera_up_y, data.camera_up_z);
  gl.uniform1f(ring_uniforms.factor_guard, FACTOR_GUARD);
  const count_ring = uploadBuffer(data.ring_records, buffers.ring, 14);
  drawRings(count_ring, data.ring_over, false);
  // Point program's camera, once per frame, with both screen axes disc spans.
  //   Least diameter scaled by device pixel ratio, since `uHeightPixels` is framebuffer's.
  gl.useProgram(program);
  gl.uniformMatrix4fv(point_uniforms.model_view_projection, false, data.view_projection);
  gl.uniform3f(point_uniforms.eye, data.camera_eye_x, data.camera_eye_y, data.camera_eye_z);
  gl.uniform3f(point_uniforms.forward,
    data.camera_forward_x, data.camera_forward_y, data.camera_forward_z);
  gl.uniform3f(point_uniforms.right,
    data.camera_right_x, data.camera_right_y, data.camera_right_z);
  gl.uniform3f(point_uniforms.up, data.camera_up_x, data.camera_up_y, data.camera_up_z);
  gl.uniform1f(point_uniforms.depth_near, data.camera_depth_near);
  gl.uniform1f(point_uniforms.tangent, data.camera_tangent_half_view);
  gl.uniform1f(point_uniforms.height, data.camera_height_pixels);
  gl.uniform1f(point_uniforms.diameter_least, DIAMETER_POINT_LEAST * ratio_pixel);
  gl.uniform1f(point_uniforms.ambient, AMBIENT_SHADE);
  gl.uniform1f(point_uniforms.depth_log, data.camera_depth_log);
  const count_point = uploadBuffer(data.point_vertices, buffers.point, 8);
  drawPoints(count_point, data.point_over, false);
  // Veils:
  //   one record disc or dome, fanned out by their own vertex shaders and walked in scene order
  //   through run list.
  //   Both programs get this frame's matrix before walk, which switches between them per run.
  //   Disc program takes camera too: its box is spanned in view and its fragments cast
  //   rays from eye.
  gl.useProgram(program_disc);
  gl.uniform1f(uniform_disc_depth_near, data.camera_depth_near);
  gl.uniform1f(uniform_disc_depth_log, data.camera_depth_log);
  gl.uniform3f(uniform_disc_eye, data.camera_eye_x, data.camera_eye_y, data.camera_eye_z);
  gl.uniform3f(uniform_disc_forward,
    data.camera_forward_x, data.camera_forward_y, data.camera_forward_z);
  gl.uniform3f(uniform_disc_right, data.camera_right_x, data.camera_right_y, data.camera_right_z);
  gl.uniform3f(uniform_disc_up, data.camera_up_x, data.camera_up_y, data.camera_up_z);
  gl.uniform1f(uniform_disc_tangent, data.camera_tangent_half_view);
  gl.uniform1f(uniform_disc_aspect, aspect);
  gl.useProgram(program_dome);
  gl.uniformMatrix4fv(uniform_dome_model_view_projection, false, data.view_projection);
  gl.uniform1f(uniform_dome_depth_near, data.camera_depth_near);
  gl.uniform1f(uniform_dome_depth_log, data.camera_depth_log);
  uploadBuffer(data.disc_records, buffers.disc, 13);
  uploadBuffer(data.dome_records, buffers.dome, 8);
  gl.depthMask(false);
  drawVeilRuns(data.veil_runs, data.veil_run_over, false);
  gl.depthMask(true);

  // Draw overlay over all of it, against depth buffer cleared first.
  //   Cleared rather than test turned off: nothing unselected is left to reject against,
  //   so selected object still shows through whatever stands before it, and selected
  //   objects reject one another by depth exactly as main pass does. With test off,
  //   emission order decided among them, and selected planet drawn after its moon
  //   buried moon standing in front of it.
  //   Second pass over every kind rather than tail on each: selected line drawn only
  //   after other lines is still tinted by plane's veil, which is later kind.
  //   Veils write no depth here either, as in main pass.
  //   Mirrors `renderer.drawMeshes`.
  if (data.ribbon_over + data.ring_over + data.point_over + data.veil_run_over > 0) {
    gl.clear(gl.DEPTH_BUFFER_BIT);
    gl.useProgram(program_ribbon);
    drawRibbons(buffers.ribbon, count_ribbon, data.ribbon_over, true);
    gl.useProgram(program_ring);
    drawRings(count_ring, data.ring_over, true);
    gl.useProgram(program);
    drawPoints(count_point, data.point_over, true);
    gl.depthMask(false);
    drawVeilRuns(data.veil_runs, data.veil_run_over, true);
    gl.depthMask(true);
  }
  // Command submission only:
  //   GL runs asynchronously, so what CPU clock can honestly bracket here is upload and draw-call
  //   issue, not GPU's own work.
  nimLeaveStage(StageFrame.Upload);
}

// Tell whether camera moved in frame before, so figures settle on where it came to rest.
let was_view_moving = false;

function frame() {
  // Close last frame before anything of this one runs, as window's loop does.
  nimOpenFrame();
  const now_seconds = now();

  const now_milliseconds = performance.now();
  const seconds_frame = (now_milliseconds - time_frame_last) / 1000;
  time_frame_last = now_milliseconds;

  // Move camera by one frame's worth of whatever key is held, before drawing.
  //   Scaled by frame's own elapsed time, so hold travels same distance on 60 Hz screen
  //   and 144 Hz one.
  //   Which way it moves camera is `interaction.driveHeld`'s to say, never this file's.
  nimDriveHeld(seconds_frame);
  settleTwoFingers();

  // Press that has now lasted long enough selects its object. Checked here rather than by.
  //   timer that fires on its own, so that moment marker finishes filling is
  //   moment selection lands -- `interaction.isHoldMature` is stated against same
  //   progress marker was just drawn at, so two cannot disagree by frame.
  // One question, not two.
  //   Asking "is it mature" beside flag kept here for "have I already acted on that" needs two to
  //   agree, and they stopped agreeing once hold outlived its own release:
  //   this handler clears its flag on lift while hold is still settling and still mature, so next
  //   frame selected object again and toggled it straight back off.
  //   `nimTakeMaturedHold` answers once and never again.
  const handle_matured = nimTakeMaturedHold(now_seconds);
  if (handle_matured >= 0) {
    // Selected, but hold is **kept**:
    //   its marker stays swollen clear of finger for as long as that finger is down, and settles
    //   only once `nimReleaseHold` says it may.
    has_long_press_fired = true; // Still needed, to stop release also reading as tap.
    pickByPointer(handle_matured);
    toggleSelection(handle_matured, position_touch_down);
  }
  // And retire it once that settle is spent, so finished hold stops being drawn at all.
  if (nimIsHoldSpent(now_seconds)) nimCancelHold();

  // Recompute what drag in progress would build, and whether its dwell has come due.
  //   Before frame that previews answer is assembled.
  //   Runs every frame rather than on pointermove alone: dwell is time passing over
  //   cursor that is deliberately still, so there is no move event to hang it off.
  //   Mirrors `main.renderFrame`'s order.
  // Take one dolly and one pick per frame, whatever pointer reported.
  //   Device reporting faster than display would otherwise pay for answers nobody read:
  //   `picking.pickNearest` walks every live handle.
  //   Coalesced here, after `nimDriveHeld` so camera is where this frame will draw it,
  //   and before drag update and build so both read answer this frame's cursor
  //   deserves.
  //   Presses do not come through here.
  //     `pointerdown`, touch-down and `handleTap` each need hover reading before their
  //     own handler returns, since `nimBeginDrag`, `handle_touch_down` and selection are
  //     decided from it, so they pick on spot and are only paths that still do.
  if (notches_wheel !== 0) {
    nimCameraDollyAt(notches_wheel, canvas.clientWidth, canvas.clientHeight);
    notches_wheel = 0;
    is_hover_stale = true; // Camera moved under cursor that did not.
  }
  // Pick in every frame while mouse is pointer, and while camera moves, which hides hover.
  //   Desktop picks every frame, so its hover follows what slides under still cursor and
  //   drops for whole of move; page matches it (repository issue 632).
  //   Finger picks only when it moves, for reason `nimClearHover` gives.
  if (is_hover_stale || is_cursor_mouse || nimIsMovingCamera()) {
    is_hover_stale = false;
    nimUpdateHover(canvas.clientWidth, canvas.clientHeight);
  }

  if (nimDragActive()) nimUpdateDrag(now_seconds);

  renderFrame(now_seconds);

  // Immediately after last draw call and before this callback yields, which is only.
  //   moment drawing buffer is still there to read; see `captureFrameIfAsked`.
  captureFrameIfAsked();

  nimEnterStage(StageFrame.Overlay);
  if (is_overlay_shown) refreshOverlay(cursor_last);
  updateSelectionMenuPosition();
  // Menu placement folded in with markers rather than kept as row of its own: it is.
  //   one early-returning call reading 0.00 in every state but one.
  nimLeaveStage(StageFrame.Overlay);

  // Move scale bar, and figures of camera where they show, with view that they state, as window
  //   does. Each writes only what moved, and still view asks for neither.
  const is_view_moving = nimIsMovingCamera() || nimCameraCarrying();
  if (is_view_moving || was_view_moving) {
    nimEnterStage(StageFrame.Ui);
    refreshRuler();
    if (isViewShown()) refreshCameraFields();
    nimLeaveStage(StageFrame.Ui);
  }
  was_view_moving = is_view_moving;

  // Refresh UI (camera fields, diagnostics) at lower cadence than draw loop.
  //   No visual harm in number lagging frame, and it keeps DOM writes off hot path.
  //   Paced by clock rather than by frame count, so readings settle over same window
  //   they are averaged over however fast or slow machine is drawing.
  //     Fixed frame count is fraction of second on desktop and much longer on
  //     labouring phone, and digits would change at whichever of those reader happened
  //     to be on.
  // Redraw travelling axis at frame's own rate.
  //   Panel refreshes few times second, which would show glide as steps rather than
  //   movement.
  //   Only while it travels, and only while curve is actually on screen. On frame
  //   rather than in idle time, since it is animation; charged to `ui` like rest.
  if (is_axis_gliding && isDiagnosticsShown()) {
    nimEnterStage(StageFrame.Ui);
    drawExceedance();
    nimLeaveStage(StageFrame.Ui);
  }
  const ms_now_ui = performance.now();
  // One stage for every kind of UI work this frame did, opened as often as there is some:
  //   glide redraw above, tick here and slow pass in idle time after all land in same
  //   handle. Objects window settles on frame that scrolled it; rest runs on its own
  //   five-a-second cadence; frame doing neither leaves handle unwritten.
  const is_ticking_ui = ms_now_ui - ms_refresh_ui >= MILLISECONDS_WINDOW_READING;
  if (is_ticking_ui || is_window_stale) {
    nimEnterStage(StageFrame.Ui);
    if (is_ticking_ui) {
      ms_refresh_ui = ms_now_ui;
      refreshCameraFields();
      refreshRuler();
      refreshDiagnostics();
      refreshUndoRedoButtons(); // catches every history-touching path this tick's own
        // click handlers above don't reach directly (add, apply, remove, load demo,
        // scene load/clear).
      refreshAddButton(); // catches paths that fill or empty scene without click.
    }
    // After tick's writes, so layout its rows force serves those writes too.
    settleObjectWindow();
    nimLeaveStage(StageFrame.Ui);
  }

  requestAnimationFrame(frame);
  measureShown();
}

refreshObjectsUI();
refreshUndoRedoButtons();
requestAnimationFrame(frame);

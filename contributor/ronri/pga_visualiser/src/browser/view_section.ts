// Camera numeric fields; not Nim because these reach browser APIs Nim's JS backend does not
//   express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* View panel: camera numeric fields, mirroring panel.layoutView exactly. */
/* ---------------------------------------------------------------------- */

// Motor is value, in grid objects' own coefficients stand in.
//   Each field commits its own coefficient into live motor, which bridge settles on motion
//   it names; see `nimSetCameraMotorAt`.
elementById('cam-motor-name').title = nimWording(Wording.TipViewMotor);
const grid_motor = elementById('cam-motor');
grid_motor.ariaDescription = nimWording(Wording.TipViewMotor);
const fields_motor = buildGradedCoefficientGrid(grid_motor, () => '');
const fields_camera = {
  distance: elementById<HTMLInputElement>('cam-distance'),
  fov: elementById<HTMLInputElement>('cam-fov'),
};
// Readings are read off state, and never typed.
//   Plain text, since `<output>` has screen reader tell each change while camera turns.
const readings_camera = {
  azimuth: elementById('cam-azimuth'),
  elevation: elementById('cam-elevation'),
  speed: elementById('cam-speed'),
};
// Distance shows only with selection, speed only without; see `panel.layoutView`.
const field_distance = elementById('cam-distance-field');
const field_speed = elementById('cam-speed-field');
// Same sentences window's view section hangs on same fields.
readings_camera.azimuth.title = nimWording(Wording.TipViewAzimuth);
readings_camera.elevation.title = nimWording(Wording.TipViewElevation);
readings_camera.speed.title = nimWording(Wording.TipViewSpeed);
fields_camera.distance.title = nimWording(Wording.TipViewDistance);
fields_camera.fov.title = nimWording(Wording.TipViewLens);
// Commit each field once it is left, entered or stepped, then show number camera settled on.
//   Core holds each inside its bounds, as desktop's field does: distance at zero or below
//   lands on near limit, and field of view stays inside 10 to 120 degrees
//   (`camera.distanceHeld`, `camera.fieldOfViewHeld`; repository issue 632).
fields_camera.distance.step = String(nimStepDistance());
fields_camera.fov.step = String(nimStepLens());
followNumber(fields_camera.distance, nimCameraDistance, nimSetCameraDistance, false);
followNumber(fields_camera.fov, nimCameraFov, nimSetCameraFov, false);
// Motor settles on motion that it then names, so its other fields change with one typed.
fields_motor.forEach((field, basis) => {
  followNumber(field, () => nimCameraMotor()[basis] ?? 0, (typed) => {
    nimSetCameraMotorAt(basis, typed);
    writeMotorFields();
  }, false);
});

// Each field's last written value, so still camera formats and writes nothing.
//   Formatting and input writes ran five times second for numbers that had not moved.
//   `NaN` before first tick: equal to nothing, so first comparison always writes.
const camera_written = { distance: NaN, fov: NaN };
const motor_written = new Array<number>(fields_motor.length).fill(NaN);
const readings_written = { azimuth: '', elevation: '', speed: '' };
// Field that takes keyboard is left to person who types there; `followNumber` writes it.
function writeCameraField(name: keyof typeof camera_written, value: number) {
  if (camera_written[name] === value) return;
  if (fields_camera[name] === document.activeElement) return;
  camera_written[name] = value;
  writeNumber(fields_camera[name], value);
}
function writeMotorFields() {
  const motor = nimCameraMotor();
  fields_motor.forEach((field, basis) => {
    const value = motor[basis] ?? 0;
    if (motor_written[basis] === value) return;
    if (field === document.activeElement) return;
    motor_written[basis] = value;
    writeNumber(field, value);
  });
}
function writeReading(name: keyof typeof readings_written, text: string) {
  if (readings_written[name] === text) return;
  readings_written[name] = text;
  rewriteText(readings_camera[name], text);
}

// Report whether figures of camera are on screen: drawer open, and section open inside it.
const section_view = document.querySelector('.section[data-section="view"]');
function isViewShown() {
  return drawer.classList.contains('open') && section_view !== null &&
    section_view.classList.contains('open');
}

// Have each field written afresh in four figures, once it leaves view: field of window keeps text
//   that person gave it only while it is laid out.
let was_view_shown = false;
let was_distance_shown = false;
function forgetGiven(is_view_shown: boolean, is_distance_shown: boolean) {
  if (was_distance_shown && !is_distance_shown) {
    fields_camera.distance.value = '';
    forgetTyping([fields_camera.distance]);
    camera_written.distance = NaN;
  }
  if (was_view_shown && !is_view_shown) {
    const fields = [fields_camera.fov, ...fields_motor];
    fields.forEach((field) => { field.value = ''; });
    forgetTyping(fields);
    camera_written.fov = NaN;
    motor_written.fill(NaN);
  }
  was_view_shown = is_view_shown;
  was_distance_shown = is_distance_shown;
}

function refreshCameraFields() {
  const has_selection = nimSelectionCount() > 0;
  const is_view_shown = isViewShown();
  forgetGiven(is_view_shown, is_view_shown && has_selection);
  field_distance.hidden = !has_selection;
  field_speed.hidden = has_selection;
  writeReading('azimuth', nimCameraAzimuthReading());
  writeReading('elevation', nimCameraElevationReading());
  if (!has_selection) writeReading('speed', nimCameraSpeedReading());
  writeMotorFields();
  writeCameraField('distance', nimCameraDistance());
  writeCameraField('fov', nimCameraFov());
}

// **Asked for here, taken inside frame that draws it.** Context is created without.
//   `preserveDrawingBuffer` (see its own note), so canvas read from task of its own finds
//   drawing buffer already composited and thrown away -- read comes back blank or
//   fails outright, which is image button doing nothing at all. `preserveDrawingBuffer:
//   true` would fix it by making every frame keep copy forever, on phones, to serve
//   button pressed once in session; capturing between last draw call and yield
//   costs nothing and is same capture-then-yield shape `runStoryboard` uses.
//
//   Two theories for moving this into handler instead -- `renderFrame` then synchronous
//   `toDataURL` -- were tried and **both are false**, recorded so they are not re-derived:
//
//   - *It would keep transient activation `navigator.share` needs.* It is not lost:
//     window is around five seconds and spans task boundary. Measured against stub
//     that refuses without `navigator.userActivation.isActive` -- this build passes it.
//   - *It would stop backgrounded tab stranding capture,* since `requestAnimationFrame`
//     stops there. Did not reproduce: tapping and backgrounding page immediately still
//     delivered file.
//
//   With no measured benefit left, asynchronous read wins on cost: `toDataURL` blocks
//   main thread for whole encode, which on phone-sized canvas is most of second of
//   frozen UI.
let is_capture_wanted = false;
elementById('button-export-png').title = nimWording(Wording.TipMenuSaveImage);
elementById('button-export-png').addEventListener('click', askImage);

function askImage() {
  is_capture_wanted = true;
  toast(nimWording(Wording.NoteImageCapturing));
}

function captureFrameIfAsked() {
  if (!is_capture_wanted) return;
  is_capture_wanted = false;
  const [width, height] = [canvas.width, canvas.height];
  canvas.toBlob((blob) => {
    // `toBlob` hands back null where encoding failed. Unchecked, next line threw into.
    //   async callback nobody watches -- silence on top of silence.
    if (blob === null) {
      toast(nimWording(Wording.NoteImageFailed));
      return;
    }
    deliverFile(
      blob, nimWording(Wording.NameFileImage) + '.png', 'image/png',
      nimImageReadyMessage(width, height),
    );
  }, 'image/png');
}

// **One button per size, built from what bridge reports.** Counts are
// `orrery.ScaleOrrery`'s and nothing here knows them: size added or renamed there shows up
// as button without this file or markup being touched. Button is labelled with
// count because count is what reader picking between benchmark scenes is choosing.
for (const scale of nimDemoScales()) {
  const objects = nimDemoObjects(scale);
  const button = document.createElement('button');
  button.className = 'button';
  button.type = 'button';
  button.id = `button-load-demo-${objects}`;
  button.textContent = String(objects);
  button.title = nimDemoWording(objects, scale === nimDemoScaleDefault());
  button.addEventListener('click', (e) => {
    nimBeginAct(Act.Load, e.timeStamp);
    nimLoadDemo(scale, now(), canvas.width, canvas.height);
    toast(nimOrreryMessage(nimSceneCount(), nimSceneCapacity()));
    startAfresh();
    nimFinishAct(Act.Load);
  });
  elementById('button-demo-scales').appendChild(button);
}

// Count work of outline and of moving lattice, in engine with its optimiser off; not Nim
//   because counts come from V8's precise coverage, over DevTools protocol Playwright speaks.
//   Check of cost gates on counts, and time is its budget (Article VII.10): `pins.ts` times
//     same work as budget, and these counts pin each fault.
//   Engine runs its interpreter alone (VII.11): tier that inlines function stops its count.
//     So counted build is not build that ships, and `PROVENANCE.md` says so.
//   Band is zero (VII.12): counted code selects nothing by processor, and every input is held,
//     clock among them, so same build reads same count on every run and every machine.
//   Baselines name build they were counted on, and other build is refused, never compared.

import {
  chromium, type Browser, type CDPSession, type LaunchOptions, type Page,
} from '@playwright/test';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { advanceFrames, simulateClock, waitUntil } from './clock';
import { MARK_LIBRARY } from './frame';
import { pickPlane } from './ground';
import { report } from './report';

/** Engine flags counted page runs under: interpreter alone, so no tier inlines function. */
export const FLAGS_ENGINE_COUNTED = '--no-opt --no-maglev --no-sparkplug';

/** Build that names counted page: browser's version, its engine flags, and compiler release. */
interface BuildCounted {
  chromium: string;
  flags: string;
  nim: string;
}

/** Build each baseline below was counted on: Playwright 1.66.1's, and pinned compiler. */
const BUILD_BASELINE: BuildCounted = {
  chromium: '161.0.8219.4',
  flags: FLAGS_ENGINE_COUNTED,
  nim: '2.4.4',
};

/** Copies and calls of one outline and its pulse for each object of opening scene.
 *
 *  Each baseline is repair's count at current pin, and band is zero; readings, and fault's, are in
 *  `PROVENANCE.md`. Count under baseline passes, and baseline is then counted again.
 *  Copies pin outline written in place too: built whole and held point by point, it read 15,888.
 */
const COPIES_OUTLINE = 6120; // Fault: path summed sample by sample, or outline built whole.
const CALLS_OUTLINE = 30291;

/** Calls, copies and bytes lattice adds to `FRAMES_LATTICE` frames of moving camera. */
const CALLS_LATTICE = 3032192; // Fault: fade sampled at each boundary.
const COPIES_LATTICE = 80906; // Pins copy any change adds, as library's `+` added one per sum.
const BYTES_LATTICE = 219136;

/** Calls and copies of one page frame after each kind is picked, as page's own loop draws it.
 *
 *  Net over whole frame: build, overlay, outline and label. Pins work any change adds where no
 *  span above reads it, as move of library pin can. Opening scene holds points and plane.
 *  Frame counted is `FRAMES_SETTLED + 1` after pick, and camera still eases toward pick on it:
 *  zero slide of still frame added no call to it (measured), so it is no still frame.
 *  Scale bar moves with it, and on frame of plane its label changes too.
 */
const FRAMES_PICKED = [
  { kind: 'point', calls: 23687, copies: 1300 },
  { kind: 'plane', calls: 80001, copies: 2293 },
];

/** Copies of one still page frame with nothing picked, nested and library's included.
 *
 *  Pins each copy any change adds to frame's path. Project's own code makes 33 outermost copies
 *  each frame, at opening scene as at largest demo; library makes 57 here, and more per object.
 */
const COPIES_STILL = 505;

/** Library calls of one still page frame with nothing picked, at opening scene.
 *
 *  Pins each library call change removes from frame, and each it adds: page is library's
 *  benchmark, so frame asks library same work whatever project's own code costs. Count under
 *  baseline fails as count over it does, since cut that skips algebra is fault here.
 */
const CALLS_LIBRARY_STILL = 190;

/** Camera moves, each made outside count, whose next frame is set against still frame after it.
 *
 *  Each is one step of its gesture, made through bridge: orbit, dolly and pan. Still frame
 *  after it stands at pose move left, so two frames differ by motion alone.
 */
const MOVES_CAMERA = [
  { kind: 'turn', verb: 'turns' },
  { kind: 'dolly', verb: 'dollies' },
  { kind: 'pan', verb: 'pans' },
] as const;
const PIXELS_PAN = 20;

/** Factors dolly scales camera's distance by: step in, and step back where object is picked.
 *
 *  Step in breaks framing of plane picked, whose disc fills view, and aim eases camera back.
 *  Ease then moves still frame counted after move.
 */
const FACTOR_DOLLY_IN = 0.9;
const FACTOR_DOLLY_OUT = 1.1;

/** Kinds picked, each on page of its own, in whose frames each camera move is set against still.
 *
 *  Pick adds outline, overlay and aim to each frame. Page is fresh, so camera starts at opening
 *  pose: moves of pairs before would leave pose that aim corrects, which moves still frame.
 */
const KINDS_PAIRED = ['point', 'plane'] as const;

/** Frames waited for camera to stand after pick, whose ease carries it toward picked object. */
const FRAMES_EASE_MOST = 240;

/** Frames in row camera must stand to count as landed after pick.
 *
 *  Pick's ease begins as frame after pick closes (`framing.offerAim` runs after camera
 *  advances), so camera stands across that first frame before it moves. Two more are margin.
 */
const FRAMES_STOOD = 3;

/** Where mouse presses to drag camera, as fraction of canvas: empty space of opening scene. */
const PLACE_PRESS = { x: 0.07, y: 0.91 };

/** Pixels mouse moves for each step of its drag, across and up. */
const PIXELS_DRAG = { x: 12, y: -4 };

/** Steps of drag before one is counted, so drag is under way and press is past. */
const STEPS_DRAG = 4;

/** Buttons mouse drags camera with, each pressed on empty space: left turns, right pans. */
const DRAGS_MOUSE = [
  { button: 'left', verb: 'turns' },
  { button: 'right', verb: 'pans' },
] as const;

/** Function page's frame callback runs on UI tick, five times each second whatever camera does.
 *
 *  Tick reads camera's readings, which ask library; frame it lands on asks more for cadence,
 *  not for motion. So each pair counted starts just after tick, and runs none (`alignTick`).
 */
const NAME_TICK = 'refreshCameraFields';

/** Frames waited for tick at most: its window of 200 ms is 13 frames of 16 ms, with margin. */
const FRAMES_TICK_MOST = 30;

/** Copies of one fill of drawer's pool strip, over every cell of scene's capacity.
 *
 *  Pins two faults, one in each place copy can enter fill.
 *    Strip returned as `seq`, which copies buffer and each of its 15,120 floats: 15,121.
 *    `lent` func of colour, whose `let` copies each cell's colour: 5 for each of 5,040 cells.
 */
const COPIES_POOL = 0;

/** Functions of reference library whose calls differ between still and moving frame, at most
 *  this many named in report; rest are counted.
 */
const NAMES_DIFFERING_MOST = 8;

/** Frames page draws after pick before one is counted, so pick's own first frames pass. */
const FRAMES_SETTLED = 2;

/** Frames lattice is counted over, and turn between two, as `drivePinGrid` turns camera. */
const FRAMES_LATTICE = 9;
const RADIANS_TURN = 0.005;

/** Distance lattice is counted at, as `drivePinGrid` counts it. */
const DISTANCE_LATTICE = 300;

/** Clock each counted frame is built at, in seconds: one value, so no path moves with time. */
const SECONDS_COUNTED = 1;

/** Name JS backend gives its deep copy. */
const NAME_COPY = 'nimCopy';

/** Nimble file, whose requirement names compiler release build driver refuses any other than. */
const PATH_NIMBLE = join(__dirname, '..', '..', 'pga_visualiser.nimble');

/** Calls in page's own script over one counted span. */
interface Calls {
  /** Calls of each function, by name JS backend emits. */
  by_name: Map<string, number>;
  /** Source span of each function reached, as offsets into its script. */
  reached: Array<[number, number]>;
  /** Script those offsets index. */
  script: string;
}

/** Read calls of each function in page's own script since last read; read resets them. */
async function readCalls(devtools: CDPSession, url: string): Promise<Calls> {
  const { result } = await devtools.send('Profiler.takePreciseCoverage');
  const calls: Calls = { by_name: new Map(), reached: [], script: '' };
  for (const script of result) {
    if (script.url !== url) continue;
    for (const one of script.functions) {
      const whole = one.ranges[0];
      if (whole === undefined || whole.count === 0) continue;
      calls.by_name.set(one.functionName, (calls.by_name.get(one.functionName) ?? 0) + whole.count);
      calls.reached.push([whole.startOffset, whole.endOffset]);
      calls.script = script.scriptId;
    }
  }
  return calls;
}

/** Run `work` on page, and read calls it made alone: counters reset just before it. */
async function countOver<R, A>(
  devtools: CDPSession, page: Page, work: (given: A) => R, given: A,
): Promise<{ calls: Calls; value: R }> {
  const url = page.url();
  // Loosened as `evaluateOver` loosens it: generic argument picks no overload of `evaluate`.
  const loose = work as (given: unknown) => R;
  await readCalls(devtools, url);
  const value = await page.evaluate(loose, given as unknown);
  return { calls: await readCalls(devtools, url), value };
}

/** Advance page one frame through its own loop, after it settles, and read calls of that frame. */
async function countFrame(devtools: CDPSession, page: Page): Promise<Calls> {
  const url = page.url();
  await advanceFrames(page, FRAMES_SETTLED);
  await readCalls(devtools, url);
  await advanceFrames(page, 1);
  return readCalls(devtools, url);
}

/** Run `work` on page outside count, then advance one frame and read calls of that frame alone.
 *
 *  For frame right after camera moved: move is no part of frame, so it is not counted.
 */
async function countFrameAfter<A>(
  devtools: CDPSession, page: Page, work: (given: A) => void, given: A,
): Promise<Calls> {
  const url = page.url();
  // Loosened as `countOver` loosens it.
  await page.evaluate(work as (given: unknown) => void, given as unknown);
  await readCalls(devtools, url);
  await advanceFrames(page, 1);
  return readCalls(devtools, url);
}

/** Advance page to one still frame, and read its calls and whether camera stood across it.
 *
 *  Camera stands where motor it reports reads same before frame and after, to last bit.
 */
async function countFrameStill(
  devtools: CDPSession, page: Page,
): Promise<{ calls: Calls; is_still: boolean }> {
  const url = page.url();
  await advanceFrames(page, FRAMES_SETTLED);
  const before = await page.evaluate(() => Array.from(nimCameraMotor()));
  await readCalls(devtools, url);
  await advanceFrames(page, 1);
  const calls = await readCalls(devtools, url);
  const after = await page.evaluate(() => Array.from(nimCameraMotor()));
  return { calls, is_still: before.every((value, index) => value === after[index]) };
}

/** Advance page until frame just drawn ran UI tick, so frames after it run none for 200 ms.
 *
 *  Pair counted after it, moving frame and still frame `FRAMES_SETTLED + 1` later, spans 64 ms.
 */
async function alignTick(devtools: CDPSession, page: Page): Promise<boolean> {
  const url = page.url();
  for (let frame = 0; frame < FRAMES_TICK_MOST; frame += 1) {
    await readCalls(devtools, url);
    await advanceFrames(page, 1);
    if (((await readCalls(devtools, url)).by_name.get(NAME_TICK) ?? 0) > 0) return true;
  }
  return false;
}

/** Advance page until camera stands across `FRAMES_STOOD` frames in row, motor same to last bit.
 *
 *  Report whether it stood within `FRAMES_EASE_MOST` frames.
 */
async function settleCamera(page: Page): Promise<boolean> {
  let before = await page.evaluate(() => Array.from(nimCameraMotor()));
  let stood = 0;
  for (let frame = 0; frame < FRAMES_EASE_MOST; frame += 1) {
    await advanceFrames(page, 1);
    const after = await page.evaluate(() => Array.from(nimCameraMotor()));
    stood = before.every((value, index) => value === after[index]) ? stood + 1 : 0;
    if (stood >= FRAMES_STOOD) return true;
    before = after;
  }
  return false;
}

/** Pick first object of `kind` alone; report whether scene holds one. */
function pickKind(kind: string): boolean {
  const handle = nimSceneHandles().find((each) => nimObjectKindWord(each) === kind) ?? -1;
  if (handle >= 0) selectOnly(handle, null);
  return handle >= 0;
}

/** Sum calls of every library function one span counted. */
function callsSum(library: Map<string, number>): number {
  return [...library.values()].reduce((total, count) => total + count, 0);
}

/** Set frame right after each camera move against still frame at pose it left, and report each.
 *
 *  Each move is outside count, and each pair starts just after UI tick, so tick lands in neither.
 *  `is_ready` tells whether scene stands as its words say, pick landed included.
 *  `factor` is dolly's; see `FACTOR_DOLLY_IN`.
 */
async function reportMovesPaired(
  held: { page: Page; devtools: CDPSession }, words: string, is_ready: boolean, factor: number,
): Promise<void> {
  for (const move of MOVES_CAMERA) {
    // Start from standing camera, so no reaction of aim to move before reaches this pair.
    const is_standing = await settleCamera(held.page);
    const is_aligned = await alignTick(held.devtools, held.page);
    const before = await held.page.evaluate(() => Array.from(nimCameraMotor()));
    const frame_moving = await countFrameAfter(
      held.devtools, held.page, moveCamera,
      { kind: move.kind, radians: RADIANS_TURN, factor, pixels: PIXELS_PAN },
    );
    const after = await held.page.evaluate(() => Array.from(nimCameraMotor()));
    const is_moved = before.some((value, index) => value !== after[index]);
    const settled = await countFrameStill(held.devtools, held.page);
    const is_tickless = is_aligned && isTickless(frame_moving) && isTickless(settled.calls);
    const [still, moving] = [callsLibrary(settled.calls), callsLibrary(frame_moving)];
    const differing = namesDiffering(still, moving);
    report(
      `a frame while the camera ${move.verb} asks the reference library what a still frame ` +
        `asks${words}`,
      differing.length === 0 && still.size > 0 && is_ready && is_standing && is_moved &&
        settled.is_still && is_tickless,
      `${callsSum(still)} calls still, ${callsSum(moving)} moving; scene ready ${is_ready}; ` +
        `camera stood before ${is_standing}, moved ${is_moved}, then stood ` +
        `${settled.is_still}; no tick ${is_tickless}; ` +
        `${differing.length} functions differ` +
        (differing.length > 0 ? `: ${differing.slice(0, NAMES_DIFFERING_MOST).join(', ')}` : ''),
    );
  }
}

/** Drag camera by real mouse through `pointer.ts`, and set each frame of drag against still one.
 *
 *  Press lands on empty space, so it moves camera rather than starts construction drag.
 *  Still frame keeps button down and mouse in place, at pose frame of drag reached.
 *    Drag hides hover in both, so two frames differ by motion alone.
 *    Still frame with button up picks hover under resting mouse, which drag hides by design.
 *  Each step of drag moves camera as its handler runs, outside count.
 */
async function reportDragsPaired(
  held: { page: Page; devtools: CDPSession }, size: { width: number; height: number },
): Promise<void> {
  const url = held.page.url();
  const press = { x: size.width * PLACE_PRESS.x, y: size.height * PLACE_PRESS.y };
  const motor = (): Promise<number[]> => held.page.evaluate(() => Array.from(nimCameraMotor()));
  const stepTo = (step: number): Promise<void> => held.page.mouse.move(
    press.x + PIXELS_DRAG.x * step, press.y + PIXELS_DRAG.y * step,
  );
  for (const drag of DRAGS_MOUSE) {
    // Press on empty space, and carry drag past its press, outside count.
    await held.page.mouse.move(press.x, press.y);
    await advanceFrames(held.page, 1);
    const is_empty = await held.page.evaluate(() => nimHoverHandle() < 0);
    await held.page.mouse.down({ button: drag.button });
    for (let step = 1; step <= STEPS_DRAG; step += 1) {
      await stepTo(step);
      await advanceFrames(held.page, 1);
    }

    // Count frame right after one step, then still frame of same drag at pose step reached.
    const is_aligned = await alignTick(held.devtools, held.page);
    const before = await motor();
    await stepTo(STEPS_DRAG + 1);
    await readCalls(held.devtools, url);
    await advanceFrames(held.page, 1);
    const frame_dragged = await readCalls(held.devtools, url);
    const after = await motor();
    const settled = await countFrameStill(held.devtools, held.page);
    const is_dragging = await held.page.evaluate(() => nimIsMovingCamera());
    await held.page.mouse.up({ button: drag.button });
    await advanceFrames(held.page, FRAMES_SETTLED);

    const is_moved = before.some((value, index) => value !== after[index]);
    const is_tickless = is_aligned && isTickless(frame_dragged) && isTickless(settled.calls);
    const [still, moving] = [callsLibrary(settled.calls), callsLibrary(frame_dragged)];
    const differing = namesDiffering(still, moving);
    report(
      `a frame while the mouse ${drag.verb} the camera asks the reference library what a ` +
        'still frame of its drag asks',
      differing.length === 0 && still.size > 0 && is_empty && is_dragging && is_moved &&
        settled.is_still && is_tickless,
      `${callsSum(still)} calls still, ${callsSum(moving)} dragged; pressed on empty space ` +
        `${is_empty}, dragging ${is_dragging}; camera moved ${is_moved}, then stood ` +
        `${settled.is_still}; no tick ${is_tickless}; ${differing.length} functions differ` +
        (differing.length > 0 ? `: ${differing.slice(0, NAMES_DIFFERING_MOST).join(', ')}` : ''),
    );
  }
}

/** Report whether span counted ran no UI tick; see `NAME_TICK`. */
function isTickless(calls: Calls): boolean {
  return (calls.by_name.get(NAME_TICK) ?? 0) === 0;
}

/** Move camera one step of `kind`, in page; see `MOVES_CAMERA`. */
function moveCamera(
  given: { kind: string; radians: number; factor: number; pixels: number },
): void {
  const canvas = document.getElementById('gl') as HTMLCanvasElement;
  const [width, height] = [canvas.width, canvas.height];
  if (given.kind === 'turn') nimCameraOrbit(given.radians, 0);
  else if (given.kind === 'dolly') nimCameraDolly(given.factor);
  else {
    nimCameraPanGrab(width, height);
    nimCameraPanAt(width / 2, height / 2, width / 2 + given.pixels, height / 2, width, height);
  }
}

/** Add line joining first two points of scene, born long ago, and pick nothing.
 *
 *  Opening scene holds no line. Birth one minute back, so no growth moves frame counted after.
 */
function addLineJoining(): void {
  const points = nimSceneHandles().filter((each) => nimObjectKindWord(each) === 'point');
  let wedge = -1;
  for (let i = 0; i < nimOperationCount(); i += 1) {
    if (nimOperationNotation(i) === '𝐦 ∧ 𝐧') wedge = i;
  }
  nimApplyOperation(wedge, points[0] ?? -1, points[1] ?? -1, performance.now() / 1000 - 60);
  nimSelectClear();
}

/** Calls of each reference library function one span counted, by name JS backend emits. */
function callsLibrary(calls: Calls): Map<string, number> {
  const library = new Map<string, number>();
  for (const [name, count] of calls.by_name) {
    if (name.includes(MARK_LIBRARY)) library.set(name, count);
  }
  return library;
}

/** Name each library function two spans called unequal numbers of times, as `name a/b`. */
function namesDiffering(a: Map<string, number>, b: Map<string, number>): string[] {
  const names = new Set([...a.keys(), ...b.keys()]);
  const differing: string[] = [];
  for (const name of names) {
    const [count_a, count_b] = [a.get(name) ?? 0, b.get(name) ?? 0];
    if (count_a !== count_b) differing.push(`${name} ${count_a}/${count_b}`);
  }
  return differing;
}

/** Open built page on simulated clock, paused, with V8's counters armed. */
async function openCounted(
  browser: Browser, url: string, size: { width: number; height: number }, errors: string[],
): Promise<{ page: Page; devtools: CDPSession }> {
  const page = await browser.newPage({ viewport: size });
  page.on('pageerror', (error) => errors.push(error.message));
  await simulateClock(page);
  await page.goto(url);
  await waitUntil(page, () => typeof nimSceneCount === 'function' && nimSceneCount() > 0, null);
  const devtools = await page.context().newCDPSession(page);
  await devtools.send('Profiler.enable');
  await devtools.send('Debugger.enable');
  await devtools.send('Profiler.startPreciseCoverage', { callCount: true, detailed: false });
  return { page, devtools };
}

/** Sum every call one span counted. */
function callsAll(calls: Calls): number {
  let sum = 0;
  for (const count of calls.by_name.values()) sum += count;
  return sum;
}

/** Count copy sites inside functions one span reached and other did not.
 *
 *  Static count of emitted code, which stays beside count of machine because it names line
 *  (VII.10). Site inside two reached spans, as nested function's, counts once. Pass no
 *  other span to count every function reached.
 */
async function sitesCopy(devtools: CDPSession, calls: Calls, apart?: Calls): Promise<string> {
  if (calls.script.length === 0) return 'no script reached';
  const { scriptSource } = await devtools.send(
    'Debugger.getScriptSource', { scriptId: calls.script },
  );
  const reached = calls.reached.filter(([from, to]) =>
    apart === undefined || !apart.reached.some(([other, end]) => other === from && end === to));
  const sites: number[] = [];
  for (let at = scriptSource.indexOf(`${NAME_COPY}(`); at >= 0;
    at = scriptSource.indexOf(`${NAME_COPY}(`, at + 1)) sites.push(at);
  const inside = sites.filter((at) => reached.some(([from, to]) => at >= from && at < to));
  return `${inside.length} copy sites in the ${reached.length} functions reached`;
}

/** Read build counted page runs: browser's version, engine flags, and pinned compiler.
 *
 *  Compiler pin is release or commit, as `GUIDE.md`, Toolchain, allows both.
 */
function buildRunning(version: string): BuildCounted {
  const pinned = /requires "nim == ([0-9a-f]{40}|[0-9]+\.[0-9]+\.[0-9]+)"/
    .exec(readFileSync(PATH_NIMBLE, 'utf8'));
  return { chromium: version, flags: FLAGS_ENGINE_COUNTED, nim: pinned?.[1] ?? 'unread' };
}

/** Report one count against its baseline, refused where build is not baseline's. */
function reportCount(
  name: string, value: number, baseline: number, is_build_same: boolean, beside: string,
): void {
  const verdict = is_build_same ? `at most ${baseline}` : 'baseline is from another build';
  report(name, is_build_same && value <= baseline, `${value}, ${verdict}; ${beside}`);
}

/** Count outline, pool strip and moving lattice on page of their own, with optimiser off.
 *
 *  Browser of its own, since engine flags are process's. Page is on simulated clock, paused,
 *  so no frame or timer runs between counter reset and read: span counts work it asked for.
 */
export async function driveCounted(
  options: LaunchOptions, url: string, size: { width: number; height: number },
): Promise<void> {
  const browser = await chromium.launch({
    ...options,
    args: [...(options.args ?? []), `--js-flags=${FLAGS_ENGINE_COUNTED}`],
  });
  const errors_page: string[] = [];
  const { page, devtools } = await openCounted(browser, url, size, errors_page);

  const build = buildRunning(browser.version());
  const is_build_same = build.chromium === BUILD_BASELINE.chromium &&
    build.flags === BUILD_BASELINE.flags && build.nim === BUILD_BASELINE.nim;
  report(
    'the counted page runs the build its baselines were counted on', is_build_same,
    `Chromium ${build.chromium}, flags ${build.flags}, Nim ${build.nim}`,
  );

  const outlinesShaped = (): number => {
    const canvas = document.getElementById('gl') as HTMLCanvasElement;
    const handles = nimSceneHandles();
    for (const handle of handles) {
      nimSelectionOutline(handle, canvas.clientWidth, canvas.clientHeight, 1, false, 0);
      nimSelectionPulse(handle, canvas.clientWidth, canvas.clientHeight, 1, false, 0);
    }
    return handles.length;
  };
  // First call does work no later call repeats, so steady state is what is counted.
  await page.evaluate(outlinesShaped);
  const outline = await countOver(devtools, page, outlinesShaped, null);
  const sites_outline = await sitesCopy(devtools, outline.calls);
  reportCount(
    'an outline and its pulse copy no more than the repair does, summing no sample',
    outline.calls.by_name.get(NAME_COPY) ?? 0, COPIES_OUTLINE, is_build_same,
    `copies over ${outline.value} objects, ${sites_outline}`,
  );
  reportCount(
    'an outline and its pulse make no more calls than the repair does',
    callsAll(outline.calls), CALLS_OUTLINE, is_build_same, `calls over ${outline.value} objects`,
  );

  // Fill pool strip as open drawer does on scene edit; first fill warms it, as first outline does.
  const poolFilled = (): number => nimPoolCellColors().length / 3;
  await page.evaluate(poolFilled);
  const pool = await countOver(devtools, page, poolFilled, null);
  reportCount(
    'the pool strip copies no colour of a cell as it fills',
    pool.calls.by_name.get(NAME_COPY) ?? 0, COPIES_POOL, is_build_same,
    `copies over ${pool.value} cells`,
  );

  // Lattice lies on plane picked, so one is picked: world rules no ground of its own.
  await pickPlane(page);
  await page.evaluate((distance) => nimSetCameraDistance(distance), DISTANCE_LATTICE);
  const frameBuilt = (given: { seconds: number; is_grid_shown: boolean }): number => {
    const canvas = document.getElementById('gl') as HTMLCanvasElement;
    const data = nimBuildFrame(
      canvas.width / canvas.height, given.seconds, canvas.height, false, given.is_grid_shown,
    );
    return data.furniture_ribbon_vertices.byteLength;
  };
  // First frame does work no later frame repeats, as first outline does.
  await page.evaluate(frameBuilt, { seconds: SECONDS_COUNTED, is_grid_shown: true });
  let calls_lattice = 0;
  let copies_lattice = 0;
  let bytes_lattice = 0;
  let sites_lattice = '';
  const per_frame: number[] = [];
  for (let frame = 0; frame < FRAMES_LATTICE; frame += 1) {
    await page.evaluate((radians) => nimCameraOrbit(radians, 0), RADIANS_TURN);
    const bare = await countOver(
      devtools, page, frameBuilt, { seconds: SECONDS_COUNTED, is_grid_shown: false },
    );
    const ruled = await countOver(
      devtools, page, frameBuilt, { seconds: SECONDS_COUNTED, is_grid_shown: true },
    );
    const added = callsAll(ruled.calls) - callsAll(bare.calls);
    per_frame.push(added);
    calls_lattice += added;
    copies_lattice += (ruled.calls.by_name.get(NAME_COPY) ?? 0) -
      (bare.calls.by_name.get(NAME_COPY) ?? 0);
    bytes_lattice += ruled.value - bare.value;
    if (frame === 0) sites_lattice = await sitesCopy(devtools, ruled.calls, bare.calls);
  }
  reportCount(
    'the moving lattice makes no more calls than the repair does, fading no boundary',
    calls_lattice, CALLS_LATTICE, is_build_same,
    `calls over ${FRAMES_LATTICE} frames, ${per_frame.join(' ')} each, ${sites_lattice}`,
  );
  reportCount(
    'the moving lattice copies no more than its baseline', copies_lattice, COPIES_LATTICE,
    is_build_same, `copies over ${FRAMES_LATTICE} frames`,
  );
  reportCount(
    'the moving lattice uploads no more bytes than the repair does', bytes_lattice,
    BYTES_LATTICE, is_build_same, `bytes over ${FRAMES_LATTICE} frames`,
  );
  await devtools.send('Profiler.stopPreciseCoverage');
  await page.close();

  // Page of its own, so camera that lattice moved and picks it made reach no frame counted here.
  const picked = await openCounted(browser, url, size, errors_page);
  for (const one of FRAMES_PICKED) {
    const handle = await picked.page.evaluate(
      (word) => nimSceneHandles().find((each) => nimObjectKindWord(each) === word) ?? -1,
      one.kind,
    );
    if (handle >= 0) await picked.page.evaluate((each) => { selectOnly(each, null); }, handle);
    const frame = await countFrame(picked.devtools, picked.page);
    reportCount(
      `frame ${FRAMES_SETTLED + 1} after a ${one.kind} is picked makes no more calls than its ` +
        'baseline',
      handle < 0 ? Infinity : callsAll(frame), one.calls, is_build_same, 'calls of one frame',
    );
    reportCount(
      `frame ${FRAMES_SETTLED + 1} after a ${one.kind} is picked copies no more than its baseline`,
      handle < 0 ? Infinity : frame.by_name.get(NAME_COPY) ?? 0, one.copies, is_build_same,
      'copies of one frame',
    );
  }

  await picked.devtools.send('Profiler.stopPreciseCoverage');
  await picked.page.close();

  // Count still frame, then frame right after each camera move: both must ask library same work.
  //   Page is reference library's benchmark, so no frame may skip algebra because view held still.
  //   Page of its own, so no ease that pick started moves camera through still frame.
  //   Each move is outside count; frame after it is set against still frame at pose it left.
  //   Scene runs as it opens and with line, then with point and with plane picked, on pages
  //   of their own (`KINDS_PAIRED`).
  const held = await openCounted(browser, url, size, errors_page);
  await alignTick(held.devtools, held.page);
  const first = await countFrameStill(held.devtools, held.page);
  reportCount(
    'a still frame with nothing picked copies no more than its baseline',
    first.calls.by_name.get(NAME_COPY) ?? 0, COPIES_STILL, is_build_same,
    `copies of one frame, ${await sitesCopy(held.devtools, first.calls)}`,
  );
  const calls_first = callsSum(callsLibrary(first.calls));
  report(
    'a still frame with nothing picked asks the reference library for its baseline of calls',
    is_build_same && first.is_still && isTickless(first.calls) &&
      calls_first === CALLS_LIBRARY_STILL,
    `${calls_first}, baseline ${CALLS_LIBRARY_STILL}; camera still ${first.is_still}, ` +
      `tick ran ${!isTickless(first.calls)}`,
  );
  await reportMovesPaired(held, '', true, FACTOR_DOLLY_IN);
  await held.page.evaluate(addLineJoining);
  await advanceFrames(held.page, FRAMES_SETTLED);  // So first frame with line counts nowhere.
  await reportMovesPaired(held, ', with a line in the scene', true, FACTOR_DOLLY_IN);
  await held.devtools.send('Profiler.stopPreciseCoverage');
  await held.page.close();
  for (const kind of KINDS_PAIRED) {
    const chosen = await openCounted(browser, url, size, errors_page);
    const is_picked = await chosen.page.evaluate(pickKind, kind);
    const is_standing = await settleCamera(chosen.page);
    await reportMovesPaired(
      chosen, `, with a ${kind} picked`, is_picked && is_standing, FACTOR_DOLLY_OUT,
    );
    await chosen.devtools.send('Profiler.stopPreciseCoverage');
    await chosen.page.close();
  }

  const dragged = await openCounted(browser, url, size, errors_page);
  await reportDragsPaired(dragged, size);
  await dragged.devtools.send('Profiler.stopPreciseCoverage');
  report(
    'the counted page raised no error', errors_page.length === 0, errors_page.join(' | '),
  );
  await browser.close();
}

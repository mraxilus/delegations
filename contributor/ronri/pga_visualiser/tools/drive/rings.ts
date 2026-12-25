// Checks for stages that each timing row is read over, and for experiment pills; not Nim because
//   they press real buttons, hold real thread and read what rows then say, all of which is browser.
//   Synthetic runs below feed frames to page's own tally through calls that frame loop makes, on
//   clock that check moves. Each run stops tally behind it, so page starts again on its own clock
//   and no later check reads frame that was fed.

import type { Page } from '@playwright/test';
import { advanceFrames, waitUntil } from './clock';
import { openDiagnostics } from './diagnostics';
import { report } from './report';

/** Define one frame fed: its whole time, and time of each stage in it. */
interface FrameFed {
  milliseconds: number;
  stages: Array<[StageFrame, number]>;
}

/** Say what rows of page read after frames fed. */
interface RowsFed {
  slowest: string;
  rows: Record<string, string>;
  frames_recent: number;
}

/** Feed these frames to tally alone, and read what panel then writes.
 *
 *  Clock starts at whole number, and times fed are quarters of 1 ms, so each sum is exact.
 *  No message and no entry of browser lands meanwhile, since all of it is one task.
 *  Rows are cleared first, unless check asks what becomes of figures that already stand.
 */
export async function feedFrames(
  page: Page, fed: FrameFed[], names: string[], is_kept = false,
): Promise<RowsFed> {
  return page.evaluate((given) => {
    for (const node of document.querySelectorAll('.diagnostic-node')) node.classList.add('open');
    nimMeasureStages(false); // Forgets page's own frames.
    nimMeasureStages(true);
    const now = performance.now;
    let clock = Math.ceil(performance.now());
    performance.now = () => clock;
    nimSkipFrame();
    for (const frame of given.fed) {
      const opened = clock;
      for (const [stage, milliseconds] of frame.stages) {
        nimEnterStage(stage);
        clock += milliseconds;
        nimLeaveStage(stage);
      }
      clock = opened + frame.milliseconds;
      nimOpenFrame();
    }
    const textOf = (id: string): string => document.getElementById(id)?.textContent ?? '';
    if (!given.is_kept) clearRows();
    recomputeSettled();
    writeSlowest();
    refreshDiagnostics();
    const said = {
      slowest: textOf('diagnostic-slowest') + ' / ' + textOf('diagnostic-slowest-split'),
      rows: Object.fromEntries(given.names.map((name) => [name, textOf('diagnostic-' + name)])),
      frames_recent: nimFramesRecent(),
    };
    performance.now = now;
    nimMeasureStages(false);
    return said;
  }, { fed, names, is_kept });
}

/** Frames of each synthetic run: past reading window, and within ring that keeps rows. */
const FRAMES_FED = 240;

/** Whole time of ordinary frame fed, in ms: quarter of 1 ms, so sums are exact. */
const MILLISECONDS_FED = 16.75;

/** Feed tally by hand, and assert what rows read back off it. */
export async function driveRings(page: Page): Promise<void> {
  await openDiagnostics(page);

  // Every mobile browser coarsens its clock against timing attacks, so step quicker than one of
  //   its steps reads zero. Such row says zero, and em dash stays for step that never ran.
  const quick = await feedFrames(page, Array.from({ length: FRAMES_FED }, () => ({
    milliseconds: MILLISECONDS_FED, stages: [[StageFrame.Sky, 0]],
  })), ['sky', 'ui']);
  report(
    'a step too quick for the clock to measure still reports, at zero',
    quick.rows['sky'] === '0.00 (0.00) ms' && !/ms/.test(quick.rows['ui'] ?? ''),
    `the row reads "${quick.rows['sky']}", and tick that never ran "${quick.rows['ui']}"`,
  );

  // Row says what its step takes where it runs, as window's does, and mean over every frame would
  //   say half of it here. Step that no kept frame ran says so, whatever stood in its row before.
  const halved = await feedFrames(page, Array.from({ length: FRAMES_FED }, (_, i) => ({
    milliseconds: MILLISECONDS_FED,
    stages: i % 2 === 0 ? [[StageFrame.Planes, 4]] : [],
  })), ['planes', 'sky'], true);
  report(
    'a step that some frames run reads what it takes there, and one that none runs reads a dash',
    halved.rows['planes'] === '4.00 (4.00) ms' && !/ms/.test(halved.rows['sky'] ?? 'ms'),
    `the row reads "${halved.rows['planes']}", and one that ran before "${halved.rows['sky']}"`,
  );

  // One frame's number changes several times faster than it can be read, which is what made
  //   these rows flicker. Row alternating between 1 ms and 9 ms every frame: newest frame is
  //   always one or other, and only averaged reading lands between them.
  const smoothed = await feedFrames(page, Array.from({ length: FRAMES_FED }, (_, i) => ({
    milliseconds: MILLISECONDS_FED, stages: [[StageFrame.Overlay, i % 2 === 0 ? 1 : 9]],
  })), ['overlay']);
  report(
    'a reading is the mean over the last 200 ms, not whatever the newest frame said',
    // 200 ms of 16.75 ms frames is dozen of them, and dozen alternating 1s and 9s mean 5.
    smoothed.rows['overlay'] === '5.00 (5.00) ms' && smoothed.frames_recent === 12,
    `the row reads "${smoothed.rows['overlay']}" over ${smoothed.frames_recent} frames`,
  );

  // Settled figure is median, which one slow frame does not move, where mean would.
  const steady = await feedFrames(page, Array.from({ length: FRAMES_FED }, (_, i) => ({
    milliseconds: i === FRAMES_FED - 2 ? 30 : MILLISECONDS_FED,
    stages: [[StageFrame.Overlay, i === FRAMES_FED - 2 ? 25 : 1]],
  })), ['overlay']);
  report(
    'the settled figure of a row holds still where one slow frame moves its short mean',
    steady.rows['overlay'] === '3.00 (1.00) ms',
    `the row reads "${steady.rows['overlay']}" after one frame of 25 ms among frames of 1 ms`,
  );

  await driveSlowest(page);
  await driveExperiments(page);
}

/** Assert slowest frame is found, and split between page and browser.
 *
 *  Rows are window means, which dilute one spike past telling whether page authored it. One
 *    30 ms frame carries 10 ms of page among 16.75 ms frames, so page, its stages and browser's
 *    rest are all known.
 *  `build` holds exactly tenth of page, so line names it; `overlay` holds less, so not.
 *  Page of zeros names no stage, as simulated clock gives.
 *  Browser's own parts come from real entries alone; see `driveLongTasks`.
 */
async function driveSlowest(page: Page): Promise<void> {
  const feed = (slow: Array<[StageFrame, number]>): Promise<RowsFed> => feedFrames(
    page, Array.from({ length: FRAMES_FED }, (_, i) => ({
      milliseconds: i === 100 ? 30 : MILLISECONDS_FED,
      stages: i === 100 ? slow : [[StageFrame.Build, 1], [StageFrame.Ui, 0.5]],
    })), []);
  const split = await feed([
    [StageFrame.Build, 1], [StageFrame.Upload, 3], [StageFrame.Overlay, 0.5], [StageFrame.Ui, 5.5],
  ]);
  const zeroed = await feed([[StageFrame.Build, 0], [StageFrame.Ui, 0]]);
  report(
    'the slowest frame kept is named, split between the page and the browser',
    split.slowest === '30.0 ms / 10.0 (ui 5.5, upload 3.0, build 1.0) · 20.0 (tasks <50)' &&
      zeroed.slowest === '30.0 ms / 0.0 · 30.0 (tasks <50)',
    `the rows read "${split.slowest}" and "${zeroed.slowest}"`,
  );
}

/** Assert each experiment pill switches its suspect off, and back on.
 *
 *  Pixel ratio through canvas's own backing store, overlay through its display.
 */
async function driveExperiments(page: Page): Promise<void> {
  const pills = await page.evaluate(() => {
    const canvas = document.getElementById('gl') as HTMLCanvasElement;
    const width_full = canvas.width;
    const click = (id: string): void => document.getElementById(id)?.click();
    click('toggle-full-ratio');
    const width_low = canvas.width;
    click('toggle-full-ratio');
    const width_back = canvas.width;
    click('toggle-overlay');
    const is_overlay_off = document.getElementById('overlay')?.style.display === 'none';
    click('toggle-overlay');
    const is_overlay_back = document.getElementById('overlay')?.style.display === '';
    return {
      width_full, width_low, width_back,
      ratio: Math.min(window.devicePixelRatio || 1, 2.5), is_overlay_off, is_overlay_back,
    };
  });
  report(
    'each experiment pill switches its suspect off, and back on',
    pills.is_overlay_off && pills.is_overlay_back &&
      pills.width_back === pills.width_full &&
      (pills.ratio === 1 ? pills.width_low === pills.width_full
        : pills.width_low < pills.width_full),
    `canvas ${pills.width_full} -> ${pills.width_low} -> ${pills.width_back} at ratio ` +
      `${pills.ratio}, overlay ${pills.is_overlay_off}/${pills.is_overlay_back}`,
  );
}

/** Drive checks of frames page measures on its own clock, which need real clock to read.
 *
 *  On simulated clock every row reads zero, and arithmetic over zeros passes whatever it is.
 */
export async function driveRingsTimed(page: Page): Promise<void> {
  await openDiagnostics(page);
  await driveRendered(page);
  await driveAccounted(page);
  await driveLongTasks(page);
  await drivePointerHold(page);
  await drivePointerEvent(page);
}

/** How long each hold below takes main thread: past 50 ms, which long task needs. */
const MILLISECONDS_HELD = 120;

/** How far hold may read past time it took: dispatch of its task, and spin's last read.
 *
 *  Hold says itself what it took, since loaded machine stops it past length that it asks for.
 *  Next frame's own task may open before its callback, and that part lands in frame before it.
 *  Measured at most 0.1 ms, for tasks, script and that part, in 20 runs on Chromium 153.
 *    Eight busy loops stood beside ten of them, and hold itself then took up to 123.6 ms.
 *  Frame read whole as tasks would read frame's own length, about 20 ms more, far past this.
 */
const MILLISECONDS_HELD_MARGIN = 5;

/** How far reading of press may stand from browser's own entry of it: rounding alone.
 *
 *  Entry says what handlers took, so speed of machine decides no verdict here.
 *  Press of 20 ms took 28.0 ms on loaded machine, and panel read just that.
 */
const MILLISECONDS_ENTRY_MARGIN = 0.05;

/** Hold main thread this long in short hold: under 50 ms, so browser writes no long frame. */
const MILLISECONDS_HELD_SHORT = 20;

/** Lowest span of event from input to paint, in ms, whose entry browser gives. */
const MILLISECONDS_EVENT_SPAN = 16;

/** Most frames each check below waits for browser's entries, far past those that any one needs. */
const FRAMES_ENTRY_MOST = 600;

/** Frames that pass once entry is heard, so page's own loop hears it and its frame has closed. */
const FRAMES_ENTRY_PLACED = 3;

declare global {
  interface Window {
    /** One hold of main thread that check makes: when, how long, and which entries span it. */
    __hold?: { at: number; spun: number; own: number; seen: Set<string> };
    /** Page's own `askSlowPass`, while check keeps pass from running. */
    __ask_kept?: typeof askSlowPass;
  }
}

/** Define what one hold leaves in frame that it starts inside; NaN where no frame holds it. */
interface Held {
  seen: number;
  spun: number;
  /** Time that browser's own entry gives hold: its longest script, or handlers of its event. */
  own: number;
  kept: FrameKept;
}

/** Hear entries of these types that span next hold, whichever way check then makes it. */
async function hearHold(page: Page, types: string[]): Promise<void> {
  await page.evaluate(([types_page, span]) => {
    const hold = { at: Infinity, spun: 0, own: 0, seen: new Set<string>() };
    window.__hold = hold;
    const observer = new PerformanceObserver((list) => {
      for (const entry of list.getEntries()) {
        // Event spans its wait for paint too, so its handlers say whether hold was one of them.
        const { processingStart, processingEnd } = entry as PerformanceEventTiming;
        const [start, end] = entry.entryType === 'event'
          ? [processingStart, processingEnd] : [entry.startTime, entry.startTime + entry.duration];
        if (start > hold.at || end < hold.at) continue;
        hold.seen.add(entry.entryType);
        if (entry.entryType === 'event') hold.own = end - start;
        const { scripts } = entry as PerformanceEntry & { scripts?: PerformanceEntry[] };
        for (const script of scripts ?? []) hold.own = Math.max(hold.own, script.duration);
      }
      if (hold.seen.size === types_page.length) observer.disconnect();
    });
    for (const type of types_page) {
      // Bound, not literal: DOM types of TypeScript lack event's `durationThreshold`.
      const init = type === 'event' ? { type, durationThreshold: span } : { type };
      observer.observe(init);
    }
  }, [types, MILLISECONDS_EVENT_SPAN] as const);
}

/** Read frame that hold started inside, once browser reported each type and page placed it. */
async function readHold(page: Page, types: string[]): Promise<Held> {
  await waitUntil(
    page, (wanted) => (window.__hold?.seen.size ?? 0) >= wanted, types.length, FRAMES_ENTRY_MOST,
  ).catch(() => undefined);
  await advanceFrames(page, FRAMES_ENTRY_PLACED);
  return page.evaluate(() => {
    const hold = window.__hold;
    if (hold === undefined) throw new Error('No hold was made.');
    let kept = nimFrameKept(0);
    for (let age = 0; !Number.isNaN(kept.ms) && kept.ms_start > hold.at; age += 1) {
      kept = nimFrameKept(age);
    }
    return { seen: hold.seen.size, spun: hold.spun, own: hold.own, kept };
  });
}

/** Say what frame of one hold reads, for report. */
function describeHeld(held: Held): string {
  const { kept } = held;
  return `heard ${held.seen}, held ${held.spun.toFixed(1)}, frame ${kept.ms.toFixed(1)}: ` +
    `render ${kept.ms_browser.toFixed(1)}, tasks ${kept.ms_tasks.toFixed(1)}, ` +
    `script ${kept.ms_scripts.toFixed(1)}, longest "${kept.name_task}" ` +
    `${kept.ms_task.toFixed(1)} ms`;
}

/** Entries that hold past 50 ms gives, whatever ran it. */
const TYPES_LONG = ['longtask', 'long-animation-frame'];

/** Keep page's slow pass from running, or give it back.
 *
 *  Pass is stage of page in idle time, after frame is painted. Where it closes before message
 *    that times browser's work, that work counts from its close, and hold before it goes untold.
 */
async function keepSlowPass(page: Page, is_kept: boolean): Promise<void> {
  await page.evaluate((given) => {
    const scope = globalThis as unknown as { askSlowPass: typeof askSlowPass };
    if (given) {
      window.__ask_kept = scope.askSlowPass;
      scope.askSlowPass = () => { /* Kept: no hold shares its frame with pass. */ };
    } else if (window.__ask_kept !== undefined) scope.askSlowPass = window.__ask_kept;
  }, is_kept);
  // Pass asked for before that still runs, so wait it out.
  if (is_kept) await waitUntil(page, () => !is_slow_pass_scheduled, null);
}

/** Assert long task lands in frame it starts inside, and page's own work never does.
 *
 *  Timer that spins is task of its own between two frames, so it reads as tasks and script.
 *  Callback of frame that spins runs inside task of that frame, so it reads in `render` instead.
 *    Asked for from timer, so it runs after page's own callback in that frame.
 *  Page's own stage that spins reads in neither: page closes its frames itself, first in its own
 *    callback, so task of that callback belongs to frame before.
 *    Loop of tallier that closed them read such stage as task of browser too.
 */
async function driveLongTasks(page: Page): Promise<void> {
  /** Make one hold through this scheduler, and read frame it started inside. */
  const hold = async (way: 'timer' | 'callback' | 'stage'): Promise<Held> => {
    await hearHold(page, TYPES_LONG);
    await page.evaluate(([given, spin]) => {
      const spinNow = (): void => {
        const state = window.__hold;
        if (state === undefined) return;
        state.at = performance.now();
        while (performance.now() - state.at < spin) { /* Hold main thread. */ }
        state.spun = performance.now() - state.at;
      };
      if (given === 'timer') setTimeout(spinNow, 0);
      if (given === 'callback') setTimeout(() => { requestAnimationFrame(spinNow); }, 0);
      if (given !== 'stage') return;
      const scope = globalThis as unknown as { renderFrame: typeof renderFrame };
      const drawn = scope.renderFrame;
      scope.renderFrame = function (now_seconds: number): void {
        scope.renderFrame = drawn;
        nimEnterStage(StageFrame.Upload);
        spinNow();
        nimLeaveStage(StageFrame.Upload);
        drawn(now_seconds);
      };
    }, [way, MILLISECONDS_HELD] as const);
    return readHold(page, TYPES_LONG);
  };
  await keepSlowPass(page, true);
  const timer = await hold('timer');
  const callback = await hold('callback');
  const stage = await hold('stage');
  await keepSlowPass(page, false);
  report(
    'a long task between two frames lands in the frame it starts inside, as tasks and script',
    timer.seen === 2 && timer.kept.ms_tasks >= timer.spun - 1 &&
      timer.kept.ms_tasks <= timer.spun + MILLISECONDS_HELD_MARGIN &&
      timer.kept.ms_scripts >= timer.spun - 1 &&
      timer.kept.ms_scripts <= timer.kept.ms_tasks + 1 && timer.kept.name_task === 'setTimeout',
    describeHeld(timer),
  );
  report(
    'a callback beside the page stays out of tasks, and its wait reads in render and script',
    callback.seen === 2 && callback.kept.ms_tasks <= MILLISECONDS_HELD_MARGIN &&
      callback.kept.ms_browser >= callback.spun - 1 &&
      callback.kept.ms_scripts >= callback.spun - 1 &&
      callback.kept.ms_scripts <= callback.spun + MILLISECONDS_HELD_MARGIN &&
      callback.kept.name_task === 'FrameRequestCallback',
    describeHeld(callback),
  );
  report(
    "a stage of the page that holds the thread is no part of the browser's share",
    stage.seen === 2 && stage.kept.ms >= stage.spun &&
      stage.kept.ms_rest <= stage.kept.ms - stage.spun &&
      stage.kept.ms_tasks <= MILLISECONDS_HELD_MARGIN && !(stage.kept.ms_scripts > 0) &&
      stage.kept.ms_browser <= stage.kept.ms_rest + 1,
    `${describeHeld(stage)}, rest ${stage.kept.ms_rest.toFixed(1)} ms`,
  );
}

/** Press slowest frame's own value with listener that holds thread, and read frame hold is in.
 *
 *  Press lands on value that takes no action, through real mouse events.
 *    So invoker is browser's own dispatch, as on phone, and not script of check.
 *  Listener on window holds once and removes itself.
 */
async function holdPress(page: Page, spin: number, types: string[]): Promise<Held> {
  await hearHold(page, types);
  await page.evaluate((spin_page) => {
    window.addEventListener('pointerdown', function holdOnce() {
      window.removeEventListener('pointerdown', holdOnce);
      const state = window.__hold;
      if (state === undefined) return;
      state.at = performance.now();
      while (performance.now() - state.at < spin_page) { /* Hold main thread. */ }
      state.spun = performance.now() - state.at;
    });
  }, spin);
  await page.locator('#diagnostic-slowest').click();
  return readHold(page, types);
}

/** Assert real press whose listener holds thread past 50 ms names its target and event.
 *
 *  Browser reports it twice, as script by its listener's target and as event by its own, and
 *    tally keeps longer one. Both name press.
 */
async function drivePointerHold(page: Page): Promise<void> {
  const held = await holdPress(page, MILLISECONDS_HELD, TYPES_LONG);
  report(
    'a real press whose listener holds the thread names its target and event as the longest script',
    held.seen === 2 && held.own >= MILLISECONDS_HELD - 1 &&
      ['DOMWindow pointerdown', 'B#diagnostic-slowest pointerdown'].includes(held.kept.name_task) &&
      Math.abs(held.kept.ms_task - held.own) <= MILLISECONDS_HELD_MARGIN,
    `${describeHeld(held)}, entry ${held.own.toFixed(1)} ms`,
  );
}

/** Assert real press whose listener holds thread under 50 ms names its target and event.
 *
 *  Frame under 50 ms gets no long-animation-frame entry, so only event's entry names it.
 *    Phone's 48 ms frame after drag was such frame.
 */
async function drivePointerEvent(page: Page): Promise<void> {
  const held = await holdPress(page, MILLISECONDS_HELD_SHORT, ['event']);
  report(
    'a real press whose listener holds the thread under 50 ms names its target and event',
    held.seen === 1 && held.own >= MILLISECONDS_HELD_SHORT - 1 &&
      held.kept.name_task === 'B#diagnostic-slowest pointerdown' &&
      Math.abs(held.kept.ms_task - held.own) <= MILLISECONDS_ENTRY_MARGIN,
    `${describeHeld(held)}, entry ${held.own.toFixed(1)} ms`,
  );
}

/** How many measured frames each check below reads.
 *
 *  Frames rather than clock: waiting on count takes load out of verdict, since loaded machine
 *  takes longer to reach it and still reaches it.
 */
const FRAMES_TIMED_WANTED = 20, FRAMES_ACCOUNTED_WANTED = 100;

/** Assert browser's own rendering is timed frame by frame while panel is shown.
 *
 *  Message posted as page's work ends runs once style, layout, paint and commit are done; row
 *  is main-thread share of what is left of frame, never more than that remainder.
 */
async function driveRendered(page: Page): Promise<void> {
  await advanceFrames(page, FRAMES_TIMED_WANTED + 2);
  const kept = await page.evaluate((wanted) => Array.from(
    { length: wanted }, (_, age) => nimFrameKept(age + 1)), FRAMES_TIMED_WANTED);
  const timed = kept.filter((one) => !Number.isNaN(one.ms_browser));
  const bad = timed.filter((one) => one.ms_browser < 0 || one.ms_browser > one.ms_rest + 1);
  const text = await page.evaluate(
    () => document.getElementById('diagnostic-render')?.textContent ?? '');
  report(
    "the browser's style, layout and paint are timed frame by frame while the panel is shown",
    timed.length >= FRAMES_TIMED_WANTED - 1 && bad.length === 0 && / ms$/.test(text),
    `${timed.length} of ${kept.length} frames timed, ${bad.length} out of range, row "${text}"`,
  );
}

/** Assert rows account for whole frame, not fraction of it.
 *
 *  Everything page spends is its own rows; rest of frame is waiting on display plus browser's
 *  own style, layout, paint, compositing and collection. Without that remainder on panel,
 *  spike could not be told from stall in page's own code, which is first thing reader needs.
 *  Row of rest is frame less each stage that stands alone. Tally gives rest by its own sum, as
 *    frame less what each stage held itself. Two part where stage that stands alone runs inside
 *    another one, or stage under one runs outside it.
 */
async function driveAccounted(page: Page): Promise<void> {
  const apart = await page.evaluate(async (wanted) => {
    const seen: number[] = [];
    while (seen.length < wanted) {
      await new Promise((done) => { requestAnimationFrame(done); });
      const kept = nimFrameKept(0);
      if (!Number.isNaN(kept.ms)) seen.push(Math.abs(nimRestMean(1) - kept.ms_rest));
    }
    return seen;
  }, FRAMES_ACCOUNTED_WANTED);
  const worst = Math.max(...apart);
  report(
    'the breakdown rows account for the whole frame they break down',
    apart.length === FRAMES_ACCOUNTED_WANTED && worst < 0.05,
    `${apart.length} frames, rest off by ${worst.toFixed(4)} ms at worst`,
  );
}

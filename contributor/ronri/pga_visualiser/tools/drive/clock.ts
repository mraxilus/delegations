// Move page's time only when check asks it to; not Nim because Playwright's clock is what
//   stands in for page's timers, and Nim reaches it only through glue.
//   Correctness checks run on simulated clock: page's timers, animation frames and
//   `performance.now` are Playwright's, and they move only on `runFor`. Slow machine then
//   takes longer in real time to reach same verdict, and never reaches another one.
//   Speed checks, and checks of page's own timing readouts, run on second page left on real
//   clock; see `main.ts`. Same helpers serve both, and ask which clock page runs on.
//   Browser's own rendering step still runs on real frames: resize, scroll, media-query and
//   resize-observer events, and touch moves, fire there. So each simulated frame waits for one
//   real rendering step first, and whatever last action or frame set off reaches page before
//   time moves, in same order on every machine. Without it, viewport sweep read toggles in row
//   at 394 px on one run and in menu on next, from same code.

import type { CDPSession, Page } from '@playwright/test';

/** Simulated milliseconds between two animation frames.
 *
 *  Playwright's clock fires animation frames on 16 ms boundaries, so this is exact rather than
 *  rounded 60 fps.
 */
export const MILLISECONDS_FRAME = 16;

/** Most frames `waitUntil` steps before it gives up.
 *
 *  Frames, not wall time, on either clock: on simulated page 30 simulated seconds, far past any
 *  ease or transition this page runs. Condition still false by then never becomes true, and
 *  saying so is verdict.
 */
export const FRAMES_UNTIL_MOST = 1875;

/** Playback rate given to document timeline, where CSS transitions run.
 *
 *  Playwright's clock moves page's scripts, not its style engine: transitions keep real time.
 *  At this rate longest one, 350 ms, ends inside first real frame after it starts, so no
 *  check waits on real time to see transition finish.
 */
const RATE_TIMELINE = 10000;

/** Idle period each idle callback is granted on simulated clock, as browser grants at most. */
const MILLISECONDS_IDLE = 50;

/** Pages whose time is simulated. */
const pages_simulated = new WeakSet<Page>();

declare global {
  interface Window {
    /** Browser's own animation frame, kept before clock stands in for it. */
    __frame_real?: (callback: FrameRequestCallback) => number;
    /** Canvas of one clear pixel, which `runSpan` clears again for each frame. */
    __pixel_real?: CanvasRenderingContext2D | null;
    /** Playwright's own clock inside page, which its `clock.runFor` moves too. */
    __pwClock?: { controller: { runFor: (milliseconds: number) => Promise<void> } };
  }
}

/** Put page on simulated clock, paused, before its scripts run.
 *
 *  Called before `goto`, since clock must stand in front of page's first timer.
 */
export async function simulateClock(page: Page): Promise<void> {
  // Registered before clock, so it runs first and keeps frame clock replaces.
  await page.addInitScript(() => {
    window.__frame_real = window.requestAnimationFrame.bind(window);
  });
  // Stop clock in one call, which installs it too. Playwright starts page at real milliseconds
  //   that pass between two, so page then started later on slower machine.
  await page.clock.pauseAt(new Date('2026-01-01T00:00:01Z'));
  // Idle period as browser grants it at longest, 50 ms, rather than none at all.
  //   Playwright's idle callback says no time remains and no timeout passed, so work that asks
  //   for room before running, as diagnostics' slow pass does, would wait out its latest time.
  await page.addInitScript((milliseconds) => {
    const idle = window.requestIdleCallback;
    window.requestIdleCallback = (job, options) => idle(
      (deadline) => job({ didTimeout: deadline.didTimeout, timeRemaining: () => milliseconds }),
      options,
    );
  }, MILLISECONDS_IDLE);
  pages_simulated.add(page);
}

/** Run page's CSS transitions at `RATE_TIMELINE`, so none is waited on in real time.
 *
 *  Called after `goto`: rate belongs to document's timeline, which navigation replaces.
 */
export async function hastenTransitions(devtools: CDPSession): Promise<void> {
  await devtools.send('Animation.enable');
  await devtools.send('Animation.setPlaybackRate', { playbackRate: RATE_TIMELINE });
}

/** Run page's CSS transitions as reader sees them, so walk can pause each on its way. */
export async function slowTransitions(devtools: CDPSession): Promise<void> {
  await devtools.send('Animation.setPlaybackRate', { playbackRate: 1 });
}

/** Whether this page runs on simulated clock. */
export function isSimulated(page: Page): boolean {
  return pages_simulated.has(page);
}

/** Move simulated time this far, one frame at time, each after real rendering step.
 *
 *  Page runs whole span in one call, and moves Playwright's clock from inside, as `clock.runFor`
 *    does. That one asks browser twice for each frame, and has it keep one more script each time.
 *  Cost: name of that clock belongs to Playwright, whose version is pinned. Page with frames of
 *    its own would need clock of each moved, and none here has any.
 *  One clear pixel is cleared again in each frame, so browser has something to draw: it holds
 *    frame in which nothing changed until next one is due, 17 ms later.
 */
async function runSpan(page: Page, milliseconds: number): Promise<void> {
  if (milliseconds <= 0) return;
  await page.evaluate(async ([span, most]) => {
    const [frame, clock] = [window.__frame_real, window.__pwClock?.controller];
    if (frame === undefined || clock === undefined) {
      throw new Error('Page on simulated clock holds no clock of Playwright.');
    }
    if (window.__pixel_real === undefined) {
      const canvas = document.createElement('canvas');
      canvas.width = canvas.height = 1;
      canvas.style.cssText = 'position: fixed; top: 0; left: 0; pointer-events: none;';
      document.documentElement.append(canvas);
      window.__pixel_real = canvas.getContext('2d');
    }
    for (let left = span; left > 0; left -= most) {
      window.__pixel_real?.clearRect(0, 0, 1, 1);
      await new Promise<void>((done) => { frame(() => { done(); }); });
      await clock.runFor(Math.min(left, most));
    }
  }, [milliseconds, MILLISECONDS_FRAME] as const);
}

/** Move simulated time on by this many milliseconds, firing every timer and frame inside it.
 *
 *  What stood in for fixed sleep: how long gesture is held, or how long absence is watched,
 *  is now span of page's own time, and same on every machine.
 */
export async function advance(page: Page, milliseconds: number): Promise<void> {
  if (!isSimulated(page)) {
    throw new Error('`advance` moves simulated time; this page runs on real clock.');
  }
  await runSpan(page, milliseconds);
}

/** Let page draw this many more frames.
 *
 *  Simulated page moves its clock that far; real one waits on its own animation frames.
 */
export async function advanceFrames(page: Page, frames: number): Promise<void> {
  if (isSimulated(page)) {
    await runSpan(page, frames * MILLISECONDS_FRAME);
    return;
  }
  await page.evaluate((given) => new Promise<void>((done) => {
    let seen = 0;
    const step = (): void => {
      seen += 1;
      if (seen >= given) done(); else requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  }), frames);
}

/** Step page one frame at time until condition holds, and raise where it never does.
 *
 *  Condition is read at each frame boundary, so where it first holds is same frame on every
 *  machine. Real-clock page steps its own frames, so count of frames bounds wait there too,
 *  and no limit on time decides verdict (Article IX.12).
 */
export async function waitUntil<A>(
  page: Page, condition: (given: A) => boolean, given: A,
  frames_most: number = FRAMES_UNTIL_MOST,
): Promise<void> {
  for (let frame = 0; frame <= frames_most; frame += 1) {
    if (await page.evaluate(condition as (given: unknown) => boolean, given as unknown)) return;
    await advanceFrames(page, 1);
  }
  throw new Error(`Condition still false after ${frames_most} frames.`);
}

/** Run page function that waits on page's own timers, while simulated time moves this far.
 *
 *  Clock yields to page between timers, so function's own awaits resolve in order, each at its
 *  own simulated moment. Span must cover every wait function makes: one still waiting at end
 *  of span raises, rather than sleeping on. Real-clock page runs function as it stands.
 */
export async function evaluateOver<R, A = undefined>(
  page: Page, milliseconds: number, work: (given: A) => R | Promise<R>, given?: A,
): Promise<R> {
  const loose = work as (given: unknown) => R | Promise<R>;
  if (!isSimulated(page)) return page.evaluate(loose, given as unknown);
  let is_done = false;
  const running = page.evaluate(loose, given as unknown);
  const noted = running.then(() => { is_done = true; }, () => { is_done = true; });
  await runSpan(page, milliseconds);
  // Page answered before clock did, on one connection, so answer that came has been read.
  if (!is_done) {
    throw new Error(`Page function still waiting after ${milliseconds} simulated ms.`);
  }
  await noted;
  return running;
}

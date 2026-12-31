// Speed checks of two longest waits reader meets, page that opens and demo that loads; not Nim
//   because browser alone says when page stood, and because crossing would forfeit check compiler
//   makes over bodies naming bridge's derived exports.
//   Each bound is budget and pins no fault; readings and factor it is set from are in
//   `PROVENANCE.md`.

import type { Page } from '@playwright/test';
import { report, reportWithin } from './report';

const MILLISECONDS_OPENING = 4000;
const MILLISECONDS_LOADING = 890;
/** Loads of largest demo timed: reader waits for each, so slowest is one held to bound. */
const LOADS_TIMED = 3;

declare global {
  interface Window {
    /** When page's first frame ended, in milliseconds from its address. */
    __opened?: number;
  }
}

/** Mark end of page's first frame, on page that has no address yet.
 *
 *  Stands in for `requestAnimationFrame` until that frame alone, so later ones run as reader's do.
 */
export async function markOpening(page: Page): Promise<void> {
  await page.addInitScript(() => {
    const ask = window.requestAnimationFrame.bind(window);
    window.requestAnimationFrame = (run) => ask((at) => {
      run(at);
      if (window.__opened !== undefined) return;
      window.__opened = performance.now();
      window.requestAnimationFrame = ask;
    });
  });
}

/** Time page from its address to end of its first frame, with script run and scene built.
 *
 *  Script's end counts too, since browser may draw first frame before it has read whole page.
 *  What graphics processor still draws then is left out.
 */
export async function driveOpened(page: Page): Promise<void> {
  const milliseconds = await page.evaluate(() => {
    const [opened] = performance.getEntriesByType('navigation') as PerformanceNavigationTiming[];
    if (opened === undefined || window.__opened === undefined) return -1;
    return Math.max(opened.loadEventEnd, window.__opened);
  });
  reportWithin(
    'the page opens and builds its first frame inside its budget', milliseconds, 0,
    MILLISECONDS_OPENING, 'ms',
  );
}

/** Time largest demo from press of its button to end of first frame that builds it.
 *
 *  What graphics processor still draws then is left out.
 */
export async function driveLoadTimed(page: Page, objects: number): Promise<void> {
  const loaded = await page.evaluate(async (given) => {
    const button = document.getElementById(`button-load-demo-${given.objects}`);
    let slowest = -1;
    for (let i = 0; i < given.loads; i += 1) {
      const started = performance.now();
      button?.click();
      // Page asked for its frame before this does, so its own callback runs first.
      await new Promise((done) => requestAnimationFrame(done));
      slowest = Math.max(slowest, performance.now() - started);
      await new Promise((done) => requestAnimationFrame(done));
    }
    return { count: nimSceneCount(), slowest };
  }, { objects, loads: LOADS_TIMED });
  report(
    'the largest demo really loaded for its reading', loaded.count === objects,
    `${loaded.count} objects`,
  );
  reportWithin(
    `the slowest of ${LOADS_TIMED} loads of the largest demo stands inside its budget`,
    loaded.slowest, 0, MILLISECONDS_LOADING, 'ms, press to first frame',
  );
}

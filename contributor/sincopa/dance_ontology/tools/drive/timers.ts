// Count frames that page asks for, and hold or await its timers, so harness settles on what moved;
//   not Nim because each expression here runs inside page, where TypeScript checks it against
//   DOM's own types.
//   Explorer ends move by timer that paints nothing, so no mark on page shows that end.
//     Harness reads its timers instead, and never waits span of time (Article IX.12).
//   Held timer runs once harness lets it go, so act falls in middle of move on any machine.

import type { Page } from '@playwright/test';

/** What page counts and holds, as init script below puts it on window. */
interface Timing {
  /** Count frames that page asked for since it loaded. */
  count_frames: number;
  /** Tell whether timers that come due wait until harness lets them go. */
  is_holding: boolean;
  /** Tell whether timer comes due at once, whatever time it asks for; order stays its own. */
  is_hurried: boolean;
  /** Run each timer that came due while held, in order, and hold none from then on. */
  release: () => void;
  /** Wait until page has no timer left. */
  settled: () => Promise<void>;
  /** Wait until browser painted two frames, past any figure that last act writes. */
  painted: () => Promise<void>;
}

declare global {
  interface Window {
    timing: Timing;
  }
}


/** Count and hold timers and frames of each document that page opens from now on. */
export async function timePage(page: Page): Promise<void> {
  await page.addInitScript(() => {
    const [realTimer, realFrame] =
      [window.setTimeout.bind(window), window.requestAnimationFrame.bind(window)];
    const held: Array<() => void> = [];
    let waiting: Array<() => void> = [];
    let count_pending = 0;
    const timing: Timing = {
      count_frames: 0,
      is_holding: false,
      is_hurried: false,
      release: () => {
        timing.is_holding = false;
        for (const run of held.splice(0)) run();
      },
      settled: () => new Promise((resolve) => {
        if (count_pending === 0) resolve();
        else waiting.push(resolve);
      }),
      painted: () => new Promise((resolve) => {
        realFrame(() => realFrame(() => {
          const channel = new MessageChannel();
          channel.port1.onmessage = () => resolve();
          channel.port2.postMessage(0);
        }));
      }),
    };
    window.timing = timing;
    window.requestAnimationFrame = (callback) => {
      timing.count_frames += 1;
      return realFrame(callback);
    };
    window.setTimeout = ((callback: () => void, ms?: number) => {
      count_pending += 1;
      const run = (): void => {
        callback();
        count_pending -= 1;
        if (count_pending > 0) return;
        for (const resolve of waiting) resolve();
        waiting = [];
      };
      return realTimer(
        () => { if (timing.is_holding) held.push(run); else run(); },
        timing.is_hurried ? 0 : ms,
      );
    }) as typeof window.setTimeout;
  });
}

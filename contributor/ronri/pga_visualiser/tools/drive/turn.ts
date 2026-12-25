// Check that turn of view leaves scale of scene standing; not Nim because key is held through
//   real keyboard events, and scale is read off frames that page drew.

import type { Page } from '@playwright/test';
import { toHome } from './acts';
import { waitFrames } from './frame';
import { clearTheGlass, focusCanvas } from './gestures';
import { report } from './report';

/** Most frames one whole turn of view may take: key turns it once in under seven seconds. */
const FRAMES_TURN_MOST = 1200;

/** Most that one frame of turn may move scale, as ratio.
 *
 *  Object that crosses edge of view changes scale, by 1.38 at most in opening scene. Object
 *  beside eye once took it through fourteen orders of magnitude in one step.
 *  Window's `--drive-turn` holds same bound.
 */
const RATIO_SCALE_MOST = 2.0;

/** Hold arrow key through one whole turn about eye, and read scale and its bar in each frame. */
export async function driveTurnScale(page: Page, where: string): Promise<void> {
  await clearTheGlass(page);
  await toHome(page);
  await focusCanvas(page);
  const read = () => page.evaluate(() => ({
    azimuth: nimCameraAzimuth(),
    scale: nimCameraScaleLocal(),
    span: nimRuler(window.innerWidth, window.innerHeight)[0] ?? 0,
  }));
  let last = await read(), turned = 0, worst = 1, bars_lost = 0, frames = 0;
  await page.keyboard.down('ArrowRight');
  while (turned < 2 * Math.PI && frames < FRAMES_TURN_MOST) {
    await waitFrames(page, 1);
    const now = await read();
    const step = Math.abs(now.azimuth - last.azimuth);
    turned += Math.min(step, 2 * Math.PI - step); // Azimuth starts again after whole turn.
    worst = Math.max(worst, now.scale / last.scale, last.scale / now.scale);
    if (now.span <= 0) bars_lost += 1;
    last = now;
    frames += 1;
  }
  await page.keyboard.up('ArrowRight');
  report(
    `a whole turn of the view leaves the scale standing, ${where}`,
    turned >= 2 * Math.PI && worst <= RATIO_SCALE_MOST && bars_lost === 0,
    `turned ${turned.toFixed(2)} rad in ${frames} frames; one frame moved the scale by ` +
      `${worst.toPrecision(3)} times at most, and ${bars_lost} drew no bar`,
  );
  await toHome(page);
}

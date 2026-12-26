// Hold that drag and wheel turn and zoom view of simulation, and that Claude host finds no canvas
//   under them, by real mouse on built page; not Nim because question is browser's own, asked
//   through Playwright's API, which Nim reaches only through glue that would leave every expression
//   run inside page unchecked string.
//   Host reads back each canvas that it finds under press, which can hold frame (CONTRIBUTOR.md,
//       Pages and assets).
//     It finds them through `document.elementsFromPoint`, so law asks same call.
//   Domain: page on host, whose stand-in is `window.claude` alone, and page opened from file.
//     First recording is still, so nothing but act redraws view.

import type { Browser, Page } from '@playwright/test';
import { pathToFileURL } from 'node:url';

/** Places in view to press, as shares of its box: middle, and near two corners. */
const PLACES = [[0.5, 0.5], [0.05, 0.05], [0.95, 0.9]] as const;

/** Length of drag in each way, in CSS pixels. */
const DRAG = 40;


/** Read picture that view shows, as data. */
async function picture(page: Page): Promise<string> {
  return await page.locator('canvas#view').evaluate((view) =>
    (view as HTMLCanvasElement).toDataURL());
}


/** Hold drag and wheel of page at `path`, on host and off it; throw where law fails. */
export async function holdDrags(browser: Browser, path: string): Promise<void> {
  let count = 0;
  for (const is_hosted of [true, false]) {
    const page = await browser.newPage();
    if (is_hosted) {
      await page.addInitScript(() => { Object.defineProperty(window, 'claude', { value: {} }); });
    }
    await page.goto(pathToFileURL(path).href);
    const view = page.locator('canvas#view');
    await view.scrollIntoViewIfNeeded();
    const box = await view.boundingBox();
    if (box === null) throw new Error('Simulation shows view; got none.');
    for (const [across, down] of PLACES) {
      const [x, y] = [box.x + across * box.width, box.y + down * box.height];

      // Ask what host asks at press.
      const canvases = await page.evaluate(([x, y]) =>
        document.elementsFromPoint(x, y).filter((element) => element.matches('canvas')).length,
      [x, y] as const);
      if (canvases !== (is_hosted ? 0 : 1)) {
        const where = is_hosted ? 'on host finds no canvas' : 'off host finds one canvas';
        throw new Error(`Press ${where}; got \`${canvases}\`.`);
      }

      // Turn view by drag, then zoom it by wheel, and look that each one drew it anew.
      const before = await picture(page);
      await page.mouse.move(x, y);
      await page.mouse.down();
      await page.mouse.move(x + DRAG, y - DRAG, { steps: 4 });
      await page.mouse.up();
      const turned = await picture(page);
      await page.mouse.move(x, y);
      const rested = await picture(page);
      await page.mouse.wheel(0, 100);
      await page.waitForFunction((was) =>
        (document.getElementById('view') as HTMLCanvasElement).toDataURL() !== was, rested);
      if (turned === before) throw new Error('Drag turns view; got same picture.');
      if (rested !== turned) throw new Error('Drag ends at release; got view that turns on.');
      count += 1;
    }
    await page.close();
  }
  console.log(`Held drag and wheel of simulation at ${count} places, on host and off it.`);
}

// Hold that drag, wheel and touch turn and zoom view of simulation, and that Claude host finds no
//   canvas under them, by real mouse and touch on built page; not Nim because question is browser's
//   own, asked through Playwright's API, which Nim reaches only through glue that would leave every
//   expression run inside page unchecked string.
//   Host reads back each canvas that it finds under press, which can hold frame (CONTRIBUTOR.md,
//       Pages and assets).
//     It finds them through `document.elementsFromPoint`, so law asks same call, over grid of view.
//   Domain: page on host, whose stand-in is `window.claude` alone, and page opened from file.
//     Each drag stays in view, or leaves it over panel beside it. Second drag follows each one,
//         since drag that leaves something selected behind is one that next drag trips over.
//     First recording is still, so nothing but act redraws view.

import type { Browser, CDPSession, Page } from '@playwright/test';
import { pathToFileURL } from 'node:url';

/** Shares of box of view that grid of presses goes over, each way. */
const SHARES = [0.01, 0.25, 0.5, 0.75, 0.99];

/** Length of drag in each way, in CSS pixels. */
const DRAG = 40;

/** Wait so long for page to draw what wheel asked for, in ms; only its failure takes that long. */
const WAIT = 5000;

/** Place on page, in CSS pixels. */
type Place = { x: number; y: number };


/** Read picture that view shows, as data. */
async function picture(page: Page): Promise<string> {
  return await page.locator('canvas#view').evaluate((view) =>
    (view as HTMLCanvasElement).toDataURL());
}


/** Drag by mouse from one place to other, then move on with no button down. */
async function drag(page: Page, from: Place, to: Place): Promise<{ held: string; after: string }> {
  await page.mouse.move(from.x, from.y);
  await page.mouse.down();
  await page.mouse.move(to.x, to.y, { steps: 6 });
  await page.mouse.up();
  const held = await picture(page);
  await page.mouse.move(from.x, from.y, { steps: 3 });
  return { held, after: await picture(page) };
}


/** Drag by one finger from one place to other. */
async function swipe(session: CDPSession, from: Place, to: Place): Promise<void> {
  const send = async (type: 'touchStart' | 'touchMove' | 'touchEnd', places: Place[]) =>
    await session.send('Input.dispatchTouchEvent', { type, touchPoints: places });
  await send('touchStart', [from]);
  for (let step = 1; step <= 6; step += 1) {
    const share = step / 6;
    await send('touchMove', [{
      x: from.x + (to.x - from.x) * share, y: from.y + (to.y - from.y) * share,
    }]);
  }
  await send('touchEnd', []);
}


/** Hold drag, wheel and touch of page at `path`, on host and off it; throw where law fails. */
export async function holdDrags(browser: Browser, path: string): Promise<void> {
  let count = 0;
  for (const is_hosted of [true, false]) {
    const where = is_hosted ? 'on host' : 'off host';
    const context = await browser.newContext({ hasTouch: true });
    const page = await context.newPage();
    if (is_hosted) {
      await page.addInitScript(() => { Object.defineProperty(window, 'claude', { value: {} }); });
    }
    await page.goto(pathToFileURL(path).href);
    const view = page.locator('canvas#view');
    await view.scrollIntoViewIfNeeded();
    const [box, panel] = [await view.boundingBox(), await page.locator('.panel').boundingBox()];
    if (box === null || panel === null) throw new Error('Simulation shows view and panel.');
    const at = (across: number, down: number): Place =>
      ({ x: box.x + across * box.width, y: box.y + down * box.height });

    // Ask what host asks at press, over whole view.
    for (const across of SHARES) {
      for (const down of SHARES) {
        const canvases = await page.evaluate(({ x, y }) =>
          document.elementsFromPoint(x, y).filter((element) => element.matches('canvas')).length,
        at(across, down));
        if (canvases !== (is_hosted ? 0 : 1)) {
          throw new Error(`Press ${where} finds ${is_hosted ? 'no canvas' : 'one canvas'}; ` +
            `got \`${canvases}\` at \`${across}, ${down}\` of view.`);
        }
        count += 1;
      }
    }

    // Drag in view, and out of it over panel, twice each: view turns, and stops at release.
    const middle = at(0.5, 0.5);
    const outside = { x: panel.x + panel.width / 2, y: middle.y - DRAG };
    for (const to of [{ x: middle.x + DRAG, y: middle.y - DRAG }, outside]) {
      for (const turn of ['first', 'second']) {
        const before = await picture(page);
        const { held, after } = await drag(page, middle, to);
        if (held === before) throw new Error(`Drag turns view ${where}; got same at ${turn}.`);
        if (after !== held) throw new Error(`Drag ends at release ${where}; got none at ${turn}.`);
        const selected = await page.evaluate(() => getSelection()?.toString() ?? '');
        if (selected !== '') {
          throw new Error(`Drag selects no text ${where}; got \`${selected.length}\` letters.`);
        }
        count += 1;
      }
    }

    // Drag that browser takes for its own ends too, as where page is selected whole.
    await page.keyboard.press('Control+A');
    const taken = await drag(page, middle, { x: middle.x + DRAG, y: middle.y });
    if (taken.after !== taken.held) throw new Error(`Drag that is cancelled ends ${where}.`);
    await page.evaluate(() => getSelection()?.removeAllRanges());

    // Finger turns view and never scrolls page.
    const session = await context.newCDPSession(page);
    const [before, scrolled] = [await picture(page), await page.evaluate(() => scrollY)];
    await swipe(session, middle, { x: middle.x + DRAG, y: middle.y - 3 * DRAG });
    if (await picture(page) === before) throw new Error(`Touch turns view ${where}; got same.`);
    if (await page.evaluate(() => scrollY) !== scrolled) {
      throw new Error(`Touch on view scrolls no page ${where}; got it scrolled.`);
    }

    // Wheel zooms view.
    const rested = await picture(page);
    await page.mouse.move(middle.x, middle.y);
    await page.mouse.wheel(0, 100);
    await page.waitForFunction((was) =>
      (document.getElementById('view') as HTMLCanvasElement).toDataURL() !== was, rested,
    { timeout: WAIT }).catch(() => { throw new Error(`Wheel zooms view ${where}; got same.`); });
    count += 3;
    await context.close();
  }
  console.log(`Held drag, wheel and touch of simulation, ${count} times, on host and off it.`);
}

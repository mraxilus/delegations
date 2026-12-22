// Checks for wheel zoom, and what it aims at; not Nim because they turn real wheel through
//   Playwright, whose API exists only in node.
//   Zoom anchors on very object pointer is over, so pixel it was on is pixel it stays on.
//   Suites cannot reach that: nothing in them has pointer.

import type { Page } from '@playwright/test';
import { depthOf, readCamera, settleCamera, spanOf, type Stance } from './camera';
import { waitFrames } from './frame';
import { report, reportWithin } from './report';

/** Screen pixel one object's anchor draws at, or nothing where it is off screen. */
export async function pixelOf(page: Page, handle: number): Promise<number[] | null> {
  return page.evaluate((one) => {
    const at = nimAnchorScreen(one, window.innerWidth, window.innerHeight);
    return at.length >= 2 ? [at[0] as number, at[1] as number] : null;
  }, handle);
}

/** Pick object standing furthest from every other on screen, of `kind` where one is named.
 *
 *  Rather than whichever handle happens to be last. Zoom aims at what `picking.pickNearest`
 *  finds under pointer, and that ranks point above plane, so pointer over two overlapping
 *  objects anchors on thinner one and check would be measuring object it did not aim at.
 *  Opening scene has point sitting few pixels from ground plane's own drawn anchor.
 *  Kind is word `nimObjectKindWord` gives; empty takes any.
 */
export async function handleAlone(page: Page, kind = ''): Promise<number> {
  const handles = await page.evaluate(() => nimSceneHandles());
  const anchors: Array<{ handle: number; at: number[]; word: string }> = [];
  for (const handle of handles) {
    const at = await pixelOf(page, handle);
    const word = await page.evaluate((one) => nimObjectKindWord(one), handle);
    if (at !== null) anchors.push({ handle, at, word });
  }
  const apartOf = (one: { handle: number; at: number[] }): number => Math.min(
    ...anchors
      .filter((other) => other.handle !== one.handle)
      .map((other) => Math.hypot(
        (one.at[0] ?? 0) - (other.at[0] ?? 0), (one.at[1] ?? 0) - (other.at[1] ?? 0),
      )),
  );
  const sorted = anchors.filter((one) => kind === '' || one.word === kind)
    .map((one) => ({ handle: one.handle, apart: apartOf(one) }))
    .sort((a, b) => b.apart - a.apart);
  return sorted[0]?.handle ?? 0;
}

/** Turn wheel some notches, one way, letting each land. */
async function wheelBy(page: Page, notches: number, step: number): Promise<void> {
  for (let i = 0; i < notches; i += 1) {
    await page.mouse.wheel(0, step);
    await waitFrames(page, 2);
  }
  await settleCamera(page);
}

/** Return to opening stance through key that means it, and check that key on way. */
export async function driveHome(page: Page): Promise<Stance> {
  await page.keyboard.press('Home');
  await settleCamera(page);
  const homed = await readCamera(page);
  report(
    'home returns the camera to where it opened',
    Math.abs(homed.distance - 19) < 1e-6 && Math.abs(homed.pivot[0] ?? 0) < 1e-6 &&
      Math.abs(homed.pivot[1] ?? 0) < 1e-6 && Math.abs((homed.pivot[2] ?? 0) - 1) < 1e-6,
    `distance ${homed.distance.toFixed(3)}, ` +
      `pivot ${homed.pivot.map((v) => v.toFixed(3)).join(', ')}`,
  );
  return homed;
}

/** Drive wheel zoom, and assert what it aimed at. */
export async function driveWheel(page: Page): Promise<void> {
  await driveHome(page);

  const handle_aimed = await handleAlone(page);
  const pixel_before = await pixelOf(page, handle_aimed);
  if (pixel_before === null) {
    report('an object stands on screen to aim the wheel at', false, 'none had a pixel');
    return;
  }
  const before = await readCamera(page);

  await page.mouse.move(pixel_before[0] ?? 0, pixel_before[1] ?? 0);
  await wheelBy(page, 8, -120);
  const pixel_in = await pixelOf(page, handle_aimed);
  const zoomed = await readCamera(page);

  report(
    'the wheel actually zooms',
    zoomed.distance < before.distance * 0.6,
    `distance ${before.distance.toFixed(2)} -> ${zoomed.distance.toFixed(2)}`,
  );

  // Exact, not merely close: zoom anchors on very object pointer is over, so pixel it was
  //   on is pixel it stays on. Anchor on plane through camera's own pivot drifts instead.
  reportWithin(
    'what the pointer is over stays under the pointer',
    Math.hypot(
      (pixel_in?.[0] ?? 0) - (pixel_before[0] ?? 0), (pixel_in?.[1] ?? 0) - (pixel_before[1] ?? 0),
    ),
    0, 1, 'px',
  );

  // Pivot comes to depth of what was zoomed onto, not left behind on level it started at.
  //   Depth along sight line, since object sits off middle of frame and pivot stays on it.
  const world_aimed = await page.evaluate((one) => Array.from(nimAnchorWorld(one)), handle_aimed);
  reportWithin(
    'and the orbit centre comes to its depth',
    Math.abs(depthOf(zoomed, world_aimed) - zoomed.distance), 0, 1e-3, 'units',
  );

  await wheelBy(page, 8, 120);
  const out = await readCamera(page);
  const pixel_out = await pixelOf(page, handle_aimed);
  // Eye and pixel round trip; pivot and distance do not, and are not meant to. Pivot came
  //   to object's depth on way in and stays, so orbit after is about what was zoomed onto.
  const off_eye = spanOf(out.eye, before.eye);
  const off_pixel = Math.hypot(
    (pixel_out?.[0] ?? 0) - (pixel_before[0] ?? 0), (pixel_out?.[1] ?? 0) - (pixel_before[1] ?? 0),
  );
  report(
    'a wheel notch each way is a round trip',
    off_eye < 1e-3 && off_pixel < 1,
    `eye off by ${off_eye.toFixed(4)} units, pixel off by ${off_pixel.toFixed(2)} px`,
  );

  // Over empty sky, with nothing selected, wheel has nothing to come in to and does
  //   nothing. Once it carried eye at scale of distance to pivot, and scaled that distance
  //   by each notch until near floor (repository issue 535).
  await driveHome(page);
  const sky = await page.evaluate(() => {
    const canvas = document.getElementById('gl') as HTMLCanvasElement;
    const rect = canvas.getBoundingClientRect();
    const [x, y] = [rect.left + 0.5 * rect.width, rect.top + 0.15 * rect.height];
    nimUpdateCursor(x - rect.left, y - rect.top);
    nimUpdateHover(canvas.clientWidth, canvas.clientHeight);
    return { x, y, hovered: nimHoverHandle(), selected: nimSelectionCount() };
  });
  const still = await readCamera(page);
  await page.mouse.move(sky.x, sky.y);
  await wheelBy(page, 20, -120);
  const after_sky = await readCamera(page);
  report(
    'with nothing selected, twenty notches over empty sky move nothing',
    sky.hovered === -1 && sky.selected === 0 && spanOf(still.eye, after_sky.eye) === 0 &&
      after_sky.distance === still.distance,
    `hover ${sky.hovered}, selected ${sky.selected}; eye moved ` +
      `${spanOf(still.eye, after_sky.eye)}, distance to the pivot ` +
      `${still.distance.toFixed(4)} -> ${after_sky.distance.toFixed(4)}`,
  );

  // With point `b` selected, wheel dollies about pivot, which stands on it, wherever pointer
  //   stands: in over another object, out over sky, and in over it again. Once it came in to
  //   what pointer was over, and pivot left point picked.
  await driveHome(page);
  const picked = await page.evaluate(
    () => nimSceneHandles().find((one) => nimObjectLabel(one) === 'b') ?? -1,
  );
  const other = await page.evaluate(
    () => nimSceneHandles().find((one) => nimObjectLabel(one) === 'c') ?? -1,
  );
  await page.evaluate((one) => nimSelectOnly(one), picked);
  await settleCamera(page);
  const framed = await readCamera(page);
  const world_picked = await page.evaluate((one) => Array.from(nimAnchorWorld(one)), picked);
  const pixel_other = await pixelOf(page, other);
  const pivots_off: number[] = [];
  for (const [at, step, notches] of [
    [pixel_other, -120, 10], [[sky.x, sky.y], 120, 20], [pixel_other, -120, 10],
  ] as [number[] | null, number, number][]) {
    await page.mouse.move(at?.[0] ?? 0, at?.[1] ?? 0);
    await wheelBy(page, notches, step);
    pivots_off.push(spanOf((await readCamera(page)).pivot, world_picked));
  }
  const held = await readCamera(page);
  await page.evaluate(() => clearSelection());
  report(
    'with a point selected, the wheel in and out over other objects keeps the pivot on it',
    pixel_other !== null && Math.max(...pivots_off) < 1e-4 &&
      Math.abs(held.distance - framed.distance) < 1e-3 * framed.distance,
    `pivot off the point by ${pivots_off.map((off) => off.toExponential(2)).join(', ')}; ` +
      `distance ${framed.distance.toFixed(3)} -> ${held.distance.toFixed(3)}`,
  );

  // Notch, or right drag, inside ease of right-click pick of `b`. With selection both turn and
  //   dolly about pivot it already has, so ease still lands pivot on `b`.
  //   Not halt, which stops ease where it stands: pivot stayed short of `b`, and every zoom
  //   after dollied about that.
  const offs_eased: number[] = [];
  for (const gesture of ['notch', 'drag']) {
    await driveHome(page);
    const at = (await pixelOf(page, picked)) ?? [0, 0];
    await page.mouse.move(at[0] ?? 0, at[1] ?? 0);
    await page.mouse.click(at[0] ?? 0, at[1] ?? 0, { button: 'right' });
    await waitFrames(page, 2);
    await page.mouse.move(sky.x, sky.y);
    if (gesture === 'notch') {
      await page.mouse.wheel(0, -120);
      await waitFrames(page, 2);
    } else {
      await page.mouse.down({ button: 'right' });
      for (let step = 1; step <= 3; step += 1) {
        await page.mouse.move(sky.x, sky.y + 10 * step);
        await waitFrames(page, 1);
      }
      await page.mouse.up({ button: 'right' });
    }
    await settleCamera(page);
    offs_eased.push(spanOf((await readCamera(page)).pivot, world_picked));
  }
  await page.evaluate(() => clearSelection());
  report(
    'and a notch or a right drag inside the ease of a pick still lands the pivot on it',
    Math.max(...offs_eased) < 1e-4,
    `pivot off the point by ${(offs_eased[0] ?? 0).toExponential(2)} after a notch, and ` +
      `${(offs_eased[1] ?? 0).toExponential(2)} after a drag`,
  );

  // Notches over selection menu once pick of `b` has settled zoom view, as over view itself.
  //   Menu lies over canvas, so wheel there reached nothing, and pick clicked where menu lands
  //   left wheel dead until pointer moved.
  await driveHome(page);
  const at_menu = (await pixelOf(page, picked)) ?? [0, 0];
  await page.mouse.move(at_menu[0] ?? 0, at_menu[1] ?? 0);
  await page.mouse.click(at_menu[0] ?? 0, at_menu[1] ?? 0, { button: 'right' });
  await settleCamera(page);
  const menu = await page.evaluate(() => {
    const rect = (document.getElementById('selection-menu') as HTMLElement)
      .getBoundingClientRect();
    const [x, y] = [rect.left + 0.5 * rect.width, rect.top + 0.5 * rect.height];
    const under = document.elementFromPoint(x, y);
    const is_over = under !== null &&
      (document.getElementById('selection-menu') as HTMLElement).contains(under);
    return { x, y, is_over };
  });
  // Turn three notches of page's own size, as desktop's `--drive-wheel` turns three of SDL's.
  const [pixels_notch, factor_notch] = await page.evaluate(
    () => [nimPixelsNotch(), nimFactorDollyNotch()],
  );
  const before_menu = await readCamera(page);
  await page.mouse.move(menu.x, menu.y);
  await wheelBy(page, 3, -(pixels_notch ?? 0));
  const after_menu = await readCamera(page);

  // One notch in lines, as browser counting lines reports it, zooms as one notch in pixels.
  //   Page read `deltaY` alone, so three lines zoomed by `exp(0.0036)`.
  //   Sent to element that takes view's input: canvas, or layer over it on Claude host.
  const before_lines = await readCamera(page);
  await page.evaluate(() => {
    const surface = document.getElementById('layer-input') ?? document.getElementById('gl');
    surface?.dispatchEvent(new WheelEvent('wheel', {
      deltaY: -3, deltaMode: WheelEvent.DOM_DELTA_LINE, bubbles: true, cancelable: true,
    }));
  });
  await waitFrames(page, 2);
  await settleCamera(page);
  const after_lines = await readCamera(page);
  await page.evaluate(() => clearSelection());
  report(
    'and a wheel over the selection menu zooms the view, about the point picked',
    menu.is_over && after_menu.distance < 0.8 * before_menu.distance &&
      spanOf(after_menu.pivot, world_picked) < 1e-4,
    `pointer over menu ${menu.is_over}; distance ${before_menu.distance.toFixed(3)} -> ` +
      `${after_menu.distance.toFixed(3)}, pivot off the point by ` +
      `${spanOf(after_menu.pivot, world_picked).toExponential(2)}`,
  );

  // Three notches scale page's distance to pivot by what three scale desktop's: one rule.
  //   Page zoomed by its own rate, `exp(0.0012 × travel)`, and desktop by 1.12 for each notch.
  const ratio_page = after_menu.distance / before_menu.distance;
  const ratio_desktop = (factor_notch ?? 0) ** -3;
  report(
    'and three notches zoom the page by what three notches zoom the desktop',
    Math.abs(ratio_page / ratio_desktop - 1) < 1e-6,
    `${pixels_notch} px a notch; distance to the pivot scaled by ` +
      `${ratio_page.toFixed(9)} on the page, and ${ratio_desktop.toFixed(9)} on the desktop`,
  );
  const ratio_lines = after_lines.distance / before_lines.distance;
  report(
    'and a notch the browser reports in lines zooms as a notch in pixels does',
    Math.abs(ratio_lines * (factor_notch ?? 0) - 1) < 1e-6,
    `three lines scaled the distance to the pivot by ${ratio_lines.toFixed(9)}, ` +
      `one notch by ${(1 / (factor_notch ?? 1)).toFixed(9)}`,
  );
}

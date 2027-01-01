// Checks for hover during camera gesture, and for help; not Nim because pointer is driven
//   through Playwright, which node alone reaches, and because crossing would forfeit check
//   compiler makes over `page.evaluate` bodies naming bridge's derived exports.
//   Hover rule is sampled every step, not only at end: one frame of highlight is one too
//   many, and suite that read only final state would miss string of them lighting up.

import type { Page } from '@playwright/test';
import { advance, waitUntil } from './clock';
import { settleCamera } from './camera';
import { clearTheGlass } from './gestures';
import { waitFrames } from './frame';
import { report } from './report';
import { handleAlone, pixelOf } from './wheel';

/** Drive orbit sweeping objects past pointer, which must highlight none.
 *
 *  Orbit rather than pan: pan carries world along with drag, so what was under cursor stays
 *  under it, while orbit sweeps objects past pointer that is also moving — which is case
 *  that used to light up string of them.
 */
export async function driveHoverDuringGesture(
  page: Page, width: number, height: number,
): Promise<void> {
  await page.keyboard.press('Home');
  // Clear what earlier checks left on screen, or this measures menu and drawer instead.
  await clearTheGlass(page);

  // Read handles afresh: checks above delete and build, so list captured earlier no longer
  //   names what is alive here.
  const handles = await page.evaluate(() => nimSceneHandles());
  const swept = handles[1];
  if (swept === undefined) {
    report('an object stands to sweep past', false, `${handles.length} objects`);
    return;
  }
  const pixel_swept = await pixelOf(page, swept);
  if (pixel_swept === null) {
    report('that object stands on screen', false, 'no pixel');
    return;
  }

  const start = { x: 80, y: height - 80 };
  await page.mouse.move(start.x, start.y);
  await page.mouse.down();
  let hovered_moving = -1;
  for (let step = 1; step <= 10; step += 1) {
    await page.mouse.move(
      start.x + (((pixel_swept[0] ?? 0) - start.x) * step) / 10,
      start.y + (((pixel_swept[1] ?? 0) - start.y) * step) / 10,
    );
    await page.evaluate(() => nimUpdateHover(window.innerWidth, window.innerHeight));
    const handle = await page.evaluate(() => nimHoverHandle());
    if (handle >= 0) hovered_moving = handle;
    await waitFrames(page, 2);
  }
  await page.mouse.up();
  await settleCamera(page);
  report(
    'a camera drag sweeping over objects highlights none of them',
    hovered_moving < 0, `handle hovered mid-gesture: ${hovered_moving}`,
  );

  // Home first, then aim at where that object stands: claim is that release lets hover
  //   read again, and not that sweep left anything in view. Drag looks now rather than
  //   orbiting, so sight swings far enough to carry swept object off screen, and asking
  //   at its pixel there would read -1 for reason this rule is not about.
  await page.keyboard.press('Home');
  await settleCamera(page);
  const settled = await pixelOf(page, swept);
  if (settled === null) return;
  await page.mouse.move(settled[0] ?? 0, settled[1] ?? 0);
  await page.evaluate(() => nimUpdateHover(window.innerWidth, window.innerHeight));
  const after = await page.evaluate(() => nimHoverHandle());
  report(
    'the highlight comes back the moment the gesture ends',
    after >= 0, `hovering handle ${after} after the release`,
  );
  void width;
}

/** Wait until help panel stands up, or gone. */
async function settleHelp(page: Page, is_shown: boolean): Promise<void> {
  await waitUntil(
    page,
    (given) =>
      (document.getElementById('help-panel')?.classList.contains('show') ?? false) === given,
    is_shown,
  );
}


/** Drive help, which stays open while reader uses what it describes. */
export async function driveHelp(page: Page, width: number, height: number): Promise<void> {
  await page.evaluate(() => showHelp(true));
  await settleHelp(page, true);
  // Simulated span either side: check is that neither click shut panel, and panel staying up
  //   has no event to wait on -- span has to be long enough for it to have gone.
  await page.mouse.click(width / 2, height - 80);
  await advance(page, 200);
  await page.click('#button-drawer');
  await advance(page, 200);
  report(
    'the help stays open while the reader uses what it describes',
    await page.evaluate(
      () => document.getElementById('help-panel')?.classList.contains('show') ?? false,
    ),
    'still open after a click on the canvas and on the drawer',
  );

  const rows = await page.evaluate(() => {
    // Tab strip names its tabs; open catalogue one and count what it renders.
    const tab = Array.from(document.querySelectorAll('#help-tabs button'))
      .find((button) => button.textContent?.trim() === 'operations');
    if (tab === undefined) return -1;
    (tab as HTMLElement).click();
    // Every path's rows live in one box, shown and hidden by tab; count this tab's own.
    return document.querySelectorAll('#help-rows .help-row[data-path="operations"]').length;
  });
  const offered = await page.evaluate(() => nimOperationCount());
  report(
    'the help lists every operation the build offers',
    rows === offered, `${rows} rows, ${offered} operations`,
  );

  await page.click('#help-close');
  await settleHelp(page, false);
  report(
    'the help closes when the reader closes it',
    !(await page.evaluate(
      () => document.getElementById('help-panel')?.classList.contains('show') ?? false,
    )),
    'closed by its own button',
  );
}

/** Milliseconds that tab of link is waited for, before check says that none opened. */
const MILLISECONDS_TAB_MOST = 5000;

/** Follow path above name, which must leave page and its scene where they stand.
 *
 *  Host opens link outside page by itself, so page asks for tab of its own off host alone.
 */
export async function drivePathFollowed(page: Page): Promise<void> {
  const count_before = await page.evaluate(() => nimSceneHandles().length);
  // Answer address here, so check asks no server for it.
  const every = 'https://claude.ai/**';
  await page.context().route(every, (route) => route.fulfill({ body: '' }));
  for (const link of await page.locator('.path a').all()) {
    const [name, address] = [await link.textContent(), await link.getAttribute('href')];
    const [opened] = await Promise.all([
      page.context().waitForEvent('page', { timeout: MILLISECONDS_TAB_MOST }).catch(() => null),
      link.click(),
    ]);
    await opened?.waitForLoadState();
    const reached = opened?.url() ?? 'no tab';
    await opened?.close();
    const count_after = page.url().startsWith('file:')
      ? await page.evaluate(() => nimSceneHandles().length) : 0;
    report(
      `the name ${name} above the page opens in a tab of its own, and the scene stays`,
      reached === address && count_after === count_before,
      `${reached}, ${count_before} objects, then ${count_after}`,
    );
  }
  await page.context().unroute(every);
}

/** Hold that page leaves that link to host, whose viewer lets no page open tab. */
export async function drivePathHosted(page: Page): Promise<void> {
  const targets = await page.locator('.path a').evaluateAll(
    (links) => links.map((link) => link.getAttribute('target')));
  report('each name above the page is a plain link, for the host to open',
    targets.length > 0 && targets.every((target) => target === null),
    `targets ${targets.map(String).join(', ')}`);
}

/** Widths chip row is swept at, either side of where its toggles move into menu.
 *
 *  408 is least width that holds six controls on one line; at 407 last of them would wrap. Both
 *  are asked, so check holds boundary itself rather than two points far from it -- rule written
 *  one pixel out passes every sweep that never lands on it.
 *  320 is narrowest phone worth drawing, and 1200 is suite's own viewport.
 */
const WIDTHS_ROW_SWEPT = [1200, 500, 409, 408, 407, 394, 360, 320];

/** Assert chip row fits at every width, and that its toggles are reachable wherever they sit.
 *
 *  Row carries six controls and fits down to 408px. Below that it wraps, and menu button would
 *  stand alone on second line. Axes and grid move into menu popover there instead.
 *  Reachability is asserted beside fit, deliberately: row that fits because two controls were
 *  dropped on floor is not fixed, it is broken more quietly. Toggles are counted wherever
 *  they are, and asked to be exactly one pair at every width.
 */
export async function driveChipRowFits(page: Page): Promise<void> {
  const swept: string[] = [];
  let fitted = true;
  let reachable = true;
  for (const width of WIDTHS_ROW_SWEPT) {
    await page.setViewportSize({ width, height: 800 });
    await waitFrames(page, 3);
    const read = await page.evaluate(() => {
      const row = document.querySelector('.chip-row');
      const menu = document.getElementById('top-menu');
      const toggles = document.querySelector('.toggles');
      if (row === null || menu === null || toggles === null) return null;
      const boxes = Array.from(row.querySelectorAll('button'))
        .map((each) => each.getBoundingClientRect());
      return {
        over: Math.round(
          Math.max(0, Math.max(...boxes.map((box) => box.right)) - window.innerWidth)),
        // Row that wrapped overflows nothing, so ask for line that crosses every button.
        is_one_line: Math.max(...boxes.map((box) => box.top)) <
          Math.min(...boxes.map((box) => box.bottom)),
        // Where pair actually stands, asked of DOM rather than of breakpoint, so check reads
        //   what reader would reach for, never what rule intended.
        housed: menu.contains(toggles) ? 'menu' : 'row',
        pairs: document.querySelectorAll('#toggle-axes, #toggle-grid').length,
      };
    });
    if (read === null) { fitted = false; break; }
    if (read.over > 0 || !read.is_one_line) fitted = false;
    if (read.pairs !== 2) reachable = false;
    swept.push(
      `${width}: ${read.over} px over, on ${read.is_one_line ? 'one line' : 'two lines'}, in the ` +
        read.housed,
    );
  }
  await page.setViewportSize({ width: 1200, height: 900 });
  await waitFrames(page, 3);
  report(
    'the chip row fits on one line at every width, and its toggles are reachable wherever they sit',
    fitted && reachable,
    swept.join('; '),
  );
}


/** Drive mouse with no button down onto object and off it, which hover must follow.
 *
 *  As found (repository issue 566): plain mouse move returned before marking hover stale, so
 *  ring moved only on press, wheel or drag. Every other hover check calls `nimUpdateHover`
 *  itself, so none saw it. Here only pointer events reach page, and frame refreshes hover.
 *  Domain: entering object from empty sky, and leaving it for empty sky again.
 */
export async function driveHoverFollowsMouse(page: Page): Promise<void> {
  await page.keyboard.press('Home');
  await settleCamera(page);
  await clearTheGlass(page);
  const handle = await handleAlone(page);
  const pixel = handle < 0 ? null : await pixelOf(page, handle);
  if (pixel === null) {
    report('an object stands on screen to hover', false, `handle ${handle}`);
    return;
  }
  // Find empty sky by asking bridge directly: setup only, never verdict.
  const corners = await page.evaluate(() => [
    { x: 6, y: window.innerHeight - 6 }, { x: window.innerWidth - 6, y: window.innerHeight - 6 },
    { x: 6, y: 6 }, { x: window.innerWidth - 6, y: 6 },
  ]);
  let empty: { x: number; y: number } | null = null;
  for (const corner of corners) {
    await page.mouse.move(corner.x, corner.y);
    await page.evaluate(() => nimUpdateHover(window.innerWidth, window.innerHeight));
    if (await page.evaluate(() => nimHoverHandle()) < 0) {
      empty = corner;
      break;
    }
  }
  if (empty === null) {
    report('a corner of empty sky stands to start from', false, 'every corner hovers');
    return;
  }

  await page.mouse.move(pixel[0] ?? 0, pixel[1] ?? 0, { steps: 4 });
  await waitFrames(page, 3);
  const entered = await page.evaluate(() => nimHoverHandle());
  await page.mouse.move(empty.x, empty.y, { steps: 4 });
  await waitFrames(page, 3);
  const left = await page.evaluate(() => nimHoverHandle());
  report(
    'a mouse moved onto an object with no button down hovers it, and off it hovers nothing',
    entered === handle && left < 0,
    `hovering ${entered} over handle ${handle}, then ${left} over empty sky`,
  );
}

// Checks for diagnostics section's own clocks and its tree; not Nim because crossing forfeits
//   check compiler makes over bulk of this file: its `page.evaluate` bodies name
//   `PHASES_DIAGNOSTIC`, `element_phase` and rest of panel's own scope, stated by `page.d.ts`.
//   Reading computed style is not what decides it; glue reaches that too.
//   Rows are written only while drawer is open -- gate that stopped whole refresh costing
//   milliseconds five times second with nobody reading it -- and chevron's rotation is
//   resolvable only on rendered element, since inside `display: none` subtree computed
//   transform answers `none` whatever rule says. So these reach panel way reader does.

import type { Page } from '@playwright/test';
import { waitUntil } from './clock';
import {
  countFrames, FRAMES_PHASES_LEAST, median, MILLISECONDS_STEP_CLOCK, rateToward,
  readPhasesTimed, settleReading, underRate, watchFrames,
} from './frame';
import { report } from './report';

/** Wait until drawer and diagnostics section stand as asked.
 *
 *  Both slide, and rows inside them are written on panel's own tick rather than on click, so
 *  `settleReading` is what "section is showing its numbers" means.
 */
async function settleGlass(page: Page, wanted: Glass): Promise<void> {
  await waitUntil(page, (given) => {
    const drawer = document.querySelector('.drawer');
    const section = document.querySelector('.section[data-section="diagnostics"]');
    return (drawer?.classList.contains('open') ?? false) === given.drawer &&
      (section?.classList.contains('open') ?? false) === given.section;
  }, wanted);
  if (!wanted.drawer || !wanted.section) return;
  // Wait for tick that ran since page began to measure: until then, rows may hold last opening's
  //   figures, and act of person is timed by nobody.
  await waitUntil(page, () => nimIsMeasuring(), null);
  const at = await page.evaluate(() => ms_refresh_ui);
  await waitUntil(page, (given) => ms_refresh_ui > given, at);
  // Rows start empty at each opening, and first tick that has closed frame to read fills them.
  await settleFigures(page, '#diagnostic-frametime');
}

/** Wait until one of these figures of panel reads time, as first tick with frame to read gives. */
async function settleFigures(page: Page, selector: string): Promise<void> {
  await waitUntil(page, (given) => Array.from(document.querySelectorAll(given))
    .some((figure) => / ms/.test(figure.textContent ?? '')), selector);
}


/** Wait until this branch of tree stands open, and its rows have been written. */
export async function settleBranch(page: Page, node: string): Promise<void> {
  await waitUntil(
    page,
    (given) => document.querySelector(`.diagnostic-node[data-node="${given}"]`)
      ?.classList.contains('open') ?? false,
    node,
  );
  await settleFigures(page, `.diagnostic-node[data-node="${node}"] > .diagnostic-children b`);
}


/** Wait until this element's own turn has finished, and rows it revealed have been written.
 *
 *  Waits on transitions element runs, as browser's own `getAnimations` lists them, so chevron
 *  already standing where it was asked to stand runs none and settles at once. Frames bound
 *  wait, never time, so no limit on time decides verdict.
 */
async function settleTurn(page: Page, selector: string): Promise<void> {
  await waitUntil(
    page,
    (given) => !(document.querySelector(given)?.getAnimations()
      .some((animation) => animation instanceof CSSTransition) ?? false),
    selector,
  );
  await settleReading(page);
}

/** Rows every drawing step owns, which must all read live once branch is open. */
const ROWS_STEP = [
  'build', 'camera', 'place', 'furniture', 'scene', 'matrix', 'flatten', 'unaccounted',
  'hover', 'upload', 'overlay', 'ui',
];
/** Rows of both sides of algebra boundary, which stand in branch of their own. */
const ROWS_SIDE = ['placing', 'emitting'];

/** Whether drawer and its diagnostics section stood open, so they can be put back. */
export interface Glass {
  drawer: boolean;
  section: boolean;
}

/** Open drawer and diagnostics section, reporting how they stood before. */
export async function openDiagnostics(page: Page): Promise<Glass> {
  // Let panel that shut just before stop measuring, which its next frame does: opened sooner, it
  //   never stops, and row of list keeps time that list took to come into view.
  await waitUntil(page, () => {
    const shown = document.querySelector('.drawer.open .section.open[data-section="diagnostics"]');
    return shown !== null || !nimIsMeasuring();
  }, null);
  const was = await page.evaluate(() => {
    const drawer = document.querySelector('.drawer');
    const section = document.querySelector('.section[data-section="diagnostics"]');
    const standing = {
      drawer: drawer?.classList.contains('open') ?? false,
      section: section?.classList.contains('open') ?? false,
    };
    if (!standing.drawer) document.getElementById('button-drawer')?.click();
    if (!standing.section) {
      (section?.querySelector('.section-header') as HTMLElement | null)?.click();
    }
    return standing;
  });
  await settleGlass(page, { drawer: true, section: true });
  return was;
}

/** Put drawer and section back exactly as they were found. */
export async function closeDiagnostics(page: Page, was: Glass): Promise<void> {
  await page.evaluate((given) => {
    const drawer = document.querySelector('.drawer');
    const section = document.querySelector('.section[data-section="diagnostics"]');
    if ((drawer?.classList.contains('open') ?? false) !== given.drawer) {
      document.getElementById('button-drawer')?.click();
    }
    if ((section?.classList.contains('open') ?? false) !== given.section) {
      (section?.querySelector('.section-header') as HTMLElement | null)?.click();
    }
  }, was);
  await settleGlass(page, was);
}

/** Assert heap row names unit its figures are in: mebibytes, since it divides by 1048576.
 *
 *  `MB` beside those figures reads as millions of bytes, which they are not. Reports unit
 *  alone, since heap's figures move from run to run.
 *  On real-clock page: simulated clock stands in for `performance`, and heap reads NaN there.
 */
export async function driveHeapUnit(page: Page): Promise<void> {
  const was = await openDiagnostics(page);
  // Tick writes row; browser without heap figures never does, and check then fails on blank.
  //   Frames bound wait, never time.
  await waitUntil(
    page, () => /\d/.test(document.getElementById('diagnostic-heap')?.textContent ?? ''), null,
  ).catch(() => undefined);
  const said = await page.evaluate(
    () => document.getElementById('diagnostic-heap')?.textContent ?? '',
  );
  await closeDiagnostics(page, was);
  const unit = said.trim().split(/\s+/).at(-1) ?? '';
  const is_shaped = /^\d+\.\d \/ \d+ \S+$/.test(said.trim());
  report(
    'the heap row names mebibytes, the unit that its figures are in',
    is_shaped && unit === 'MiB',
    `unit "${unit}", ${is_shaped ? 'after a used and a limit figure' : 'row out of shape'}`,
  );
}

/** Assert count of vertices beside frame time is what page asks GPU to draw for one frame.
 *
 *  Each instanced draw is counted as page makes it: corners of record, once for each record.
 *    Window reads same count from core, so this holds figure of both.
 *  Panel writes its row few times in second, so row can still hold count of earlier frame.
 *    So row is held to what core says once it was written again, and frame bound ends wait.
 */
export async function driveVertices(page: Page): Promise<void> {
  const was = await openDiagnostics(page);
  const read = await page.evaluate(() => {
    const { prototype } = WebGL2RenderingContext;
    const draw = prototype.drawArraysInstanced;
    let asked = 0;
    prototype.drawArraysInstanced = function (mode, first, count, instances): void {
      asked += count * instances;
      draw.call(this, mode, first, count, instances);
    };
    renderFrame(performance.now() / 1000);
    prototype.drawArraysInstanced = draw;
    return { asked, said: nimVerticesReading() };
  });
  const isShown = (): boolean =>
    document.getElementById('diagnostic-vertices')?.textContent === nimVerticesReading();
  const is_shown = await waitUntil(page, isShown, null).then(() => true, () => false);
  const shown = await page.evaluate(
    () => document.getElementById('diagnostic-vertices')?.textContent ?? '');
  await closeDiagnostics(page, was);
  report(
    'the panel says how many vertices the page asks the GPU to draw for a frame',
    read.asked > 0 && read.said === `${read.asked} vertices` && is_shown,
    `asked for ${read.asked}, said "${read.said}", then shown "${shown}"`,
  );
}

/** Wall time each frame of populated sample is slowed toward: many steps of clock. */
const MILLISECONDS_WALL_READ = 2.0;

/** Least share of wall time build reads at median of slowed sample; rest is call around it. */
const SHARE_BUILD_LEAST = 0.5;

/** Check bridge's own build steps: populated, summing within whole, agreeing with clock.
 *
 *  Bridge reports scenery, scene objects and flatten; those must sum to no more than whole
 *  they are steps of, and agree with wall clock held around call from outside. Bands are
 *  generous: `performance.now` is quantised.
 *  Populated is read on frames slowed by ratio that brings machine's typical wall time to
 *  `MILLISECONDS_WALL_READ`: fast machine builds under step of clock and reads zero, which
 *  is no fault. Verdict is share of one clock in other over same frames, so speed cancels
 *  and no limit on time decides it (Article IX.12). One step of clock is allowed for rounding.
 *  Panel stands open for it, since stages are measured only while it shows them.
 */
export async function drivePhaseSums(page: Page, where = ''): Promise<void> {
  const was = await openDiagnostics(page);
  const opened = await countFrames(page);
  await waitUntil(
    page, (wanted) => (window.__phase_frame ?? []).length >= wanted,
    opened + FRAMES_PHASES_LEAST + 3,
  );
  const drawn = await readPhasesTimed(page, opened + 1);
  const rate = rateToward(median(drawn.map((one) => one.wall)), MILLISECONDS_WALL_READ);
  const from = await countFrames(page);
  await underRate(page, rate, () => waitUntil(
    page, (wanted) => (window.__phase_frame ?? []).length >= wanted,
    from + FRAMES_PHASES_LEAST + 2,
  ));
  // First two slowed frames straddle change of rate.
  const slowed = (await readPhasesTimed(page, from + 2)).slice(0, FRAMES_PHASES_LEAST);
  // Slowed frames are this check's own: later checks read frames as page draws them.
  await page.evaluate((at) => {
    if (window.__phase_frame) window.__phase_frame.length = at;
    if (window.__work_frame) window.__work_frame.length = at;
  }, opened);
  await closeDiagnostics(page, was);

  const phases = [...drawn, ...slowed];
  const sane = phases.filter((one) =>
    one.build >= 0 && one.scene >= 0 && one.furniture >= 0 && one.flatten >= 0 &&
    one.furniture + one.scene + one.flatten <= one.build + 1.0 && one.build <= one.wall + 1.0);
  const build = median(slowed.map((one) => one.build));
  const wall = median(slowed.map((one) => one.wall));
  report(
    'the build reports its phases, and they add up' + where,
    drawn.length > FRAMES_PHASES_LEAST && slowed.length >= FRAMES_PHASES_LEAST &&
      sane.length === phases.length && build >= SHARE_BUILD_LEAST * wall - MILLISECONDS_STEP_CLOCK,
    `${sane.length} of ${phases.length} frames consistent, build ${build.toFixed(2)} of wall ` +
      `${wall.toFixed(2)} ms at the median, slowed ${rate} times`,
  );
}

/** Check bridge's build steps under coarse clock, where build under one step reads zero.
 *
 *  Fine clock of machine many times faster reads its build as this clock reads build here,
 *  so check that holds here holds there too.
 */
export async function drivePhaseSumsCoarse(page: Page): Promise<void> {
  await watchFrames(page);
  await drivePhaseSums(page, ', under a clock that steps 1 ms');
}

/** Drive diagnostics tree open, and assert what each branch reveals.
 *
 *  Tree starts wholly closed: reader opens this panel to learn whether frame is slow, and
 *  goes looking for which step only once it is. So subtotals under `build` are checked idle
 *  first, then opened way reader opens them, and only then checked live -- without that
 *  first half, tree that never closed would pass.
 */
export async function driveTree(page: Page): Promise<void> {
  // Page asks once in each frame, so check before this one may have shut panel after last ask.
  await waitUntil(page, () => !nimIsMeasuring(), null, FRAMES_STOP_MOST).catch(() => undefined);
  const shut = await page.evaluate(() => nimIsMeasuring());
  const was = await openDiagnostics(page);

  const closed = await page.evaluate(() => ({
    is_open: document.querySelector('.diagnostic-node[data-node="build"]')
      ?.classList.contains('open') ?? false,
    children: ['furniture', 'scene', 'flatten']
      .map((name) => document.getElementById('diagnostic-' + name)?.textContent ?? ''),
  }));
  report(
    'the frame-time breakdown starts collapsed',
    !closed.is_open && closed.children.every((text) => !/ ms$/.test(text)),
    `node open ${closed.is_open}, children ${JSON.stringify(closed.children)}`,
  );

  await page.evaluate(() => {
    const parent = document.querySelector(
      '.diagnostic-node[data-node="build"] .diagnostic-parent',
    );
    (parent as HTMLElement | null)?.click();
  });
  await settleBranch(page, 'build');
  // Picking runs where pointer moves over view, so it moves once: step that never ran reads dash.
  await page.mouse.move(600, 450);
  await page.mouse.move(610, 450);
  // Tick writes rows inside its own stage, so its row stands from second tick on.
  await settleFigures(page, '#diagnostic-ui');
  await settleFigures(page, '#diagnostic-hover');
  const rows = await page.evaluate((names) => Object.fromEntries(
    names.map((name) => [name, document.getElementById('diagnostic-' + name)?.textContent ?? '']),
  ), ROWS_STEP);
  report(
    'every drawing step has a live row once its branch is opened',
    Object.values(rows).every((text) => / ms$/.test(text)),
    Object.entries(rows).map(([name, text]) => `${name}: ${text}`).join(', '),
  );

  // Window lays its panel out so: stages, share, memory, then pool.
  const order = await page.evaluate(() => {
    const ids = ['build', 'render', 'share-pga', 'crossing-to-algebra', 'heap', 'pool'];
    const found = ids.map((id) => document.getElementById('diagnostic-' + id));
    const is_sorted = found.every((one, i) => {
      const next = found[i + 1];
      return one !== null && (next === undefined || (next !== null &&
        (one.compareDocumentPosition(next) & Node.DOCUMENT_POSITION_FOLLOWING) !== 0));
    });
    return { is_sorted, pool: found[ids.length - 1]?.textContent ?? '' };
  });
  report(
    'the panel lists the stages, the share, the memory and the pool, in the order of the window',
    order.is_sorted && /^\d+ active, \d+ free$/.test(order.pool),
    `in order ${order.is_sorted}, pool \`${order.pool}\``,
  );

  await driveBranch(page);
  await driveSidesShown(page);
  await driveReopened(page, shut);
  // Open scenery too, for checks below which read every row, then put glass back.
  await page.evaluate(() => {
    const parent = document.querySelector(
      '.diagnostic-node[data-node="furniture"] > .diagnostic-parent',
    );
    (parent as HTMLElement | null)?.click();
  });
  await closeDiagnostics(page, was);
}

/** Assert branch opens its own rows and stops there.
 *
 *  `build` is open here and nothing under it has been touched, so two nested branches must
 *  still be shut: their rows out of layout and their chevrons unturned. Rules that reveal
 *  branch's children used descendant combinator, so opening `build` laid whole tree bare
 *  and turned all three chevrons while row writer went on correctly treating inner nodes as
 *  closed. Every deeper row then sat on screen, apparently expanded, showing em dash for
 *  good. Driving every branch open hid it: only opening outermost one does.
 */
async function driveBranch(page: Page): Promise<void> {
  const shut = await page.evaluate(() => {
    // Ask row's own branch container, not `offsetParent`: everything in drawer sits inside
    //   fixed ancestor, which makes `offsetParent` null whatever branch is doing.
    const isLaid = (id: string): boolean => {
      const box = document.getElementById(id)?.closest('.diagnostic-children');
      return box !== null && box !== undefined && getComputedStyle(box).display !== 'none';
    };
    const isTurned = (node: string): boolean => {
      const chev = document.querySelector(
        '.diagnostic-node[data-node="' + node + '"] > .diagnostic-parent .chev',
      );
      return chev !== null && getComputedStyle(chev).transform !== 'none';
    };
    const standing = {
      grid: isLaid('diagnostic-grid'), points: isLaid('diagnostic-points'),
      is_scenery_turned: isTurned('furniture'), is_scene_turned: isTurned('scene'),
    };
    const parent = document.querySelector(
      '.diagnostic-node[data-node="scene"] > .diagnostic-parent',
    );
    (parent as HTMLElement | null)?.click();
    return standing;
  });
  // Read after chevron's own turn has finished: asked in same tick as click, transition
  //   that has not started yet still reports its old transform.
  await settleTurn(page, '.diagnostic-node[data-node="scene"] > .diagnostic-parent .chev');

  const opened = await page.evaluate(() => {
    const isLaid = (id: string): boolean => {
      const box = document.getElementById(id)?.closest('.diagnostic-children');
      return box !== null && box !== undefined && getComputedStyle(box).display !== 'none';
    };
    const isTurned = (node: string): boolean => {
      const chev = document.querySelector(
        '.diagnostic-node[data-node="' + node + '"] > .diagnostic-parent .chev',
      );
      return chev !== null && getComputedStyle(chev).transform !== 'none';
    };
    return {
      points: isLaid('diagnostic-points'), grid: isLaid('diagnostic-grid'),
      is_scene_turned: isTurned('scene'), is_scenery_turned: isTurned('furniture'),
      reading: document.getElementById('diagnostic-points')?.textContent ?? '',
    };
  });
  report(
    'opening a branch reveals its own rows only, and they carry numbers',
    // Shut: neither nested branch is laid out or turned, though their parent is open.
    !shut.grid && !shut.points && !shut.is_scenery_turned && !shut.is_scene_turned &&
      // Opened: scene alone -- its rows appear and chevron turns, scenery stays shut.
      opened.points && opened.is_scene_turned && !opened.grid && !opened.is_scenery_turned &&
      / ms/.test(opened.reading),
    `with build alone open: grid laid ${shut.grid}, points laid ${shut.points}, ` +
      `chevrons turned ${shut.is_scenery_turned}/${shut.is_scene_turned}; after opening ` +
      `scene: points laid ${opened.points} turned ${opened.is_scene_turned} reading ` +
      `"${opened.reading}", grid laid ${opened.grid} turned ${opened.is_scenery_turned}`,
  );
}

/** Assert both sides of boundary are measured only while their branch stands open.
 *
 *  Each side reads clock for each object, so at 5,038 of them they would cost each open panel.
 *  Their second opening starts empty too, read in task of its click, before any frame.
 */
async function driveSidesShown(page: Page): Promise<void> {
  const click = (): Promise<void> => page.evaluate(() => {
    const parent = document.querySelector(
      '.diagnostic-node[data-node="sides"] > .diagnostic-parent',
    );
    (parent as HTMLElement | null)?.click();
  });
  const read = (): Promise<{ is_measured: boolean; rows: string[] }> => page.evaluate(
    (names) => ({
      is_measured: nimIsMeasuringSides(),
      rows: names.map((name) => document.getElementById('diagnostic-' + name)?.textContent ?? ''),
    }), ROWS_SIDE,
  );
  const before = await read();
  await click();
  await settleBranch(page, 'sides');
  const open = await read();
  await click();
  await waitUntil(
    page, () => !nimIsMeasuringSides(), null, FRAMES_STOP_MOST,
  ).catch(() => undefined);
  const after = await read();
  await click();
  const again = await read();
  await click();
  report(
    'and a second opening of their branch starts empty',
    again.rows.every((text) => !/ ms$/.test(text)),
    `"${again.rows.join('", "')}" as it opens`,
  );
  report(
    'both sides of the algebra boundary are measured only while their branch stands open',
    !before.is_measured && before.rows.every((text) => !/ ms$/.test(text)) &&
      open.is_measured && open.rows.every((text) => / ms$/.test(text)) && !after.is_measured,
    `shut ${before.is_measured} "${before.rows.join('", "')}", open ${open.is_measured} ` +
      `"${open.rows.join('", "')}", shut again ${after.is_measured}`,
  );
}

/** Edit, undo, save, load and open list under open diagnostics, and read row of each act.
 *
 *  Each runs from press to frame that engine painted, so rows fill some frames after last one.
 *  Window's `--drive-acts` holds same acts there.
 */
export async function driveActs(page: Page): Promise<void> {
  const was = await openDiagnostics(page);
  // Open panel afresh where earlier check left it open: it forgets each act only as it shuts, and
  //   list that came into view while page still measured has time already.
  if (was.drawer && was.section) {
    await closeDiagnostics(page, { drawer: false, section: true });
    await openDiagnostics(page);
  }
  const read = () => page.evaluate(() => [
    'load', 'edit', 'undo', 'save', 'list',
  ].map((name) => document.getElementById('diagnostic-act-' + name)?.textContent ?? ''));
  const before = await read();
  await page.evaluate(() => {
    const section = document.querySelector('.section[data-section="objects"]') as HTMLElement;
    const head = section.querySelector('.section-header') as HTMLElement;
    if (section.classList.contains('open')) head.click();
    // Undo needs step to take back, and load needs file, which save's own bytes would give.
    nimSetVisible(nimSceneHandles()[0] ?? -1, false);
    document.getElementById('button-undo')?.removeAttribute('disabled');
    document.getElementById('button-undo')?.click();
    document.getElementById('button-save-scene')?.click();
    (document.querySelector('#button-demo-scales button') as HTMLElement).click();
    head.click();
  });
  await waitUntil(page, () => ['load', 'edit', 'undo', 'save', 'list'].every(
    (name) => / ms$/.test(document.getElementById('diagnostic-act-' + name)?.textContent ?? '')),
  null).catch(() => undefined);
  const after = await read();
  report(
    'an edit, an undo, a save, a load and the list as it opens each have a time, as on the desktop',
    before.every((text) => !/ ms/.test(text)) && after.every((text) => /^\d+\.\d ms$/.test(text)),
    `load, edit, undo, save and list read "${before.join('", "')}", then "${after.join('", "')}"`,
  );
  await closeDiagnostics(page, was);
}

/** Most frames that page may draw before measuring stops: it asks once in each. */
const FRAMES_STOP_MOST = 3;

/** Assert stages are measured only while panel shows them, and that each opening starts empty.
 *
 *  Tally keeps its readings as it stops, so rows of second opening would show those of first.
 *  First tick after click runs here in one task with it, before any frame, so nothing but rows of
 *    last opening could stand there.
 */
async function driveReopened(page: Page, was_shut_measured: boolean): Promise<void> {
  const is_open_measured = await page.evaluate(() => nimIsMeasuring());
  const click = '.section[data-section="diagnostics"] .section-header';
  await page.evaluate((given) => {
    (document.querySelector(given) as HTMLElement | null)?.click();
  }, click);
  await waitUntil(page, () => !nimIsMeasuring(), null, FRAMES_STOP_MOST).catch(() => undefined);
  const again = await page.evaluate((given) => {
    const is_measured = nimIsMeasuring();
    refreshDiagnostics(); // Tick that finds section shut, as page's own does.
    (document.querySelector(given) as HTMLElement | null)?.click();
    refreshDiagnostics();
    const rows = Array.from(
      document.querySelectorAll('.diagnostic-node b, #diagnostic-frametime, #diagnostic-slowest'),
      (row) => row.textContent ?? '',
    );
    const stale = rows.filter((text) => / ms/.test(text)).length;
    return { is_measured, stale, rows: rows.length };
  }, click);
  await settleGlass(page, { drawer: true, section: true });
  // Shut drawer over open section too, as window's panel folds over its own.
  await waitUntil(page, () => nimIsMeasuring(), null, FRAMES_STOP_MOST).catch(() => undefined);
  const is_section_measured = await page.evaluate(() => nimIsMeasuring());
  await page.click('#button-drawer');
  await waitUntil(page, () => !nimIsMeasuring(), null, FRAMES_STOP_MOST).catch(() => undefined);
  const is_drawer_measured = await page.evaluate(() => nimIsMeasuring());
  await page.click('#button-drawer');
  await settleGlass(page, { drawer: true, section: true });
  report(
    'and a drawer that shuts over the open section measures nothing either, as on the desktop',
    is_section_measured && !is_drawer_measured,
    `open ${is_section_measured}, shut ${is_drawer_measured}`,
  );
  report(
    'the stages are measured only while the panel shows them, and each opening starts empty',
    !was_shut_measured && is_open_measured && !again.is_measured &&
      again.stale === 0 && again.rows > 10,
    `shut ${was_shut_measured}, open ${is_open_measured}, shut again ${again.is_measured}; ` +
      `${again.stale} of ${again.rows} rows of the next opening hold an old figure`,
  );
}

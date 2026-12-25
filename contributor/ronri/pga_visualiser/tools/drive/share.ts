// Check page's PGA share against engine's own profiler, and its word where it may not
//   sample; not Nim because Chrome's protocol and its profiler are what this reads, and Nim
//   reaches them only through glue.
//   Page samples with browser's sampling profiler, which runs only on page served with
//   `Document-Policy: js-profiling`. Harness serves it so on page of its own, and reads
//   engine's profiler over same span through Chrome's protocol. Both name owner of each
//   sample by page's own rule, `nimShareOwner`, so only sampling differs between them.

import type { Page } from '@playwright/test';
import { closeDiagnostics, openDiagnostics } from './diagnostics';
import { loadDemo, objectsLargest } from './demo';
import { advanceFrames, waitUntil } from './clock';
import { report } from './report';

/** Busy samples page takes before both profilers stop, at largest demo.
 *
 *  Count rather than span, so slow runner samples as long as it needs.
 *    Counted as page takes them, and not off its pool: pool forgets each second after 20.
 *    Page whose busy part is short then never holds so many at once, however long it runs.
 */
const SAMPLES_SHARE_COMPARED = 350;

/** Frames page pools before its crossing rows are read. */
const FRAMES_CROSSING_COUNTED = 30;

/** Frames run after diagnostics close: first to let page shut its tally, then to watch it. */
const FRAMES_CROSSING_SHUT = 30;

/** Engine's sampling interval, in microseconds: ten times page's, so its error is small. */
const MICROSECONDS_SAMPLE_ENGINE = 1000;

/** Standard errors two shares may differ by, and points of bias beside them.
 *
 *  Bias: profiler slightly changes what it measures, by up to 4 points across sessions.
 */
const ERRORS_SHARE_AGREED = 4;
const POINTS_SHARE_BIAS = 2;

/** Frames engine's profile names that are not page's script at work. */
const NAMES_NOT_BUSY = new Set(['(idle)', '(program)', '(garbage collector)', '(root)']);

/** One node of engine's profile, as much of it as this reads. */
interface NodeProfile {
  id: number;
  callFrame: { functionName: string };
  children?: number[];
}

/** Busy samples by owner, `share.Owner` order: rest, PGA, algebra, boundary, Euclidean. */
type CountsShare = number[];

/** Owners `share.Owner` names, rest first. */
const OWNERS_SHARE = 5;

/** Each side's row on page and its name in report, by `share.Owner` ordinal. */
const SIDES_SHARE = [
  { owner: 1, id: 'diagnostic-share-pga', name: 'PGA' },
  { owner: 2, id: 'diagnostic-share-algebra', name: 'algebra' },
  { owner: 3, id: 'diagnostic-share-boundary', name: 'boundary' },
  { owner: 4, id: 'diagnostic-share-euclidean', name: 'Euclidean' },
];

/** Count engine's busy samples by owner, each stack owned by its innermost owned frame. */
async function countEngine(
  page: Page, nodes: NodeProfile[], samples: number[],
): Promise<CountsShare> {
  const parent = new Map<number, number>();
  for (const node of nodes) for (const child of node.children ?? []) parent.set(child, node.id);
  const by_id = new Map(nodes.map((node) => [node.id, node]));
  const names = [...new Set(nodes.map((node) => node.callFrame.functionName))];
  const owners = await page.evaluate(
    (given) => given.map((name) => nimShareOwner(name)), names,
  );
  const owner_of_name = new Map(names.map((name, i) => [name, owners[i] ?? 0]));
  const counts: CountsShare = new Array<number>(OWNERS_SHARE).fill(0);
  for (const id of samples) {
    const name = by_id.get(id)?.callFrame.functionName ?? '(idle)';
    if (NAMES_NOT_BUSY.has(name)) continue;
    let owner = 0;
    for (let at: number | undefined = id; at !== undefined && owner === 0; at = parent.get(at)) {
      owner = owner_of_name.get(by_id.get(at)?.callFrame.functionName ?? '') ?? 0;
    }
    counts[owner] = (counts[owner] ?? 0) + 1;
  }
  return counts;
}

/** Report one owner's share on both profilers, and whether they agree within sampling error. */
function reportAgreed(
  name: string, owner: number, page_counts: CountsShare, engine_counts: CountsShare,
): void {
  const busy_page = page_counts.reduce((sum, count) => sum + count, 0);
  const busy_engine = engine_counts.reduce((sum, count) => sum + count, 0);
  const share_page = 100 * (page_counts[owner] ?? 0) / Math.max(busy_page, 1);
  const share_engine = 100 * (engine_counts[owner] ?? 0) / Math.max(busy_engine, 1);
  const p = share_engine / 100;
  const error = 100 * Math.sqrt(p * (1 - p) * (1 / Math.max(busy_page, 1) + 1 / busy_engine));
  const bound = ERRORS_SHARE_AGREED * error + POINTS_SHARE_BIAS;
  report(
    name, busy_engine > 0 && Math.abs(share_page - share_engine) <= bound,
    `page ${share_page.toFixed(1)}% of ${busy_page}, engine ${share_engine.toFixed(1)}% of ` +
      `${busy_engine}, bound ${bound.toFixed(1)} points`,
  );
}

/** Assert page served without policy says once why it cannot sample, in place of its rows.
 *
 *  Domain: page opened from file, as reader opens downloaded copy; browser has profiler,
 *  and refuses it to that page. Desktop's panel says its reason once too.
 *  Reason written into each of four rows wrapped into row's own name, in drawer 400 px wide.
 */
export async function driveShareRefused(page: Page): Promise<void> {
  const was = await openDiagnostics(page);
  const reason = await page.evaluate(() => nimWording(Wording.NoteDiagnosticsSharePolicy));
  await page.waitForFunction(
    (given) => document.getElementById('diagnostic-share-reason')?.textContent === given,
    reason,
  ).catch(() => undefined);
  const seen = await page.evaluate((ids) => {
    const note = document.getElementById('diagnostic-share-reason');
    const isShown = (element: Element | null | undefined) =>
      (element?.getClientRects().length ?? 0) > 0;
    return {
      note: note?.textContent ?? '',
      is_shown_note: isShown(note),
      shown_rows: ids.filter((id) => isShown(document.getElementById(id)?.parentElement)).length,
    };
  }, SIDES_SHARE.map((side) => side.id));
  report(
    'the page says once why it cannot sample its PGA share, in place of its four rows',
    seen.note === reason && seen.is_shown_note && seen.shown_rows === 0,
    `"${seen.note}", shown ${seen.is_shown_note}, ${seen.shown_rows} of 4 rows shown`,
  );
  await closeDiagnostics(page, was);
}

declare global {
  interface Window {
    /** Busy samples that page took since check began to count, by owner, as `share.Owner` lists. */
    __share_taken?: number[];
  }
}

/** Assert page's share on each side, PGA's first, agrees with engine's profiler.
 *
 *  Page given here must be served with `Document-Policy: js-profiling`. Largest demo, every
 *  object placed every frame, nothing selected: steady load, so one span of each profiler
 *  reads same work. Both run at once until page has taken `SAMPLES_SHARE_COMPARED`, and
 *  engine stops as window that reached it lands. Bound is drawn from both sample counts, so
 *  agreement is read against sampling error rather than against fixed margin.
 */
export async function driveShareAgrees(page: Page): Promise<void> {
  await loadDemo(page, await objectsLargest(page));
  const engine = await page.context().newCDPSession(page);
  await engine.send('Profiler.enable');
  await engine.send('Profiler.setSamplingInterval', { interval: MICROSECONDS_SAMPLE_ENGINE });
  await page.evaluate(() => {
    const scope = globalThis as unknown as { nimShareAdd: typeof nimShareAdd };
    const add = scope.nimShareAdd;
    const taken = [0, 0, 0, 0, 0];
    window.__share_taken = taken;
    scope.nimShareAdd = (...counts) => {
      for (const [owner, count] of counts.entries()) taken[owner] = (taken[owner] ?? 0) + count;
      add(...counts);
    };
  });
  await openDiagnostics(page);
  await engine.send('Profiler.start');
  // Page's count grows only as each window's trace lands, so it is read just after one has.
  await waitUntil(
    page, (given) => (window.__share_taken ?? []).reduce((sum, count) => sum + count, 0) >= given,
    SAMPLES_SHARE_COMPARED,
  );
  const { profile } = await engine.send('Profiler.stop');
  const taken = await page.evaluate(() => window.__share_taken ?? []);
  const page_counts: CountsShare =
    Array.from({ length: OWNERS_SHARE }, (_, owner) => taken[owner] ?? 0);
  const engine_counts = await countEngine(
    page, profile.nodes as NodeProfile[], profile.samples ?? [],
  );
  const row = await page.evaluate(
    () => document.getElementById('diagnostic-share-pga')?.textContent ?? '',
  );
  report(
    'the page samples its PGA share where the browser allows it',
    /^\d+\.\d%, n \d+$/.test(row) && page_counts.reduce((sum, count) => sum + count, 0) >= 100,
    `${row}, taken ${page_counts.join(' ')}`,
  );
  for (const side of SIDES_SHARE) {
    reportAgreed(
      `the page's ${side.name} share agrees with the engine's own profiler`, side.owner,
      page_counts, engine_counts,
    );
  }
  await engine.detach();
}

/** Assert page counts values crossing boundary each way while diagnostics show, and stops after.
 *
 *  Placement reads one value out of algebra for each object on every frame, so values that
 *  leave it for each frame are at least objects in scene. Camera's stance enters algebra on
 *  every frame, so at least one value enters it.
 *  Shut tally counts no frame, so frames pooled may fall as window moves on, and never rise.
 */
export async function driveCrossingsCounted(page: Page): Promise<void> {
  const was = await openDiagnostics(page);
  await waitUntil(
    page, (given) => (nimCrossingsPooled()[0] ?? 0) >= given, FRAMES_CROSSING_COUNTED,
  );
  const reading = await page.evaluate(() => ({
    pooled: nimCrossingsPooled(),
    objects: nimSceneCount(),
    rows: ['diagnostic-crossing-to-algebra', 'diagnostic-crossing-to-euclidean']
      .map((id) => document.getElementById(id)?.textContent ?? ''),
    heights: ['diagnostic-frametime', 'diagnostic-crossing-to-algebra',
      'diagnostic-crossing-to-euclidean']
      .map((id) => document.getElementById(id)?.parentElement?.getBoundingClientRect().height ?? 0),
  }));
  const frames = Math.max(reading.pooled[0] ?? 0, 1);
  const [into, out] = [(reading.pooled[1] ?? 0) / frames, (reading.pooled[2] ?? 0) / frames];
  const is_row = (row: string | undefined) => /^\d+\.\d, n \d+$/.test(row ?? '');
  report(
    'the page counts values that enter the algebra each frame',
    into >= 1 && is_row(reading.rows[0]), `${reading.rows[0]}, ${into.toFixed(1)} per frame`,
  );
  report(
    'the page counts at least one value leaving the algebra for each object, each frame',
    out >= reading.objects && is_row(reading.rows[1]),
    `${reading.rows[1]}, ${out.toFixed(1)} per frame for ${reading.objects} objects`,
  );
  // Arrow in each label comes from maths font face, whose own line box stands taller than text's.
  report(
    'each crossing row stands as tall as the frame time row, arrow and all',
    reading.heights.every((height) => height === reading.heights[0]),
    `${reading.heights.join(', ')} px`,
  );
  await closeDiagnostics(page, was);
  await advanceFrames(page, FRAMES_CROSSING_SHUT);
  const frames_shut = await page.evaluate(() => nimCrossingsPooled()[0] ?? 0);
  await advanceFrames(page, FRAMES_CROSSING_SHUT);
  const frames_later = await page.evaluate(() => nimCrossingsPooled()[0] ?? 0);
  report(
    'the page stops counting crossings once diagnostics close',
    frames_later <= frames_shut, `${frames_shut} frames pooled, then ${frames_later}`,
  );
}

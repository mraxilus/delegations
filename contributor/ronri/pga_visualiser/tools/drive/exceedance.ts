// Checks for frame-time distribution curve and axis it is drawn against; not Nim because
//   crossing forfeits check compiler makes over bulk of this file: every `page.evaluate` body
//   names page's own curve -- `scanExceedance`, `shares_exceedance` -- which `page.d.ts`
//   states and glue would leave unchecked string.
//   Reading canvas back is not what decides it: Nim reaches that through glue like any call.
//   Sparkline holds few seconds and says *when*; this says *how often*, which is question
//   reader chasing occasional stutter is asking.
//   Every frame this container draws is slower than 30 fps, so fast bands cannot be reached
//   by driving page harder: window is fed spread through `nimOpenFrame`, very call frame loop
//   makes, on clock that check moves. That exercises tally and drawing alike, without
//   pretending machine is faster than it is.

import type { Page } from '@playwright/test';
import { advance, waitUntil } from './clock';
import { report } from './report';

/** How deep band at each end to look in for reference line's own labels.
 *
 *  This harness's own sampling window, not copy of anything page declares: rates and
 *  durations are drawn over plot rather than in rows of their own, so there is no page-side
 *  row height to read. Comfortably more than line they are set in, and comfortably less than
 *  canvas, which is all it has to be.
 */
const ROW_LABEL_DRAWN = 11;

declare global {
  interface Window {
    /** Page's own `nimOpenFrame`, kept while stub stands in its place. */
    __open_kept?: typeof nimOpenFrame;
  }
}

/** Stub out frame loop's own close of each frame, so window holds only what check puts in it.
 *
 *  Real frame entering window mid-settle would change very extent being waited for, and on
 *  this container every real frame is slower than anything these checks feed in.
 *  Tally starts again first, so window holds nothing of page's own frames.
 */
async function holdExceedance(page: Page): Promise<void> {
  await page.evaluate(() => {
    const scope = globalThis as unknown as { nimOpenFrame: typeof nimOpenFrame };
    if (window.__open_kept === undefined) window.__open_kept = scope.nimOpenFrame;
    scope.nimOpenFrame = () => { /* Held: window is fed by check alone. */ };
    nimMeasureStages(false);
    nimMeasureStages(true);
  });
}

/** Give frame loop its own close back, and stop tally, whose clock check moved ahead of page's.
 *
 *  Page's next frame starts it again, with nothing kept.
 */
async function releaseExceedance(page: Page): Promise<void> {
  await page.evaluate(() => {
    const scope = globalThis as unknown as { nimOpenFrame: typeof nimOpenFrame };
    if (window.__open_kept !== undefined) scope.nimOpenFrame = window.__open_kept;
    delete window.__open_kept;
    nimMeasureStages(false);
  });
}

/** Seed of every window fed, so each run feeds same durations. */
const SEED_WINDOW = 0x5eed;

/** Read how many frames page's window holds, so feed that must replace it fills it. */
async function framesWindow(page: Page): Promise<number> {
  return page.evaluate(() => scanExceedance());
}

/** Feed window this many durations, drawn from what caller rolls.
 *
 *  Rolled by seeded generator rather than `Math.random`: curve's reach and axis's extent are
 *  then same figures on every run, and not only same verdicts.
 *  Each frame closes on clock moved by its duration, so tally takes it as it takes real one.
 *  Gives durations fed, oldest first, as clock that check moved has them.
 */
async function feedWindow(page: Page, count: number, rolls: number[][]): Promise<number[]> {
  return page.evaluate((given) => {
    // Mulberry32: whole state is one 32-bit word, so seed alone fixes every draw.
    let state = given.seed >>> 0;
    const draw = (): number => {
      state = (state + 0x6d2b79f5) >>> 0;
      let mixed = Math.imul(state ^ (state >>> 15), 1 | state);
      mixed ^= mixed + Math.imul(mixed ^ (mixed >>> 7), 61 | mixed);
      return ((mixed ^ (mixed >>> 14)) >>> 0) / 4294967296;
    };
    const fed: number[] = [];
    const now = performance.now;
    let clock = performance.now();
    performance.now = () => clock;
    nimSkipFrame(); // Opens frame here, and keeps nothing of what stood before.
    for (let i = 0; i < given.count; i += 1) {
      const roll = draw();
      const band = given.rolls.find((one) => roll < (one[0] ?? 1)) ?? given.rolls[0];
      const before = clock;
      clock += (band?.[1] ?? 0) + draw() * (band?.[2] ?? 1);
      window.__open_kept?.();
      fed.push(clock - before);
    }
    performance.now = now;
    return fed;
  }, { count, rolls, seed: SEED_WINDOW });
}

/** Wait until axis has stopped travelling, since it waits and then glides.
 *
 *  Drawing is what moves axis, so poll draws before it reads: first poll after extent changed
 *  therefore always answers restless, and no count of rounds is needed to step over wait.
 */
async function settleAxis(page: Page): Promise<void> {
  await waitUntil(page, () => {
    drawExceedance();
    return !nimIsAxisRestless();
  }, null);
}

/** Drive curve as distribution: each share of it agrees with frames that window was fed.
 *
 *  Window is fed more frames than it holds, so newest alone count, and share at each duration is
 *    counted again here off those frames themselves.
 *  Stated 1-in-100 agrees with same percentile taken directly off them, and curve is drawn.
 */
export async function driveCurve(page: Page): Promise<void> {
  await holdExceedance(page);
  const fed = await feedWindow(
    page, 3000, [[0.7, 5, 3], [0.92, 9, 7], [0.99, 17, 15], [1, 34, 40]],
  );
  await settleAxis(page);
  const curve = await page.evaluate(() => {
    const counted = scanExceedance();
    const canvas = document.getElementById('exceedance') as HTMLCanvasElement;
    const pixels = canvas.getContext('2d')
      ?.getImageData(0, 0, canvas.width, canvas.height).data ?? new Uint8ClampedArray();
    let lit = 0;
    for (let i = 3; i < pixels.length; i += 4) if ((pixels[i] ?? 0) > 8) lit += 1;
    return {
      counted, shares: Array.from(shares_exceedance), bucket: MILLISECONDS_BUCKET, lit,
      said: document.getElementById('diagnostic-exceedance')?.textContent ?? '',
    };
  });
  const held = fed.slice(-curve.counted);
  const apart = curve.shares.map((share, i) => Math.abs(
    share - held.filter((one) => one >= i * curve.bucket).length / held.length));
  const worst = Math.max(...apart);
  report(
    'the frame-time curve is the distribution of the newest frames, and of no older one',
    curve.counted > 1000 && curve.counted < fed.length && curve.shares.length > 1000 &&
      worst < 1e-9 && curve.shares[0] === 1,
    `${curve.counted} frames of ${fed.length} fed, ${curve.shares.length} shares, worst off by ` +
      `${worst.toExponential(1)}`,
  );
  const direct = [...held].sort((a, b) => a - b)[Math.floor(held.length * 0.99)] ?? 0;
  const stated = Number((curve.said.match(/([\d.]+) ms/) ?? [])[1]);
  report(
    'and its stated 1-in-100 agrees with the frames it was taken from',
    // Allow bucket and half: curve reports bucket's own lower edge, and direct percentile
    //   lands anywhere inside that bucket.
    Math.abs(direct - stated) <= 1.0 && curve.lit > 200,
    `curve says ${stated} ms, frames say ${direct.toFixed(1)} ms, ${curve.lit} pixels drawn`,
  );
}

/** Where curve reaches on canvas, and what axis says it spans. */
interface Reach {
  top: number;
  bottom: number;
  rightmost: number;
  height: number;
  width: number;
  milliseconds: number;
}

/** Read how far curve's own ink reaches, and axis's stated extent. */
async function readReach(page: Page): Promise<Reach> {
  return page.evaluate(() => {
    const canvas = document.getElementById('exceedance') as HTMLCanvasElement;
    const pixels = canvas.getContext('2d')
      ?.getImageData(0, 0, canvas.width, canvas.height).data ?? new Uint8ClampedArray();
    // Curve alone: gridlines are drawn at fifth of this opacity.
    let top = canvas.height, bottom = -1, rightmost = -1;
    for (let y = 0; y < canvas.height; y += 1) {
      for (let x = 0; x < canvas.width; x += 1) {
        if ((pixels[(y * canvas.width + x) * 4 + 3] ?? 0) < 200) continue;
        if (y < top) top = y;
        if (y > bottom) bottom = y;
        if (x > rightmost) rightmost = x;
      }
    }
    const said = document.getElementById('diagnostic-exceedance-axis')?.textContent ?? '';
    return {
      top, bottom, rightmost, height: canvas.height, width: canvas.width,
      milliseconds: Number((said.match(/0–(\d+(?:\.\d+)?) ms/) ?? [])[1]),
    };
  });
}

/** Drive spread window, and assert curve wears each budget's own colour and spans plot. */
export async function driveAxis(page: Page): Promise<void> {
  await feedWindow(page, 3000, [[0.7, 5, 3], [0.92, 9, 7], [0.99, 17, 15], [1, 34, 40]]);
  await settleAxis(page);

  const bands = await page.evaluate(() => {
    const canvas = document.getElementById('exceedance') as HTMLCanvasElement;
    const pixels = canvas.getContext('2d')
      ?.getImageData(0, 0, canvas.width, canvas.height).data ?? new Uint8ClampedArray();
    const counted = new Map<string, number>();
    for (let i = 0; i < pixels.length; i += 4) {
      if ((pixels[i + 3] ?? 0) < 200) continue;
      const rgb = `${pixels[i]},${pixels[i + 1]},${pixels[i + 2]}`;
      counted.set(rgb, (counted.get(rgb) ?? 0) + 1);
    }
    // Colours that core gives each band, as canvas would have written them.
    const flat = nimColoursSpeed();
    const wanted: string[] = [];
    for (let at = 0; at < flat.length; at += 3) {
      wanted.push(flat.slice(at, at + 3).map((channel) => Math.round(channel * 255)).join(','));
    }
    return {
      drawn: wanted.filter((rgb) => (counted.get(rgb) ?? 0) > 15).length,
      wanted: wanted.length,
    };
  });
  report(
    'the curve wears the colour of the budget each part of it is inside',
    bands.drawn >= 3, `${bands.drawn} of ${bands.wanted} band colours on the canvas`,
  );

  const reach = await readReach(page);
  report(
    'the curve climbs from 0% at the fastest frame to 100% at the slowest',
    // Sample bottom to top of canvas, which plot is whole of: rates and durations are drawn
    //   over it rather than in rows of their own, so curve owns full height. And out to
    //   slowest frame window holds, axis being fitted to exactly that frame. Allow axis's
    //   own deadband of far edge: glide settles couple of percent short rather than landing
    //   exactly on it, which is axis holding still rather than chasing last half-millisecond.
    reach.top <= 2 && reach.bottom >= reach.height - 3 &&
      reach.rightmost >= reach.width * 0.95,
    `drawn from row ${reach.top} to ${reach.bottom} of ${reach.height}, ` +
      `out to column ${reach.rightmost} of ${reach.width}`,
  );
  await driveFloor(page, reach);
}

/** Assert axis stops at reference line of 30 fps rather than zooming into fast window's own noise.
 *
 *  Window holding nothing slow would otherwise draw axis far narrower. Room past that line
 *  to write its own labels, which is why floor is little wider than line rather than it.
 */
async function driveFloor(page: Page, reach: Reach): Promise<void> {
  const least = await page.evaluate(() => nimExtentLeast());
  // Whole window, so no slow frame of mixed feed stays in it.
  await feedWindow(page, await framesWindow(page), [[1, 5, 9]]);
  await settleAxis(page);
  const floored = await page.evaluate(() => {
    const said = document.getElementById('diagnostic-exceedance-axis')?.textContent ?? '';
    return Number((said.match(/0–(\d+(?:\.\d+)?) ms/) ?? [])[1]);
  });
  report(
    'and its axis follows the window without ever closing below the line of 30 fps',
    Number.isFinite(reach.milliseconds) && reach.milliseconds >= 33 &&
      // Allow axis's own deadband at floor: glide settles near extent rather than exactly
      //   on it, and floor is extent like any other.
      Number.isFinite(floored) && floored >= least - 1 && floored <= least + 2,
    `a mixed window reads 0-${reach.milliseconds} ms, a fast one 0-${floored} ms`,
  );
  await driveLines(page, least);
}

/** What axis wrote on itself, counted out of canvas by opacity. */
interface AxisInk {
  width: number;
  lines: number[];
  named: Array<{ above: number; below: number }>;
  ink_margin: number;
}

/** Read everything axis writes on itself out of canvas, by opacity.
 *
 *  Four things drawn there are laid down at four different alphas -- gridlines faintest,
 *  then dashed reference lines, then labels, then curve opaque -- so each can be counted apart
 *  from others without knowing where any of them went.
 */
async function readAxisInk(page: Page): Promise<AxisInk> {
  return page.evaluate((row) => {
    const canvas = document.getElementById('exceedance') as HTMLCanvasElement;
    const width = canvas.width, height = canvas.height;
    const pixels = canvas.getContext('2d')
      ?.getImageData(0, 0, width, height).data ?? new Uint8ClampedArray();
    const alphaAt = (x: number, y: number): number => pixels[(y * width + x) * 4 + 3] ?? 0;
    const isLabel = (x: number, y: number): boolean =>
      alphaAt(x, y) > 120 && alphaAt(x, y) < 230;

    // Find dashed line as column that starts at very top and carries its alpha down. Both
    //   halves are needed: percentages stacked in left margin put antialiased pixels at that
    //   alpha down similar span of column, and only full-height line begins at row 0. Dash
    //   pattern leaves gaps, so third of rows is bar.
    const lines: number[] = [];
    for (let x = 0; x < width; x += 1) {
      let down = 0, first = height;
      for (let y = 0; y < height; y += 1) {
        if (alphaAt(x, y) <= 60 || alphaAt(x, y) >= 120) continue;
        if (y < first) first = y;
        down += 1;
      }
      if (first <= 2 && down > height * 0.3) lines.push(x);
    }
    let ink_margin = 0;
    for (let y = row; y < height - row; y += 1) {
      for (let x = 0; x < 26; x += 1) if (isLabel(x, y)) ink_margin += 1;
    }
    // Check each line is named at both ends: label ink in top row and in bottom row, within
    //   reach of line's own column on whichever side it took.
    const named = lines.map((x) => {
      let above = 0, below = 0;
      for (let away = -16; away <= 16; away += 1) {
        const at = x + away;
        if (at < 0 || at >= width) continue;
        for (let y = 0; y < row; y += 1) if (isLabel(at, y)) above += 1;
        for (let y = height - row; y < height; y += 1) if (isLabel(at, y)) below += 1;
      }
      return { above, below };
    });
    return { width, lines, named, ink_margin };
  }, ROW_LABEL_DRAWN);
}

/** Assert both scales name their heights, and every line is named at both ends.
 *
 *  Linear drew bare rules and not one word, so reader could see that some height mattered
 *  without being told which; log named two of its three decades and left ceiling -- whole
 *  reason to switch to it -- unnamed. Checked in both, because only one was ever right.
 */
async function driveLines(page: Page, least: number): Promise<void> {
  // Toggle through element itself rather than real click: drawer is shut at this point, and
  //   Playwright rightly refuses to click what reader cannot see. Under test here is what
  //   axis draws, not how switch is reached.
  const toggleLog = async (): Promise<void> => {
    await page.evaluate(() => {
      document.getElementById('toggle-exceedance-log')?.click();
      drawExceedance();
    });
  };
  const ink_linear = (await readAxisInk(page)).ink_margin;
  await toggleLog();
  const ink_log = (await readAxisInk(page)).ink_margin;
  await toggleLog();
  report(
    'both scales of the axis name the heights they are read against',
    ink_linear > 40 && ink_log > 40,
    `${ink_linear} pixels of label linear, ${ink_log} log`,
  );

  // Dashed line is one ruler read from both ends -- rate above it, duration below -- so
  //   reader never converts between two in their head.
  const ink_floor = await readAxisInk(page);
  report(
    'every reference line is named as a rate above it and a duration below it',
    ink_floor.lines.length >= 4 &&
      ink_floor.named.every((line) => line.above > 0 && line.below > 0),
    `${ink_floor.lines.length} lines at columns ${ink_floor.lines.join(', ')}, ` +
      `named ${ink_floor.named.map((one) => `${one.above}/${one.below}`).join(' ')}`,
  );
  // At floor of exactly 1000/30, 30 fps line landed *on* right edge, half pixel outside
  //   canvas, and its label flipped to cramped inside-left branch, alone among lines in
  //   reading right to left. Floor now carries room for it.
  report(
    'the line of 30 fps stands inside the axis at its narrowest, with room to name it',
    ink_floor.lines.length > 0 &&
      (ink_floor.lines[ink_floor.lines.length - 1] ?? 0) <= ink_floor.width - 15,
    `slowest line at column ${ink_floor.lines[ink_floor.lines.length - 1]} ` +
      `of ${ink_floor.width}, on a 0-${least.toFixed(1)} ms floor`,
  );

  // Slowest line is drawn by same rule every other one is -- only where axis reaches it --
  //   so it is absent from fast window above and present once window holds frames that slow.
  //   Floor does not widen to accommodate it: 30 fps is what sets minimum.
  await feedWindow(page, 1024, [[1, 10, 80]]);
  await settleAxis(page);
  const ink_wide = await readAxisInk(page);
  const wide = await page.evaluate(
    () => ({ extent: milliseconds_axis, floor: nimRateFrameLeast(), fast: nimRateFrameFast() }),
  );
  // Line is found where its rate puts it on canvas, within pixel of rounding either way.
  const columnOf = (rate: number): number => (ink_wide.width * 1000) / (rate * wide.extent);
  const isLineAt = (rate: number): boolean =>
    ink_wide.lines.some((x) => Math.abs(x - columnOf(rate)) <= 2);
  report(
    'and the line of 15 fps appears only once the window holds a frame that slow',
    // Count on fast window, place on slow one: faster lines may give way there (below).
    ink_floor.lines.length === 4 && isLineAt(15),
    `${ink_floor.lines.length} lines on a fast window; on a slow one, 15 fps at column ` +
      `${columnOf(15).toFixed(0)}: ${isLineAt(15)}`,
  );
  // On 90 ms axis line of fast rate stands so near floor's that its labels covered that line.
  report(
    'a reference line whose labels would cover a slower one gives way, and that of the floor holds',
    isLineAt(wide.floor) && !isLineAt(wide.fast) &&
      ink_wide.named.every((line) => line.above > 0 && line.below > 0),
    `0-${wide.extent.toFixed(1)} ms: lines at columns ${ink_wide.lines.join(', ')}; ` +
      `${wide.floor} fps at ${columnOf(wide.floor).toFixed(0)}, ${wide.fast} at ` +
      `${columnOf(wide.fast).toFixed(0)}`,
  );
}

/** Read what axis says it spans, redrawing first so reading is current. */
async function axisReading(page: Page): Promise<number> {
  return page.evaluate(() => {
    drawExceedance();
    const said = document.getElementById('diagnostic-exceedance-axis')?.textContent ?? '';
    return Number((said.match(/0–(\d+(?:\.\d+)?) ms/) ?? [])[1]);
  });
}

/** Drive one much slower frame into settled window, and assert axis waits then glides.
 *
 *  Fitted frame for frame it snapped: one slow frame widened it, and moment that frame aged
 *  out it snapped back, so two glances second apart could not be compared. Immediately after,
 *  axis must not have moved at all -- that wait is what lets dip-and-return leave it where it
 *  was -- and seconds later it must have arrived, having passed through middle.
 */
export async function driveAxisGlide(page: Page): Promise<void> {
  // Whole window, so 126 ms frame below is slowest by far.
  await feedWindow(page, await framesWindow(page), [[1, 40, 2]]);
  await settleAxis(page);
  const settled = await axisReading(page);

  // One frame three times slower than anything else in window, and nothing else changed.
  await feedWindow(page, 1, [[1, 126, 0]]);
  const at_once = await axisReading(page);
  // Simulated span: reading taken is mid-flight one, and check is that second later axis is
  //   under way but not yet arrived.
  await advance(page, 1000);
  const midway = await axisReading(page);
  await settleAxis(page);
  const arrived = await axisReading(page);

  report(
    'the axis waits before it moves, then glides to the new extent rather than jumping',
    Number.isFinite(settled) && settled > 0 &&
      at_once === settled && // Unmoved while wait stands.
      midway > settled && midway < arrived && // Under way, but not there yet.
      arrived >= 120, // Arrived at slow frame's own bucket, which window now reaches to.
    `settled 0-${settled} ms; at once 0-${at_once}; after 1 s 0-${midway}; ` +
      `arrived 0-${arrived}`,
  );
}

/** Drive log pill, and assert curve is redrawn against its own axis and back.
 *
 *  Linear reads proportion as proportion; log reads three decades of distance from top,
 *  which is only way slowest one percent is legible at all. Driven through pill reader
 *  presses rather than by setting flag, since flag being right and button being wired are
 *  separate claims -- and held on pixels, because same data on different axis is different
 *  curve.
 */
export async function driveScaleSwitch(page: Page): Promise<void> {
  const switched = await page.evaluate(() => {
    const inked = (): string => {
      const canvas = document.getElementById('exceedance') as HTMLCanvasElement;
      const pixels = canvas.getContext('2d')
        ?.getImageData(0, 0, canvas.width, canvas.height).data ?? new Uint8ClampedArray();
      // Curve alone, at opacity only it is drawn with, summarised as row each column's ink
      //   sits on, which is shape of curve and nothing else.
      const rows: number[] = [];
      for (let x = 0; x < canvas.width; x += 1) {
        let row = -1;
        for (let y = 0; y < canvas.height; y += 1) {
          if ((pixels[(y * canvas.width + x) * 4 + 3] ?? 0) < 200) continue;
          row = y;
          break;
        }
        rows.push(row);
      }
      return rows.join(',');
    };
    const pill = document.getElementById('toggle-exceedance-log');
    const caption = document.getElementById('diagnostic-exceedance-axis');
    const standing = (): { rows: string; said: string; is_on: boolean } => ({
      rows: inked(), said: caption?.textContent ?? '',
      is_on: pill?.classList.contains('on') ?? false,
    });
    drawExceedance();
    const linear = standing();
    pill?.click();
    const log = standing();
    pill?.click();
    return { linear, log, back: standing() };
  });
  await releaseExceedance(page); // Synthetic windows are done with; real frames resume.

  report(
    'the curve switches between a linear axis and a log one, and back',
    !switched.linear.is_on && switched.log.is_on && !switched.back.is_on &&
      switched.log.said !== switched.linear.said &&
      switched.back.said === switched.linear.said &&
      switched.log.rows !== switched.linear.rows &&
      switched.back.rows === switched.linear.rows,
    `"${switched.linear.said}" then "${switched.log.said}", curve ` +
      `${switched.log.rows === switched.linear.rows ? 'unchanged' : 'redrawn'} and ` +
      `${switched.back.rows === switched.linear.rows ? 'restored' : 'not restored'}`,
  );
}

// Checks for colour each timing row wears, and for breakdown adding up; not Nim because
//   they read back inline colour and rendered geometry, both of which only browser has.
//   Twenty-odd numbers say nothing about which to look at; continuous ramp keyed on each
//   row's share of *frame* does. Checked as ordering rather than against fixed colours, so
//   retuning ramp does not mean rewriting this.

import type { Page } from '@playwright/test';
import { settleCamera } from './camera';
import { waitUntil } from './clock';
import {
  countFrames, FRAMES_PHASES_LEAST, median, readPhasesTimed, settleReading, waitFrames,
  type Phase,
} from './frame';
import { report } from './report';

/** Open drawer, its diagnostics section and every branch of tree.
 *
 *  Refresh skips what is closed, so shut node's rows would be read stale.
 */
export async function openEveryBranch(page: Page): Promise<void> {
  await page.evaluate(() => {
    const drawer = document.querySelector('.drawer');
    if (!(drawer?.classList.contains('open') ?? false)) {
      document.getElementById('button-drawer')?.click();
    }
    const section = document.querySelector('.section[data-section="diagnostics"]');
    if (!(section?.classList.contains('open') ?? false)) {
      (section?.querySelector('.section-header') as HTMLElement | null)?.click();
    }
    for (const node of document.querySelectorAll('.diagnostic-node')) {
      if (node.classList.contains('open')) continue;
      (node.querySelector(':scope > .diagnostic-parent') as HTMLElement | null)?.click();
    }
  });
  await waitUntil(page, () => Array.from(
    document.querySelectorAll('.diagnostic-node'),
  ).every((node) => node.classList.contains('open')), null);
  await settleReading(page);
}

/** One row's reading and where along ramp its colour puts it. */
interface Tinted {
  name: string;
  milliseconds: number;
  step: number;
}

/** Drive tree open, and assert costlier rows never wear cooler colours. */
export async function driveTint(page: Page): Promise<void> {
  await openEveryBranch(page);
  const tinted = await page.evaluate(() => {
    // Where along ramp row sits, recovered from colour it actually wears: ramp is monotone
    //   in share, so nearest sampled step to row's own colour is its position on it. Read
    //   this way rather than recomputed, so check tests what page drew rather than agreeing
    //   with it by construction.
    const scratch = document.createElement('span');
    const steps: string[] = [];
    const ramp = nimRampTree(); // Six channels to step: colour of its label, then of its value.
    for (let at = 0; at < ramp.length; at += 6) {
      scratch.style.color = rgbToCss(ramp.slice(at + 3, at + 6));
      steps.push(scratch.style.color);
    }
    const read = (text: string): number[] => (text.match(/\d+/g) ?? []).map(Number);
    const positionOf = (colour: string): number => {
      const exact = steps.indexOf(colour);
      if (exact >= 0) return exact;
      // Between two shipped steps: parse and take nearest, which is all ordering needs.
      const wanted = read(colour);
      if (wanted.length < 3) return -1;
      let best = -1, closest = Infinity;
      for (let i = 0; i < steps.length; i += 1) {
        const step = read(steps[i] ?? '');
        const apart = Math.hypot(...[0, 1, 2].map((c) => (step[c] ?? 0) - (wanted[c] ?? 0)));
        if (apart < closest) {
          closest = apart;
          best = i;
        }
      }
      return best;
    };

    const rows: Array<{ name: string; milliseconds: number; step: number }> = [];
    for (const name in ROWS_DIAGNOSTIC) {
      const value = element_phase[name] ?? null;
      if (value === null || (element_row[name] ?? null) === null) continue;
      const said = Number((value.textContent?.match(/^([\d.]+)/) ?? [])[1]);
      if (!Number.isFinite(said) || value.style.color === '') continue;
      rows.push({ name, milliseconds: said, step: positionOf(value.style.color) });
    }
    return { rows, idle: element_phase['idle']?.style.color ?? '' };
  });

  // Sort by cost and walk: never cheaper row further along ramp. Equal step is allowed;
  //   rows page left untinted carry no step and sit out of comparison.
  //   Rows showing one time are one cost. Page tints from time before rounding, so two
  //   rows reading `0.02` may wear neighbouring steps, and sort leaves them in panel's
  //   order. So each row is held against coolest step of rows showing more, never against
  //   row it ties with.
  const ranked: Tinted[] = tinted.rows.filter((one) => one.step >= 0 && one.name !== 'idle')
    .sort((a, b) => b.milliseconds - a.milliseconds);
  let step_coolest_above = Infinity; // Coolest step among rows showing more time.
  let misplaced: Tinted | undefined;
  let start = 0;
  while (start < ranked.length) {
    const time = ranked[start]?.milliseconds;
    let end = start;
    let step_coolest_tier = Infinity;
    while (end < ranked.length && ranked[end]?.milliseconds === time) {
      const one = ranked[end];
      if (one !== undefined) {
        if (one.step > step_coolest_above && misplaced === undefined) misplaced = one;
        step_coolest_tier = Math.min(step_coolest_tier, one.step);
      }
      end += 1;
    }
    step_coolest_above = Math.min(step_coolest_above, step_coolest_tier);
    start = end;
  }
  report(
    'a costlier timing row never wears a cooler colour than a cheaper one',
    ranked.length >= 4 && misplaced === undefined,
    `${ranked.length} tinted rows, worst-first: ` +
      ranked.slice(0, 5).map((one) => `${one.name} ${one.milliseconds} step ${one.step}`)
        .join(', ') +
      (misplaced === undefined ? '' :
        `; ${misplaced.name} ${misplaced.milliseconds} step ${misplaced.step} ` +
          `wears a warmer step than a row that shows more`),
  );
  // Frame's leftover is largest share of healthy frame, so tinting it would paint best case
  //   in ramp's loudest colour.
  report(
    "and the frame's own idle time is left uncoloured, being no work at all",
    tinted.idle === '',
    `idle carries ${tinted.idle === '' ? 'no inline colour' : tinted.idle}`,
  );
  await driveRamp(page, ranked);
}

/** Drive alignment and ramp rule, and assert rows spread down ramp they are keyed on. */
async function driveRamp(page: Page, ranked: Tinted[]): Promise<void> {
  // Measure where `ms` itself ends, not where its box does: row is flex-laid with value
  //   right-aligned, so box's own edge is identical whatever it contains. Range over two
  //   characters measures thing reader's eye actually runs along.
  const aligned = await page.evaluate(() => {
    const edges = new Set<number>();
    const trailing: string[] = [];
    for (const name in ROWS_DIAGNOSTIC) {
      const value = element_phase[name] ?? null;
      if (value === null || value.firstChild === null) continue;
      const text = value.textContent ?? '';
      const at = text.lastIndexOf('ms');
      if (at < 0) continue;
      const span = document.createRange();
      span.setStart(value.firstChild, at);
      span.setEnd(value.firstChild, at + 2);
      edges.add(Math.round(span.getBoundingClientRect().right));
      if (!/ ms$/.test(text)) trailing.push(name + ': ' + text);
    }
    return { edges: [...edges], trailing };
  });
  report(
    'every timing row ends its unit in the same column',
    aligned.edges.length === 1 && aligned.trailing.length === 0,
    `${aligned.edges.length} distinct ms column(s) at ${aligned.edges.join(', ')}` +
      (aligned.trailing.length === 0 ? '' : `; trailing past ms: ${aligned.trailing.join(', ')}`),
  );

  // Ramp says row's share of frame, walked by ratio rather than by difference, ending at
  //   whole frame. Checked on rule itself: decade of cost must be fixed distance along ramp
  //   wherever it is taken, linear toe must be worth exactly one more of those, ends must be
  //   nothing and whole frame, and walk must never go backwards. Tolerance is tight because
  //   symlog makes decades exactly equal; approximation that only converges to it misses.
  const rule = await page.evaluate(() => {
    const walked: number[] = [];
    for (let i = 0; i <= 100; i += 1) walked.push(nimRampPosition(i / 100));
    return {
      knee: nimRampKnee(), at_none: nimRampPosition(0), at_full: nimRampPosition(1),
      toe: nimRampPosition(nimRampKnee()),
      decade_low: nimRampPosition(0.1) - nimRampPosition(0.01),
      decade_high: nimRampPosition(1) - nimRampPosition(0.1),
      is_rising: walked.every((at, i) => i === 0 || at > (walked[i - 1] ?? 0)),
      steps: nimRampTree().length / 6,
    };
  });
  const decade_apart = Math.abs(rule.decade_low - rule.decade_high);
  const toe_apart = Math.abs(rule.toe - rule.decade_low);
  report(
    'a decade of cost is a fixed distance along the tree ramp, whole frame to whole ramp',
    rule.at_none === 0 && rule.at_full === 1 && rule.is_rising &&
      decade_apart < 1e-9 && toe_apart < 1e-9 && rule.steps > 8,
    `knee at ${rule.knee} of the frame over ${rule.steps} steps; under the knee spans ` +
      `${rule.toe.toFixed(4)} of the ramp, 1% -> 10% spans ` +
      `${rule.decade_low.toFixed(4)}, 10% -> all spans ${rule.decade_high.toFixed(4)}`,
  );

  // Ratio scale is what makes ramp discriminate on real frame: laid out linearly, rows of
  //   comfortable session all landed within two of seventeen steps and tree read as one
  //   colour. Measured in ramp steps recovered from what page drew; counting distinct
  //   colours would not bite, since rounding alone makes near-identical rows differ.
  const spread_least = Math.ceil((rule.steps - 1) / 3);
  const lowest = ranked.length === 0 ? 0 : Math.min(...ranked.map((one) => one.step));
  const highest = ranked.length === 0 ? 0 : Math.max(...ranked.map((one) => one.step));
  report(
    'the tinted rows spread down the ramp rather than crowding its first steps',
    highest - lowest >= spread_least,
    `the rows cover ${highest - lowest} of the ramp's ${rule.steps} steps ` +
      `(${lowest} to ${highest}), floor ${spread_least}`,
  );

  // Shipped ramp is one tool verified against CET-I1: its ends are map's own, so hand-edited
  //   table or stale build shows up here rather than only on screen.
  const ends = await page.evaluate(() => {
    const labels = nimRampTree().map((channel) => Math.round(channel * 255));
    return { first: labels.slice(0, 3), last: labels.slice(-6, -3) };
  });
  report(
    "the shipped ramp runs from the map's cyan to its orange",
    (ends.first[2] ?? 0) > (ends.first[0] ?? 0) && (ends.last[0] ?? 0) > (ends.last[2] ?? 0) &&
      (ends.first[1] ?? 0) > 100 && (ends.last[1] ?? 0) > 60,
    `cyan end rgb(${ends.first.join(', ')}), orange end rgb(${ends.last.join(', ')})`,
  );
}

/** Drive measured frames, and assert build accounts for itself row by row.
 *
 *  For long time it did not, and nothing said so: frame's prologue and its view matrix
 *  belonged to no row, so `build` was simply larger than sum of what it showed and reader
 *  had no way to know how much was missing. Every span is now named, residue included.
 *  Residue is what tally says build holds itself, so sum breaks where stage inside build has no
 *    row, or where row under build stands for stage that ran outside it.
 */
export async function driveSums(page: Page): Promise<void> {
  const from = await countFrames(page);
  await page.evaluate(() => document.getElementById('gl')?.focus());
  await page.keyboard.down('ArrowRight'); // Move, as reader's frame does.
  await waitUntil(
    page, (wanted) => (window.__phase_frame ?? []).length >= wanted, from + FRAMES_PHASES_LEAST + 2,
  );
  await page.keyboard.up('ArrowRight');
  await page.keyboard.press('Home'); // Checks after this one read scene as it was framed.
  await settleCamera(page);
  const off = (one: Phase): number => one.build - one.camera - one.place - one.furniture -
    one.scene - one.matrix - one.flatten - one.unaccounted;
  const timed = await readPhasesTimed(page, from);
  const worst = Math.max(0, ...timed.map((one) => Math.abs(off(one))));
  report(
    'build accounts for itself: its rows sum to it, with the residue named',
    // Exact but for float rounding: these are all reads of one timer.
    timed.length >= FRAMES_PHASES_LEAST && worst <= 0.05,
    `worst of ${timed.length} frames is off by ${worst.toFixed(3)} ms, on a median build of ` +
      `${median(timed.map((one) => one.build)).toFixed(2)} ms`,
  );
  // Sum of build says nothing of stages beside it: bracket that never opens reads nothing.
  const beside = await page.evaluate((frames) => [
    StageFrame.Upload, StageFrame.Overlay, StageFrame.Ui,
  ].map((stage) => nimStageMean(stage, frames, false)), FRAMES_PHASES_LEAST);
  report(
    'and each stage beside the build holds time too',
    beside.every((milliseconds) => milliseconds > 0),
    `upload, overlay and ui read ${beside.map((one) => one.toFixed(3)).join(', ')} ms`,
  );
}

/** Most frames of largest demo that both sides of algebra boundary get to read time in. */
const FRAMES_SIDES_MOST = 300;

/** Drive frames of largest demo until both sides of algebra boundary have read time.
 *
 *  Side that reads zero in every frame is bracket that never ran, which sum of rows does not
 *  show. One frame can read zero with both brackets running: clock of page ticks in steps of
 *  100 µs, and each side charges many shorter stretches. So frames run until each side reads
 *  one tick, which takes few, and failure is side that reads none in all of them.
 *  Measured by hand here, whatever branch stands open; page's next frame asks panel again.
 */
export async function driveSidesCarryTime(page: Page): Promise<void> {
  const first = await page.evaluate((frames_most) => {
    let placing = 0;
    let emitting = 0;
    nimMeasureSides(true);
    for (let frame = 1; frame <= frames_most && (placing === 0 || emitting === 0); frame += 1) {
      nimCameraOrbit(0.01, 0); // Move, as reader's frame does.
      nimOpenFrame();
      nimBuildFrame(1200 / 900, performance.now() / 1000, 900, true, true);
      nimOpenFrame();
      if (placing === 0 && nimSideMean(SideFrame.Placing, 1) > 0.01) placing = frame;
      if (emitting === 0 && nimSideMean(SideFrame.Emitting, 1) > 0.01) emitting = frame;
    }
    return { placing, emitting };
  }, FRAMES_SIDES_MOST);
  const on = (frame: number): string => (frame > 0 ? `frame ${frame}` : 'no frame');
  report(
    'both sides of the algebra boundary carry time on frames that draw the largest demo',
    first.placing > 0 && first.emitting > 0,
    `placing first read time on ${on(first.placing)}, emitting on ${on(first.emitting)}, ` +
      `of at most ${FRAMES_SIDES_MOST}`,
  );
}


/** Frames page draws before its brackets are read: enough to fill most of ring. */
const FRAMES_RING_FILLED = 120;

/** Clock step in ms that page under this check takes, as Firefox 158 steps it. */
const MILLISECONDS_STEP_COARSE = 1;

/** Cut page's clock to whole steps of `MILLISECONDS_STEP_COARSE`, before its scripts run.
 *
 *  Call before `goto`: page reads its clock step once, on load.
 */
export async function coarsenClock(page: Page): Promise<void> {
  await page.addInitScript((step) => {
    const read = performance.now.bind(performance);
    performance.now = () => Math.floor(read() / step) * step;
  }, MILLISECONDS_STEP_COARSE);
}

/** Assert that each phase that ran shows figure above zero in its brackets, under coarse clock.
 *
 *  Phase under one step reads 0 in most frames, so median of its ring reads 0 while its mean
 *  stays fair (repository issue 724). Row whose 200 ms mean reads above zero ran this window,
 *  so its settled figure must read above zero too. Note that says why stands once, shown.
 */
export async function driveBracketsCoarse(page: Page): Promise<void> {
  await openEveryBranch(page);
  await waitFrames(page, FRAMES_RING_FILLED);
  await settleReading(page);
  const seen = await page.evaluate(() => {
    const rows = Array.from(document.querySelectorAll('.drawer b[id^="diagnostic-"]'))
      .map((element) => /^([\d.]+) \(([\d.]+)\) ms$/.exec(element.textContent ?? ''))
      .flatMap((match) => (match === null ? [] :
        [{ recent: Number(match[1]), settled: Number(match[2]) }]));
    const note = document.getElementById('diagnostic-clock-coarse');
    return {
      count_rows: rows.length,
      count_ran: rows.filter((row) => row.recent > 0).length,
      count_zeroed: rows.filter((row) => row.recent > 0 && row.settled === 0).length,
      note: note === null ? '' : (note.textContent ?? '').trim(),
      is_note_shown: note !== null && note.getClientRects().length > 0,
    };
  });
  report(
    'under a clock that steps 1 ms, each phase that ran shows a figure above zero in its ' +
      'brackets, and the panel says why once',
    seen.count_ran > 0 && seen.count_zeroed === 0 && seen.is_note_shown && seen.note.length > 0,
    `${seen.count_zeroed} of ${seen.count_ran} rows that ran read 0.00 in brackets, of ` +
      `${seen.count_rows} rows; note "${seen.note}", shown ${seen.is_note_shown}`,
  );
}


/** Assert that clock stepping under `MILLISECONDS_STEP_COARSE` keeps median in brackets.
 *
 *  Read on real-clock page of this browser, whose step is 0.1 ms or finer, so note stays hidden.
 */
export async function driveBracketsFine(page: Page): Promise<void> {
  const seen = await page.evaluate(() => {
    const note = document.getElementById('diagnostic-clock-coarse');
    const is_note_shown = (note?.getClientRects().length ?? 0) > 0;
    return { is_coarse: nimIsClockCoarse(), is_note_shown };
  });
  report(
    'under a clock that steps under 1 ms, the brackets keep the median, and no note shows',
    !seen.is_coarse && !seen.is_note_shown,
    `coarse ${seen.is_coarse}, note shown ${seen.is_note_shown}`,
  );
}

// Check comparison panel's measure on readings no correct comparison sends; not Nim because
//   measure is TypeScript, for reason `src/mockup/panel.ts` gives.
//   Loads `build/panel/mockup/measure.js` alone in blank page: each function of measure reads
//     its arguments and nothing else, so page needs no bridge, no canvas and no comparison, and
//     each reading below is plain data rather than stand-in for call (repository issue 1116).
//   Types are measure's own, through declarations `tsconfig.mockup.json` emits, so renamed
//     field fails type check here rather than passing as absent one.
//   Each wrong reading has control beside it, read by same function, so check that passes by
//     waiting on every reading fails on control.

import type { Browser, Page } from '@playwright/test';
import { join } from 'node:path';
import { report } from './report';

/** Measure's script, as `tsc` emits it under `tsconfig.mockup.json`. */
const PATH_MEASURE = join(__dirname, '..', '..', 'build', 'panel', 'mockup', 'measure.js');

/** Comparison each reading below is measured under: only notch factor is read, by wheel. */
const SPEC: MockupComparison = {
  title: 'measure', question: '', how: [], options: [], scenarios: [], factor_notch: 1.12,
};

/** Run of 100 px right drag along x, from focus on pixel it began over, one home of 2 away. */
const RUN: MockupRun = {
  scenario: 0, option: 'a', sol: 1, notches: 0, gap_from: 0, gap: 0, home: 2,
  drag_from: [400, 300], drag: [500, 300], focus_from: [400, 300],
};

/** Reading where focus followed pointer whole way, and no distance from set-up. */
const READ: MockupReadout = { sol: 1, pivot: 1, scale: 1, taken: -1, focus: [500, 300] };

/** Scenario measured by `measure`, holding nothing else measure reads. */
function scenarioOf(measure: MockupMeasureKind): MockupScenario {
  return { name: measure, steps: [], watch: '', measure };
}

/** Measure one reading of one run in page, as panel's `measure` does each tick. */
async function resultOf(
  page: Page, read: MockupReadout, active: MockupRun, measure: MockupMeasureKind,
): Promise<MockupFound> {
  return page.evaluate(
    ({ read, active, scenario, spec }) => mockupMeasure.result(read, active, scenario, spec),
    { read, active, scenario: scenarioOf(measure), spec: SPEC },
  );
}

/** Report each reading no correct comparison sends, beside control that does measure. */
export async function driveMeasure(browser: Browser): Promise<void> {
  const page = await browser.newPage();
  await page.addScriptTag({ path: PATH_MEASURE });

  const pan = await resultOf(page, READ, RUN, 'pan');
  report(
    'a pan whose focus follows the pointer reads as asked', pan.verdict === 'asked',
    JSON.stringify(pan),
  );
  const pan_nowhere = await resultOf(page, READ, { ...RUN, focus_from: [] }, 'pan');
  report(
    'a pan whose drag began with the focus on no pixel waits, and stores no verdict',
    pan_nowhere.verdict === 'waiting', JSON.stringify(pan_nowhere),
  );

  const trip = await resultOf(page, { ...READ, from_set_up: 0.01 }, RUN, 'trip');
  report(
    'a round trip that ends a two-hundredth of a home from its start reads returned',
    trip.verdict === 'returned', JSON.stringify(trip),
  );
  const trip_home = await resultOf(page, { ...READ, from_set_up: 0 }, RUN, 'trip');
  report(
    'a round trip that ends exactly at its start reads returned',
    trip_home.verdict === 'returned', JSON.stringify(trip_home),
  );
  const trip_unread = await resultOf(page, READ, RUN, 'trip');
  report(
    'a round trip whose reading carries no distance waits, and stores no verdict',
    trip_unread.verdict === 'waiting', JSON.stringify(trip_unread),
  );
  // Nim's `%*` writes absent `Option` as `null`, and past comparisons wrote -1 for none.
  const trip_null = await resultOf(page, { ...READ, from_set_up: null }, RUN, 'trip');
  const trip_negative = await resultOf(page, { ...READ, from_set_up: -1 }, RUN, 'trip');
  report(
    'a round trip whose distance reads null or negative waits too, and stores no verdict',
    trip_null.verdict === 'waiting' && trip_negative.verdict === 'waiting',
    JSON.stringify({ null: trip_null, negative: trip_negative }),
  );

  const errors = await page.evaluate(() => {
    const failed = { targets: [], drags: [], home: 0 };
    return {
      named: mockupMeasure.errorSetUp({ ...failed, error: 'No star to aim at.' }),
      empty: mockupMeasure.errorSetUp({ ...failed, error: '' }),
      none: mockupMeasure.errorSetUp({ targets: [[400, 300]], drags: [[100, 0]], home: 2 }),
    };
  });
  report(
    'a set-up that names its error stops with it, and one with targets goes on',
    errors.named === 'No star to aim at.' && errors.none === null, JSON.stringify(errors),
  );
  report(
    'a set-up whose error is empty stops too, with words of its own',
    errors.empty !== null && errors.empty.length > 0, JSON.stringify(errors),
  );
  await page.close();
}

// Measure of comparison panel: verdict of each run from what bridge reads, as pure functions;
//   not Nim because panel that calls it is TypeScript, for reason `panel.ts` gives.
//   Script of its own so drive harness loads it alone, in blank page, and feeds it readings as
//   plain data: each function reads its arguments and nothing else (repository issue 1116).
//   Rejected: stand-ins for four calls of comparison, which state each reading second time.
//   Checked and emitted by `tsc` under `tsconfig.mockup.json` alone, with declarations harness
//     reads; only `tools/build.nim mockup` fills it, before panel, so page reader runs never
//     carries it.
//   Each shape of JSON below is declared by hand, so `tsc` checks no field against comparison.
//   Global names open with `Mockup` or `mockup`: page's scripts share one global scope, and
//     these would otherwise meet theirs.

type MockupMeasureKind = 'wheel' | 'trip' | 'pinch' | 'pan';
type MockupPixel = [number, number];
type MockupVerdict =
  'waiting' | 'asked' | 'short' | 'over' | 'flung' | 'returned' | 'off' | 'still';

// Comparison as `nimMockupSpec` describes it.
interface MockupComparison {
  title: string;
  question: string;
  how: string[];
  options: MockupOption[];
  scenarios: MockupScenario[];
  factor_notch: number;
}
interface MockupOption { key: string; name: string; text: string; }
interface MockupScenario {
  name: string;
  steps: string[];
  watch: string;
  measure: MockupMeasureKind;
}

// Outcome of `nimMockupSetUp`: pixels to aim at and drag from each, or error alone.
interface MockupSetUp {
  error?: string;
  targets: MockupPixel[];
  drags: MockupPixel[];
  home: number;
}

// What `nimMockupReadout` reports; focus is empty where it stands on no pixel.
//   Distance from set-up is round trip's alone, so comparison without one omits it, or writes
//     `null` as `%*` does for absent `Option`.
interface MockupReadout {
  sol: number;
  pivot: number;
  scale: number;
  taken: number;
  focus: [] | MockupPixel;
  from_set_up?: number | null;
}

// Run set up and not yet left, with what each measure reads off its steps.
interface MockupRun {
  scenario: number;
  option: string;
  sol: number;
  notches: number;
  gap_from: number;
  gap: number;
  home: number;
  drag_from: MockupPixel | null;
  drag: MockupPixel | null;
  focus_from: [] | MockupPixel | null;
}

// Verdict of one run, kept in table once it is more than waiting.
//   Waiting carries why where it is not steps left undone, so reader sees what stalls run.
type MockupFound =
  | { verdict: 'waiting'; live?: string }
  | { verdict: Exclude<MockupVerdict, 'waiting'>; figure: string; live: string };
type MockupMeasured = Exclude<MockupFound, { verdict: 'waiting' }>;

const mockupMeasure = (() => {
  const DOT = ' · ';
  const TIMES = '×';

  // Show number to four significant digits, or in exponent form where it is that small.
  const figure = (x: number) => (x !== 0 && Math.abs(x) < 1e-3) ? x.toExponential(1)
    : Number(x.toPrecision(4)).toLocaleString('en', { maximumSignificantDigits: 4 });

  // Zoom's share of what steps asked, on log scale: 1 as asked, 0 nothing.
  function verdict(got: number, asked: number): MockupVerdict {
    const wanted = Math.log(asked);
    if (Math.abs(wanted) < 1e-3) return 'waiting';
    const share = Math.log(got) / wanted;
    if (share > 3) return 'flung';
    if (share > 1.33) return 'over';
    if (share >= 0.75) return 'asked';
    return 'short';
  }

  // Pan's share of pointer's travel, along drag: 1 as asked, 0 still.
  function verdictPan(got: number): Exclude<MockupVerdict, 'waiting'> {
    if (got > 3) return 'flung';
    if (got > 1.33) return 'over';
    if (got >= 0.75) return 'asked';
    return Math.abs(got) < 0.02 ? 'still' : 'short';
  }

  // Measure run against what its steps ask, from one reading of bridge.
  function result(read: MockupReadout, active: MockupRun, scenario: MockupScenario,
    spec: MockupComparison): MockupFound {
    if (scenario.measure === 'pan') {
      const from = active.drag_from, to = active.drag, focus_from = active.focus_from;
      if (!from || !to || !focus_from || read.focus.length !== 2) return { verdict: 'waiting' };
      const [dx, dy] = [to[0] - from[0], to[1] - from[1]];
      const travel = Math.hypot(dx, dy);
      if (travel < 20) return { verdict: 'waiting' };
      // Focus on no pixel as drag began gives no start to measure from: share would read NaN.
      if (focus_from.length !== 2) {
        const live = 'the drag began with the focus on no pixel. Begin it over one.';
        return { verdict: 'waiting', live };
      }
      const [fx, fy] = [read.focus[0] - focus_from[0], read.focus[1] - focus_from[1]];
      const got = (fx * dx + fy * dy) / (travel * travel);
      return {
        verdict: verdictPan(got),
        figure: TIMES + figure(got),
        live: 'pointer ' + figure(travel) + ' px' + DOT + 'focus moved ' + TIMES + figure(got) +
          ' of it',
      };
    }
    if (scenario.measure === 'trip') {
      // Distance absent, `null`, negative or NaN gives nothing to measure: share would read NaN,
      //   or 0 and `returned` for `null`, since `null / home` is 0.
      const distance = read.from_set_up;
      if (typeof distance !== 'number' || !(distance >= 0)) {
        return { verdict: 'waiting', live: 'the comparison reads no distance from the set-up.' };
      }
      const off = distance / active.home;
      return {
        verdict: off < 0.01 ? 'returned' : 'off',
        figure: figure(off) + ' home distances',
        live: 'ends ' + figure(off) + ' home distances from the start',
      };
    }
    const got = read.sol / active.sol;
    const asked = scenario.measure === 'wheel'
      ? Math.pow(spec.factor_notch, -active.notches)
      : (active.gap > 0 ? active.gap_from / active.gap : 1);
    const found = verdict(got, asked);
    if (found === 'waiting') return { verdict: 'waiting' };
    return {
      verdict: found,
      figure: TIMES + figure(got),
      live: 'asked ' + TIMES + figure(asked) + DOT + 'got ' + TIMES + figure(got),
    };
  }

  // Read error set-up stops at, or null where run goes on.
  //   Error present but empty still stops: run would go on with no target and no home.
  function errorSetUp(out: MockupSetUp): string | null {
    if (out.error === undefined) return null;
    return out.error || 'The set-up failed, and the comparison gave no reason.';
  }

  return { DOT, TIMES, figure, result, errorSetUp };
})();

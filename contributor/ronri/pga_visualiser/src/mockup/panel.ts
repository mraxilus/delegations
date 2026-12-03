// Comparison panel of mockup page: picks option and scenario, marks what to aim at, and measures
//   each run against what its steps ask; not Nim because these reach browser APIs Nim's JS
//   backend does not express.
//   Reads open comparison from bridge through four exports of `exports_mockup.nim`, so it holds
//   no option and no scenario of its own; see README, Comparison mockups.
//   Measures through `mockupMeasure` of `measure.ts`, whose pure functions harness checks alone;
//     this holds what reaches page: wiring, marks and table.
//   Checked and emitted by `tsc` under `tsconfig.mockup.json` alone, and filled at `@SCRIPT@` of
//   `pages/mockup.html` by `tools/build.nim mockup`; page reader runs never carries it.
//   Outside `src/browser/`, so wording sweep of page reader runs does not read it: its text
//     is comparison's own, and catalogue holds none of it.
//   Function scope around all of it: page's scripts share one global scope, and panel's names
//   would otherwise meet theirs.

(() => {
  const VERDICTS: Record<MockupVerdict, string> = {
    waiting: 'waiting', asked: 'as asked', short: 'short', over: 'over', flung: 'flung',
    returned: 'returned', off: 'off', still: 'still',
  };
  const { DOT, figure } = mockupMeasure;
  const state: {
    spec: MockupComparison | null;
    option: string;
    scenario: number;
    active: MockupRun | null;
    results: Record<string, MockupMeasured>;
  } = { spec: null, option: '', scenario: 0, active: null, results: {} };

  // Read what this browser kept of last visit; value it cannot read is fallback.
  //   Kept value is trusted to be of its type: panel alone writes these keys.
  function load<T>(key: string, fallback: T): T {
    try {
      const value = localStorage.getItem('mockup-' + key);
      return value === null ? fallback : JSON.parse(value) as T;
    } catch (e) { return fallback; }
  }
  function save(key: string, value: unknown) {
    try { localStorage.setItem('mockup-' + key, JSON.stringify(value)); } catch (e) {}
  }
  function focusView() {
    canvas.focus({ preventScroll: true });
  }

  function measure() {
    let read: MockupReadout;
    try { read = JSON.parse(nimMockupReadout()) as MockupReadout; } catch (e) { return; }
    const parts = ['eye from Sol ' + figure(read.sol) + ' AU', 'to pivot ' + figure(read.pivot),
      'local scale ' + figure(read.scale)];
    if (read.taken >= 0) parts.push('to last zoom’s point ' + figure(read.taken));
    elementById('mockup-read').textContent = parts.join(DOT);
    const active = state.active, spec = state.spec;
    if (!active || !spec) return;
    const scenario = scenarioAt(active.scenario);
    const found = mockupMeasure.result(read, active, scenario, spec);
    const said = found.verdict === 'waiting' ? found.live ?? 'set up. Do the steps.'
      : found.live + DOT + VERDICTS[found.verdict];
    elementById('mockup-live').textContent = active.option + DOT + scenario.name + DOT + said;
    if (found.verdict === 'waiting') return;
    state.results[active.scenario + ':' + active.option] = found;
    save('results', state.results);
    table();
  }

  function cell(found: MockupMeasured | undefined) {
    if (!found) return '<td></td>';
    return '<td class="mockup-verdict-' + found.verdict + '">' + VERDICTS[found.verdict] +
      '<small>' + found.figure + '</small></td>';
  }

  function table() {
    const spec = state.spec;
    if (!spec) return;
    const head = '<tr><th>Scenario</th>' +
      spec.options.map((o) => '<th>' + o.key + '</th>').join('') + '</tr>';
    const rows = spec.scenarios.map((s, i) => '<tr><th>' + (i + 1) + '. ' + s.name + '</th>' +
      spec.options.map((o) => cell(state.results[i + ':' + o.key])).join('') + '</tr>');
    elementById('mockup-table').innerHTML = head + rows.join('');
  }

  // Diamond's corners stand this far out; each chevron's arms run this far back and aside.
  //   Chevrons of drag grow by this share of their arm by drag's end.
  const RADIUS_DIAMOND = 15;
  const ARM_CHEVRON = 4.5;
  const SPACING_CHEVRON = 20;
  const GROWTH_CHEVRON = 0.67;

  // Chevron with tip at (x, y), pointing at `angle`: dark under, accent over.
  function chevron(x: number, y: number, angle: number, arm: number, kind: string,
    delay?: number) {
    const [bx, by] = [Math.cos(angle), Math.sin(angle)];
    const at = (u: number, v: number) => u.toFixed(2) + ' ' + v.toFixed(2);
    const d = 'M' + at(x - arm * bx - arm * by, y - arm * by + arm * bx) + 'L' + at(x, y) +
      'L' + at(x - arm * bx + arm * by, y - arm * by - arm * bx);
    const wave = delay === undefined ? '' : ' style="animation-delay:' + delay.toFixed(2) + 's"';
    return '<path class="mockup-chevron-under" d="' + d + '"/><path class="' + kind + '"' + wave +
      ' d="' + d + '"/>';
  }

  function rings(targets: MockupPixel[] | null, drags?: MockupPixel[]) {
    const box = elementById('mockup-rings');
    box.textContent = '';
    if (!targets) return;
    const rect = canvas.getBoundingClientRect();
    targets.forEach((target, i) => {
      const [x, y] = [rect.left + target[0], rect.top + target[1]];
      const [dx, dy] = drags?.[i] ?? [0, 0];
      const length = Math.hypot(dx, dy);
      // Diamond turns to face its drag: corner that points along it is drag's first chevron,
      //   and rest run on from it, growing.
      const facing = length > 0 ? Math.atan2(dy, dx) : 0;
      let marks = '';
      for (let corner = 0; corner < 4; corner++) {
        const angle = facing + corner * Math.PI / 2;
        const joins = length > 0 && corner === 0;
        marks += chevron(RADIUS_DIAMOND * Math.cos(angle), RADIUS_DIAMOND * Math.sin(angle), angle,
          ARM_CHEVRON, joins ? 'mockup-chevron' : 'mockup-corner', joins ? 0 : undefined);
      }
      for (let along = RADIUS_DIAMOND + SPACING_CHEVRON, k = 1; along <= length;
        along += SPACING_CHEVRON, k++) {
        const share = (along - RADIUS_DIAMOND) / Math.max(1, length - RADIUS_DIAMOND);
        marks += chevron(along * Math.cos(facing), along * Math.sin(facing), facing,
          ARM_CHEVRON * (1 + GROWTH_CHEVRON * share), 'mockup-chevron', k * 0.09);
      }
      const ring = document.createElement('div');
      ring.className = 'mockup-ring';
      ring.style.left = x + 'px';
      ring.style.top = y + 'px';
      ring.innerHTML = '<svg viewBox="-22 -22 44 44" width="44" height="44" aria-hidden="true">' +
        marks + '</svg>';
      if (targets.length > 1) {
        const tag = document.createElement('b');
        tag.textContent = String(i + 1);
        ring.appendChild(tag);
      }
      box.appendChild(ring);
    });
  }

  // Read scenario `index` of comparison, failing loudly where it holds none.
  function scenarioAt(index: number): MockupScenario {
    const scenario = state.spec?.scenarios[index];
    if (!scenario) throw new Error('Comparison holds no scenario `' + index + '`.');
    return scenario;
  }

  function stop(message: string) {
    state.active = null;
    rings(null);
    elementById('mockup-live').textContent = message;
  }

  function show() {
    const spec = state.spec;
    if (!spec) return;
    for (const button of document.querySelectorAll<HTMLElement>('[data-option]')) {
      button.setAttribute('aria-pressed', String(button.dataset['option'] === state.option));
    }
    for (const button of document.querySelectorAll<HTMLElement>('[data-scenario]')) {
      const is_on = Number(button.dataset['scenario']) === state.scenario;
      button.setAttribute('aria-pressed', String(is_on));
    }
    const option = spec.options.find((o) => o.key === state.option);
    if (!option) throw new Error('Comparison holds no option `' + state.option + '`.');
    elementById('mockup-option-name').textContent = option.name + '.';
    elementById('mockup-option-text').textContent = option.text;
    const scenario = scenarioAt(state.scenario);
    elementById('mockup-scenario-name').textContent =
      DOT + (state.scenario + 1) + '. ' + scenario.name;
    elementById('mockup-steps').innerHTML = scenario.steps.map((s) => '<li>' + s + '</li>')
      .join('');
    elementById('mockup-watch').textContent = 'Watch: ' + scenario.watch;
  }

  function pickOption(key: string) {
    state.option = key;
    nimMockupSetOption(key);
    save('option', key);
    show();
    stop('Option ' + key + '. Press Set up.');
    focusView();
  }

  function pickScenario(index: number) {
    state.scenario = index;
    save('scenario', index);
    show();
    stop('Scenario ' + (index + 1) + '. Press Set up.');
  }

  function collapse(is_collapsed: boolean) {
    elementById('mockup-body').hidden = is_collapsed;
    elementById('mockup-head').setAttribute('aria-expanded', String(!is_collapsed));
    elementById('mockup-caret').innerHTML = is_collapsed ? '&#9656;' : '&#9662;';
  }

  // Each scenario builds scene of its own; page adopts it as it adopts demo it loads.
  function setUp() {
    requestAnimationFrame(() => {
      const out = JSON.parse(nimMockupSetUp(state.scenario, canvas.clientWidth,
        canvas.clientHeight)) as MockupSetUp;
      adoptConstructionSelection();
      const live = elementById('mockup-live');
      const error = mockupMeasure.errorSetUp(out);
      live.classList.toggle('mockup-error', error !== null);
      if (error !== null) { stop(error); return; }
      rings(out.targets, out.drags);
      const read = JSON.parse(nimMockupReadout()) as MockupReadout;
      state.active = { scenario: state.scenario, option: state.option, sol: read.sol,
        notches: 0, gap_from: 0, gap: 0, home: out.home, drag_from: null, drag: null,
        focus_from: null };
      live.textContent = state.option + DOT + scenarioAt(state.scenario).name + DOT +
        'set up. Do the steps.';
      if (window.innerWidth < 720) collapse(true);
      focusView();
    });
  }

  // Distance between first two fingers of touch, or zero where fewer than two are down.
  function spread(touches: TouchList) {
    const [a, b] = [touches.item(0), touches.item(1)];
    if (!a || !b) return 0;
    return Math.hypot(b.clientX - a.clientX, b.clientY - a.clientY);
  }

  function listen() {
    for (const button of document.querySelectorAll<HTMLElement>('[data-option]')) {
      const key = button.dataset['option'];
      if (key !== undefined) button.addEventListener('click', () => pickOption(key));
    }
    for (const button of document.querySelectorAll<HTMLElement>('[data-scenario]')) {
      const index = Number(button.dataset['scenario']);
      button.addEventListener('click', () => pickScenario(index));
    }
    elementById('mockup-go').addEventListener('click', setUp);
    elementById('mockup-head').addEventListener('click',
      () => collapse(!elementById('mockup-body').hidden));
    const quiet = { capture: true, passive: true };
    window.addEventListener('wheel', (e) => {
      if (!state.active) return;
      if (e.target instanceof Element && e.target.closest('#mockup')) return;
      state.active.notches += nimNotchesWheel(e.deltaY, e.deltaMode);
    }, quiet);
    window.addEventListener('touchstart', (e) => {
      if (!state.active || e.touches.length !== 2) return;
      state.active.gap = state.active.gap_from = spread(e.touches);
    }, quiet);
    window.addEventListener('touchmove', (e) => {
      if (!state.active || e.touches.length !== 2 || state.active.gap_from <= 0) return;
      state.active.gap = spread(e.touches);
    }, quiet);
    // Right drag: where it began, where pointer is, and where focus stood as it began.
    window.addEventListener('pointerdown', (e) => {
      if (!state.active || e.button !== 2) return;
      if (e.target instanceof Element && e.target.closest('#mockup')) return;
      state.active.drag_from = state.active.drag = [e.clientX, e.clientY];
      try {
        state.active.focus_from = (JSON.parse(nimMockupReadout()) as MockupReadout).focus;
      } catch (x) {}
    }, quiet);
    window.addEventListener('pointermove', (e) => {
      if (!state.active || !state.active.drag_from || !(e.buttons & 2)) return;
      state.active.drag = [e.clientX, e.clientY];
    }, quiet);
    window.addEventListener('resize', () => stop('Frame changed. Press Set up again.'));
  }

  function build(spec: MockupComparison) {
    elementById('mockup-title').textContent = spec.title;
    elementById('mockup-question').textContent = spec.question;
    elementById('mockup-how').innerHTML = spec.how.map((s) => '<li>' + s + '</li>').join('');
    elementById('mockup-options').innerHTML = spec.options.map((o) =>
      '<button class="mockup-pick is-key" type="button" data-option="' + o.key +
      '" title="' + o.name + '">' + o.key + '</button>').join('');
    elementById('mockup-scenarios').innerHTML = spec.scenarios.map((s, i) =>
      '<button class="mockup-pick" type="button" data-scenario="' + i +
      '" title="' + s.name + '">' + (i + 1) + '</button>').join('');
  }

  function boot() {
    const is_ready = typeof nimMockupSpec === 'function' && canvas.clientWidth > 0;
    if (!is_ready) { setTimeout(boot, 200); return; }
    const spec = state.spec = JSON.parse(nimMockupSpec()) as MockupComparison;
    build(spec);
    listen();
    state.results = load<Record<string, MockupMeasured>>('results', {});
    const keys = spec.options.map((o) => o.key);
    const first = keys[0] ?? '';
    const option = load('option', first);
    state.option = keys.includes(option) ? option : first;
    const scenario = load('scenario', 0);
    state.scenario = scenario >= 0 && scenario < spec.scenarios.length ? scenario : 0;
    nimMockupSetOption(state.option);
    show();
    table();
    setUp();
    setInterval(measure, 200);
  }
  boot();
})();

// Checks for rings each timing row is read over, and for experiment pills; not Nim because
//   they write into page's own rings and read what rows then say, all of which is browser.
//   Both synthetic runs below fill rings by hand, and advancing frame ring clears every row's
//   presence as it goes -- so they hand rings back exactly as they found them. Without that,
//   check reading real row after one of these reads ring this harness itself wiped, and
//   reports page broken when it was driving that was.

import type { Page } from '@playwright/test';
import { report } from './report';

/** Every ring, kept while synthetic runs stand in their place. */
interface Rings {
  at: number;
  frames: number[];
  phases: Record<string, number[][]>;
  ends: number[];
  tasks: number[];
  script: number[];
  written_tasks: number[];
  script_largest: number[];
  script_largest_name: string[];
  event_largest: number[];
  event_largest_name: string[];
}

/** Copy every ring out of page, so synthetic runs can be undone. */
async function keepRings(page: Page): Promise<Rings> {
  return page.evaluate(() => {
    const phases: Record<string, number[][]> = {};
    for (const [name] of PHASES_DIAGNOSTIC) {
      phases[name] = [
        Array.from(history_phase[name] ?? []), Array.from(written_phase[name] ?? []),
      ];
    }
    return {
      at: index_history_frame, frames: Array.from(history_frame), phases,
      ends: Array.from(history_frame_end), tasks: Array.from(history_tasks),
      script: Array.from(history_script), written_tasks: Array.from(written_tasks),
      script_largest: Array.from(history_script_largest),
      script_largest_name: [...history_script_largest_name],
      event_largest: Array.from(history_event_largest),
      event_largest_name: [...history_event_largest_name],
    };
  });
}

/** Put every ring back exactly as `keepRings` found it. */
async function restoreRings(page: Page, kept: Rings): Promise<void> {
  await page.evaluate((given) => {
    const scope = globalThis as unknown as { index_history_frame: number };
    scope.index_history_frame = given.at;
    for (let i = 0; i < given.frames.length; i += 1) {
      history_frame[i] = given.frames[i] ?? 0;
    }
    for (const [name] of PHASES_DIAGNOSTIC) {
      history_phase[name]?.set(given.phases[name]?.[0] ?? []);
      written_phase[name]?.set(given.phases[name]?.[1] ?? []);
    }
    history_frame_end.set(given.ends);
    history_tasks.set(given.tasks);
    history_script.set(given.script);
    written_tasks.set(given.written_tasks);
    history_script_largest.set(given.script_largest);
    history_script_largest_name.splice(
      0, given.script_largest_name.length, ...given.script_largest_name);
    history_event_largest.set(given.event_largest);
    history_event_largest_name.splice(
      0, given.event_largest_name.length, ...given.event_largest_name);
  }, kept);
}

/** Drive rings by hand, and assert what rows read back off them. */
export async function driveRings(page: Page): Promise<void> {
  const kept = await keepRings(page);

  // Every mobile browser coarsens and jitters its clock against timing attacks, so
  //   sub-millisecond row can measure as zero or below. Absence used to be marked by
  //   negative in value's own range, which made such reading indistinguishable from "this
  //   never ran" -- and left every sub-millisecond row of tree em dash on phone.
  const unmeasured = await page.evaluate(() => {
    for (const node of document.querySelectorAll('.diagnostic-node')) node.classList.add('open');
    // Frame ring is advanced first and rows written into it after, exactly as draw loop does
    //   it, so slots line up way they really would.
    for (let i = 0; i < 240; i += 1) {
      recordFrameTime(16.7);
      recordPhaseTime('sky', i % 2 === 0 ? 0 : -0.4);
    }
    refreshDiagnostics();
    return {
      text: document.getElementById('diagnostic-sky')?.textContent ?? '',
      median: medianPhase('sky'),
    };
  });
  report(
    'a step too quick for the clock to measure still reports, at zero',
    unmeasured.median === 0 && unmeasured.text.startsWith('0.00 (0.00) ms'),
    `the row reads "${unmeasured.text}", median ${unmeasured.median}`,
  );

  // One frame's number changes several times faster than it can be read, which is what made
  //   these rows flicker. Row alternating between 1 ms and 9 ms every frame: newest frame is
  //   always one or other, and only averaged reading lands between them.
  const smoothed = await page.evaluate(() => {
    for (const node of document.querySelectorAll('.diagnostic-node')) node.classList.add('open');
    for (let i = 0; i < 240; i += 1) {
      recordFrameTime(16.7);
      recordPhaseTime('overlay', i % 2 === 0 ? 1 : 9);
    }
    refreshDiagnostics();
    return {
      text: document.getElementById('diagnostic-overlay')?.textContent ?? '',
      frames: framesRecent(),
    };
  });

  // Rows are window means, which dilute one spike past telling whether page authored it;
  //   readout reads that frame's own slots. One 30 ms frame carries 10 ms of page among 16.7 ms
  //   frames, so page, its rows and browser's remainder are all known.
  //   `build` holds exactly tenth of page, so line names it; `overlay` holds less, so not.
  //   Its slot then carries main-thread work as browser reports it, or none.
  //   Page of zeros names no row, as simulated clock gives.
  const slowest = await page.evaluate(() => {
    let at_slow = -1;
    for (let i = 0; i < 240; i += 1) {
      if (i === 100) at_slow = index_history_frame;
      recordPhaseTime('build', 1);
      recordPhaseTime('upload', i === 100 ? 3 : 0.2);
      recordPhaseTime('overlay', i === 100 ? 0.5 : 0.1);
      recordPhaseTime('ui', i === 100 ? 5.5 : 0.5);
      recordPhaseTime('render', i === 100 ? 3 : 0.2);
      recordFrameTime(i === 100 ? 30 : 16.7);
    }
    /** Read slowest frame's two rows as one line. */
    const read = (): string => (document.getElementById('diagnostic-slowest')?.textContent ?? '') +
      ' / ' + (document.getElementById('diagnostic-slowest-split')?.textContent ?? '');
    written_tasks[at_slow] = 0;
    refreshDiagnostics();
    const unheard = read();
    written_tasks[at_slow] = 1;
    history_tasks[at_slow] = 0;
    history_script[at_slow] = 0;
    refreshDiagnostics();
    const quiet = read();
    history_tasks[at_slow] = 20;
    history_script[at_slow] = 5;
    refreshDiagnostics();
    const held = read();
    history_script_largest[at_slow] = 4;
    history_script_largest_name[at_slow] = 'CANVAS#gl pointerdown';
    history_event_largest[at_slow] = 9;
    history_event_largest_name[at_slow] = '#document pointerup';
    refreshDiagnostics();
    const named = read();
    // Frame under 50 ms has no script entry, so event's handler names it.
    history_tasks[at_slow] = 0;
    history_script[at_slow] = 0;
    history_script_largest[at_slow] = 0;
    history_script_largest_name[at_slow] = '';
    refreshDiagnostics();
    const evented = read();
    for (const name of PHASES_TOP_DIAGNOSTIC) {
      const ring = history_phase[name];
      if (ring !== undefined) ring[at_slow] = 0;
    }
    refreshDiagnostics();
    return { unheard, quiet, held, named, evented, zeroed: read() };
  });
  const page_split = '30.0 ms / 10.0 (ui 5.5, upload 3.0, build 1.0) · 20.0 (render 3.0';
  report(
    'the slowest frame in the ring is named, split between the page and the browser',
    slowest.unheard === page_split + ')' &&
      slowest.quiet === page_split + ', tasks <50)' &&
      slowest.held === page_split + ', tasks 20.0, script 5.0)' &&
      slowest.named === page_split + ', tasks 20.0, script 5.0, CANVAS#gl pointerdown 4.0)' &&
      slowest.evented === page_split + ', tasks <50, #document pointerup 9.0)' &&
      slowest.zeroed === '30.0 ms / 0.0 · 20.0 (render 3.0, tasks <50, #document pointerup 9.0)',
    `the rows read "${slowest.unheard}", "${slowest.quiet}", "${slowest.held}",`
      + ` "${slowest.named}", "${slowest.evented}" and "${slowest.zeroed}"`,
  );

  // Entry can reach page before frame closes slot it belongs to, or after; live run cannot
  //   choose which. Here slot stays open across one call, so entries come before it closes.
  //   Second starts before slot opened, so it belongs to slot before and never to open one.
  const landed = await page.evaluate(() => {
    const at = index_history_frame;
    written_tasks[at] = 1;
    history_tasks[at] = 0;
    attributeLongTasks([
      { entryType: 'longtask', startTime: ms_slot_open + 1, duration: 60 },
      { entryType: 'longtask', startTime: ms_slot_open - 1, duration: 60 },
    ] as unknown as PerformanceEntry[]);
    return history_tasks[at] ?? 0;
  });
  report(
    'a long task whose entry comes before its slot closes lands in that open slot',
    Math.abs(landed - 60) < 1e-6,
    `the open slot holds ${landed.toFixed(3)} ms of a 60 ms task`,
  );

  // Each branch of `nameScript`, in form of strings Chromium 153 gives, one entry at time, so
  //   name after each says which script is largest so far.
  //   Two listeners of one event on two targets, as canvas's pick and `#document`'s, read apart.
  //   Last is smaller than largest, so name stays.
  const named = await page.evaluate(() => {
    const at = index_history_frame;
    written_tasks[at] = 1;
    history_script[at] = 0;
    history_script_largest[at] = 0;
    history_script_largest_name[at] = '';
    const scripts: Array<[number, string, string, string]> = [
      [6, '#document.onpointerdown', 'event-listener', 'self'],
      [7, 'CANVAS#gl.onpointerdown', 'event-listener', 'self'],
      [9, 'Response.json.then', 'resolve-promise', 'self'],
      [12, 'TimerHandler:setTimeout', 'user-callback', 'ancestor'],
      [5, 'FrameRequestCallback', 'user-callback', 'self'],
    ];
    const names: string[] = [];
    for (const [duration, invoker, invokerType, windowAttribution] of scripts) {
      attributeLongTasks([{ entryType: 'long-animation-frame', scripts: [{
        startTime: ms_slot_open + 1, duration, invoker, invokerType, windowAttribution,
      }] }] as unknown as PerformanceEntry[]);
      names.push(history_script_largest_name[at] ?? '');
    }
    return { names, script: history_script[at] ?? 0, largest: history_script_largest[at] ?? 0 };
  });
  report(
    'the largest script of a slot is named by its target and event, its call or its kind,'
      + ' and its window',
    named.names.join(', ') ===
      '#document pointerdown, CANVAS#gl pointerdown, resolve-promise, ancestor setTimeout,'
        + ' ancestor setTimeout' &&
      named.script === 39 && named.largest === 12,
    `names after each script: ${named.names.join(', ')}; script ${named.script},`
      + ` largest ${named.largest} ms`,
  );

  // Each branch of `nameEvent`, one event-timing entry at time, so name after each says which
  //   event's handlers are largest so far. First runs under 5 ms, so it names nothing.
  //   Element without id, element with id, document, and target that left document, in turn.
  //   Fifth ties largest and sixth is smaller, so name stays after each.
  const evented = await page.evaluate(() => {
    const at = index_history_frame;
    written_tasks[at] = 1;
    history_event_largest[at] = 0;
    history_event_largest_name[at] = '';
    const canvas = document.getElementById('gl');
    const events: Array<[number, string, EventTarget | null]> = [
      [3, 'pointermove', canvas],
      [6, 'pointerdown', document.body],
      [12, 'pointerdown', canvas],
      [20, 'pointerup', document],
      [20, 'click', canvas],
      [15, 'click', canvas],
      [25, 'pointercancel', null],
    ];
    const names: string[] = [];
    for (const [spent, name, target] of events) {
      attributeLongTasks([{
        entryType: 'event', name, target,
        processingStart: ms_slot_open + 1, processingEnd: ms_slot_open + 1 + spent,
      }] as unknown as PerformanceEntry[]);
      names.push(history_event_largest_name[at] ?? '');
    }
    return { names, largest: history_event_largest[at] ?? 0 };
  });
  report(
    'the largest event of a slot is named by its target and its type, from 5 ms of handlers',
    evented.names.join(', ') ===
      ', BODY pointerdown, CANVAS#gl pointerdown, #document pointerup, #document pointerup,'
        + ' #document pointerup, pointercancel' &&
      Math.abs(evented.largest - 25) < 1e-6,
    `names after each event: ${evented.names.join(', ')}; largest ${evented.largest} ms`,
  );

  // Ring reuses each slot, so slot that opens again holds nothing of frame one ring ago.
  //   Stale name there would name script of frame long gone as slowest frame's own.
  const forgotten = await page.evaluate(() => {
    const at = (index_history_frame + 1) % FRAMES_HISTORY;
    history_tasks[at] = 60;
    history_script[at] = 30;
    history_script_largest[at] = 9;
    history_script_largest_name[at] = 'stale';
    history_event_largest[at] = 21;
    history_event_largest_name[at] = 'stale';
    recordFrameTime(16.7);
    return {
      tasks: history_tasks[at] ?? -1, script: history_script[at] ?? -1,
      largest: history_script_largest[at] ?? -1, name: history_script_largest_name[at] ?? 'none',
      event: history_event_largest[at] ?? -1, event_name: history_event_largest_name[at] ?? 'none',
    };
  });
  report(
    'a slot that opens again forgets the long tasks, scripts and events it held one ring ago',
    forgotten.tasks === 0 && forgotten.script === 0 && forgotten.largest === 0 &&
      forgotten.name === '' && forgotten.event === 0 && forgotten.event_name === '',
    `the slot opened again with tasks ${forgotten.tasks}, script ${forgotten.script},`
      + ` largest ${forgotten.largest}, name "${forgotten.name}", event ${forgotten.event}`
      + ` and event's name "${forgotten.event_name}"`,
  );

  await driveExperiments(page);
  await restoreRings(page, kept);
  report(
    'a reading is the mean over the last 200 ms, not whatever the newest frame said',
    // 200 ms of 16.7 ms frames is dozen of them, and dozen alternating 1s and 9s mean 5.
    smoothed.text.startsWith('5.00 ') && smoothed.frames >= 9 && smoothed.frames <= 16,
    `the row reads "${smoothed.text}" over ${smoothed.frames} frames`,
  );
}

/** Assert each experiment pill switches its suspect off, and back on.
 *
 *  Pixel ratio through canvas's own backing store, overlay through its display.
 */
async function driveExperiments(page: Page): Promise<void> {
  const pills = await page.evaluate(() => {
    const canvas = document.getElementById('gl') as HTMLCanvasElement;
    const width_full = canvas.width;
    const click = (id: string): void => document.getElementById(id)?.click();
    click('toggle-full-ratio');
    const width_low = canvas.width;
    click('toggle-full-ratio');
    const width_back = canvas.width;
    click('toggle-overlay');
    const is_overlay_off = document.getElementById('overlay')?.style.display === 'none';
    click('toggle-overlay');
    const is_overlay_back = document.getElementById('overlay')?.style.display === '';
    return {
      width_full, width_low, width_back,
      ratio: Math.min(window.devicePixelRatio || 1, 2.5), is_overlay_off, is_overlay_back,
    };
  });
  report(
    'each experiment pill switches its suspect off, and back on',
    pills.is_overlay_off && pills.is_overlay_back &&
      pills.width_back === pills.width_full &&
      (pills.ratio === 1 ? pills.width_low === pills.width_full
        : pills.width_low < pills.width_full),
    `canvas ${pills.width_full} -> ${pills.width_low} -> ${pills.width_back} at ratio ` +
      `${pills.ratio}, overlay ${pills.is_overlay_off}/${pills.is_overlay_back}`,
  );
}

/** Drive checks of rings page fills from its own clock, which need real clock to read.
 *
 *  On simulated clock every row reads zero, and arithmetic over zeros passes whatever it is.
 */
export async function driveRingsTimed(page: Page): Promise<void> {
  await driveRendered(page);
  await driveAccounted(page);
  await driveLongTasks(page);
  await drivePointerHold(page);
  await drivePointerEvent(page);
}

/** How long each hold below takes main thread: past 50 ms, which long task needs. */
const MILLISECONDS_HELD = 120;

/** How far hold of timer may read past time it took: dispatch of its task, and spin's last read.
 *
 *  Hold says itself what it took, since loaded machine stops it past length that it asks for.
 *  Next frame's own task may open before its callback, and that part lands in slot before it.
 *  Measured at most 0.1 ms, for tasks, script and that part, in 20 runs on Chromium 153.
 *    Eight busy loops stood beside ten of them, and hold itself then took up to 123.6 ms.
 *  Slot read whole as tasks would read frame's own length, about 20 ms more, far past this.
 */
const MILLISECONDS_HELD_MARGIN = 5;

/** How far reading of press may stand from browser's own entry of it: rounding alone.
 *
 *  Entry says what handlers took, so speed of machine decides no verdict here.
 *  Press of 20 ms took 28.0 ms on loaded machine, and panel read just that.
 */
const MILLISECONDS_ENTRY_MARGIN = 0.05;

/** Hold main thread this long in short hold: under 50 ms, so browser writes no long frame. */
const MILLISECONDS_HELD_SHORT = 20;

/** Assert long task lands in slot it starts inside, and frame's own task never does.
 *
 *  Timer that spins is task of its own between two frames, so it reads as tasks and script.
 *  Callback of frame that spins runs inside frame's own task, so it reads in `render` instead.
 *    Asked for from timer, so it runs after page's own callback in that frame.
 *  Panel that hides from message of long task still lands that task's queued entry.
 *    Message ran before entry's delivery in 10 of 10 runs on Chromium 153.
 *  Read off live ring once check's own observer has heard of both entries.
 *    Observers hear of entry in one task, so page has placed it by next frame.
 */
async function driveLongTasks(page: Page): Promise<void> {
  const held = await page.evaluate(async ([wanted, ceiling, spin]) => {
    if (!(document.getElementById('drawer')?.classList.contains('open') ?? false)) {
      document.getElementById('button-drawer')?.click();
    }
    document.querySelector('.section[data-section="diagnostics"]')?.classList.add('open');
    /** Wait one drawn frame, so loop advances with page rather than with clock. */
    const nextFrame = (): Promise<unknown> => new Promise((done) => {
      requestAnimationFrame(() => done(null));
    });
    const listened = (): number => written_tasks.reduce((sum, is_written) => sum + is_written, 0);
    const started = performance.now();
    while (listened() < (wanted ?? 0) && performance.now() - started < (ceiling ?? 0)) {
      await nextFrame();
    }
    /** Hold main thread through given scheduler, then read slot that hold starts inside. */
    const readHold = async (schedule: (hold: () => void) => void) => {
      let [at_hold, spun] = [Infinity, 0];
      const seen = new Set<string>();
      const observer = new PerformanceObserver((list) => {
        for (const entry of list.getEntries()) {
          if (entry.startTime <= at_hold && entry.startTime + entry.duration >= at_hold) {
            seen.add(entry.entryType);
          }
        }
      });
      observer.observe({ type: 'longtask' });
      observer.observe({ type: 'long-animation-frame' });
      schedule(() => {
        at_hold = performance.now();
        while (performance.now() - at_hold < (spin ?? 0)) { /* Hold main thread. */ }
        spun = performance.now() - at_hold;
      });
      while (seen.size < 2 && performance.now() - started < (ceiling ?? 0)) await nextFrame();
      await nextFrame();
      observer.disconnect();
      let at = -1;
      for (let i = 0; i < FRAMES_HISTORY; i += 1) {
        const end = history_frame_end[i] ?? 0;
        if (written_tasks[i] === 1 && end - (history_frame[i] ?? 0) < at_hold && at_hold <= end) {
          at = i;
        }
      }
      return {
        seen: seen.size, at, spun, frame: history_frame[at] ?? 0, tasks: history_tasks[at] ?? 0,
        script: history_script[at] ?? 0, name: history_script_largest_name[at] ?? '',
        render: written_phase['render']?.[at] === 1 ? history_phase['render']?.[at] ?? 0 : -1,
      };
    };
    const timer = await readHold((hold) => { setTimeout(hold, 0); });
    const callback = await readHold((hold) => {
      setTimeout(() => { requestAnimationFrame(hold); }, 0);
    });
    // Hide panel from message that long task posts, which runs before browser hands page
    //   that task's entry; then show it again for checks after this one.
    const section = document.querySelector('.section[data-section="diagnostics"]');
    const hidden = await new Promise<{ tasks: number, spun: number }>((done) => {
      const channel = new MessageChannel();
      let [at_hold, spun] = [0, 0];
      channel.port1.onmessage = () => {
        section?.classList.remove('open');
        refreshDiagnostics();
        const at = at_hold > ms_slot_open ? index_history_frame : findSlotListened(at_hold);
        const tasks = at === undefined ? 0 : history_tasks[at] ?? 0;
        section?.classList.add('open');
        refreshDiagnostics();
        done({ tasks, spun });
      };
      setTimeout(() => {
        at_hold = performance.now();
        while (performance.now() - at_hold < (spin ?? 0)) { /* Hold main thread. */ }
        spun = performance.now() - at_hold;
        channel.port2.postMessage(0);
      }, 0);
    });
    return {
      is_supported: is_long_task_supported && is_long_frame_supported, listened: listened(),
      timer, callback, hidden, waited: Math.round(performance.now() - started),
    };
  }, [FRAMES_TIMED_WANTED, WAIT_TIMED_MAX, MILLISECONDS_HELD]);
  const { timer, callback, hidden } = held;
  /** Name one hold's reading for report. */
  const describe = (hold: typeof timer): string =>
    `heard ${hold.seen} of 2, slot ${hold.at}: held ${hold.spun.toFixed(1)}, `
      + `frame ${hold.frame.toFixed(1)},`
      + ` render ${hold.render.toFixed(1)}, tasks ${hold.tasks.toFixed(1)},`
      + ` script ${hold.script.toFixed(1)} ms, largest "${hold.name}"`;
  report(
    'a long task between two frames lands in the slot it starts inside, as tasks and script',
    held.is_supported && timer.seen === 2 && timer.at >= 0 &&
      timer.tasks >= timer.spun - 1 && timer.tasks <= timer.spun + MILLISECONDS_HELD_MARGIN &&
      timer.script >= timer.spun - 1 && timer.script <= timer.tasks + 1 &&
      timer.name === 'setTimeout',
    `supported ${held.is_supported}, ${held.listened} slots listened, ${describe(timer)}`,
  );
  report(
    'a frame\'s own task stays out of tasks, and its wait reads in render and script',
    held.is_supported && callback.seen === 2 && callback.at >= 0 &&
      callback.tasks <= MILLISECONDS_HELD_MARGIN &&
      callback.render >= callback.spun - 1 && callback.script >= callback.spun - 1 &&
      callback.script <= callback.spun + MILLISECONDS_HELD_MARGIN &&
      callback.name === 'FrameRequestCallback',
    `${describe(callback)}, in ${held.waited} ms`,
  );
  report(
    'a long task whose entry is still queued when the panel hides lands before listening stops',
    hidden.tasks >= hidden.spun - 1 && hidden.tasks <= hidden.spun + MILLISECONDS_HELD_MARGIN,
    `its slot holds ${hidden.tasks.toFixed(1)} ms of a ${hidden.spun.toFixed(1)} ms task`,
  );
}

/** Define what one held press leaves in slot its hold starts inside; see `holdPress`. */
interface Held {
  seen: number;
  at: number;
  /** Time that browser's own entry gives hold: its longest script, or handlers of its event. */
  own: number;
  script: number;
  largest: number;
  name: string;
  event: number;
  event_name: string;
}

/** Press slowest frame's own value with listener that holds thread, and read slot hold is in.
 *
 *  Press lands on value that takes no action, through real mouse events.
 *    So invoker is browser's own dispatch, as on phone, and not script of check.
 *  Listener on window holds once and removes itself.
 *  Slot is read once browser reported each entry type of `types` that spans hold, or at ceiling.
 */
async function holdPress(page: Page, spin: number, types: string[]): Promise<Held> {
  await page.evaluate(([spin_page, types_page]) => {
    const state = { at_hold: Infinity, own: 0, seen: new Set<string>() };
    (window as unknown as { hold_pointer: typeof state }).hold_pointer = state;
    const observer = new PerformanceObserver((list) => {
      for (const entry of list.getEntries()) {
        // Event spans its wait for paint too, so its handlers say whether hold was one of them.
        const { processingStart, processingEnd } = entry as PerformanceEventTiming;
        const [start, end] = entry.entryType === 'event'
          ? [processingStart, processingEnd] : [entry.startTime, entry.startTime + entry.duration];
        if (start > state.at_hold || end < state.at_hold) continue;
        state.seen.add(entry.entryType);
        if (entry.entryType === 'event') state.own = end - start;
        const { scripts } = entry as PerformanceEntry & { scripts?: PerformanceEntry[] };
        for (const script of scripts ?? []) state.own = Math.max(state.own, script.duration);
      }
      if (state.seen.size === types_page.length) observer.disconnect();
    });
    for (const type of types_page) {
      // Bound, not literal: DOM types of TypeScript lack event's `durationThreshold`.
      const init = type === 'event'
        ? { type, durationThreshold: MILLISECONDS_EVENT_SPAN } : { type };
      observer.observe(init);
    }
    window.addEventListener('pointerdown', function holdOnce() {
      window.removeEventListener('pointerdown', holdOnce);
      state.at_hold = performance.now();
      while (performance.now() - state.at_hold < spin_page) { /* Hold main thread. */ }
    });
  }, [spin, types] as const);
  await page.locator('#diagnostic-slowest').click();
  return await page.evaluate(async ([ceiling, wanted]) => {
    const state = (window as unknown as {
      hold_pointer: { at_hold: number, own: number, seen: Set<string> };
    }).hold_pointer;
    const started = performance.now();
    /** Wait one drawn frame, so loop advances with page rather than with clock. */
    const nextFrame = (): Promise<unknown> => new Promise((done) => {
      requestAnimationFrame(() => done(null));
    });
    while (state.seen.size < wanted && performance.now() - started < ceiling) await nextFrame();
    await nextFrame();
    let at = -1;
    for (let i = 0; i < FRAMES_HISTORY; i += 1) {
      const end = history_frame_end[i] ?? 0;
      const is_inside = end - (history_frame[i] ?? 0) < state.at_hold && state.at_hold <= end;
      if (written_tasks[i] === 1 && is_inside) at = i;
    }
    return {
      seen: state.seen.size, at, own: state.own, script: history_script[at] ?? 0,
      largest: history_script_largest[at] ?? 0, name: history_script_largest_name[at] ?? '',
      event: history_event_largest[at] ?? 0, event_name: history_event_largest_name[at] ?? '',
    };
  }, [WAIT_TIMED_MAX, types.length] as const);
}

/** Assert real press whose listener holds thread past 50 ms names its target and event. */
async function drivePointerHold(page: Page): Promise<void> {
  const held = await holdPress(page, MILLISECONDS_HELD, ['longtask', 'long-animation-frame']);
  report(
    'a real press whose listener holds the thread names its target and event as the largest script',
    held.seen === 2 && held.at >= 0 && held.name === 'DOMWindow pointerdown' &&
      held.own >= MILLISECONDS_HELD - 1 &&
      Math.abs(held.largest - held.own) <= MILLISECONDS_ENTRY_MARGIN,
    `heard ${held.seen} of 2 at ${held.own.toFixed(1)} ms, slot ${held.at}:`
      + ` script ${held.script.toFixed(1)} ms,`
      + ` largest "${held.name}" ${held.largest.toFixed(1)} ms`,
  );
}

/** Assert real press whose listener holds thread under 50 ms names its target and event.
 *
 *  Frame under 50 ms gets no long-animation-frame entry, so only event's entry names it.
 *    Phone's 48 ms frame after drag was such frame.
 */
async function drivePointerEvent(page: Page): Promise<void> {
  const held = await holdPress(page, MILLISECONDS_HELD_SHORT, ['event']);
  report(
    'a real press whose listener holds the thread under 50 ms names its target and event',
    held.seen === 1 && held.at >= 0 && held.event_name === 'B#diagnostic-slowest pointerdown' &&
      held.own >= MILLISECONDS_HELD_SHORT - 1 &&
      Math.abs(held.event - held.own) <= MILLISECONDS_ENTRY_MARGIN,
    `heard ${held.seen} of 1 at ${held.own.toFixed(1)} ms, slot ${held.at}:`
      + ` largest event "${held.event_name}" ${held.event.toFixed(1)} ms`,
  );
}

/** How many timed frames this check reads, and how long it waits to be handed them.
 *
 *  Frames rather than clock: waiting on count takes load out of verdict, since loaded machine
 *  takes longer to reach twenty and still reaches it.
 *  Rejected: fixed sleep, then twenty asked for, under which count arrived was machine's
 *  speed -- 27 idle and 19 beside `koch check`, same code, two verdicts.
 *  Ceiling is what remains for page that draws nothing, and is far enough above worst
 *  measured run that reaching it means no frames rather than slow ones. Time waited is
 *  reported either way, so slow machine still says what it cost.
 *  Ring holds `FRAMES_HISTORY` slots, so count asked for has to stay well inside it.
 */
const FRAMES_TIMED_WANTED = 20;
const WAIT_TIMED_MAX = 20_000;

/** Assert browser's own rendering is timed frame by frame while panel is shown.
 *
 *  Message posted as callback ends runs once style, layout, paint and commit are done; row
 *  is main-thread share of what is left of frame, never more than that remainder. Read off
 *  live ring rather than synthetic one: synthetic loop advances ring by exactly one wrap
 *  inside one task, which puts in-flight message back on its own slot.
 */
async function driveRendered(page: Page): Promise<void> {
  const rendered = await page.evaluate(async ([wanted, ceiling]) => {
    if (!(document.getElementById('drawer')?.classList.contains('open') ?? false)) {
      document.getElementById('button-drawer')?.click();
    }
    document.querySelector('.section[data-section="diagnostics"]')?.classList.add('open');
    written_phase['render']?.fill(0); // Only frames timed from here on are read.
    /** Read ring as it stands: how many slots carry timing, and how many say impossible. */
    const timed = (): { written: number, bad: number } => {
      let written = 0, bad = 0;
      for (let i = 0; i < FRAMES_HISTORY; i += 1) {
        if (i === index_history_frame || written_phase['render']?.[i] !== 1) continue;
        written += 1;
        const value = history_phase['render']?.[i] ?? -1;
        if (!(value >= 0) || value > (history_frame[i] ?? 0) + 1) bad += 1;
      }
      return { written, bad };
    };
    // Wait one drawn frame at time, so loop advances with page rather than with clock.
    const started = performance.now();
    let counted = timed();
    while (counted.written < (wanted ?? 0) && performance.now() - started < (ceiling ?? 0)) {
      await new Promise((done) => { requestAnimationFrame(() => done(null)); });
      counted = timed();
    }
    return {
      written: counted.written,
      bad: counted.bad,
      waited: Math.round(performance.now() - started),
      text: document.getElementById('diagnostic-render')?.textContent ?? '',
    };
  }, [FRAMES_TIMED_WANTED, WAIT_TIMED_MAX]);
  report(
    "the browser's style, layout and paint are timed frame by frame while the panel is shown",
    rendered.written >= FRAMES_TIMED_WANTED && rendered.bad === 0 && / ms$/.test(rendered.text),
    `${rendered.written} frames timed in ${rendered.waited} ms,`
      + ` ${rendered.bad} out of range, row "${rendered.text}"`,
  );
}

/** Assert rows account for whole frame, not fraction of it.
 *
 *  Everything page spends is its own rows; rest of frame is waiting on display plus browser's
 *  own style, layout, paint, compositing and collection. Without that remainder on panel,
 *  spike could not be told from stall in page's own code, which is first thing reader needs.
 */
async function driveAccounted(page: Page): Promise<void> {
  const accounted = await page.evaluate(() => {
    const off: number[] = [];
    for (let i = 2; i < FRAMES_HISTORY - 2; i += 1) {
      const at = (index_history_frame + i) % FRAMES_HISTORY;
      if (written_phase['idle']?.[at] !== 1) continue;
      let sum = history_phase['idle']?.[at] ?? 0;
      for (const name of PHASES_TOP_DIAGNOSTIC) {
        if (written_phase[name]?.[at] === 1) sum += history_phase[name]?.[at] ?? 0;
      }
      off.push(Math.abs((history_frame[at] ?? 0) - sum));
    }
    return { n: off.length, worst: off.length === 0 ? 0 : Math.max(...off) };
  });
  report(
    'the breakdown rows account for the whole frame they break down',
    // Exact but for float rounding on bridge's own three rows.
    accounted.n > 100 && accounted.worst < 0.05,
    `${accounted.n} frames reconstructed, worst off by ${accounted.worst.toFixed(4)} ms`,
  );
}

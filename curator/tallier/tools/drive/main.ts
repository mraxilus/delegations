// Drive page of `tests/programs/page.nim` in Chromium, and hold tallier to what browser alone has:
//   frames, elements, paint, and entries that name scripts; not Nim because Playwright's API gives
//   real press of mouse, which Nim reaches only through glue that no compiler checks.
//   Each check waits on what it asks about, as reading that holds named script, and never on span
//     of time. Bound of `FRAMES_MOST` ends search that would never find it.
//   No verdict reads speed, since that belongs to machine: checks read counts, names and order.

import { chromium, type Page } from '@playwright/test';
import { readFileSync } from 'node:fs';

/** Variable naming Chromium to drive in place of Playwright's own. */
const VARIABLE_CHROMIUM = 'TALLIER_CHROMIUM';

/** Most frames search for reading waits, far past those that any one needs. */
const FRAMES_MOST = 600;

/** Turns that two scripts take, each of which could leave one wrapper more. */
const TURNS = 60;

/** Most calls between script and browser: few for each of two wrappers, and far below `TURNS`. */
const DEPTH_MOST = 24;

/** Calls that tallier takes as reads of size, so that none leaves its list unseen. */
const CALLS_LAYOUT = 58;

/** Rows that page writes before each call that needs layout: some milliseconds of layout. */
const ROWS_LAYOUT = 300;

/** Paragraphs that browser lays out again, enough that no other frame takes it as long. */
const PARAGRAPHS = 20000;

/** Frames that loop of page holds: many, since task and its frame read same time in some alone. */
const HOLDS = 12;

/** Figures of one stretch of work; absent figure has no key. Names mirror `Measure`. */
interface Figures {
  Time?: number; Elements?: number; Copies?: number; Fills?: number; SizesRead?: number;
  TimeLayoutForced?: number; TimeProcessor?: number;
}

/** One row or reading, as `toObject` of `pages.nim` gives it. */
interface Row { calls: number; own: Figures; whole: Figures }
interface Reading {
  number: number; ms_start: number; whole: Figures; act?: string; ms_browser?: number;
  ms_tasks?: number; ms_scripts?: number;
  task?: { name: string; ms: number }; rows: Record<string, Row>;
}

/** Routines that asked for work, as `toObject` of `pages.nim` gives them. */
interface Caller {
  count: number; bytes?: number; routines: Array<{ name: string; module: string }>;
}

/** Call that tallier takes as read of size, as `callsLayout` of page lists it. */
interface CallLayout { owner: string; key: 'get' | 'set' | 'value'; name: string }

/** Routines that page exports. */
declare global {
  function startTally(): void;
  function stopTally(): void;
  function countFrames(): number;
  function readingAt(unit: string, age: number): Reading | null;
  function instrumentRead(): { coverage: Record<string, string>; ms_step?: number };
  function buildOnce(): void;
  function actWith(work: () => void): Reading;
  function measureOnce(): void;
  function callsLayout(): CallLayout[];
  function holdTimer(): void;
  function openLater(): void;
  function addButton(): void;
  function workAside(): Reading;
  function countAside(message: Reading): number;
  function countNames(): number;
  function startTraced(): void;
  function startLoop(is_closing: boolean): void;
  function stopLoop(): void;
  function holdFrames(count: number): void;
  function holdOther(count: number): void;
  function numbersOther(): number[];
  function dirtyOnce(): void;
  function askTwice(): void;
  function numberTwice(): number;
  function followStopped(): void;
  function callersOf(measure: string): Caller[] | null;
  function buildNamed(): void;
  function countHeard(): number;  // Stands once `watchListeners` ran.
}

let count_failed = 0;

/** Print one check, and remember whether any failed. */
function report(claim: string, is_held: boolean, evidence: string): void {
  console.log(`${is_held ? 'ok    ' : 'FAILED'} ${claim}: ${evidence}`);
  if (!is_held) count_failed += 1;
}

/** Let so many animation frames of page pass. */
async function passFrames(page: Page, frames: number): Promise<void> {
  await page.evaluate(async (most) => {
    for (let k = 0; k < most; k += 1) await new Promise((next) => requestAnimationFrame(next));
  }, frames);
}

/** Find kept frame that holds script of that name, once browser reported it. */
async function findTask(page: Page, name: string): Promise<Reading | null> {
  return page.evaluate(async ([wanted, most]) => {
    for (let k = 0; k < most; k += 1) {
      for (let age = 0; ; age += 1) {
        const reading = readingAt('Frame', age);
        if (reading === null) break;
        if (reading.task?.name === wanted) return reading;
      }
      await new Promise((next) => requestAnimationFrame(next));
    }
    return null;
  }, [name, FRAMES_MOST] as const);
}

/** Text of each routine that tallier replaces, as page now has it. */
async function readRoutines(page: Page): Promise<string> {
  return page.evaluate(() => {
    const markup = Object.getOwnPropertyDescriptor(Element.prototype, 'innerHTML');
    const sizes = callsLayout().map(({ owner, key, name }) => {
      const held: object = Reflect.get(window, owner);
      const at = owner === 'globalThis' ? held : (held as { prototype: object }).prototype;
      return Object.getOwnPropertyDescriptor(at, name)?.[key];
    });
    return [document.createElement, document.createElementNS, document.importNode,
      Node.prototype.cloneNode, Element.prototype.insertAdjacentHTML, markup?.set, ...sizes,
      Float64Array].map(String).join('\n');
  });
}

async function driveCoverage(page: Page): Promise<void> {
  const { coverage, ms_step } = await page.evaluate(() => instrumentRead());
  report('browser counts elements, sizes, layout, copies and typed arrays, and no fill',
    ['Elements', 'SizesRead', 'TimeLayoutForced', 'Copies', 'Allocations']
      .every((name) => coverage[name] === 'Least') &&
      ['Fills', 'TimeProcessor'].every((name) => coverage[name] === 'Absent'),
    JSON.stringify(coverage));
  report('clock gives its step', ms_step !== undefined && ms_step > 0, `${ms_step} ms`);
}

async function driveFrames(page: Page): Promise<void> {
  const [closed, passed] = await page.evaluate(async () => {
    await new Promise((next) => requestAnimationFrame(next));
    const from = countFrames();
    let frames = 0;
    while (frames < 20) {
      await new Promise((next) => requestAnimationFrame(next));
      frames += 1;
    }
    return [countFrames() - from, frames] as const;
  });
  report('each animation frame closes one reading', closed === passed,
    `${closed} readings over ${passed} frames`);
  const shares = await page.evaluate(() => {
    const found: Array<[number, number]> = [];
    for (let age = 1; age < 15; age += 1) {
      const reading = readingAt('Frame', age);
      if (reading?.ms_browser !== undefined && reading.whole.Time !== undefined) {
        found.push([reading.ms_browser, reading.whole.Time]);
      }
    }
    return found;
  });
  report('browser takes share of each frame, and never more than frame',
    shares.length > 0 && shares.every(([share, whole]) => share >= 0 && share <= whole + 0.01),
    `${shares.length} of 14 frames, largest ${Math.max(...shares.map(([share]) => share))} ms`);
}

/** Find row of stage in first kept frame that ran it. */
async function findRow(page: Page, stage: string): Promise<Row | null> {
  return page.evaluate(async ([wanted, most]) => {
    for (let k = 0; k < most; k += 1) {
      await new Promise((next) => requestAnimationFrame(next));
      for (let age = 0; age < 5; age += 1) {
        const row = readingAt('Frame', age)?.rows[wanted];
        if (row !== undefined && row.calls > 0) return row;
      }
    }
    return null;
  }, [stage, FRAMES_MOST] as const);
}

async function driveElements(page: Page): Promise<void> {
  await page.evaluate(() => { buildOnce(); });
  const built = await findRow(page, 'Building');
  report('stage holds each element that it made', built?.own.Elements === 13,
    `${built?.own.Elements} of 13 elements`);
  await page.evaluate(() => { measureOnce(); });
  const measured = await findRow(page, 'Measuring');
  report('stage holds each size that it read, and place that it wrote',
    measured?.own.SizesRead === 7 && measured.own.Elements === 0,
    `${measured?.own.SizesRead} of 7 reads`);
}

async function driveScripts(page: Page): Promise<void> {
  await page.evaluate(() => { holdTimer(); });
  const timed = await findTask(page, 'setTimeout');
  report('timer that no stage names shows by name', (timed?.task?.ms ?? 0) >= 50,
    `${JSON.stringify(timed?.task)}`);
  await page.evaluate(() => { addButton(); });
  await page.mouse.move(1, 1);
  await page.click('#press');
  const pressed = await findTask(page, 'BUTTON#press click');
  report('press of mouse shows by target and event, in frame under 50 ms too',
    (pressed?.task?.ms ?? 0) >= 5, `${JSON.stringify(pressed?.task)}`);
}

async function driveActs(page: Page): Promise<void> {
  const found = await page.evaluate(async (most) => {
    openLater();
    for (let k = 0; k < most; k += 1) {
      await new Promise((next) => requestAnimationFrame(next));
      const act = readingAt('Act', 0);
      if (act?.act !== 'Opening') continue;
      const ms_end = act.ms_start + (act.whole.Time ?? 0);
      let inside = 0;
      for (let age = 0; ; age += 1) {
        const frame = readingAt('Frame', age);
        if (frame === null) break;
        const is_inside = frame.ms_start >= act.ms_start &&
          frame.ms_start + (frame.whole.Time ?? 0) <= ms_end + 0.01;
        if (is_inside) inside += 1;
      }
      return { name: act.act, inside };
    }
    return null;
  }, FRAMES_MOST);
  report('act that ends three frames later holds frames between',
    found?.name === 'Opening' && found.inside === 2, `${found?.inside} whole frames inside it`);
}

async function drivePainted(page: Page): Promise<void> {
  await page.focus('#press');
  await page.keyboard.press('a');
  const act = await page.evaluate(async (most) => {
    for (let k = 0; k < most; k += 1) {
      await new Promise((next) => requestAnimationFrame(next));
      const found = readingAt('Act', 0);
      if (found?.act === 'Pressing') return found;
    }
    return null;
  }, FRAMES_MOST);
  const [whole, own] = [act?.whole.Time ?? 0, act?.rows['Pressing']?.own.Time ?? 0];
  report('act from key to painted frame holds its handler, and what came before and after',
    own >= 19 && whole > own, `${whole} ms, of which handler ${own} ms`);
  const names = await page.evaluate(() => countNames());
  report('act until paint works its name out once', names === 1, `${names} times for one key`);
}

/** Press two keys before one paint, as fast hand does; each act must keep its own start. */
async function driveTwoKeys(page: Page): Promise<void> {
  const [first, second, count] = await page.evaluate(async (most) => {
    const button = document.querySelector('#press');
    const from = readingAt('Act', 0)?.number ?? -1;
    await new Promise((next) => requestAnimationFrame(next));
    button?.dispatchEvent(new KeyboardEvent('keydown'));
    button?.dispatchEvent(new KeyboardEvent('keydown'));
    for (let k = 0; k < most; k += 1) {
      await new Promise((next) => requestAnimationFrame(next));
      const [last, before] = [readingAt('Act', 0), readingAt('Act', 1)];
      if (last !== null && before !== null && last.number === from + 2) {
        return [before, last, last.number - from] as const;
      }
    }
    return [null, null, (readingAt('Act', 0)?.number ?? -1) - from] as const;
  }, FRAMES_MOST);
  const span = (second?.ms_start ?? 0) - (first?.ms_start ?? 0);
  report('two keys before one paint give act each, begun at its own key', count === 2 && span >= 19,
    `${count} acts, whose starts lie ${span} ms apart`);
}

async function driveWorker(page: Page, script: string): Promise<void> {
  const [calls, reading] = await page.evaluate(async (source) => {
    const answer = '\nonmessage = () => postMessage(workAside());';
    const url = URL.createObjectURL(new Blob([source, answer]));
    const worker = new Worker(url);
    const message = await new Promise<Reading>((take, refuse) => {
      worker.onmessage = (event: MessageEvent<Reading>) => { take(event.data); };
      worker.onerror = (event) => { refuse(new Error(event.message)); };
      worker.postMessage(0);
    });
    worker.terminate();
    return [countAside(message), message] as const;
  }, script);
  report('reading of worker reaches page as reading', calls === 1 && (reading.whole.Time ?? 0) >= 5,
    `${calls} call of stage in worker, run of ${reading.whole.Time} ms`);
}

/** Make elements by markup in page of many, where element of its own kind makes child itself. */
async function driveMarkup(page: Page): Promise<void> {
  const found = await page.evaluate(() => {
    customElements.define('x-twin', class extends HTMLElement {
      connectedCallback(): void { this.append(document.createElement('b')); }
    });
    const [host, many] = [document.createElement('div'), document.createElement('div')];
    document.body.append(host, many);
    many.innerHTML = '<p></p>'.repeat(5000);

    // Count elements that tallier walks to count those made.
    let walked = 0;
    const owners = [Document.prototype, Element.prototype];
    const plains = owners.map((owner) => owner.querySelectorAll);
    for (const [k, owner] of owners.entries()) {
      owner.querySelectorAll = function (this: ParentNode, selector: string) {
        const nodes = plains[k]!.call(this, selector);
        walked += nodes.length;
        return nodes;
      };
    }
    const counts: Array<[string, number, number]> = [];
    const hold = (name: string, made: number, work: () => void): void => {
      counts.push([name, actWith(work).whole.Elements ?? -1, made]);
    };
    hold('innerHTML', 3, () => { host.innerHTML = '<x-twin></x-twin><i></i>'; });
    const markup = '<u></u><x-twin></x-twin>';
    hold('beforeend', 3, () => { host.insertAdjacentHTML('beforeend', markup); });
    const place = String('AfterBegin') as InsertPosition;  // Page takes name in any case.
    hold('afterbegin', 3, () => { host.insertAdjacentHTML(place, '<u><s></s></u><i></i>'); });
    hold('beforebegin', 2, () => { host.insertAdjacentHTML('beforebegin', '<u><s></s></u>'); });
    hold('afterend', 2, () => { host.insertAdjacentHTML('afterend', '<u></u>text<s></s>'); });
    hold('first and last', 2, () => {
      const empty = document.createElement('div');  // 1
      empty.insertAdjacentHTML('afterbegin', '<u></u>');  // 2
    });
    hold('clone', 2, () => { host.firstElementChild?.cloneNode(true); });  // u and s
    hold('no element', 0, () => { host.insertAdjacentHTML('beforeend', 'text'); });
    const two = '<u></u><s></s>';
    const box = document.createElement('div').attachShadow({ mode: 'open' });
    const fragment = document.createDocumentFragment();
    fragment.append(document.createElement('u'), document.createElement('s'));
    hold('shadow root', 2, () => { box.innerHTML = two; });
    hold('fragment of range', 2, () => { document.createRange().createContextualFragment(two); });
    hold('clone of fragment', 2, () => { fragment.cloneNode(true); });
    hold('import of fragment', 2, () => { document.importNode(fragment, true); });
    hold('unsafe markup', 4, () => { host.setHTMLUnsafe(two); box.setHTMLUnsafe(two); });
    hold('name refused', 0, () => {
      try { document.createElement('1 a'); } catch { /* Browser takes no such name. */ }
    });
    for (const [k, owner] of owners.entries()) owner.querySelectorAll = plains[k]!;
    many.remove();
    return { counts, walked };
  });
  // Found by reviewers on 2026-12-24: child that element makes itself counted twice, each insert
  //   walked whole page twice, and name that browser refused counted as element.
  report('markup counts each element that it made once',
    found.counts.every(([, counted, made]) => counted === made), JSON.stringify(found.counts));
  report('count of markup walks elements that it made, and no others', found.walked < 100,
    `${found.walked} elements walked, beside 5,000 that stood there`);
}

/** Name routines behind elements and reads of size: one of Nim, and one that this script holds. */
async function driveCallers(page: Page): Promise<void> {
  const [elements, sizes, layouts, total, untold] = await page.evaluate(() => {
    stopTally();
    const box = document.body.appendChild(document.createElement('input'));
    startTraced();
    function makeByScript(): void { document.createElement('i'); }
    function focusByScript(): void { box.focus(); }
    const act = actWith(() => { buildNamed(); makeByScript(); focusByScript(); });
    stopTally();
    const found = [callersOf('Elements') ?? [], callersOf('SizesRead') ?? [],
      callersOf('TimeLayoutForced') ?? []] as const;
    const untold = callersOf('Time');
    box.remove();
    startTally();
    return [...found, act.whole.Elements, untold] as const;
  });
  const nearest = (callers: readonly Caller[]): string => callers.map((caller) =>
    `${caller.count} ${caller.routines[0]?.name} of ${caller.routines[0]?.module || 'script'}`)
    .join(', ');
  report('elements name routine of Nim and of script that made them',
    nearest(elements) === '2 buildInner of page, 1 makeByScript of script' &&
      total === 3 && elements[0]?.routines[1]?.name === 'buildNamed',
    `${nearest(elements)}, of ${total}`);
  report('read of size names its routine, and time names nobody',
    nearest(sizes) === '1 buildInner of page, 1 focusByScript of script' && untold === null,
    nearest(sizes));
  report('layout forced names routines that read sizes', nearest(layouts) === nearest(sizes),
    nearest(layouts));
  report('callers of elements and of sizes tell no bytes',
    [...elements, ...sizes].every((caller) => caller.bytes === undefined),
    JSON.stringify([...elements, ...sizes]));
  await passFrames(page, 3);
}

/** Make each call that tallier takes as read of size: on page that changed, and on it as it stands.
 *  Call that misses layout of changed page is no such call, so list of tallier is wrong then. */
async function driveSizes(page: Page): Promise<void> {
  const found = await page.evaluate((rows) => {
    const [host, stage] = [document.createElement('div'), document.createElement('div')];
    host.innerHTML = '<button>a</button><button>b</button><input value="abc"><textarea>abc' +
      '</textarea><img><p>some text</p><div></div><svg width="50" height="50"><text y="9">abc' +
      '</text><rect width="5" height="5" tabindex="0"></rect></svg>';
    document.body.append(host, stage);
    const find = <E extends Element>(name: string): E => host.querySelector<E>(name)!;
    const [other, button] = [...host.querySelectorAll('button')] as
      [HTMLButtonElement, HTMLButtonElement];
    const [text, range] = [find('p').firstChild!, document.createRange()];
    range.selectNodeContents(text);
    const selection = getSelection()!;
    const shadow = find('div').attachShadow({ mode: 'open' });
    shadow.innerHTML = '<b>shadow</b>';
    const objects: Record<string, object> = {
      Document: document, Element: host, HTMLElement: button, HTMLImageElement: find('img'),
      HTMLInputElement: find('input'), HTMLTextAreaElement: find('textarea'), Range: range,
      SVGElement: find('rect'), SVGGraphicsElement: find('rect'),
      SVGTextContentElement: find('text'), Selection: selection, ShadowRoot: shadow,
      globalThis: window,
    };
    const given: Record<string, unknown[]> = {
      addRange: [range], caretPositionFromPoint: [1, 1], caretRangeFromPoint: [1, 1],
      collapse: [text, 2], elementFromPoint: [1, 1], elementsFromPoint: [1, 1],
      extend: [text, 4], getComputedStyle: [host], modify: ['move', 'forward', 'character'],
      scroll: [0, 1], scrollBy: [0, 1], scrollTo: [0, 1], selectAllChildren: [find('p')],
      setBaseAndExtent: [text, 0, text, 3],
    };
    const call = ({ owner, key, name }: CallLayout): void => {
      if (owner === 'MouseEvent') {  // Event works its place out once, so each call takes new one.
        button.addEventListener('click', (event) => { void Reflect.get(event, name); },
          { once: true });
        button.dispatchEvent(new MouseEvent('click', { clientX: 5, clientY: 5 }));
        return;
      }
      const target = objects[owner]!;
      if (key === 'get') void Reflect.get(target, name);
      else if (key === 'set') Reflect.set(target, name, 1);
      else Reflect.apply(Reflect.get(target, name), target, given[name] ?? []);
    };
    const found = callsLayout().map((asked) => {
      // Leave no focus and no selection where call would put them, since it needs no layout then.
      other.focus();
      selection.removeAllRanges();
      if (['extend', 'modify'].includes(asked.name)) selection.collapse(text, 1);
      const settle = (): void => { void document.body.offsetHeight; };
      settle();
      stage.innerHTML = '<table><tr><td>a<td>b</table>'.repeat(rows);
      const changed = actWith(() => { call(asked); }).whole;
      settle();
      const standing = actWith(() => { call(asked); }).whole;
      return { name: `${asked.owner}.${asked.name} (${asked.key})`, changed, standing };
    });
    host.remove();
    stage.remove();
    return found;
  }, ROWS_LAYOUT);
  const missed = found.filter(({ changed, standing }) =>
    changed.SizesRead !== 1 || standing.SizesRead !== 1);
  report('each call that needs layout counts once',
    found.length === CALLS_LAYOUT && missed.length === 0,
    `${found.length - missed.length} of ${CALLS_LAYOUT} calls ` +
      missed.map(({ name }) => name).join(', '));
  // Style forces none by itself, but its call can cross step of clock, so nobody asks what it told.
  const untold = found.filter(({ name, changed }) =>
    !name.includes('getComputedStyle') && !((changed.TimeLayoutForced ?? 0) > 0));
  report('each call tells layout that it forced, but that of style, whose value comes later',
    untold.length === 0, `${untold.map(({ name }) => name).join(', ') || 'none'} untold`);
  const middle = (all: Figures[]): number => all.map(({ TimeLayoutForced }) =>
    TimeLayoutForced ?? NaN).sort((a, b) => a - b)[all.length >> 1]!;
  const [ms_changed, ms_standing] = [middle(found.map(({ changed }) => changed)),
    middle(found.map(({ standing }) => standing))];
  report('call that finds layout done tells less', ms_standing < ms_changed,
    `median ${ms_changed} ms on changed page, ${ms_standing} ms on standing one`);
  report('layout forced is part of act that forced it',
    found.every(({ changed }) => changed.TimeLayoutForced! <= changed.Time!), 'each call');
}

/** Move focus by each call that can, where handler holds thread, and by calls that move nothing. */
async function driveFocus(page: Page): Promise<void> {
  const [moves, stands] = await page.evaluate((rows) => {
    const [host, stage] = [document.createElement('div'), document.createElement('div')];
    host.innerHTML = '<button>a</button><input value="abc"><textarea>abc</textarea>' +
      '<svg width="9" height="9"><rect width="5" height="5" tabindex="0"></rect></svg>' +
      '<p contenteditable>some text</p><div></div><b>plain text</b>';
    document.body.append(host, stage);
    const find = <E extends Element>(name: string): E => host.querySelector<E>(name)!;
    const [selection, range] = [getSelection()!, document.createRange()];
    const [plain, loose] = [find('b').firstChild!, document.createElement('p')];
    const [text, shadow] = [find('p').firstChild!, find('div').attachShadow({ mode: 'open' })];
    shadow.innerHTML = '<button>b</button>';
    range.selectNodeContents(find('p'));
    let ms_held = 0;
    host.addEventListener('focusin', () => {
      const from = performance.now();
      while (performance.now() - from < 20);
      ms_held = performance.now() - from;
      void host.offsetWidth;  // Handler of page reads size of its own, which counts too.
    });
    const change = (): void => { stage.innerHTML = '<table><tr><td>a</table>'.repeat(rows); };
    const calls: Array<[string, () => void]> = [
      ['focus', () => { find<HTMLElement>('button').focus(); }],
      ['select of input', () => { find<HTMLInputElement>('input').select(); }],
      ['select of text area', () => { find<HTMLTextAreaElement>('textarea').select(); }],
      ['focus of shape', () => { find<SVGElement>('rect').focus(); }],
      ['collapse', () => { selection.collapse(text, 1); }],
      ['setBaseAndExtent', () => { selection.setBaseAndExtent(text, 0, text, 3); }],
      ['selectAllChildren', () => { selection.selectAllChildren(find('p')); }],
      ['addRange', () => { selection.addRange(range); }],
    ];
    const moves = calls.map(([name, call]) => {
      (document.activeElement as HTMLElement | null)?.blur();
      selection.removeAllRanges();
      ms_held = 0;
      change();
      return { name, figures: actWith(call).whole, ms_held };
    });
    // Root of element knows whether it has focus, and document names host of shadow alone.
    const inner = shadow.querySelector('button')!;
    const calls_idle: Array<[string, () => void, () => void]> = [
      ['focus where it is', () => { inner.focus(); }, () => { inner.focus(); }],
      ['collapse where it is', () => { selection.collapse(plain, 1); },
        () => { selection.collapse(plain, 1); }],
      ['collapse to nothing', () => { selection.collapse(plain, 1); },
        () => { selection.collapse(null); }],
      ['collapse outside page', () => {}, () => { selection.collapse(loose, 0); }],
      ['collapse past end', () => {}, () => {
        try { selection.collapse(plain, 99); } catch { /* browser refuses such place */ }
      }],
      ['second range', () => { selection.collapse(plain, 1); },
        () => { selection.addRange(range); }],
    ];
    const stands = calls_idle.map(([name, prepare, call]) => {
      (document.activeElement as HTMLElement | null)?.blur();
      selection.removeAllRanges();
      prepare();
      void stage.offsetHeight;
      change();
      const during = actWith(call).whole;
      return { name, during, after: actWith(() => { void stage.offsetHeight; }).whole };
    });
    host.remove();
    stage.remove();
    return [moves, stands] as const;
  }, ROWS_LAYOUT);
  const wrong = moves.filter(({ figures, ms_held }) =>
    !(figures.SizesRead === 2 && figures.TimeLayoutForced! > 0 && ms_held >= 20 &&
      figures.TimeLayoutForced! <= figures.Time! - ms_held + 0.2));
  report('call that moves focus tells layout that it forced, and no work of handler inside',
    wrong.length === 0, moves.map(({ name, figures, ms_held }) =>
      `${name} ${figures.TimeLayoutForced} of ${figures.Time} ms, ${ms_held} held`).join('; '));
  // Found by reviewer on 2026-12-28: tallier forced layout for five calls that need none.
  const forced = stands.filter(({ during, after }) =>
    !(during.SizesRead === 1 && (during.TimeLayoutForced ?? 0) < after.TimeLayoutForced!));
  report('call that moves nothing leaves layout to next read, and tallier forces none',
    forced.length === 0, stands.map(({ name, during, after }) =>
      `${name} ${during.TimeLayoutForced} ms, then ${after.TimeLayoutForced} ms`).join('; '));
}

/** Make element by markup whose callback moves its neighbours, or itself, away from its place. */
async function driveMovers(page: Page): Promise<void> {
  const counts = await page.evaluate(() => {
    const found: Array<[string, number, number]> = [];
    const hold = (name: string, place: InsertPosition, moves: (self: Element) => void): void => {
      customElements.define(name, class extends HTMLElement {
        connectedCallback(): void {
          if (this.dataset['moved'] === undefined) { this.dataset['moved'] = ''; moves(this); }
        }
      });
      const parent = document.createElement('section');
      parent.innerHTML = '<p></p>'.repeat(1000);
      document.body.append(parent);
      const owner = place === 'beforebegin' || place === 'afterend' ? parent.children[500] : parent;
      const act = actWith(() => { owner?.insertAdjacentHTML(place, `<${name}></${name}>`); });
      found.push([name, act.whole.Elements ?? -1, 1]);
      parent.remove();
    };
    hold('x-takes-next', 'afterbegin', (self) => { self.append(self.nextElementSibling ?? ''); });
    hold('x-to-front', 'beforebegin', (self) => { self.parentElement?.prepend(self); });
    hold('x-from-end', 'beforeend', (self) => { self.parentElement?.prepend(self); });
    hold('x-to-end', 'afterbegin', (self) => { self.parentElement?.append(self); });
    hold('x-drops-last', 'beforeend', (self) => { self.previousElementSibling?.remove(); });
    hold('x-takes-last', 'afterend', (self) => { self.append(self.previousElementSibling ?? ''); });
    return found;
  });
  // Found by reviewer on 2026-12-24: element that took its next sibling in counted as 1,001.
  report('markup whose callback moves elements counts no more than it made',
    counts.every(([, counted, made]) => counted >= 0 && counted <= made), JSON.stringify(counts));
}

/** Import tallier by second script, and have both take turns, so that one always measures. */
async function driveTwoScripts(page: Page, script: string, routines: string): Promise<void> {
  const [alone, wrong, depth_most] = await page.evaluate(([source, turns]) => {
    const names = 'return {startTally, stopTally, actWith};';
    const second = new Function(`${source}\n${names}`)() as typeof globalThis;
    const make = (): void => { for (let k = 0; k < 3; k += 1) document.createElement('i'); };
    const count = (tallier: typeof globalThis): number =>
      tallier.actWith(make).whole.Elements ?? -1;

    // First script stops while second one measures.
    second.startTally();
    stopTally();
    const alone = count(second);

    // Then each one starts under wrappers of other one, over and over.
    let [wrong, depth_most] = [0, 0];
    const limit = Error.stackTraceLimit;
    Error.stackTraceLimit = Infinity;
    for (let turn = 0; turn < turns; turn += 1) {
      const [idle, busy] = turn % 2 === 0 ? [window, second] : [second, window];
      idle.startTally();
      if (count(idle) !== 3 || count(busy) !== 3) wrong += 1;
      busy.stopTally();
      if (count(idle) !== 3) wrong += 1;
      // Text that names constructor asks it for text while call stands, so stack shows each layer.
      let depth = 0;
      const name = {
        toString(): string { depth = new Error().stack!.split('\n').length; return 'i'; },
      };
      document.createElement(name as unknown as string);
      depth_most = Math.max(depth_most, depth);
    }
    second.stopTally();
    stopTally();
    // Wrapper that stood below that of other script goes at next stop of its own.
    for (const tallier of [second, window]) { tallier.startTally(); tallier.stopTally(); }
    Error.stackTraceLimit = limit;
    return [alone, wrong, depth_most] as const;
  }, [script, TURNS] as const);
  report('script that stops leaves counts of other script whole', alone === 3,
    `${alone} of 3 elements`);
  report('scripts that take turns each count each element once', wrong === 0,
    `${wrong} of ${TURNS} turns wrong`);
  report('scripts that take turns pile up no wrappers', depth_most <= DEPTH_MOST,
    `${depth_most} calls deep after ${TURNS} turns`);
  report('each routine of browser stands again at next stop after both scripts stopped',
    await readRoutines(page) === routines, `${routines.length} characters compared`);
  await page.evaluate(() => { startTally(); });
  await passFrames(page, 3);
}

/** Throw one wrapper of tallier away while its others stand, as script that loads late can. */
async function driveThrownAway(page: Page): Promise<void> {
  const [made, is_plain] = await page.evaluate(() => {
    const read = (): PropertyDescriptor =>
      Object.getOwnPropertyDescriptor(Element.prototype, 'innerHTML')!;
    const [plain, host] = [read(), document.createElement('div')];
    startTally();
    const found = read();
    const set = function (this: Element, markup: string): void { found.set!.call(this, markup); };
    Object.defineProperty(Element.prototype, 'innerHTML', { ...found, set });
    stopTally();  // Leaves wrapper of tallier below that of other script.
    Object.defineProperty(Element.prototype, 'innerHTML', plain);
    startTally();
    const made = actWith(() => { host.innerHTML = '<b></b><i></i>'; }).whole.Elements;
    stopTally();
    return [made, read().set === plain.set] as const;
  });
  // Found on 2026-12-25: element that asked for wrapper passed one that stood, and so said yes.
  report('wrapper that other script threw away alone is put on again', made === 2 && is_plain,
    `${made} of 2 elements by markup`);
}

/** Wrap one kind of property alone, above wrapper of tallier, as script that watches scrolls. */
async function driveOneKind(page: Page): Promise<void> {
  const [is_kept, is_plain] = await page.evaluate(() => {
    const plain = Object.getOwnPropertyDescriptor(Element.prototype, 'scrollTop')!;
    startTally();
    const found = Object.getOwnPropertyDescriptor(Element.prototype, 'scrollTop')!;
    const set = function (this: Element, place: number): void { found.set!.call(this, place); };
    Object.defineProperty(Element.prototype, 'scrollTop', { ...found, set });
    stopTally();
    const left = Object.getOwnPropertyDescriptor(Element.prototype, 'scrollTop')!;
    Object.defineProperty(Element.prototype, 'scrollTop', { ...left, set: found.set! });
    startTally();
    stopTally();
    const last = Object.getOwnPropertyDescriptor(Element.prototype, 'scrollTop')!;
    return [left.set === set && left.get === plain.get,
      last.get === plain.get && last.set === plain.set] as const;
  });
  report('script that wraps write of place keeps its wrapper, though read of it goes back',
    is_kept && is_plain, `${is_kept} at first stop, ${is_plain} once it took its own away`);
}

async function driveHidden(page: Page): Promise<void> {
  const [before, after] = await page.evaluate(async () => {
    await new Promise((next) => requestAnimationFrame(next));
    const from = countFrames();
    document.dispatchEvent(new Event('visibilitychange'));
    await new Promise((next) => requestAnimationFrame(next));
    const skipped = countFrames() - from;
    await new Promise((next) => requestAnimationFrame(next));
    return [skipped, countFrames() - from] as const;
  });
  report('frame in which page hid gives no reading', before === 0 && after === 1,
    `${before} readings after it, then ${after}`);
}

/** Every frame that tally keeps, newest first. */
async function readFrames(page: Page): Promise<Reading[]> {
  return page.evaluate(() => {
    const found: Reading[] = [];
    for (let age = 0; ; age += 1) {
      const reading = readingAt('Frame', age);
      if (reading === null) return found;
      found.push(reading);
    }
  });
}

/** Hold frames of page with loop of its own, then those of other script, and tell them apart. */
async function driveLoop(page: Page, is_closing: boolean): Promise<void> {
  await page.evaluate((closing) => { startLoop(closing); }, is_closing);
  await driveFrames(page);
  const who = is_closing ? 'page that closes its frames' : 'page that leaves its frames to follow';
  const time = (row?: Row): number => row?.own.Time ?? 0;

  // Hold frames in stage of page, then in callback of other script, then in timer. Browser tells
  //   entries in order, so once that of timer came, others came too.
  await page.evaluate((count) => { holdFrames(count); }, HOLDS);
  await passFrames(page, 2 * HOLDS + 2);
  await page.evaluate((count) => { holdOther(count); }, HOLDS);
  await passFrames(page, 2 * HOLDS + 2);
  await page.evaluate(() => { holdTimer(); });
  const timed = await findTask(page, 'setTimeout');
  await passFrames(page, 5);  // Sum of script that were added again would grow here.
  const frames = await readFrames(page);
  const own = frames.filter(({ rows }) => time(rows['Drawing']) >= 60);
  const numbers = new Set(await page.evaluate(() => numbersOther()));
  const other = frames.filter(({ number }) => numbers.has(number));
  // Sum of script that was added twice would pass time of its whole frame.
  const isOnce = (ms: number | undefined, whole: Figures, least: number): boolean =>
    ms !== undefined && ms >= least && ms <= (whole.Time ?? 0) + 1;
  report(`${who} reads its own work as no long task`,
    own.length === HOLDS && own.every(({ ms_tasks }) => ms_tasks === 0),
    `${own.length} frames held, long tasks ${JSON.stringify(own.map((r) => r.ms_tasks))}`);
  report(`${who} reads its callback as script only where it is none of its frame`,
    own.every(({ ms_scripts }) => is_closing ? ms_scripts === 0 : (ms_scripts ?? 0) >= 60),
    `scripts ${JSON.stringify(own.map((r) => r.ms_scripts))}`);
  // Found by reviewer on 2026-12-25: 23 of 48 such frames told nobody, since callback of other
  //   script starts in same step of clock as that of page.
  report(`${who} names other script in each frame that it holds`,
    other.length === HOLDS && other.every(({ ms_scripts, whole, task }) =>
      isOnce(ms_scripts, whole, 60) && task?.name === 'FrameRequestCallback'),
    `${other.length} frames held, scripts ${JSON.stringify(other.map((r) => r.ms_scripts))}`);
  const frame_timer = frames.find(({ number }) => number === timed?.number);
  report(`${who} reads timer as long task, once`,
    frame_timer !== undefined && isOnce(frame_timer.ms_tasks, frame_timer.whole, 50),
    `${frame_timer?.ms_tasks} ms`);
  report(`${who} gives browser no work of its stages`,
    own.every(({ ms_browser, whole, rows }) => ms_browser !== undefined &&
      ms_browser + time(rows['Drawing']) <= (whole.Time ?? 0) + 0.01),
    `${JSON.stringify(own.map((r) => Number(r.ms_browser?.toFixed(1))))} ms`);
  const held = new Set([...own, ...other].map(({ number }) => number + 1));
  const handing = frames.filter(({ number }) => held.has(number));  // Drive itself read none.
  report(`${who} counts no copy of tallier, where it hands scripts on`,
    handing.length === 2 * HOLDS && handing.every(({ whole }) => whole.Copies === 0),
    `${handing.length} frames`);

  // Change style of whole page: browser then lays out in frame whose stage asked for it.
  await page.evaluate((count) => {
    const many = document.createElement('div');
    many.id = 'many';
    many.innerHTML = '<p>text of one line that wraps</p>'.repeat(count);
    document.body.append(many);
  }, PARAGRAPHS);
  await passFrames(page, 5);
  const number_first = await page.evaluate(() => { dirtyOnce(); return countFrames(); });
  await passFrames(page, 5);
  const dirtied = (await readFrames(page)).filter(({ number }) => number >= number_first);
  const heaviest = dirtied.reduce((a, b) => (b.ms_browser ?? 0) > (a.ms_browser ?? 0) ? b : a);
  report(`${who} gives share of browser to frame that asked for layout`,
    heaviest.rows['Dirtying']?.calls === 1,
    `${JSON.stringify(dirtied.map((r) => Number(r.ms_browser?.toFixed(1))))} ms`);
  await page.evaluate(() => {
    document.querySelector('#many')?.remove();
    document.body.style.width = '';
  });

  // Second frame of one callback has no share: message of first one still waits.
  await page.evaluate(() => { askTwice(); });
  await passFrames(page, 4);
  const number_twice = await page.evaluate(() => numberTwice());
  const pair = (await readFrames(page)).filter(({ number }) =>
    number === number_twice || number === number_twice - 1);
  report(`${who} gives no share of browser to frame opened again before it was painted`,
    pair.length === 2 && pair[0]?.ms_browser === undefined && pair[1]?.ms_browser !== undefined,
    JSON.stringify(pair.map((r) => r.ms_browser ?? null)));
  await driveHidden(page);
  await page.evaluate(() => { stopLoop(); });
  await passFrames(page, 3);
}

/** Count what loop of frames asks browser to call, and what it takes back. */
async function watchListeners(page: Page): Promise<void> {
  await page.evaluate(() => {
    const [add, remove] = [document.addEventListener, document.removeEventListener];
    const [observe, disconnect] =
      [PerformanceObserver.prototype.observe, PerformanceObserver.prototype.disconnect];
    const heard = new Set<unknown>();
    globalThis.MessageChannel = class extends MessageChannel {
      constructor() {
        super();
        heard.add(this.port1);
      }
    };
    const close = MessagePort.prototype.close;
    MessagePort.prototype.close = function () {
      heard.delete(this);
      close.call(this);
    };
    (globalThis as { countHeard?: () => number }).countHeard = () => heard.size;
    document.addEventListener = function (this: Document, ...given: unknown[]) {
      heard.add(given[1]);
      Reflect.apply(add, this, given);
    };
    document.removeEventListener = function (this: Document, ...given: unknown[]) {
      heard.delete(given[1]);
      Reflect.apply(remove, this, given);
    };
    PerformanceObserver.prototype.observe = function (options) {
      heard.add(this);
      observe.call(this, options);
    };
    PerformanceObserver.prototype.disconnect = function () {
      heard.delete(this);
      disconnect.call(this);
    };
  });
}

async function driveStop(page: Page, routines: string): Promise<void> {
  const running = await readRoutines(page);
  await page.evaluate(() => { stopTally(); });
  await passFrames(page, 3);
  await watchListeners(page);
  for (const is_closing of [false, true]) {
    await page.evaluate((closing) => {
      if (closing) startLoop(true); else startTally();
    }, is_closing);
    await passFrames(page, 3);
    const [heard, heard_after] = await page.evaluate(() => {
      const before = countHeard();
      stopLoop();
      return [before, countHeard()] as const;
    });
    report('stop takes back each listener at once', heard === 3 && heard_after === 0,
      `${heard} while tally measured, then ${heard_after}`);
  }
  const heard_stopped = await page.evaluate(() => { followStopped(); return countHeard(); });
  report('follow of tally that stopped hears nothing', heard_stopped === 0, `${heard_stopped}`);
  const [from, to] = await page.evaluate(async () => {
    const at = countFrames();
    for (let k = 0; k < 10; k += 1) await new Promise((next) => requestAnimationFrame(next));
    return [at, countFrames()] as const;
  });
  report('stop ends loop of frames', from === to, `${from} readings, then ${to}`);
  const stopped = await readRoutines(page);
  report('each routine of browser stands again once tally stops',
    stopped === routines && running !== routines, `${routines.length} characters compared`);
  // Start at once after stop, while frame that old loop asked for still waits. Then start once
  //   more while tally measures, as panel that opens twice does: second loop halved each frame.
  await page.evaluate(() => { startTally(); stopTally(); startTally(); startTally(); });
  await passFrames(page, 3);
  await driveFrames(page);
}

async function main(): Promise<number> {
  const path_script = process.argv[2];
  if (path_script === undefined) {
    console.error('Usage: node main.js <script of page>');
    return 2;
  }
  const path_chromium = process.env[VARIABLE_CHROMIUM] ?? '';
  const browser = await chromium.launch(
    path_chromium.length > 0 ? { executablePath: path_chromium } : {},
  );
  console.log(`Chromium ${browser.version()} runs page.`);
  try {
    const page = await browser.newPage();
    page.on('pageerror', (error) => { report('page raises nothing', false, error.message); });
    await page.goto('about:blank');
    const script = readFileSync(path_script, 'utf8');
    await page.addScriptTag({ content: script });
    const routines = await readRoutines(page);
    await page.evaluate(() => { startTally(); });
    await passFrames(page, 3);
    await driveCoverage(page);
    await driveFrames(page);
    await driveElements(page);
    await driveMarkup(page);
    await driveMovers(page);
    await driveSizes(page);
    await driveFocus(page);
    await driveCallers(page);
    await driveScripts(page);
    await driveActs(page);
    await drivePainted(page);
    await driveTwoKeys(page);
    await driveWorker(page, script);
    await driveTwoScripts(page, script, routines);
    await driveHidden(page);
    await page.evaluate(() => { stopTally(); });
    await driveThrownAway(page);
    await driveOneKind(page);
    for (const is_closing of [false, true]) await driveLoop(page, is_closing);
    await page.evaluate(() => { startTally(); });
    await passFrames(page, 3);
    await driveStop(page, routines);
  } finally {
    await browser.close();
  }
  console.log(`${count_failed} findings`);
  return count_failed === 0 ? 0 : 1;
}

main().then((code) => { process.exitCode = code; }, (error: unknown) => {
  console.error(error);
  process.exitCode = 1;
});

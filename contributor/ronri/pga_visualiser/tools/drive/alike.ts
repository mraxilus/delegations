// Walk script of states on page, and log each text and box that page draws in each; not Nim
//   because it reads browser's own layout, through Playwright.
//   Window walks same script (`--drive-alike`), and `tools/alike.nim` compares both logs, whose
//   lines it defines. Picture of each state stands beside its log, for eye.
//   Each act finds its control by words that person reads, in log itself, so script holds no name
//   of element and no place.

import type { Browser, CDPSession, Page } from '@playwright/test';
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import {
  advance, advanceFrames, hastenTransitions, MILLISECONDS_FRAME, simulateClock, slowTransitions,
  waitUntil,
} from './clock';
import { report } from './report';
import { openTouch, touchAt } from './touch';

/** Size of window, which page is walked at. */
const SIZE_WINDOW = { width: 1440, height: 900 };
/** Place pointer waits at between acts, over sky that holds no object, as window's does. */
const PLACE_AWAY = { x: 1200, y: 120 };
/** Height it waits at in narrower window, in middle of its width. */
const TOP_AWAY = 90;
/** Simulated span that page is given to load in, and act of script: past every slide. */
const MILLISECONDS_ACT = 500;
/** Simulated span of one frame of window's script, which `rest` counts in. */
const MILLISECONDS_FRAME_WINDOW = 1000 / 120;
/** Frames that window gives each act, and one more that act begins in. */
const FRAMES_ACT = MILLISECONDS_ACT / MILLISECONDS_FRAME_WINDOW + 1;
/** Frames that window gives each press of Tab. */
const FRAMES_TAB = 4;
/** Frames of window's act that pass before its press lands: pointer comes first, then button. */
const FRAMES_BEFORE_PRESS = 2;
/** Same for act that is one event: window draws frame of its own before it counts any. */
const FRAMES_BEFORE_EVENT = -1;
/** Simulated milliseconds before state is read in which page's scene is drawn: two of its frames,
 *  so one at least is whole.
 */
const MILLISECONDS_SEEN = 2 * MILLISECONDS_FRAME;
/** Real milliseconds that pass at least between press or tap and what follows it.
 *
 *  Browser keeps some times of its own by real clock, which no script moves: it starts drag of
 *    marked text 150 ms after press and no sooner. Window has no such clock.
 *  Two taps that stand nearer than act of script count as pair there, so those wait for whole act.
 */
const MILLISECONDS_PRESS_LEAST = 160;
/** Real milliseconds that browser gets for one picture, which takes it few of them.
 *
 *  Chromium 161 stopped to give pictures of page twice in some hundred walks, at other state each
 *    time. Page still ran and drew there, so walk would have waited for good.
 */
const MILLISECONDS_PICTURE_MOST = 30_000;
/** Real frames that hastened transitions are given to end in, before walk fails. */
const FRAMES_SETTLE_MOST = 100;
/** Attribute of page that keeps moment of its last frame, for `alignFrame`. */
const ATTRIBUTE_FRAME = 'frameAligned';
/** Attribute of page that keeps moment its notice last began to show or to go. */
const ATTRIBUTE_NOTICE = 'noticeTurned';
/** Keys that turn or slow view while they are held, unless control takes them. */
const KEYS_TURNING = /^(Arrow|Control|Shift\+(Arrow|Home))/;

/** Habits of browser on one system: pixels that it scrolls for one notch of wheel, and switches
 *    that give browser of this machine those that `SYSTEMS` names. */
type System = { readonly pixels_turn: number; readonly switches: readonly string[] };
/** Habits of browser on each system that window is built for.
 *
 *  On Windows, step by word and press twice take blank behind word too, drag past field keeps its
 *    place along line, and middle button pastes nothing. Page reads name of system by itself.
 *  Pan that middle button starts there is left out, so no state shows that page refuses it.
 *  Window counts wheel so too, by `glazier/scrolls`: `PIXELS_TURN`, and three lines on Windows.
 */
export const SYSTEMS: ReadonlyMap<string, System> = new Map([
  ['linux', { pixels_turn: 120, switches: [] }],
  ['windows', {
    pixels_turn: 100,
    switches: [
      '--user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64)',
      '--blink-settings=editingBehaviorType=1,selectTrailingWhitespaceEnabled=true,' +
        'middleClickPasteAllowed=false',
    ],
  }],
]);

/** States of control that browser tells screen reader of, and that window tells of too. */
const STATES_SAID: readonly string[] = ['checked', 'disabled', 'expanded', 'pressed', 'selected'];

/** Reach of font face of each role above baseline and below it, as share of em square.
 *
 *  Browser gives no box of words inside field, so its height is taken from these.
 *  Order is that of `look.Face`, whose number log carries.
 */
const REACH_BY_FACE = [[1.069, 0.293], [1.069, 0.293], [1.069, 0.293], [0.9, 0.2]];

/** Name of place on page where `logPage` leaves controls that it met, for `sayControls`. */
const HELD_CONTROLS = 'controlsLogged';

/** Bring keyboard back into page where Tab left it at either end, and go on from other end.
 *
 *  Browser of person stops at controls of its own on that way, and this one has none, so keyboard
 *    would never come back. Window has none either, and goes round at once.
 */
async function comeAround(page: Page, key: string): Promise<void> {
  if (await page.evaluate(() => document.hasFocus())) return;
  await page.evaluate((is_back) => {
    // Browser goes on from where element stood that held keyboard and is gone.
    const end = document.createElement('span');
    end.tabIndex = -1;
    if (is_back) document.body.append(end);
    else document.body.prepend(end);
    window.focus();
    end.focus();
    end.remove();
  }, key.startsWith('Shift'));
  await page.keyboard.press(key);
}

/** Log each text, box, tick, mark and control that page draws now, one line each. */
function logPage(reach_by_face: readonly (readonly number[])[]): string {
  const lines: string[] = [];
  const controls: Element[] = [];
  (window as unknown as Record<string, unknown>)['controlsLogged'] = controls;
  const put = (kind: string, box: readonly number[], ...cells: string[]): void => {
    // Leave out what stands beyond window, as text of field whose far end alone shows.
    const [left = 0, top = 0, width = 0, height = 0] = box;
    if (left + width <= 0 || top + height <= 0 || left >= window.innerWidth ||
        top >= window.innerHeight) return;
    lines.push([kind, ...box.map((value) => value.toFixed(1)), ...cells].join('\t'));
  };
  // Write colour with opacity of all over it; browser gives mixed one as `color(srgb …)`.
  const channels = (colour: string): number[] => {
    const parts = (/\(([^)]+)\)/.exec(colour)?.[1] ?? '').split(/[ ,/]+/).filter(Boolean);
    if (!colour.startsWith('color(')) return parts.map(Number);
    return parts.slice(1).map((part, at) => (at < 3 ? 255 * Number(part) : Number(part)));
  };
  const written = (colour: string, opacity: number): string => {
    const [red = 0, green = 0, blue = 0, alpha = 1] = channels(colour);
    return `${Math.round(red)},${Math.round(green)},${Math.round(blue)},` +
      (alpha * opacity).toFixed(2);
  };
  const isClear = (colour: string): boolean => (channels(colour)[3] ?? 1) === 0;
  const above = function* (element: Element): Generator<Element> {
    for (let one: Element | null = element; one !== null; one = one.parentElement) yield one;
  };
  const isShown = (element: Element): boolean => {
    for (const one of above(element)) {
      const style = getComputedStyle(one);
      if (style.display === 'none' || style.visibility === 'hidden') return false;
      if (Number(style.opacity) === 0) return false;
    }
    return true;
  };
  const opacityOf = (element: Element): number => {
    let opacity = 1;
    for (const one of above(element)) opacity *= Number(getComputedStyle(one).opacity);
    return opacity;
  };
  type Edges = { left: number; top: number; right: number; bottom: number };
  // Tell whether box lies wholly outside view, or outside part that scrolls it.
  const isCut = (element: Element, box: Edges): boolean => {
    const isOutside = (part: Edges): boolean =>
      box.bottom <= part.top || box.top >= part.bottom || box.right <= part.left ||
      box.left >= part.right;
    for (const one of above(element)) {
      if (one === element || one === document.body || one === document.documentElement) continue;
      const style = getComputedStyle(one);
      if (!/auto|scroll|hidden|clip/.test(style.overflowX + style.overflowY)) continue;
      if (isOutside(one.getBoundingClientRect())) return true;
    }
    return isOutside({ left: 0, top: 0, right: window.innerWidth, bottom: window.innerHeight });
  };
  const faceOf = (style: CSSStyleDeclaration): number => {
    if (/^"?Noto Serif/.test(style.fontFamily)) return 2;
    if (/^"?Commit/.test(style.fontFamily)) return 3;
    return Number(style.fontWeight) >= 600 ? 1 : 0;
  };
  const putText = (element: Element, box: readonly number[], text: string, ink?: string): void => {
    const style = getComputedStyle(element);
    const colour = ink ?? (element instanceof SVGElement ? style.fill : style.color);
    const share = element instanceof SVGElement ? Number(style.fillOpacity) : 1;
    put(
      'text', box, String(faceOf(style)), parseFloat(style.fontSize).toFixed(1),
      written(colour, share * opacityOf(element)),
      style.textTransform === 'uppercase' ? text.replace(/[a-z]/g, (one) => one.toUpperCase())
        : text,
    );
  };

  const pen = document.createElement('canvas').getContext('2d');
  if (pen !== null) pen.textRendering = 'geometricPrecision'; // As page's style asks.

  // Find where browser cuts line that is wider than its block, and how wide its mark is.
  const cutOf = (element: Element): { right: number; width: number } | null => {
    const style = getComputedStyle(element);
    if (style.textOverflow !== 'ellipsis' || pen === null) return null;
    // Widths are read in parts of pixel, since browser cuts line that is wider by any.
    const range = document.createRange();
    range.selectNodeContents(element);
    const { width: whole } = range.getBoundingClientRect();
    if (whole <= element.getBoundingClientRect().width) return null;
    pen.font = `${style.fontWeight} ${style.fontSize} ${style.fontFamily}`;
    const { width } = pen.measureText('…');
    return { right: element.getBoundingClientRect().right - width, width };
  };

  // Log words as browser broke them: letter that stands lower opens next line.
  //   Range gives letters past cut too, so line ends at last one that leaves room for mark.
  const putNode = (node: Text, element: Element): void => {
    const range = document.createRange();
    const line: { text: string; box: Edges | null } = { text: '', box: null };
    const cut = cutOf(element);
    const flush = (): void => {
      const [text, box] = [line.text.replace(/\s+/g, ' ').trim(), line.box];
      [line.text, line.box] = ['', null];
      if (text === '' || box === null || isCut(element, box)) return;
      const [width, height] = [box.right - box.left, box.bottom - box.top];
      if (text !== '▶') {
        putText(element, [box.left, box.top, width, height], text);
        return;
      }
      // Triangle that is turned wears its box turned, and stands about its middle.
      const mark = new DOMRect(box.left + width / 2 - 4, box.top + height / 2 - 4, 8, 8);
      if (isCut(element, mark)) return;
      put(
        'mark', [mark.left, mark.top, mark.width, mark.height],
        width > height ? '1.00' : '0.00',
        written(getComputedStyle(element).color, opacityOf(element)),
      );
    };
    for (let at = 0; at < node.data.length;) {
      const letter = String.fromCodePoint(node.data.codePointAt(at) ?? 0);
      range.setStart(node, at);
      at += letter.length;
      range.setEnd(node, at);
      const drawn = Array.from(range.getClientRects()).find((one) => one.width > 0);
      if (drawn !== undefined && line.box !== null &&
          drawn.top > line.box.top + 0.6 * drawn.height) flush();
      if (cut !== null && drawn !== undefined && line.box !== null && drawn.right > cut.right) {
        const { right, top, bottom } = line.box;
        flush();
        const box = { left: right, top, right: right + cut.width, bottom };
        if (!isCut(element, box)) putText(element, [right, top, cut.width, bottom - top], '…');
        return;
      }
      const is_blank = /\s/.test(letter);
      if (is_blank && line.box === null) continue;
      line.text += letter;
      if (drawn === undefined || is_blank) continue;
      const { left, top, right, bottom } = line.box ?? drawn;
      line.box = {
        left: Math.min(left, drawn.left), top: Math.min(top, drawn.top),
        right: Math.max(right, drawn.right), bottom: Math.max(bottom, drawn.bottom),
      };
    }
    flush();
  };

  const putBox = (element: HTMLElement, pseudo: string | null): void => {
    const style = getComputedStyle(element, pseudo);
    if (pseudo !== null && /^(none|normal)$/.test(style.content)) return;
    const own = element.getBoundingClientRect();
    const opacity = opacityOf(element);
    // Pseudo-element gives no box, so one that is laid over its element is read off its size.
    const [width, height] = pseudo === null ? [own.width, own.height]
      : [parseFloat(style.width), parseFloat(style.height)].map(
        (size) =>
          size + (style.boxSizing === 'border-box' ? 0 : 2 * parseFloat(style.borderTopWidth)),
      );
    if (width === undefined || height === undefined) return;
    const borders = (['top', 'right', 'bottom', 'left'] as const).map((side) => ({
      side,
      thick: parseFloat(style.getPropertyValue(`border-${side}-width`)),
      ink: style.getPropertyValue(`border-${side}-color`),
      form: style.getPropertyValue(`border-${side}-style`),
    })).map((one, at) => ({ ...one, bit: 1 << at }))
      .filter((one) => one.thick > 0 && one.form !== 'none' && !isClear(one.ink));
    const fill = element === document.body ? 'rgba(0, 0, 0, 0)' : style.backgroundColor;
    const [only] = borders;
    if (isClear(fill) && only === undefined) return;
    const none = '0,0,0,0.00';
    if (isClear(fill) && borders.length === 1 && only !== undefined) {
      // One border over nothing is line that reader sees.
      const is_level = only.side === 'top' || only.side === 'bottom';
      const [left, top] = [
        only.side === 'right' ? own.right - only.thick : own.left,
        only.side === 'bottom' ? own.bottom - only.thick : own.top,
      ];
      const [across, down] = [is_level ? width : only.thick, is_level ? only.thick : height];
      // Line can stand out of view where its element does not.
      if (isCut(element, { left, top, right: left + across, bottom: top + down })) return;
      put('box', [left, top, across, down], '0.0', '0', written(only.ink, opacity), none);
      return;
    }
    const round = style.borderTopLeftRadius;
    const radius = Math.min(
      /%/.test(round) ? width / 2 : parseFloat(round), Math.min(width, height) / 2,
    );
    put(
      'box', [own.left, own.top, width, height], radius.toFixed(1),
      String(borders.reduce((bits, one) => bits + one.bit, 0)), written(fill, opacity),
      only === undefined ? none : written(only.ink, opacity),
    );
  };

  // Log wedge of wheel, whose border stands astride edge of its shape.
  const putWedge = (wedge: SVGRectElement): void => {
    const style = getComputedStyle(wedge);
    const { x, y, width, height } = wedge.getBBox();
    const thick = parseFloat(style.strokeWidth);
    put(
      'box', [x - thick / 2, y - thick / 2, width + thick, height + thick],
      parseFloat(style.rx).toFixed(1), '15',
      written(style.fill, Number(style.fillOpacity) * opacityOf(wedge)),
      written(style.stroke, opacityOf(wedge)),
    );
  };

  const putField = (field: HTMLInputElement | HTMLSelectElement): void => {
    const style = getComputedStyle(field);
    const own = field.getBoundingClientRect();
    const is_hint = field instanceof HTMLInputElement && field.value === '';
    const text = field instanceof HTMLSelectElement
      ? (field.selectedOptions[0]?.textContent ?? '') : field.value || field.placeholder;
    if (text.trim() === '' || pen === null) return;
    const [up = 0, down = 0] = reach_by_face[faceOf(style)] ?? [];
    const scale = window.devicePixelRatio;
    const size = parseFloat(style.fontSize) * scale;
    const height = (Math.round(up * size) + Math.round(down * size)) / scale;
    pen.font = `${style.fontWeight} ${style.fontSize} ${style.fontFamily}`;
    const box = new DOMRect(
      own.left + parseFloat(style.borderLeftWidth) + parseFloat(style.paddingLeft),
      own.top + (own.height - height) / 2, pen.measureText(text).width, height,
    );
    if (isCut(field, box)) return;
    putText(
      field, [box.left, box.top, box.width, box.height],
      text.trim(), is_hint ? getComputedStyle(field, '::placeholder').color : undefined,
    );
  };

  // Name entries of list that stands open, which browser draws itself and tells no place of.
  const opened = document.querySelector<HTMLSelectElement>('select:open');
  for (const [rank, entry] of [...(opened?.options ?? [])].entries()) {
    lines.push(['entry', 0, 0, 0, 0, rank, entry.text].join('\t'));
  }

  const tags_mute = ['SCRIPT', 'STYLE', 'OPTION', 'TITLE'];
  const walker = document.createTreeWalker(
    document.body, NodeFilter.SHOW_ELEMENT | NodeFilter.SHOW_TEXT);
  for (let node: Node | null = walker.currentNode; node !== null; node = walker.nextNode()) {
    if (node instanceof Text) {
      const element = node.parentElement;
      if (element === null || node.data.trim() === '') continue;
      if (!tags_mute.includes(element.tagName) && isShown(element)) putNode(node, element);
      continue;
    }
    if (node instanceof SVGRectElement && isShown(node)) putWedge(node);
    if (!(node instanceof HTMLElement) || tags_mute.includes(node.tagName)) continue;
    const own = node.getBoundingClientRect();
    if (!isShown(node) || own.width === 0 || own.height === 0 || isCut(node, own)) continue;
    // Take live region without role of its own too, since browser tells each change of it.
    if (node.matches(
      'a[href], button, input, nav, select, output, canvas[tabindex], [role], [aria-live]')) {
      // Browser rounds number of field for this log alone, and gives words of notice no name.
      const own_words = node.role === 'status' ? node.textContent
        : node instanceof HTMLInputElement && node.type === 'number' ? node.value : '';
      put(
        'said', [own.left, own.top, own.width, own.height], String(controls.push(node) - 1),
        own_words,
      );
    }
    if (node instanceof HTMLInputElement && node.type === 'checkbox') {
      put('tick', [own.left, own.top, own.width, own.height], node.checked ? '1' : '0');
      continue;
    }
    for (const pseudo of [null, '::before', '::after']) putBox(node, pseudo);
    if (node instanceof HTMLInputElement || node instanceof HTMLSelectElement) putField(node);
  }
  // Log ring around what holds keyboard, which stands clear of its box or inside it.
  const focused = document.activeElement;
  if (focused instanceof HTMLElement && focused !== document.body) {
    const own = focused.getBoundingClientRect();
    // Heading wears ring on pill that is laid over it.
    const style = [null, '::before'].map((pseudo) => getComputedStyle(focused, pseudo))
      .find((one) => one.outlineStyle !== 'none') ?? getComputedStyle(focused);
    const reach = parseFloat(style.outlineWidth) + parseFloat(style.outlineOffset);
    if (style.outlineStyle !== 'none' && isShown(focused) && !isCut(focused, own)) {
      put(
        'ring', [own.left - reach, own.top - reach, own.width + 2 * reach, own.height + 2 * reach],
        written(style.outlineColor, opacityOf(focused)),
      );
    }
  }
  return lines.join('\n') + '\n';
}

/** Fill each line of control with what browser tells screen reader of it.
 *
 *  Asks browser itself, whose rules for name of control are many: label, words inside, title.
 */
async function sayControls(devtools: CDPSession, log: string): Promise<string> {
  const { result } = await devtools.send('Runtime.evaluate', { expression: HELD_CONTROLS });
  const held = await devtools.send(
    'Runtime.getProperties', { objectId: result.objectId ?? '', ownProperties: true });
  const lines: string[] = [];
  for (const line of log.split('\n')) {
    const cells = line.split('\t');
    if (cells[0] !== 'said') {
      lines.push(line);
      continue;
    }
    const objectId = held.result.find((one) => one.name === cells[5])?.value?.objectId ?? '';
    const { nodes: [node] } = await devtools.send(
      'Accessibility.getPartialAXTree', { objectId, fetchRelatives: false });
    const states = (node?.properties ?? [])
      .filter((one) => STATES_SAID.includes(one.name))
      .map((one) => `${one.name}=${one.value.value}`).sort();
    const [name, value, told] = [node?.name, node?.value, node?.description]
      .map((one) => String(one?.value ?? '').replace(/[\t\n]/g, ' '));
    lines.push([
      ...cells.slice(0, 5), node?.role?.value ?? 'none', name, cells[6] || value,
      states.join(','), told,
    ].join('\t'));
  }
  return lines.join('\n');
}

/** Name shape that pointer takes at place; `auto` is resolved by what stands there. */
function logPointer([x, y]: readonly [number, number]): string {
  const under = document.elementFromPoint(x, y);
  let shape = under === null ? 'default' : getComputedStyle(under).cursor;
  if (shape === 'auto' && under !== null) {
    // Words that can be marked take bar; everything else takes arrow.
    const words = Array.from(under.childNodes).filter((node) => node.nodeType === Node.TEXT_NODE);
    const isOver = words.some((node) => {
      const range = document.createRange();
      range.selectNodeContents(node);
      return Array.from(range.getClientRects()).some(
        (box) => x >= box.left && x < box.right && y >= box.top && y < box.bottom);
    });
    shape = isOver && getComputedStyle(under).userSelect !== 'none' ? 'text' : 'default';
  }
  return ['pointer', 0, 0, 0, 0, shape].join('\t') + '\n';
}

/** Write what takes keys: control, or view where none holds keyboard. */
function logKeys(): string {
  const held = document.activeElement;
  const is_view = held === null || held === document.body || held instanceof HTMLCanvasElement;
  return ['keys', 0, 0, 0, 0, is_view ? 'view' : 'control'].join('\t') + '\n';
}

declare global {
  function textOfMarks(): string; // Of `marking.ts`.
}

/** Write what mouse marked outside fields, as copy has it; nothing where nothing is marked. */
function logMarked(): string {
  const text = textOfMarks();
  if (text === '') return '';
  return ['marked', 0, 0, 0, 0, text.replace(/\n/g, '⏎').replace(/\t/g, '⇥')].join('\t') + '\n';
}

/** Find middle of control that act names, among what page draws, from top left on. */
async function placeOf(
  page: Page, act: string, text: string, index: number,
): Promise<{ x: number; y: number } | undefined> {
  const kind = act === 'tick' ? 'tick' : 'text';
  const found = (await page.evaluate(logPage, REACH_BY_FACE)).split('\n')
    .map((line) => line.split('\t'))
    .filter((cells) => cells[0] === kind && (kind === 'tick' || cells[cells.length - 1] === text))
    .map((cells) => cells.slice(1, 5).map(Number) as [number, number, number, number])
    .sort((a, b) => a[1] - b[1] || a[0] - b[0])[index];
  if (found === undefined) return undefined;
  const [x, y, width, height] = found;
  return { x: x + width / 2, y: y + height / 2 };
}

/** Draw until no transition runs, since browser blurs what still turns or slides. */
async function settleTransitions(page: Page): Promise<void> {
  for (let frame = 0; frame < FRAMES_SETTLE_MOST; frame += 1) {
    const is_running = await page.evaluate(
      () => document.getAnimations().some((one) => one.playState === 'running'));
    if (!is_running) return;
    await drawPage(page);
  }
  throw new Error(`Transition still runs after ${FRAMES_SETTLE_MOST} frames.`);
}

/** Have browser draw one real frame: it moves transitions, and tells sizes, only as it draws. */
async function drawPage(page: Page): Promise<void> {
  await page.screenshot({ clip: { x: 0, y: 0, width: 1, height: 1 } });
}

/** Pass span with each transition held where that span takes it.
 *
 *  Browser runs transitions on clock of its own, so each is paused at once, then moved.
 *    Clock itself is never stopped: once it was, browser left later ones where they start.
 *  Script's last frame runs after they moved, so what it places by size of them stands right.
 */
async function advanceHeld(page: Page, milliseconds: number): Promise<void> {
  await page.evaluate(() => {
    for (const one of document.getAnimations()) {
      if (one.playState !== 'running') continue;
      one.pause();
      one.currentTime = 0;
    }
  });
  await advance(page, milliseconds - MILLISECONDS_FRAME_WINDOW);
  await page.evaluate((passed) => {
    for (const one of document.getAnimations()) {
      one.pause();
      one.currentTime = Number(one.currentTime ?? 0) + passed;
    }
  }, milliseconds);
  await drawPage(page);
  await advance(page, MILLISECONDS_FRAME_WINDOW);
}

/** Pass time until frame of page falls on end of paced act that is one event and comes next.
 *
 *  Page loads at another moment between two frames on each run. So ring that finger fills was drawn
 *    up to one frame short, by another span each time.
 */
async function alignFrame(page: Page, milliseconds_paced: number): Promise<void> {
  await page.evaluate((attribute) => {
    requestAnimationFrame((moment) => {
      document.documentElement.dataset[attribute] = String(moment);
    });
  }, ATTRIBUTE_FRAME);
  await advanceFrames(page, 1);
  const since = await page.evaluate(
    (attribute) => performance.now() - Number(document.documentElement.dataset[attribute]),
    ATTRIBUTE_FRAME,
  );
  // Clock moves by whole milliseconds and rounds each span up; `advanceHeld` passes these two.
  const span = Math.ceil(milliseconds_paced) + Math.ceil(MILLISECONDS_FRAME_WINDOW);
  const wait = (MILLISECONDS_FRAME - (since + span) % MILLISECONDS_FRAME) % MILLISECONDS_FRAME;
  if (wait > 0) await advance(page, wait);
}

/** Keep moment that notice of page begins to show or to go, for `isNoticeFading`. */
async function watchNotice(page: Page): Promise<void> {
  await page.evaluate((attribute) => {
    const notice = document.getElementById('toast');
    if (notice === null) throw new Error('Page holds no notice.');
    new MutationObserver(() => {
      document.documentElement.dataset[attribute] = String(performance.now());
    }).observe(notice, { attributes: true, attributeFilter: ['class'] });
  }, ATTRIBUTE_NOTICE);
}

/** Tell whether notice fades in or out on clock of script, where its transition is hastened. */
async function isNoticeFading(page: Page): Promise<boolean> {
  return page.evaluate((attribute) => {
    const turned = document.documentElement.dataset[attribute];
    return turned !== undefined &&
      performance.now() - Number(turned) < (nimMessageSeconds()[1] ?? 0) * 1000;
  }, ATTRIBUTE_NOTICE);
}

/** Say whether anybody looks at scene that page draws from now on.
 *
 *  Where nobody does, page does all of its work but last step: calls that fill pixels do nothing.
 *    Window leaves pixels out too (`renderer.beginFrame`), since walk reads few frames.
 *  Rejected: driver that throws shapes away, as window's does. Browser counts scene as drawn anew
 *    then, and puts whole page together again in software, for 3 ms of each frame.
 */
async function lookAtScene(page: Page, is_seen: boolean): Promise<void> {
  await page.evaluate((given) => {
    const gl = (document.getElementById('gl') as HTMLCanvasElement).getContext('webgl2');
    if (gl === null) throw new Error('Walk needs page that draws through WebGL2.');
    for (const call of ['clear', 'drawArraysInstanced'] as const) {
      if (given) Reflect.deleteProperty(gl, call);
      else gl[call] = (): void => { /* Nobody looks at this frame. */ };
    }
  }, is_seen);
}

/** Tell whether state is read right after this line of script, or so few frames later that none of
 *  acts between draws scene whole.
 */
function isReadNext(lines: readonly string[], at: number): boolean {
  const next = lines.slice(at + 1).find((line) => {
    const [act, text] = line.split('\t');
    return act !== 'rest' || Number(text) * MILLISECONDS_FRAME_WINDOW >= MILLISECONDS_SEEN;
  });
  return next?.startsWith('state\t') ?? false;
}

/** Mark walk whose browser gives no picture of its page any more; only new browser helps then. */
export class PictureMissing extends Error {}

/** Take picture of page as browser shows it, and give up on browser that gives none.
 *
 *  Asks browser itself, whose coder can be told to hurry: Playwright's way takes 250 ms.
 */
async function takePicture(devtools: CDPSession, state: string): Promise<Buffer> {
  let timer: NodeJS.Timeout | undefined;
  const late = new Promise<never>((_, refuse) => {
    timer = setTimeout(() => {
      refuse(new PictureMissing(
        `browser gave no picture of state \`${state}\` in ${MILLISECONDS_PICTURE_MOST} ms`));
    }, MILLISECONDS_PICTURE_MOST);
  });
  const { data } = await Promise.race([
    devtools.send('Page.captureScreenshot', { format: 'png', optimizeForSpeed: true }), late,
  ]);
  clearTimeout(timer);
  return Buffer.from(data, 'base64');
}

/** Walk script that stands in `directory`, and write log and picture of each state under it.
 *
 *  Page's clock keeps step with window's, so what ends by itself ends in same state on both:
 *    notice goes, and light round picked object stands at one place.
 *  Wheel turns as browser turns it on system of window.
 */
export async function driveAlike(
  browser: Browser, url: string, directory: string, system: System,
): Promise<void> {
  const directory_page = join(directory, 'page');
  rmSync(directory_page, { recursive: true, force: true });
  mkdirSync(directory_page, { recursive: true });
  // Size view here rather than through Playwright, whose own way emulates scale of screen too.
  //   Browser lays out in whole pixels of screen only at scale that it was started with.
  const page = await browser.newPage({ viewport: null });
  const metrics = await page.context().newCDPSession(page);
  const sizeView = async (width: number, height: number): Promise<void> => {
    await metrics.send(
      'Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: 0, mobile: false });
  };
  await sizeView(SIZE_WINDOW.width, SIZE_WINDOW.height);
  await simulateClock(page);
  await page.goto(url);
  await waitUntil(page, () => typeof nimSceneCount === 'function' && nimSceneCount() > 0, null);
  const devtools = await openTouch(page);
  await hastenTransitions(devtools);
  // Hold caret in view, as window holds its own: blink runs on clock that no script moves.
  await page.addStyleTag({ content: '* { caret-animation: manual !important; }' });
  let away = PLACE_AWAY;
  await page.mouse.move(away.x, away.y);
  await advance(page, MILLISECONDS_ACT);
  const driver = await page.evaluate(() => {
    const gl = document.createElement('canvas').getContext('webgl2');
    const details = gl?.getExtension('WEBGL_debug_renderer_info');
    return details == null ? 'none' : String(gl?.getParameter(details.UNMASKED_RENDERER_WEBGL));
  });
  report(
    'the page draws its scene on the driver of the machine, as the window does',
    !/none|SwiftShader/.test(driver), driver,
  );

  await watchNotice(page);
  // Hold span of act that shows slide under way; none where each act runs past every slide.
  let milliseconds_paced: number | undefined;
  let milliseconds_owed = 0; // What whole milliseconds of page's clock left over.
  let pressed = -Infinity; // Real moment of last press or tap.
  let is_read = true; // Whether state is read after line of script under way.
  const pass = async (frames: number): Promise<void> => {
    if (milliseconds_paced !== undefined) {
      // Round up, as `alignFrame` reckons with.
      await advance(page, frames * MILLISECONDS_FRAME_WINDOW);
      return;
    }
    milliseconds_owed += frames * MILLISECONDS_FRAME_WINDOW;
    const whole = Math.floor(milliseconds_owed);
    milliseconds_owed -= whole;
    const seen = is_read ? Math.min(whole, MILLISECONDS_SEEN) : 0;
    if (whole > seen) {
      await lookAtScene(page, false);
      await advance(page, whole - seen);
      await lookAtScene(page, true);
    }
    await advance(page, seen);
  };

  const missed: string[] = [];
  let is_chance = false; // Whether chance wrote script, whose acts can find nothing.
  const miss = async (act: string, text: string, index: string): Promise<void> => {
    if (!is_chance) {
      missed.push([act, text, index].join(' '));
      return;
    }
    stops.push(`missed\t0\t0\t0\t0\t${act} ${text} ${index}\n`);
    // Take as long as act that finds something, as window does, so both clocks stay together.
    await pass(FRAMES_ACT);
  };
  let count_states = 0;
  const stops: string[] = [];
  const fields_corrected = new Set<string>();
  let pointer: readonly [number, number] = [away.x, away.y];
  const reach = async (x: number, y: number): Promise<void> => {
    pointer = [x, y];
    await page.mouse.move(x, y);
  };
  const lines = readFileSync(join(directory, 'script.txt'), 'utf8').split('\n');
  for (const [at, line] of lines.entries()) {
    const [act = '', text = '', index = '0'] = line.split('\t');
    if (!['rest', 'lift'].includes(act)) {
      const least = act === 'tap' ? MILLISECONDS_ACT : MILLISECONDS_PRESS_LEAST;
      const left = pressed + least - performance.now();
      if (left > 0) await new Promise((done) => { setTimeout(done, left); });
    }
    if (act === 'press' || act === 'tap') pressed = performance.now();
    is_read = act === 'state' || isReadNext(lines, at);
    let frames_before = 0; // Frames of act that pass before last event of it.
    if (act === 'state') {
      if (milliseconds_paced === undefined) {
        while (await isNoticeFading(page)) await pass(1);
        await settleTransitions(page);
      }
      const log = await sayControls(metrics, await page.evaluate(logPage, REACH_BY_FACE)) +
        await page.evaluate(logPointer, pointer) + await page.evaluate(logKeys) +
        await page.evaluate(logMarked);
      writeFileSync(join(directory_page, `${text}.txt`), log + stops.splice(0).join(''));
      writeFileSync(join(directory_page, `${text}.png`), await takePicture(metrics, text));
      count_states += 1;
      // Browser marks and completes words on machines of people, and never in this one.
      for (const field of await page.evaluate(() =>
        [...document.querySelectorAll('input')].filter((one) =>
          ['search', 'text'].includes(one.type) &&
          (one.spellcheck || one.autocomplete !== 'off' || one.autocapitalize !== 'none'),
        ).map((one) => one.ariaLabel ?? one.id))) fields_corrected.add(field);
      if (milliseconds_paced === undefined) await pass(1);
      continue;
    }
    if (act === 'chance') {
      is_chance = true;
      continue;
    }
    if (act === 'pace') {
      const span = Number(text) * MILLISECONDS_FRAME_WINDOW;
      milliseconds_paced = span < MILLISECONDS_ACT ? span : undefined;
      await page.evaluate(() => {
        for (const one of document.getAnimations()) one.finish();
      });
      await (milliseconds_paced === undefined ? hastenTransitions : slowTransitions)(devtools);
      if (milliseconds_paced !== undefined) await alignFrame(page, milliseconds_paced);
      continue;
    }
    if (act === 'clicks') {
      // Press again before browser and window both forget press before, whose place it shares.
      for (let count = 1; count <= Number(text); count += 1) {
        await page.mouse.down({ clickCount: count });
        await page.mouse.up({ clickCount: count });
      }
    } else if (['click', 'over', 'tick'].includes(act)) {
      const place = await placeOf(page, act, text, Number(index));
      if (place === undefined) {
        await miss(act, text, index);
        continue;
      }
      await reach(place.x, place.y);
      if (act !== 'over') {
        // Rest over control as window's pointer does, since hover begins what press then ends.
        frames_before = FRAMES_BEFORE_PRESS;
        await pass(frames_before);
        await page.mouse.down();
        await page.mouse.up();
        await reach(away.x, away.y);
      }
    } else if (act === 'tap') {
      const place = await placeOf(page, act, text, Number(index));
      if (place === undefined) {
        await miss(act, text, index);
        continue;
      }
      await touchAt(devtools, 'touchStart', [place]);
      frames_before = FRAMES_BEFORE_PRESS;
      await pass(frames_before);
      await touchAt(devtools, 'touchEnd', []);
    } else if (act === 'touch' || act === 'slide') {
      const places = text.split(' ').map(Number);
      const fingers = places.flatMap(
        (x, at) => (at % 2 === 0 ? [{ x, y: places[at + 1] ?? 0 }] : []));
      await touchAt(devtools, act === 'touch' ? 'touchStart' : 'touchMove', fingers);
    } else if (act === 'raise') {
      await touchAt(devtools, 'touchEnd', []);
    } else if (act === 'type') {
      await page.keyboard.type(text);
    } else if (act === 'key') {
      // Keep key that turns view from it, where chance presses one: window holds it for one frame.
      //   Control turns nothing while text is marked.
      if (is_chance && KEYS_TURNING.test(text) && await page.evaluate(
        (is_control) => ['BODY', 'CANVAS'].includes(document.activeElement?.tagName ?? 'BODY')
          && !(is_control && nimIsMarked()), text.startsWith('Control'))) {
        await miss(act, text, index);
        continue;
      }
      await page.keyboard.press(text);
      if (text.endsWith('Tab')) await comeAround(page, text);
    } else if (act === 'shut') {
      // Browser draws open list itself, where neither log nor picture of page holds it.
      if (await page.evaluate(() => document.querySelector('select:open') !== null)) {
        await page.keyboard.press('Escape');
      } else {
        await miss(act, text, index);
        continue;
      }
    } else if (act === 'move') {
      const [x = 0, y = 0] = text.split(' ').map(Number);
      await reach(x, y);
    } else if (act === 'wheel') {
      await page.mouse.wheel(0, -system.pixels_turn * Number(text));
    } else if (act === 'size') {
      const [width = 0, height = 0] = text.split(' ').map(Number);
      await sizeView(width, height);
      away = width > PLACE_AWAY.x ? PLACE_AWAY : { x: width / 2, y: TOP_AWAY };
      // Let page take its new size first: browser tells of pointer that left smaller window.
      frames_before = (FRAMES_ACT - 1) / 2;
      await pass(frames_before);
      await reach(away.x, away.y);
    } else if (act === 'copy') {
      await page.context().grantPermissions(['clipboard-write']);
      await page.evaluate(
        (copied) => navigator.clipboard.writeText(copied), text.replaceAll('\\n', '\n'));
    } else if (act === 'press' || act === 'lift') {
      // Hold shift around press alone, as `left shift` asks.
      const [named, modifier] = text.split(' ');
      const button = named === 'right' || named === 'middle' ? named : 'left';
      if (modifier === 'shift') await page.keyboard.down('Shift');
      await (act === 'press' ? page.mouse.down({ button }) : page.mouse.up({ button }));
      if (modifier === 'shift') await page.keyboard.up('Shift');
    } else if (act === 'travel') {
      for (let stop = 0; stop < Math.abs(Number(text)); stop += 1) {
        const key = Number(text) < 0 ? 'Shift+Tab' : 'Tab';
        await page.keyboard.press(key);
        await comeAround(page, key);
        await pass(FRAMES_TAB);
        const ring = (await page.evaluate(logPage, REACH_BY_FACE)).split('\n')
          .map((logged) => logged.split('\t')).find((cells) => cells[0] === 'ring');
        const box = ring?.slice(1, 5) ?? [0, 0, 0, 0];
        stops.push(['stop', ...box, stops.length].join('\t') + '\n');
      }
      await pass(1);
      continue;
    } else if (act === 'rest') {
      if (milliseconds_paced === undefined) await pass(Number(text) + 1);
      else await advanceHeld(page, Number(text) * MILLISECONDS_FRAME_WINDOW);
      continue;
    } else {
      continue;
    }
    if (milliseconds_paced !== undefined) {
      const frames = ['click', 'tick'].includes(act) ? FRAMES_BEFORE_PRESS : FRAMES_BEFORE_EVENT;
      await advanceHeld(page, milliseconds_paced - frames * MILLISECONDS_FRAME_WINDOW);
      continue;
    }
    await pass(FRAMES_ACT - frames_before);
    while (await page.evaluate(() => nimCameraCarrying())) await pass(1);
  }
  report(
    'the script of states that the window walks too finds each control that it names',
    missed.length === 0 && count_states > 0, `${count_states} states, missed ${missed.join('; ')}`,
  );
  report(
    'the browser marks, completes and capitalises no name that is typed, as the window does not',
    fields_corrected.size === 0, [...fields_corrected].join('; '),
  );
  await page.close();
}

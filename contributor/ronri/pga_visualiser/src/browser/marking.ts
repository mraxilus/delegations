// Mark text of panels by mouse, and copy it: presses, drags and keys; not Nim because these reach
//   browser APIs Nim's JS backend does not express.
//   Where mark ends, what word is and what parts two texts are core's (`marking.nim`), so window
//   marks same letters. This measures lines and letters, and shows marks by browser's own.
//   Cost: browser would do all of it for nothing, but jumps to first text of page over heading.
//     So would its scroll of panel while drag stands at edge, which core does by same law.

/** Define one text that stands in panels, by its place in order of reading. */
interface TextMarked {
  node: Text;
  part: number; // Rank of help, or of section, that holds it.
  handle: number; // Object whose row holds it.
  row: number; // Rank of that row in list.
  index: number; // Count of texts before it in same part, or in same row.
}

/** Define what one press or move took: text, and both ends within it. */
interface MarkTaken { text: TextMarked; first: number; last: number }

const SELECTOR_CONTROL = 'a, button, input, nav, select'; // Presses here start no mark.
const PANELS_MARKED = [panel_help, elementWithin('.drawer-scroll')]; // In order of reading.
const PART_HELP = 0; // Ranks of parts, as `part` counts them.
const PART_DIAGNOSTICS = 2;
const PART_OBJECTS = 3;
const LETTERS_MOST = 1 << 20; // More than any text holds, to ask whether marks take any of it.

let has_marks = false; // Whether marks may stand, so frame asks core for none that never stood.
let grain_marked = 0; // Ordinal of `marking.Grain` that mark under way grows by.
let panel_marked: HTMLElement | null = null; // Panel that drag goes on in, while button is down.
let scroller_marked: Element | null = null; // Part of it that scrolls under press.
let pointer_marked = { x: 0, y: 0 }; // Where pointer stood last while it marked.

function elementWithin(selector: string): HTMLElement {
  const found = document.querySelector<HTMLElement>(selector);
  if (found === null) throw new Error('Missing element `' + selector + '`.');
  return found;
}

/** List each text of panel that stands, in order of reading, but words of controls. */
function textsMarked(panel: HTMLElement): TextMarked[] {
  const texts: TextMarked[] = [];
  const counts = new Map<Element, number>();
  const walker = document.createTreeWalker(panel, NodeFilter.SHOW_TEXT);
  while (walker.nextNode() !== null) {
    const node = walker.currentNode as Text;
    const held = node.parentElement;
    if (node.data.trim() === '' || held === null) continue;
    if (held.closest(SELECTOR_CONTROL) !== null) continue;
    if (!held.checkVisibility({ visibilityProperty: true })) continue;
    const section = held.closest<HTMLElement>('.section') ?? panel;
    const row = held.closest<HTMLElement>('[data-key]');
    const key = row?.dataset.key ?? '';
    const index = counts.get(row ?? section) ?? 0;
    counts.set(row ?? section, index + 1);
    texts.push({
      node,
      part: section === panel ? 0 : 1 + Array.from(panel.children).indexOf(section),
      handle: row === null ? -1 : handleOfKey(key),
      row: row === null ? -1 : keys_list.indexOf(key),
      index,
    });
  }
  return texts;
}

/** Measure each line of text, as boxes of its letters. */
function linesOf(node: Text): DOMRect[] {
  const range = document.createRange();
  range.selectNodeContents(node);
  return Array.from(range.getClientRects()).filter((box) => box.width > 0);
}

/** Find place between two letters of line that stands nearest to `x`. */
function letterNearest(node: Text, line: DOMRect, x: number): number {
  const range = document.createRange();
  let nearest = 0;
  let least = Infinity;
  let at = 0;
  for (const letter of node.data) {
    range.setStart(node, at);
    range.setEnd(node, at + letter.length);
    const box = range.getBoundingClientRect();
    if (box.top < line.bottom && box.bottom > line.top) {
      for (const [side, place] of [[box.left, at], [box.right, at + letter.length]] as const) {
        if (Math.abs(side - x) < least) [nearest, least] = [place, Math.abs(side - x)];
      }
    }
    at += letter.length;
  }
  return nearest;
}

/** Take what pointer means in panel, whole by grain of this mark; `null` where no text stands. */
function markAt(panel: HTMLElement, x: number, y: number): MarkTaken | null {
  const view = panel.getBoundingClientRect();
  const x_held = Math.min(Math.max(x, view.left), view.right);
  const y_held = Math.min(Math.max(y, view.top), view.bottom);
  const lines = textsMarked(panel).flatMap((text) =>
    linesOf(text.node).map((box) => ({ text, box })));
  const line = lines[nimMarkLine(
    lines.flatMap(({ box }) => [box.left, box.top, box.width, box.height]), x_held, y_held,
  )];
  if (line === undefined) return null;
  const { node } = line.text;
  const [first, last] = nimMarkGrown(
    node.data, letterNearest(node, line.box, x_held), grain_marked, IS_WINDOWS,
  );
  return { text: line.text, first: first ?? 0, last: last ?? 0 };
}

/** Take rank that row of each end has in list now, since it moves as list changes. */
function followRows(): void {
  for (const handle of nimMarkHandles()) {
    nimMarkFollow(handle, keys_list.indexOf(KEYS_HEAD.get(handle) ?? String(handle)));
  }
}

/** Give each text that marks reach into, with what they take of it. */
function marksStanding(): MarkTaken[] {
  followRows();
  if (!nimIsMarked()) return [];
  return PANELS_MARKED.flatMap(textsMarked).flatMap((text) => {
    const { part, handle, row, index, node } = text;
    const [first, last] = nimMarkWithin(part, handle, row, index, node.length);
    const is_taken = first !== undefined && last !== undefined && first < last;
    return is_taken ? [{ text, first, last }] : [];
  });
}

/** Show marks as browser shows its own. */
function showMarks(): void {
  has_marks = true;
  const marks = marksStanding();
  const [top, bottom] = [marks[0], marks[marks.length - 1]];
  if (top === undefined || bottom === undefined) { getSelection()?.removeAllRanges(); return; }
  // Go on past last text that stands where marks do, so browser marks its end of line, as window.
  //   They go up to next text, since browser would mark that one too.
  const { node, part, handle, row, index } = bottom.text;
  const is_past =
    (nimMarkWithin(part, handle, row, index, LETTERS_MOST)[1] ?? 0) > node.length;
  const panel = is_past ? PANELS_MARKED.find((one) => one.contains(node)) : undefined;
  let [last, at]: [Node, number] = [node, bottom.last];
  if (panel !== undefined) {
    const texts = textsMarked(panel);
    const next = texts[texts.findIndex((text) => text.node === node) + 1];
    [last, at] = next === undefined ? [panel, panel.childNodes.length] : [next.node, 0];
  }
  getSelection()?.setBaseAndExtent(top.text.node, top.first, last, at);
}

/** Show marks again once text that they end in was written, or list built its rows anew. */
function restoreMarks(): void {
  are_marks_cut = false;
  has_marks = nimIsMarked();
  if (has_marks) showMarks();
}

/** Join what is marked as core says, and with it rows of list that stand nowhere now. */
function textOfMarks(): string {
  const places: number[] = []; // Part, object, row and index of each text.
  const texts: string[] = [];
  const lines: number[] = []; // Top and height of its first line, then of its last one.
  const rows = new Set<number>();
  for (const { text: { node, part, handle, row, index } } of marksStanding()) {
    const boxes = linesOf(node);
    const [top, bottom] = [boxes[0], boxes[boxes.length - 1]];
    if (part === PART_OBJECTS) rows.add(row);
    if (top === undefined || bottom === undefined) continue;
    places.push(part, handle, row, index);
    texts.push(node.data);
    lines.push(top.top, top.height, bottom.top, bottom.height);
  }
  if (!nimIsMarked() || !list_objects.checkVisibility({ visibilityProperty: true })) {
    return nimMarkCopy(places, texts, lines);
  }
  keys_list.forEach((key, row) => {
    if (rows.has(row)) return;
    const handle = handleOfKey(key);
    const [first, last] = nimMarkWithin(PART_OBJECTS, handle, row, 0, LETTERS_MOST);
    const [first_line, last_line] = nimMarkWithin(PART_OBJECTS, handle, row, 1, LETTERS_MOST);
    if (first === last && first_line === last_line) return;
    textsOfRow(key).forEach((text, index) => {
      places.push(PART_OBJECTS, handle, row, index);
      texts.push(text);
      lines.push(0, 0, 0, 0);
    });
  });
  return nimMarkCopy(places, texts, lines);
}

/** Begin mark where pointer is, or stretch one that stands up to there. */
function pressMark(e: MouseEvent, panel: HTMLElement): void {
  grain_marked = e.shiftKey ? nimMarkGrain() : Math.min(e.detail, 3) - 1;
  const taken = markAt(panel, e.clientX, e.clientY);
  if (taken === null) return;
  const { text: { part, handle, row, index }, first, last } = taken;
  nimMarkPress(part, handle, row, index, first, last, grain_marked, e.shiftKey);
  showMarks();
}

/** Move other end of mark to where pointer is, or stood last. */
function stretchMark(e?: MouseEvent): void {
  if (panel_marked === null) return;
  if (e !== undefined) pointer_marked = { x: e.clientX, y: e.clientY };
  const taken = markAt(panel_marked, pointer_marked.x, pointer_marked.y);
  if (taken === null) return;
  const { text: { part, handle, row, index }, first, last } = taken;
  nimMarkStretch(part, handle, row, index, first, last);
  showMarks();
}

/** Scroll panel while drag stands at its edge or past it, and mark up to pointer there.
 *    Frame calls it only while drag goes on, so still page pays for none.
 */
function scrollMarks(seconds: number): void {
  if (scroller_marked === null) return;
  const { top, height } = scroller_marked.getBoundingClientRect();
  const moved = nimMarkScrolled(pointer_marked.y, top, height, seconds);
  if (moved === 0) return;
  const before = scroller_marked.scrollTop;
  scroller_marked.scrollTop += moved;
  if (scroller_marked.scrollTop !== before) stretchMark();
}

let is_mouse_last = true; // Whether mouse pressed page last, and no finger or pen.
window.addEventListener('pointerdown', (e) => {
  is_mouse_last = e.pointerType === 'mouse';
}, { capture: true });
document.addEventListener('mousedown', (e) => {
  panel_marked = null;
  if (e.button !== 0 || !is_mouse_last || !(e.target instanceof Element)) return;
  const { target } = e;
  const panel = PANELS_MARKED.find((one) => one.contains(target));
  // Button keeps marks, and so does bar that scrolls panel, which stands past what panel shows.
  if (panel === undefined || target.closest(SELECTOR_CONTROL) !== null) return;
  const scroller = target.closest('.drawer-scroll, .help-rows');
  if (target === scroller && e.clientX >=
    target.getBoundingClientRect().left + target.clientLeft + target.clientWidth) return;
  // Take press from browser: it would carry text away that is marked already, and would scroll
  //   panel too while drag stands at its edge, by frames and not by time.
  //   It lets go of keyboard by that press, so this does.
  e.preventDefault();
  if (document.activeElement instanceof HTMLElement) document.activeElement.blur();
  panel_marked = panel;
  scroller_marked = scroller;
  pointer_marked = { x: e.clientX, y: e.clientY };
  pressMark(e, panel);
});
// Keep browser from marking by its own rule where press falls outside both panels.
//   Finger marks by long press, which window does not answer, so browser keeps that.
document.addEventListener('selectstart', (e) => {
  if (!is_mouse_last) return;
  const at = e.target instanceof Element ? e.target : e.target instanceof Text
    ? e.target.parentElement : null;
  if (at?.closest('input') === null) e.preventDefault();
});
window.addEventListener('mousemove', (e) => {
  // Button can have gone up where page heard nothing of it, as outside window.
  if ((e.buttons & 1) === 0) panel_marked = null;
  stretchMark(e);
});
window.addEventListener('mouseup', (e) => {
  if (e.button !== 0) return;
  stretchMark(e);
  panel_marked = null;
});
// Field that takes keyboard takes marks of page too, unless Tab only sets out from it.
document.addEventListener('focusin', (e) => {
  if (is_passed) {
    are_marks_cut = true; // Browser shows marks of field alone while one holds keyboard.
    return;
  }
  if (e.target instanceof HTMLInputElement && e.target.type !== 'checkbox') nimMarkDrop();
});
document.addEventListener('copy', (e) => {
  const text = textOfMarks();
  if (text === '' || e.clipboardData === null) return;
  e.clipboardData.setData('text/plain', text);
  e.preventDefault();
});
/** Drop marks that end in part once any of these is clicked, since it counts texts anew. */
function leaveAt(buttons: Iterable<Element>, part: number): void {
  for (const button of buttons) {
    button.addEventListener('click', () => { nimMarkLeave(part); showMarks(); });
  }
}
leaveAt(document.querySelectorAll('.diagnostic-parent'), PART_DIAGNOSTICS);
leaveAt(strip_help.children, PART_HELP);

/** Mark each text of both panels, for `ctrl+a` outside field. */
function markAll(): void {
  nimMarkAll();
  showMarks();
}

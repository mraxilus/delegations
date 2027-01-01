// Object list and its edit session; not Nim because these reach browser APIs Nim's JS backend does
//   not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Objects panel: list, show/hide, delete, rename, recolour, edit         */
/* coefficients -- mirrors panel.layoutObjects / layoutObject exactly.      */
/* ---------------------------------------------------------------------- */

/** Scroll field to its caret, as browser does for letters that it takes itself.
 *    It does not for those that script gives, nor again as count beside field takes room from it.
 *    Same places as its own, and as those of `drawField` in window, which says how they were read.
 */
function revealCaret(field: HTMLInputElement): void {
  const pen = document.createElement('canvas').getContext('2d');
  if (pen === null) return;
  const { fontFamily, fontSize, fontWeight } = getComputedStyle(field);
  pen.font = [fontWeight, fontSize, fontFamily].join(' ');
  pen.textRendering = 'geometricPrecision'; // Else each letter takes whole pixels there.
  const caret = pen.measureText(field.value.slice(0, field.selectionEnd ?? 0)).width;
  const whole = pen.measureText(field.value).width;
  field.scrollLeft = Math.min(
    Math.max(field.scrollLeft, Math.round(caret + 0.5) - field.clientWidth),
    Math.round(caret - 0.5), Math.round(whole - field.clientWidth - 0.2),
  );
}

/** Refuse letters that name has no room for, as field of window does.
 *    Name holds bytes (`scene.LABEL_MAX`), which `maxLength` cannot count.
 *    Cost: letters that input method composes come unasked, and name marks its cut with `…`.
 */
function boundName(field: HTMLInputElement): void {
  field.addEventListener('beforeinput', (event) => {
    const given = event.data ?? '';
    const from = field.selectionStart ?? 0, until = field.selectionEnd ?? 0;
    const fitting = nimLetterFitting(field.value.slice(0, from) + field.value.slice(until), given);
    if (event.isComposing || fitting === given) return;
    event.preventDefault();
    if (fitting === '') return;
    // Give rest to browser as typing, since value that script writes would drop its undo.
    //   Move caret and back first: paste is step of its own, and typing would join run before it.
    if (event.inputType !== 'insertText') {
      field.setSelectionRange(0, 0);
      field.setSelectionRange(from, until);
    }
    document.execCommand('insertText', false, fitting);
    revealCaret(field);
  });
}

const list_objects = elementById('objects-list');
const count_objects = elementById('objects-count');

// Search over list: what reader typed, and handles it leaves listed.
//   Rule is Nim's (`scene.handlesMatching`), asked once per change of query, scene or, while
//   searching, selection, rather than once per row: one call across FFI per handle is what
//   `nimSceneHandlesCreated` exists to avoid.
const row_search = elementById('objects-search');
const field_search = elementById<HTMLInputElement>('objects-search-field');
const shown_search = elementById('objects-shown');
const button_select_search = elementById<HTMLButtonElement>('objects-select');
field_search.title = nimWording(Wording.TipListSearch);
button_select_search.title = nimWording(Wording.TipListSelect);
// Handles listed as of last refresh, oldest first; what `select all` adds.
let handles_shown: number[] = [];
/* ---------------------------------------------------------------------- */
/* Edit session: one at time, in one of two modes -- composing brand-      */
/* new object (`handle` null, nothing backing it in scene yet) or            */
/* editing existing one. Both stage same four things and preview           */
/* through same preview; only `save` reaches scene. State lives here         */
/* rather than in row's own closures because `refreshObjectsUI`            */
/* rebuilds every row from scratch, which would otherwise discard it.      */
/* ---------------------------------------------------------------------- */

// Object being composed or edited, or `null` where no session is open.
//   `handle` is null while composing, since object does not exist yet.
interface EditSession {
  handle: number | null;
  coefficients: number[];
  label: string;
  ink: number;
  radius: number;
}
let session_edit: EditSession | null = null;

function beginEditSession(handle: number | null) {
  // Null handle composes; real handle edits that object. Seeding composing session from.
  //   Nim's own defaults keeps auto-label and cycled ink every other construction
  //   path assigns, while leaving both editable before object exists.
  session_edit = handle === null
    ? {
        handle: null,
        coefficients: new Array(nimBasisCount()).fill(0),
        label: nimDefaultLabel(),
        ink: nimDefaultInk(),
        radius: nimDefaultRadius(),
      }
    : {
        handle,
        coefficients: Array.from(nimObjectCoefficients(handle)),
        label: nimObjectLabel(handle),
        ink: nimObjectInk(handle),
        radius: nimObjectRadius(handle),
      };
  nimSetPreviewStaged(openSession().coefficients, openSession().radius);
}

// Read session caller has already established is open.
//   `is_open`, `is_pending` and `isComposing` are what guarantee it; this is where that
//   guarantee is stated to type-checker rather than repeated as null test per field.
//   Throwing names contradiction, where reading field off nothing would report failure
//   somewhere else entirely (Article IV.4).
function openSession(): EditSession {
  if (session_edit === null) throw new Error('No edit session open.');
  return session_edit;
}


function endEditSession() {
  session_edit = null;
  nimClearPreviewStaged();
}

// Two rows that are not object: note shown to empty list, and row.
//   composing session heads it with. Keys rather than positions, so reconcile below can
//   talk about every row same way.
const KEY_ROW_EMPTY = 'empty';
const KEY_ROW_UNMATCHED = 'unmatched';
const KEY_ROW_PENDING = 'pending';
// Hold key of each of them by name that marks know its row by; see `marking.Head`.
const KEYS_HEAD = new Map([
  [nimMarkHead(Head.New), KEY_ROW_PENDING], [nimMarkHead(Head.Empty), KEY_ROW_EMPTY],
  [nimMarkHead(Head.Unmatched), KEY_ROW_UNMATCHED],
]);
// What each standing row was picture of when it was built. Compared, never ordered; row that
//   leaves window takes its entry with it, so map is exactly rows standing.
let signatures_row = new Map<string, string>();

// Geometry line row shows, held per handle against scene's own revision.
//   **Costly half of signature, and function of geometry alone.** Measured at
//   1,024 objects, `nimFormatMultivector` is 11.8 ms of walk and `nimObjectKindWord` 2.9,
//   against 0.8 ms for every other field row draws put together. Geometry changes only
//   when `scene.revision` does -- every writer bumps it -- so text is re-derived when
//   revision moves and reused otherwise. Selection change, which is what most refreshes are,
//   moves no revision and re-derives nothing.
//   Text for reader, never for frame: no frame reads it, so frame's work is not skipped.
//   Cleared whole rather than per handle: revision is scene's, not handle's, so
//   edit re-derives every row, which costs one deliberate action walk it would have paid
//   anyway.
let text_geometry_row = new Map();
let revision_geometry_row = -1;

function geometryTextFor(handle: number) {
  const revision = nimSceneRevision();
  if (revision_geometry_row !== revision) {
    revision_geometry_row = revision;
    text_geometry_row = new Map();
  }
  let held = text_geometry_row.get(handle);
  if (held === undefined) {
    held = nimObjectKindWord(handle) + ': ' + nimFormatMultivector(handle);
    text_geometry_row.set(handle, held);
  }
  return held;
}

// Open signature of row that is open for edit, which stands through each refresh.
const SIGNATURE_ROW_OPEN = 'open:';

// Show on open row whether its object is picked, and whether it is hidden: both change from
//   outside of row, and row is not built again for either.
function markOpenRow(row: HTMLElement, handle: number) {
  const is_selected = handles_selection.includes(handle);
  row.classList.toggle('selected', is_selected);
  row.classList.toggle('hidden-object', !nimObjectVisible(handle));
  const check = row.querySelector<HTMLInputElement>('.object-top input[type="checkbox"]');
  if (check !== null) check.checked = is_selected;
}

function signatureOfObjectRow(key: string) {
  // **Everything row draws, and nothing else.** Two equal signatures mean same.
  //   picture, so element standing there is already right and is left alone.
  if (key === KEY_ROW_EMPTY || key === KEY_ROW_UNMATCHED || key === KEY_ROW_PENDING) return key;
  const handle = parseInt(key, 10);
  // Open row is keyed by being open rather than described. Its fields preview.
  //   `session_edit` and its own handlers keep them current as reader types; rebuilding
  //   it on some unrelated refresh would take caret out of whatever field they were in.
  if (isEditing(handle)) return SIGNATURE_ROW_OPEN + handle;
  return [
    nimObjectLabel(handle), nimObjectInk(handle), nimObjectVisible(handle) ? 1 : 0,
    handles_selection.includes(handle) ? 1 : 0, geometryTextFor(handle),
  ].join('\u0001');
}

function buildRowFor(key: string) {
  if (key === KEY_ROW_EMPTY || key === KEY_ROW_UNMATCHED) {
    const p = document.createElement('div');
    p.className = 'help-text';
    p.style.margin = '8px 0 0';
    p.textContent = textsOfRow(key).join('');
    return p;
  }
  return buildObjectRow(key === KEY_ROW_PENDING ? null : parseInt(key, 10));
}

/** Name row of this key as marks know it: by object, or as row that heads list. */
function handleOfKey(key: string): number {
  for (const [handle, head] of KEYS_HEAD) if (head === key) return handle;
  return Number(key);
}

/** Read name that row of object shows: staged one while its form is open. */
function labelOfRow(handle: number | null, is_open: boolean): string {
  return handle === null || is_open ? openSession().label : nimObjectLabel(handle);
}

/** Read line under that name, likewise. */
function lineOfRow(handle: number | null, is_open: boolean): string {
  return handle === null || is_open
    ? nimDescribeCoefficients(openSession().coefficients) : geometryTextFor(handle);
}

/** Read each text of row that is no word of control, in order; see `textOfMarks`.
 *    Nameless object shows no name, so none is counted.
 */
function textsOfRow(key: string): string[] {
  if (key === KEY_ROW_EMPTY) return [nimWording(Wording.NoteListEmpty)];
  if (key === KEY_ROW_UNMATCHED) return [nimWording(Wording.NoteListUnmatched)];
  const handle = key === KEY_ROW_PENDING ? null : parseInt(key, 10);
  const is_open = handle === null || isEditing(handle);
  return [labelOfRow(handle, is_open), lineOfRow(handle, is_open)]
    .filter((text) => text.trim() !== '');
}

// **Only rows near viewport exist.** List is window over its keys: two spacers stand in.
//   for rows above and below it at heights they measured, or `PIXELS_ROW_ESTIMATE` until
//   they have, and window covers scroller's height plus `SCREENS_SLACK_WINDOW` each side.
//   Building every row, even in time-bounded slices, was 2,862 ms of list filling across 33
//   frames of 80 ms at 5,038 objects, and 45,813 elements standing after -- freeze on first
//   opening, and every write in drawer after it paid for tree that size.
//   Scroll marks window stale and frame loop settles it (`settleObjectWindow`), so cost lands
//   in `ui` phase beside rest; refresh renders at once, so caller that changed scene finds its
//   row standing before call returns.
// Keys of every row list stands for, in order, as of last refresh.
let keys_list: string[] = [];
// Height each row stands at, by key, kept across refreshes; row never yet stood has none.
const heights_row = new Map<string, number>();
// Same heights by index into `keys_list`, so walk on scroll is over numbers, not map.
let heights_list: number[] = [];
// Collapsed row's modal height: 930 of demo's 1,024 measure 61 px, and 93 wrap coefficients to
//   76. Row above viewport measured taller than this once scrolled to is held in place by
//   browser's own scroll anchoring; see `.object-spacer` in `shell.html`.
const PIXELS_ROW_ESTIMATE = 61;
// Screens of rows built beyond viewport, each side. Fling at 2,000 px/s moves 160 px in 80 ms
//   frame, and one screen is several times that.
const SCREENS_SLACK_WINDOW = 1;
// Where each standing row's key sits in `keys_list`, so measurement can patch by index.
const index_of_row = new WeakMap<Element, number>();
// Scene and session keys were last built against; unchanged means keys need no rebuilding.
let stamp_keys_list = '';
const spacer_top = document.createElement('div');
const spacer_between = document.createElement('div'); // Parts far rows from those near view.
const spacer_bottom = document.createElement('div');
for (const spacer of [spacer_top, spacer_between, spacer_bottom]) {
  spacer.className = 'object-spacer';
}
list_objects.append(spacer_top, spacer_bottom);
// Drawer's one scroller, which window below is measured against.
const scroller = document.querySelector('.drawer-scroll');
// Set by scroll and resize, cleared by render, read by frame loop.
let is_window_stale = false;
let scroll_last = 0; // Where reader left scroller, before browser moves it for change of layout.
if (scroller !== null) {
  scroller.addEventListener('scroll', () => {
    is_window_stale = true;
    scroll_last = scroller.scrollTop;
  }, { passive: true });
}
window.addEventListener('resize', () => { is_window_stale = true; });

// Heights read after layout, never inside scroll path: reading box inside scroll handler lays
//   document out inside that event, bargain `sizes.ts` states at length. Row that changes size
//   without rebuilding -- coefficient line wrapping as reader types, drawer narrowing -- reports
//   here too, which no measurement at build time would see.
const measurer_rows = typeof ResizeObserver === 'function'
  ? new ResizeObserver((entries) => {
      const held = indexHeld();
      let shift = 0;
      for (const entry of entries) {
        const node = entry.target as HTMLElement;
        const height = entry.borderBoxSize[0]?.blockSize ?? node.offsetHeight;
        if (height <= 0) continue; // Section shut reports every row at nothing.
        const key = node.dataset.key ?? '';
        heights_row.set(key, height);
        const at = index_of_row.get(node);
        if (at === undefined || keys_list[at] !== key) continue;
        if (at < held) shift += height - (heights_list[at] ?? PIXELS_ROW_ESTIMATE);
        heights_list[at] = height;
      }
      if (held >= 0 && scroller !== null) scroller.scrollTop = scroll_last + shift;
    })
  : null;

/** Find row at top of view as list takes another width, or report none where width stands.
 *
 *  Row keeps its place there while text of those above it wraps anew, as in window
 *    (`panel.nim`, `layoutRows`). Heights are still those of last width when this runs.
 */
let width_list = 0; // Width that rows were last read at; zero before first.
function indexHeld(): number {
  const width = list_objects.clientWidth;
  if (width === 0 || width === width_list || scroller === null) return -1;
  const is_first = width_list === 0;
  width_list = width;
  if (is_first) return -1;
  const above = scroller.getBoundingClientRect().top - list_objects.getBoundingClientRect().top
    - (scroller.scrollTop - scroll_last);
  let at = 0;
  let bottom = heights_list[0] ?? PIXELS_ROW_ESTIMATE;
  while (at < keys_list.length && bottom <= above) {
    at += 1;
    bottom += heights_list[at] ?? PIXELS_ROW_ESTIMATE;
  }
  return at;
}

function heightOf(key: string): number { return heights_row.get(key) ?? PIXELS_ROW_ESTIMATE; }

/** Forget rows of last scene, whose handles name other objects once another one stands. */
function forgetRows(): void {
  // Row left open would else keep height of its form, for object far down list of next scene.
  heights_row.clear();
  signatures_row.clear();
}

let is_list_shown_last = false; // Whether list stood in view at last refresh.
function refreshObjectsUI() {
  // **Closed section builds nothing, and catches up when it opens.** Count in header is.
  //   written either way -- it is one string, it is visible while section is shut, and it is
  //   only part of this reader can see from there. Same shape as pool grid's `is_pool_stale`
  //   and diagnostics tick's own `open` check; section handler is what redeems flag.
  count_objects.textContent = nimObjectsHeld();
  // These two belong to *apply* section and to button above list, not to.
  //   rows -- they are refreshed here only because every caller that changes scene
  //   already calls this. So they run whether or not rows do: gating them behind
  //   objects section left operand pickers empty for reader who had collapsed it.
  refreshOperandOptions();
  refreshPreview();
  refreshAddButton();
  refreshUndoRedoButtons();
  row_search.hidden = nimSceneCount() === 0 && !isComposing(); // Nothing to search, as in window.
  if (!isDrawerObjectsOpen()) {
    if (is_list_shown_last) forgetTyping([field_search, ...list_objects.querySelectorAll('input')]);
    is_list_shown_last = false;
    return;
  }
  // Time list as it comes into view, from here: click that opens it runs little before this.
  const is_opening = !is_list_shown_last;
  is_list_shown_last = true;
  if (is_opening) nimBeginAct(Act.List, performance.now());

  // **Keys rebuilt only when scene or session moved.** Revision moves on every edit, count on.
  //   every add and delete, and composing row is only other row there is; refresh on selection
  //   alone, which is most of them, keeps five thousand keys and their heights as they stand.
  // **Ordered by bridge, not by comparator that calls it.** `nimSceneHandlesCreated` walks by.
  //   creation ordinal, and replayed load stamps `born` in creation order, so reversing it is
  //   "most recently added first" for one pass and no comparator at all -- sorting by
  //   `nimObjectBorn` was two calls across FFI per comparison, 124,000 over 5,038 handles.
  // **Search narrows keys, and joins stamp.** Selection and row open for edit are kept.
  //   whatever query says, so reader never loses what they picked or type into; both join
  //   stamp only while something is typed, since blank query lists everything anyway.
  const query = field_search.value;
  const is_searching = nimIsSearching(query);
  const kept = is_searching && session_edit !== null && session_edit.handle !== null
    ? [session_edit.handle] : [];
  const stamp = nimSceneRevision() + ':' + nimSceneCount() + ':' + (isComposing() ? 'p' : '') +
    ':' + kept.join() + ':' + (is_searching ? nimSelectionRevision() : '') + ':' + query;
  if (stamp !== stamp_keys_list) {
    stamp_keys_list = stamp;
    // First entry counts matches, and handles shown follow it; see bridge.
    const matching = Array.from(nimSceneHandlesMatching(query, kept));
    const count_matched = matching[0] ?? 0;
    handles_shown = matching.slice(1);
    const handles = handles_shown.slice().reverse();
    keys_list = [];
    // Note heads list where nothing matched, above any picks kept, so kept rows never read as.
    //   matches.
    if (!isComposing()) {
      if (nimSceneCount() === 0) keys_list.push(KEY_ROW_EMPTY);
      else if (count_matched === 0) keys_list.push(KEY_ROW_UNMATCHED);
    }
    // Composing session heads list: it is newest thing here, and it has no.
    //   `born` reading to sort by since nothing backs it in scene yet.
    if (isComposing()) keys_list.push(KEY_ROW_PENDING);
    for (const handle of handles) keys_list.push(String(handle));
    heights_list = keys_list.map(heightOf);
    // What list stands for, for harness that cannot count rows it does not build.
    list_objects.dataset.count = String(handles.length);
    // Count and `select all` speak only while search narrows; blank query shows everything,
    //   and heading already counts that.
    const is_narrowed = is_searching && shown_search.hidden;
    shown_search.hidden = !is_searching;
    button_select_search.hidden = !is_searching;
    if (is_searching) {
      shown_search.textContent = nimShownCounted(handles_shown.length, nimSceneCount());
    }
    if (is_narrowed) revealCaret(field_search); // Text that came at once can fit wider field alone.
    writeDisabled(button_select_search, handles_shown.length === 0);
  }
  renderObjectWindow();
  if (!is_opening) return;
  list_objects.querySelectorAll('input').forEach((one) => one.dispatchEvent(new Event('afresh')));
  nimFinishAct(Act.List);
}

function revealListTop() {
  // Bring list's first row under pinned heading and search, where reader was scrolled past it.
  //   Narrowed list is shorter than one it replaced, and offset into longer one names nothing.
  if (scroller === null) return;
  const top_list = list_objects.getBoundingClientRect().top
    - scroller.getBoundingClientRect().top + scroller.scrollTop;
  const top_wanted = top_list - clearancePinned();
  if (scroller.scrollTop > top_wanted) scroller.scrollTop = Math.max(0, top_wanted);
}

function clearancePinned(): number {
  // Height pinned heading and pinned search stand at, which row scrolled to must clear.
  const heading = document.querySelector('.section[data-section="objects"] .section-header');
  return (heading === null ? 0 : heading.getBoundingClientRect().height)
    + row_search.getBoundingClientRect().height;
}

// Pin search where heading ends, measured rather than guessed: heading's height follows its font,
//   which arrives after first paint.
const heading_objects = document.querySelector('.section[data-section="objects"] .section-header');
if (heading_objects !== null) {
  const section_objects_pinned = heading_objects.parentElement;
  const pinSearch = () => {
    const height = heading_objects.getBoundingClientRect().height;
    if (height > 0) section_objects_pinned?.style.setProperty('--clearance-heading', height + 'px');
  };
  pinSearch();
  if (typeof ResizeObserver === 'function') new ResizeObserver(pinSearch).observe(heading_objects);
}

boundName(field_search); // Search finds names, so it takes as much as name does.
const button_clear_search = elementById<HTMLButtonElement>('objects-search-clear');
field_search.addEventListener('input', () => {
  button_clear_search.hidden = field_search.value === '';
  // Keep place over rows that are written anew: browser cuts scroll short while list stands empty.
  const scrolled = scroller?.scrollTop ?? 0;
  refreshObjectsUI();
  if (scroller !== null) scroller.scrollTop = scrolled;
  revealListTop();
});
button_clear_search.addEventListener('click', () => {
  // Empty field as typing would, and keep keyboard in it, so next search follows at once.
  field_search.value = '';
  field_search.dispatchEvent(new Event('input', { bubbles: true }));
  field_search.focus();
});
field_search.addEventListener('keydown', (e) => {
  // Escape clears search, and on empty field hands keyboard back to page.
  //   Handled here, since page's own escape skips any field (`keyboard.ts`).
  if (e.key !== 'Escape') return;
  e.preventDefault();
  if (field_search.value === '') { field_search.blur(); return; }
  field_search.value = '';
  field_search.dispatchEvent(new Event('input', { bubbles: true }));
});
button_select_search.addEventListener('click', () => {
  // Rows in order shown, newest first, after picks already made, so operands reader picked.
  //   stay first.
  nimSelectAddAll(handles_shown.slice().reverse());
  onSelectionChanged(null);
});

function renderObjectWindow() {
  // Rows around viewport, reconciled against rows already standing; see `keys_list`.
  is_window_stale = false;
  if (scroller === null) return;
  // Harness or reset that emptied list took spacers with it.
  if (spacer_top.parentNode !== list_objects) list_objects.prepend(spacer_top);
  if (spacer_bottom.parentNode !== list_objects) list_objects.append(spacer_bottom);

  const height_view = scroller.clientHeight;
  const top_list = list_objects.getBoundingClientRect().top
    - scroller.getBoundingClientRect().top + scroller.scrollTop;
  const from = scroller.scrollTop - top_list - height_view * SCREENS_SLACK_WINDOW;
  const until = from + height_view * (1 + 2 * SCREENS_SLACK_WINDOW);

  // Walk to window's edges. Numbers, not map: five thousand adds is microseconds.
  const count = keys_list.length;
  let row_first = 0;
  let top = 0;
  while (row_first < count && top + (heights_list[row_first] ?? PIXELS_ROW_ESTIMATE) <= from) {
    top += heights_list[row_first] ?? PIXELS_ROW_ESTIMATE;
    row_first += 1;
  }
  let row_after = row_first;
  while (row_after < count && top < until) {
    top += heights_list[row_after] ?? PIXELS_ROW_ESTIMATE;
    row_after += 1;
  }
  const runs = runsStanding({ first: row_first, after: row_after });
  const places = runs.flatMap(({ first, after }) =>
    Array.from({ length: after - first }, (_, at) => first + at));

  // Rows outside window, or for keys scene no longer has, go; signatures with them.
  //   Snapshotted, not walked live: loop below inserts into this very collection.
  const wanted = new Set(places.map((at) => keys_list[at] ?? ''));
  const standing = new Map<string, HTMLElement>();
  for (const node of Array.from(list_objects.children) as HTMLElement[]) {
    if (node.classList.contains('object-spacer')) continue;
    const key = node.dataset.key ?? '';
    if (wanted.has(key)) standing.set(key, node);
    else dropRow(node, key);
  }

  // **Reconciled against rows already standing, not rebuilt.** Two equal signatures mean.
  //   same picture, so element standing there is already right and is left alone: refresh
  //   that changes nothing writes nothing, and tap on `hide` stays immediate. Built as diff
  //   rather than by making tap-driven callers call something narrower: list of `the cheap
  //   callers` is contract thirteenth caller breaks silently.
  //   Spacer between both runs stands after first one, and goes where there is one run alone.
  const [run_first, run_second] = runs;
  if (run_second === undefined) spacer_between.remove();
  let place = 1;
  for (const at of places) {
    if (at === run_second?.first) {
      if (list_objects.children[place] !== spacer_between) {
        list_objects.insertBefore(spacer_between, list_objects.children[place] ?? null);
      }
      place += 1;
    }
    const key = keys_list[at] ?? '';
    const signature = signatureOfObjectRow(key);
    let node = standing.get(key);
    if (node === undefined || signatures_row.get(key) !== signature) {
      if (node !== undefined) dropRow(node, key);
      node = buildRowFor(key);
      node.dataset.key = key;
      signatures_row.set(key, signature);
      measurer_rows?.observe(node);
    }
    if (signature.startsWith(SIGNATURE_ROW_OPEN)) markOpenRow(node, parseInt(key, 10));
    index_of_row.set(node, at);
    node.classList.toggle('first', at === 0);
    // Already in right place is common case; otherwise this moves it there.
    if (list_objects.children[place] !== node) {
      list_objects.insertBefore(node, list_objects.children[place] ?? null);
    }
    place += 1;
  }
  const run_last = run_second ?? run_first;
  writeHeight(spacer_top, 0, run_first?.first ?? count);
  writeHeight(spacer_between, run_first?.after ?? 0, run_second?.first ?? 0);
  writeHeight(spacer_bottom, run_last?.after ?? count, count);
  restoreFocus();
  restoreMarks();
}

/** Write height of rows that spacer stands in for. */
function writeHeight(spacer: HTMLElement, first: number, after: number): void {
  let height = 0;
  for (let at = first; at < after; at += 1) height += heights_list[at] ?? PIXELS_ROW_ESTIMATE;
  const written = height + 'px';
  if (spacer.style.height !== written) spacer.style.height = written;
}

/** Name rows that stand, in one run or in two, by first one and by one after last. */
interface Run { first: number; after: number }

/** Add to rows near view row that holds keyboard, and one on either side for Tab to land in.
 *    Browser forgets focus of row that goes, and keys would then move view: window keeps it.
 */
function runsStanding(near: Run): Run[] {
  const row = document.activeElement?.closest<HTMLElement>('#objects-list [data-key]');
  const at = row ? keys_list.indexOf(row.dataset.key ?? '') : -1;
  if (at < 0) return [near];
  const held = { first: Math.max(at - 1, 0), after: Math.min(at + 2, keys_list.length) };
  if (near.after === near.first) return [held];
  if (held.after < near.first) return [held, near];
  if (near.after < held.first) return [near, held];
  return [{
    first: Math.min(held.first, near.first), after: Math.max(held.after, near.after),
  }];
}

// **Row that holds focus goes as it is built again, and browser then forgets it.** So control that
//   held focus is remembered, and takes it back once its row stands.
interface Dropped { control: HTMLElement; key: string | undefined; at: number }
let focus_dropped: Dropped | null = null;

// What pointer presses: name of object is among them, though it takes no focus.
const SELECTOR_PRESSED = 'a[href], button, input, select, .object-label';

function controlsOf(within: HTMLElement): HTMLElement[] {
  return Array.from(within.querySelectorAll<HTMLElement>(SELECTOR_PRESSED));
}

function toDropped(control: HTMLElement): Dropped {
  const row = control.closest<HTMLElement>('[data-key]');
  const at = row === null ? -1 : controlsOf(row).indexOf(control);
  return { control, key: row?.dataset.key, at };
}

function rebuilt({ control, key, at }: Dropped): HTMLElement | undefined {
  // Find control that took its place as row was built anew: button by its class, and field, which
  //   has none, by its place alone. Name follows label of object, so it finds neither.
  const row = key === undefined ? null
    : list_objects.querySelector<HTMLElement>('[data-key="' + key + '"]');
  const controls = row === null ? [] : controlsOf(row);
  if (controls[at]?.className === control.className) return controls[at];
  return controls.find((one) => one.className !== '' && one.className === control.className);
}

function restoreFocus() {
  if (focus_dropped === null || document.activeElement !== document.body) return;
  rebuilt(focus_dropped)?.focus({ preventScroll: true });
}

document.addEventListener('focusin', () => { focus_dropped = null; });
document.addEventListener('pointerdown', () => { focus_dropped = null; }, { capture: true });
document.addEventListener('keydown', (e) => {
  if (e.key !== 'Tab' || e.ctrlKey || e.altKey || e.metaKey) return;
  if (resumeLeft(e.shiftKey)) {
    e.preventDefault();
    return;
  }
  // Bring row that Tab is about to land in back, and leave move itself to browser.
  //   List is entered at its first row from search, and at its last one from heading under it.
  if (!isDrawerObjectsOpen()) return;
  const last_above = button_select_search.hidden || button_select_search.disabled
    ? field_search : button_select_search;
  const heading_below = document.querySelector('.section[data-section="view"] .section-header');
  const held = document.activeElement;
  const key = held === last_above && !e.shiftKey ? keys_list[0]
    : held === heading_below && e.shiftKey ? keys_list[keys_list.length - 1] : undefined;
  if (key !== undefined && !isRowStanding(key)) revealObjectRow(key);
}, { capture: true });

function isRowStanding(key: string): boolean {
  return list_objects.querySelector('[data-key="' + key + '"]') !== null;
}

function dropRow(node: HTMLElement, key: string) {
  const held = document.activeElement;
  if (held instanceof HTMLElement && node.contains(held)) {
    focus_dropped = toDropped(held);
  }
  measurer_rows?.unobserve(node);
  node.remove();
  signatures_row.delete(key);
}

/** Settle window frame loop found stale, and say whether it did. */
function settleObjectWindow(): boolean {
  if (!is_window_stale) return false;
  is_window_stale = false;
  if (!isDrawerObjectsOpen()) return false;
  renderObjectWindow();
  return true;
}

function revealObjectRow(key: string) {
  // Scroll list to this key's row and render window there, in one call. Offset is sum of.
  //   heights above it, estimate where row has never stood, so row lands inside window and
  //   one reading of where it actually stands corrects rest. Placed under pinned heading and
  //   search rather than at scroller's own edge, which they cover; see `.section-header` and
  //   `.objects-search`.
  if (scroller === null) return;
  const at = keys_list.indexOf(key);
  if (at < 0) return;
  let offset = 0;
  for (let i = 0; i < at; i += 1) offset += heights_list[i] ?? PIXELS_ROW_ESTIMATE;
  const clearance = clearancePinned();
  const box_scroller = scroller.getBoundingClientRect();
  const top_list = list_objects.getBoundingClientRect().top - box_scroller.top
    + scroller.scrollTop;
  scroller.scrollTop = top_list + offset - clearance;
  renderObjectWindow();
  const row = list_objects.querySelector('[data-key="' + key + '"]');
  if (row === null) return;
  scroller.scrollTop += row.getBoundingClientRect().top - box_scroller.top - clearance;
}

function isComposing() { return session_edit !== null && session_edit.handle === null; }

function isEditing(handle: number) {
  return session_edit !== null && session_edit.handle === handle;
}

function refreshAddButton() {
  // Disabled while any session is open, so starting second one cannot silently.
  //   discard first -- same treatment undo/redo get when their side is empty.
  writeDisabled(button_add, session_edit !== null || nimSceneCount() >= nimSceneCapacity());
}

function buildObjectRow(handle: number | null) {
  // `handle === null` builds composing row: same layout, but nothing backs it in.
  //   scene, so everything it displays comes from `session_edit` and buttons that act
  //   on real object (hide, delete) are left out entirely.
  const is_pending = handle === null;
  const is_open = is_pending || isEditing(handle);

  const row = document.createElement('div');
  if (!is_pending) row.dataset.handle = String(handle); // Lets caller find one row again by handle.
  row.className = 'object-row'
    + (is_pending ? ' pending-object' : '')
    + (!is_pending && handles_selection.includes(handle) ? ' selected' : '')
    + (!is_pending && !nimObjectVisible(handle) ? ' hidden-object' : '');

  const top = document.createElement('div');
  top.className = 'object-top';

  // While session is open its staged values drive row, so swatch, label and.
  //   coefficient line preview edit without scene having changed.
  const inkOf = () => (is_open ? openSession().ink : nimObjectInk(handle));
  const labelOf = () => labelOfRow(handle, is_open);

  // Selection checkbox:
  //   mirrors/toggles membership in `handles_selection`, exactly same helper
  //   long-press/click-to-select already drives -- not visibility any more.
  const check_select = document.createElement('input');
  check_select.type = 'checkbox';
  check_select.checked = !is_pending && handles_selection.includes(handle);
  check_select.disabled = is_pending; // Nothing to select until it exists.
  check_select.title = nimWording(Wording.TipRowSelect);
  if (!is_pending) check_select.addEventListener('change', () => toggleSelection(handle, null));
  top.appendChild(check_select);

  const swatch = document.createElement('span');
  swatch.className = 'swatch';
  swatch.style.background = rgbToCss(nimInkColor(inkOf()));
  top.appendChild(swatch);

  const label = document.createElement('span');
  label.className = 'object-label';
  // Checkbox is named by this very element, so its words are data to translator there too.
  label.id = 'object-label-' + (handle ?? 'new');
  check_select.setAttribute('aria-labelledby', label.id);
  label.translate = false; // Name that reader gave.
  label.textContent = labelOf();
  label.style.color = rgbToCss(nimInkColor(inkOf()));
  // Pick this one alone, or drop it where it is only pick, as desktop's name does.
  //   Checkbox before it is what keyboard reaches, and it says same thing to screen reader.
  if (!is_pending) {
    label.addEventListener('click', () => {
      if (nimIsMarked()) return; // Drag over name marks it, and picks nothing.
      const is_only = handles_selection.length === 1 && handles_selection[0] === handle;
      if (is_only) clearSelection(); else selectOnly(handle, null);
    });
  }
  top.appendChild(label);

  const toggle_edit = document.createElement('button');
  toggle_edit.className = 'button object-edit-toggle';
  toggle_edit.type = 'button';
  toggle_edit.textContent =
    nimWording(is_open ? Wording.NameRowCommit : Wording.NameRowEdit);
  toggle_edit.title = nimWording(is_open ? Wording.TipRowCommit : Wording.TipRowEdit);
  toggle_edit.addEventListener('click', () => {
    if (!is_open) { beginEditSession(handle); refreshObjectsUI(); return; }
    if (is_pending && nimSceneCount() >= nimSceneCapacity()) {
      toast(nimWording(Wording.NoteSceneFull));
      return;
    }
    if (is_pending) {
      nimAddObject(
        openSession().coefficients, openSession().label, openSession().ink, openSession().radius,
        now(),
      );
      endEditSession();
      adoptConstructionSelection();
      toast(nimAddedMessage(label.textContent ?? ''));
    } else {
      nimCommitObject(
        handle, openSession().coefficients, openSession().label, openSession().ink,
        openSession().radius,
      );
      endEditSession();
      toast(nimSavedMessage(label.textContent ?? ''));
    }
    refreshObjectsUI();
    refreshUndoRedoButtons();
  });
  top.appendChild(toggle_edit);
  // Name controls of row by its object, since ear meets each one apart from its row.
  //   Reader can type another label while row is open, so each names itself again on that.
  const namers: (() => void)[] = [
    () => {
      toggle_edit.ariaLabel =
        nimActSaid(is_open ? Wording.NameRowCommit : Wording.NameRowEdit, labelOf());
    },
  ];

  if (is_open) {
    // Abandon: composing row vanishes with nothing added, editing row reverts. In.
    //   both cases scene was never touched, so this only has to drop session.
    const cancel = document.createElement('button');
    cancel.className = 'button object-edit-cancel';
    cancel.type = 'button';
    cancel.textContent = nimWording(Wording.NameRowDiscard);
    cancel.title = nimWording(is_pending ? Wording.TipRowDiscardNew : Wording.TipRowDiscardEdit);
    cancel.addEventListener('click', () => {
      endEditSession();
      refreshObjectsUI();
    });
    top.appendChild(cancel);
    namers.push(() => { cancel.ariaLabel = nimActSaid(Wording.SayRowDiscard, labelOf()); });
  }

  if (!is_open) {
    // Hide/show and delete act on object as scene holds it, which is exactly what.
    //   open session is staging replacement for -- offering them mid-edit invites
    //   acting on one version while looking at another. Composing row has no object at
    //   all yet, so both are left out rather than shown disabled either way.
    const visibility = document.createElement('button');
    visibility.className = 'button object-visibility';
    visibility.type = 'button';
    const nameVisibility = (is_visible: boolean): void => {
      const key = visibilityLabel(is_visible, Wording.NameRowHide, Wording.NameRowShow);
      visibility.textContent = nimWording(key);
      visibility.ariaLabel = nimActSaid(key, labelOf());
    };
    nameVisibility(nimObjectVisible(handle));
    visibility.title = nimWording(Wording.TipRowVisible);
    visibility.addEventListener('click', () => {
      const was_visible = nimObjectVisible(handle);
      nimSetVisible(handle, !was_visible);
      nameVisibility(!was_visible); // Local flip, no full rebuild.
      row.classList.toggle('hidden-object', was_visible);
      // Say what row now draws, so undo finds it changed and draws it again.
      signatures_row.set(String(handle), signatureOfObjectRow(String(handle)));
      relabelSelectionMenu();
      refreshUndoRedoButtons();
    });
    top.appendChild(visibility);

    const act_delete = document.createElement('button');
    act_delete.className = 'button object-delete';
    act_delete.type = 'button';
    act_delete.textContent = nimWording(Wording.NameRowDelete);
    act_delete.title = nimWording(Wording.TipRowDelete);
    act_delete.addEventListener('click', () => {
      nimRemoveObject(handle); // Drops handle from selection itself, so stale pick
        // cannot linger and read as "selected" once future add reuses freed handle.
      if (isEditing(handle)) endEditSession(); // Its session has nothing left to commit to.
      // Shut menu's picker where one of its operands went, as window does.
      if (handles_selection.includes(handle)) closeSelectionMenuOperation();
      toast(nimDeletedMessageLabel(label.textContent ?? ''));
      refreshSelectionSnapshot();
      relabelSelectionMenu();
      refreshObjectsUI();
    });
    top.appendChild(act_delete);
    act_delete.ariaLabel = nimActSaid(Wording.NameRowDelete, labelOf());
  }
  const nameRow = (): void => namers.forEach((name) => name());
  nameRow();

  row.appendChild(top);

  const line_coefficient = document.createElement('div');
  line_coefficient.className = 'object-coefficient';
  const describeStaged = () => lineOfRow(handle, is_open);
  line_coefficient.textContent = describeStaged();
  row.appendChild(line_coefficient);

  // **Built only for row that is open, which is at most one of them.** Everything.
  //   below is edit form, and closed row used to build whole of it -- label
  //   field, ink picker with option per choosable handle, and grid with input per
  //   basis element -- and then let CSS hide it. Measured on 1,024-object demo that was
  //   **76 elements per collapsed row and 80,325 on page**, against 843 on opening
  //   scene; one rebuild of list cost 570 ms of JavaScript and 164 ms of layout, so
  //   tap on `hide` froze page for three quarters of second. It also meant
  //   `nimObjectCoefficients` call across FFI for every row of every rebuild, to fill
  //   inputs nobody could see.
  //   Nothing was reachable in there anyway: every field writes into `session_edit`, which
  //   is null unless session is open, so hidden form could only have thrown.
  if (is_open) {
    const box_edit = document.createElement('div');
    box_edit.className = 'object-edit' + (is_open ? ' open' : '');

    const field_label = document.createElement('div');
    field_label.className = 'field';
    field_label.appendChild(labelElement(Wording.NameRowLabel));
    // Write every field below into session, never scene.
    //   Row's own swatch, label and coefficient line preview change, preview previews
    //   geometry, and only `save` above reaches `SCENE_PAGE`.
    const input_label = document.createElement('input');
    input_label.type = 'text';
    input_label.ariaLabel = nimWording(Wording.NameRowLabel);
    input_label.value = labelOf();
    // Name is no prose, so browser marks, completes and capitalises none of it, as window does not.
    input_label.spellcheck = false;
    input_label.autocomplete = 'off';
    input_label.autocapitalize = 'off';
    boundName(input_label);
    input_label.addEventListener('input', () => {
      openSession().label = input_label.value;
      rewriteText(label, input_label.value);
      nameRow();
    });
    field_label.appendChild(input_label);
    box_edit.appendChild(field_label);

    const field_ink = document.createElement('div');
    field_ink.className = 'field';
    field_ink.appendChild(labelElement(Wording.NameRowInk));
    const picker_ink = document.createElement('select');
    picker_ink.ariaLabel = nimWording(Wording.NameRowInk);
    // Only categorical inks are offerable; `nimInkIndicesChoosable` decides which those.
    //   are, so no palette rule lives out here. Its entries stay whole-palette ordinals,
    //   same ones `nimObjectInk` reports and `nimInkName`/`nimInkColor` accept.
    for (const ink of nimInkIndicesChoosable()) {
      const option = document.createElement('option');
      option.value = String(ink);
      option.textContent = nimInkName(ink);
      picker_ink.appendChild(option);
    }
    picker_ink.value = String(inkOf());
    picker_ink.addEventListener('change', () => {
      openSession().ink = parseInt(picker_ink.value, 10);
      const rgb = nimInkColor(openSession().ink);
      swatch.style.background = rgbToCss(rgb);
      label.style.color = rgbToCss(rgb);
    });
    field_ink.appendChild(picker_ink);
    box_edit.appendChild(field_ink);

    // Size reads for point alone; line and plane take theirs from camera and horizon.
    //   World units, so what is typed shrinks with distance like everything else drawn
    //   at position. Held inside what object takes, by same rule as window's own field;
    //   field left empty keeps size it held, as typed entry of window does.
    const field_radius = document.createElement('div');
    field_radius.className = 'field';
    field_radius.appendChild(labelElement(Wording.NameRowSize));
    const input_radius = document.createElement('input');
    input_radius.type = 'number';
    input_radius.ariaLabel = nimWording(Wording.NameRowSize);
    // Browser counts steps from `min`, so least size, 1e-9, would part each step from tenths.
    input_radius.min = '0';
    input_radius.step = String(nimStepCoefficient());
    input_radius.value = nimFormatNumber(openSession().radius);
    input_radius.title = nimWording(Wording.TipRowRadius);
    followNumber(input_radius, () => openSession().radius, (typed) => {
      openSession().radius = nimRadiusHeld(typed);
      // Preview shows staged size too, not just staged place.
      nimSetPreviewStaged(openSession().coefficients, openSession().radius);
    }, true);
    field_radius.appendChild(input_radius);
    box_edit.appendChild(field_radius);

    // Head of grid, as window has it; note under it says what window keeps behind its mark.
    const field_coefficients = document.createElement('div');
    field_coefficients.className = 'field';
    field_coefficients.style.marginBottom = '0';
    field_coefficients.appendChild(labelElement(Wording.NameRowCoefficients));
    box_edit.appendChild(field_coefficients);

    const note_coefficient = document.createElement('div');
    note_coefficient.className = 'help-text';
    note_coefficient.style.margin = '0 0 6px';
    note_coefficient.textContent = nimWording(
      is_pending ? Wording.NoteCoefficientsNew : Wording.NoteCoefficientsEdit,
    );
    box_edit.appendChild(note_coefficient);

    const grid = document.createElement('div');
    grid.className = 'coefficient-grid';
    grid.ariaLabel = nimWording(Wording.NameRowCoefficients);
    grid.ariaDescription = note_coefficient.textContent;
    // `nimFormatNumber`, not `toFixed` here: how many digits coefficient is worth.
    //   is decision about this project's numbers, and desktop's own cells make it
    //   same way.
    const inputs_coefficient = buildGradedCoefficientGrid(
      grid,
      (b) =>
        nimFormatNumber(is_open
          ? openSession().coefficients[b] ?? 0
          : nimObjectCoefficients(handle)[b] ?? 0),
    );
    inputs_coefficient.forEach((input, b) => {
      // Live, so preview tracks each key rather than waits for field to be left.
      followNumber(input, () => openSession().coefficients[b] ?? 0, (typed) => {
        openSession().coefficients[b] = typed;
        nimSetPreviewStaged(openSession().coefficients, openSession().radius);
        rewriteText(line_coefficient, describeStaged());
      }, true);
    });
    box_edit.appendChild(grid);

    row.appendChild(box_edit);
  }
  return row;
}

// Set here rather than in markup: shown text has one home, and attribute in
//   `shell.html` could only hold second copy of it.
elementById('button-save-scene').title = nimWording(Wording.TipMenuSaveScene);
elementById('button-load-scene').title = nimWording(Wording.TipMenuLoadScene);
// Picker offers each extension scene is read under, and zip host's save wraps it in.
elementById<HTMLInputElement>('file-load-scene').accept = nimSceneExtensionsRead() + ',.zip';
elementById('button-save-scene').addEventListener('click', saveScene);
elementById('button-load-scene').addEventListener('click', () => {
  elementById('file-load-scene').click();
});
elementById<HTMLInputElement>('file-load-scene').addEventListener('change', (e) => {
  const input = e.currentTarget as HTMLInputElement;
  const file = input.files?.[0];
  if (file) loadSceneFile(file, e.timeStamp);
  input.value = '';
});

// Drawer, its collapsible sections, help and undo controls; not Nim because these reach browser
//   APIs Nim's JS backend does not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Drawer + collapsible sections                                          */
/* ---------------------------------------------------------------------- */

// Every transition in stylesheet runs to these, so browser eases over same.
//   duration and curve appear animation does -- `nimAnimationMilliseconds` is
//   `mesh.ANIMATION_MILLISECONDS`, and bezier is easeOutCubic written for CSS.
document.documentElement.style.setProperty('--anim', nimAnimationMilliseconds() + 'ms');
document.documentElement.style.setProperty('--ease', 'cubic-bezier(0.3333333, 1, 0.6666667, 1)');

// Host opens link outside its own page. Copy opened from file would move away itself, and give up
//   scene for it, so there link takes tab of its own.
const links_path = document.querySelectorAll<HTMLAnchorElement>('.path a');
if (links_path.length === 0) throw new Error('Missing path above name.');
if (HOST_CLAUDE === undefined) links_path.forEach((link) => { link.target = '_blank'; });

const drawer = elementById('drawer');
const row_chip_found = document.querySelector('.chip-row');
if (row_chip_found === null) throw new Error('Missing chip row.');
const row_chip: Element = row_chip_found;
const button_drawer = elementById('button-drawer');

function showDrawer(is_shown: boolean) {
  drawer.classList.toggle('open', is_shown);
  button_drawer.classList.toggle('on', is_shown);
  sayOpen(button_drawer, is_shown);
}
button_drawer.addEventListener('click', () => {
  showDrawer(!drawer.classList.contains('open'));
  // Everything inside it that skips its work while out of sight catches up now:
  //   rows, operand pickers.
  //   Both are no-ops when their own section is still collapsed.
  refreshObjectsUI();
});

// Top menu: one popover holding every top-bar action (undo/redo, axes/grid, save/load
//   scene, save PNG/load demo).
//   Each button inside keeps its own #id-based wiring below; this only owns popover's own
//   open/close.
const menu_top = elementById('top-menu');
const button_menu = elementById('button-menu');

function showMenuTop(is_shown: boolean) {
  menu_top.classList.toggle('show', is_shown);
  button_menu.classList.toggle('on', is_shown);
  sayOpen(button_menu, is_shown);
}
button_menu.addEventListener('click', () => showMenuTop(!menu_top.classList.contains('show')));

// **Axes and grid ride in chip row where it fits them, and in menu where it does not.**
//   Row carries six controls. Below width that core gives, it wraps, and menu button would stand
//   alone on second line. So toggles leave it: they are what reader reaches for least often of
//   six.
//   Moved, never copied. Second pair of buttons in menu would be second `on` state to keep in
//   step with scene's own, and first refresh that wrote one and not other would be wrong in
//   way nothing reports. One node, one id, one handler, two homes.
//   Bound is `look.WIDTH_VIEW_SWITCHES`, which window reads too, and `driveChipRowFits` sweeps
//   either side of it.
const PIXELS_ROW_TOGGLES_LEAST = nimWidthRowToggles();
const fits_toggles = window.matchMedia(`(min-width: ${PIXELS_ROW_TOGGLES_LEAST}px)`);
const group_toggles = document.querySelector('.toggles');
const home_menu_toggles = document.getElementById('top-menu-show');

function settleToggles(): void {
  if (group_toggles === null || home_menu_toggles === null) return;
  if (fits_toggles.matches) {
    // Back to its own place in row, ahead of menu chip it sits left of.
    button_menu.parentElement?.insertBefore(group_toggles, button_menu);
    home_menu_toggles.hidden = true;
  } else {
    home_menu_toggles.appendChild(group_toggles);
    home_menu_toggles.hidden = false;
  }
}
settleToggles();
fits_toggles.addEventListener('change', settleToggles);

// Tell style sheet how tall row of chips stands, since its words may wrap it onto second line.
//   Menu, toast and drawer stand under it by that height, and would cover menu button by any
//   height written down.
if (typeof ResizeObserver === 'function') {
  new ResizeObserver(() => {
    document.documentElement.style.setProperty(
      '--height-chips', row_chip.getBoundingClientRect().height + 'px');
  }).observe(row_chip);
}

function showSection(section: Element, is_shown: boolean) {
  section.classList.toggle('open', is_shown);
  const header = section.querySelector('.section-header');
  if (header === null) throw new Error('Section carries no header.');
  sayOpen(header, is_shown);
}
document.querySelectorAll('.section').forEach((section) => {
  section.querySelector('.section-header')?.addEventListener('click', () => {
    showSection(section, !section.classList.contains('open'));
    // Let list, operand pickers and preview catch up on what they skipped while out of view.
    //   Preview lives exactly as long as its section is on screen, so opening one starts it
    //   and collapsing one ends it.
    //   Asked of every section rather than only those: check reads section's own class either
    //   way, and handler that knew which section it was would be second place to keep in step.
    refreshObjectsUI();
  });
});
elementById('toggle-axes').title = nimWording(Wording.TipChipAxes);
elementById('toggle-grid').title = nimWording(Wording.TipChipGrid);
elementById('toggle-axes').addEventListener('click', (e) => {
  is_axes_shown = !is_axes_shown;
  turnSwitch(e.currentTarget as HTMLElement, is_axes_shown);
});
elementById('toggle-grid').addEventListener('click', (e) => {
  is_grid_shown = !is_grid_shown;
  turnSwitch(e.currentTarget as HTMLElement, is_grid_shown);
});
/* ---------------------------------------------------------------------- */
/* Help: ? button says it whenever asked.                                 */
/* ---------------------------------------------------------------------- */

// Pill naming few gestures used to greet every load and leave on reader's first.
//   action. Panel below outgrew it -- it lists every path and every operation, on
//   demand and for as long as reader wants -- and page that explains itself when
//   asked does not need to explain itself unasked. Five gestures that dismissed
//   pill now dismiss nothing, which is why no call replaced them.

// Built from `help.LUT_ENTRIES_BY_LANGUAGE` across bridge, so this panel and desktop's.
//   own say same thing by construction. Four strings per entry; see nimHelpEntries.
//   One tab per path, because reader opens this in middle of one way of working and
//   only that way's rows are any use to them right then. Tab row belongs to is
//   core's answer -- first of its four strings -- so this builds strip out of
//   paths it actually sees rather than naming them here and drifting from table.
const button_help = elementById('button-help');
const panel_help = elementById('help-panel');
const strip_help = elementById('help-tabs');
const rows_help = elementById('help-rows');
const note_help = elementById('help-description');
const descriptions_help = new Map();
function buildHelp() {
  // What each tab is about, in one sentence, keyed by very title rows are grouped.
  //   by -- so two exports join on string rather than on matching order.
  const described = nimHelpDescriptions();
  for (let i = 0; i + 1 < described.length; i += 2) {
    descriptions_help.set(described[i] ?? '', described[i + 1] ?? '');
  }
  const flat = nimHelpEntries();
  const paths: string[] = [];
  for (let i = 0; i + 3 < flat.length; i += 4) {
    const path = flat[i] ?? '';
    const action = flat[i + 1] ?? '';
    const outcome = flat[i + 2] ?? '';
    const touch = flat[i + 3] ?? '';
    if (!paths.includes(path)) paths.push(path);
    const row = document.createElement('div');
    row.className = 'help-row';
    row.dataset.path = path;
    const cell_action = document.createElement('div');
    cell_action.className = 'help-action';
    cell_action.textContent = action;
    if (touch) {
      const mark = document.createElement('span');
      mark.className = 'help-touch';
      mark.textContent = nimWording(Wording.NameHelpTouch);
      cell_action.appendChild(mark);
    }
    const cell_outcome = document.createElement('div');
    cell_outcome.className = 'help-outcome';
    cell_outcome.textContent = outcome;
    row.appendChild(cell_action);
    row.appendChild(cell_outcome);
    rows_help.appendChild(row);
  }
  for (const path of paths) {
    const tab = document.createElement('button');
    tab.type = 'button';
    tab.className = 'help-tab';
    tab.dataset.path = path;
    tab.textContent = path;
    tab.ariaLabel = path; // Style sheet writes it in capitals, which ear would hear spelled.
    tab.setAttribute('role', 'tab');
    tab.addEventListener('click', () => showHelpPath(path));
    strip_help.appendChild(tab);
  }
  showHelpPath(paths[0] ?? '');
}

function showHelpPath(path: string) {
  // Every row stays in DOM and is hidden by attribute rather than rebuilt per tab:
  //   table never changes at runtime, so rebuilding would be work to no end, and
  //   test can count what each tab holds without switching to it.
  for (const tab of Array.from(strip_help.children) as HTMLElement[]) {
    const is_open = tab.dataset['path'] === path;
    tab.classList.toggle('on', is_open);
    tab.setAttribute('aria-selected', is_open ? 'true' : 'false');
  }
  for (const row of Array.from(rows_help.children) as HTMLElement[]) {
    row.hidden = row.dataset['path'] !== path;
  }
  // Swapped with tab rather than one note per tab hidden alongside its rows: there is.
  //   only ever one showing, so one element that changes text cannot go stale.
  note_help.textContent = descriptions_help.get(path) || '';
  rows_help.scrollTop = 0; // Tab always opens at its own first row.
}
buildHelp();

elementById('help-close').addEventListener('click', () => showHelp(false));

function showHelp(is_shown: boolean) {
  panel_help.classList.toggle('show', is_shown);
  sayOpen(button_help, is_shown);
}
button_help.addEventListener('click', (e) => {
  e.stopPropagation();
  showHelp(!panel_help.classList.contains('show'));
});

/* ---------------------------------------------------------------------- */
/* Undo/redo: scene-content edits only, mirrors panel.layoutPanel's    */
/* own undo/redo buttons exactly -- see `history.nim` for what is and is   */
/* not on this timeline. Step carries view its edit was made from,         */
/* so camera moves under these too; orbit alone is not step.               */
/* ---------------------------------------------------------------------- */

const button_add = elementById<HTMLButtonElement>('button-add');
const button_undo = elementById<HTMLButtonElement>('button-undo');
const button_redo = elementById<HTMLButtonElement>('button-redo');
button_add.title = nimWording(Wording.TipChipAdd);
button_undo.title = nimWording(Wording.TipChipUndo);
button_redo.title = nimWording(Wording.TipChipRedo);

function openApplyPickerOnOperands(position_local: PointLocal | null) {
  // Where drag menu's `more…` lands: `nimEndDrag` has already selected both operands.
  //   in order they were dragged, so this only has to open picker that reads that
  //   selection. Refusing to open it would make `more…` dead end, which is exactly what
  //   it exists to stop gesture being.
  //   **Hover menu's picker, not drawer's apply section.** `more…` is fifth
  //   choice on wheel that opened under cursor, and sending it to panel down
  //   side of screen threw hand across viewport and buried two objects it
  //   had just named under list of every other control. Picker lands where wheel
  //   was, already open, already holding last operation of that arity.
  refreshSelectionSnapshot();
  refreshObjectsUI();
  refreshSelectionMenu(position_local);
  if (menu_selection_apply.style.display !== 'none') openSelectionMenuOperation();
}

function openObjectsSection() {
  // Bring drawer and Objects section open, and rows current -- shared by every control that.
  //   lands reader in list: `add`, selection menu's `edit`, and `/` to search.
  const section_objects = document.querySelector('.section[data-section="objects"]');
  if (section_objects === null) throw new Error('Missing objects section.');
  showSection(section_objects, true);
  showDrawer(true);
  refreshObjectsUI();
}

function openPanelTo(handle: number | null) {
  // Open edit session on `handle` (or composing one where null) and bring drawer.
  //   and Objects section far enough open to see it -- shared by top bar's `add`
  //   and selection menu's `edit`, which differ only in what they open onto.
  beginEditSession(handle);
  openObjectsSection();
  // Row stands before refresh above returns, wherever in list it is; see `revealObjectRow`.
  revealObjectRow(handle === null ? KEY_ROW_PENDING : String(handle));
}

function focusObjectsSearch() {
  // Open list and hand caret to its search, text selected so typing replaces it.
  //   `focus` scrolls field into view itself; it is pinned under heading once list moves.
  openObjectsSection();
  field_search.focus();
  field_search.select();
}

button_add.addEventListener('click', () => {
  // Compose new object as row in Objects list rather than in section of its.
  //   own: adding and editing stage same four things through same interface, so
  //   there is one grid and one preview instead of two of each.
  openPanelTo(null);
});

// One function for buttons and for keys that do same thing; mirrors `panel.stepHistory`.
//   Rejected: keys through `button.click()`, which ties them to button's `disabled`,
//   refreshed on low-cadence UI tick, so key pressed in frames after edit did nothing.
//   Restored snapshot's handle numbers need not match, so open session has nothing
//   trustworthy left to commit against and is dropped.
// Timed as act from press, which each caller hands on; see `timings.Act`.
function stepHistory(is_undo: boolean, ms_from = performance.now()) {
  nimBeginAct(Act.Undo, ms_from);
  if (is_undo ? nimUndo() : nimRedo()) {
    endEditSession();
    adoptConstructionSelection();
    refreshObjectsUI();
  } else {
    toast(nimWording(is_undo ? Wording.NoteUndoEnd : Wording.NoteRedoEnd));
  }
  refreshUndoRedoButtons();
  nimFinishAct(Act.Undo);
}

button_undo.addEventListener('click', (e) => stepHistory(true, e.timeStamp));
button_redo.addEventListener('click', (e) => stepHistory(false, e.timeStamp));

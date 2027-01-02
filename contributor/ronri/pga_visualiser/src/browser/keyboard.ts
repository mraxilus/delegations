// Keyboard shortcuts, over document key events; not Nim because these reach browser APIs Nim's JS
//   backend does not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Keyboard. Undo and redo were reachable only by pressing their buttons,  */
/*   and drag once begun had no way out at all, though `cancelDrag` has    */
/*   existed and been tested throughout. Nothing new happens here: these   */
/*   are second ways to reach what buttons already do.                     */
/* ---------------------------------------------------------------------- */

// Value that field holding keyboard had as it took it, or as it last committed one.
let value_field_entered = '';
document.addEventListener('focusin', keepFieldEntered);
document.addEventListener('change', keepFieldEntered);
function keepFieldEntered(e: Event) {
  if (e.target instanceof HTMLInputElement) value_field_entered = e.target.value;
}

function leaveField(field: HTMLInputElement) {
  // Give field its value back and let go of it, as window's own fields answer escape.
  //   Field hears it as typing, so whatever followed each keystroke follows this too.
  if (field.value !== value_field_entered) {
    field.value = value_field_entered;
    field.dispatchEvent(new Event('input', { bubbles: true }));
  }
  field.blur();
  keepLeft(field);
}

// Hand keys back to view once pointer has pressed control, as window does.
//   Browser leaves focus on pressed button, which would hold every key of view from there on.
//     Tab still sets out from that button (`resumeLeft`).
//   Done as button of mouse goes up, wherever it does, so control that Tab reached keeps focus.
//   Field keeps focus too, to be typed into, and list until choice in it is made.
let is_pointed = false; // Whether pointer, not key, touched page last.
window.addEventListener('pointerdown', () => { is_pointed = true; }, { capture: true });
window.addEventListener('keydown', () => { is_pointed = false; }, { capture: true });
window.addEventListener('mouseup', () => {
  const pressed = document.activeElement;
  if (!(pressed instanceof HTMLElement)) return;
  if (!pressed.matches('input:not([type="checkbox"]), select')) pressed.blur();
}, { capture: true });
document.addEventListener('change', (e) => {
  if (is_pointed && e.target instanceof HTMLSelectElement) e.target.blur();
});

// **Press inside marked text marks anew from there at once**, as in window.
//   Browser would hold marks until button lifts, and carry text where reader holds still first.
//   Field that lost keyboard keeps marks that nothing shows, and it would carry those too.
//     Any button drops those, and right and middle ones keep marks of field that has keyboard.
//   Second press at one place marks word, and third one all, so both keep what first one left.
document.addEventListener('mousedown', (e) => {
  if (e.button === 0 ? e.detail !== 1 || e.shiftKey : e.target === document.activeElement) return;
  if (e.target instanceof HTMLInputElement) getSelection()?.removeAllRanges();
});

// Refuse pan that middle button starts on Windows, since window has none and wheel scrolls.
//   On Linux that button pastes what was marked last, and window does so too.
const IS_WINDOWS = navigator.userAgent.includes('Windows');
document.addEventListener('mousedown', (e) => {
  if (e.button === 1 && IS_WINDOWS) e.preventDefault();
});

// **Tab goes on from pressed control, or from where it stood.** Browser would set out from inside
//   it, so Tab with shift would land on it again, and from start of row that its press built anew.
//   Window goes on from nearest control before it that still stands, and back from nearest one
//   after it (`placeLeft` of its shim). So page gives that one focus, and browser moves on from it.
//   Kept as pointer goes down, since drag and choice off list end in no click.
let controls_left: Dropped[] = []; // Every control as press found it, in order that Tab walks.
let index_left = 0; // Which of them was pressed.
let is_beside = false; // Whether last press fell beside each control, and beside view.
let is_view_left = false; // Whether view was left last, in place of control.
let is_passed = false; // Whether control takes focus only for Tab to set out from it.

function keepLeft(target: EventTarget | null) {
  // Press beside controls leaves place of Tab where it was, as in window.
  //   Browser would set out from text that was pressed, or from start of what scrolls.
  const pressed = target instanceof Element
    ? target.closest<HTMLElement>(SELECTOR_PRESSED) : null;
  is_beside = pressed === null && target !== canvas;
  if (is_beside) return;
  is_view_left = pressed === null;
  const controls = pressed === null ? [] : controlsOf(document.body);
  index_left = pressed === null ? 0 : controls.indexOf(pressed);
  controls_left = controls.map(toDropped);
}

function resumeLeft(is_back: boolean): boolean {
  // Set out from control that was left, and tell whether Tab has landed already.
  // Bring row of that control back first, since list drops rows out of view.
  const key = focus_dropped !== null ? focus_dropped.key : controls_left[index_left]?.key;
  if (key !== undefined && isDrawerObjectsOpen() && !isRowStanding(key)) revealObjectRow(key);
  if (document.activeElement !== document.body) return false;
  // Pressed one comes first, then nearest one on either side; what takes no focus is passed by.
  const among = is_back
    ? controls_left.slice(index_left) : controls_left.slice(0, index_left + 1).reverse();
  for (const left of among) {
    const control = left.control.isConnected ? left.control : rebuilt(left);
    is_passed = true;
    control?.focus({ preventScroll: true });
    is_passed = false;
    if (control === undefined || document.activeElement !== control) continue;
    controls_left = []; // Used up: from here browser knows where it is.
    return false;
  }
  // View stands before every control, and browser moves on from it likewise.
  if (is_view_left) {
    canvas.focus({ preventScroll: true });
    return false;
  }
  // Nothing was left, so take first stop, or last one, where browser would go by press alone.
  if (!is_beside) return false;
  const stops = is_back ? controlsOf(document.body).reverse() : [canvas];
  for (const stop of stops) {
    stop.focus();
    if (document.activeElement === stop) return true;
  }
  return false;
}

window.addEventListener('pointerdown', (e) => { keepLeft(e.target); }, { capture: true });
window.addEventListener('click', (e) => {
  // Click that key makes counts none, and script's own is no press: `load scene` makes one.
  if (e.detail === 0 && e.isTrusted) keepLeft(e.target);
}, { capture: true });
document.addEventListener('focusin', (e) => {
  if (e.target !== controls_left[index_left]?.control) controls_left = [];
  is_beside = false;
  is_view_left = e.target === canvas;
});
// Keep control, or view, that press beside it takes focus from; press on another is kept already.
document.addEventListener('focusout', (e) => {
  if (is_beside && e.relatedTarget === null) keepLeft(e.target);
});

// Tell whether view answers its keys: Tab brought focus there, or no control holds any.
function isViewKeyed(): boolean {
  return document.activeElement === canvas || document.activeElement === document.body;
}

document.addEventListener('keydown', (e) => {
  // Save view as window does, and keep browser from saving page itself, whatever holds keyboard.
  //   Field that is typed into takes no save, on both; key held down saves once.
  if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 's') {
    e.preventDefault();
    const is_typed = e.target instanceof HTMLInputElement && e.target.type !== 'checkbox';
    if (!is_typed && !e.repeat) askImage();
    return;
  }
  // Mark each text of panels outside field, as window does; browser would take in what hides too.
  if ((e.ctrlKey || e.metaKey) && !e.shiftKey && !e.altKey && e.key.toLowerCase() === 'a') {
    if (e.target instanceof HTMLInputElement && e.target.type !== 'checkbox') return;
    e.preventDefault();
    markAll();
    return;
  }
  // Typing in field is not shortcut: coefficient or label is edited with very.
  //   keys these bind, and ctrl+z inside input already means browser's own undo.
  //   Escape alone is answered there. Search field answers its own first (`objects_section.ts`).
  //   Box of row takes no text, so every shortcut holds there as on button.
  if (e.target instanceof HTMLInputElement && e.target.type !== 'checkbox') {
    if (e.key === 'Escape' && !e.defaultPrevented) leaveField(e.target);
    return;
  }

  if (e.key === 'Escape') {
    // Shed one thing for each press, first of what stands in `interaction.BackOut`'s order,
    //   which desktop's `handleEvent` asks too.
    switch (nimBackOut(
      panel_help.classList.contains('show'), menu_top.classList.contains('show'),
      session_edit !== null, isSelectionMenuShown(),
    )) {
      case BackOut.Help: showHelp(false); break;
      case BackOut.MenuTop: showMenuTop(false); break;
      case BackOut.Gesture:
        if (nimDragActive()) { nimCancelDrag(); toast(nimWording(Wording.NoteCancelled)); }
        nimCancelHold();
        break;
      case BackOut.Edit: endEditSession(); refreshObjectsUI(); break;
      case BackOut.MenuSelection: hideSelectionMenu(); break;
      case BackOut.Selection: clearSelection(); break;
    }
    return;
  }

  // `/` searches objects list from anywhere, as it searches on most pages that have search.
  //   Panel accelerator rather than view key, so it sits beside ctrl+z rather than in
  //   `interaction.Key`, though its help row is `help`'s. `e.key` rather than `e.code`,
  //   since it names character printed, which is what reader looks for.
  if (e.key === '/' && !(e.ctrlKey || e.metaKey || e.altKey)) {
    e.preventDefault();
    focusObjectsSearch();
    return;
  }

  // 3D view answers its own keys unless control or field holds focus.
  //   It is ordinary tab stop too (see its `tabindex` in markup), so reader tabs into it,
  //   drives it, and tabs onward. Tab itself is never intercepted: rebinding it inside
  //   canvas is tempting design and risks keyboard trap, which WCAG 2.1.2 rules
  //   out at same level 2.1.1 asks for this in first place.
  //   Which key does what is `interaction.actionFor`'s to say; only DOM's own naming
  //   of keys is translated across, exactly as SDL scancodes are on desktop side.
  //   Control's own press carries modifier it is, and alone it descends, as desktop's does.
  //     Not while text is marked: control then opens `ctrl+c`, and view would sink at each copy.
  const is_control_own = e.code === 'ControlLeft' || e.code === 'ControlRight';
  if (isViewKeyed() && !(is_control_own && nimIsMarked()) &&
      !((e.ctrlKey && !is_control_own) || e.metaKey || e.altKey)) {
    // `e.code`, physical key, which is what desktop's scancodes name -- see.
    //   `bridge.keyFor`. Key that moves view is held from here until its
    //   `keyup` below; key that acts does so on this press.
    if (nimKeyBound(e.code)) {
      e.preventDefault(); // Arrows would otherwise scroll page under canvas.
      const handle = nimKeyDown(e.code, canvas.clientWidth, canvas.clientHeight);
      if (handle >= 0) {
        // Shift adds rather than replaces, exactly as shift-click does -- one thing.
        //   shift state means that shared binding table cannot answer alone.
        if (e.shiftKey) toggleSelection(handle, null); else selectOnly(handle, null);
      }
      return;
    }
  }

  // Ctrl on every platform, and cmd as well on macOS, where ctrl+z is not what reader.
  //   with muscle memory presses.
  if (!(e.ctrlKey || e.metaKey)) return;
  const key = e.key.toLowerCase();
  if (key === 'z' && !e.shiftKey) {
    e.preventDefault();
    stepHistory(true, e.timeStamp);
  } else if ((key === 'z' && e.shiftKey) || key === 'y') {
    e.preventDefault();
    stepHistory(false, e.timeStamp);
  }
});

// Let go of every held key whenever its release could go missing.
//   Key can only stop moving camera if its release is seen, and there are three ways
//   for one to go missing: release lands while another element has focus, window loses
//   focus entirely, or tab is hidden.
//   Control or field that takes focus lets go of everything, and so do other two.
document.addEventListener('keyup', (e) => {
  nimKeyUp(e.code);
});
window.addEventListener('blur', () => { nimReleaseKeysAll(); nimSetCameraDragging(false); });
document.addEventListener('focusin', (e) => { if (e.target !== canvas) nimReleaseKeysAll(); });
document.addEventListener('visibilitychange', () => {
  if (document.hidden) { nimReleaseKeysAll(); nimSetCameraDragging(false); }
});

// Write `disabled` only where it moved.
//   Compared first, so button whose state stands costs its tick one property read and
//   no attribute write.
function writeDisabled(button: HTMLButtonElement, is_disabled: boolean) {
  if (button.disabled !== is_disabled) button.disabled = is_disabled;
}

function refreshUndoRedoButtons() {
  // Dimmed/disabled (via shared .button:disabled rule) whenever there's nothing on.
  //   that side of timeline to move to -- checked after every history-touching
  //   action below, plus once per low-cadence UI tick to catch every other path
  //   (add, apply, delete, load demo, scene load/clear) without hooking each one.
  writeDisabled(button_undo, !nimCanUndo());
  writeDisabled(button_redo, !nimCanRedo());
}

// Document and host lookup, and typed element handles; not Nim because these reach browser APIs
//   Nim's JS backend does not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

// Read element page's markup promises, failing loudly where markup and script disagree.
//   `document.getElementById` reports `null` for absent id, and every caller here would
//   then fail later, somewhere else, on property of nothing. Shell and scripts are built
//   together and shipped as one file, so absent id is defect in this build rather than
//   condition to handle: throwing names id at moment lookup fails (Article IV.4).
//   Caller states element kind it expects, since markup knows which is which and type
//   system cannot read markup.
function elementById<T extends Element = HTMLElement>(id: string): T {
  const found = document.getElementById(id);
  if (found === null) throw new Error("Missing element `" + id + "`.");
  return found as unknown as T;
}


// Read element markup may or may not carry, for control that is genuinely optional.
//   Separate from `elementById` so absence is decision taken at lookup rather than
//   surprise at use, and type says which controls this build treats as optional.
//   Every caller guards its result; that guard is what makes lookup optional, and losing
//   it would turn absent control into thrown error mid-frame.
function elementIfPresent<T extends Element = HTMLElement>(id: string): T | null {
  return document.getElementById(id) as unknown as T | null;
}


/** Write text of element that holds text alone, and leave run of typing whole.
 *    Chromium ends run once any node of page is added or dropped, so undo would then take back one
 *      letter each time. Letters of node that stands can change.
 */
function rewriteText(element: Element, text: string): void {
  const held = element.firstChild;
  if (!(held instanceof Text)) element.textContent = text;
  else if (held.data !== text) {  // Same text would be laid out anew.
    held.data = text;
    are_marks_cut = true;
  }
}
// Tell that text was written since marks were shown last, or that panel opened.
//   Browser moves end of mark in such text to its start, and marks none that was hidden.
let are_marks_cut = false;


/** Hold namespace Claude's artifact host gives page, i.e. `window.claude`, or `undefined` off host.
 *    Host defines it before any script of page runs, and copy opened from file has none.
 *      `claude.d.ts` of host's runtime contract 0.2.58 says both.
 *    Chat's own namespace lacks `use`, so caller of `use` tests for it.
 *    Saving and input both turn on host, so it is read once, here.
 */
const HOST_CLAUDE: { use?: (name: string) => Promise<unknown> } | undefined =
  (window as Window & { claude?: { use?: (name: string) => Promise<unknown> } }).claude;


// Point in canvas coordinates, i.e. pixels from canvas's own top left.
//   Named once here because pointer, overlay, selection menu and frame loop all pass it
//   between them, and second spelling of same pair would drift.
interface PointLocal {
  x: number;
  y: number;
}


// Read one number from bridge's flat buffer, where walk's own bound already guarantees it
// stands.
//   Buffers arrive from bridge carrying their own count, and every walk here is bounded by
//   that count, so index inside it is always written. Reader states that once rather than
//   guarding at every read, and zero is what unwritten handle would mean anyway.
function flatAt(flat: ArrayLike<number>, index: number): number {
  return flat[index] ?? 0;
}


// Read one point of marker's flattened outline, where walk's own bound guarantees it
// stands.
//   Same reasoning as `flatAt`, one dimension up: markers arrive as pairs and every walk
//   here is bounded by their count, so origin is what unwritten pair would mean.
function pointAt(points: Array<[number, number]>, index: number): [number, number] {
  return points[index] ?? [0, 0];
}


// Build `<label>` wearing words catalogue holds for key.
//   Markup's own labels are filled at build time by `@WORD:` token, but rows are built
//   here, after build, so theirs are set from same catalogue at run time instead.
//   Element rather than markup string: `innerHTML` with word in it is second home for that
//   word, which is exactly what catalogue exists to prevent.
function labelElement(key: Wording): HTMLLabelElement {
  const label = document.createElement('label');
  label.textContent = nimWording(key);
  return label;
}


// Have browser forget steps of typing in fields that leave view, as window does.
//   It builds field anew for another type, and steps of field that is gone do nothing.
//   Rejected: other text written and taken back, since empty field still takes its steps.
function forgetTyping(fields: Iterable<HTMLInputElement>) {
  for (const field of fields) {
    const kind = field.type;
    if (!['number', 'search', 'text'].includes(kind)) continue;
    field.type = kind === 'text' ? 'search' : 'text';
    field.type = kind;
  }
}


// Turn switch on or off, for eye and for screen reader alike.
function turnSwitch(control: Element, is_on: boolean) {
  control.classList.toggle('on', is_on);
  control.setAttribute('aria-pressed', String(is_on));
}


// Say whether what control opens stands open, for screen reader; eye sees that part itself.
function sayOpen(control: Element, is_open: boolean) {
  control.setAttribute('aria-expanded', String(is_open));
  are_marks_cut = true; // Texts come or go between marks.
}


// Read key of word that button flipping visibility wears, from pair that caller names.
//   Takes its pair rather than fixing one: object row and menu over selection each name
//   their own button, and both flip same way. Condition itself is written once.
function visibilityLabel(is_visible: boolean, hide: Wording, show: Wording): Wording {
  return is_visible ? hide : show;
}


// Name language page shows, for screen reader's voice and for browser's own translator
//   (Article XIII.6). Script does it, since host that publishes page writes `html` itself.
//   Each outermost element of page says it too, so host that writes root again leaves it said.
document.documentElement.lang = nimLanguage();
for (const element of document.body.children) element.setAttribute('lang', nimLanguage());

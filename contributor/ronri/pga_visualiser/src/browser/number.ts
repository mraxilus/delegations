// Move number by drag along its field, as window's fields do; not Nim because these are mouse
//   events and element's own value. Speed and least pull are `interaction`'s.
//   Press that never moves opens field for typing with whole number selected, as in window.
//   Cost: browser would put caret where press fell, and first press here selects instead.
//   Finger that taps field opens it alike, since browser follows tap by mouse events of its own.
//     Finger that moves along field scrolls page, and no mouse event follows that.

/** Write number that field's owner holds, and keep text that says it already.
 *
 *  So text that person typed stands whole, and arrow key moves 1000 to 1000.1 and on.
 *  `nimFormatNumber`, not `toFixed`: 1.05 reads `1.05` rather than `1.050`, as in window.
 */
function writeNumber(field: HTMLInputElement, number: number): void {
  if (!nimIsTextStanding(parseFloat(field.value), number)) field.value = nimFormatNumber(number);
}

/** Follow number typed into field, for owner that holds it.
 *
 *  `take` hears it at each key where `is_live`, and else once it is left, entered or stepped.
 *  Text that says no number changes nothing: owner keeps number it held as field was entered.
 *    So does text that field had then, which can show fewer figures than its number has.
 *    Drag counts as one entry, so number that comes back to where it began is that one whole.
 */
function followNumber(
  field: HTMLInputElement, held: () => number, take: (number: number) => void, is_live: boolean,
): void {
  let entered = NaN, text = '';
  // Undo writes field before it hands it keyboard, so text of another number is what it brings.
  const enter = () => {
    entered = held();
    const is_standing = nimIsTextStanding(parseFloat(field.value), entered);
    text = is_standing ? field.value : nimFormatNumber(entered);
  };
  const says = () => field.value !== text && !Number.isNaN(parseFloat(field.value));
  const read = () => says() ? parseFloat(field.value) : entered;
  const isDragged = () => held_number !== null && held_number.field === field;
  // Asked once field comes into view again: field of window keeps its text only while laid out.
  field.addEventListener('afresh', () => { field.value = nimFormatNumber(held()); });
  field.addEventListener('focus', enter);
  // Heard only while field has keyboard, since else wheel scrolls and has to wait for nobody.
  field.addEventListener('focus', () => {
    field.addEventListener('wheel', turnNumber, { passive: false });
  });
  field.addEventListener('blur', () => field.removeEventListener('wheel', turnNumber));
  field.addEventListener('mousedown', () => {
    if (document.activeElement !== field) enter(); // Drag never gives focus to its field.
  });
  if (is_live) field.addEventListener('input', () => take(read()));
  field.addEventListener('change', () => {
    if (is_live || isDragged() || says()) take(read());
    writeNumber(field, held());
    if (!isDragged()) enter();
  });
  field.addEventListener('blur', () => writeNumber(field, held()));
}

/** Move number by one step for event of wheel over field, and take it as done, as window does.
 *
 *  Browser steps it too, but tells of change only once field is left, where arrow tells at once.
 */
function turnNumber(this: HTMLInputElement, event: WheelEvent): void {
  event.preventDefault();
  const number = parseFloat(this.value) || 0;
  const is_up = event.deltaY < 0;
  if (event.deltaY === 0 || nimStepped(number, Number(this.step), is_up) === number) return;
  if (is_up) this.stepUp(); else this.stepDown();
  this.dispatchEvent(new Event('input', { bubbles: true }));
  this.dispatchEvent(new Event('change', { bubbles: true }));
}

/** Hold field that mouse is down on, its text, number it carries, and how far mouse has moved. */
let held_number: {
  field: HTMLInputElement; text: string; value: number; x_from: number; x_last: number;
  is_dragged: boolean;
} | null = null;

document.addEventListener('mousedown', (event) => {
  const field = event.target;
  if (event.button !== 0 || !(field instanceof HTMLInputElement)) return;
  if (field.type !== 'number' || field.disabled || field === document.activeElement) return;
  event.preventDefault(); // Field takes keyboard once button goes up where it went down.
  // Have control that held keyboard let go of it, as in window: `preventDefault` leaves it there.
  if (document.activeElement instanceof HTMLElement) document.activeElement.blur();
  held_number = {
    field, text: field.value, value: parseFloat(field.value) || 0, x_from: event.clientX,
    x_last: event.clientX, is_dragged: false,
  };
});

window.addEventListener('mousemove', (event) => {
  if (held_number === null) return;
  const { field, text, x_from, x_last } = held_number;
  held_number.x_last = event.clientX;
  if (!held_number.is_dragged) {
    if (Math.abs(event.clientX - x_from) < nimPixelsDragLeast()) return;
    held_number.is_dragged = true;
    document.body.classList.add('dragging'); // Pointer keeps its shape past end of field too.
  }
  held_number.value += (event.clientX - x_last) * (Number(field.step) / nimPixelsStepDrag());
  // Give text back whole where number is back at start, since text can hold more figures.
  const figures = nimFormatNumber(held_number.value);
  const shown = figures === nimFormatNumber(parseFloat(text) || 0) ? text : figures;
  field.value = shown;
  field.dispatchEvent(new Event('input', { bubbles: true }));
  field.dispatchEvent(new Event('change', { bubbles: true }));
  // Take number that its owner held to bounds, and else keep digits that field does not show.
  if (field.value !== shown) held_number.value = parseFloat(field.value) || 0;
});

// Leave number still where one step is lost among its figures, as window does.
document.addEventListener('keydown', (event) => {
  const field = event.target;
  if (!(field instanceof HTMLInputElement) || field.type !== 'number') return;
  if (event.key !== 'ArrowUp' && event.key !== 'ArrowDown') return;
  const number = parseFloat(field.value) || 0;
  if (nimStepped(number, Number(field.step), event.key === 'ArrowUp') === number)
    event.preventDefault();
});

window.addEventListener('mouseup', () => {
  if (held_number === null) return;
  const { field, is_dragged } = held_number;
  held_number = null;
  document.body.classList.remove('dragging');
  if (is_dragged) return;
  field.focus();
  field.select();
});

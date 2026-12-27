// Move number by drag along its field, as window's fields do; not Nim because these are mouse
//   events and element's own value. Speed and least pull are `interaction`'s.
//   Press that never moves opens field for typing with whole number selected, as in window.
//   Cost: browser would put caret where press fell, and first press here selects instead.
//   Mouse alone: finger that moves along field scrolls page.

/** Hold field that mouse is down on, number it carries, and how far mouse has moved. */
let held_number: {
  field: HTMLInputElement; value: number; x_from: number; x_last: number; is_dragged: boolean;
} | null = null;
let is_mouse_number = false;

document.addEventListener('pointerdown', (event) => {
  is_mouse_number = event.pointerType === 'mouse';
}, { capture: true });

document.addEventListener('mousedown', (event) => {
  const field = event.target;
  if (!is_mouse_number || event.button !== 0 || !(field instanceof HTMLInputElement)) return;
  if (field.type !== 'number' || field.disabled || field === document.activeElement) return;
  event.preventDefault(); // Field takes keyboard once button goes up where it went down.
  held_number = {
    field, value: parseFloat(field.value) || 0, x_from: event.clientX, x_last: event.clientX,
    is_dragged: false,
  };
});

window.addEventListener('mousemove', (event) => {
  if (held_number === null) return;
  const { field, x_from, x_last } = held_number;
  held_number.x_last = event.clientX;
  if (!held_number.is_dragged) {
    if (Math.abs(event.clientX - x_from) < nimPixelsDragLeast()) return;
    held_number.is_dragged = true;
    field.style.cursor = 'ew-resize';
  }
  held_number.value += (event.clientX - x_last) * (Number(field.step) / nimPixelsStepDrag());
  const shown = nimFormatNumber(held_number.value);
  field.value = shown;
  field.dispatchEvent(new Event('input', { bubbles: true }));
  field.dispatchEvent(new Event('change', { bubbles: true }));
  // Take number that its owner held to bounds, and else keep digits that field does not show.
  if (field.value !== shown) held_number.value = parseFloat(field.value) || 0;
});

window.addEventListener('mouseup', () => {
  if (held_number === null) return;
  const { field, is_dragged } = held_number;
  held_number = null;
  field.style.cursor = '';
  if (is_dragged) return;
  field.focus();
  field.select();
});

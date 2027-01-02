// Say what control does, beside pointer that rests on it; not Nim because these are pointer
//   events and element's own attribute. Where words stand is `interaction.pointTipBeside`'s.
//   Words are those of `title`, which screen reader speaks too. Browser would show them in box of
//   its own, so title is taken away while pointer is over its control, and put back.
//   Control describes itself by same words meanwhile, so screen reader loses none.
//   Cost: window draws same words in same box, and browser's own would follow system instead.
//   Mouse alone: finger rests on nothing.

const box_tip = elementById('tip');

/** Hold control under pointer that has words, those words and its row; `null` where none has. */
let told: { control: HTMLElement; words: string; row: string | undefined } | null = null;
/** Hold where pointer is, in pixels of view. */
let pointer_tip = { x: 0, y: 0 };
let timer_tip = 0;

function placeTip() {
  const { width, height } = box_tip.getBoundingClientRect(); // Whole, where `offsetWidth` rounds.
  const corner = nimTipBeside(
    pointer_tip.x, pointer_tip.y, window.innerWidth, window.innerHeight, width, height,
  );
  box_tip.style.transform = `translate(${corner[0] ?? 0}px, ${corner[1] ?? 0}px)`;
}

function takeTitle(control: HTMLElement) {
  control.ariaDescription = control.title || control.ariaDescription;
  control.removeAttribute('title');
}

function showTip() {
  if (told === null) return;
  // Section can write title again while pointer rests; take newest words, and take them away.
  if (told.control.title) told.words = told.control.title;
  takeTitle(told.control);
  box_tip.textContent = told.words;
  box_tip.hidden = false;
  placeTip();
}

function hideTip() {
  clearTimeout(timer_tip);
  box_tip.hidden = true;
}

/** Leave control that was told, and give it its title back. */
function forgetTold() {
  if (told !== null) {
    if (!told.control.title) told.control.title = told.words;
    told.control.ariaDescription = null;
  }
  told = null;
}

document.addEventListener('pointerover', (event) => {
  if (event.pointerType !== 'mouse' || !(event.target instanceof Element)) return;
  const found = event.target.closest<HTMLElement>('[title]');
  // Stay with control that is told while pointer moves inside it, unless one inside has words.
  if (told !== null && told.control.contains(event.target)) {
    if (found === null || !told.control.contains(found)) return;
  }
  const row = found?.closest<HTMLElement>('[data-key]')?.dataset.key;
  // Press can build row anew, and words that it took away stay so over same control of it.
  //   Browser tells of list behind row first, where pointer has not moved.
  if (told !== null && !told.control.isConnected) {
    const is_resting = event.clientX === pointer_tip.x && event.clientY === pointer_tip.y;
    if (found === null && is_resting) return;
    if (found !== null && row === told.row && found.title === told.words) {
      told.control = found;
      takeTitle(found);
      return;
    }
  }
  const was_shown = !box_tip.hidden;
  hideTip();
  forgetTold();
  if (found === null) return;
  told = { control: found, words: found.title, row };
  takeTitle(found);
  if (was_shown) showTip();
  else timer_tip = window.setTimeout(showTip, nimTipMilliseconds());
});

document.addEventListener('pointermove', (event) => {
  pointer_tip = { x: event.clientX, y: event.clientY };
  if (!box_tip.hidden) placeTip();
}, { capture: true, passive: true });

document.addEventListener('pointerdown', hideTip, { capture: true });
// Hear second button too, which goes down while first one is held: it makes no `pointerdown`.
document.addEventListener('mousedown', hideTip, { capture: true });
document.addEventListener('keydown', hideTip, { capture: true });
document.documentElement.addEventListener('pointerleave', () => { hideTip(); forgetTold(); });

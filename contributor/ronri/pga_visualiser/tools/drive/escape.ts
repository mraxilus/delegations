// Check Escape sheds one thing for each press, in order both front-ends ask core for; not Nim
//   because it presses real key through Playwright, whose API exists only in node.
//   Suite walks `interaction.backOut` alone; this holds page's wiring to it, as desktop's
//   `--drive-escape` holds its own.

import type { Page } from '@playwright/test';
import { advanceFrames } from './clock';
import { waitFrames } from './frame';
import { focusCanvas, settleSelection } from './gestures';
import { report } from './report';

/** One letter for each thing Escape sheds, in `interaction.BackOut`'s order.
 *
 *  Help, top menu, gesture, edit, selection menu (P for its pop-up), selection.
 */
const LETTERS_STANDING = 'HMGEPS';

/** Read what stands on page, as letter for each, in `BackOut`'s order. */
async function standing(page: Page): Promise<string> {
  const flags = await page.evaluate(() => [
    document.getElementById('help-panel')?.classList.contains('show') ?? false,
    document.getElementById('top-menu')?.classList.contains('show') ?? false,
    nimDragActive() || nimHoldHandle() >= 0,
    session_edit !== null,
    isSelectionMenuShown(),
    nimSelectionCount() > 0,
  ]);
  return flags.map((is_standing, i) => (is_standing ? LETTERS_STANDING[i] : '')).join('');
}

/** Stand up everything Escape sheds at once, then press it until nothing stands. */
export async function driveEscape(page: Page): Promise<void> {
  // Selection with its menu, edit on it, hold on another, then top menu and help over all.
  //   Opened through page's own entries: claim is order Escape sheds them in, and each
  //   control's way of opening one is check of its own.
  await page.evaluate(() => {
    const [first, second] = nimSceneHandles();
    selectOnly(first ?? 0, null);
    beginEditSession(first ?? 0);
    refreshObjectsUI();
    nimBeginHold(second ?? 0, performance.now() / 1000);
    document.getElementById('button-menu')?.click();
    showHelp(true);
  });
  await settleSelection(page, 1);
  const seen = [await standing(page)];
  // One press more than there are things, which must shed nothing.
  for (let press = 0; press <= LETTERS_STANDING.length; press += 1) {
    // Canvas holds focus, as reader's would: Escape inside field is field's own.
    await focusCanvas(page);
    await page.keyboard.press('Escape');
    await advanceFrames(page, 2);
    seen.push(await standing(page));
  }
  // After press k stands what stood before, less first k: one thing for each press.
  const wanted = seen.map((_, k) => LETTERS_STANDING.slice(k));
  report(
    'escape sheds one thing for each press: help, top menu, hold, edit, selection menu, selection',
    seen.join(' ') === wanted.join(' '),
    seen.map((letters) => letters || '-').join(' -> '),
  );
}

/** Type into field, press Escape, and read field, focus and edit after each of two presses.
 *
 *  First press gives value back and lets go of field; second one sheds edit, as in window, whose
 *  library answers Escape in field that way.
 */
export async function driveEscapeField(page: Page): Promise<void> {
  const handle = await page.evaluate(() => {
    const first = nimSceneHandles()[0] ?? -1;
    openPanelTo(first);
    return first;
  });
  await waitFrames(page, 2);
  const read = () => page.evaluate(() => ({
    is_editing: session_edit !== null,
    is_in_field: document.activeElement instanceof HTMLInputElement,
  }));
  const row = `.object-row[data-handle="${handle}"]`;
  const name = await page.evaluate((given) => nimObjectLabel(given), handle);
  await page.click(`${row} .object-edit input[type="text"]`);
  await page.keyboard.type('zz');
  const readName = () => page.evaluate(
    (selector) => document.querySelector(`${selector} .object-label`)?.textContent ?? '', row);
  const typed = await readName();
  await page.keyboard.press('Escape');
  const [after_first, name_first] = [await read(), await readName()];
  await page.keyboard.press('Escape');
  const after_second = await read();
  report(
    'escape in a field of the edit gives its value back, and the next one sheds the edit',
    typed !== name && name_first === name && after_first.is_editing && !after_first.is_in_field &&
      !after_second.is_editing,
    `${name} typed to ${typed}, then ${name_first}; editing ${after_first.is_editing}, then ` +
      `${after_second.is_editing}`,
  );

  // Box that picks row takes no text, so it answers no press of its own. Tab reaches it.
  await page.evaluate((given) => selectOnly(given, null), handle);
  await waitFrames(page, 2);
  await page.focus(`${row} input[type="checkbox"]`);
  const letters = await standing(page);
  await page.keyboard.press('Escape');
  const letters_after = await standing(page);
  report(
    'escape on the box of a row sheds the menu of the picks, since the box takes no text',
    letters === 'PS' && letters_after === 'S',
    `${letters} -> ${letters_after}`,
  );
  await page.evaluate(() => clearSelection());

  // Field of view section commits as reader leaves it, so press there must commit nothing.
  await page.evaluate(() => {
    const section = document.querySelector('.section[data-section="view"]');
    if (section?.classList.contains('open') !== true) {
      (section?.querySelector('.section-header') as HTMLElement).click();
    }
  });
  const degrees = await page.evaluate(() => nimCameraFov());
  await page.click('#cam-fov');
  await page.keyboard.type('9');
  await page.keyboard.press('Escape');
  await waitFrames(page, 2);
  const [held, is_left] = await page.evaluate(
    () => [nimCameraFov(), document.activeElement?.id !== 'cam-fov']);
  report(
    'and in a field of the view it leaves the camera as it was',
    held === degrees && is_left === true,
    `field of view ${degrees}, then ${held}; left the field ${is_left}`,
  );
  await page.evaluate(() => {
    (document.querySelector('.section[data-section="view"] .section-header') as HTMLElement)
      .click();
    document.getElementById('button-drawer')?.click();
  });
  await focusCanvas(page);
}

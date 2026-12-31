// Check that acts both front-ends share take same effect on each, as `--drive-bulk`,
//   `--drive-fields` and `--drive-hover` hold desktop's; not Nim because it clicks real
//   buttons and types into real fields through Playwright, whose API exists only in node.
//   Suite holds core's rules alone; this holds page's wiring to them (repository issue 632).

import type { Page } from '@playwright/test';
import { settleCamera } from './camera';
import { loadDemo } from './demo';
import { waitFrames } from './frame';
import { clearTheGlass, focusCanvas, settleSelection } from './gestures';
import { report } from './report';

/** Leave page as checks after these find it: nothing picked, glass clear, camera home and still.
 *
 *  Picks, undo and held keys move camera, and demo after these loads against camera home.
 */
export async function toHome(page: Page): Promise<void> {
  await clearTheGlass(page);
  await focusCanvas(page);
  await page.keyboard.press('Home');
  await settleCamera(page);
}

/** Pick first two live objects, as shift-click does, with menu up; return their handles. */
export async function pickTwo(page: Page): Promise<number[]> {
  await clearTheGlass(page);
  const picked = await page.evaluate(() => {
    const two = Array.from(nimSceneHandles()).slice(0, 2);
    for (const one of two) toggleSelection(one, null);
    return two;
  });
  await settleSelection(page, picked.length);
  // Menu rides with its object while camera eases onto pick, and click must find it still.
  await settleCamera(page);
  return picked;
}

/** Read whether each of `handles` stands in scene, and whether each is shown. */
async function readStanding(page: Page, handles: number[]): Promise<boolean[][]> {
  return page.evaluate((given) => {
    const alive = new Set(Array.from(nimSceneHandles()));
    return given.map((one) => [alive.has(one), alive.has(one) && nimObjectVisible(one)]);
  }, handles);
}

/** Drive click on name of object in list, which picks that one alone, then drops it.
 *
 *  Two others stand picked first, so pick that added would show. Desktop's name does same.
 */
export async function driveNamePicks(page: Page): Promise<void> {
  const others = await pickTwo(page);
  // Scroll to list as reader does: open sections above it can hold its rows out of view, where
  //   page builds none.
  const wanted = await page.evaluate((given) => {
    openObjectsSection();
    document.getElementById('objects-list')?.scrollIntoView();
    return Array.from(nimSceneHandles()).find((one) => !given.includes(one)) ?? -1;
  }, others);
  await waitFrames(page, 2);
  const name = `.object-row[data-handle="${wanted}"] .object-label`;
  await page.click(name);
  await waitFrames(page, 2);
  const picked = await page.evaluate(() => Array.from(nimSelectionHandles()));
  const is_menu_shown = await page.evaluate(() => isSelectionMenuShown());
  await page.click(name);
  await waitFrames(page, 2);
  const dropped = await page.evaluate(() => nimSelectionHandles().length);
  report(
    'a click on a name in the list picks that object alone, and a second one drops it',
    wanted >= 0 && picked.length === 1 && picked[0] === wanted && is_menu_shown && dropped === 0,
    `${others.join(', ')} picked first; ${picked.join(', ')} after one click on ${wanted}, menu ` +
      `${is_menu_shown}; ${dropped} after two`,
  );
  await toHome(page);
}

/** Drive demo loaded over open edit, which names object of scene before it. */
export async function driveDemoAfresh(page: Page, objects: number): Promise<void> {
  const stood = await page.evaluate(() => {
    openPanelTo(nimSceneHandles()[0] ?? null);
    return session_edit !== null;
  });
  await waitFrames(page, 2); // Row reports its height once it was laid out.
  // Leave row by scrolling, so none measures it again after load.
  await page.evaluate(() => document.querySelector('.drawer-scroll')?.scrollTo(0, 0));
  await waitFrames(page, 2);
  await loadDemo(page, objects);
  await waitFrames(page, 2);
  const [is_editing, tall, wanted] = await page.evaluate(() => {
    // Row that nobody came near stands for one plain line, and never for form of last scene.
    const tallOf = (query: string): number[] => Array.from(
      list_objects.querySelectorAll(query), (one) => one.getBoundingClientRect().height);
    const count_absent = keys_list.length - list_objects.querySelectorAll('.object-row').length;
    return [
      session_edit !== null, tallOf('.object-spacer').reduce((sum, one) => sum + one, 0),
      count_absent * Math.min(...tallOf('.object-row:not(.first)')),
    ] as const;
  });
  report(
    'a demo loaded over an open edit ends it, as on the desktop',
    stood && !is_editing, `editing before ${stood}, after ${is_editing}`,
  );
  report(
    'a list after a demo loads keeps no height of the rows before it, as on the desktop',
    wanted > 0 && tall === wanted, `${tall} px for rows out of view, of ${wanted}`,
  );
}

/** Drive hide, then delete, of two picked objects from selection menu's own buttons.
 *
 *  Each is one act, so one undo brings both back, as desktop's menu takes it.
 */
export async function driveBulkUndo(page: Page): Promise<void> {
  await focusCanvas(page);
  await page.keyboard.press('Home');
  await settleCamera(page);
  const picked = await pickTwo(page);
  await page.click('#selection-menu-hide');
  await waitFrames(page, 2);
  const hidden = await readStanding(page, picked);
  await page.evaluate(() => nimUndo());
  await waitFrames(page, 2);
  const shown = await readStanding(page, picked);
  report(
    'hiding two picked objects takes one step of undo, as on the desktop',
    picked.length === 2 && hidden.every(([, is_shown]) => !is_shown) &&
      shown.every(([, is_shown]) => is_shown),
    `${picked.length} picked; shown after hide ${hidden.map(([, one]) => one)}, ` +
      `after one undo ${shown.map(([, one]) => one)}`,
  );

  await pickTwo(page);
  await page.click('#selection-menu-delete');
  await waitFrames(page, 2);
  const deleted = await readStanding(page, picked);
  await page.evaluate(() => nimUndo());
  await waitFrames(page, 2);
  const restored = await readStanding(page, picked);
  report(
    'deleting two picked objects takes one step of undo, as on the desktop',
    deleted.every(([is_alive]) => !is_alive) && restored.every(([is_alive]) => is_alive),
    `standing after delete ${deleted.map(([one]) => one)}, ` +
      `after one undo ${restored.map(([one]) => one)}`,
  );
  await toHome(page);
}

/** Type `text` into camera field `id` and commit it, as Enter or leaving field does. */
async function typeField(page: Page, id: string, text: string): Promise<void> {
  await page.evaluate(([name, value]) => {
    const field = document.getElementById(name ?? '') as HTMLInputElement | null;
    if (field === null) return;
    field.value = value ?? '';
    field.dispatchEvent(new Event('change'));
  }, [id, text]);
}

/** Drive field of view and distance typed into view section, each held inside core's bounds.
 *
 *  Field of view stays inside 10 to 120 degrees, and distance at zero or below lands on near
 *  limit, as desktop's fields hold them. Field left empty changes nothing, as Dear ImGui's
 *  typed entry does: both front-ends stay in sync (repository issue 632). Puts both back.
 */
export async function driveFieldsHeld(page: Page): Promise<void> {
  await clearTheGlass(page);
  await focusCanvas(page);
  await page.keyboard.press('Home');
  await settleCamera(page);
  const [fov_before, distance_before] = await page.evaluate(
    () => [nimCameraFov(), nimCameraDistance()]);
  const read = () => page.evaluate(() => nimCameraFov());
  await typeField(page, 'cam-fov', '200');
  const fov_wide = await read();
  await typeField(page, 'cam-fov', '1');
  const fov_narrow = await read();
  await typeField(page, 'cam-fov', '');
  const fov_empty = await read();
  const [least, most] = await page.evaluate(
    () => [nimFieldOfViewLeast(), nimFieldOfViewMost()]);
  report(
    'a typed field of view is held inside 10 to 120 degrees, as on the desktop',
    fov_wide === most && fov_narrow === least && fov_empty === least,
    `typed 200 reads ${fov_wide}, 1 reads ${fov_narrow}, empty reads ${fov_empty}`,
  );

  const near = await page.evaluate(() => nimDistanceLimitNear());
  const readDistance = () => page.evaluate(() => nimCameraDistance());
  await typeField(page, 'cam-distance', '0');
  const distance_zero = await readDistance();
  await typeField(page, 'cam-distance', '-5');
  const distance_below = await readDistance();
  // Dolly scales distance by ratio, so landing reads near limit to rounding of that ratio.
  const isNear = (distance: number) => Math.abs(distance - near) <= near * 1e-9;
  report(
    'a typed distance at zero or below lands on the near limit, as on the desktop',
    isNear(distance_zero) && isNear(distance_below),
    `typed 0 reads ${distance_zero}, -5 reads ${distance_below}, near limit ${near}`,
  );
  const far = await page.evaluate(() => nimDistanceLimitFar());
  await typeField(page, 'cam-distance', '1e12');
  const distance_past = await readDistance();
  report(
    'and a typed distance past the far limit lands there, as on the desktop',
    Math.abs(distance_past / far - 1) <= 1e-9,
    `typed 1e12 reads ${distance_past}, far limit ${far}`,
  );
  await typeField(page, 'cam-distance', '7');
  const distance_typed = await readDistance();
  await typeField(page, 'cam-distance', '');
  const distance_empty = await readDistance();
  report(
    'a distance field left empty keeps its value, as on the desktop',
    Math.abs(distance_typed - 7) < 1e-9 && distance_empty === distance_typed,
    `typed 7 reads ${distance_typed}, then empty reads ${distance_empty}`,
  );

  // Type size into edit form of first object, and save each, as reader does.
  const saveTyped = (text: string) => page.evaluate((typed) => {
    const handle = nimSceneHandles()[0] ?? -1;
    openPanelTo(handle);
    const field = document.querySelector('.object-edit input[type="number"]') as HTMLInputElement;
    field.value = typed;
    field.dispatchEvent(new Event('input'));
    field.dispatchEvent(new Event('change'));
    const shown = field.value;
    (document.querySelector('.object-edit-cancel')?.previousElementSibling as HTMLElement).click();
    const radius = nimObjectRadius(handle);
    stepHistory(true);
    return { radius, shown };
  }, text);
  const [size_zero, size_below, size_past] =
    [await saveTyped('0'), await saveTyped('-5'), await saveTyped('1e12')];
  const [size_least, size_most] = await page.evaluate(
    () => [nimRadiusHeld(0), nimRadiusHeld(Infinity)]);
  report(
    'a typed size is held inside what an object takes, and saves, as on the desktop',
    size_zero.radius === size_least && size_below.radius === size_least &&
      size_past.radius === size_most && size_least > 0,
    `typed 0 saves ${size_zero.radius}, -5 saves ${size_below.radius}, ` +
      `1e12 saves ${size_past.radius}`,
  );
  report(
    'and the size field then shows the size that is held',
    Number(size_past.shown) === size_most,
    `typed 1e12 shows ${size_past.shown}`,
  );

  // Type huge number into each field of number, of view and of edit form, and save that form.
  //   Double holds it, and not its square: it ended window's program (repository issue 1999).
  const names_field = '#cam-motor input, #cam-distance, #cam-fov, ' +
    '.object-edit input[type="number"]';
  const count_fields = await page.evaluate((names) => {
    openPanelTo(nimSceneHandles()[0] ?? -1);
    return document.querySelectorAll(names).length;
  }, names_field);
  let count_standing = 0;
  for (let index = 0; index < count_fields; index += 1) {
    await page.evaluate(([names, at]) => {
      const field = document.querySelectorAll<HTMLInputElement>(names)[at];
      if (field === undefined) return;
      field.value = '1e300';
      field.dispatchEvent(new Event('input'));
      field.dispatchEvent(new Event('change'));
    }, [names_field, index] as const);
    await waitFrames(page, 2);
    if (await page.evaluate(() => Array.from(nimCameraEye()).every(Number.isFinite))) {
      count_standing += 1;
    }
  }
  await page.evaluate(() => {
    (document.querySelector('.object-edit-cancel')?.previousElementSibling as HTMLElement).click();
    stepHistory(true);
  });
  const count_basis = await page.evaluate(() => nimBasisCount());
  report(
    'each field of number takes huge one, and the camera stands somewhere, as on the desktop',
    count_fields > 2 * count_basis && count_standing === count_fields,
    `1e300 into ${count_fields} fields, camera stands after ${count_standing}`,
  );

  // Home puts distance back, and keeps field of view, which is typed back.
  await typeField(page, 'cam-fov', String(fov_before));
  await focusCanvas(page);
  await page.keyboard.press('Home');
  await settleCamera(page);
  const distance_home = await readDistance();
  report(
    'and both fields go back as they were, for the checks after these',
    (await read()) === fov_before && Math.abs(distance_home - distance_before) < 1e-6,
    `field of view ${await read()} against ${fov_before}, distance ${distance_home} ` +
      `against ${distance_before}`,
  );
}

/** Rest mouse at middle of view, pick by keyboard, hold right arrow, then let go.
 *
 *  Keyboard pick carries its object to middle, under mouse that never moves, so hover must
 *  follow ease there. Held arrow then orbits about pick, which stays under mouse, so hover
 *  must drop for whole move and come back once it ends, as desktop's `--drive-hover` holds.
 *  Hover is read in every frame of hold: one lit frame is one too many.
 */
export async function driveHoverWhileMoving(page: Page): Promise<void> {
  await clearTheGlass(page);
  await focusCanvas(page);
  await page.keyboard.press('Home');
  await settleCamera(page);
  const middle = await page.evaluate(() => {
    const canvas = document.getElementById('gl') as HTMLCanvasElement;
    const on = canvas.getBoundingClientRect();
    return { x: on.left + canvas.clientWidth / 2, y: on.top + canvas.clientHeight / 2 };
  });
  await page.mouse.move(middle.x, middle.y);
  await waitFrames(page, 2);
  await page.keyboard.press('BracketRight');
  await page.keyboard.press('Enter');
  await settleSelection(page, 1);
  await settleCamera(page);
  await waitFrames(page, 2);
  const picked = await page.evaluate(() => Array.from(nimSelectionHandles())[0] ?? -1);
  const hovered_eased = await page.evaluate(() => nimHoverHandle());
  report(
    'hover follows what the camera eases under a still pointer, as on the desktop',
    picked >= 0 && hovered_eased === picked,
    `picked ${picked}, hovered ${hovered_eased} once settled`,
  );

  const frames_held = 12;
  await page.keyboard.down('ArrowRight');
  let lit = 0;
  for (let frame = 0; frame < frames_held; frame += 1) {
    await waitFrames(page, 1);
    if ((await page.evaluate(() => nimHoverHandle())) >= 0) lit += 1;
  }
  await page.keyboard.up('ArrowRight');
  await waitFrames(page, 3);
  const hovered_after = await page.evaluate(() => nimHoverHandle());
  report(
    'a held key hides hover for its whole move, and it comes back once the move ends',
    lit === 0 && hovered_after === picked,
    `${lit} of ${frames_held} frames lit mid-move, hovered ${hovered_after} after`,
  );
  await toHome(page);
}

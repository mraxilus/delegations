// Check what picked objects carry through acts of page: their marks, their menu and what `apply`
//   previews of them; not Nim because it clicks real controls through Playwright, whose API
//   exists only in node.
//   Desktop's `--drive-picks` holds same acts of window, since both front-ends stay in sync.

import type { Page } from '@playwright/test';
import { pickTwo, toHome } from './acts';
import { settleCamera } from './camera';
import { waitFrames } from './frame';
import { clearTheGlass } from './gestures';
import { report } from './report';

/** Name row of object in list, as selector. */
const rowOf = (handle: number) => `.object-row[data-handle="${handle}"]`;

/** Read what is picked, whether its menu stands, and where. */
async function readMenu(page: Page): Promise<{
  picked: number[]; is_shown: boolean; at: string; hide: string;
}> {
  return page.evaluate(() => {
    const menu = document.getElementById('selection-menu') as HTMLElement;
    return {
      picked: Array.from(nimSelectionHandles()),
      is_shown: isSelectionMenuShown(),
      at: `${menu.style.left} ${menu.style.top}`,
      hide: document.getElementById('selection-menu-hide')?.textContent ?? '',
    };
  });
}

/** Open list with its rows in view, as reader who scrolls to it does. */
async function openList(page: Page): Promise<void> {
  await page.evaluate(() => {
    openObjectsSection();
    document.getElementById('objects-list')?.scrollIntoView();
  });
  await waitFrames(page, 2);
}

/** Drive presses on page's own controls, which keep pick and its menu.
 *
 *  Only press on view itself lets go of either, as on desktop.
 */
export async function drivePicksKept(page: Page): Promise<void> {
  const picked = await pickTwo(page);
  const lost: string[] = [];
  const press = async (selector: string, position?: { x: number; y: number }) => {
    await page.click(selector, position === undefined ? {} : { position });
    await waitFrames(page, 1);
    const { picked: standing, is_shown } = await readMenu(page);
    if (standing.length !== picked.length || !is_shown) lost.push(selector);
  };
  await press('#button-menu');
  await press('.top-menu-title');
  await press('#button-menu');
  await press('#button-help');
  await press('#help-description');
  await press('#help-close');
  await page.evaluate(() => toastWithLink('kept', 'about:blank', 'a', 'a'));
  await waitFrames(page, 1);
  await press('#toast', { x: 3, y: 3 });
  await page.evaluate(() => toast(''));
  report(
    'a press on the menu, the help or a message keeps the picks and their menu, as on the desktop',
    lost.length === 0,
    `${picked.length} picked; lost at ${lost.join(', ') || 'none'}`,
  );
  await toHome(page);
}

/** Drive picks and drawer under open `apply` section, whose preview must follow each.
 *
 *  Preview is read as last question page asked core: operation, and both operands.
 */
export async function drivePreviewFollows(page: Page): Promise<void> {
  await clearTheGlass(page);
  await page.evaluate(() => {
    const scope = globalThis as unknown as {
      nimPreviewOperation: typeof nimPreviewOperation; nimClearPreview: typeof nimClearPreview;
      __preview: number[]; __preview_unwrapped: typeof nimPreviewOperation;
      __clear_unwrapped: typeof nimClearPreview;
    };
    scope.__preview = [];
    scope.__preview_unwrapped = scope.nimPreviewOperation;
    scope.__clear_unwrapped = scope.nimClearPreview;
    scope.nimPreviewOperation = (...given) => {
      scope.__preview = given;
      return scope.__preview_unwrapped(...given);
    };
    scope.nimClearPreview = () => {
      scope.__preview = [];
      scope.__clear_unwrapped();
    };
  });
  const read = async () => {
    await waitFrames(page, 1);
    return page.evaluate(() => {
      const [operation, first, second] =
        (globalThis as unknown as { __preview: number[] }).__preview;
      if (operation === undefined) return 'none';
      return `${nimOperationArity(operation) === 0 ? 1 : 2}: ${first}, ${second}`;
    });
  };

  // Pick with section shut, then open it, then pick on, then change scene under pickers.
  const handles = await page.evaluate(() => Array.from(nimSceneHandles()));
  const [a, b, c] = [handles[1] ?? -1, handles[2] ?? -1, handles[3] ?? -1];
  await page.evaluate((given) => selectOnly(given, null), b);
  await page.click('#button-drawer');
  await page.click('.section[data-section="apply"] .section-header');
  const opened = await read();
  await page.evaluate((given) => selectOnly(given, null), a);
  const picked = await read();
  await page.evaluate((given) => toggleSelection(given, null), c);
  const paired = await read();
  await page.click('#button-drawer');
  const shut = await read();
  await page.click('#button-drawer');
  const reopened = await read();
  report(
    'the preview of `apply` follows each pick, and stands only while its section is in view',
    opened === `1: ${b}, ${b}` && picked === `1: ${a}, ${a}` && paired === `2: ${a}, ${c}` &&
      shut === 'none' && reopened === paired,
    `opened ${opened}; picked ${a}: ${picked}; then ${c}: ${paired}; shut ${shut}; ` +
      `opened again ${reopened}`,
  );

  // Hold that act on scene asks again, since operand may have moved.
  const is_asked_again = await page.evaluate(() => {
    const scope = globalThis as unknown as { __preview: number[] };
    scope.__preview = [];
    refreshObjectsUI();
    return scope.__preview.length === 3;
  });
  report(
    'and a change of the scene asks for it again, since an operand may have moved',
    is_asked_again, `asked again ${is_asked_again}`,
  );

  await page.click('.section[data-section="apply"] .section-header');
  await page.evaluate(() => {
    const scope = globalThis as unknown as {
      nimPreviewOperation: typeof nimPreviewOperation; nimClearPreview: typeof nimClearPreview;
      __preview_unwrapped: typeof nimPreviewOperation; __clear_unwrapped: typeof nimClearPreview;
    };
    scope.nimPreviewOperation = scope.__preview_unwrapped;
    scope.nimClearPreview = scope.__clear_unwrapped;
  });
  await toHome(page);
}

/** Drive hide of picked object, whose outline, comet and name go with it, as on desktop. */
export async function drivePickHidden(page: Page): Promise<void> {
  await pickTwo(page);
  const count = () => page.evaluate(() => document.querySelectorAll('svg#overlay > *').length);
  await waitFrames(page, 2);
  const shown = await count();
  await page.click('#selection-menu-hide');
  await waitFrames(page, 2);
  const hidden = await count();
  await page.click('#selection-menu-hide');
  await waitFrames(page, 2);
  const again = await count();
  report(
    'a hidden object wears no outline, comet or name while it is picked, as on the desktop',
    shown > 0 && hidden === 0 && again === shown,
    `${shown} elements over the view, ${hidden} once hidden, ${again} shown again`,
  );
  await page.evaluate(() => { nimUndo(); nimUndo(); refreshObjectsUI(); });
  await toHome(page);
}

/** Drive mouse off object and onto control over view, where nothing is hovered, as on desktop.
 *
 *  Menu then opens over still mouse, and wheel over menu zooms view: neither hovers what menu
 *  covers.
 */
export async function driveHoverLeaves(page: Page): Promise<void> {
  const [first, second] = await pickTwo(page);
  const onto = await page.evaluate((given) => {
    const other = Array.from(nimSceneHandles()).find((one) => !given.includes(one)) ?? -1;
    const canvas = document.getElementById('gl') as HTMLCanvasElement;
    const at = nimAnchorScreen(other, canvas.clientWidth, canvas.clientHeight);
    const box = canvas.getBoundingClientRect();
    return { x: box.left + (at[0] ?? 0), y: box.top + (at[1] ?? 0) };
  }, [first ?? -1, second ?? -1]);
  const hovered = () => page.evaluate(() => nimHoverHandle());
  await page.mouse.move(onto.x, onto.y);
  await waitFrames(page, 2);
  const over = await hovered();
  await page.hover('#button-menu');
  await waitFrames(page, 2);
  const away = await hovered();
  await page.mouse.move(onto.x, onto.y);
  await waitFrames(page, 2);
  const again = await hovered();
  await page.evaluate((at) => {
    const box = (document.getElementById('gl') as HTMLCanvasElement).getBoundingClientRect();
    refreshSelectionMenu({ x: at.x - box.left - 20, y: at.y - box.top - 20 });
  }, onto);
  await waitFrames(page, 2);
  await page.mouse.wheel(0, 100);
  await waitFrames(page, 2);
  const wheeled = await hovered();
  report(
    'the mouse hovers nothing while it is on a control over the view, as on the desktop',
    // Whatever stands nearest there will do: drive before this one may have put another beside it.
    over >= 0 && away === -1 && again === over && wheeled === -1,
    `under the mouse ${over}; on a button ${away}; back ${again}; ` +
      `wheel over the menu ${wheeled}`,
  );
  await toHome(page);
}

/** Drive acts on rows and on menu itself, none of which may open menu, shut it or move it. */
export async function driveMenuStands(page: Page): Promise<void> {
  const [first, second] = await pickTwo(page);
  const other = await page.evaluate(
    (given) => Array.from(nimSceneHandles()).find((one) => !given.includes(one)) ?? -1,
    [first ?? -1, second ?? -1]);
  await openList(page);
  const undo = async () => {
    await page.evaluate(() => { nimUndo(); refreshSelectionSnapshot(); refreshObjectsUI(); });
    await waitFrames(page, 2);
  };

  // Delete object that is not picked, with menu down, then with menu up.
  await page.evaluate(() => hideSelectionMenu());
  await page.click(`${rowOf(other)} .object-delete`);
  const down = await readMenu(page);
  await undo();
  await page.evaluate(() => refreshSelectionMenu(null));
  await page.click(`${rowOf(other)} .object-delete`);
  const up = await readMenu(page);
  await undo();
  report(
    'deleting an object by its row leaves the menu of the picks as it was, down or up',
    !down.is_shown && down.picked.length === 2 && up.is_shown && up.picked.length === 2,
    `menu ${down.is_shown} after it was down, ${up.is_shown} after it was up; ` +
      `${down.picked.length} and ${up.picked.length} picked`,
  );

  // Hide both picks by their rows: menu's own button then says what it would do now.
  await page.evaluate(() => refreshSelectionMenu(null));
  const before = await readMenu(page);
  for (const one of [first, second]) await page.click(`${rowOf(one ?? -1)} .object-visibility`);
  const after = await readMenu(page);
  const [word_hide, word_show] = await page.evaluate(
    () => [nimWording(Wording.NamePickHide), nimWording(Wording.NamePickShow)]);
  report(
    'hiding the picks by their rows turns the word of the menu, as on the desktop',
    before.hide === word_hide && after.hide === word_show && after.is_shown,
    `\`${before.hide}\` before, \`${after.hide}\` after`,
  );
  await undo();
  await undo();
  await toHome(page);

  // Open menu at pointer, then hide from it: menu stays where pointer put it.
  const at = await page.evaluate(() => {
    const canvas = document.getElementById('gl') as HTMLCanvasElement;
    const box = canvas.getBoundingClientRect();
    for (const one of Array.from(nimSceneHandles())) {
      if (nimObjectKindWord(one) !== 'point') continue;
      const anchor = nimAnchorScreen(one, canvas.clientWidth, canvas.clientHeight);
      const [x, y] = [anchor[0] ?? 0, anchor[1] ?? 0];
      if ((anchor[2] ?? 0) > 0.5 && x > 200 && x < canvas.clientWidth - 400 && y > 100 &&
          y < canvas.clientHeight - 200) return { x: box.left + x, y: box.top + y };
    }
    return null;
  });
  await page.mouse.move(at?.x ?? 0, at?.y ?? 0);
  await waitFrames(page, 2);
  await page.mouse.click(at?.x ?? 0, at?.y ?? 0, { button: 'right' });
  await waitFrames(page, 2);
  await settleCamera(page);
  const placed = await readMenu(page);
  await page.click('#selection-menu-hide');
  await waitFrames(page, 2);
  const held = await readMenu(page);
  report(
    'and hiding from a menu that the pointer placed leaves it where it stands',
    at !== null && placed.is_shown && placed.picked.length === 1 && held.is_shown &&
      held.at === placed.at && held.hide === word_show,
    `menu at ${placed.at}, then ${held.at}`,
  );
  await page.evaluate(() => { nimUndo(); refreshSelectionSnapshot(); refreshObjectsUI(); });
  await toHome(page);
}

/** Drive page over scene with nothing in it: note stands where controls would name no object. */
export async function driveSceneEmpty(page: Page): Promise<void> {
  await clearTheGlass(page);
  await page.click('#button-drawer');
  await page.click('.section[data-section="apply"] .section-header');
  const read = async () => {
    await waitFrames(page, 1);
    return page.evaluate(() => {
      const isShown = (id: string) => (document.getElementById(id)?.offsetParent ?? null) !== null;
      return [
        isShown('apply-empty'), isShown('op-arity'), isShown('op-select'), isShown('button-apply'),
        isShown('objects-search'),
      ].map((is_shown) => (is_shown ? 'x' : '-')).join('');
    });
  };
  const filled = await read();
  await page.evaluate(() => {
    nimSelectAddAll(Array.from(nimSceneHandles()));
    nimRemoveSelection();
    adoptConstructionSelection();
  });
  const emptied = await read();
  await page.evaluate(() => openPanelTo(null));
  const composing = await read();
  await page.evaluate(() => { endEditSession(); stepHistory(true); });
  const undone = await read();
  report(
    'an empty scene shows the note of `apply` alone and no search, as on the desktop',
    filled === '-xxxx' && emptied === 'x----' && composing === 'x---x' && undone === filled,
    `note, three controls and search: ${filled}, emptied ${emptied}, composing ${composing}, ` +
      `undone ${undone}`,
  );
  await page.click('.section[data-section="apply"] .section-header');
  await toHome(page);
}

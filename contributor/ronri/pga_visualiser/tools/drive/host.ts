// Check page saves through artifact host's own save where host offers one, and looks there as it
//   does elsewhere; not Nim because what is under check is page's reach for `window.claude`, and
//   boxes that browser lays out, which only browser holds.
//   Host is stood in for: script put in before page's own records every save it is handed
//   and answers as it is told. Real host asks reader to confirm; that prompt is host's and
//   out of reach here, so check holds page to contract of `claude.use("downloads")` alone.
//   Page of its own runs on simulated clock, as every correctness check does: its waits are
//   frames, so loaded machine takes longer to reach same verdict and never reaches another.

import type { Browser, Page } from '@playwright/test';
import { advanceFrames, simulateClock, waitUntil } from './clock';
import { report } from './report';

/** One save host was handed: name page asked for, and bytes. */
interface SaveHanded {
  filename: string;
  bytes: number[];
}

/** Stand-in host's state, on page's window. */
interface HostStandIn {
  answer: string;
  saves: SaveHanded[];
}

/** CRC-32 as zip computes it, written out here so page's own is not what checks itself. */
function cyclicRedundancyCheckOf(bytes: Uint8Array): number {
  let crc = 0xFFFFFFFF;
  for (const byte of bytes) {
    crc ^= byte;
    for (let bit = 0; bit < 8; bit += 1) crc = crc & 1 ? 0xEDB88320 ^ (crc >>> 1) : crc >>> 1;
  }
  return (crc ^ 0xFFFFFFFF) >>> 0;
}

/** Name and contents of zip's only entry, or reason it is not zip of one stored entry. */
function entryOnly(bytes: Uint8Array): { name: string; data: Uint8Array } | string {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  if (bytes.length < 30 || view.getUint32(0, true) !== 0x04034B50) return 'no local header';
  if (view.getUint16(8, true) !== 0) return 'entry is not stored';
  const size = view.getUint32(18, true);
  const length_name = view.getUint16(26, true);
  const start = 30 + length_name + view.getUint16(28, true);
  const data = bytes.subarray(start, start + size);
  if (cyclicRedundancyCheckOf(data) !== view.getUint32(14, true)) {
    return 'checksum does not match contents';
  }
  const end = bytes.length - 22;
  if (end < 0 || view.getUint32(end, true) !== 0x06054B50) return 'no end record';
  if (view.getUint16(end + 10, true) !== 1) return 'more than one entry';
  const name = new TextDecoder().decode(bytes.subarray(30, 30 + length_name));
  return { name, data };
}

/** Open page afresh in `browser`, with host stood in before page's own script runs. */
export async function driveHostSave(
  browser: Browser, url: string, size: { width: number; height: number },
): Promise<void> {
  const page = await browser.newPage({ viewport: size });
  const errors: string[] = [];
  page.on('pageerror', (error) => errors.push(error.message));
  await simulateClock(page);
  await page.addInitScript(() => {
    const host: HostStandIn = { answer: 'saved', saves: [] };
    const save = async (request: { filename: string; data: Blob }): Promise<{ status: string }> => {
      const bytes = Array.from(new Uint8Array(await request.data.arrayBuffer()));
      host.saves.push({ filename: request.filename, bytes });
      if (host.answer !== 'saved') throw { code: host.answer, message: 'stand-in' };
      return { status: 'saved' };
    };
    const window_host = window as unknown as {
      host_stand_in: HostStandIn;
      claude: { use: (name: string) => Promise<unknown> };
    };
    window_host.host_stand_in = host;
    window_host.claude = {
      use: async (name) => (name === 'downloads' ? Object.freeze({ save }) : null),
    };
  });
  await page.goto(url);
  await waitUntil(page, () => typeof nimSceneCount === 'function' && nimSceneCount() > 0, null);
  const saves = () => page.evaluate(
    () => (window as unknown as { host_stand_in: HostStandIn }).host_stand_in.saves);
  const labels = () => page.evaluate(
    () => nimSceneHandlesCreated().map((handle) => nimObjectLabel(handle)));
  const toastSays = () => page.evaluate(() => ({
    text: document.getElementById('toast')?.textContent ?? '',
    is_link: document.querySelector('#toast a') !== null,
  }));

  // Scene: extension host refuses, so page hands it zip holding scene file unchanged.
  //   One object more than opening scene's five, since its colours repeat after five.
  await page.evaluate(() => {
    nimAddObject(new Array<number>(nimBasisCount()).fill(1), 'sixth', 0, 1, 0);
  });
  const labels_saved = await labels();
  await page.evaluate(() => document.getElementById('button-save-scene')?.click());
  await waitUntil(
    page,
    () => (window as unknown as { host_stand_in: HostStandIn }).host_stand_in.saves.length > 0,
    null,
  ).catch(() => undefined);
  const scene = (await saves())[0];
  const entry = scene === undefined ? 'nothing handed' : entryOnly(new Uint8Array(scene.bytes));
  const magic = typeof entry === 'string' ?
    '' : new TextDecoder().decode(entry.data.subarray(0, 4));
  report(
    'on the artifact host, a scene saves through the host, as a zip that holds the scene file',
    scene?.filename === 'scene.zip' && typeof entry !== 'string' &&
      entry.name === 'scene.pgascene' && magic === 'PGAS',
    scene === undefined ? 'host was handed nothing' :
      `${scene.filename}, ${typeof entry === 'string' ? entry : `${entry.name} opens ${magic}`}`,
  );

  // What host saved loads back, through page's own file input, as scene it was.
  //   Pick, edit and step of undo stand first, and each names object of scene before load.
  await page.evaluate(() => nimSceneClear());
  const stood = await page.evaluate(() => {
    nimAddObject(new Array<number>(nimBasisCount()).fill(1), 'before', 0, 1, 0);
    refreshSelectionSnapshot();
    openPanelTo(nimSceneHandles()[0] ?? null);
    return session_edit !== null && nimSelectionHandles().length === 1 && nimCanUndo();
  });
  await page.setInputFiles('#file-load-scene', {
    name: scene?.filename ?? 'scene.zip', mimeType: 'application/zip',
    buffer: Buffer.from(scene?.bytes ?? []),
  });
  await waitUntil(page, (count) => nimSceneCount() === count, labels_saved.length)
    .catch(() => undefined);
  const labels_loaded = await labels();
  report(
    'and the zip the host saved loads back as the scene it holds',
    labels_loaded.length > 0 && labels_loaded.join('|') === labels_saved.join('|'),
    `${labels_loaded.length} of ${labels_saved.length} objects back; says ` +
      `"${(await toastSays()).text}"`,
  );

  const left = await page.evaluate(() => ({
    is_editing: session_edit !== null, picks: nimSelectionHandles().length, can_undo: nimCanUndo(),
  }));
  report(
    'a loaded scene starts afresh: no pick, no edit and nothing to undo, as on the desktop',
    stood && !left.is_editing && left.picks === 0 && !left.can_undo,
    `all three stood before: ${stood}; after: editing ${left.is_editing}, ${left.picks} picks, ` +
      `undo ${left.can_undo}`,
  );

  // First step under any later edit is loaded scene, and next object's colour follows its last's.
  const stepped = await page.evaluate(() => {
    const [ink, inks] = [nimDefaultInk(), nimInkIndicesChoosable()];
    const wanted = inks[nimSceneCount() % inks.length];
    nimRemoveObject(nimSceneHandles()[0] ?? 0);
    const removed = nimSceneCount();
    nimUndo();
    return { ink, wanted, removed, undone: nimSceneCount() };
  });
  report(
    'undo after a load goes back to the loaded scene, as on the desktop',
    stepped.removed === labels_saved.length - 1 && stepped.undone === labels_saved.length,
    `${stepped.removed} objects once one was removed, ${stepped.undone} after undo, ` +
      `of ${labels_saved.length}`,
  );
  report(
    'the next object takes the colour after those of the loaded scene, as on the desktop',
    stepped.ink === stepped.wanted,
    `ink ${stepped.ink}, wanted ${stepped.wanted}`,
  );

  // Zip whose entry ends `.rgascene`, as builds saved before name PGA, loads alike.
  //   Old name is as long as new one, so entry is renamed in place and zip stays whole:
  //   once in its local header and once in its central directory.
  const older = Buffer.from(scene?.bytes ?? []);
  const [name_new, name_old] = [Buffer.from('scene.pgascene'), Buffer.from('scene.rgascene')];
  let renamed = 0;
  for (let at = older.indexOf(name_new); at >= 0; at = older.indexOf(name_new, at + 1)) {
    name_old.copy(older, at);
    renamed += 1;
  }
  await page.evaluate(() => nimSceneClear());
  await page.setInputFiles('#file-load-scene', {
    name: 'scene.zip', mimeType: 'application/zip', buffer: older,
  });
  await waitUntil(page, (count) => nimSceneCount() === count, labels_saved.length)
    .catch(() => undefined);
  const labels_older = await labels();
  report(
    'a zip that holds a .rgascene, as older builds saved, loads as the scene it holds',
    renamed === 2 && labels_older.length > 0 && labels_older.join('|') === labels_saved.join('|'),
    `${renamed} names changed; ${labels_older.length} of ${labels_saved.length} objects back; ` +
      `says "${(await toastSays()).text}"`,
  );

  // Scene file that opens with `RGAS`, as builds saved before name PGA, loads alike.
  //   Magics are of one length and bytes after magic did not change, so four bytes swap.
  const scene_old = typeof entry === 'string' ? Buffer.alloc(0) : Buffer.from(entry.data);
  if (scene_old.length >= 4) Buffer.from('RGAS').copy(scene_old, 0);
  await page.evaluate(() => nimSceneClear());
  await page.setInputFiles('#file-load-scene', {
    name: 'scene.pgascene', mimeType: 'application/octet-stream', buffer: scene_old,
  });
  await waitUntil(page, (count) => nimSceneCount() === count, labels_saved.length)
    .catch(() => undefined);
  const labels_magic = await labels();
  report(
    'a scene file that opens with RGAS, as older builds wrote, loads as the scene it holds',
    scene_old.length >= 4 && labels_magic.length > 0 &&
      labels_magic.join('|') === labels_saved.join('|'),
    `${labels_magic.length} of ${labels_saved.length} objects back; ` +
      `says "${(await toastSays()).text}"`,
  );

  // Scene file under any other magic is refused, and scene loaded before stays whole.
  const scene_foreign = Buffer.from(scene_old);
  if (scene_foreign.length >= 4) Buffer.from('XGAS').copy(scene_foreign, 0);
  await page.setInputFiles('#file-load-scene', {
    name: 'scene.pgascene', mimeType: 'application/octet-stream', buffer: scene_foreign,
  });
  await waitUntil(
    page, () => (document.getElementById('toast')?.textContent ?? '').includes('not a scene'),
    null,
  ).catch(() => undefined);
  const labels_foreign = await labels();
  report(
    'a scene file under any other magic is refused, and the scene stays as it was',
    scene_foreign.length >= 4 && (await toastSays()).text.includes('not a scene file') &&
      labels_foreign.join('|') === labels_saved.join('|'),
    `${labels_foreign.length} of ${labels_saved.length} objects kept; ` +
      `says "${(await toastSays()).text}"`,
  );

  // File is refused for its last object alone, once every object before it has been read.
  //   Object ends with coefficients and radius, and opens with ink, two bytes and its name.
  const label_last = Buffer.byteLength(labels_saved[labels_saved.length - 1] ?? '');
  const size_last = 3 + label_last + 8 * (await page.evaluate(() => nimBasisCount())) + 8;
  const scene_inked = Buffer.from(scene_old);
  if (scene_inked.length > size_last) scene_inked[scene_inked.length - size_last] = 255;
  const edited = await page.evaluate(() => {
    openPanelTo(nimSceneHandles()[0] ?? null);
    return session_edit !== null;
  });
  await page.setInputFiles('#file-load-scene', {
    name: 'scene.pgascene', mimeType: 'application/octet-stream', buffer: scene_inked,
  });
  await waitUntil(
    page, () => (document.getElementById('toast')?.textContent ?? '').includes('palette'), null,
  ).catch(() => undefined);
  const labels_inked = await labels();
  const is_edit_kept = await page.evaluate(() => {
    const is_open = session_edit !== null;
    endEditSession();
    return is_open;
  });
  report(
    'a scene file refused for its last object leaves the scene and the open edit',
    edited && is_edit_kept && labels_inked.join('|') === labels_saved.join('|') &&
      (await toastSays()).text.includes('palette'),
    `${labels_inked.length} of ${labels_saved.length} objects kept, edit ${is_edit_kept}; ` +
      `says "${(await toastSays()).text}"`,
  );

  // Picker offers both extensions and zip, so reader's system lists each such file.
  const accept = await page.evaluate(
    () => (document.getElementById('file-load-scene') as HTMLInputElement | null)?.accept ?? '');
  report(
    'the scene picker offers .pgascene, .rgascene and the zip the host saves',
    accept === '.pgascene,.rgascene,.zip',
    `accepts "${accept}"`,
  );

  // Image: extension host takes, so PNG goes as itself.
  await page.evaluate(() => document.getElementById('button-export-png')?.click());
  await waitUntil(
    page,
    () => (window as unknown as { host_stand_in: HostStandIn }).host_stand_in.saves.length > 1,
    null,
  ).catch(() => undefined);
  const image = (await saves())[1];
  const signature = (image?.bytes ?? []).slice(1, 4).map((byte) => String.fromCharCode(byte));
  report(
    'an image saves through the host as the PNG itself',
    image?.filename === 'pga_visualiser.png' && signature.join('') === 'PNG',
    image === undefined ? 'host was handed nothing' :
      `${image.filename}, ${image.bytes.length} bytes, opens ${signature.join('')}`,
  );

  // Reader's "no" is answer: page offers nothing else in its place.
  await page.evaluate(() => {
    (window as unknown as { host_stand_in: HostStandIn }).host_stand_in.answer = 'declined';
    document.getElementById('button-save-scene')?.click();
  });
  await waitUntil(
    page,
    () => (window as unknown as { host_stand_in: HostStandIn }).host_stand_in.saves.length > 2,
    null,
  ).catch(() => undefined);
  // Wait on what decline says, not for fixed span: toast is written once host's answer lands.
  await waitUntil(page, () => document.getElementById('toast')?.textContent === 'Not saved.', null)
    .catch(() => undefined);
  const said = await toastSays();
  report(
    'a save the reader declines on the host is not offered again by another route',
    (await saves()).length === 3 && said.text === 'Not saved.' && !said.is_link,
    `host handed ${(await saves()).length} saves; says "${said.text}", link ${said.is_link}`,
  );

  report('the page on the artifact host raised no error', errors.length === 0, errors.join(' | '));
  await page.close();
}


/** Hold style sheets that stand above page's own, each under name of host that writes it.
 *
 *  First is that of Claude host as it stood on 2026-12-26, but for its family. Host puts whole
 *  page in body of document of its own, so page's rules come later and win, and every property
 *  page leaves unsaid falls to host's. Host names system's own font faces, and family page
 *  ships for its titles stands for them, so text that took it would move on every machine.
 *  Second gives root and body what no page here wants, since host can change its sheet.
 */
const STYLES_HOST: readonly (readonly [string, string])[] = [
  ['the Claude host', ':root{color-scheme:light}' +
    'body{margin:0;padding:0;font:14px "Noto Serif UI",serif;background:#fff;color:#000}' +
    'img{max-width:100%}[hidden]:not([hidden=until-found i]){display:none!important}'],
  ['a host that sets all it can', ':root{color-scheme:dark;font-size:20px;line-height:2}' +
    'body{margin:9px;padding:9px;font:italic 700 20px/1.6 "Noto Serif UI",serif;' +
    'background:#fff;color:#000;display:flex;letter-spacing:1px;word-spacing:3px;' +
    'text-align:center;text-indent:5px;text-transform:uppercase;white-space:pre}'],
];

/** Define one state of page: act that opens it, and proof that it stands open. */
interface StateStyled {
  name: string;
  open: () => void;
  isOpen: () => boolean;
}

/** List states whose every box is read under each style: each opens one more part of page.
 *
 *  Shut parts stand in document too, so count of elements cannot tell that state opened.
 */
const STATES_STYLED: readonly StateStyled[] = [
  { name: 'opening view', open: () => undefined, isOpen: () => nimSceneCount() > 0 },
  {
    name: 'every section',
    open: () => {
      document.getElementById('button-drawer')?.click();
      const shut = document.querySelectorAll('#drawer .section:not(.open) .section-header');
      for (const header of shut) (header as HTMLElement).click();
    },
    isOpen: () => document.querySelector('#drawer.open .section.open') !== null &&
      document.querySelector('#drawer .section:not(.open)') === null,
  },
  {
    name: 'editor of a new object',
    open: () => document.getElementById('button-add')?.click(),
    isOpen: () => session_edit !== null,
  },
  {
    name: 'help',
    open: () => document.getElementById('button-help')?.click(),
    isOpen: () => document.querySelector('#help-panel.show') !== null,
  },
];

/** Define what host's style moved in one state. */
interface ReadingStyled {
  elements: number;
  names: number;
  moved: number;
  restyled: number;
}

/** Read every box, and every property `style` names, with that style above page's and without.
 *
 *  Both readings are of one task, so nothing but style can part them.
 */
async function readUnder(page: Page, style: string): Promise<ReadingStyled> {
  return page.evaluate((text) => {
    const sheet = document.createElement('style');
    sheet.textContent = text;
    document.head.prepend(sheet);

    // Take each property host's rules name from rules themselves, as browser parsed them.
    const names = new Set(Array.from(sheet.sheet?.cssRules ?? [])
      .flatMap((rule) => (rule instanceof CSSStyleRule ? Array.from(rule.style) : [])));

    // Read root and body too, since host's rules name both.
    const root = document.documentElement;
    const elements = [root, document.body, ...document.body.querySelectorAll('*')];
    const readAll = (): { box: string; styles: string }[] => elements.map((element) => {
      const { x, y, width, height } = element.getBoundingClientRect();
      const computed = getComputedStyle(element);
      return {
        box: [x, y, width, height].join(' '),
        styles: Array.from(names, (name) => computed.getPropertyValue(name)).join('|'),
      };
    });
    const hosted = readAll();
    sheet.remove();
    const plain = readAll();
    return {
      elements: elements.length, names: names.size,
      moved: elements.filter((_, i) => hosted[i]?.box !== plain[i]?.box).length,
      restyled: elements.filter((_, i) => hosted[i]?.styles !== plain[i]?.styles).length,
    };
  }, style);
}

/** Assert no style above page's own moves box or changes property of any element, in any state.
 *
 *  Fault it pins: page left size of its base text to browser. Claude host's 14 pixels took its
 *  place, so fields of editor stood closer on published page than on window.
 */
export async function driveHostStyled(
  browser: Browser, url: string, size: { width: number; height: number },
): Promise<void> {
  const page = await browser.newPage({ viewport: size });
  await simulateClock(page);
  await page.goto(url);
  await waitUntil(page, () => typeof nimSceneCount === 'function' && nimSceneCount() > 0, null);

  // Read each state under each style, and keep verdict of each style across states.
  const stands = STYLES_HOST.map(() => ({ is_kept: true, said: [] as string[] }));
  for (const state of STATES_STYLED) {
    await page.evaluate(state.open);
    await advanceFrames(page, 2);
    const is_open = await page.evaluate(state.isOpen);
    for (const [i, [, style]] of STYLES_HOST.entries()) {
      const read = await readUnder(page, style);
      const stand = stands[i];
      if (stand === undefined) continue;
      stand.is_kept &&= is_open && read.names > 0 && read.moved === 0 && read.restyled === 0;
      stand.said.push(is_open ? `${state.name}: ${read.moved} of ${read.elements} moved, ` +
        `${read.restyled} changed in ${read.names} properties` : `${state.name}: not open`);
    }
  }
  for (const [i, [host]] of STYLES_HOST.entries()) {
    report(
      `under the style of ${host}, each box stands as it does without it, at ${size.width} px`,
      stands[i]?.is_kept ?? false, stands[i]?.said.join('; ') ?? 'not read',
    );
  }
  await page.close();
}

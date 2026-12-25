// Checks that three font faces page embeds are drawn in three roles page declares, and that
//   Commit Mono's ligatures reach reader; not Nim because what is asked is browser's own
//   resolved style and its own text measurement, which Nim reaches only through glue that
//   would leave every expression here unchecked string.
//   Declared family is not drawn font face: stylesheet naming serif proves nothing where font face
//   never loaded, and stack falls through per character. So each role is checked twice --
//   what page asks for, and what reader gets, measured.

import type { Page } from '@playwright/test';
import { waitUntil } from './clock';
import { report } from './report';

/** Two rows of sequences, one per switch Commit Mono splits its ligatures across.
 *
 *  Arrows and comparisons come from author's opt-in sets alone; rest ride on `calt`, which
 *  browsers apply unasked. Checking one row would pass while other silently drew apart.
 */
const TEXT_SETS = '=> -> <- <= >= != ===';
const TEXT_CALT = '/* */ <> && || ?? :: ...';

/** Feature settings each row is drawn under, written out rather than left to inheritance.
 *
 *  Probe sits in page, so bare `font-feature-settings` would inherit what page sets on root
 *  and compare two identical pictures -- which is exactly how first version of this check
 *  passed while proving nothing.
 */
const FEATURES_SETS = '"calt" 1, "ss01" 1, "ss02" 1';
const FEATURES_CALT = '"calt" 1, "ss01" 0, "ss02" 0';
const FEATURES_NONE = '"calt" 0, "ss01" 0, "ss02" 0';

/** Font face each role is drawn in, by first family its stack names. */
const FONT_FACE_TITLE = 'Noto Serif UI';
const FONT_FACE_BODY = 'Noto Sans UI';
const FONT_FACE_CODE = 'Commit Mono UI';

/** Say first family of resolved stack, unquoted, for element selector names. */
async function familyOf(page: Page, selector: string): Promise<string> {
  return await page.evaluate((given) => {
    const element = document.querySelector(given);
    if (element === null) return '';
    const stack = window.getComputedStyle(element).fontFamily;
    return (stack.split(',')[0] ?? '').trim().replace(/^["']|["']$/g, '');
  }, selector);
}

/** Open drawer, so section heading and its count are laid out where they can be measured. */
async function openDrawer(page: Page): Promise<void> {
  await page.evaluate(() => {
    if (!drawer.classList.contains('open')) document.getElementById('button-drawer')?.click();
  });
  await waitUntil(page, () => drawer.classList.contains('open'), null);
}

/** Assert every embedded font face loaded, and that each of three roles resolves to its own.
 *
 *  Roles are checked on elements page builds rather than on probes, so rule is held against
 *  what reader meets: heading, body line and coefficient expression.
 */
export async function driveTypeRoles(page: Page): Promise<void> {
  await openDrawer(page);
  // Each font face asked its own status: `document.fonts.check` answers true where no font face
  //   matches at all, as where other set of font faces in family wins weight asked.
  const font_faces = await page.evaluate(() => [...document.fonts].map((font_face) => ({
    name: `${font_face.family.replace(/"/g, '')} ${font_face.weight}`, status: font_face.status,
  })));
  const unloaded = font_faces.filter((font_face) => font_face.status !== 'loaded')
    .map((font_face) => font_face.name);
  report(
    'every font face the page embeds is loaded, not merely named',
    font_faces.length > 0 && unloaded.length === 0,
    `${font_faces.length - unloaded.length} of ${font_faces.length} font faces loaded; unloaded ` +
      `${unloaded.length === 0 ? 'none' : unloaded.join(', ')}`,
  );

  const family_title = await familyOf(page, '.section-header');
  report(
    'a heading that names a section asks for the title font face',
    family_title === FONT_FACE_TITLE, `.section-header resolves to ${family_title || 'nothing'}`,
  );
  const family_body = await familyOf(page, 'body');
  report(
    'and body text asks for the interface font face',
    family_body === FONT_FACE_BODY, `body resolves to ${family_body || 'nothing'}`,
  );
  const family_count = await familyOf(page, '.objects-count');
  report(
    'and a figure inside that heading stays in the interface font face rather than inheriting it',
    family_count === FONT_FACE_BODY, `.objects-count resolves to ${family_count || 'nothing'}`,
  );
  const ids_figure = ['frametime', 'vertices', 'exceedance', 'exceedance-axis', 'act-edit'];
  const families = await Promise.all(ids_figure.map((id) => familyOf(page, `#diagnostic-${id}`)));
  report(
    'and each figure of the diagnostics asks for the mono font face, as on the desktop',
    families.every((family) => family === FONT_FACE_CODE),
    ids_figure.map((id, index) => `${id} ${families[index] || 'nothing'}`).join(', '),
  );
  const family_tab = await familyOf(page, '.help-tab');
  report(
    'and a control that names a view is a label, not a title',
    family_tab === '' || family_tab === FONT_FACE_BODY,
    `.help-tab resolves to ${family_tab || 'no tab built yet'}`,
  );
}

/** Assert heading is drawn in title font face, rather than only asking for it.
 *
 *  Asked in pixels rather than in widths, and that is second attempt worth recording: first
 *  compared heading's own width against canvas measuring same string in each font face, and it was
 *  wrong twice. Heading carries `letter-spacing`, which canvas does not, so live width sat
 *  above both figures; and two font faces measured `apply` at same 35.0 px anyway, so width could
 *  not have parted them even without that. Picture parts them whatever their advances.
 *  Heading is shot as page has it, then again with interface font face forced onto it: same picture
 *  twice means serif never arrived and stack fell through, which is exactly failure declared
 *  family cannot see.
 */
export async function driveTypeDrawn(page: Page): Promise<void> {
  await openDrawer(page);
  const shotWith = async (family: string): Promise<Buffer> => {
    await page.evaluate((given) => {
      const heading = document.querySelector('.section-header') as HTMLElement | null;
      if (heading !== null) heading.style.fontFamily = given;
    }, family);
    return await page.locator('.section-header').first().screenshot();
  };
  try {
    const drawn = await shotWith('');
    const sans = await shotWith('var(--sans)');
    report(
      'the heading is drawn in the title font face, in pixels rather than in what it asked for',
      !drawn.equals(sans),
      `${drawn.length} bytes as the page has it, ${sans.length} bytes forced to the interface`
        + ' font face',
    );
  } finally {
    await page.evaluate(() => {
      const heading = document.querySelector('.section-header') as HTMLElement | null;
      if (heading !== null) heading.style.fontFamily = '';
    });
  }
}

/** Draw probe in mono font face under one feature setting, and say its picture and its width. */
async function probeDrawn(
  page: Page, text: string, features: string,
): Promise<{ shot: Buffer, width: number }> {
  const width = await page.evaluate(([text, given]) => {
    let probe = document.getElementById('probe-ligature');
    if (probe === null) {
      probe = document.createElement('div');
      probe.id = 'probe-ligature';
      document.body.appendChild(probe);
    }
    probe.textContent = text ?? '';
    probe.style.cssText = 'position:fixed; left:8px; top:8px; z-index:99;'
      + ' font-family: var(--mono); font-size: 28px; color: #fff; background: #000;'
      + ` padding: 4px; white-space: pre; font-feature-settings: ${given ?? 'normal'};`;
    return probe.getBoundingClientRect().width;
  }, [text, features]);
  return { shot: await page.locator('#probe-ligature').screenshot(), width };
}

/** Assert both halves of Commit Mono's ligatures reach reader, and that they cost no column.
 *
 *  Font face splits them: `calt` carries most and is on unasked, while arrows and comparisons come
 *  from `ss01` and `ss02`, which are opt-in. Page asks for sets and protects `calt`, so both
 *  are checked -- arrow row against sets, and everything-off against `calt` alone, which is
 *  what would break where reset wrote `font-variant-ligatures: none` for crispness.
 *  Read in pixels, since monospace ligature keeps its columns by design and no width moves.
 */
export async function driveTypeLigatures(page: Page): Promise<void> {
  try {
    const sets = await probeDrawn(page, TEXT_SETS, FEATURES_SETS);
    const calt = await probeDrawn(page, TEXT_SETS, FEATURES_CALT);
    report(
      "the arrows and comparisons draw joined, which is Commit Mono's own opt-in sets",
      !sets.shot.equals(calt.shot),
      `\`${TEXT_SETS}\` drew ${sets.shot.length} bytes under ${FEATURES_SETS}`
        + ` and ${calt.shot.length} bytes with the sets off`,
    );
    const alive = await probeDrawn(page, TEXT_CALT, FEATURES_CALT);
    const dead = await probeDrawn(page, TEXT_CALT, FEATURES_NONE);
    report(
      'and the ligatures that ride on the default feature are still alive, not reset away',
      !alive.shot.equals(dead.shot),
      `\`${TEXT_CALT}\` drew ${alive.shot.length} bytes with \`calt\``
        + ` and ${dead.shot.length} bytes without it`,
    );
    report(
      'and no ligature costs a column, so mono text still lines up',
      Math.abs(sets.width - calt.width) < 0.5 && Math.abs(alive.width - dead.width) < 0.5,
      `${sets.width.toFixed(1)} px against ${calt.width.toFixed(1)} px, and`
        + ` ${alive.width.toFixed(1)} px against ${dead.width.toFixed(1)} px`,
    );
  } finally {
    await page.evaluate(() => { document.getElementById('probe-ligature')?.remove(); });
  }
}

/** Assert page declares its doctype and charset, so copy opened from file reads as host shows it.
 *
 *  Host wraps published page in skeleton that declares both; file copy has only what page
 *  says. Without either it rendered in quirks mode and decoded as Windows-1252, so arrow of
 *  crossing rows came out as three other letters.
 *  Arrow compared against escape written here, since page's own strings decode same way.
 */
export async function driveTypeDecoded(page: Page): Promise<void> {
  const seen = await page.evaluate(() => ({
    mode: document.compatMode,
    charset: document.characterSet,
    label: document.getElementById('diagnostic-crossing-to-algebra')?.parentElement
      ?.querySelector('span')?.textContent ?? '',
  }));
  report(
    'the page declares its doctype and charset, so a copy opened from file reads its arrows',
    seen.mode === 'CSS1Compat' && seen.charset === 'UTF-8' && seen.label.includes('\u2192'),
    `${seen.mode}, ${seen.charset}, crossing row named "${seen.label}"`,
  );
}

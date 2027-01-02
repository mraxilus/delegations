// Checks over words page shows: language they are named in, catalogue they come from, and boxes
//   that hold them; not Nim because what is asked is what browser holds and lays out, which Nim
//   reaches only through glue that would leave every expression here unchecked string.
//   Boxes are measured on page of its own, whose every word is longer than catalogue holds it
//   (`tools/stretch.nim`). Another language runs longer, and box that English just fills cuts it.
//   Same page says which words no row of catalogue gave, since each that one gave stands between
//   two marks. Guard of build reads source, and word can reach page by way it does not read.

import type { Browser, Page } from '@playwright/test';
import { advance, advanceFrames, simulateClock } from './clock';
import { report } from './report';

/** Mark that opens each word catalogue gave, as `tools/stretch.nim` writes it. */
const MARK_OPENING = '«';

/** Widest that words may stand out of their box before they count as cut, in pixels.
 *
 *  Layout rounds text to fractions of pixel, and italic or heavy letter leans past its advance.
 */
const PIXELS_OUT_MOST = 1.5;

/** Sizes each state is read on beside desk, each past one turn of page's layout.
 *
 *  Phone is narrowest this project lays page out for. Wide one still shows toggles that narrow
 *  one folds into menu, so its chips fill row most. Narrow window keeps drawer at its side.
 */
const SIZE_PHONE = { width: 320, height: 568 };
const SIZE_PHONE_WIDE = { width: 420, height: 800 };
const SIZE_NARROW = { width: 660, height: 600 };

/** Fewest texts states below show between them, so page that shows none cannot pass. */
const COUNT_READ_LEAST = 300;

/** Longest that Playwright tries to reach control, in milliseconds. */
const MILLISECONDS_REACH_MOST = 20_000;

/** Let page run this long where it shows readings, so slowest of them stand too. */
const MILLISECONDS_READINGS = 1000;

/** Tabs help has, one for each `help.HelpPath`. */
const TABS_HELP = 7;

/** Say what stands wrong with words shown right now: those cut, and those of no catalogue. */
interface Reading {
  /** Each text that leaves its box, as `<box>: <text>`. */
  cut: string[];
  /** Each word that stands outside marks, as `<box>: <text>`. */
  unlisted: string[];
  /** Texts read, so reading of page that shows none is no pass. */
  count: number;
}

/** Read every word shown right now, against box that holds it and mark that opens it. */
async function readWords(page: Page): Promise<Reading> {
  return page.evaluate(([mark, pixels_out]) => {
    const [cut, unlisted]: [string[], string[]] = [[], []];
    let count = 0;
    const isWords = (text: string): boolean => /[A-Za-z]{2}/.test(text);
    const nameOf = (element: Element): string =>
      element.id !== '' ? '#' + element.id
        : element.classList.length > 0 ? '.' + element.classList[0] : element.tagName;
    const isData = (element: Element): boolean => element.closest('[translate="no"]') !== null;

    /** Name first box that `rect` leaves, or none; scrolling box lets reader reach rest. */
    const boxLeft = (parent: Element, rect: DOMRect): string | null => {
      let is_block_seen = false;
      for (let box: Element | null = parent; box !== null; box = box.parentElement) {
        const style = getComputedStyle(box);
        if (style.display === 'inline' || style.display === 'contents') continue;
        const edge = box.getBoundingClientRect();
        if (edge.width < 1 || edge.height < 1) return null; // Folded shut, so nobody reads it.
        const is_clipping = style.overflowX !== 'visible' || style.overflowY !== 'visible';
        const is_out_across = rect.left < edge.left - pixels_out ||
          rect.right > edge.right + pixels_out;
        const is_out_down = rect.top < edge.top - pixels_out ||
          rect.bottom > edge.bottom + pixels_out;
        const is_scrolled = ['auto', 'scroll'].includes(style.overflowY);
        // Nearest box is one words wear, and holds them whole; one above matters where it clips.
        if (!is_block_seen || is_clipping) {
          if (is_out_across || (is_out_down && !is_scrolled)) return nameOf(box);
        }
        is_block_seen = true;
        if (is_scrolled) return null;
        if (style.position === 'fixed') break;
      }
      const is_seen = rect.left >= -pixels_out && rect.top >= -pixels_out &&
        rect.right <= window.innerWidth + pixels_out &&
        rect.bottom <= window.innerHeight + pixels_out;
      return is_seen ? null : 'window';
    };

    const walk = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    while (walk.nextNode()) {
      const [node, parent] = [walk.currentNode, walk.currentNode.parentElement];
      const text = (node.textContent ?? '').trim();
      if (parent === null || text === '' || ['SCRIPT', 'STYLE'].includes(parent.tagName)) continue;
      if (isWords(text) && !text.startsWith(mark) && !isData(parent)) {
        unlisted.push(nameOf(parent) + ': ' + text);
      }
      if (!parent.checkVisibility({ opacityProperty: true, visibilityProperty: true })) continue;
      if (parent.tagName === 'OPTION') continue; // Laid out by browser's own list.
      if (!isWords(text) || isData(parent)) continue; // Name reader gave may end in ellipsis.
      const range = document.createRange();
      range.selectNodeContents(node);
      // Line stands as tall as its own `line-height`, not as font face's box, which is taller
      //   where lines are set tight.
      const height_line = parseFloat(getComputedStyle(parent).lineHeight);
      const rects = [...range.getClientRects()].filter((rect) => rect.width > 0).map((rect) => {
        const height = Number.isFinite(height_line)
          ? Math.min(height_line, rect.height) : rect.height;
        return new DOMRect(rect.x, rect.y + (rect.height - height) / 2, rect.width, height);
      });
      if (rects.length === 0) continue;
      count += 1;
      const box = rects.map((rect) => boxLeft(parent, rect)).find((one) => one !== null);
      if (box !== undefined) cut.push(box + ': ' + text);
    }

    // Words that stand in no text: what screen reader says, and what style sheet adds.
    for (const element of document.body.querySelectorAll('*')) {
      if (isData(element)) continue;
      for (const name of [
        'alt', 'aria-description', 'aria-label', 'aria-roledescription', 'aria-valuetext',
        'placeholder', 'title',
      ]) {
        const text = element.getAttribute(name) ?? '';
        if (isWords(text) && !text.startsWith(mark)) {
          unlisted.push(nameOf(element) + ' ' + name + ': ' + text);
        }
      }
      for (const side of ['::before', '::after']) {
        const text = getComputedStyle(element, side).content.replace(/^"|"$/g, '');
        if (!['none', 'normal'].includes(text) && isWords(text) && !text.startsWith(mark)) {
          unlisted.push(nameOf(element) + side + ': ' + text);
        }
      }
      // Field cannot wrap what it says while empty, so its own width has to hold it.
      if (element instanceof HTMLInputElement && element.placeholder !== '' &&
          element.value === '' &&
          element.checkVisibility({ opacityProperty: true, visibilityProperty: true })) {
        const style = getComputedStyle(element);
        const context = document.createElement('canvas').getContext('2d');
        if (context === null) throw new Error('Canvas has no context.');
        context.font = `${style.fontWeight} ${style.fontSize} ${style.fontFamily}`;
        const inner = element.clientWidth - parseFloat(style.paddingLeft) -
          parseFloat(style.paddingRight);
        if (context.measureText(element.placeholder).width > inner + pixels_out) {
          cut.push(nameOf(element) + ' placeholder: ' + element.placeholder);
        }
      }
    }

    // Heading that runs under chips can still be pressed below them, so press alone passes it.
    //   Part that its drawer has scrolled out of sight is under nothing.
    const chips = [...document.querySelectorAll('.chip-row button')]
      .filter((chip) => chip.checkVisibility()).map((chip) => chip.getBoundingClientRect());
    for (const heading of document.querySelectorAll('.section-header')) {
      const box = heading.getBoundingClientRect();
      const top = Math.max(box.top, heading.closest('.drawer')?.getBoundingClientRect().top ?? 0);
      if (box.bottom > top && chips.some((chip) =>
        chip.left < box.right && box.left < chip.right &&
          chip.top < box.bottom - pixels_out && top < chip.bottom - pixels_out)) {
        cut.push('.chip-row over heading: ' + (heading.textContent ?? '').trim());
      }
    }
    return { cut, unlisted, count };
  }, [MARK_OPENING, PIXELS_OUT_MOST] as const);
}

/** Wait until page has drawn whatever last act set off, transitions included. */
async function settle(page: Page): Promise<void> {
  await advanceFrames(page, 3);
  await page.evaluate(async () => {
    await Promise.all(document.getAnimations().map((one) => one.finished.catch(() => undefined)));
  });
}

/** Click control, wherever page scrolled it to.
 *
 *  Playwright gives up on control that stays covered or out of window; its limit is far past what
 *  slow machine needs, so it decides no verdict on control that can be reached.
 */
async function press(page: Page, selector: string): Promise<void> {
  await page.click(selector, { timeout: MILLISECONDS_REACH_MOST });
  await settle(page);
}

/** Open one section of drawer and shut every other, so each stands at top of its own. */
async function openSection(page: Page, name: string): Promise<void> {
  for (const other of ['apply', 'diagnostics', 'objects', 'view']) {
    const section = `.section[data-section="${other}"]`;
    const is_open = await page.evaluate(
      (given) => document.querySelector(given)?.classList.contains('open') ?? false, section,
    );
    if (is_open !== (other === name)) await press(page, `${section} .section-header`);
  }
}

/** State of page: name it is told by, and acts that reach it from state before it. */
type State = readonly [string, (page: Page) => Promise<void>];

/** Each tab of help, opened in turn. */
const STATES_HELP: readonly State[] = [...Array(TABS_HELP).keys()].map((index) => [
  `tab ${index + 1} of the help`,
  async (page) => press(page, `.help-tab:nth-child(${index + 1})`),
]);

/** Each state of page whose words are read, in order one is reached from other. */
const STATES: readonly State[] = [
  ['the page as it opens', async (page) => advance(page, MILLISECONDS_READINGS)],
  ['the top menu', async (page) => press(page, '#button-menu')],
  // Scene and not image, whose encoding ends whenever it does and then says so over next state.
  ['the outcome of an act', async (page) => {
    await press(page, '#button-save-scene');
    await press(page, '#button-menu');
    if (await page.$('#toast.show') === null) throw new Error('No message stands.');
  }],
  ['the link that waits after a save', async (page) => {
    await page.evaluate(() => toastWithLink(
      nimSceneReadyMessage(5), '#', nimWording(Wording.NameFileScene), nimLinkSaving('scene'),
      'data:image/gif;base64,R0lGODlhAQABAAAAACwAAAAAAQABAAA=',
    ));
    await settle(page);
  }],
  ['the help', async (page) => {
    await press(page, '.toast-dismiss');
    await press(page, '#button-help');
  }],
  ...STATES_HELP,
  ['the objects, searched past every one', async (page) => {
    await press(page, '#help-close');
    await press(page, '#button-drawer');
    await openSection(page, 'objects');
    await page.fill('#objects-search-field', 'nothing');
    await settle(page);
  }],
  ['the objects, with one open for edit', async (page) => {
    await page.fill('#objects-search-field', '');
    await settle(page);
    await press(page, '.object-edit-toggle');
  }],
  ['the apply section', async (page) => {
    await press(page, '.object-edit-cancel');
    await openSection(page, 'apply');
  }],
  ['the view section', async (page) => openSection(page, 'view')],
  ['the diagnostics, with every branch open', async (page) => {
    await openSection(page, 'diagnostics');
    for (const node of await page.$$('.diagnostic-node:not(.open) > .diagnostic-parent')) {
      if (await node.isVisible()) await node.click();
    }
    await advance(page, MILLISECONDS_READINGS);
  }],
  ['the menu over a selection, and its picker', async (page) => {
    await press(page, '#button-drawer');
    await page.evaluate(() => {
      selectOnly(nimSceneHandles()[0] ?? 0, null);
      refreshSelectionMenu(null);
    });
    await settle(page);
    await press(page, '#selection-menu-apply');
  }],
];

/** Read every state of stretched page at one size, each named by state it was read in. */
async function readStretched(
  browser: Browser, url: string, size: { width: number; height: number },
): Promise<Reading> {
  const page = await browser.newPage({ viewport: size });
  await simulateClock(page); // Message leaves by timer of page, and slow machine would miss it.
  await page.goto(url);
  const read: Reading = { cut: [], unlisted: [], count: 0 };
  for (const [state, reach] of STATES) {
    // Control that no pointer can reach is box that left window, or that another one covers.
    const refusal = await reach(page).then(() => null, (error: unknown) => String(error));
    if (refusal !== null) {
      read.cut.push(`${state}: not reached, ${refusal.split('\n')[0] ?? ''}`);
      break;
    }
    const reading = await readWords(page);
    read.count += reading.count;
    read.cut.push(...reading.cut.map((one) => `${state}: ${one}`));
    read.unlisted.push(...reading.unlisted);
  }
  await page.close();
  return read;
}

/** Assert no box cuts longer words, and every word comes from catalogue, at every size.
 *
 *  Sizes are read side by side, since no verdict here turns on time; reports keep their order.
 */
async function driveStretched(
  browser: Browser, url: string,
  sizes: ReadonlyArray<readonly [string, { width: number; height: number }]>,
): Promise<void> {
  const readings = await Promise.all(sizes.map(async ([, size]) =>
    readStretched(browser, url, size)));
  for (const [index, [name]] of sizes.entries()) {
    const { cut, unlisted, count } = readings[index] ?? { cut: [], unlisted: [], count: 0 };
    report(
      `on ${name}, no box cuts words longer than the catalogue holds them`,
      count > COUNT_READ_LEAST && cut.length === 0,
      `${count} texts read in ${STATES.length} states, ${cut.length} cut` +
        cut.map((one) => `\n         ${one}`).join(''),
    );
    const names = [...new Set(unlisted)];
    report(
      `on ${name}, every word shown is one that the catalogue gave`,
      count > COUNT_READ_LEAST && names.length === 0,
      `${names.length} of no catalogue` + names.map((one) => `\n         ${one}`).join(''),
    );
  }
}

/** Assert reading refuses what it is for: box that cuts, and word that no row gave.
 *
 *  Page that cuts nothing and page nobody reads give same answer, so this one cuts on purpose.
 */
async function driveReadingRefuses(browser: Browser): Promise<void> {
  const page = await browser.newPage({ viewport: SIZE_PHONE });
  // Font face is whatever browser has: each row is cut, or held, by any of them.
  const row = (style: string, text: string): string =>
    `<div style="line-height: 1.2; ${style}">${text}</div>`;
  await page.setContent([
    row('', '«held whole, on as many lines as it takes: held whole, on as many lines»'),
    row('width: 60px; overflow: hidden; white-space: nowrap', '«clipped by its own box»'),
    row('width: 60px; white-space: nowrap', '«standing out of its own box»'),
    row('height: 20px; overflow: hidden', '«clipped under line one: ' + 'more '.repeat(20) + '»'),
    row('white-space: nowrap', '«past the edge of the window: ' + 'more '.repeat(20) + '»'),
    row('', 'of no catalogue'),
    row('', '<b translate="no">name that a reader gave</b>'),
  ].join(''));
  const reading = await readWords(page);
  await page.close();
  report(
    'the reading of words refuses each box that cuts, and a word of no catalogue',
    reading.count === 6 && reading.cut.length === 4 && reading.unlisted.length === 1 &&
      reading.cut.every((one) => !one.includes('held whole')),
    `${reading.cut.length} of 4 cut, ${reading.unlisted.length} of 1 of no catalogue, ` +
      `${reading.count} read`,
  );
}

/** Assert page names its language on root, and on each outermost element of its own.
 *
 *  Host that publishes page writes `html` element itself, so markup cannot name it there, and
 *  host may write it again: element of page's own then still says what language it is in.
 */
async function driveLanguageNamed(page: Page): Promise<void> {
  const named = await page.evaluate(() => ({
    root: document.documentElement.lang,
    unnamed: [...document.body.children]
      .filter((element) => !['SCRIPT', 'STYLE'].includes(element.tagName))
      .filter((element) => element.getAttribute('lang') !== document.documentElement.lang)
      .map((element) => element.id || element.className || element.tagName),
    count: document.body.children.length,
  }));
  report(
    'the page names its language on its root, and on each outermost element of its own',
    named.root === 'en' && named.count > 5 && named.unnamed.length === 0,
    `root "${named.root}", ${named.count} outermost elements, unnamed ${named.unnamed.length}`,
  );
}

/** Drive checks over words that page shows, and over page whose words are longer. */
export async function driveWords(
  browser: Browser, url: string, size: { width: number; height: number }, url_stretched: string,
): Promise<void> {
  const page = await browser.newPage({ viewport: size });
  await page.goto(url);
  await driveLanguageNamed(page);
  await page.close();
  await driveReadingRefuses(browser);
  await driveStretched(browser, url_stretched, [
    ['a desk', size], ['a narrow window', SIZE_NARROW], ['a wide phone', SIZE_PHONE_WIDE],
    ['a phone', SIZE_PHONE],
  ]);
}

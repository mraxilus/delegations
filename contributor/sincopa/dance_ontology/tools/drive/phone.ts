// Hold that page of app shows what its core says and tells core what person wants, on built page
//   with core that app has and bands that stand in for real ones; not Nim because question is
//   browser's own, asked through Playwright's API, which Nim reaches only through glue that would
//   leave every expression run inside page unchecked string.
//   Core and bands are `phone/stand_ins.nim`, and time goes by only as test says.
//     So nothing here waits for time but page, which asks core few times each second.
//   Page runs in frame of its own, and core outside it, as app holds core outside its view.
//     So page can be thrown away and opened anew while recording goes on, as Android does.
//     Cost: page has address of frame here, and that of file on phone.

import type { Browser, Frame, Page } from '@playwright/test';
import { readFileSync } from 'node:fs';
import { overflow } from './longer';

/** Handles that stand-ins give test. */
type Night = {
  run: (seconds: number) => void;
  near: (band: number, isNear: boolean) => void;
  press: (band: number) => void;
  lose: (share: number) => void;
  trouble: (notice: string, detail: string) => void;
  radio: (isOn: boolean) => void;
  mute: (isOn: boolean) => void;
  unplace: () => void;
  sizes: () => string[];
};

declare global {
  interface Window {
    night: Night;
    phone: { ask: (line: string) => string };
    fills: number;
    asks: number;
  }
}

/** Page as `pages` writes it, which app carries. */
const PAGE = 'build/phone/phone.html';

/** Script that holds core and bands. */
const STAND_INS = 'build/phone/stand_ins.js';

/** Widths of phones: narrow one, usual one, and wide one. */
const WIDTHS = [320, 360, 412];

/** Band that goes out of reach while recording runs. */
const GONE = 2;

/** Milliseconds that page has to show what core says: it asks four times each second. */
const PATIENCE = 5000;


/** Throw where law does not hold. */
function check(holds: boolean, law: string, got: unknown): void {
  if (!holds) throw new Error(`Phone: ${law}; got \`${String(got)}\`.`);
}


/** Let seconds go by, for bands and for core. */
async function run(page: Page, seconds: number): Promise<void> {
  await page.evaluate((seconds) => { window.night.run(seconds); }, seconds);
}


/** Wait until part of page says what law asks. */
async function says(book: Frame, part: string, law: RegExp): Promise<void> {
  await book.waitForFunction(({ part, law }) =>
    new RegExp(law).test(document.querySelector(part)?.textContent ?? ''),
  { part, law: law.source }, { timeout: PATIENCE }).catch(async () => {
    check(false, `\`${part}\` says ${law.source}`, await book.textContent(part));
  });
}


/** Wait until recording stands so. */
async function stands(book: Frame, phase: string): Promise<void> {
  await book.waitForSelector(`html[data-phase="${phase}"]`, { timeout: PATIENCE });
}


/** Wait until page asked core so often. */
async function asked(book: Frame, times: number): Promise<void> {
  const before = await book.evaluate(() => window.asks);
  await book.waitForFunction((least) => window.asks >= least, before + times,
    { timeout: PATIENCE });
}


/** Name part of card, whose place counts from one. */
function onCard(place: number, part: string): string {
  return `#cards > .card:nth-child(${place}) ${part}`;
}


/** Open page anew, as phone does once it threw page away. */
async function open(page: Page): Promise<Frame> {
  await page.evaluate((text) => {
    document.querySelector('iframe')!.srcdoc = text;
  }, readFileSync(PAGE, 'utf8'));
  const book = page.frames()[1]!;
  await book.waitForSelector('html[data-phase]', { timeout: PATIENCE });
  return book;
}


/** Hold words inside page, at each width of phone and with longer words than table holds. */
async function holdWidths(page: Page, book: Frame, moment: string): Promise<void> {
  for (const width of WIDTHS) {
    await page.setViewportSize({ width, height: 800 });
    const over = await overflow(book);
    check(over <= 0, `longer words stay on page ${width} wide, ${moment}`, over);
  }
}


/** Hold page of app as built; throw where law fails. */
export async function holdPhone(browser: Browser, _hosted: string): Promise<void> {
  const page = await browser.newPage({ viewport: { width: 360, height: 800 } });
  const errors: string[] = [];
  page.on('pageerror', (error) => errors.push(error.message));
  await page.addInitScript(() => {
    if (window === window.top) return;
    window.asks = 0;
    window.phone = {
      ask: (line) => {
        window.asks += 1;
        return window.top!.phone.ask(line);
      },
    };
    const fill = CanvasRenderingContext2D.prototype.fillRect;
    window.fills = 0;
    CanvasRenderingContext2D.prototype.fillRect = function count(...box) {
      window.fills += 1;
      fill.apply(this, box);
    };
  });
  await page.setContent('<style>body { margin: 0; } iframe { border: 0; display: block; ' +
    'width: 100vw; height: 100vh; }</style><iframe></iframe>');
  await page.addScriptTag({ path: STAND_INS });
  let book = await open(page);
  await says(book, '#version', /^App \d+, with band program \d+$/);

  // Add bands that search hears: one that is pressed joins, and next one comes under finger.
  await run(page, 1);
  await book.waitForSelector('#heard button');
  const next = await book.innerText('#heard > :nth-child(2) > span');
  const before = await book.locator('#heard button').first().boundingBox();
  await book.click('#heard > :nth-child(2) > button');
  await says(book, onCard(1, '.name'), new RegExp(`^${next}$`));
  await book.waitForFunction(() => document.querySelectorAll('#heard button').length === 3);
  const after = await book.locator('#heard button').first().boundingBox();
  check(before!.y === after!.y, 'list of bands stands still as one joins', after!.y);
  for (let left = 3; left > 0; left -= 1) {
    await book.click('#heard > :first-child > button');
    await book.waitForFunction((left) =>
      document.querySelectorAll('#heard button').length === left - 1, left);
  }
  await run(page, 5);
  for (const place of [1, 2, 3, 4]) {
    await says(book, onCard(place, '.state'), /^Nothing lost, up to date$/);
  }
  await holdWidths(page, book, 'before recording');

  // Swap two limbs by choosing one of them.
  const limb = (place: number): Promise<string> => book.inputValue(onCard(place, '.limb'));
  const [first, second] = [await limb(1), await limb(2)];
  await book.selectOption(onCard(1, '.limb'), second);
  await book.waitForFunction(({ part, first }) =>
    (document.querySelector(part) as HTMLSelectElement).value === first,
  { part: onCard(2, '.limb'), first }, { timeout: PATIENCE });
  check(await limb(1) === second, 'card shows limb that person chose', await limb(1));

  // Ask about place before first night, and show what person answers phone.
  check(await book.isVisible('#place') && await book.isChecked('#place'),
    'page says before first night that it keeps place', 'nothing');
  await page.evaluate(() => { window.night.unplace(); });
  await book.waitForFunction(() => !(document.querySelector('#place') as HTMLInputElement).checked,
    undefined, { timeout: PATIENCE });

  // Think better of recording that phone never let begin, then record.
  await book.click('#go');
  await stands(book, 'Starting');
  await book.click('#go');
  await stands(book, 'Idle');
  await run(page, 1);
  await stands(book, 'Idle');
  await book.click('#go');
  await stands(book, 'Starting');
  await run(page, 12);
  await stands(book, 'Recording');
  await says(book, '#elapsed', /^0:00:1[12]$/);
  await says(book, '#stand', /^Sound −\d+ dB, battery 80%, \d+ MB$/);
  check(await book.isHidden('#muted'), 'page tells of no muted sound where none is', 'shown');

  // Draw strip for new packets alone.
  await asked(book, 2);
  await book.evaluate(() => { window.fills = 0; });
  await asked(book, 2);
  const idle = await book.evaluate(() => window.fills);
  await run(page, 1);
  await book.waitForFunction(() => window.fills > 0, undefined, { timeout: PATIENCE });
  check(idle === 0, 'strip is drawn for new packets alone', idle);
  await holdWidths(page, book, 'while it records');

  // Throw page away, and open it anew: recording went on, and page shows it at once.
  book = await open(page);
  await stands(book, 'Recording');
  await run(page, 2);
  await says(book, '#elapsed', /^0:00:1[45]$/);
  check(await book.locator('#cards > .card').count() === 4, 'page finds its bands again', 'fewer');

  // Tell of band that is out of reach, and of film that broke, which goes once person acts.
  await page.evaluate((band) => { window.night.near(band, false); }, GONE);
  await run(page, 3);
  const away = '#cards > .card[data-standing="Broken"]';
  await says(book, `${away} .state`, /^Out of reach\./);
  await page.evaluate(() => { window.night.trouble('FilmBroke', 'camera in use'); });
  await says(book, '#notice', /^The film stopped\. .*camera in use$/);
  await book.click('#film');
  await book.waitForSelector('#notice', { state: 'hidden', timeout: PATIENCE });
  await run(page, 1);
  await says(book, '#film', /^End the film$/);

  // Tell how long phone muted its microphone.
  await page.evaluate(() => { window.night.mute(true); });
  await run(page, 3);
  await page.evaluate(() => { window.night.mute(false); });
  await says(book, '#muted', /^The phone muted the microphone for [23] seconds\.$/);

  // Stop, wait for band that is away, and save once it told what it held.
  await book.click('#go');
  await stands(book, 'Waiting');
  await says(book, '#go', /^Save without waiting$/);
  await holdWidths(page, book, 'while it waits');
  await run(page, 5);
  await stands(book, 'Waiting');
  await page.evaluate((band) => { window.night.near(band, true); }, GONE);
  await run(page, 10);
  await stands(book, 'Idle');
  const kept = await book.innerText('#kept-line');
  const sizes = await page.evaluate(() => window.night.sizes());
  check(/^Saved in Downloads, folder Dance: .*, 0:00:[12]\d, \d+ MB\.$/.test(kept),
    'page says what it saved', kept);
  await says(book, '#kept-muted', /^The phone muted the microphone for [23] seconds\.$/);
  check(await book.locator('#kept-bands li').count() === 4, 'page counts each band', 'fewer');
  check(sizes.length === 2 && sizes.every((size) => Number(size.split(' ').at(-1)) > 1000),
    'disk has bands and sound', sizes.join());
  await holdWidths(page, book, 'after it saved');

  // Give band newer program, whose button has to be pressed once band is long awake.
  await run(page, 120);
  await book.click(onCard(1, '.renew'));
  await run(page, 1);
  await says(book, onCard(1, '.state'), /^Press the button on the band once\./);
  const name = await book.innerText(onCard(1, '.name'));
  await page.evaluate((band) => { window.night.press(band); }, Number(name.at(-1)));
  await run(page, 2);
  await says(book, onCard(1, '.state'), /^Updating, \d+%\./);
  await run(page, 60);
  await says(book, onCard(1, '.state'), /^Nothing lost, up to date$/);
  await book.waitForSelector(onCard(1, '.older'), { state: 'hidden', timeout: PATIENCE });
  check(await book.isVisible(onCard(2, '.older')), 'other bands keep offer of program', 'none');

  // Take band off, and say that Bluetooth is off.
  await book.click(onCard(1, '.remove'));
  await book.waitForFunction(() => document.querySelectorAll('#cards > .card').length === 3,
    undefined, { timeout: PATIENCE });
  await page.evaluate(() => { window.night.radio(false); });
  await says(book, '#notice', /^Bluetooth is off\./);
  check(await book.isHidden('#search'), 'nobody looks for bands without Bluetooth', 'shown');

  check(errors.length === 0, 'page raises nothing', errors.join('; '));
  await page.close();
  console.log('Held page of app through recording with four bands, page opened anew in middle, ' +
    'band out of reach, and update of band.');
}

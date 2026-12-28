// Hold that recorder puts each band on its card, records through loss of radio, and saves file of
//   it, on built page with bands that stand in for real ones; not Nim because question is browser's
//   own, asked through Playwright's API, which Nim reaches only through glue that would leave every
//   expression run inside page unchecked string.
//   Stand-ins run code of real boards, and time goes by only as test says
//       (`recorder/stand_ins.nim`).
//     So nothing here waits for time but link that is tried again, once each second.
//   File lands in `build/recorder/drive.bands`, and `tools/heard.nim` holds each reading in it.
//   Page is read as person opens it, from file, and never as host serves it.

import type { Browser, Page } from '@playwright/test';
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

/** Handles that stand-ins give test. */
type Bands = {
  run: (seconds: number) => void;
  choose: (band: number | null) => void;
  part: (band: number, isGone: boolean) => void;
  limbs: number[];
};

declare global {
  interface Window { bands: Bands; fills: number }
}

/** Page as `pages` writes it, which person opens from disk. */
const PAGE = 'build/recorder/recorder.html';

/** Script that puts stand-ins where page looks for Bluetooth. */
const STAND_INS = 'build/recorder/stand_ins.js';

/** Place of saved file, and seconds that it holds; copied in `tools/build.nim`. */
const [RECORDED, SECONDS] = ['build/recorder/drive.bands', 45];

/** Band that goes out of reach, and moments of recording at which it goes and comes back. */
const [GONE, GOES, COMES] = [2, 20, 25];

/** Cards, one for each band. */
const PLACES = [0, 1, 2, 3];

/** Share of its length by which each text grows, as other language may ask. */
const LONGER = 0.4;


/** Throw where law does not hold. */
function check(holds: boolean, law: string, got: unknown): void {
  if (!holds) throw new Error(`Recorder: ${law}; got \`${String(got)}\`.`);
}


/** Let seconds go by, one at time, so page draws between them. */
async function run(page: Page, seconds: number): Promise<void> {
  for (let second = 0; second < seconds; second += 1) {
    await page.evaluate(() => { window.bands.run(1); });
  }
}


/** Wait until card says that its band stands so. */
async function stands(page: Page, place: number, standing: string): Promise<void> {
  await page.waitForSelector(`#card-${place}-card[data-standing="${standing}"]`, { timeout: 5000 });
}


/** Choose band in stead of person, and press button of card. */
async function connect(page: Page, place: number, band: number | null): Promise<void> {
  await page.evaluate((band) => { window.bands.choose(band); }, band);
  await page.click(`#card-${place}-connect`);
}


/** Read limb that each band was told. */
async function limbs(page: Page): Promise<string> {
  return await page.evaluate(() => window.bands.limbs.join());
}


/** Hold recorder on page as built; throw where law fails. */
export async function holdRecorder(browser: Browser, _hosted: string): Promise<void> {
  const page = await browser.newPage({ viewport: { width: 1180, height: 1000 } });
  const errors: string[] = [];
  page.on('pageerror', (error) => errors.push(error.message));
  await page.addInitScript({ path: STAND_INS });
  await page.addInitScript(() => {
    const fill = CanvasRenderingContext2D.prototype.fillRect;
    window.fills = 0;
    CanvasRenderingContext2D.prototype.fillRect = function count(...box) {
      window.fills += 1;
      fill.apply(this, box);
    };
  });
  await page.goto(pathToFileURL(PAGE).href);

  // Say why nothing can start, and why band did not come.
  check(await page.isDisabled('#start'), 'nothing records before some band is linked', 'enabled');
  await connect(page, 0, null);
  const none = await page.innerText('#card-0-state');
  await connect(page, 0, 0);
  await stands(page, 0, 'Linked');
  await connect(page, 1, 0);
  await page.waitForFunction(() =>
    document.getElementById('card-1-state')?.textContent !== '' &&
    document.getElementById('card-1-card')?.dataset['standing'] === 'Empty');
  const twice = await page.innerText('#card-1-state');
  check(none !== twice && none !== '' && twice !== '', 'each refusal has words of its own', twice);

  // Link each band, and tell it limb of its card.
  for (const place of PLACES.slice(1)) {
    await connect(page, place, place);
    await stands(page, place, 'Linked');
  }
  check(await limbs(page) === '1,2,3,4', 'each band is told limb of its card', await limbs(page));

  // Record while one band goes out of reach and comes back.
  await page.click('#start');
  await run(page, GOES);
  await page.evaluate((band) => { window.bands.part(band, true); }, GONE);
  await stands(page, GONE, 'Broken');
  await run(page, COMES - GOES);
  await page.evaluate((band) => { window.bands.part(band, false); }, GONE);
  await stands(page, GONE, 'Linked');
  await run(page, SECONDS - COMES);
  check(await page.isDisabled('#wearing') && await page.isDisabled('#card-0-move') &&
    await page.isDisabled('#card-0-remove'), 'no band moves while it records', 'enabled');
  const [download] = await Promise.all([page.waitForEvent('download'), page.click('#start')]);
  await download.saveAs(RECORDED);
  const name = download.suggestedFilename();
  check(/^dance \d{4}-\d\d-\d\d \d\d\.\d\d\.\d\d\.bands$/.test(name), 'file has its moment', name);
  const [again] = await Promise.all([page.waitForEvent('download'), page.click('#again')]);
  const copy = readFileSync(await again.path());
  check(copy.equals(readFileSync(RECORDED)), 'saving again saves same bytes', copy.length);

  // Move bands to other limbs.
  await page.selectOption('#wearing', '1');
  check(await limbs(page) === '1,2,5,6', 'choice moves each band', await limbs(page));
  await page.selectOption('#card-0-move', '3');
  check(await limbs(page) === '6,2,5,1', 'two bands swap their limbs', await limbs(page));

  // Draw nothing while nothing comes, and something once it does.
  const drawn = async (seconds: number): Promise<number> => {
    await page.evaluate(() => { window.fills = 0; });
    await run(page, seconds);
    await page.evaluate(async () => {
      for (let frame = 0; frame < 3; frame += 1) await new Promise(requestAnimationFrame);
    });
    return await page.evaluate(() => window.fills);
  };
  await drawn(0);
  const [idle, busy] = [await drawn(0), await drawn(1)];
  check(idle === 0 && busy > 0, 'strip is drawn for new packet alone', `${idle}, ${busy}`);

  // Keep words inside page, on small screen and with longer words than table holds.
  for (const width of [320, 700, 1180]) {
    await page.setViewportSize({ width, height: 900 });
    const over = await page.evaluate((longer) => {
      const kept = new Map<Text, string>();
      const main = document.querySelector('main')!;
      const walker = document.createTreeWalker(main, NodeFilter.SHOW_TEXT);
      while (walker.nextNode() !== null) {
        const text = walker.currentNode as Text;
        if (text.data.trim() === '') continue;
        kept.set(text, text.data);
        text.data += ` ${text.data.trim().slice(0, Math.ceil(text.data.length * longer))}`;
      }
      const over = document.documentElement.scrollWidth - window.innerWidth;
      for (const [text, data] of kept) text.data = data;
      return over;
    }, LONGER);
    check(over <= 0, `longer words stay on page ${width} wide`, over);
  }

  check(errors.length === 0, 'page raises nothing', errors.join('; '));
  await page.close();
  console.log(`Held recorder through ${SECONDS} s of four bands, one of them out of reach for ` +
    `${COMES - GOES} s, and saved it.`);
}

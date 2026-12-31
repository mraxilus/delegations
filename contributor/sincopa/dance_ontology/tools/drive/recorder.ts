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
  lose: (isLossy: boolean) => void;
  deafen: (band: number, isDeaf: boolean) => void;
  wake: (band: number) => void;
  hold: (band: number, isHeld: boolean) => void;
  fail: (band: number | null) => void;
  locks: () => number;
  limbs: number[];
  linked: boolean[];
};

declare global {
  interface Window { bands: Bands; fills: number }
}

/** Page as `pages` writes it, which person opens from disk. */
const PAGE = 'build/recorder/recorder.html';

/** Script that puts stand-ins where page looks for Bluetooth. */
const STAND_INS = 'build/recorder/stand_ins.js';

/** Places of saved files, and seconds that each holds; copied in `tools/build.nim`. */
const [RECORDED, SECONDS] = ['build/recorder/drive.bands', 45];
const [RECORDED_SHORT, SECONDS_SHORT] = ['build/recorder/drive_short.bands', 20];

/** Band that goes out of reach, and moments of recording at which it goes and comes back. */
const [GONE, GOES, COMES] = [2, 20, 25];

/** Band that hears no ask for gaps for while, though it is linked. */
const DEAF = 1;

/** Seconds that page waits for gaps of band that is there, by `capture/stops.nim`. */
const PATIENCE = 5;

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


/** Let radio lose nothing while seconds go by, so page closes each gap that it had. */
async function settle(page: Page, seconds: number): Promise<void> {
  await page.evaluate(() => { window.bands.lose(false); });
  await run(page, seconds);
  for (const place of PLACES) await says(page, `card-${place}-lost`, /^nothing lost$/);
  await page.evaluate(() => { window.bands.lose(true); });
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


/** Wait until bands were told these limbs, since each is told by write that takes time. */
async function told(page: Page, expected: string): Promise<void> {
  await page.waitForFunction((expected) => window.bands.limbs.join() === expected, expected,
    { timeout: 5000 }).catch(async () => {
    check(false, `bands are told limbs ${expected}`,
      await page.evaluate(() => window.bands.limbs.join()));
  });
}


/** Wait until part of card says what law asks. */
async function says(page: Page, id: string, law: RegExp): Promise<void> {
  await page.waitForFunction(({ id, law }) =>
    new RegExp(law).test(document.getElementById(id)?.textContent ?? ''),
  { id, law: law.source }, { timeout: 5000 }).catch(async () => {
    check(false, `\`${id}\` says ${law.source}`, await page.textContent(`#${id}`));
  });
}


/** Say whether page lets browser close it, by event that browser sends before that. */
async function closes(page: Page): Promise<boolean> {
  return page.evaluate(() => window.dispatchEvent(new Event('beforeunload', { cancelable: true })));
}


/** Do what ends recording, and keep file of it; give its name. */
async function saved(page: Page, act: () => Promise<void>, path: string): Promise<string> {
  const [download] = await Promise.all([page.waitForEvent('download', { timeout: 8000 }), act()]);
  await download.saveAs(path);
  return download.suggestedFilename();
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

  // Let band go that breaks off as it is linked, wherever its card is, so it can come again.
  await page.evaluate(() => { window.bands.hold(1, true); });
  await connect(page, 1, 1);
  await stands(page, 1, 'Joining');
  await page.selectOption('#card-0-move', '1');
  await page.evaluate(() => { window.bands.fail(1); window.bands.hold(1, false); });
  await stands(page, 0, 'Empty');
  await stands(page, 1, 'Linked');
  const linked = await page.evaluate(() => window.bands.linked.join());
  check(linked === 'true,false,false,false', 'band that failed is let go, and other stays', linked);
  await page.selectOption('#card-1-move', '0');
  await page.evaluate(() => { window.bands.fail(null); });

  // Link each band, and tell it limb of its card. One breaks off just as it is told.
  for (const place of PLACES.slice(1)) {
    if (place === GONE) {
      await connect(page, place, place);
      await stands(page, place, 'Linked');
      await page.evaluate((band) => {
        window.bands.part(band, true);
        window.bands.part(band, false);
      }, GONE);
    } else await connect(page, place, place);
    await stands(page, place, 'Linked');
  }
  await told(page, '1,2,3,4');
  await run(page, 5);
  await settle(page, 3);
  for (const place of PLACES) {
    await says(page, `card-${place}-readings`, /^(19|20|21)\d readings a second$/);
    await says(page, `card-${place}-behind`, /^up to date$/);
  }

  // Record while one band goes out of reach and comes back.
  await page.click('#start');
  await run(page, GOES);
  await page.evaluate((band) => { window.bands.part(band, true); }, GONE);
  await stands(page, GONE, 'Broken');
  await run(page, COMES - GOES);
  await page.evaluate((band) => { window.bands.part(band, false); }, GONE);
  await stands(page, GONE, 'Linked');
  await run(page, 1);
  await says(page, `card-${GONE}-behind`, /^\d+\.\d s behind$/);
  await run(page, SECONDS - COMES - 4);
  await settle(page, 3);
  await says(page, `card-${GONE}-behind`, /^up to date$/);
  check(await page.isDisabled('#wearing') && await page.isDisabled('#card-0-move') &&
    await page.isDisabled('#card-0-remove'), 'no band moves while it records', 'enabled');
  check(await page.evaluate(() => window.bands.locks()) === 1, 'screen stays on', 'none');
  check(await closes(page) === false, 'browser asks before it closes page that records', 'closes');
  const name = await saved(page, async () => { await page.click('#start'); }, RECORDED);
  check(/^dance \d{4}-\d\d-\d\d \d\d\.\d\d\.\d\d\.bands$/.test(name), 'file has its moment', name);
  const copy = await saved(page, async () => { await page.click('#again'); }, `${RECORDED}.copy`);
  check(copy === name && readFileSync(`${RECORDED}.copy`).equals(readFileSync(RECORDED)),
    'saving again saves same bytes', copy);
  await page.waitForFunction(() => window.bands.locks() === 0);
  check(await closes(page), 'page that saved its recording closes', 'asks');

  // Record anew, and stop while one band is away and other one leaves its gaps open.
  //   Page waits until first one has told all, and until gaps of other are closed.
  //   Gaps that are open before start close only after it, and belong to no recording.
  await page.evaluate((band) => { window.bands.deafen(band, true); }, DEAF);
  await run(page, 3);
  await page.click('#start');
  await run(page, 1);
  await page.evaluate((band) => {
    window.bands.deafen(band, false);
    window.bands.lose(false);
  }, DEAF);
  await run(page, 2);
  await says(page, `card-${DEAF}-lost`, /^nothing lost$/);
  await page.evaluate((band) => {
    window.bands.deafen(band, true);
    window.bands.lose(true);
  }, DEAF);
  await run(page, 1);
  await page.evaluate((band) => { window.bands.part(band, true); }, GONE);
  await run(page, 4);
  await page.click('#start');
  await page.waitForSelector('html[data-recorder="Waiting"]');
  await run(page, 1);
  await saved(page, async () => {
    // Lose nothing more, so page saves once each gap that it has is closed.
    await page.evaluate((band) => {
      window.bands.lose(false);
      window.bands.part(band, false);
    }, GONE);
    await stands(page, GONE, 'Linked');
    await run(page, 3);
    await says(page, `card-${DEAF}-lost`, /^\d+ packets lost$/);
    check(await page.getAttribute('html', 'data-recorder') === 'Waiting',
      'page waits for gaps of band that is there', 'saved');
    await page.evaluate((band) => { window.bands.deafen(band, false); }, DEAF);
    await run(page, SECONDS_SHORT - 12);
  }, RECORDED_SHORT);
  await page.evaluate(() => { window.bands.lose(true); });
  await page.waitForSelector('html[data-recorder="Idle"]');

  // Give up gaps that band never closes, few seconds after recording was stopped.
  await page.evaluate((band) => { window.bands.deafen(band, true); }, DEAF);
  await page.click('#start');
  await run(page, 3);
  await page.click('#start');
  await run(page, PATIENCE - 1);
  check(await page.getAttribute('html', 'data-recorder') === 'Waiting',
    'page gives gaps their seconds', 'saved');
  await saved(page, async () => { await run(page, 3); }, `${RECORDED}.copy`);
  await page.evaluate((band) => { window.bands.deafen(band, false); }, DEAF);

  // Save without band that never comes back, where person asks for that.
  await page.click('#start');
  await run(page, 1);
  await page.evaluate((band) => { window.bands.part(band, true); }, GONE);
  await page.click('#start');
  await page.waitForSelector('html[data-recorder="Waiting"]');
  await saved(page, async () => { await page.click('#start'); }, `${RECORDED}.copy`);
  await page.evaluate((band) => { window.bands.part(band, false); }, GONE);
  await stands(page, GONE, 'Linked');

  // Start strip anew with band that wakes anew, whose clock then starts from nought.
  await page.evaluate((band) => {
    window.bands.part(band, true);
    window.bands.wake(band);
    window.bands.part(band, false);
  }, GONE);
  await stands(page, GONE, 'Linked');
  const drawn = async (seconds: number): Promise<number> => {
    await page.evaluate(() => { window.fills = 0; });
    await run(page, seconds);
    await page.evaluate(async () => {
      for (let frame = 0; frame < 3; frame += 1) await new Promise(requestAnimationFrame);
    });
    return await page.evaluate(() => window.fills);
  };
  const strip = (): Promise<string> => page.evaluate((band) =>
    (document.getElementById(`card-${band}-strip`) as HTMLCanvasElement).toDataURL(), GONE);
  await drawn(2);
  const first = await strip();
  await drawn(1);
  check(await strip() !== first, 'strip moves on with band that woke anew', 'still');

  // Move bands to other limbs, faster than each can be told.
  await page.evaluate(() => {
    for (const [id, value] of [['wearing', '1'], ['card-2-move', '3']]) {
      const select = document.getElementById(id!) as HTMLSelectElement;
      select.value = value!;
      select.dispatchEvent(new Event('change', { bubbles: true }));
    }
  });
  await told(page, '1,2,6,5');
  await page.selectOption('#card-0-move', '3');
  await told(page, '6,2,1,5');

  // Draw nothing while nothing comes, and something once it does.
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

  // Take band off its card, which lets it go.
  await page.click('#card-0-remove');
  await stands(page, 0, 'Empty');
  const kept = await page.evaluate(() => window.bands.linked.filter(Boolean).length);
  check(kept === PLACES.length - 1, 'band that is taken off is let go', kept);

  check(errors.length === 0, 'page raises nothing', errors.join('; '));
  await page.close();
  console.log(`Held recorder through ${SECONDS} s of four bands, one of them out of reach for ` +
    `${COMES - GOES} s, and saved it.`);
}

// Hold part of Explorer that shows what each act costs, on built page and by real clicks; not Nim
//   because question is browser's own, asked through Playwright's API, which Nim reaches only
//   through glue that would leave every expression run inside page unchecked string.
//   Law has three parts:
//   - shut, part asks for no frame and writes no figure, whatever reader does (Article VII.4);
//   - open, each act that reader makes takes row of its own, and each stage takes one;
//   - shut again, it stops.
//   Figures come from real clock, as instrument reads it (Article IX.12). No limit on time
//     decides verdict: harness waits on row that act writes, and never on span of time.
//   Page is read at width of phone, where row that does not fit would push page sideways.

import type { Browser, Page } from '@playwright/test';
import { pathToFileURL } from 'node:url';
import { timePage } from './timers';

/** Width and height of phone, in CSS pixels, at which each row must fit. */
const VIEWPORT_PHONE = { width: 390, height: 844 };

/**
 * Acts that harness makes, each by message that names its row, with control that makes it.
 *   Move leaves twice, since `undo` and `reset` each need one to take back.
 */
const ACTS: ReadonlyArray<readonly [string, string]> = [
  ['ActView', '[data-action="view"][data-value="Atlas"]'],
  ['ActFilter', '[data-action="holds"][data-value="1"]'],
  ['ActStart', '[data-action="start"]'],
  ['ActLeave', '[data-action="move"]'],
  ['ActLand', ''],
  ['ActUndo', '[data-action="undo"]'],
  ['ActDrawing', '[data-action="drawing"][data-value="Overview"]'],
  ['ActLeave', '[data-action="move"]'],
  ['ActReset', '[data-action="reset"]'],
];

/** Stages that every act above ran, or Dance view did, by message that names each row. */
const STAGES = ['StagePicture', 'StageLists', 'StageText', 'StageParse', 'StageRestore'];

/** Read count of frames page asked for, and figures it shows. */
async function read(page: Page): Promise<{ frames: number; figures: string }> {
  return await page.evaluate(() => ({
    frames: window.timing.count_frames,
    figures: document.getElementById('figures')?.innerHTML ?? 'no element',
  }));
}


/**
 * Dance one move from first frame of Atlas, and wait until it ended.
 *   Move ends after it landed, and end is where page would write figures.
 */
async function dance(page: Page): Promise<void> {
  await page.click('[data-action="view"][data-value="Atlas"]');
  await page.click('[data-action="start"]');
  await page.click('[data-action="move"]');
  await page.waitForSelector('.history li');
  await page.evaluate(() => window.timing.settled());
  await page.evaluate(() => window.timing.painted());
}


/**
 * Open part while move plays, which must show that move once it ended.
 *   Timers are held, so part opens before move lands on any machine.
 */
async function openInMove(page: Page): Promise<void> {
  await page.click('[data-action="view"][data-value="Atlas"]');
  await page.click('[data-action="start"]');
  await page.evaluate(() => { window.timing.is_holding = true; });
  await page.click('[data-action="move"]');
  await page.click('#costs summary');
  await page.waitForSelector('#costs[open]');
  await page.evaluate(() => window.timing.release());
  await page.evaluate(() => window.timing.settled());
  for (const name of ['ActLand', 'Frames']) {
    await page.waitForSelector(`#figures [data-cost="${name}"]`);
  }
}


/**
 * Act while move plays, with part open; figures must wait for end of move.
 *   Written earlier, they are work inside frames that they tell of.
 *   Change of view, of drawing or of filter leaves move playing, so view stands for each here.
 */
async function actInMove(page: Page): Promise<void> {
  await page.click('[data-action="view"][data-value="Atlas"]');
  await page.click('[data-action="start"]');
  await page.evaluate(() => window.timing.painted());
  await page.evaluate(() => { window.timing.is_holding = true; });
  await page.click('[data-action="move"]');
  const before = await read(page);
  await page.click('[data-action="view"][data-value="Matrix"]');
  await page.evaluate(() => window.timing.painted());
  const during = await read(page);
  if (during.figures !== before.figures) {
    throw new Error('Figures wait for end of move; got them written while move played.');
  }
  await page.evaluate(() => window.timing.release());
  await page.evaluate(() => window.timing.settled());
  await page.waitForFunction((was) => document.getElementById('figures')?.innerHTML !== was,
    before.figures);
}


/** Read how often act ran, as its row says. */
async function runs(page: Page, name: string): Promise<string> {
  return await page.locator(`#figures [data-cost="${name}"] td`).first().innerText();
}


/**
 * Leave Dance view in middle of compound move, whose second half then draws nothing.
 *   Act that draws nothing is no act, and its time near nought would pull median down.
 */
async function leaveInMove(page: Page): Promise<void> {
  await page.click('#costs summary');
  await page.waitForFunction(() => document.getElementById('figures')?.innerHTML === '');
  await page.click('[data-action="view"][data-value="Atlas"]');
  await page.locator('[data-action="start"]').nth(1).click();
  await page.click('#costs summary');
  await page.waitForSelector('#figures p');
  await page.evaluate(() => { window.timing.is_holding = true; });
  await page.locator('[data-action="compound"]').first().click();
  await page.click('[data-action="view"][data-value="Atlas"]');
  await page.evaluate(() => window.timing.release());
  await page.evaluate(() => window.timing.settled());
  await page.waitForSelector('#figures [data-cost="ActLand"]');
  const count = await runs(page, 'ActLeave');
  if (count !== '1') {
    throw new Error(`Move that draws no start counts none; got \`${count}\` starts for one.`);
  }
}


/**
 * Dance compound move with motion reduced, which page tells as one change.
 *   So it draws once and counts once, where each half with motion lands by itself.
 */
async function danceReduced(page: Page): Promise<void> {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.click('#costs summary');
  await page.waitForFunction(() => document.getElementById('figures')?.innerHTML === '');
  await page.click('[data-action="view"][data-value="Atlas"]');
  await page.locator('[data-action="start"]').nth(1).click();
  await page.click('#costs summary');
  await page.waitForSelector('#figures p');
  await page.locator('[data-action="compound"]').first().click();
  await page.waitForSelector('#figures [data-cost="ActLand"]');
  const [count, danced] = [await runs(page, 'ActLand'), await page.locator('.history li').count()];
  if (count !== '1' || danced !== 2) {
    throw new Error(
      `Compound move without motion is danced whole and drawn once; got \`${danced}\` moves in ` +
        `\`${count}\` drawings.`,
    );
  }
}


/** Hold part on costs of page at `path`; throw where law fails. */
export async function holdCosts(browser: Browser, path: string): Promise<void> {
  const page = await browser.newPage({ viewport: VIEWPORT_PHONE });
  await timePage(page);
  await page.goto(pathToFileURL(path).href);

  // Dance with part shut, which must cost nothing.
  await dance(page);
  const shut = await read(page);
  if (shut.frames !== 0 || shut.figures !== '') {
    throw new Error(
      `Shut part on costs measures nothing; got \`${shut.frames}\` frames and \`${shut.figures}\`.`,
    );
  }

  // Open part, and wait for row of each act as reader makes it.
  await page.click('#costs summary');
  await page.waitForSelector('#figures p');
  for (const [name, control] of ACTS) {
    if (control !== '') await page.click(control);
    await page.waitForSelector(`#figures [data-cost="${name}"]`);
  }
  for (const name of [...STAGES, 'Frames']) {
    await page.waitForSelector(`#figures [data-cost="${name}"]`);
  }
  const wide = await page.evaluate(() => document.documentElement.scrollWidth - innerWidth);
  if (wide > 0) throw new Error(`Rows on costs fit phone; got page \`${wide}\` px too wide.`);

  // Shut part again, which must stop it.
  await page.click('#costs summary');
  await page.waitForFunction(() => document.getElementById('figures')?.innerHTML === '');
  const before = await read(page);
  await dance(page);
  const after = await read(page);
  if (after.frames !== before.frames || after.figures !== '') {
    throw new Error(
      `Part on costs stops once shut; got \`${after.frames - before.frames}\` frames more and ` +
        `\`${after.figures}\`.`,
    );
  }
  await openInMove(page);
  await actInMove(page);
  await leaveInMove(page);
  await danceReduced(page);

  await page.close();
  const count = new Set(ACTS.map(([name]) => name)).size;
  console.log(`Held costs of Explorer: ${count} acts, ${STAGES.length} stages.`);
}

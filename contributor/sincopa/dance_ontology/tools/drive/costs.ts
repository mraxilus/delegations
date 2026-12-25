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

/** Width and height of phone, in CSS pixels, at which each row must fit. */
const VIEWPORT_PHONE = { width: 390, height: 844 };

/** Acts that harness makes, each by message that names its row, with control that makes it. */
const ACTS: ReadonlyArray<readonly [string, string]> = [
  ['ActView', '[data-action="view"][data-value="Atlas"]'],
  ['ActFilter', '[data-action="holds"][data-value="1"]'],
  ['ActStart', '[data-action="start"]'],
  ['ActLeave', '[data-action="move"]'],
  ['ActLand', ''],
  ['ActUndo', '[data-action="undo"]'],
  ['ActDrawing', '[data-action="drawing"][data-value="Overview"]'],
  ['ActReset', '[data-action="reset"]'],
];

/** Stages that every act above ran, or Dance view did, by message that names each row. */
const STAGES = ['StagePicture', 'StageLists', 'StageText', 'StageParse', 'StageRestore'];

declare global {
  interface Window {
    /** Count frames that page asked for since it loaded. */
    count_frames: number;
  }
}


/** Read count of frames page asked for, and figures it shows. */
async function read(page: Page): Promise<{ frames: number; figures: string }> {
  return await page.evaluate(() => ({
    frames: window.count_frames,
    figures: document.getElementById('figures')?.innerHTML ?? 'no element',
  }));
}


/** Dance one move from first frame of Atlas, and wait until page says that it landed. */
async function dance(page: Page): Promise<void> {
  await page.click('[data-action="view"][data-value="Atlas"]');
  await page.click('[data-action="start"]');
  await page.click('[data-action="move"]');
  await page.waitForSelector('.history li');
}


/** Hold part on costs of page at `path`; throw where law fails. */
export async function holdCosts(browser: Browser, path: string): Promise<void> {
  const page = await browser.newPage({ viewport: VIEWPORT_PHONE });
  await page.addInitScript(() => {
    window.count_frames = 0;
    const real = window.requestAnimationFrame.bind(window);
    window.requestAnimationFrame = (callback) => {
      window.count_frames += 1;
      return real(callback);
    };
  });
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
  await page.close();
  console.log(`Held costs of Explorer: ${ACTS.length} acts, ${STAGES.length} stages.`);
}

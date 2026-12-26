// Hold that reader who changes their mind in compound move gets move they chose, and no other, by
//   real keys on built page; not Nim because question is browser's own, asked through Playwright's
//   API, which Nim reaches only through glue that would leave every expression run inside page
//   unchecked string.
//   Compound move keeps its second half waiting until its first half ended, and newer choice
//       drops it.
//     Half that is kept follows choice by itself, where frame reached allows it.
//   Domain: each frame that offers compound move, each such move, and each single move on offer
//       before its first half lands. Compound move is chosen behind its own first half too.
//     Drawing is one that page opens with, since both take one path through state.
//     Motion is not reduced, since reduced motion has no middle to choose in.
//     Choice after first half landed is left out: old half followed none of them, 2026-12-26.

import type { Browser, Locator, Page } from '@playwright/test';
import { pathToFileURL } from 'node:url';
import { timePage } from './timers';


/** Start from frame `index` of Atlas, so history holds nothing danced before. */
async function start(page: Page, index: number): Promise<void> {
  await page.press('[data-action="view"][data-value="Atlas"]', 'Enter');
  await page.locator('[data-action="start"]').nth(index).press('Enter');
}


/** Press each control before any move lands, wait until all ended, and read what was danced. */
async function dance(page: Page, controls: Locator[]): Promise<string[]> {
  await page.evaluate(() => { window.timing.is_holding = true; });
  for (const control of controls) await control.press('Enter');
  await page.evaluate(() => window.timing.release());
  await page.evaluate(() => window.timing.settled());
  return (await page.locator('.history li').allInnerTexts()).reverse();
}


/** Hold choice in first half of each compound move of page at `path`; throw where law fails. */
export async function holdChoices(browser: Browser, path: string): Promise<void> {
  const page = await browser.newPage({ reducedMotion: 'no-preference' });
  await timePage(page);
  await page.goto(pathToFileURL(path).href);
  const wrong: string[] = [];
  let count = 0;
  const count_frames = await page.locator('[data-action="start"]').count();
  for (let frame = 0; frame < count_frames; frame += 1) {
    await start(page, frame);
    const moves: Array<{ control: Locator; words: string }> = [];
    for (const control of await page.locator('[data-action="move"]').all()) {
      const spans = await control.locator('span.phrase, span.target').allInnerTexts();
      moves.push({ control, words: spans.join(' → ') });
    }
    for (const compound of await page.locator('[data-action="compound"]').all()) {
      // Dance compound move whole, so its first half is known by its words.
      const whole = await dance(page, [compound]);
      if (whole.length !== 2) {
        throw new Error(`Compound move is danced in two; got \`${whole.join('; ')}\`.`);
      }
      const hold = async (controls: Locator[], expected: string): Promise<void> => {
        await start(page, frame);
        const got = (await dance(page, controls)).join('; ');
        if (got !== expected) wrong.push(`\`${got}\` for \`${expected}\``);
        count += 1;
      };

      // Choose each single move; its own first half is no change of mind, in either order.
      for (const { control, words } of moves) {
        const is_half = words === whole[0];
        await hold([compound, control], is_half ? whole.join('; ') : words);
        if (is_half) await hold([control, compound], whole.join('; '));
      }
      await start(page, frame);
    }
  }
  await page.close();
  if (count === 0) throw new Error('Some frame offers compound move; got none.');
  if (wrong.length > 0) {
    throw new Error(`Choice in compound move is last one danced; got ${wrong.join(', and ')}.`);
  }
  console.log(`Held choice of Explorer in first half of compound move, ${count} times.`);
}

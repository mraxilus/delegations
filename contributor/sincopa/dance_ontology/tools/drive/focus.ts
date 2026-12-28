// Hold keyboard focus of Explorer through every kind of move, by real keys on built page; not Nim
//   because question is browser's own, asked through Playwright's API, which Nim reaches only
//   through glue that would leave every expression run inside page unchecked string.
//   Control that reader pressed is gone once move lands, so focus stands on frame reached.
//     Focus that falls to body instead leaves next key to do nothing.
//   Domain: single move and compound one, under each drawing, with motion and with it reduced.
//   Ways back are held here too: they are idle while nothing was danced, and keep focus as they
//     become so.

import type { Browser } from '@playwright/test';
import { pathToFileURL } from 'node:url';
import { timePage } from './timers';

/** Controls that start move, each by action that names it. */
const CONTROLS = ['move', 'compound'];

/** Drawings that page can show move in. */
const DRAWINGS = ['Dynamic', 'Overview'];


/** Hold `undo` and `reset` idle just while nothing is to take back; throw where law fails. */
async function holdWaysBack(browser: Browser, path: string): Promise<void> {
  for (const action of ['undo', 'reset']) {
    const page = await browser.newPage();
    await timePage(page);
    await page.goto(pathToFileURL(path).href);
    await page.locator('[data-action="start"]').nth(1).press('Enter');
    const control = page.locator(`[data-action="${action}"]`);
    const stands = async (when: string, is_idle: boolean, danced: number): Promise<void> => {
      const got = [await control.getAttribute('aria-disabled') === 'true',
        await page.locator('.history li').count()].join();
      if (got !== [is_idle, danced].join()) {
        throw new Error(`\`${action}\` ${when} is ${is_idle ? 'idle' : 'live'}, with ${danced} ` +
          `danced; got \`${got}\`.`);
      }
    };
    await stands('at start', true, 0);
    const shows = (): Promise<number> =>
      control.evaluate((shown) => Number(getComputedStyle(shown).opacity));
    if (await shows() > 0.6) throw new Error(`Idle \`${action}\` looks dim.`);
    await control.press('Enter');
    await page.evaluate(() => window.timing.settled());
    await stands('pressed for nothing', true, 0);

    // Live from moment first move leaves, though lists wait until it lands.
    await page.evaluate(() => {
      window.timing.is_holding = true;
      document.querySelector<HTMLElement>('[data-action="move"]')!.click();
    });
    await stands('as first move leaves', false, 0);
    if (await shows() < 1) throw new Error(`Live \`${action}\` looks whole.`);
    await page.locator('[data-action="drawing"]:not(.on)').evaluate((shown: HTMLElement) => {
      shown.click();
    });
    await stands('drawn again as first move leaves', false, 0);
    await page.evaluate(() => {
      window.timing.release();
      return window.timing.settled();
    });
    await stands('after move', false, 1);
    await control.press('Enter');
    await page.evaluate(() => window.timing.settled());
    await stands('after it took move back', true, 0);
    const at = await page.evaluate(() => document.activeElement?.getAttribute('data-action'));
    if (at !== action) throw new Error(`Focus stays on \`${action}\`; got \`${at}\`.`);
    await page.close();
  }
}


/** Hold focus of page at `path` on frame after each move; throw where law fails. */
export async function holdFocus(browser: Browser, path: string): Promise<void> {
  const lost: string[] = [];
  let count = 0;
  for (const reducedMotion of ['no-preference', 'reduce'] as const) {
    for (const drawing of DRAWINGS) {
      for (const control of CONTROLS) {
        const page = await browser.newPage({ reducedMotion });
        await timePage(page);
        await page.goto(pathToFileURL(path).href);

        // Start from frame of one hand, which single moves and compound ones both leave.
        await page.locator('[data-action="start"]').nth(1).press('Enter');
        await page.press(`[data-action="drawing"][data-value="${drawing}"]`, 'Enter');
        await page.locator(`[data-action="${control}"]`).first().press('Enter');
        await page.evaluate(() => window.timing.settled());
        const at = await page.evaluate(() => {
          const element = document.activeElement;
          return element === null ? 'nothing' : element.id || element.tagName.toLowerCase();
        });
        const count_danced = await page.locator('.history li').count();
        if (count_danced !== (control === 'compound' ? 2 : 1)) {
          throw new Error(`Each move is danced whole; got \`${count_danced}\` for \`${control}\`.`);
        }
        if (at !== 'stage') lost.push(`${control}, ${drawing}, ${reducedMotion}: on ${at}`);
        count += 1;
        await page.close();
      }
    }
  }
  if (lost.length > 0) {
    throw new Error(`Focus stands on frame after each move; got \`${lost.join('; ')}\`.`);
  }
  await holdWaysBack(browser, path);
  console.log(`Held focus of Explorer through ${count} kinds of move, and its ways back.`);
}

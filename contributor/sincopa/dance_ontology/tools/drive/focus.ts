// Hold keyboard focus of Explorer through every kind of move, by real keys on built page; not Nim
//   because question is browser's own, asked through Playwright's API, which Nim reaches only
//   through glue that would leave every expression run inside page unchecked string.
//   Control that reader pressed is gone once move lands, so focus stands on frame reached.
//     Focus that falls to body instead leaves next key to do nothing.
//   Domain: single move and compound one, under each drawing, with motion and with it reduced.

import type { Browser } from '@playwright/test';
import { pathToFileURL } from 'node:url';
import { timePage } from './timers';

/** Controls that start move, each by action that names it. */
const CONTROLS = ['move', 'compound'];

/** Drawings that page can show move in. */
const DRAWINGS = ['Dynamic', 'Overview'];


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
  console.log(`Held focus of Explorer through ${count} kinds of move.`);
}

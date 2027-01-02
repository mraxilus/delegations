// Hold that no badge of card covers drawing or other badge, or leaves its card, on built page;
//   not Nim because question is layout of browser, asked through Playwright's API.
//   Card carries ruling of Architect and reading of simulation, in row of their own above drawing.
//     Both do not fit one row of narrow card, so row wraps (`reference_page.nim`).
//   Domain: Reference and rig viewer, which shows same cards at half their width.
//     Each as it stands, then each card with both longest badges, at width of phone and of desk.
//     No card carries both on built page, so harness writes them.

import type { Browser, Page } from '@playwright/test';
import { pathToFileURL } from 'node:url';

/** Widths of page, in CSS pixels: phone, and desk, where cards stand narrowest. */
const WIDTHS = [390, 1280];

/** Least count of badges read on page as it stands, so that page with none fails.
 *  Reference shows some 200, and viewer some 120; card that is redrawn loses one meanwhile. */
const FLOOR_BADGES = 80;


/** Put longest ruling and longest reading on each card, also where one stands or none. */
async function lengthen(page: Page): Promise<void> {
  await page.evaluate(() => {
    const words = { changes: 'changes requested', nomodel: 'not modelled' };
    for (const badge of document.querySelectorAll('.frames .badge')) {
      badge.className = 'badge nomodel';
      badge.textContent = words.nomodel;
    }
    for (const row of document.querySelectorAll('.pic .badges')) {
      row.replaceChildren(...(['nomodel', 'changes'] as const).map((kind) => {
        const badge = document.createElement('em');
        badge.className = `badge ${kind}`;
        badge.textContent = words[kind];
        return badge;
      }));
    }
  });
}


/** Count badges that page shows, and name each card where one covers what it may not. */
async function covered(page: Page): Promise<{ count: number; cards: string[] }> {
  return await page.evaluate(() => {
    const cards = new Set<string>();
    let count = 0;
    const meets = (a: DOMRect, b: DOMRect): boolean =>
      a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom;
    for (const card of document.querySelectorAll('.pic')) {
      const name = card.querySelector('figcaption code')?.textContent ?? 'no name';
      const boxes = [...card.querySelectorAll<HTMLElement>('.badge')]
        .filter((badge) => badge.offsetWidth > 0)
        .map((badge) => badge.getBoundingClientRect());
      const drawings = [...card.querySelectorAll('svg, canvas')]
        .map((drawing) => drawing.getBoundingClientRect())
        .filter((drawing) => drawing.width > 0);
      const box = card.getBoundingClientRect();
      count += boxes.length;
      boxes.forEach((badge, i) => {
        const is_inside = badge.left >= box.left && badge.right <= box.right &&
          badge.top >= box.top && badge.bottom <= box.bottom;
        if (!is_inside) cards.add(name);
        if (boxes.slice(i + 1).some((other) => meets(badge, other))) cards.add(name);
        if (drawings.some((drawing) => meets(badge, drawing))) cards.add(name);
      });
    }
    return { count, cards: [...cards] };
  });
}


/** Hold badges of page at `path` free, as it stands and with longest words, or throw. */
export async function holdBadges(browser: Browser, path: string): Promise<void> {
  let count_read = 0;
  for (const width of WIDTHS) {
    const page = await browser.newPage({ viewport: { width, height: 900 } });
    await page.goto(pathToFileURL(path).href);
    await page.evaluate(() => document.fonts.ready);
    for (const words of ['as it stands', 'with longest words']) {
      if (words === 'with longest words') await lengthen(page);
      const { count, cards } = await covered(page);
      if (count < FLOOR_BADGES) {
        throw new Error(`Page shows badges on its cards; got \`${count}\` at \`${width}\` px ` +
          `of \`${path}\`.`);
      }
      if (cards.length > 0) {
        throw new Error(`No badge covers drawing or other badge, or leaves its card, ${words}, ` +
          `at \`${width}\` px of \`${path}\`; got \`${cards.length}\` cards: ` +
          `${cards.slice(0, 8).join(', ')}.`);
      }
      count_read += count;
    }
    await page.close();
  }
  console.log(`Held badges free of drawings: ${count_read} read, at ${WIDTHS.length} widths.`);
}

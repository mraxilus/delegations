// Hold that no badge of card of Reference covers other badge, or leaves its card, on built page;
//   not Nim because question is layout of browser, asked through Playwright's API.
//   Card carries ruling of Architect and reading of simulation, side by side.
//     Longest of each do not fit one row of narrow card, so row wraps (`reference_page.nim`).
//   Domain: page as it stands, then each card with both longest badges, at width of phone and of
//       desk.  No card carries both on built page, so harness writes them.
//     Card with changes requested shows its drawing whole, so there no badge covers that either.

import type { Browser, Page } from '@playwright/test';
import { pathToFileURL } from 'node:url';

/** Widths of page, in CSS pixels: phone, and desk, where cards stand narrowest. */
const WIDTHS = [390, 1280];

/** Least count of badges read on page as it stands, so that page with none fails. */
const FLOOR_BADGES = 200;


/** Put longest ruling and longest reading on each card. */
async function lengthen(page: Page): Promise<void> {
  await page.evaluate(() => {
    for (const badge of document.querySelectorAll('.badge')) {
      const is_ruling = badge.matches('.approved, .rejected, .changes');
      badge.className = is_ruling ? 'badge changes' : 'badge nomodel';
      badge.textContent = is_ruling ? 'changes requested' : 'not modelled';
      if (is_ruling) badge.closest('.pic')?.classList.add('changes');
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
      const shown = [...card.querySelectorAll<HTMLElement>('.badge')]
        .filter((badge) => badge.offsetWidth > 0);
      const boxes = shown.map((badge) => badge.getBoundingClientRect());
      const box = card.getBoundingClientRect();
      count += boxes.length;
      boxes.forEach((badge, i) => {
        if (badge.left < box.left || badge.right > box.right) cards.add(name);
        if (boxes.slice(i + 1).some((other) => meets(badge, other))) cards.add(name);
      });
      if (!card.matches('.changes')) continue;
      const drawings = [...card.querySelectorAll('svg')].map((svg) => svg.getBoundingClientRect());
      shown.forEach((badge, i) => {
        if (badge.closest('.badges') === null) return;
        if (drawings.some((drawing) => meets(boxes[i]!, drawing))) cards.add(name);
      });
    }
    return { count, cards: [...cards] };
  });
}


/** Hold badges of page at `path` apart, as it stands and with longest words; throw where one is. */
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
        throw new Error(`Reference shows badges on its cards; got \`${count}\` at \`${width}\`.`);
      }
      if (cards.length > 0) {
        throw new Error(`No badge covers other or leaves its card, ${words}, at \`${width}\` px; ` +
          `got \`${cards.length}\` cards: ${cards.slice(0, 8).join(', ')}.`);
      }
      count_read += count;
    }
    await page.close();
  }
  console.log(`Held badges of Reference apart: ${count_read} read, at ${WIDTHS.length} widths.`);
}

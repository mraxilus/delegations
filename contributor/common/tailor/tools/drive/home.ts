// Drive way from each page to home page of project, which table of `README.md` names first; not Nim
//   because Playwright's API gives trusted key, which no Nim import reaches.

import { readFileSync } from 'node:fs';
import { type Browser } from '@playwright/test';
import { report, Seat } from './pages.js';

/** Row that names home page, and line that gives its address: title, name and address. */
const HOME = /^\| \[(.+?)\]\[(.+?)\] \| home \|[^]*^\[\2\]: (.+)$/m;

/** Follow link home by key on each page, since page takes other keys for itself. */
async function driveHome(browser: Browser): Promise<void> {
  const [, title = '', , address = ''] = HOME.exec(readFileSync('README.md', 'utf8')) ?? [];
  for (const name of ['desk', 'editor']) {
    const { page } = await Seat.open(browser, `build/page/${name}.html`);
    const link = page.locator('body a, body button').first();
    const seen = [await link.textContent(), await link.getAttribute('href')];
    report(`${name} opens with link to home page of table`, title !== '' && seen[0] === title &&
      seen[1] === address, seen.join(' '));

    // Hold browser on page, and note that link was followed.
    await link.evaluate((node) => { node.addEventListener('click', (event) => {
      event.preventDefault();
      document.title = 'followed';
    }); });
    await link.focus();
    await page.keyboard.press('Enter');
    report(`${name} follows link home by enter`, await page.title() === 'followed',
      await page.title());

    // Read top of page at each width, since link takes room that title and tabs had.
    for (const width of [1280, 861, 860, 701, 390]) {
      await page.setViewportSize({ width, height: 400 });
      for (const language of ['jbo', 'en']) {
        await page.click(`[data-language="${language}"]`);
        const broken = await page.locator('.brand, .tabs button').evaluateAll((nodes) =>
          nodes.filter((node) => {
            const range = document.createRange();
            range.selectNodeContents(node);
            return new Set([...range.getClientRects()].map(({ top }) => Math.round(top))).size > 1;
          }).map((node) => node.textContent));
        report(`top of ${name} breaks no title and no tab, ${language}, ${String(width)} wide`,
          broken.length === 0, broken.join('; '));
      }
      if (name === 'desk' || width > 1000) continue;

      // Scroll, since text that settings change stays right below bar where menu stands under it.
      await page.evaluate(() => { window.scrollTo(0, 60); });
      const [bar = 0, sample = 0, depth = 0] = await page.evaluate(() => {
        const box = (id: string) => document.querySelector(id)?.getBoundingClientRect();
        return [box('.bar')?.bottom ?? 0, box('#sample-heading')?.top ?? 0, window.scrollY];
      });
      report(`bar covers no text of editor, ${String(width)} wide`, depth > 0 && sample >= bar - 1,
        `bar ends at ${String(bar)}, text opens at ${String(sample)}, ${String(depth)} down`);
    }
  }
}

/** Drives of way home. */
export const DRIVES_HOME = [driveHome];

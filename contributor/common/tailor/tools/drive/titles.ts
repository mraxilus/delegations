// Drive title of each page, which holds its path, and bar at top, which shows none; not Nim because
//   Playwright's API opens page in browser at each width, which no Nim import reaches.

import { readFileSync } from 'node:fs';
import { type Browser } from '@playwright/test';
import { report, Seat } from './pages.js';

/** Row that names home page: its title. */
const HOME = /^\| \[(.+?)\]\[.+?\][^|]*\| home \|/m;

/** Widths of window at which top of page is read, on both sides of each one that lays bar anew. */
const WIDTHS = [1280, 861, 860, 701, 390];

/** Read title and top of each page, in each language and at each width. */
async function driveTitles(browser: Browser): Promise<void> {
  const table = readFileSync('README.md', 'utf8');
  const [, title = ''] = HOME.exec(table) ?? [];
  for (const name of ['desk', 'editor']) {
    const path_built = `build/page/${name}.html`;
    const { page } = await Seat.open(browser, path_built);

    // Read title as built and as page writes it, since words of page name it once more.
    const [, own = ''] = new RegExp(`^\\| \\[(.+?)\\]\\[${name}\\]`, 'm').exec(table) ?? [];
    const whole = `Delegations › Common › ${title} › ${own}`;
    report(`${name} is built with its whole path as title`, title !== '' && own !== '' &&
      readFileSync(path_built, 'utf8').includes(`<title>${whole}</title>`), whole);
    report(`${name} keeps that title once open`, await page.title() === whole, await page.title());
    const dressed = await (await Seat.open(browser, `build/page/${name}_false.html`)).page.title();
    report(`last name in title of ${name} is shown word`, / › \[[^›]+\]$/.test(dressed), dressed);

    // Person uses page as program, so nothing there leads to other page, and no name of path stands
    //   in it, also in view that is closed.
    const links = await page.locator('nav, a[href]').count();
    const text = await page.locator('#page').textContent() ?? '';
    const names = ['Delegations', 'Common', title].filter((each) => text.includes(each));
    report(`${name} holds no path`, text !== '' && links === 0 && names.length === 0,
      `${String(links)} links or lists of them, and names “${names.join('”, “')}”`);

    // Read top of page at each width, since heading, tabs and tools share one bar.
    for (const width of WIDTHS) {
      await page.setViewportSize({ width, height: 400 });
      for (const language of ['jbo', 'en']) {
        await page.click(`[data-language="${language}"]`);
        const broken = await page.locator('.brand, .tabs button').evaluateAll((nodes) =>
          nodes.filter((node) => {
            const range = document.createRange();
            range.selectNodeContents(node);
            return new Set([...range.getClientRects()].map(({ top }) => Math.round(top))).size > 1;
          }).map((node) => node.textContent));
        report(`top of ${name} breaks no title or tab, ${language}, ${String(width)} wide`,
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

/** Drives of title and of top. */
export const DRIVES_TITLES = [driveTitles];

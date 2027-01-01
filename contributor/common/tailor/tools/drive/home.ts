// Drive path above heading of each page, which leads to page of repository, of domain and of
//   project; not Nim because Playwright's API gives trusted key, which no Nim import reaches.

import { readFileSync } from 'node:fs';
import { type Browser } from '@playwright/test';
import { report, Seat } from './pages.js';

/** Row that names home page, and line that gives its address: title, name and address. */
const HOME = /^\| \[(.+?)\]\[(.+?)\][^|]*\| home \|[^]*^\[\2\]: (.+)$/m;

/** First address of `README.md` at root or of domain, which is that of its page. */
const FIRST = /https:\/\/claude\.ai\/artifact\/\w+/;

/** Widths of window at which top of page is read, on both sides of each one that lays bar anew. */
const WIDTHS = [1280, 861, 860, 701, 390];

/** Follow path by key on each page, since page takes other keys for itself. */
async function driveHome(browser: Browser): Promise<void> {
  const table = readFileSync('README.md', 'utf8');
  const [, title = '', , address = ''] = HOME.exec(table) ?? [];
  const [repository = ''] = FIRST.exec(readFileSync('../../../README.md', 'utf8')) ?? [];
  const [domain = ''] = FIRST.exec(readFileSync('../README.md', 'utf8')) ?? [];
  for (const name of ['desk', 'editor']) {
    const path_built = `build/page/${name}.html`;
    const { page } = await Seat.open(browser, path_built);
    const links = page.locator('.bar nav a');
    const seen = await links.evaluateAll((nodes) =>
      nodes.map((node) => `${node.textContent} ${node.getAttribute('href') ?? ''}`));
    report(`path of ${name} leads to repository, domain and project`,
      title !== '' && repository !== '' && domain !== '' && seen.join() ===
      [`Delegations ${repository}`, `Common ${domain}`, `${title} ${address}`].join(), seen.join());
    const first = await page.locator('body a, body button').first().textContent();
    report(`${name} opens with its path`, first === 'Delegations', first);

    // Read title as built and as page writes it, since words of page name it once more.
    const [, own = ''] = new RegExp(`^\\| \\[(.+?)\\]\\[${name}\\]`, 'm').exec(table) ?? [];
    const whole = `Delegations › Common › ${title} › ${own}`;
    report(`${name} is built with its whole path as title`, own !== '' &&
      readFileSync(path_built, 'utf8').includes(`<title>${whole}</title>`), whole);
    report(`${name} keeps that title once open`, await page.title() === whole, await page.title());
    const dressed = await (await Seat.open(browser, `build/page/${name}_false.html`)).page.title();
    report(`last name in title of ${name} is shown word`, / › \[[^›]+\]$/.test(dressed), dressed);
    const link = links.last();

    // Hold browser on page, and note that link was followed.
    await link.evaluate((node) => { node.addEventListener('click', (event) => {
      event.preventDefault();
      document.title = 'followed';
    }); });
    await link.focus();
    await page.keyboard.press('Enter');
    report(`${name} follows path home by enter`, await page.title() === 'followed',
      await page.title());

    // Read top of page at each width, since path takes room that heading and tabs had.
    for (const width of WIDTHS) {
      await page.setViewportSize({ width, height: 400 });
      for (const language of ['jbo', 'en']) {
        await page.click(`[data-language="${language}"]`);
        const broken = await page.locator('.bar nav, .brand, .tabs button').evaluateAll((nodes) =>
          nodes.filter((node) => {
            const range = document.createRange();
            range.selectNodeContents(node);
            return new Set([...range.getClientRects()].map(({ top }) => Math.round(top))).size > 1;
          }).map((node) => node.textContent));
        report(`top of ${name} breaks no path, title or tab, ${language}, ${String(width)} wide`,
          broken.length === 0, broken.join('; '));
        const [path, heading] = await page.evaluate(() => {
          const box = (id: string) => document.querySelector(id)?.getBoundingClientRect();
          return [box('.bar nav')?.bottom ?? Infinity, box('.brand')?.top ?? 0];
        });
        report(`path of ${name} stands above heading, ${language}, ${String(width)} wide`,
          Number(path) <= Number(heading), `${String(path)}, then ${String(heading)}`);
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

/** Drives of path. */
export const DRIVES_HOME = [driveHome];

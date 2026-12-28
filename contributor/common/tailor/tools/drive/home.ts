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
  }
}

/** Drives of way home. */
export const DRIVES_HOME = [driveHome];

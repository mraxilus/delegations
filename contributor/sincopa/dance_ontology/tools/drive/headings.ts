// Hold that heading of each page is last step of its title, as reader sees both on built page; not
//   Nim because script of Explorer writes its heading, and only browser runs that script.
//   Title is whole path of page, and heading is short (GUIDE.md, How to build home pages).
//   Page whose title holds no path, as page of recorder, has heading that equals title.

import type { Page } from '@playwright/test';

/** Hold what stands between two steps of path, as `tools/title.nim` writes it. */
const STEP = ' › ';


/** Hold heading of open page to its title; throw where they differ. */
export async function holdHeading(page: Page, name: string): Promise<void> {
  const title = await page.title();
  const headings = await page.locator('h1').allTextContents();
  const expected = title.split(STEP).at(-1);
  if (headings.length !== 1 || headings[0]?.trim() !== expected) {
    throw new Error(
      `Page has one heading, last step of its title; got \`${headings.join('`, `')}\` ` +
        `for \`${title}\` on \`${name}\`.`,
    );
  }
}


/** Hold open page that person uses as program to its name alone; throw where path stands on it. */
export async function holdProgram(page: Page, name: string): Promise<void> {
  const count_links = await page.locator('nav').count();
  const shown = await page.locator('body').innerText();
  if (count_links > 0 || shown.includes(STEP)) {
    throw new Error(
      `Page that person uses as program shows no path; got \`${count_links}\` lists of links ` +
        `on \`${name}\`.`,
    );
  }
}

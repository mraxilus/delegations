// Hold that heading of each page is last step of its title, as reader sees both on built page; not
//   Nim because script of Explorer writes its heading, and only browser runs that script.
//   Title is whole path of page, and heading is short, since path stands above it (GUIDE.md, How to
//       build home pages). Page with no path has plain title, and its heading is that title.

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

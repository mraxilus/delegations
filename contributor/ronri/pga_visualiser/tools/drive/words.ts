// Checks over words page shows: language they are named in, and boxes that hold them; not Nim
//   because what is asked is what browser holds and lays out, which Nim reaches only through
//   glue that would leave every expression here unchecked string.

import type { Browser, Page } from '@playwright/test';
import { report } from './report';

/** Assert page names its language on root, and on each outermost element of its own.
 *
 *  Host that publishes page writes `html` element itself, so markup cannot name it there, and
 *  host may write it again: element of page's own then still says what language it is in.
 */
async function driveLanguageNamed(page: Page): Promise<void> {
  const named = await page.evaluate(() => ({
    root: document.documentElement.lang,
    unnamed: [...document.body.children]
      .filter((element) => !['SCRIPT', 'STYLE'].includes(element.tagName))
      .filter((element) => element.getAttribute('lang') !== document.documentElement.lang)
      .map((element) => element.id || element.className || element.tagName),
    count: document.body.children.length,
  }));
  report(
    'the page names its language on its root, and on each outermost element of its own',
    named.root === 'en' && named.count > 5 && named.unnamed.length === 0,
    `root "${named.root}", ${named.count} outermost elements, unnamed ${named.unnamed.length}`,
  );
}

/** Drive checks over words that page shows. */
export async function driveWords(
  browser: Browser, url: string, size: { width: number; height: number },
): Promise<void> {
  const page = await browser.newPage({ viewport: size });
  await page.goto(url);
  await driveLanguageNamed(page);
  await page.close();
}

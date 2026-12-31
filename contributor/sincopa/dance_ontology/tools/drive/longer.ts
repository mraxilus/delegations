// Hold that words of page stay inside it where each grows, as other language may ask; not Nim
//   because question is layout of browser, asked through Playwright's API.
//   Recorder and page of app both ask it, each at widths of its own.

import type { Frame, Page } from '@playwright/test';

/** Share of its length by which each text grows. */
const LONGER = 0.4;


/** Let each text of page grow, and say by how many pixels page then runs over its width. */
export async function overflow(page: Frame | Page): Promise<number> {
  return page.evaluate((longer) => {
    const kept = new Map<Text, string>();
    const main = document.querySelector('main')!;
    const walker = document.createTreeWalker(main, NodeFilter.SHOW_TEXT);
    while (walker.nextNode() !== null) {
      const text = walker.currentNode as Text;
      if (text.data.trim() === '') continue;
      kept.set(text, text.data);
      text.data += ` ${text.data.trim().slice(0, Math.ceil(text.data.length * longer))}`;
    }
    const over = document.documentElement.scrollWidth - window.innerWidth;
    for (const [text, data] of kept) text.data = data;
    return over;
  }, LONGER);
}

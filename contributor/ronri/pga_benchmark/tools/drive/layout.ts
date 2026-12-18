// Read where two blocks of card touch, and where box of waves clips, as browser lays page out;
//   not Nim because each read runs inside page through Playwright's `evaluate`, as `text.ts` says.
//   Card is element of class `card`. Its children that draw box read in order, summary of
//     `details` among them, and two in turn that share column and stand closer than `GAP_MIN`
//     are one crowded pair. Card that is `details` opens first, so its body lays out.
//   Read runs once for each tab page offers, radio input of `nav.tabs`, since card behind other
//     tab draws no box. Read precedes `collect` (`text.ts`), whose `display: revert` lays page out
//     anew.
//   Pairs are data alone: driver words and judges them (`render.nim`), where suites reach them
//     (Article II.9).
//   Cost: page is read at one viewport, Playwright's default; card that `@media` lays out
//     otherwise at other width is unread. Pair side by side, as columns of grid, is not compared.
//   Box of waves is element of class `node` inside `.waves` (`waves.nim`). It has fixed height and
//     hides what passes it. Read sets each width driver names, reads each box drawn on each tab,
//     and keeps each whose child passes its inner edge by more than `SLACK_CLIP`. Driver derives
//     widths from shell (`render.nim`), so this file holds no breakpoint. Viewport returns to
//     what it was, so reads after see page as before.

import type { Page } from '@playwright/test';

/** Least gap, in CSS pixels, between two blocks of card that stack. */
export const GAP_MIN = 4;

/** Most CSS pixels child may pass inner edge of box before box reads as clipping it; rounding. */
export const SLACK_CLIP = 0.5;

/** Height of viewport while widths are read, in CSS pixels; height wraps nothing. */
const HEIGHT_READ = 900;

/** One pair of blocks of card that stand closer than `GAP_MIN`. */
export interface Crowded {
  element: string;
  between: string;
  gap: number;
}

/** One box of waves whose child passes its inner edge, at one width. */
export interface Clipped {
  element: string;
  holds: string;
  width: number;
  overflow: number;
}

/** Read every pair of blocks of card that stand closer than `GAP_MIN`, on each tab of page. */
export async function readCrowded(page: Page): Promise<Crowded[]> {
  return await page.evaluate(async (gap_min: number) => {
    await document.fonts.ready;
    const crowded: Crowded[] = [];
    const keys = new Set<string>();

    // Name element by tag, id and classes, as `text.ts` names it.
    const named = (element: Element): string => {
      const classes = (element.getAttribute('class') ?? '').split(/\s+/)
        .filter((name) => name.length > 0).map((name) => `.${name}`).join('');
      return `${element.tagName.toLowerCase()}${element.id ? `#${element.id}` : ''}${classes}`;
    };

    // Read pairs of one card as laid out now, each pair once over every tab.
    const readCard = (card: Element): void => {
      const blocks = [...card.children].filter((child) => {
        const box = child.getBoundingClientRect();
        return box.width > 0 && box.height > 0;
      });
      for (let k = 1; k < blocks.length; k++) {
        const above = blocks[k - 1]!.getBoundingClientRect();
        const below = blocks[k]!.getBoundingClientRect();
        const is_column_shared = below.left < above.right && above.left < below.right;
        if (!is_column_shared || below.top <= above.top) continue;
        const gap = Math.round(below.top - above.bottom);
        if (gap >= gap_min) continue;
        const pair = {
          element: named(card),
          between: `${named(blocks[k - 1]!)}, ${named(blocks[k]!)}`,
          gap,
        };
        const key = `${pair.element}\n${pair.between}`;
        if (keys.has(key)) continue;
        keys.add(key);
        crowded.push(pair);
      }
    };

    for (const details of document.querySelectorAll('details.card')) {
      (details as HTMLDetailsElement).open = true;
    }
    const tabs = [...document.querySelectorAll<HTMLInputElement>('nav.tabs input[type="radio"]')];
    for (const tab of tabs.length > 0 ? tabs : [null]) {
      if (tab !== null) tab.checked = true;
      for (const card of document.querySelectorAll('.card')) readCard(card);
    }
    return crowded;
  }, GAP_MIN);
}

/** Read every box of waves that clips what it holds, at each width, on each tab of page. */
export async function readClipped(page: Page, widths: number[]): Promise<Clipped[]> {
  const viewport = page.viewportSize();
  const clipped: Clipped[] = [];
  for (const width of widths) {
    await page.setViewportSize({ width, height: HEIGHT_READ });
    clipped.push(...await page.evaluate(async ([width_read, slack]: [number, number]) => {
      await document.fonts.ready;
      const found = new Map<string, Clipped>();

      // Name box by tag, id and classes, as `readCrowded` names element.
      const named = (element: Element): string => {
        const classes = (element.getAttribute('class') ?? '').split(/\s+/)
          .filter((name) => name.length > 0).map((name) => `.${name}`).join('');
        return `${element.tagName.toLowerCase()}${element.id ? `#${element.id}` : ''}${classes}`;
      };

      // Read each box drawn now, against inner edge its border leaves.
      const readBoxes = (): void => {
        for (const box of document.querySelectorAll('.waves .node')) {
          const outer = box.getBoundingClientRect();
          if (outer.width === 0 || outer.height === 0) continue;
          const style = getComputedStyle(box);
          const bottom = outer.bottom - parseFloat(style.borderBottomWidth);
          const right = outer.right - parseFloat(style.borderRightWidth);
          let overflow = 0;
          for (const child of box.children) {
            const inner = child.getBoundingClientRect();
            overflow = Math.max(overflow, inner.bottom - bottom, inner.right - right);
          }
          if (overflow <= slack) continue;
          const walker = document.createTreeWalker(box, NodeFilter.SHOW_TEXT);
          const words: string[] = [];
          for (let node = walker.nextNode(); node !== null; node = walker.nextNode()) {
            words.push(node.textContent ?? '');
          }
          const holds = words.join(' ').replace(/\s+/g, ' ').trim().slice(0, 48);
          const key = `${named(box)}\n${holds}`;
          const prior = found.get(key);
          if (prior !== undefined && prior.overflow >= overflow) continue;
          found.set(key, {
            element: named(box), holds, width: width_read, overflow: Math.ceil(overflow),
          });
        }
      };

      const tabs = [...document.querySelectorAll<HTMLInputElement>('nav.tabs input[type="radio"]')];
      const checked = tabs.find((tab) => tab.checked) ?? null;
      for (const tab of tabs.length > 0 ? tabs : [null]) {
        if (tab !== null) tab.checked = true;
        readBoxes();
      }
      if (checked !== null) checked.checked = true;
      return [...found.values()];
    }, [width, SLACK_CLIP] as [number, number]));
  }
  if (viewport !== null) await page.setViewportSize(viewport);
  return clipped;
}

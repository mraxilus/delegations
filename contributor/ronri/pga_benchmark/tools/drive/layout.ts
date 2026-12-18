// Read where two blocks of card touch, and where box of layers clips, as browser lays page out;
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
//   Box of layers is element of class `node` inside `.layers` (`layers.nim`). It has fixed height
//     and hides what passes it. Read sets each width driver names, reads each box drawn on each
//     tab, and keeps each whose child passes its inner edge by more than `SLACK_CLIP`. Driver
//     derives widths from shell (`render.nim`), so this file holds no breakpoint. Viewport returns
//     to what it was, so reads after see page as before.
//   Card of layers that selects is label of class `node` inside `.layers`, for its `pick-` box.
//     Read sets each width driver names for it, clicks each card drawn on each tab with mouse,
//     as reader does, and keeps each whose click scrolls page more than `SLACK_SCROLL`. It also
//     keeps each that then shows piece of link that neither `data-solid` nor `data-dashed` names
//     it in, or hides piece that either names it in. Pieces of layout `@media` hides are not
//     read. Click lands near inner corner of card, clear of link its citation holds. Box clears,
//     and page scrolls back, before next card.
//   Read also counts each pair of pieces shown that run along one line and belong to links of two
//     sources. Piece names its link in `data-link`, base first. Pair runs along one line where both
//     pieces run one way, their axes stand within `SLACK_LINE`, and their spans overlap or stand
//     closer than `GAP_LINE`. So eye reads them as one link, as Architect found on #1481. Links
//     of one source share their trunk by design, so read leaves those pairs out.

import type { Page } from '@playwright/test';

/** Least gap, in CSS pixels, between two blocks of card that stack. */
export const GAP_MIN = 4;

/** Most CSS pixels child may pass inner edge of box before box reads as clipping it; rounding. */
export const SLACK_CLIP = 0.5;

/** Most CSS pixels page may scroll on click of card before click reads as moving it; rounding. */
export const SLACK_SCROLL = 0.5;

/** Most CSS pixels between axes of two pieces that run one way before they read as two lines;
 *  rounding. */
export const SLACK_LINE = 1.5;

/** Least CSS pixels between ends of two pieces on one line before they read as two links;
 *  intended, not measured: past it, turn of either piece shows between them. */
export const GAP_LINE = 12;

/** Height of viewport while widths are read, in CSS pixels; height wraps nothing. */
const HEIGHT_READ = 900;

/** CSS pixels from inner corner of card where click lands, past border and radius of corner. */
const INSET_CLICK = 6;

/** One pair of blocks of card that stand closer than `GAP_MIN`. */
export interface Crowded {
  element: string;
  between: string;
  gap: number;
}

/** One box of layers whose child passes its inner edge, at one width. */
export interface Clipped {
  element: string;
  holds: string;
  width: number;
  overflow: number;
}

/** One card of layers whose click scrolls page, draws what is not its own, or draws links of two
 *  sources along one line, at one width. */
export interface Picked {
  element: string;
  holds: string;
  width: number;
  scrolled: number;
  foreign: number;
  missing: number;
  overlapping: number;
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

/** Read every box of layers that clips what it holds, at each width, on each tab of page. */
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
        for (const box of document.querySelectorAll('.layers .node')) {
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

/** Read every card of layers whose click scrolls page, shows piece of link outside its chain,
 *  hides piece of its chain, or shows links of two sources along one line, at each width, on each
 *  tab. */
export async function readPicked(page: Page, widths: number[]): Promise<Picked[]> {
  const viewport = page.viewportSize();
  const picked: Picked[] = [];
  const tabs = page.locator('nav.tabs input[type="radio"]');
  const count_tabs = await tabs.count();
  const checked = await tabs.evaluateAll((inputs) =>
    inputs.findIndex((input) => (input as HTMLInputElement).checked));
  for (const width of widths) {
    await page.setViewportSize({ width, height: HEIGHT_READ });
    for (let tab = 0; tab < Math.max(count_tabs, 1); tab += 1) {
      if (count_tabs > 0) await tabs.nth(tab).evaluate((input) => {
        (input as HTMLInputElement).checked = true;
      });
      const cards = page.locator('.layers label.node[for]');
      const count = await cards.count();
      for (let k = 0; k < count; k += 1) {
        const card = cards.nth(k);
        if (!(await card.isVisible())) continue;

        // Bring card into view, then aim at its inner corner, where no link stands.
        await card.scrollIntoViewIfNeeded();
        const box = await card.boundingBox();
        if (box === null) continue;
        const point: [number, number] =
          [box.x + box.width - INSET_CLICK, box.y + box.height - INSET_CLICK];
        const before = await card.evaluate((element, [x, y]) => {
          const hit = document.elementFromPoint(x, y);
          if (hit === null || !element.contains(hit) || hit.closest('a') !== null) {
            throw new Error('Click lands inside card, clear of its link; got ' +
              `\`${hit?.tagName.toLowerCase() ?? 'nothing'}\` at \`${x}, ${y}\`.`);
          }
          return window.scrollY;
        }, point);

        // Click as reader does, then read scroll and each piece of link drawn now.
        await page.mouse.click(...point);
        const read = await card.evaluate((
          element, [y_before, width_read, slack, slack_line, gap_line],
        ) => {
          const name = (element.getAttribute('for') ?? '').replace(/^pick-/, '');
          const lines: { source: string; is_horizontal: boolean; axis: number; from: number;
            to: number }[] = [];
          let foreign = 0;
          let missing = 0;
          for (const piece of element.closest('.layers')?.querySelectorAll('.segment') ?? []) {
            const layout = piece.closest('.layers-columns, .layers-bands');
            if (layout !== null && getComputedStyle(layout).display === 'none') continue;
            const is_shown = getComputedStyle(piece).display !== 'none';
            const is_own = ['data-solid', 'data-dashed'].some((attribute) =>
              (piece.getAttribute(attribute) ?? '').split(/\s+/).includes(name));
            if (is_shown && !is_own) foreign += 1;
            if (!is_shown && is_own) missing += 1;
            const link = piece.getAttribute('data-link');
            if (!is_shown || link === null) continue;
            const rect = piece.getBoundingClientRect();
            const is_horizontal = piece.classList.contains('h');
            lines.push({
              source: link.split(/\s+/)[0] ?? '',
              is_horizontal,
              axis: is_horizontal ? (rect.top + rect.bottom) / 2 : (rect.left + rect.right) / 2,
              from: is_horizontal ? rect.left : rect.top,
              to: is_horizontal ? rect.right : rect.bottom,
            });
          }

          // Count pairs of two sources that run one way, on one axis, with spans that meet.
          let overlapping = 0;
          for (const [i, a] of lines.entries()) {
            for (const b of lines.slice(i + 1)) {
              if (a.source === b.source || a.is_horizontal !== b.is_horizontal) continue;
              if (Math.abs(a.axis - b.axis) > slack_line) continue;
              if (Math.max(a.from, b.from) - Math.min(a.to, b.to) >= gap_line) continue;
              overlapping += 1;
            }
          }
          const scrolled = Math.round(window.scrollY - y_before);
          if (Math.abs(scrolled) <= slack && foreign === 0 && missing === 0 &&
            overlapping === 0) return null;
          const classes = (element.getAttribute('class') ?? '').split(/\s+/)
            .filter((word) => word.length > 0).map((word) => `.${word}`).join('');
          const walker = document.createTreeWalker(element, NodeFilter.SHOW_TEXT);
          const words: string[] = [];
          for (let node = walker.nextNode(); node !== null; node = walker.nextNode()) {
            words.push(node.textContent ?? '');
          }
          return {
            element: `${element.tagName.toLowerCase()}${element.id ? `#${element.id}` : ''}` +
              classes,
            holds: words.join(' ').replace(/\s+/g, ' ').trim().slice(0, 48),
            width: width_read,
            scrolled,
            foreign,
            missing,
            overlapping,
          };
        }, [before, width, SLACK_SCROLL, SLACK_LINE, GAP_LINE] as
          [number, number, number, number, number]);
        if (read !== null) picked.push(read);

        // Clear box and scroll back, so next card reads page as it was.
        await card.evaluate((element, y_before) => {
          const input = document.getElementById(element.getAttribute('for') ?? '');
          if (input instanceof HTMLInputElement) input.checked = false;
          window.scrollTo(0, y_before);
        }, before);
      }
    }
  }
  if (checked >= 0) await tabs.nth(checked).evaluate((input) => {
    (input as HTMLInputElement).checked = true;
  });
  if (viewport !== null) await page.setViewportSize(viewport);
  return picked;
}

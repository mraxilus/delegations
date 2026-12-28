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
//   Read also counts each pair of pieces shown that run along one line and belong to links that
//     share no end. Piece names each link it runs along in `data-link`, base first, comma apart.
//     Pair runs along one line where both pieces run one way, their axes stand within
//     `SLACK_LINE`, and their spans overlap or stand closer than `GAP_LINE`. So eye reads them as
//     one link, as Architect found on #1481. Links of one base share line out, and links of one
//     card share line in, as #1481D4 rules, so read leaves those pairs out. Pair whose ends some
//     third piece joins is one line through junction, so read leaves it out too.
//   Read counts each pair of pieces shown along one line whose spans overlap past `SLACK_LINE`,
//     whatever their links. Line drawn twice shows dashes out of phase, as Architect found on
//     #1481, so each stretch draws once.
//   Read counts each jog: piece shorter than `MIN_JOG` that turns into piece of its own link at
//     each end, as #1481D5 rules.
//   Read counts each crossing with no gap: horizontal and vertical piece crossing inside both,
//     where no piece ends and no `.hop` shows, whatever their links (#1481D9 rejected). Gap is
//     `.hop`, patch of page's colour over line under, as Progress page draws it (#1481D5).
//     Pieces that run along one link meet where it turns, as junction, so read leaves them out.
//   Read counts each arrowhead whose line runs past its base, so line hides its point, and each
//     whose point stands off edge of every card it faces, as Architect found on #1481. Head is
//     `::after` of piece of class `arrow-right` or `arrow-left`; its border across is its length.
//   Read counts each joint whose square some part of no piece covers, and each that both its
//     pieces cover, as Architect found on #1481. Joint is where horizontal and vertical piece meet
//     and either ends: corner, or junction of line into line. Its square spans width of both
//     lines, centred where their axes meet. Crossing inside both pieces is no joint.
//     Cost: read takes box of each piece, not dashes it paints, so dashed corner that starts on
//       gap reads covered.
//   Read clicks each card again where it clicked, and counts card that stays selected. Then it
//     clicks card before it, then card, and counts other cards left selected, and card itself
//     where it is not. Selection holds one card alone, as Architect ruled (#1544D1). Twin label
//     of class `unpick` stands over selected card and clears selection, so read clicks no twin
//     as card, and reads none as card. Each click on card reads scroll, and largest one counts.
//     Cost: first card shown has no card before it, so its selection is not moved there.
//     Cost: read clicks no tick of table, so its twin is held by suites alone.
//   Walker of library map is `#walker` of Progress page (`walker.nim`), at foot of view. Read sets
//     each width driver names for it, at height of phone, `HEIGHT_WALK`. It taps each box with
//     lineage, `rect[data-hops]`, scrolled to foot of view first. It then walks up to first hop,
//     opens names, taps each name of each hop, and walks down to last hop.
//     After each tap it keeps box ringed as target where it stands outside room by more than
//       `SLACK_SCROLL`. Room is view above walker, inside map's scroll box. It also keeps tap on
//       box or name that rings other box than one tapped, and box whose `Escape` leaves lineage
//       shown. It names box tapped or named where there is one, else box ringed, as `rect#<id>`.
//     Architect found taps of mock-up left box under walker, on #1514. So view shows box each
//       tap goes to.
//     Read asks for less motion, so each scroll lands at once, and taps run in page without
//       waits. Cost: smooth scroll goes unread; it ends where scroll at once lands.
//     Read keeps one entry for each box, kind of tap and width, with most it stood outside.
//   Page in false language runs each message longer, and in brackets (`words.nim`). Read opens
//     every `details` and shows every filter and tab in turn, sets each width driver names, and
//     keeps each element whose message leaves its box (XIII.9). Box is nearest ancestor that lays
//     its text out as block. Text leaves it past either side, or past its foot. Ancestor that hides
//     what passes it cuts text at its own edge. Ancestor that scrolls holds text it lets reader
//     reach, on axis it scrolls. Text past right edge of page is cut too.
//     Read takes geometry of text, since cut leaves words in page.
//     Cost: text of SVG goes unread, since no line of it wraps; nor is text of `option`, which
//       browser lays out itself, nor hover text.
//     Cost: read takes text node that holds bracket. So node that stands inside message, between
//       two pieces of markup, goes unread.

import type { Locator, Page } from '@playwright/test';

/** Least gap, in CSS pixels, between two blocks of card that stack; intended, not measured:
 *  nearer, two blocks read as one. */
export const GAP_MIN = 4;

/** Most characters of its words that finding quotes from box, as `LENGTH_CONTEXT` of
 *  `src/pga_benchmark/pages/worded.nim`: some eight words, enough to find box by. */
export const LENGTH_HELD = 48;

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

/** Least CSS pixels of piece between two turns of one link before it reads as jog; intended, not
 *  measured: jogs Architect found on #1481 ran 10 to 22 px. */
export const MIN_JOG = 24;

/** Most CSS pixels square of joint may stand open, or two pieces may overlap on it, before joint
 *  reads as notched or stacked; rounding. */
export const SLACK_JOINT = 0.5;

/** Height of viewport while widths are read, in CSS pixels; height wraps nothing. */
const HEIGHT_READ = 900;

/** CSS pixels from inner corner of card where click lands, past border and radius of corner. */
const INSET_CLICK = 6;

/** Height of viewport while walker is read, in CSS pixels: view of phone, iPhone 13, where room
 *  above walker is least. */
const HEIGHT_WALK = 664;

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

/** One card of layers whose click scrolls page, draws what is not its own, runs links that share no
 *  end along one line, draws one stretch twice, jogs, crosses with no gap, hides or strands
 *  arrowhead, leaves square of joint open or covers it twice, leaves card before it selected, or
 *  stays selected on second click, at one width. */
export interface Picked {
  element: string;
  holds: string;
  width: number;
  scrolled: number;
  foreign: number;
  missing: number;
  overlapping: number;
  doubled: number;
  jogging: number;
  crossing: number;
  hidden: number;
  adrift: number;
  notched: number;
  stacked: number;
  others: number;
  stuck: number;
}

/** One box walker of library map rings outside room above walker, or in place of box tapped, or
 *  leaves shown after `Escape`, at one width, for one kind of tap. */
export interface Walked {
  element: string;
  tap: string;
  width: number;
  outside: number;
  wrong: number;
}

/** One element whose message leaves its box, on page in false language, at one width. */
export interface Spilled {
  element: string;
  words: string;
  width: number;
  overflow: number;
}

/** Name each count of `Picked` that reads fault where it is past zero; twin of `faults` of
 *  `checkPicked` (`render.nim`), which words each. */
const FAULTS_PICKED = ['foreign', 'missing', 'overlapping', 'doubled', 'jogging', 'crossing',
  'hidden', 'adrift', 'notched', 'stacked', 'others', 'stuck'] as const;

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
    clipped.push(...await page.evaluate(async (
      [width_read, slack, length_held]: [number, number, number],
    ) => {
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
          const holds = words.join(' ').replace(/\s+/g, ' ').trim().slice(0, length_held);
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
    }, [width, SLACK_CLIP, LENGTH_HELD] as [number, number, number]));
  }
  if (viewport !== null) await page.setViewportSize(viewport);
  return clipped;
}

/** Read every element of page in false language whose message leaves its box, and every head of
 *  layer that runs into card under it, at each width, on each tab. */
export async function readSpilled(page: Page, widths: number[]): Promise<Spilled[]> {
  const viewport = page.viewportSize();
  const spilled: Spilled[] = [];
  for (const width of widths) {
    await page.setViewportSize({ width, height: HEIGHT_READ });
    spilled.push(...await page.evaluate(async (
      [width_read, slack, length_held]: [number, number, number],
    ) => {
      await document.fonts.ready;
      const found = new Map<string, Spilled>();

      // Name element by tag, id and classes, as `readCrowded` names it.
      const named = (element: Element): string => {
        const classes = (element.getAttribute('class') ?? '').split(/\s+/)
          .filter((name) => name.length > 0).map((name) => `.${name}`).join('');
        return `${element.tagName.toLowerCase()}${element.id ? `#${element.id}` : ''}${classes}`;
      };

      // Measure how far text passes edges of its box, and of each ancestor that hides it.
      //   Letters stand taller than their line where line height is tight, so foot of text is
      //     foot of its line.
      const overflowOf = (text: DOMRect, parent: Element): number => {
        const height_line = parseFloat(getComputedStyle(parent).lineHeight);
        const foot = text.bottom - Math.max(0, (text.height - height_line) / 2 || 0);
        let overflow = 0;
        let is_boxed = false;
        let is_scrolled = false;
        for (let at: Element | null = parent; at !== null; at = at.parentElement) {
          const style = getComputedStyle(at);
          if (style.display === 'contents') continue;
          const box = at.getBoundingClientRect();
          const is_block = style.display !== 'inline';
          const is_hiding_x = style.overflowX === 'hidden' || style.overflowX === 'clip';
          const is_hiding_y = style.overflowY === 'hidden' || style.overflowY === 'clip';
          is_scrolled ||= style.overflowX === 'auto' || style.overflowX === 'scroll';
          if (!is_scrolled && ((is_block && !is_boxed) || is_hiding_x)) {
            overflow = Math.max(overflow, text.right - box.right, box.left - text.left);
          }
          if ((is_block && !is_boxed) || is_hiding_y) {
            overflow = Math.max(overflow, foot - box.bottom);
          }
          is_boxed ||= is_block;
        }
        return is_scrolled ? overflow : Math.max(overflow, text.right - window.innerWidth);
      };

      // Read each message drawn now, by text node that holds one of its brackets.
      const readMessages = (): void => {
        const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
        const range = document.createRange();
        for (let node = walker.nextNode(); node !== null; node = walker.nextNode()) {
          const parent = node.parentElement;
          const words = node.textContent ?? '';
          if (parent === null || !/[\u27e6\u27e7]/.test(words)) continue;
          if (parent.closest('svg, script, style, option') !== null) continue;
          range.selectNodeContents(node);
          let overflow = 0;
          for (const line of range.getClientRects()) {
            if (line.width > 0) overflow = Math.max(overflow, overflowOf(line, parent));
          }
          if (overflow <= slack) continue;
          const key = `${named(parent)}\n${words}`;
          const prior = found.get(key);
          if (prior !== undefined && prior.overflow >= overflow) continue;
          found.set(key, {
            element: named(parent), words: words.replace(/\s+/g, ' ').trim().slice(0, length_held),
            width: width_read, overflow: Math.ceil(overflow),
          });
        }
      };

      // Read how far head of layer runs into card under it, since head takes height of its words
      //   and card stands at height that build found for head.
      const readHeads = (): void => {
        for (const head of document.querySelectorAll('.layers .layer-head')) {
          const box = head.getBoundingClientRect();
          if (box.width === 0) continue;
          let overflow = 0;
          for (const card of head.parentElement?.querySelectorAll(':scope > .node') ?? []) {
            const under = card.getBoundingClientRect();
            const is_beside = under.right <= box.left || under.left >= box.right;
            if (under.width === 0 || is_beside || under.top < box.top) continue;
            overflow = Math.max(overflow, box.bottom - under.top);
          }
          if (overflow <= slack) continue;
          const words = (head.textContent ?? '').replace(/\s+/g, ' ').trim();
          const key = `${named(head)}\n${words}`;
          const prior = found.get(key);
          if (prior !== undefined && prior.overflow >= overflow) continue;
          found.set(key, {
            element: named(head), words: words.slice(0, length_held), width: width_read,
            overflow: Math.ceil(overflow),
          });
        }
      };

      for (const details of document.querySelectorAll('details')) details.open = true;
      const toggles = [...document.querySelectorAll<HTMLInputElement>('.toggle input')];
      const tabs = [...document.querySelectorAll<HTMLInputElement>('nav.tabs input[type="radio"]')];
      for (const is_toggled of toggles.length > 0 ? [false, true] : [false]) {
        for (const toggle of toggles) toggle.checked = is_toggled;
        for (const tab of tabs.length > 0 ? tabs : [null]) {
          if (tab !== null) tab.checked = true;
          readMessages();
          readHeads();
        }
      }
      return [...found.values()];
    }, [width, SLACK_CLIP, LENGTH_HELD] as [number, number, number]));
  }
  if (viewport !== null) await page.setViewportSize(viewport);
  return spilled;
}

/** Read every card of layers whose click scrolls page, shows piece of link outside its lineage,
 *  hides piece of its lineage, runs links that share no end along one line, draws one stretch
 *  twice, jogs, crosses with no gap, hides or strands arrowhead, leaves card before it selected, or
 *  stays selected on second click, at each width, on each tab. */
export async function readPicked(page: Page, widths: number[]): Promise<Picked[]> {

  // Aim at inner corner of card brought into view, where no link stands.
  const aim = async (card: Locator): Promise<[number, number] | null> => {
    await card.scrollIntoViewIfNeeded();
    const box = await card.boundingBox();
    if (box === null) return null;
    return [box.x + box.width - INSET_CLICK, box.y + box.height - INSET_CLICK];
  };

  // Click as reader does, and give how far page scrolls under it.
  const clickScroll = async (point: [number, number]): Promise<number> => {
    const y_before = await page.evaluate(() => window.scrollY);
    await page.mouse.click(...point);
    return Math.round(await page.evaluate(() => window.scrollY) - y_before);
  };

  // Keep scroll of larger size, so any click that scrolls reads.
  const larger = (a: number, b: number): number => (Math.abs(b) > Math.abs(a) ? b : a);

  // Clear every box that labels of layers check, then scroll back.
  const clear = async (card: Locator, y: number): Promise<void> => {
    await card.evaluate((element, y_before) => {
      for (const label of element.closest('.layers')?.querySelectorAll('label[for]') ?? []) {
        const input = document.getElementById(label.getAttribute('for') ?? '');
        if (input instanceof HTMLInputElement) input.checked = false;
      }
      window.scrollTo(0, y_before);
    }, y);
  };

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
      const cards = page.locator('.layers label.node[for]:not(.unpick)');
      const count = await cards.count();
      let previous: Locator | null = null;
      for (let k = 0; k < count; k += 1) {
        const card = cards.nth(k);
        if (!(await card.isVisible())) continue;

        // Bring card into view, then aim at its inner corner, where no link stands.
        const point = await aim(card);
        if (point === null) continue;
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
          element,
          [y_before, width_read, slack_line, gap_line, min_jog, slack_joint, length_held],
        ): Picked => {
          const name = (element.getAttribute('for') ?? '').replace(/^pick-/, '');
          type Line = { links: [string, string][]; is_horizontal: boolean; axis: number;
            from: number; to: number; rect: DOMRect };
          const lines: Line[] = [];
          const hops: DOMRect[] = [];
          const cards: DOMRect[] = [];
          let foreign = 0;
          let missing = 0;
          let hidden = 0;
          let adrift = 0;
          const root = element.closest('.layers');
          for (const card of root?.querySelectorAll('.node:not(.unpick)') ?? []) {
            const layout = card.closest('.layers-columns, .layers-bands');
            if (layout !== null && getComputedStyle(layout).display === 'none') continue;
            cards.push(card.getBoundingClientRect());
          }
          for (const piece of root?.querySelectorAll('.segment, .hop') ?? []) {
            const layout = piece.closest('.layers-columns, .layers-bands');
            if (layout !== null && getComputedStyle(layout).display === 'none') continue;
            const is_shown = getComputedStyle(piece).display !== 'none';
            if (piece.classList.contains('hop')) {
              if (is_shown) hops.push(piece.getBoundingClientRect());
              continue;
            }
            const is_own = ['data-solid', 'data-dashed'].some((attribute) =>
              (piece.getAttribute(attribute) ?? '').split(/\s+/).includes(name));
            if (is_shown && !is_own) foreign += 1;
            if (!is_shown && is_own) missing += 1;
            const link = piece.getAttribute('data-link');
            if (!is_shown || link === null) continue;
            const rect = piece.getBoundingClientRect();
            const is_horizontal = piece.classList.contains('h');
            lines.push({
              links: link.split(/,\s*/).map((pair) => {
                const [base = '', built = ''] = pair.trim().split(/\s+/);
                return [base, built] as [string, string];
              }),
              is_horizontal,
              axis: is_horizontal ? (rect.top + rect.bottom) / 2 : (rect.left + rect.right) / 2,
              from: is_horizontal ? rect.left : rect.top,
              to: is_horizontal ? rect.right : rect.bottom,
              rect,
            });

            // Find tip and base of arrowhead, and tell whether line hides point or tip strands.
            const is_right = piece.classList.contains('arrow-right');
            if (!is_right && !piece.classList.contains('arrow-left')) continue;
            const head = getComputedStyle(piece, '::after');
            const axis = (rect.top + rect.bottom) / 2;
            const length = parseFloat(is_right ? head.borderLeftWidth : head.borderRightWidth);
            const tip = is_right ? rect.right - parseFloat(head.right)
              : rect.left + parseFloat(head.left);
            const base = is_right ? tip - length : tip + length;
            if (is_right ? rect.right > base + slack_line : rect.left < base - slack_line) {
              hidden += 1;
            }
            if (!cards.some((card) => card.top <= axis && axis <= card.bottom &&
              Math.abs((is_right ? card.left : card.right) - tip) <= slack_line)) adrift += 1;
          }
          const isRelated = (a: Line, b: Line) => a.links.some(([base, built]) =>
            b.links.some(([other_base, other_built]) =>
              base === other_base || built === other_built));
          const isSharingLink = (a: Line, b: Line) => a.links.some(([base, built]) =>
            b.links.some(([other_base, other_built]) =>
              base === other_base && built === other_built));
          const isEndAt = (q: Line, x: number, y: number) => q.is_horizontal
            ? Math.abs(q.axis - y) <= slack_line &&
              (Math.abs(q.from - x) <= slack_line || Math.abs(q.to - x) <= slack_line)
            : Math.abs(q.axis - x) <= slack_line &&
              (Math.abs(q.from - y) <= slack_line || Math.abs(q.to - y) <= slack_line);

          // Tell whether pieces on axis of `a` cover span between two ends, as through junction.
          const isBridged = (a: Line, from: number, to: number) => {
            let reach = from;
            for (const q of lines.filter((q) => q.is_horizontal === a.is_horizontal &&
              Math.abs(q.axis - a.axis) <= slack_line).sort((p, q) => p.from - q.from)) {
              if (q.from <= reach + slack_line) reach = Math.max(reach, q.to);
            }
            return reach >= to - slack_line;
          };

          // Count pairs that share no end and run one way on one axis, and meet off junction.
          let overlapping = 0;
          for (const [i, a] of lines.entries()) {
            for (const b of lines.slice(i + 1)) {
              if (isRelated(a, b) || a.is_horizontal !== b.is_horizontal) continue;
              if (Math.abs(a.axis - b.axis) > slack_line) continue;
              const gap = Math.max(a.from, b.from) - Math.min(a.to, b.to);
              if (gap >= gap_line) continue;
              if (gap > -slack_line && isBridged(a, Math.min(a.to, b.to), Math.max(a.from, b.from)))
                continue;
              overlapping += 1;
            }
          }

          // Count pairs drawn along one line whose spans overlap, whatever their links.
          let doubled = 0;
          for (const [i, a] of lines.entries()) {
            for (const b of lines.slice(i + 1)) {
              if (a.is_horizontal !== b.is_horizontal) continue;
              if (Math.abs(a.axis - b.axis) > slack_line) continue;
              if (Math.min(a.to, b.to) - Math.max(a.from, b.from) > slack_line) doubled += 1;
            }
          }

          // Count jogs: short piece that turns into piece of its own link at both ends.
          let jogging = 0;
          for (const p of lines) {
            if (p.to - p.from >= min_jog) continue;
            const turns = lines.filter((q) => isSharingLink(p, q) &&
              q.is_horizontal !== p.is_horizontal);
            const isTurnAt = (at: number) => turns.some((q) => p.is_horizontal
              ? isEndAt(q, at, p.axis) : isEndAt(q, p.axis, at));
            if (isTurnAt(p.from) && isTurnAt(p.to)) jogging += 1;
          }

          // Count crossings inside both pieces, where no piece ends, that no gap shows.
          let crossing = 0;
          for (const h of lines.filter((q) => q.is_horizontal)) {
            for (const v of lines.filter((q) => !q.is_horizontal)) {
              if (isSharingLink(h, v)) continue;
              const [x, y] = [v.axis, h.axis];
              if (x <= h.from + slack_line || x >= h.to - slack_line) continue;
              if (y <= v.from + slack_line || y >= v.to - slack_line) continue;
              if (lines.some((q) => isEndAt(q, x, y))) continue;
              if (hops.some((r) => r.left <= x && x <= r.right && r.top <= y && y <= r.bottom))
                continue;
              crossing += 1;
            }
          }

          // Count joints whose square stands open in part, and those both pieces cover.
          let notched = 0;
          let stacked = 0;
          const isCovered = (x: number, y: number) => lines.some(({ rect }) =>
            rect.left <= x && x <= rect.right && rect.top <= y && y <= rect.bottom);
          for (const h of lines.filter((q) => q.is_horizontal)) {
            for (const v of lines.filter((q) => !q.is_horizontal)) {
              const [x, y] = [v.axis, h.axis];
              const [half_x, half_y] = [v.rect.width / 2, h.rect.height / 2];
              if (x < h.from - half_x - slack_line || x > h.to + half_x + slack_line) continue;
              if (y < v.from - half_y - slack_line || y > v.to + half_y + slack_line) continue;
              if (x > h.from + half_x + slack_line && x < h.to - half_x - slack_line &&
                y > v.from + half_y + slack_line && y < v.to - half_y - slack_line) continue;
              const signs: [number, number][] = [[-1, -1], [1, -1], [-1, 1], [1, 1]];
              if (!signs.every(([sign_x, sign_y]) => isCovered(x + sign_x * (half_x - slack_joint),
                y + sign_y * (half_y - slack_joint)))) notched += 1;
              const across = Math.min(h.rect.right, v.rect.right) -
                Math.max(h.rect.left, v.rect.left);
              const down = Math.min(h.rect.bottom, v.rect.bottom) -
                Math.max(h.rect.top, v.rect.top);
              if (across > slack_joint && down > slack_joint) stacked += 1;
            }
          }
          const scrolled = Math.round(window.scrollY - y_before);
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
            holds: words.join(' ').replace(/\s+/g, ' ').trim().slice(0, length_held),
            width: width_read,
            scrolled,
            foreign,
            missing,
            overlapping,
            doubled,
            jogging,
            crossing,
            hidden,
            adrift,
            notched,
            stacked,
            others: 0,
            stuck: 0,
          };
        }, [before, width, SLACK_LINE, GAP_LINE, MIN_JOG, SLACK_JOINT, LENGTH_HELD] as
          [number, number, number, number, number, number, number]);

        // Click again where card stands, as reader does, then tell whether it stays selected.
        await page.evaluate((y_before) => window.scrollTo(0, y_before), before);
        read.scrolled = larger(read.scrolled, await clickScroll(point));
        read.stuck = await card.evaluate((element) => {
          const input = document.getElementById(element.getAttribute('for') ?? '');
          return input instanceof HTMLInputElement && input.checked ? 1 : 0;
        });

        // Select card before it, then card, and count boxes of other cards left checked.
        //   Card left unchecked counts too, since selection did not move to it.
        await clear(card, before);
        const at_previous = previous === null ? null : await aim(previous);
        if (at_previous !== null) {
          await page.mouse.click(...at_previous);
          const at_card = await aim(card);
          if (at_card !== null) read.scrolled = larger(read.scrolled, await clickScroll(at_card));
          read.others = await card.evaluate((element) => {
            const own = element.getAttribute('for') ?? '';
            const isChecked = (id: string) => {
              const input = document.getElementById(id);
              return input instanceof HTMLInputElement && input.checked;
            };
            const ids = new Set<string>();
            for (const label of element.closest('.layers')
              ?.querySelectorAll('label.node[for]:not(.unpick)') ?? []) {
              ids.add(label.getAttribute('for') ?? '');
            }
            ids.delete(own);
            return [...ids].filter(isChecked).length + (isChecked(own) ? 0 : 1);
          });
        }
        if (Math.abs(read.scrolled) > SLACK_SCROLL ||
          FAULTS_PICKED.some((fault) => read[fault] !== 0)) picked.push(read);

        // Clear boxes and scroll back, so next card reads page as it was.
        await clear(card, before);
        previous = card;
      }
    }
  }
  if (checked >= 0) await tabs.nth(checked).evaluate((input) => {
    (input as HTMLInputElement).checked = true;
  });
  if (viewport !== null) await page.setViewportSize(viewport);
  return picked;
}


/** Tap each box of library map and each control of its walker, at each width, and say each tap
 *  whose box ends outside room above walker, or is other box than one tapped for. */
export async function readWalked(page: Page, widths: number[]): Promise<Walked[]> {
  const has_walker = await page.evaluate(() =>
    document.querySelector('svg.map rect[data-hops]') !== null);
  if (!has_walker) return [];
  const viewport = page.viewportSize();
  const walked = new Map<string, Walked>();
  await page.emulateMedia({ reducedMotion: 'reduce' });
  for (const width of widths) {
    await page.setViewportSize({ width, height: HEIGHT_WALK });
    const read = await page.evaluate(([width_read, slack]) => {
      const svg = document.querySelector('svg.map');
      const walker = document.getElementById('walker');
      if (svg === null || walker === null) {
        throw new Error('Page with lineages draws walker; got none.');
      }
      const found: { element: string; tap: string; outside: number; wrong: number }[] = [];
      const arrow = (act: string): HTMLButtonElement | null =>
        walker.querySelector(`button[data-act="${act}"]`);

      // Judge box walker rings as target: where it stands against room, and whether tap named it.
      const judge = (tap: string, named?: string): void => {
        const target = svg.querySelector('rect.lineage-target');
        const wrong = target === null || (named !== undefined && target.id !== named) ? 1 : 0;
        let outside = 0;
        if (target !== null) {
          const box = target.getBoundingClientRect();
          const bar = walker.hidden ? innerHeight : walker.getBoundingClientRect().top;
          const holder = target.closest('.figure-art');
          const art = holder === null ? { left: 0, right: innerWidth } :
            holder.getBoundingClientRect();
          outside = Math.max(0, -box.top, box.bottom - bar, Math.max(0, art.left) - box.left,
            box.right - Math.min(innerWidth, art.right));
        }
        if (outside > slack || wrong > 0) {
          const element = `rect#${named ?? target?.id ?? ''}`;
          found.push({ element, tap, outside: Math.round(outside), wrong });
        }
      };

      // Tap each box from foot of view, then walk its lineage: up, names of each hop, down.
      for (const box of svg.querySelectorAll('rect[data-hops]')) {
        box.scrollIntoView({ block: 'end', inline: 'nearest' });
        box.dispatchEvent(new MouseEvent('click', { bubbles: true }));
        judge('select', box.id);
        while (arrow('up')?.disabled === false) {
          arrow('up')?.click();
          judge('up');
        }
        walker.querySelector<HTMLElement>('.walker-label')?.click();
        judge('open');
        for (;;) {
          for (const name of walker.querySelectorAll<HTMLElement>('.walker-name')) {
            name.click();
            judge('name', name.dataset.box);
          }
          if (arrow('down')?.disabled !== false) break;
          arrow('down')?.click();
          judge('down');
        }
        document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }));
        if (!walker.hidden || svg.classList.contains('lineage-shown')) {
          found.push({ element: `rect#${box.id}`, tap: 'clear', outside: 0, wrong: 1 });
        }
      }
      window.scrollTo(0, 0);
      return found.map((entry) => ({ ...entry, width: width_read }));
    }, [width, SLACK_SCROLL] as [number, number]);

    // Keep one entry for each box, kind of tap and width, with most it stood outside.
    for (const entry of read) {
      const key = `${entry.element} ${entry.tap} ${entry.width}`;
      const kept = walked.get(key);
      walked.set(key, kept === undefined ? entry : {
        ...kept,
        outside: Math.max(kept.outside, entry.outside),
        wrong: Math.max(kept.wrong, entry.wrong),
      });
    }
  }
  await page.emulateMedia({ reducedMotion: null });
  if (viewport !== null) await page.setViewportSize(viewport);
  return [...walked.values()];
}

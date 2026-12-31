// Read which rows search box shows for each text typed, against words each row holds; not Nim
//   because real keys and browser's own cascade reach page through Playwright, as `text.ts` says.
//   Row is `details.row` with words in `data-find`, and box is `#find` (`docket.nim`). Script
//     `find.nim` ties words to row by place alone, so script one row out shows other rows. Suites
//     hold rule of search natively, and no suite runs that wiring.
//   Read types with keys, as reader does, on each tab of `nav.tabs`, with typed rows shown. Then
//     it compares rows that stand with rows whose words hold each word typed, read from page anew.
//     Every row stands on some tab before first key, or read fails, since it would judge less than
//     page shows.
//   Texts come from rows that stand on tab, in this order (`textsTab`).
//     Rarest word of first, middle and last row, each. Filter one row out shows other row.
//     First and last of those at once, which narrow: rows that hold one of them alone go.
//     Nothing, which brings each row back.
//     Symbol of first row, then part of its first word in upper case, as box offers them.
//   Last text stays in box while next tab shows, and while typed rows hide after last tab. So
//     script that filters only what shows leaves wrong rows there.
//   Rows are data alone: driver words and judges them (`render.nim`), where suites reach them
//     (Article II.9).
//   Cost: page is read at one viewport, Playwright's default, and dropdowns beside box stay as they
//     stand at rest. Words of `data-find` are not held to words row draws, which suites hold.

import type { Locator, Page } from '@playwright/test';

/** Rows that box of search shows or hides against their words, for one text typed on one tab. */
export interface Searched {
  tab: string;
  typed: string;
  kept: string[];
  lost: string[];
}

/** Mark rows that stand on tab `index`, and choose texts to type there from their words. */
async function textsTab(page: Page, index: number): Promise<string[]> {
  return await page.evaluate((tab) => {
    const rows = [...document.querySelectorAll<HTMLElement>('details.row[data-find]')]
      .filter((row) => row.getClientRects().length > 0);
    for (const row of rows) row.dataset.standing = `${row.dataset.standing ?? ''} ${tab}`;
    if (rows.length === 0) return [];
    const held = rows.map((row) => row.dataset.find ?? '');
    const split = (words: string): string[] => words.split(/\s+/).filter((word) => word.length > 0);
    const rarest = (words: string): string => split(words)
      .map((word) => ({ word, count: held.filter((other) => other.includes(word)).length }))
      .reduce((a, b) => (b.count < a.count ? b : a)).word;
    const [first, middle, last] = [0, Math.floor(held.length / 2), held.length - 1]
      .map((at) => rarest(held[at] ?? ''));
    const words = split(held[0] ?? '');
    const symbol = words.find((word) => /[^\x00-\x7F]/.test(word)) ?? words[words.length - 1];
    const part = (words[0] ?? '').slice(1).toUpperCase();
    return [first ?? '', middle ?? '', last ?? '', `${first} ${last}`, '', `${symbol} ${part}`];
  }, index);
}

/** Compare rows that show now with rows whose words hold each word of `text`.
 *  Row that shows is held to its words; row that hides is, where it stood on tab `index`. */
async function readRows(page: Page, index: number, text: string): Promise<[string[], string[]]> {
  return await page.evaluate(([tab, typed]) => {
    const words = typed.toLowerCase().split(' ').filter((word) => word.length > 0);
    const kept: string[] = [];
    const lost: string[] = [];
    for (const row of document.querySelectorAll<HTMLElement>('details.row[data-find]')) {
      const held = row.dataset.find ?? '';
      const is_found = words.every((word) => held.includes(word));
      const is_shown = row.getClientRects().length > 0;
      if (is_shown && !is_found) kept.push(held);
      if (is_found && !is_shown && row.matches(`[data-standing~="${tab}"]`)) lost.push(held);
    }
    return [kept, lost];
  }, [index, text] as [number, string]);
}

/** Type each text in search box on each tab, and say each whose rows are not those that hold it. */
export async function readSearched(page: Page): Promise<Searched[]> {
  const box = page.locator('#find');
  if (await box.count() === 0) return [];
  const tabs = page.locator('nav.tabs input[type="radio"]');
  const count_tabs = await tabs.count();
  const checked = await tabs.evaluateAll((inputs) =>
    inputs.findIndex((input) => (input as HTMLInputElement).checked));
  const toggle = page.locator('#typed');
  const has_toggle = await toggle.count() > 0;
  const was_toggled = has_toggle && await toggle.isChecked();

  // Set state of input without click, since read is of box alone.
  const set = async (input: Locator, is_checked: boolean): Promise<void> => {
    await input.evaluate((element, is_on) => {
      (element as HTMLInputElement).checked = is_on;
    }, is_checked);
  };

  // Type over what box holds, as reader does.
  const type = async (text: string): Promise<void> => {
    await box.selectText();
    await page.keyboard.press('Delete');
    await page.keyboard.type(text);
  };

  // Mark rows of every tab before first key, so row some text fails to bring back still counts.
  if (has_toggle) await set(toggle, true);
  const names: string[] = [];
  const texts: string[][] = [];
  for (let tab = 0; tab < Math.max(count_tabs, 1); tab += 1) {
    if (count_tabs > 0) await set(tabs.nth(tab), true);
    names.push(count_tabs > 0 ? await tabs.nth(tab).getAttribute('id') ?? '' : '');
    texts.push(await textsTab(page, tab));
  }
  const unread = await page.locator('details.row[data-find]:not([data-standing])').count();
  if (unread > 0 || texts.some((list) => list.length === 0)) {
    throw new Error('Every row of page with search box stands on some tab, and every tab shows ' +
      `row; got \`${unread}\` rows that never stand, on \`${names.length}\` tabs.`);
  }

  // Click into box as reader does, so box that takes no click fails read.
  await box.click();

  // Read rows that text of tab before leaves, then type each text of this one.
  const searched: Searched[] = [];
  let left = '';
  const read = async (tab: number): Promise<void> => {
    const [kept, lost] = await readRows(page, tab, left);
    if (kept.length + lost.length > 0) {
      searched.push({ tab: names[tab] ?? '', typed: left, kept, lost });
    }
  };
  for (const [tab, list] of texts.entries()) {
    if (count_tabs > 0) await set(tabs.nth(tab), true);
    await read(tab);
    for (const text of list) {
      await type(text);
      left = text;
      await read(tab);
    }
  }

  // Hide typed rows as page opens, under text that still stands; rows it hides are no fault then.
  if (has_toggle) {
    await set(toggle, false);
    const tab = names.length - 1;
    const [kept] = await readRows(page, tab, left);
    if (kept.length > 0) searched.push({ tab: names[tab] ?? '', typed: left, kept, lost: [] });
  }

  // Return page to what it was, so reads after see it as before.
  await type('');
  await page.evaluate(() => {
    for (const row of document.querySelectorAll<HTMLElement>('details.row[data-standing]')) {
      delete row.dataset.standing;
    }
  });
  if (has_toggle) await set(toggle, was_toggled);
  if (checked >= 0) await set(tabs.nth(checked), true);
  return searched;
}

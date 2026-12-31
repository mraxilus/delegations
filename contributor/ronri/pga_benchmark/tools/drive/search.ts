// Read which rows search box shows for each text typed, against words each row holds; not Nim
//   because real keys and browser's own cascade reach page through Playwright, as `text.ts` says.
//   Row is `details.row` with words in `data-find`, and box is `#find` (`docket.nim`). Script
//     `find.nim` reads words of each row at load alone, so row whose words it holds for other row
//     would show in its place. Suites hold rule natively, and no rule holds that wiring.
//   Read types with keys, as reader does, on each tab of `nav.tabs`, with typed rows shown. Then
//     it compares rows that stand with rows whose words hold each word typed, read from page anew.
//     Row that did not stand before first key tells nothing, so read leaves it out.
//   Texts come from first, middle and last row that stand: word of each that fewest rows hold.
//     So filter that is one row out shows other row. Then first and last of those words at once,
//     which narrow, and then nothing, which brings each row back.
//   Rows are data alone: driver words and judges them (`render.nim`), where suites reach them
//     (Article II.9).
//   Cost: page is read at one viewport, Playwright's default, and dropdowns beside box stay as they
//     stand at rest. Folding of case goes unread, since words typed are lower case already.

import type { Locator, Page } from '@playwright/test';

/** Rows that box of search shows or hides against their words, for one text typed on one tab. */
export interface Searched {
  tab: string;
  typed: string;
  kept: string[];
  lost: string[];
}

/** Type each text in search box on each tab, and say each whose rows are not those that hold it. */
export async function readSearched(page: Page): Promise<Searched[]> {
  const box = page.locator('#find');
  if (await box.count() === 0) return [];

  // Show rows of every kind, so read holds each row that some control can show.
  const typed_rows = page.locator('#typed');
  const has_typed_rows = await typed_rows.count() > 0;
  const was_typed = has_typed_rows && await typed_rows.isChecked();
  const set = async (is_checked: boolean): Promise<void> => {
    if (has_typed_rows) await typed_rows.evaluate((input, is_on) => {
      (input as HTMLInputElement).checked = is_on;
    }, is_checked);
  };
  await set(true);

  // Show tab, and give its name.
  const show = async (tab: Locator): Promise<string> => await tab.evaluate((input) => {
    (input as HTMLInputElement).checked = true;
    return input.id;
  });

  // Note rows that stand on each tab before first key, and choose word of three of them that
  //   fewest rows hold. So row that some text fails to bring back still counts on tabs after.
  const tabs = page.locator('nav.tabs input[type="radio"]');
  const count_tabs = await tabs.count();
  const checked = await tabs.evaluateAll((inputs) =>
    inputs.findIndex((input) => (input as HTMLInputElement).checked));
  const names: string[] = [];
  const texts: string[][] = [];
  for (let tab = 0; tab < Math.max(count_tabs, 1); tab += 1) {
    names.push(count_tabs === 0 ? '' : await show(tabs.nth(tab)));
    const chosen = await page.evaluate((index) => {
      const rows = [...document.querySelectorAll<HTMLElement>('details.row[data-find]')]
        .filter((row) => row.getClientRects().length > 0);
      for (const row of rows) row.dataset.standing = `${row.dataset.standing ?? ''} ${index}`;
      const held = rows.map((row) => row.dataset.find ?? '');
      const rarest = (words: string): string => {
        const counted = words.split(/\s+/).filter((word) => word.length > 0)
          .map((word) => ({ word, count: held.filter((other) => other.includes(word)).length }));
        return counted.reduce((a, b) => (b.count < a.count ? b : a)).word;
      };
      const at = [...new Set([0, Math.floor(held.length / 2), held.length - 1])];
      return held.length === 0 ? [] : at.map((k) => rarest(held[k] ?? ''));
    }, tab);
    if (chosen.length === 0) {
      throw new Error(`Tab with search box shows rows to find; got none on \`${names[tab]}\`.`);
    }
    texts.push([...chosen, `${chosen[0]} ${chosen[chosen.length - 1]}`, '']);
  }

  // Type each text over one before it, and compare rows that stand with words each holds.
  const searched: Searched[] = [];
  for (const [tab, typed_there] of texts.entries()) {
    if (count_tabs > 0) await show(tabs.nth(tab));
    for (const text of typed_there) {
      await box.selectText();
      await page.keyboard.press('Delete');
      await page.keyboard.type(text);
      const read = await page.evaluate(([index, words_typed]) => {
        const words = words_typed.split(' ').filter((word) => word.length > 0);
        const kept: string[] = [];
        const lost: string[] = [];
        const standing = `details.row[data-standing~="${index}"]`;
        for (const row of document.querySelectorAll<HTMLElement>(standing)) {
          const held = row.dataset.find ?? '';
          const is_found = words.every((word) => held.includes(word));
          const is_shown = row.getClientRects().length > 0;
          if (is_shown && !is_found) kept.push(held);
          if (is_found && !is_shown) lost.push(held);
        }
        return { kept, lost };
      }, [tab, text] as [number, string]);
      if (read.kept.length + read.lost.length > 0) {
        searched.push({ tab: names[tab] ?? '', typed: text, ...read });
      }
    }
  }

  // Return page to what it was, so reads after see it as before.
  await page.evaluate(() => {
    for (const row of document.querySelectorAll<HTMLElement>('details.row[data-standing]')) {
      delete row.dataset.standing;
    }
  });
  await set(was_typed);
  if (checked >= 0) await show(tabs.nth(checked));
  return searched;
}

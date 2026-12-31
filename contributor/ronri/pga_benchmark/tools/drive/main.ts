// Render each page `drive` builds, and write as data what each draws, font faces it ships,
//   where two blocks of card touch, where box of layers clips, where click on card of layers
//   moves page, draws what is not its own, or runs links of two sources along one line, and where
//   search box shows rows that lack words typed; not Nim because question is browser's own cascade
//   and layout, asked through Playwright's API, which Nim reaches only through glue that would
//   leave every expression run inside page unchecked string.
//   Run by `nim r tools/build.nim drive`, which builds every page and control page of layout,
//     wraps each in skeleton it goes up in as `build/hosted/<name>.html`, and names output files,
//     then widths to read boxes at, then widths to click cards at, then each page, here as
//     arguments (`argumentsHarness` of `render.nim`).
//   Verdict is never here. `koch drive` resolves `written.json` and judges font faces
//     (`font_stacks.nim` of curator; CONTRIBUTOR.md, Pages and assets), and driver judges
//     crowded, clipped, picked, walked and searched files (`render.nim`).
//   Collector (`text.ts`) reads each page, and control page `koch drive` writes, which lands as
//     page `control`. Layout (`layout.ts`) and search (`search.ts`) read each page, and control
//     page of layout, which stays out of `written.json`: it is no page project ships, and
//     `koch drive` would judge it as one.
//   Data alone crosses, keyed by page: in `written.json`, shape curator reads, i.e. `runs`,
//     `declared` and `refused`; in crowded file, each pair of blocks of card that touch; in
//     clipped file, each box of layers that clips, with width it clips at; in picked file, each
//     card of layers whose click scrolls page, draws what is not its own, runs links that share no
//     end along one line, jogs, or crosses with no gap, with width; in walked file, each box of
//     map whose tap on walker leaves its target outside room above bar, or rings what was not
//     named, with tap and width; in searched file, each text typed whose rows are not those that
//     hold its words, with tab; in spilled file, each element of page in false language whose
//     message leaves its box, with width.
//   Chromium is one `PGA_CHROMIUM` names, else Playwright's own, which `package-lock.json`
//     pins through `@playwright/test` and `drive` fetches first.

import { chromium, type Browser } from '@playwright/test';
import { mkdirSync, writeFileSync } from 'node:fs';
import { basename, dirname } from 'node:path';
import { pathToFileURL } from 'node:url';
import { clearFontFaces, writeFontFaces, type Declared } from './font_faces';
import {
  readClipped, readCrowded, readPicked, readSpilled, readWalked, type Clipped, type Crowded,
  type Picked, type Spilled, type Walked,
} from './layout';
import { readSearched, type Searched } from './search';
import { collect, type Refused, type Run } from './text';

/** Variable naming Chromium to drive in place of Playwright's own. */
const VARIABLE_CHROMIUM = 'PGA_CHROMIUM';

/** Exit code where harness failed before writing what it read, as driver's own. */
const EXIT_FAILED = 1;

/** Exit code where command line names no output or no page, as driver's usage error. */
const EXIT_USAGE = 2;

/** Option naming page read for layout alone; twin of `FLAG_LAYOUT_ONLY` in `render.nim`. */
const FLAG_LAYOUT_ONLY = '--layout-only';

/** Option naming page read for text alone; twin of `FLAG_TEXT_ONLY` in `render.nim`. */
const FLAG_TEXT_ONLY = '--text-only';

/** Option naming page in false language, read for its messages alone; twin of `FLAG_WORDS_ONLY` in
 *  `render.nim`. */
const FLAG_WORDS_ONLY = '--words-only';

/** Option naming widths to read boxes of layers at, comma apart; twin of `FLAG_WIDTHS` in
 *  `render.nim`. */
const FLAG_WIDTHS = '--widths';

/** Option naming widths to click cards of layers at, comma apart; twin of `FLAG_WIDTHS_PICKED` in
 *  `render.nim`. */
const FLAG_WIDTHS_PICKED = '--widths-picked';

/** Text printed on usage error. */
const USAGE = 'Usage: node build/drive/main.js <written.json> <crowded.json> <clipped.json> ' +
  '<picked.json> <walked.json> <searched.json> <spilled.json> ' +
  `${FLAG_WIDTHS} <width,...> ${FLAG_WIDTHS_PICKED} <width,...> <page.html>... ` +
  `[${FLAG_LAYOUT_ONLY} <page.html>] [${FLAG_WORDS_ONLY} <page.html>]... ` +
  `[${FLAG_TEXT_ONLY} <page.html>]`;

/** What one page writes, as `written.json` holds it for `koch drive`. */
interface Written {
  runs: Run[];
  declared: Declared[];
  refused: Refused[];
}

/** One page command line names, with reads it takes. */
interface Named {
  path: string;
  should_read_layout: boolean;
  should_read_text: boolean;
  should_read_words: boolean;
}

/** What reads of one page gave; read page did not take gives nothing. */
interface Read {
  written?: Written;
  crowded?: Crowded[];
  clipped?: Clipped[];
  picked?: Picked[];
  walked?: Walked[];
  searched?: Searched[];
  spilled?: Spilled[];
}

/** Read pages command line names after output files, each with reads it takes; none where option
 *  names no page. */
function parsePages(words: string[]): Named[] | undefined {
  const pages: Named[] = [];
  for (let k = 0; k < words.length; k += 1) {
    const word = words[k] ?? '';
    if (word !== FLAG_LAYOUT_ONLY && word !== FLAG_TEXT_ONLY && word !== FLAG_WORDS_ONLY) {
      pages.push({
        path: word, should_read_layout: true, should_read_text: true, should_read_words: false,
      });
      continue;
    }
    k += 1;
    const path = words[k];
    if (path === undefined) return undefined;
    pages.push({
      path,
      should_read_layout: word === FLAG_LAYOUT_ONLY,
      should_read_text: word === FLAG_TEXT_ONLY,
      should_read_words: word === FLAG_WORDS_ONLY,
    });
  }
  return pages;
}

/** Read widths option `name` flags, each whole count of CSS pixels; none where option is
 *  malformed. */
function parseWidths(
  name: string, flag: string | undefined, list: string | undefined,
): number[] | undefined {
  if (flag !== name || list === undefined) return undefined;
  const widths = list.split(',').map((word) => Number(word));
  return widths.every((width) => Number.isInteger(width) && width > 0) ? widths : undefined;
}

/** Render one page, take each read command line asks of it, and say what each gave. */
async function pageRead(
  browser: Browser, named: Named, directory: string, widths: number[], widths_picked: number[],
): Promise<Read> {
  const page = await browser.newPage();
  await page.goto(pathToFileURL(named.path).href);
  const read: Read = {};
  const said: string[] = [];

  // Read layout first, since collector shows every element and so lays page out anew.
  if (named.should_read_layout) {
    read.crowded = await readCrowded(page);
    read.clipped = await readClipped(page, widths);
    read.picked = await readPicked(page, widths_picked);
    read.walked = await readWalked(page, widths_picked);
    read.searched = await readSearched(page);
    said.push(
      `${read.crowded.length} crowded pairs`,
      `${read.clipped.length} clipped boxes`,
      `${read.picked.length} picked cards`,
      `${read.walked.length} walked boxes`,
      `${read.searched.length} searched texts`,
    );
  }

  // Read messages of page in false language, which takes no other read.
  if (named.should_read_words) {
    read.spilled = await readSpilled(page, widths);
    said.push(`${read.spilled.length} spilled messages`);
  }

  // Collect what page draws, and write each font face it ships beside `written.json`.
  if (named.should_read_text) {
    const collected = await collect(page);
    read.written = {
      runs: collected.runs,
      declared: writeFontFaces(collected.rules, directory),
      refused: collected.refused,
    };
    const codepoints = new Set(collected.runs.flatMap((run) => run.codepoints));
    said.push(
      `${collected.count_elements} elements`,
      `${collected.runs.length} strings`,
      `${codepoints.size} distinct characters`,
      `${read.written.declared.length} font faces declared`,
      `${collected.refused.length} refused`,
    );
  }
  await page.close();
  console.log(`Rendered ${basename(named.path, '.html')}: ${said.join(', ')}.`);
  return read;
}

/** Write one document mapping each page read to what was read of it, as JSON. */
function writeDocument(path: string, pages: Map<string, unknown>): void {
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, `${JSON.stringify(Object.fromEntries(pages), null, 2)}\n`);
}

/** Render every page command line names, write what each held, and say exit code. */
async function main(): Promise<number> {
  const [
    path_written, path_crowded, path_clipped, path_picked, path_walked, path_searched, path_spilled,
    flag, list, flag_picked, list_picked, ...words
  ] = process.argv.slice(2);
  const widths = parseWidths(FLAG_WIDTHS, flag, list);
  const widths_picked = parseWidths(FLAG_WIDTHS_PICKED, flag_picked, list_picked);
  const pages = parsePages(words);
  if (path_written === undefined || path_crowded === undefined || path_clipped === undefined ||
      path_picked === undefined || path_walked === undefined || path_searched === undefined ||
      path_spilled === undefined || widths === undefined || widths_picked === undefined ||
      pages === undefined || pages.length === 0) {
    console.error(USAGE);
    return EXIT_USAGE;
  }
  const directory = dirname(path_written);
  clearFontFaces(directory);
  const path_chromium = process.env[VARIABLE_CHROMIUM] ?? '';
  const browser = await chromium.launch(
    path_chromium.length > 0 ? { executablePath: path_chromium } : {},
  );
  console.log(`Chromium ${browser.version()} renders each page.`);
  const written = new Map<string, Written>();
  const crowded = new Map<string, Crowded[]>();
  const clipped = new Map<string, Clipped[]>();
  const picked = new Map<string, Picked[]>();
  const walked = new Map<string, Walked[]>();
  const searched = new Map<string, Searched[]>();
  const spilled = new Map<string, Spilled[]>();
  const names = new Set<string>();
  try {
    for (const named of pages) {
      const name = basename(named.path, '.html');
      if (names.has(name)) throw new Error(`Each page read has name of its own; got \`${name}\`.`);
      names.add(name);
      const read = await pageRead(browser, named, directory, widths, widths_picked);
      if (read.written !== undefined) written.set(name, read.written);
      if (read.crowded !== undefined) crowded.set(name, read.crowded);
      if (read.clipped !== undefined) clipped.set(name, read.clipped);
      if (read.picked !== undefined) picked.set(name, read.picked);
      if (read.walked !== undefined) walked.set(name, read.walked);
      if (read.searched !== undefined) searched.set(name, read.searched);
      if (read.spilled !== undefined) spilled.set(name, read.spilled);
    }
  } finally {
    await browser.close();
  }
  writeDocument(path_written, written);
  writeDocument(path_crowded, crowded);
  writeDocument(path_clipped, clipped);
  writeDocument(path_picked, picked);
  writeDocument(path_walked, walked);
  writeDocument(path_searched, searched);
  writeDocument(path_spilled, spilled);
  return 0;
}

main().then(
  (code) => process.exit(code),
  (error: unknown) => {
    console.error(error instanceof Error ? error.message : String(error));
    process.exit(EXIT_FAILED);
  },
);

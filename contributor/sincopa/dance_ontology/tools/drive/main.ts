// Read each page `drive` builds, and control page `koch drive` writes, with one collector, and
//   write what it read for `koch drive` to resolve; not Nim because question is browser's own
//   cascade, asked through Playwright's API, which Nim reaches only through glue that would leave
//   every expression run inside page unchecked string.
//   Run by `nim r tools/build.nim drive`, which builds every page, wraps each as publish host
//     does into `build/hosted/<name>.html`, and names output file, then each page, then control
//     page where it stands, here as arguments. Page is named by its file, so control page
//     `build/font-faces/control.html` reads as page `control`.
//   Writes `written.json` (`written.ts`); `koch drive` resolves font stack of each element against
//     `cmap` of each font face page ships, and reports each finding (CONTRIBUTOR.md, Pages and
//     assets). This resolves no font face and judges none.
//   Holds that heading of each page is last step of its title, and that no page that person uses as
//       program shows its path (`headings.ts`).
//   Holds three laws of its own on Explorer: part on costs measures only while open (`costs.ts`),
//     keyboard focus stands on frame after each move (`focus.ts`), and choice made in middle of
//     move is danced, and nothing else (`choices.ts`). One more stands on simulation: host finds no
//     canvas under drag of its view, and drag turns it (`drags.ts`). Another stands on Reference:
//     no badge of card covers other one (`badges.ts`). Recorder takes four bands that
//     stand in for real ones, and saves what they sent (`recorder.ts`). Page of app shows what core
//     of app says, and stays right where phone throws it away (`phone.ts`).
//   Chromium is one `DANCE_CHROMIUM` names, else Playwright's own, which `package-lock.json`
//     pins through `@playwright/test` and `drive` fetches first. `design/shot.nim` and
//     `tools/build.nim` read same variable, each under its own copy of name, so one browser
//     serves all three.

import { chromium, type Browser } from '@playwright/test';
import { basename } from 'node:path';
import { pathToFileURL } from 'node:url';
import { holdBadges } from './badges';
import { holdChoices } from './choices';
import { holdCosts } from './costs';
import { holdDrags } from './drags';
import { holdFocus } from './focus';
import { holdHeading, holdProgram } from './headings';
import { holdPhone } from './phone';
import { holdRecorder } from './recorder';
import { readWritten, type Written } from './text';
import { writeWritten } from './written';

/**
 * Variable naming Chromium to drive in place of Playwright's own.
 *   Copied in `tools/build.nim` and `design/shot.nim`, which read same variable.
 */
const VARIABLE_CHROMIUM = 'DANCE_CHROMIUM';

/** Name of Explorer as `drive` writes it, which harness acts on. */
const PAGE_EXPLORER = 'app-artifact';

/** Name of simulation as `drive` writes it, whose view takes drag. */
const PAGE_SIMULATION = 'design-rig';

/** Name of Reference as `drive` writes it, whose cards carry badges. */
const PAGE_REFERENCE = 'design-reference';

/** Name of recorder as `drive` writes it, which takes bands that stand in for real ones. */
const PAGE_RECORDER = 'recorder-recorder';

/** Name of page of app as `drive` writes it, which runs beside core of app. */
const PAGE_PHONE = 'phone-phone';

/** Name of page that `koch drive` writes for its own control, which is no page of project. */
const PAGE_CONTROL = 'control';

/** Exit code where harness failed before writing what it read, as driver's own. */
const EXIT_FAILED = 1;

/** Exit code where command line names no output or no page, as driver's usage error. */
const EXIT_USAGE = 2;


/** Render one page, and read what it writes and declares. */
async function writtenPage(browser: Browser, path: string): Promise<Written> {
  const page = await browser.newPage();
  await page.goto(pathToFileURL(path).href);
  const written = await readWritten(page);
  const name = basename(path, '.html');
  if (name !== PAGE_CONTROL) await holdHeading(page, name);
  if (name === PAGE_EXPLORER || name === PAGE_SIMULATION) await holdProgram(page, name);
  await page.close();

  // Say what page holds, so run shows each page was read.
  const counted = new Set(written.runs.flatMap((run) => run.codepoints));
  console.log(
    `Read ${name}: ${written.count_elements} elements, ` +
      `${written.runs.length} strings, ${counted.size} distinct characters, ` +
      `${written.declared.length} font faces.`,
  );
  return written;
}


/** Render every page command line names, write what each held, and say exit code. */
async function main(): Promise<number> {
  const [output, ...paths] = process.argv.slice(2);
  if (output === undefined || paths.length === 0) {
    console.error('Usage: node build/drive/main.js <written.json> <page.html>...');
    return EXIT_USAGE;
  }
  const named = process.env[VARIABLE_CHROMIUM] ?? '';
  const browser = await chromium.launch(named.length > 0 ? { executablePath: named } : {});
  const pages = new Map<string, Written>();
  try {
    for (const path of paths) {
      const name = basename(path, '.html');
      pages.set(name, await writtenPage(browser, path));
      if (name === PAGE_SIMULATION) await holdDrags(browser, path);
      if (name === PAGE_REFERENCE || name === PAGE_SIMULATION) await holdBadges(browser, path);
      if (name === PAGE_RECORDER) await holdRecorder(browser, path);
      if (name === PAGE_PHONE) await holdPhone(browser, path);
      if (name !== PAGE_EXPLORER) continue;
      await holdCosts(browser, path);
      await holdFocus(browser, path);
      await holdChoices(browser, path);
    }
  } finally {
    await browser.close();
  }
  writeWritten(output, pages);
  return 0;
}

main().then(
  (code) => process.exit(code),
  (error: unknown) => {
    console.error(error instanceof Error ? error.message : String(error));
    process.exit(EXIT_FAILED);
  },
);

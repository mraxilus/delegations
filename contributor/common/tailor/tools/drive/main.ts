// Drive each built page in Chromium, and write what they draw for judge of font faces; not Nim
//   because Playwright's API gives trusted press, touch and key, which no import reaches.
//   Clock of page stands still, and each check moves it, so slow machine reaches same verdict.

import { availableParallelism } from 'node:os';
import { chromium } from '@playwright/test';
import { DRIVES_DESK, openDesk } from './desk.js';
import { DRIVES_EDITOR, openEditor } from './editor.js';
import { writeFonts } from './fonts.js';
import { countFailed, report } from './pages.js';
import { DRIVES_TITLES } from './titles.js';

/** Variable naming Chromium to drive in place of Playwright's own. */
const VARIABLE_CHROMIUM = 'TAILOR_CHROMIUM';

async function main(): Promise<number> {
  const path = process.env[VARIABLE_CHROMIUM] ?? '';
  const browser = await chromium.launch(path === '' ? {} : { executablePath: path });
  console.log(`Chromium ${browser.version()} runs each page.`);

  // Drive each modality on page of its own; one that stops leaves others to run.
  //   As many go side by side as machine has cores, since each page is 7 MB of script to start.
  //     All at once, page took over 8 s to open on runner, and drive stopped there.
  //   Word as argument keeps drives whose name holds it, for person who changes one of them.
  const word = process.argv[2] ?? '';
  const drives = [...DRIVES_DESK, ...DRIVES_EDITOR, ...DRIVES_TITLES]
    .filter(({ name }) => name.includes(word));
  const queue = drives.values();
  await Promise.all(Array.from({ length: availableParallelism() }, async () => {
    for (const drive of queue) {
      await drive(browser).catch((error: unknown) => {
        report(`${drive.name} runs to its end`, false,
          error instanceof Error ? error.stack : error);
      });
    }
  }));
  if (word === '') await writeFonts(new Map([['desk', await openDesk(browser)],
    ['editor', await openEditor(browser)]]), await browser.newPage());
  await browser.close();
  console.log(`${countFailed()} findings`);
  return countFailed() === 0 ? 0 : 1;
}

main().then((code) => { process.exitCode = code; }, (error: unknown) => {
  console.error(error);
  process.exitCode = 1;
});

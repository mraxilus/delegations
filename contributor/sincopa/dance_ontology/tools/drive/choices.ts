// Hold that reader who changes their mind in middle of move gets what they chose, and nothing else,
//   on built page; not Nim because question is browser's own, asked through Playwright's API, which
//   Nim reaches only through glue that would leave every expression run inside page unchecked
//   string.
//   Move lands by timer, and compound move keeps its second half waiting for its first. So newer
//       choice has to drop what waits, and each control has to act from frame that it shows.
//     Lists and close drawing show frame couple leave until move lands.
//     Wide drawing shows couple in frame they move to as soon as they leave, and lights its ways.
//   Domain: each frame, each move and compound move from it, under each drawing, and each control
//       in its middle. Those are lists, lit nodes of wide drawing, `undo`, `reset`, `start`, other
//       size of window, and motion that system reduces.
//     Close drawing folds its nodes away in that middle, so none is pressed there. It is asked for
//         lists and other size alone, since no drawing takes part in rest of them.
//     Middle is before first landing, where every timer is held. After it, each control acts from
//         frame couple stand in, as at rest.
//   Timers run at once here, in their own order, so no dance is waited for (Article IX.12).
//   Presses are clicks sent in page, through listener of page itself.
//     Real keys take five times as long, and `focus.ts` holds them.

import type { Browser, Page } from '@playwright/test';
import { pathToFileURL } from 'node:url';
import { timePage } from './timers';

/** Control on offer: selector that finds it, and frame that it goes to. */
type Control = { selector: string; frame: string };

/** What page shows of dance: frame couple stand in, and each move danced, oldest first. */
type Danced = { frame: string; moves: string[] };

/** Controls that offer move: buttons of lists, and nodes that wide drawing lights. */
const [LISTS, NODES] =
  ['[data-action="move"], [data-action="compound"]', 'g.node.reachable, g.node.two'];

/** Width of window at which page opens in each drawing, and width that opens it in other one. */
const DRAWINGS = [
  { name: 'Overview', width: 1400, width_other: 700 },
  { name: 'Dynamic', width: 700, width_other: 1400 },
];

/** Height of window, tall enough that whole drawing is on screen. */
const HEIGHT = 1000;


/** Press each control in turn, while no timer runs. */
async function press(page: Page, selectors: string[]): Promise<void> {
  await page.evaluate((selectors) => {
    window.timing.is_holding = true;
    for (const selector of selectors) {
      const control = document.querySelector(selector);
      if (control === null) throw new Error(`Page offers control; got none for \`${selector}\`.`);
      control.dispatchEvent(new MouseEvent('click', { bubbles: true }));
    }
  }, selectors);
}


/** Let every timer run until each move ended, and read what was danced. */
async function settle(page: Page): Promise<Danced> {
  return await page.evaluate(async () => {
    window.timing.release();
    await window.timing.settled();
    const stood = document.querySelector('g.node.here, g.node.held');
    const moves = [...document.querySelectorAll<HTMLElement>('.history li')];
    return {
      frame: stood?.getAttribute('data-frame') ?? '',
      moves: moves.map((move) => move.innerText).reverse(),
    };
  });
}


/** List each control on offer now. */
async function controls(page: Page, selector: string): Promise<Control[]> {
  return await page.locator(selector).evaluateAll((elements) => elements.map((element) => {
    const action = element.getAttribute('data-action');
    const frame = element.getAttribute(action === null ? 'data-frame' : 'data-value') ?? '';
    return {
      selector: action === null ? `g.node[data-frame="${frame}"]` :
        `[data-action="${action}"][data-value="${frame}"]`,
      frame,
    };
  }));
}


/** Hold each choice in middle of move, on page at `path`; throw where law fails. */
export async function holdChoices(browser: Browser, path: string): Promise<void> {
  const wrong: string[] = [];
  let count = 0;
  for (const { name: drawing, width, width_other } of DRAWINGS) {
    const page = await browser.newPage({
      reducedMotion: 'no-preference', viewport: { width, height: HEIGHT },
    });
    await timePage(page);
    await page.goto(pathToFileURL(path).href);
    await page.evaluate(() => { window.timing.is_hurried = true; });
    for (const { selector: opened, frame: from } of await controls(page, '[data-action="start"]')) {
      const start = ['[data-action="view"][data-value="Atlas"]', opened];
      await press(page, start);
      const offered = await controls(page, LISTS);

      // Dance each one whole, so it is known by its words and by frame that it ends in.
      const whole = new Map<string, Danced>();
      for (const control of offered) {
        await settle(page);
        await press(page, [...start, control.selector]);
        whole.set(control.frame, await settle(page));
      }

      for (const first of offered) {
        const danced = whole.get(first.frame)!;
        const check = (choice: string, got: Danced, expected: Danced): void => {
          count += 1;
          if (got.frame === expected.frame && got.moves.join() === expected.moves.join()) return;
          wrong.push(`\`${first.frame}\` from \`${from}\` in ${drawing}, then ${choice}: ` +
            `\`${got.moves.join('; ')}\``);
        };

        // Lists offer ways out of frame couple leave, so choice there takes place of first one.
        //   First half chosen by name is no change of mind, in either order.
        const isHalf = (chosen: Danced): boolean =>
          danced.moves.length > 1 && danced.moves[0] === chosen.moves[0];
        for (const second of offered) {
          const chosen = whole.get(second.frame)!;
          await press(page, [...start, first.selector, second.selector]);
          check(`\`${second.frame}\``, await settle(page), isHalf(chosen) ? danced : chosen);
        }

        // Other size of window changes drawing alone.
        await press(page, [...start, first.selector]);
        await page.setViewportSize({ width: width_other, height: HEIGHT });
        check('other size', await settle(page), danced);
        await page.setViewportSize({ width, height: HEIGHT });
        if (drawing !== 'Overview') continue;

        // Lit node of wide drawing is where couple go next, from frame that it shows them in.
        await press(page, [...start, first.selector]);
        for (const node of await controls(page, NODES)) {
          await settle(page);
          await press(page, [...start, first.selector, node.selector]);
          const got = await settle(page);
          const is_after = got.moves[0] === danced.moves[0];
          check(`node \`${node.frame}\``, got, {
            frame: node.frame, moves: is_after ? got.moves : danced.moves.slice(0, 1),
          });
        }

        // Taking back and starting anew each do that one thing, and timers of move are dropped.
        const nothing = { frame: from, moves: [] };
        for (const action of ['undo', 'reset']) {
          await settle(page);
          await press(page, [...start, first.selector, `[data-action="${action}"]`]);
          check(action, await settle(page), nothing);
        }
        await press(page, [...start, first.selector, ...start]);
        check('start', await settle(page), nothing);

        // Undo in middle of later move leaves step before it.
        await press(page, [...start, first.selector]);
        await settle(page);
        await press(page, ['[data-action="move"]', '[data-action="undo"]']);
        check('later undo', await settle(page), danced);

        // Motion that system reduces in middle tells next choice at once, and nothing after it.
        for (const second of offered) {
          const chosen = whole.get(second.frame)!;
          if (second === first || isHalf(chosen) || chosen.moves[0] === danced.moves[0]) continue;
          await press(page, [...start, first.selector]);
          await page.emulateMedia({ reducedMotion: 'reduce' });
          await press(page, [second.selector]);
          check(`\`${second.frame}\` reduced`, await settle(page), chosen);
          await page.emulateMedia({ reducedMotion: 'no-preference' });
        }
      }
    }
    await page.close();
  }
  if (count === 0) throw new Error('Some frame offers move; got none.');
  if (wrong.length > 0) {
    throw new Error(`Choice in middle of move is danced, and nothing else; got ${wrong.length} ` +
      `others of ${count}, as ${wrong.slice(0, 6).join(', and ')}.`);
  }
  console.log(`Held choice of Explorer in middle of move, ${count} times.`);
}

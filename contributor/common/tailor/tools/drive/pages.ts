// Open page on simulated clock with speech that check feeds, and give each modality real events;
//   not Nim because Playwright's API gives trusted press, touch and key, which no import reaches.

import { type Browser, type BrowserContextOptions, type Page } from '@playwright/test';

/** Moment at which each page opens, so that clock on desk always shows same time. */
const OPENED = new Date('2026-12-27T10:10:00Z');

/** Speech that check feeds in place of microphone. */
declare global {
  interface Window { say(text: string): void; mumble(text: string): void }
}

let count_failed = 0;

/** Print one check, and remember whether any failed. */
export function report(claim: string, is_held: boolean, evidence: unknown): void {
  console.log(`${is_held ? 'ok    ' : 'FAILED'} ${claim}${is_held ? '' : `: ${String(evidence)}`}`);
  if (!is_held) count_failed += 1;
}

/** Count checks that failed so far. */
export function countFailed(): number { return count_failed; }

/** Place in window, in pixels. */
export type Spot = readonly [x: number, y: number];

/** Widths at which drive reads words, down to 320 of WCAG 2.2, criterion 1.4.10. */
export const WIDTHS = [1280, 780, 390, 360, 320] as const;

/** Page under drive, with signals of person. */
export class Seat {
  constructor(readonly page: Page) {}

  /** Open built page on clock that stands still until check moves it. */
  static async open(browser: Browser, path: string, options: BrowserContextOptions = {}):
      Promise<Seat> {
    const context = await browser.newContext(
      { viewport: { width: 1280, height: 800 }, ...options });
    const page = await context.newPage();
    page.setDefaultTimeout(8000);
    page.on('pageerror', (error) => { report('page raises nothing', false, error.message); });
    page.on('console', (message) => {
      if (message.type() === 'error') report('page logs no error', false, message.text());
    });
    await page.clock.install({ time: OPENED });
    await page.addInitScript(() => {
      let heard: ((event: unknown) => void) | undefined;
      class Recognition {
        onstart?: () => void; onend?: () => void; onresult?: (event: unknown) => void;
        start(): void { heard = (event) => this.onresult?.(event); this.onstart?.(); }
        stop(): void { this.onend?.(); }
      }
      Reflect.set(window, 'SpeechRecognition', Recognition);
      const feed = (transcript: string, isFinal: boolean): void => {
        heard?.({ resultIndex: 0, results: [Object.assign([{ transcript }], { isFinal })] });
      };
      window.say = (text) => { feed(text, true); };
      window.mumble = (text) => { feed(text, false); };
    });
    await page.goto(`file://${process.cwd()}/${path}`);
    await page.clock.pauseAt(new Date(OPENED.getTime() + 60_000));
    return new Seat(page);
  }

  /** Text of element. */
  async text(selector: string): Promise<string> {
    return (await this.page.textContent(selector)) ?? '';
  }

  /** File of program, as page writes it. */
  async file(): Promise<string> { return this.page.inputValue('#file'); }

  /** Tell whether file holds action. */
  async holds(action: string): Promise<boolean> {
    return (await this.file()).includes(`  (${action}`);
  }

  /** What page answered last. */
  async told(): Promise<string> { return this.text('#told'); }

  /** Pixel at place of desk that digits name. */
  async spot(digits: string): Promise<Spot> {
    const box = await this.page.locator('#desk').boundingBox();
    if (box === null) throw new Error('Desk should stand in view.');
    let [x, y, size] = [0, 0, 1];
    for (let i = 0; i < digits.length; i += 2) {
      size /= 9;
      y += (Number(digits.charAt(i)) - 1) * size;
      x += (Number(digits.charAt(i + 1)) - 1) * size;
    }
    return [box.x + (x + size / 2) * box.width, box.y + (y + size / 2) * box.height];
  }

  /** Middle of element, in pixels. */
  async middle(selector: string): Promise<Spot> {
    const box = await this.page.locator(selector).first().boundingBox();
    if (box === null) throw new Error(`Element should stand in view; got \`${selector}\`.`);
    return [box.x + box.width / 2, box.y + box.height / 2];
  }

  /** Let simulated time pass. */
  async pass(milliseconds: number): Promise<void> { await this.page.clock.runFor(milliseconds); }

  /** Tell page that nobody pressed, as while voice or eyes act; else let browser say it. */
  async unpressed(is_so: boolean): Promise<void> {
    await this.page.evaluate((is_so) => {
      if (is_so) Object.defineProperty(navigator, 'userActivation',
        { configurable: true, value: { isActive: false } });
      else Reflect.deleteProperty(navigator, 'userActivation');
    }, is_so);
  }

  /** Press at place. */
  async tap(spot: Spot): Promise<void> { await this.page.mouse.click(...spot); }

  /** Press, travel and let go, and let time pass meanwhile. */
  async drag(from: Spot, to: Spot, milliseconds = 500): Promise<void> {
    const { mouse } = this.page;
    await mouse.move(...from);
    await mouse.down();
    await mouse.move((from[0] + to[0]) / 2, (from[1] + to[1]) / 2, { steps: 4 });
    await this.pass(milliseconds);
    await mouse.move(...to, { steps: 4 });
    await mouse.up();
  }

  /** Press keys, one after another. */
  async keys(...names: string[]): Promise<void> {
    for (const name of names) await this.page.keyboard.press(name);
  }

  /** Type line and end it. */
  async line(text: string): Promise<void> {
    await this.page.fill('#line', text);
    await this.page.press('#line', 'Enter');
  }

  /** Speak phrase. */
  async say(text: string): Promise<void> {
    await this.page.evaluate((spoken) => { window.say(spoken); }, text);
  }

  /** Speak beginning of phrase, whose end is still to come. */
  async mumble(text: string): Promise<void> {
    await this.page.evaluate((spoken) => { window.mumble(spoken); }, text);
  }

  /** Bring pointer that stands in for eyes to place. */
  async look(spot: Spot): Promise<void> { await this.page.mouse.move(...spot, { steps: 3 }); }

  /** Look at place until page takes it. */
  async rest(spot: Spot): Promise<void> { await this.look(spot); await this.pass(1050); }

  /** Rest eyes on element. */
  async restOn(selector: string): Promise<void> { await this.rest(await this.middle(selector)); }

  /** Swipe some steps over middle of desk. */
  async swipe(dx: number, dy: number, steps = 1): Promise<void> {
    const [x, y] = await this.spot('55');
    const { mouse } = this.page;
    await mouse.move(x, y);
    await mouse.down();
    await mouse.move(x + dx * (steps * 44 + 4), y + dy * (steps * 44 + 4), { steps: 6 });
    await mouse.up();
  }

  /** Hold that example shows behind line while line is empty, and at no other time. */
  async checkExample(): Promise<void> {
    const seen: string[] = [];
    for (const text of ['', 'x', '']) {
      await this.page.fill('#line', text);
      seen.push(await this.page.$eval('#hint', (node) => getComputedStyle(node).visibility));
    }
    report('example shows while line is empty alone', seen.join() === 'visible,hidden,visible',
      seen.join());
    await this.page.emulateMedia({ forcedColors: 'active' });
    const [example, typed] = await this.page.$$eval('#hint, #line',
      (all) => all.map((node) => getComputedStyle(node).color));
    report('example differs from typed words in forced colours', example !== typed, example);
    await this.page.emulateMedia({ forcedColors: null });
  }

  /** Hold that modality alone did each action of grid. */
  async checkAlone(modality: string, count: number): Promise<void> {
    const marks = await this.page.$$eval(`[id^="mark-"][id$="-${modality}"]`,
      (all) => all.map((node) => node.className));
    report(`${modality} alone did each of ${count} actions`,
      marks.length === count && marks.every((mark) => mark === 'alone'), marks.join());
  }
}

/** Find words that leave their box, or that no table gave where page is dressed. */
export async function findWordsLoose(page: Page, is_dressed: boolean): Promise<string[]> {
  return page.evaluate((is_checked) => {
    const loose: string[] = [];
    const data = '.name, .parameter, code, kbd, #cells, .note p, #letters, #languages, #abc, ' +
      '.choice, .topic, .value, .next, #tags, .control, [data-is=data]';
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    for (let node = walker.nextNode(); node !== null; node = walker.nextNode()) {
      const parent = node.parentElement;
      const text = node.textContent?.trim() ?? '';
      if (parent === null || text === '' || parent.closest('script, style, svg') !== null) continue;
      if (is_checked && parent.closest(data) === null && !text.startsWith('['))
        loose.push(`no table gave “${text.slice(0, 40)}”`);

      // Words of person can end in ellipsis, on card and in row.
      if (parent.offsetParent === null || parent.closest('.thing, #cells, #value-heading') !== null)
        continue;
      const range = document.createRange();
      range.selectNodeContents(node);
      const [words, box] = [range.getBoundingClientRect(), parent.getBoundingClientRect()];
      // Words in middle of box leave it by half on each side, so their width counts too.
      const is_wide = words.width > box.width + 1 || words.right > box.right + 1.5;
      if (parent.closest('.unseen') === null && (is_wide || words.right > innerWidth + 1))
        loose.push(`leaves its box: “${text.slice(0, 40)}”`);
    }
    if (document.documentElement.scrollWidth > innerWidth) loose.push('page scrolls sideways');

    // Button grows with its words, so its own box says nothing of board under it.
    const edge = document.querySelector('#letters')?.getBoundingClientRect().right ?? innerWidth;
    for (const button of document.querySelectorAll('#letters button'))
      if (button.getBoundingClientRect().right > edge + 0.5)
        loose.push(`leaves board: “${button.textContent ?? ''}”`);

    // Word that breaks inside itself stands in its box, and still nobody reads it.
    for (const node of document.querySelectorAll('#letters button')) {
      const text = node.firstChild;
      if (text === null) continue;
      for (const found of (text.textContent ?? '').matchAll(/\S+/g)) {
        const range = document.createRange();
        range.setStart(text, found.index);
        range.setEnd(text, found.index + found[0].length);
        if (range.getClientRects().length > 1) loose.push(`breaks inside: “${found[0]}”`);
      }
    }

    // Browser cuts placeholder in silence and never wraps it, so none holds words.
    for (const box of document.querySelectorAll<HTMLInputElement>('input[placeholder]'))
      if (box.placeholder.trim() !== '') loose.push(`placeholder holds “${box.placeholder}”`);
    return loose;
  }, is_dressed);
}

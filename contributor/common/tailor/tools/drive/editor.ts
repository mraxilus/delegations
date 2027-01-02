// Drive page of settings by real events, one modality at time, then two together; not Nim because
//   Playwright's API gives trusted press, touch and key, which no import reaches.
//   Suites hold values, topics and lines, so this holds only that events reach them, and what page
//   shows of them.

import { readFileSync } from 'node:fs';
import { type Browser, type BrowserContextOptions, type Page } from '@playwright/test';
import { findWordsLoose, report, Seat, WIDTHS } from './pages.js';

const PAGE = 'build/page/editor.html';
const PAGE_FALSE = 'build/page/editor_false.html';

/** Settings of menu, in order in which outline walks them. */
const SETTINGS = ['typeface', 'size', 'glosses', 'colours', 'bars', 'labels', 'spacing', 'heading',
  'theme'] as const;
type Setting = typeof SETTINGS[number];

/** Settings that are on or off, whose row takes them. */
const SWITCHES: readonly string[] = ['glosses', 'colours', 'bars'];

/** Topics that person opens on way to each setting. */
const TOPICS: Record<Setting, readonly string[]> = {
  typeface: ['ciska', 'ciska-lerfu'], size: ['ciska', 'ciska-lerfu'],
  glosses: ['ciska', 'ciska-valsi'], colours: ['ciska', 'ciska-valsi'],
  bars: ['ciska', 'ciska-pagbu'], labels: ['ciska', 'ciska-pagbu'],
  spacing: ['ciska'], heading: ['ciska'], theme: ['tarmi', 'tarmi-skari'],
};
const LETTERS = 'abcdefghijklmnopqrstuvwxyz,. \'';

const row = (setting: string): string => `#told-${setting}`;
const branch = (topic: string): string => `#topic-${topic}`;
const choice = (setting: string, change: string): string =>
  `#control-${setting} [data-change="${change}"]`;
const letter = (index: number): string => `[data-letter="${index}"]`;
const [BACK, FINISH, TURN] = [LETTERS.length, LETTERS.length + 1, LETTERS.length + 2];

/** Page of settings, with what person sees of its menu. */
class Desk extends Seat {
  /** Open page of settings. */
  static async start(browser: Browser, options: BrowserContextOptions = {}, path = PAGE):
      Promise<Desk> {
    return new Desk((await Seat.open(browser, path, options)).page);
  }

  /** Value that file gives setting. */
  async value(setting: string): Promise<string> {
    const pattern = new RegExp(`\\(${setting}\\s+(?:"([^"]*)"|([^)]*))\\)`);
    const found = pattern.exec(await this.file());
    return found?.[1] ?? found?.[2] ?? '';
  }

  /** Rows of menu, each behind one dot for each topic it stands in. */
  async rows(): Promise<string> {
    return this.page.$$eval('#menu > :not([hidden])', (all) => all.map((node) => {
      const depth = Number((node as HTMLElement).style.getPropertyValue('--depth'));
      return '·'.repeat(depth) + (node.querySelector('.name')?.textContent ?? '');
    }).join(' '));
  }

  /** Settings that menu shows. */
  async shown(): Promise<string> {
    return this.page.$$eval('.row:not([hidden])', (all) =>
      all.map((node) => (node as HTMLElement).dataset['setting']).join());
  }

  /** Tell whether element says that it is open. */
  async isOpen(selector: string): Promise<boolean> {
    return await this.page.getAttribute(selector, 'aria-expanded') === 'true';
  }

  /** Open each topic on way to setting, and setting itself, by what modality does on row. */
  async reach(setting: Setting, take: (selector: string) => Promise<void>): Promise<void> {
    for (const topic of TOPICS[setting])
      if (!(await this.isOpen(branch(topic)))) await take(branch(topic));
    if (!SWITCHES.includes(setting) && !(await this.isOpen(row(setting)))) await take(row(setting));
  }

  /** Change each setting of menu by what modality does on what stands in menu. */
  async changeAll(take: (selector: string) => Promise<void>): Promise<void> {
    const changes = { typeface: 'mono', size: '+1', labels: 'role', spacing: '-1', theme: 'dark' };
    for (const setting of SETTINGS) {
      await this.reach(setting, take);
      if (SWITCHES.includes(setting)) await take(row(setting));
      else if (setting === 'heading') {
        if (!(await this.page.isVisible('#letters'))) await take('#abc');
        for (const index of [BACK, TURN, LETTERS.indexOf('x'), FINISH])
          await take(letter(index));
        const heading = await this.value('heading');
        report('board turns to capitals', heading.endsWith('X'), heading);
      } else await take(choice(setting, changes[setting as keyof typeof changes]));
    }
  }

  /** Hold that modality alone changed each setting of menu. */
  async checkEach(modality: string): Promise<void> {
    const marks = await this.page.$$eval(`tr:not([hidden]) [id^="mark-"][id$="-${modality}"]`,
      (all) => all.map((node) => node.className));
    report(`${modality} alone changed each of ${SETTINGS.length} settings`,
      marks.length === SETTINGS.length && marks.every((mark) => mark === 'alone'), marks.join());
  }

  /** Identifier of element that keys go to. */
  async focused(): Promise<string> {
    return this.page.evaluate(() => document.activeElement?.id ?? '');
  }

  /** Text of each element. */
  async texts(selector: string): Promise<string[]> {
    return this.page.$$eval(selector, (all) => all.map((node) => node.textContent ?? ''));
  }

  /** Swipe over text that settings change. */
  async sweep(dx: number, dy: number, steps = 1): Promise<void> {
    const [x, y] = await this.middle('#sample');
    await this.page.mouse.move(x, y);
    await this.page.mouse.down();
    await this.page.mouse.move(x + dx * (steps * 44 + 4), y + dy * (steps * 44 + 4), { steps: 6 });
    await this.page.mouse.up();
  }
}

async function driveEditorTouch(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  const press = (selector: string): Promise<void> => page.click(selector);
  report('menu opens closed, with topics alone', await seat.rows() === 'Text Style',
    await seat.rows());
  await seat.changeAll(press);
  await seat.checkEach('Touch');
  report('press writes file', await seat.value('theme') === 'dark' &&
    await seat.value('size') === '27' && await seat.value('heading') === 'three sentenceX',
  await seat.file());
  report('answer names action and who gave it', await seat.told() === '(theme dark)Touch',
    await seat.told());

  // Read each setting off text that it changes.
  const look = await page.$eval('#sample', (node) => {
    const style = (selector: string): CSSStyleDeclaration =>
      getComputedStyle(node.querySelector(selector) ?? node);
    return [getComputedStyle(document.body).backgroundColor, getComputedStyle(node).fontFamily,
      style('.mark').display, style('small').display, style('.word').fontSize,
      style('.b').color].join(' ');
  });
  report('each setting shows on text', look ===
    'rgb(17, 20, 26) "Commit Mono", monospace none none 27px rgb(119, 210, 245)', look);

  // One setting stands in several topics, and one branch is open at time.
  await press(branch('ciska'));
  await press(branch('ciska-valsi'));
  report('one branch is open', await seat.rows() ===
    'Text ·Letter ·Word ··Glosses ··Word colours ·Part ·Line spacing ·Heading Style',
  await seat.rows());
  await press(branch('tarmi'));
  await press(branch('tarmi-skari'));
  report('same setting stands in other topic, once, with its value', await seat.rows() ===
    'Text Style ·Colour ··Theme ··Word colours ·Letter ·Line spacing' &&
    await page.getAttribute(row('colours'), 'aria-checked') === 'true', await seat.rows());
  for (let i = 0; i < 2; i += 1) await press(row('theme'));
  report('second press closes setting, and row names its value',
    await page.isVisible('#control-theme') === false && await seat.text('#value-theme') === 'dark',
    await seat.text('#value-theme'));
  await press(branch('tarmi'));
  report('second press closes topic', await seat.rows() === 'Text Style', await seat.rows());
  await seat.reach('size', press);
  await page.fill('#field-size', '33');
  report('slider sets value at once', await seat.value('size') === '33' &&
    await seat.text('#value-size') === '33 px', await seat.value('size'));
  const count = async (): Promise<number> => {
    let steps = 0;
    for (; steps < 40 && await page.isEnabled('#undo'); steps += 1) await press('#undo');
    return steps;
  };
  await press('#control-size [data-change="+1"]');
  await page.hover(row('size'));
  const mark = await page.$eval(row('size'), (node) => getComputedStyle(node).boxShadow);
  report('setting in focus keeps its mark under pointer', mark.includes('inset'), mark);
  await count();
  report('undo leads back to first values', await seat.value('theme') === 'auto' &&
    await seat.value('heading') === 'three sentences', await seat.file());
}

async function driveEditorKeys(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  for (let i = 0; i < 20 && await seat.focused() !== 'line'; i += 1) await seat.keys('Tab');
  await seat.keys('ArrowDown');
  report('down leads from line into menu', await seat.focused() === 'topic-ciska',
    await seat.focused());
  await seat.keys('ArrowRight', 'ArrowRight', 'ArrowRight', 'ArrowRight', 'ArrowRight');
  const change = (): Promise<string> => page.evaluate(() =>
    (document.activeElement as HTMLElement).dataset['change'] ?? '');
  report('right opens topic, then setting, on its value', await change() === 'serif',
    await seat.focused());
  await seat.keys('ArrowRight');
  report('arrows step value', await seat.value('typeface') === 'sans' && await change() === 'sans',
    await seat.value('typeface'));
  await seat.keys('Escape', 'ArrowLeft');
  report('escape leaves values, and left closes them', await seat.focused() === 'told-typeface' &&
    !(await page.isVisible('#control-typeface')), await seat.focused());
  await seat.keys('ArrowDown', 'Enter', 'ArrowRight', 'ArrowRight', 'ArrowDown');
  report('down leaves values for next row', await seat.focused() === 'topic-ciska-valsi' &&
    await seat.value('size') === '27', await seat.focused());
  await seat.keys('ArrowRight', 'ArrowDown', 'Space', 'ArrowDown', 'Space', 'ArrowDown',
    'ArrowRight');
  report('space flips switches', await seat.value('glosses') === 'off' &&
    await seat.value('colours') === 'on', await seat.file());
  await seat.keys('ArrowDown', 'Space', 'ArrowDown', 'ArrowRight', 'ArrowRight', 'ArrowDown',
    'ArrowRight', 'ArrowLeft', 'ArrowDown', 'ArrowRight');
  await page.keyboard.type('x');
  await seat.keys('ArrowUp');
  report('field takes words, and up leaves it for its row',
    await seat.focused() === 'told-heading' && await seat.value('heading') === 'three sentencesx',
    `${await seat.focused()} ${await seat.value('heading')}`);
  await seat.keys('ArrowLeft', 'ArrowLeft', 'ArrowLeft');
  report('left goes out and closes topic', await seat.rows() === 'Text Style', await seat.rows());
  await seat.keys('ArrowDown', 'ArrowRight', 'ArrowRight', 'ArrowRight', 'ArrowRight',
    'ArrowRight', 'ArrowRight');
  await seat.checkEach('Keys');
  await seat.keys('ArrowUp', 'ArrowUp', 'ArrowUp', 'ArrowUp', 'ArrowUp');
  report('up leads back to line', await seat.focused() === 'line', await seat.focused());

  // Keys that file names work in each view and field, and change with file.
  await seat.keys('Alt+g');
  report('key of file works from field', await seat.value('glosses') === 'on',
    await seat.value('glosses'));
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace('"Alt+B" (bars', '"Alt+J" (bars'));
  const bars = await seat.value('bars');
  await seat.keys('Alt+b');
  report('old key is free', await seat.value('bars') === bars, await seat.value('bars'));
  await seat.keys('Alt+j');
  report('new key works at once, and its row names it', await seat.value('bars') !== bars &&
    await page.getAttribute(row('bars'), 'aria-keyshortcuts') === 'Alt+J',
  await seat.value('bars'));

  // Key that file gives undo takes back change, and leaves field to its own undo.
  await page.fill('#file', (await seat.file()).replace('"Ctrl+Y" (redo', '"Alt+U" (undo'));
  const turned = await seat.value('bars');
  await seat.keys('Alt+u');
  report('key of undo waits outside field', await seat.value('bars') === turned,
    await seat.value('bars'));
  await page.click('#tab-editor');
  await seat.keys('Alt+u', 'Alt+u');
  report('key that file gives undo takes back change', await seat.value('bars') === bars,
    await seat.value('bars'));

  // Key that file gives next step moves setting that is open.
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace('"Ctrl+Z" (undo', '"F2" (next'));
  await page.click('#tab-editor');
  await seat.line('size');
  const size = Number(await seat.value('size'));
  await page.focus('#tab-editor');
  await seat.keys('F2', 'F2');
  report('key that file gives next step moves open setting',
    Number(await seat.value('size')) === size + 2, await seat.value('size'));
  for (const _ of [1, 2, 3]) await page.keyboard.down('F2');
  await page.keyboard.up('F2');
  report('key of step goes on while it stays down', Number(await seat.value('size')) === size + 5,
    await seat.value('size'));

  // Page undoes by its usual key where file gives none, and letter of key goes before its place.
  await seat.keys('Control+z');
  report('usual key undoes where file gives it nothing',
    Number(await seat.value('size')) === size + 4, await seat.value('size'));
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace('"F2" (next', '"Ctrl+Y" (next')
    .replace('"Alt+U" (undo', '"F3" (leave'));
  await page.click('#tab-editor');
  await seat.line('size');
  await page.focus('#tab-editor');
  const german = await page.context().newCDPSession(page);
  const pressed = { type: 'rawKeyDown', modifiers: 2, key: 'z', code: 'KeyY' } as const;
  await german.send('Input.dispatchKeyEvent', { ...pressed, windowsVirtualKeyCode: 90 });
  report('key is named by its letter, and not by its place',
    Number(await seat.value('size')) === size + 3, await seat.value('size'));

  // Key that leaves setting closes its values, and one that takes does so once while it is down.
  await seat.keys('F3');
  report('key that leaves setting closes it', !await page.isVisible('#control-size'), 'it is open');
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace('"F3" (leave', '"F3" (take'));
  await page.click('#tab-editor');
  for (const _ of [1, 2, 3, 4]) await page.keyboard.down('F3');
  await page.keyboard.up('F3');
  report('key that takes does so once while it stays down', !await page.isVisible('#control-theme'),
    'it opened first setting');

  // Key goes by sign that it types, where German keyboard has it on 7 and with Shift.
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace('"Alt+J" (bars', '"Ctrl+Slash" (bars'));
  const turnedSign = await seat.value('bars');
  await german.send('Input.dispatchKeyEvent',
    { type: 'rawKeyDown', modifiers: 2 | 8, key: '/', code: 'Digit7', windowsVirtualKeyCode: 55 });
  report('key is named by its sign, and its row names it to person and to screen reader',
    await seat.value('bars') !== turnedSign &&
    await page.getAttribute(row('bars'), 'aria-keyshortcuts') === 'Control+/' &&
    (await page.getAttribute(row('bars'), 'title'))?.endsWith(' · Ctrl+/') === true,
    `${await seat.value('bars')} ${await page.getAttribute(row('bars'), 'title')}`);
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace('"Ctrl+Slash" (bars', '"ctrl+/" (bars'));
  report('text says that no key goes by name, and gives one that is near',
    (await seat.texts('#file-problems li')).join().includes('Write `Ctrl+Slash`.'),
    (await seat.texts('#file-problems li')).join('; '));
}

/** Quick steps of one field, which are one action to undo, and nothing of action before them. */
async function driveEditorUndo(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  const undone = async (setting: string): Promise<string> => {
    await page.click('#undo');
    return `${await seat.value(setting)} ${await seat.value('theme')}`;
  };
  const press = (selector: string): Promise<void> => page.click(selector);
  await seat.line('dark');
  await seat.pass(1000);

  // Field that starts with letter that stood there already makes no step, and words after it do.
  await seat.reach('heading', press);
  for (const text of ['three sentences', 'three sentencesX', 'three sentencesXY'])
    await page.fill('#field-heading', text);
  const heading = await undone('heading');
  report('undo of field leaves action before it', heading === 'three sentences dark', heading);
  await page.fill('#field-heading', 'three sentencesX');
  await seat.pass(1000);
  await page.fill('#field-heading', 'three sentencesXY');
  const paused = await undone('heading');
  report('pause ends step of field', paused === 'three sentencesX dark', paused);
  await page.click('#undo');

  // Node is broken between two amounts, so first letter of new one changes nothing yet.
  await seat.pass(1000);
  await page.click('#tab-text');
  const text = await seat.file();
  for (const size of ['', '3', '33'])
    await page.fill('#file', text.replace(/\(size \d+\)|\n\)\s*$/, `\n  (size ${size})\n)\n`));
  const size = await undone('size');
  report('undo of file leaves action before it', size.endsWith(' dark'), size);

  // Slider that comes back to its start leaves nothing to undo, so theme is next.
  //   File lacks size, so only choice of person shows there, and that is no change to see.
  await seat.pass(1000);
  await page.fill('#file', '(.nif27)\n(tailor 1\n  (theme dark)\n)\n');
  await page.click('#tab-editor');
  await seat.reach('size', press);
  await seat.pass(1000);
  await page.fill('#field-size', '40');
  await page.fill('#field-size', '26');
  const theme = await undone('theme');
  report('slider that comes back leaves no step', theme.startsWith('auto'), theme);
}

/** Three keys of file alone, for person who reaches no more of them. */
async function driveEditorSteps(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace('"Ctrl+Z" (undo', '"F2" (next')
    .replace('"Ctrl+Y" (redo', '"F3" (take))\n  (key "F4" (leave'));
  await page.focus('#tab-text');
  await page.setViewportSize({ width: 1100, height: 400 });  // Rows and letters pass it.

  /** Element that take would run, where person can see it. */
  const stood = (): Promise<string> => page.$$eval('.scanned, #letters .stepped', (all) => all
    .filter((node) => {
      const box = node.getBoundingClientRect();
      const bottom = Math.floor(box.bottom);  // Scroll of browser ends on whole pixel.
      return box.height > 0 && box.top >= 0 && bottom <= window.innerHeight;
    }).map((node) => node.id || (node.textContent ?? '')).join());
  const walked: string[] = [];
  for (let at = 0; at < SETTINGS.length; at += 1) {
    for (let i = 0; i <= at; i += 1) await seat.keys('F2');
    walked.push(await stood());
    const said = await seat.told();
    await seat.keys('F3');
    if (await page.isVisible('#letters')) {
      const first = await stood();
      const letters = await page.$$eval('#letters button', (all) => all.length);
      await seat.keys('F3');
      for (let i = 2; i < letters; i += 1) await seat.keys('F2');  // Way out stands last.
      const turn = await stood();
      report('turn of board says where it leads',
        await page.getAttribute(letter(TURN), 'title') === 'Capitals', turn);
      await seat.keys('F3', 'F2', 'F2');
      const capital = await stood();
      await seat.keys('F3');
      for (let i = 0; i < FINISH; i += 1) await seat.keys('F2');
      report('steps show letter, turn of board and end of words',
        [first, turn, capital, await stood()].join() === 'a,ABC,A,Done',
        [first, turn, capital, await stood()].join());
      await seat.keys('F3');
      report('three keys write letter, and capital',
        await seat.value('heading') === 'three sentencesaA', await seat.value('heading'));
    } else await seat.keys('F2');
    report(`page says what ${walked[at]} changes`, said.length > 0, said);
    await seat.keys('F4');
  }
  report('steps go down outline, and page shows where they stand', walked.join() ===
    SETTINGS.map((name) => `told-${name}`).join(), walked.join());
  await seat.checkEach('Keys');
  for (let i = 0; i <= SETTINGS.length; i += 1) await seat.keys('F2');
  report('steps reach undo past last setting', await stood() === 'undo', await stood());
  const file = await seat.file();
  await seat.keys('F3');
  report('take runs undo there', await seat.file() !== file && await stood() === '', await stood());

  // Other ways of input meet walk: answer to line goes first, and escape ends walk.
  await seat.keys('F2');
  await seat.line('xyzzy');
  report('page answers line while walk stands', (await seat.told()).includes('xyzzy') &&
    await stood() === 'told-typeface', `${await seat.told()} ${await stood()}`);
  await page.focus('#tab-editor');
  await seat.keys('Escape');
  report('escape ends walk', await stood() === '', await stood());
  await seat.keys('F2');
  await page.focus('#line');
  await seat.keys('Escape');
  report('escape in line ends walk', await stood() === '', await stood());

  // Walk starts with line empty and values closed, and ends where other way hides its row.
  await page.fill('#line', 'letters');
  await page.click(row('size'));
  await page.focus('#tab-editor');
  await seat.keys('F2', 'Control+z', 'F2');  // Undo ends setting, and leaves its values open.
  report('walk closes values and search', await stood() === 'told-typeface' &&
    await page.inputValue('#line') === '' && !await page.isVisible('#control-size'), await stood());
  for (const [name, hide] of [
    ['topic', (): Promise<void> => page.click('#topic-tarmi')],
    ['line that opens topic', (): Promise<void> => seat.line('style')],
    ['search', (): Promise<void> => page.fill('#line', 'theme')]
  ] as const) {
    await seat.keys('F4');
    await page.focus('#tab-editor');
    await seat.keys('F2');
    await hide();
    await page.focus('#tab-editor');
    await seat.keys('F3');
    report(`take after ${name} opens nothing unseen`, await stood() === 'told-typeface' &&
      !await page.isVisible('#control-typeface'), await stood());
  }

  // Letters show in each view, stay once finger takes one, and follow steps of line too.
  await seat.keys('F4');
  const heading = SETTINGS.indexOf('heading');
  for (let i = 0; i <= heading; i += 1) await seat.keys('F2');
  await page.click('#tab-ways');
  await seat.keys('F3', 'F2');
  report('take opens letters from other view', await stood() === 'b', await stood());
  await page.click('[data-letter="3"]');
  report('board stays once finger takes letter', await stood() === 'b' &&
    (await page.inputValue('#field-heading')).endsWith('d'), await stood());
  await seat.keys('F4');
  for (let i = 0; i <= heading; i += 1) await seat.line('next');
  await seat.line('take');
  await seat.line('next');
  report('line steps over letters that page shows', await stood() === 'b', await stood());
}

async function driveEditorText(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  for (const line of ['dark', 'typeface sans', 'size 32', 'line spacing 1.25', 'hide glosses',
    'bars off', 'role', 'show word colours', 'heading My Words']) await seat.line(line);
  await seat.checkEach('Text');
  report('line gives fraction, and slider stands on it', await seat.value('spacing') === '1.25' &&
    await page.$eval('#field-spacing', (node) => (node as HTMLInputElement).value) === '1.25',
  await seat.value('spacing'));
  report('line keeps case of words', await seat.value('heading') === 'My Words',
    await seat.value('heading'));

  // Search narrows menu, and row says what enter would do.
  const colour = 'Style ·Colour ··Theme ··Word colours';
  for (const [query, rows] of [['under', 'Text ·Word ··Glosses ·Part ··Bars'], ['skari', colour],
    ['colour', colour], ['col', colour], ['taiska', colour],
    ['style', 'Style ·Colour ·Letter ·Line spacing'], ['translate', 'Text ·Word ··Glosses'],
    ["tamle'u", 'Style ·Letter ··Typeface ··Letter size'], ['mlatu', ''], ['undo', 'Undo'],
    ['xrut', 'Undo']] as const) {
    await page.fill('#line', query);
    report(`search shows where “${query}” leads`, await seat.rows() === rows, await seat.rows());
  }
  await page.fill('#line', 'pelji');
  report('row says which value would stand', await seat.text('#next-theme') === '→ paper' &&
    await seat.value('theme') === 'dark', await seat.text('#next-theme'));
  await page.click(row('theme'));
  report('press on such row puts it', await seat.value('theme') === 'paper',
    await seat.value('theme'));
  await page.fill('#line', 'size 36');
  report('number shows in row before enter', await seat.text('#next-size') === '→ 36 px' &&
    await seat.value('size') === '32', await seat.text('#next-size'));
  await page.fill('#line', 'under');
  await seat.keys('ArrowDown', 'Enter');
  report('arrow and enter take another row', await seat.value('bars') === 'on',
    await seat.value('bars'));

  // Lines run by tags, open topics, and wait for yes where word is near miss.
  for (const [line, setting, value] of [['barda 21', 'size', '21'],
    ['jarco fanva', 'glosses', 'on'], ['skari off', 'colours', 'off'],
    ['xruti', 'colours', 'on']] as const) {
    await seat.line(line);
    report(`line “${line}” runs`, await seat.value(setting) === value, await seat.value(setting));
  }
  await seat.line('style');
  report('line opens topic', await seat.rows() ===
    'Text Style ·Colour ·Letter ·Line spacing', await seat.rows());
  await seat.line('show the glasses');
  report('near miss asks first', await page.isVisible('#yes'), await seat.told());
  await page.click('#no');
  report('no drops it', !(await page.isVisible('#yes')), await seat.told());
  await seat.line('in lojban');
  for (const button of ['#no', '#yes'] as const) {
    await seat.line('hide the glasses');
    const [words, before] = [await seat.text(button), await seat.value('glosses')];
    await seat.line(words);
    report(`“${words}” answers as its button does`, !(await page.isVisible('#yes')) &&
      (await seat.value('glosses') !== before) === (button === '#yes'), await seat.told());
  }
  await seat.line('in english');
  await seat.line('open the window');
  report('word that nobody knows is named, and line stays', /open/.test(await seat.told()) &&
    await page.inputValue('#line') === 'open the window', await seat.told());
}

async function driveEditorVoice(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  await page.click('#voice');
  for (const line of ['Night theme please.', 'sans serif', 'Make the letters bigger',
    'Line spacing one point five.', 'Hide the glosses.', 'hide the bars', 'bar labels role',
    'turn on the word colors', 'set the title to mi tavla do']) await seat.say(line);
  await seat.checkEach('Voice');
  report('voice gives fraction', await seat.value('spacing') === '1.5',
    await seat.value('spacing'));
  await seat.say('size');
  report('voice opens setting that it names', await page.isVisible('#control-size'),
    await seat.told());
  await seat.say('twenty two');
  report('next words fill it', await seat.value('size') === '22', await seat.value('size'));
  await seat.say('show the glasses');
  report('unsure words ask first', await page.isVisible('#yes') &&
    await seat.value('glosses') === 'off', await seat.told());
  await seat.say('yes');
  report('yes runs them', await seat.value('glosses') === 'on', await seat.value('glosses'));
  await seat.say('undo');
  report('voice undoes', await seat.value('glosses') === 'off', await seat.value('glosses'));
  await seat.say('skari');
  report('page asks which setting is meant', /Theme, Word colours/.test(await seat.told()),
    await seat.told());
  await seat.say('on');
  await seat.say('glosses');
  report('value waits for its setting', await seat.value('glosses') === 'on', await seat.told());
  await seat.say('Style colour.');
  report('voice opens topic inside topic', await seat.shown() === 'theme,colours,spacing',
    await seat.shown());
  await seat.say('Developer.');
  report('voice opens view', await page.isVisible('#view-project'), await seat.told());
  await seat.say('editor');

  // Browser lists files only after press, which voice is not; page is told that there was none.
  let count = 0;
  page.on('filechooser', () => { count += 1; });
  await seat.unpressed(true);
  await seat.say('open a file');
  report('voice leads to button that lists files, and says why',
    count === 0 && await seat.focused() === 'open' && /after a press/.test(await seat.told()),
    `${count} ${await seat.focused()} ${await seat.told()}`);
  await seat.unpressed(false);
  await Promise.all([page.waitForEvent('filechooser'), page.keyboard.press('Enter')]);
  report('one press there lists them', count === 1, `${count}`);
  await page.click('#tab-editor');
  await Promise.all([page.waitForEvent('filechooser'), seat.line('open a file')]);
  report('typed line lists files at once', count === 2, `${count}`);
  await seat.unpressed(true);
  await seat.say('open the file');
  report('command is known with its other article', /after a press/.test(await seat.told()),
    await seat.told());
  await seat.unpressed(false);
  await seat.say('editor');
  await seat.say('fly to the moon');
  report('page repeats what it heard', /fly to the moon/.test(await seat.told()),
    await seat.told());
}

async function driveEditorFile(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  await page.click('#tab-text');
  let text = await seat.file();
  for (const [from, to] of [['(theme auto)', '(theme paper)'], ['serif', 'mono'],
    ['(size 26)', '(size 18)'], ['(spacing 1)', '(spacing 2.5)'], ['(glosses on)', '(glosses off)'],
    ['(bars on)', '(bars off)'], ['meaning', 'role'], ['(colours off)', '(colours on)'],
    ['three sentences', 'mine']] as const) {
    text = text.replace(from, to);
    await page.fill('#file', text);
  }
  await seat.checkEach('Text');
  await page.fill('#file', text.replace('(size 18)', '(size 18) #my own note#')
    .replace('(bars off)', '(bars perhaps)\n  (hat 3)'));
  report('two bad lines are named, and rest counts',
    (await seat.texts('#file-problems li')).length === 2 &&
    await page.getAttribute(row('bars'), 'aria-checked') === 'false',
  (await seat.texts('#file-problems li')).join('; '));
  await seat.keys('Alt+ArrowUp');
  text = await seat.file();
  report('change keeps comment, unknown node and bad line', ['(size 20) #my own note#', '(hat 3)',
    '(bars perhaps)'].every((node) => text.includes(node)), text);
  await seat.keys('Alt+t');
  await page.click('#undo');
  report('undo keeps comment', await seat.value('theme') === 'paper' &&
    (await seat.file()).includes('#my own note#'), await seat.file());

  // Files go in and out whole.
  await page.setInputFiles('#pick', { name: 'other.txt', mimeType: 'text/plain',
    buffer: Buffer.from('hello') });
  await page.waitForFunction(() =>
    /tailor/.test(document.querySelector('#told')?.textContent ?? ''));
  report('file of something else changes nothing', await seat.file() === text, await seat.file());
  await page.setInputFiles('#pick', { name: 'mine.nif', mimeType: 'text/plain',
    buffer: Buffer.from('(.nif27)\n(tailor 1 (theme dark) (size 30))\n') });
  await page.waitForFunction(() =>
    /mine/.test(document.querySelector('#told')?.textContent ?? ''));
  report('opened file counts', await page.getAttribute('html', 'data-look') === 'dark',
    await seat.file());
  report('field forgets file, so person can open same one again',
    await page.inputValue('#pick') === '', await page.inputValue('#pick'));

  // File that opens right after letter is step of its own.
  const own = await seat.file();
  const opens = async (name: string, nodes: string): Promise<void> => {
    await page.setInputFiles('#pick', { name: `${name}.nif`, mimeType: 'text/plain',
      buffer: Buffer.from(`(.nif27)\n(tailor 1\n  ${nodes}\n)\n`) });
    await page.waitForFunction((name) =>
      document.querySelector('#told')?.textContent?.includes(name), name);
  };
  await page.fill('#file', own.replace('(size 30)', '(size 31)'));
  await opens('next', '(theme paper)\n  (size 32)');
  await page.click('#undo');
  report('opened file is step of its own', await seat.value('size') === '31', await seat.file());

  // Comment of shell hides node past it, and leaves its own words bare.
  await opens('shell', '(theme paper)  # my own look\n  (size 32)  # big');
  const lines = (await seat.texts('#file-problems li')).join();
  report('each line that comment of shell loses is named once',
    /3.*comment.*4.*brackets/.test(lines) && (await seat.text('#file-state')).startsWith('2 lines'),
    `${await seat.text('#file-state')} ${lines}`);
  await page.fill('#file', own);
  const [download] = await Promise.all([page.waitForEvent('download'), page.click('#save')]);
  report('saved file is text of page', readFileSync(await download.path(), 'utf8') ===
    await seat.file(), download.suggestedFilename());
  await page.reload();
  report('text and view stay after reload', (await seat.file()).includes('(size 30)') &&
    await page.isVisible('#view-text'), await seat.file());
  await page.click('#reset');
  report('start over gives first values', await seat.value('theme') === 'auto',
    await seat.file());
}

async function driveEditorEyes(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  await page.click('#eyes');
  const lookAt = async (selector: string): Promise<void> => {
    await page.locator(selector).scrollIntoViewIfNeeded();
    await seat.look(await seat.middle(selector));
  };
  const rest = async (selector: string): Promise<void> => {
    await seat.look([5, 700]);
    await lookAt(selector);
    await seat.pass(1050);
  };
  await seat.keys('Space');
  report('key before any look leaves eyes on',
    await page.getAttribute('#eyes', 'aria-pressed') === 'true', await seat.told());
  await lookAt(branch('ciska'));
  await seat.keys('Space');
  await lookAt(branch('ciska-pagbu'));
  await seat.keys('Space');
  await lookAt(row('bars'));
  report('look alone changes nothing', await seat.value('bars') === 'on', await seat.file());
  await seat.keys('Space');
  report('eyes give setting and key gives value',
    /action: Eyes · ?.*Keys|action: Eyes.*Keys/.test(await seat.told()) &&
    await seat.value('bars') === 'off', await seat.told());
  await page.mouse.click(...await seat.middle(row('bars')));
  report('press of eyes does nothing', await seat.value('bars') === 'off', await seat.told());
  await seat.pass(2300);
  report('switch flips once in one rest', await seat.value('bars') === 'on', await seat.told());
  await seat.changeAll(rest);
  await page.click('#eyes');
  await page.click('#tab-text');
  await page.click('#eyes');
  await seat.unpressed(true);
  await rest('#open');
  report('eyes are led to button that lists files too, with ring', await page.isVisible(
    '#open:focus-visible') && /after a press/.test(await seat.told()),
  `${await seat.focused()} ${await seat.told()}`);
  await seat.unpressed(false);
  await page.click('#eyes');
  await page.click('#tab-editor');
  await page.click('#eyes');
  await seat.checkEach('Eyes');
  await lookAt(row('theme'));
  await page.evaluate(() => { document.querySelector<HTMLElement>('#voice')?.click(); });
  await seat.say('light');
  report('eyes and voice work together', await seat.value('theme') === 'light',
    await seat.told());
  await rest('[data-language="jbo"]');
  report('eyes turn language', (await seat.rows()).startsWith('ciska'), await seat.rows());
  await rest('#tab-ways');
  report('eyes open view', await page.isVisible('#view-ways'), await seat.told());
  await rest('#tab-text');
  const [download] = await Promise.all([page.waitForEvent('download'), rest('#save')]);
  report('eyes save file', download.suggestedFilename().includes('.nif'),
    download.suggestedFilename());
  const saved = await seat.told();
  await rest('#copy');
  await page.waitForFunction((words) =>  // Browser answers clipboard later than page is asked.
    document.querySelector('#told')?.textContent !== words, saved);
  report('eyes copy text', await seat.told() !== saved, await seat.told());
  await rest('#reset');
  report('eyes start over', await seat.value('theme') === 'auto', await seat.file());
}

async function driveEditorSwipes(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  await page.click('#swipes');
  const tap = async (): Promise<void> => {
    await page.mouse.click(...await seat.middle('#sample'));
  };
  for (const setting of SETTINGS) {
    await seat.sweep(0, 1);
    if (setting === 'bars') report('swipe opens branch of setting',
      (await seat.shown()).startsWith('bars'), await seat.shown());
    if (setting !== 'heading') { await seat.sweep(1, 0); continue; }

    // Tap opens letters; swipes then walk them, by rows and then along row, and tap takes one.
    await tap();
    for (const goal of [LETTERS.indexOf('b'), TURN, LETTERS.indexOf('b'), FINISH]) {
      for (let i = 0; i < 12; i += 1) {
        const at = Number(await page.getAttribute('.stepped', 'data-letter'));
        if (at === goal) break;
        const side = goal > at ? 1 : -1;
        if (Math.floor(at / 8) !== Math.floor(goal / 8)) await seat.sweep(0, side);
        else await seat.sweep(side, 0, Math.min(5, Math.abs(goal - at)));
      }
      await tap();
    }
  }
  await seat.checkEach('Swipes');
  report('swipes write letter, and capital', await seat.value('heading') === 'three sentencesbB',
    await seat.value('heading'));
  await tap();
  report('tap gives next value', await seat.value('theme') === 'paper', await seat.value('theme'));
  await seat.sweep(0, -1);
  await tap();
  report('letters stand open', await page.isVisible('#letters'), await seat.told());
  await page.mouse.down();
  await seat.pass(700);
  await page.mouse.up();
  report('long press leaves them', !(await page.isVisible('#letters')), await seat.told());
}

async function driveEditorButton(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  await page.click('#single');
  const take = async (selector: string): Promise<void> => {
    for (let i = 0; i < 60; i += 1) {
      const [is_on, count] = await page.evaluate((wanted) =>
        [document.querySelector(wanted)?.matches('.scanned') ?? false,
          document.querySelectorAll('.scanned').length] as const, selector);
      if (!is_on) { await seat.pass(1100); continue; }
      await seat.keys('Space');
      if (count === 1) return;
    }
    throw new Error(`Frame should reach \`${selector}\`.`);
  };
  await seat.changeAll(take);
  await seat.checkEach('Button');
  await take(row('theme'));
  report('row closes its values again', !(await page.isVisible('#control-theme')),
    await seat.told());
  await take('[data-language="jbo"]');
  report('one button turns language', (await seat.rows()).startsWith('ciska'), await seat.rows());
}

async function driveEditorMeeting(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  await page.click('#voice');
  for (const topic of ['ciska', 'ciska-valsi']) await page.click(branch(topic));

  // Look ends neither question of voice nor words that it waits for.
  await page.click('#eyes');
  await seat.say('hide the glasses');
  await seat.look(await seat.middle(row('colours')));
  report('look leaves question open', await page.isVisible('#yes'), await seat.told());
  await seat.say('yes');
  report('yes still runs it', await seat.value('glosses') === 'off', await seat.told());
  await seat.say('heading');
  await seat.look(await seat.middle(row('glosses')));
  await seat.say('my own words');
  report('look leaves words open', await seat.value('heading') === 'my own words',
    await seat.told());
  await page.evaluate(() => { document.querySelector<HTMLElement>('#eyes')?.click(); });

  // One button answers question of voice, and takes last change back.
  await page.click('#single');
  const wait = async (selector: string): Promise<void> => {
    for (let i = 0; i < 40 && await page.locator(`${selector}.scanned`).count() === 0; i += 1)
      await seat.pass(1100);
    await seat.keys('Space');
  };
  await seat.say('show the glasses');
  await wait('#yes');
  report('one button says yes', await seat.value('glosses') === 'on', await seat.told());
  await wait('#undo');
  report('one button undoes', await seat.value('glosses') === 'off', await seat.told());
  await page.evaluate(() => { document.querySelector<HTMLElement>('#single')?.click(); });

  // Line that says more than one thing changes nothing.
  const before = await seat.file();
  for (const line of ['size 20-30', 'cancel dark', 'turn off glosses and bars', 'dark mono']) {
    await seat.line(line);
    report(`“${line}” changes nothing, says why, and stays in line`,
      await seat.file() === before && await seat.told() !== '' &&
      await page.inputValue('#line') === line, await seat.told());
  }
  await page.fill('#line', '');
  await page.keyboard.down('Alt');
  for (let i = 0; i < 4; i += 1) await page.keyboard.down('t');
  report('key that stays down flips once', await seat.value('theme') === 'light',
    await seat.value('theme'));
  for (let i = 0; i < 3; i += 1) await page.keyboard.down('ArrowUp');
  report('key that stays down steps on', await seat.value('size') === '32',
    await seat.value('size'));
}

async function driveEditorLost(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  const look = async (): Promise<string | null> => page.getAttribute('html', 'data-look');
  const say = async (line: string): Promise<void> => {
    await page.click('#tab-editor');
    await seat.line(line);
    await page.click('#tab-text');
  };
  await page.click('#tab-text');
  const first = await seat.file();
  await page.fill('#file', '');
  await say('dark');
  await page.reload();
  report('change to empty file stays after reload', await look() === 'dark' &&
    await seat.value('theme') === 'dark', await seat.file());
  await page.fill('#file', first.replace('(tailor 1', '(tailo 1'));
  await say('paper');
  await page.fill('#file', (await seat.file()).replace('(tailo 1', '(tailor 1'));
  report('change stays once list has its name again', await look() === 'paper',
    await seat.file());

  // File gives same state whatever stood before.
  await page.fill('#file', '(tailor 1 (size 30))');
  report('setting that file lacks has its first value', await look() === 'auto', await look());
  await page.fill('#file', '(tailor 1 (glosses flip) (size 30))');
  await page.fill('#file', '(tailor 1 (glosses flip) (size 32))');
  report('step in file is named, and runs never',
    await page.getAttribute(row('glosses'), 'aria-checked') === 'true' &&
    /no steps/.test(await seat.text('#file-problems')), await seat.text('#file-problems'));

  // Slip in text of project is named, and page goes on.
  await page.click('#tab-project');
  await page.click('#as-text summary');
  await page.fill('#places', (await page.inputValue('#places')).replace('(topics',
    '(word rots "chunky" tarmi)\n  (topics'));
  report('word without gismu is named', /gismu first/.test(await seat.text('#places-problems')),
    await seat.text('#places-problems'));
  await say('dark');
  report('slip in project stops nothing', await look() === 'dark', await seat.told());
}

/** Hold that letters lean each way, while English under them stays and no letter is cut. */
async function holdLean(seat: Desk): Promise<void> {
  const lefts = (selector: string): Promise<number[]> => seat.page.$$eval(selector,
    (all) => all.map((node) => node.getBoundingClientRect().left));
  await seat.line('slant 0');
  const upright = await lefts('.word small');
  for (const slant of [-20, 20]) {
    await seat.line(`slant ${slant}`);
    const moved = (await lefts('.word small')).map((left, i) => Math.abs(left - upright[i]!));
    const room = Math.min(...await lefts('.word')) - (await lefts('#sample'))[0]!;
    report(`slant ${slant} moves no English and cuts no letter`,
      upright.length > 0 && Math.max(...moved) < 0.5 && room >= 0,
      `${Math.max(...moved)} px moved, ${room} px of room`);
  }
}

async function driveEditorProject(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  const places = (): Promise<string> => page.inputValue('#places');
  const first = await places();
  const describe = async (setting: string, words: string): Promise<void> => {
    await page.click('#tab-project');
    await page.selectOption('#which', setting);
    await page.fill('#describe', words);
  };
  await describe('weight', 'how thick the letters are');
  report('counts stand', /16,576.* 9 /.test(await seat.text('#possible')) &&
    await seat.text('#kept-count') === 'Kept: 7 topics, 13 places' &&
    await page.isDisabled('#propose'), await seat.text('#kept-count'));
  report('words give tags, and tags give places', (await seat.texts('#tags li')).join() ===
    'lerfuletter,rotsuweight,ciskatext,tarmistyle' && (await seat.texts('#spots li')).join() ===
    'ciskatext›lerfuletterbeside Typeface, Letter size,' +
    'tarmistyle›lerfuletterbeside Typeface, Letter size', (await seat.texts('#spots li')).join());
  await page.fill('#describe', 'how chunky the key is');
  report('word that leads nowhere is named, and word of list shows its meaning',
    /chunky.*nowhere.*ckiku/.test(await seat.text('#describe-note')),
    await seat.text('#describe-note'));
  await page.fill('#describe', 'zzz');
  report('words without tag add nothing', await page.isDisabled('#adding'),
    await seat.text('#describe-note'));

  // New setting joins menu, file and search at once.
  await page.fill('#describe', 'how thick the letters are');
  await page.press('#describe', 'Enter');
  report('new setting stands in both texts',
    (await places()).includes('(weight "how thick the letters are")') &&
    await seat.value('weight') === '0', await places());
  await page.click('#added button');
  report('button leads to it, beside others', (await seat.shown()).startsWith(
    'typeface,size,weight'), await seat.shown());
  for (const [line, value] of [['rotsu 4', '4'], ['how thick the letters are 2', '2']] as const) {
    await seat.line(line);
    report(`“${line}” sets it`, await seat.value('weight') === value, await seat.told());
  }
  for (const [setting, words, line, selector] of [
    ['slant', 'slant of the letters', 'slant -10', '--slant: -10deg'],
    ['width', 'width of the page', 'ganra 50', '--width: 50%'],
    ['edge', 'edge around the page', 'edge on', 'edged']] as const) {
    await describe(setting, words);
    await page.click('#adding');
    await page.click('#tab-editor');
    await seat.line(line);
    const sample = await page.$eval('#sample', (node) =>
      `${node.className} ${node.getAttribute('style') ?? ''}`);
    report(`${setting} joins and shows on text`, sample.includes(selector), sample);
    if (setting === 'slant') await holdLean(seat);
  }

  // Topics go and come back, and each setting still stands.
  await page.click('#tab-project');
  await page.click('#as-text summary');
  await page.click('#places-reset');
  report('start over gives first topics', await places() === first, await places());
  await page.click('[data-without="ciska"]');
  report('page says which topic went', await seat.text('#answer') === 'Left out ciska.' &&
    await seat.text('#kept-count') === 'Kept: 3 topics, 5 places', await seat.text('#answer'));
  await page.click('[data-without="tarmi"]');
  report('setting without topic stands at root, and is named',
    (await seat.texts('#places-problems li')).length === 9 &&
    (await seat.shown()).split(',').length === 9, await seat.rows());
  await page.click('#undo');
  await page.click('#left-out summary');
  await page.click('[data-with="tarmi klesi"]');
  report('topic is kept on wish', (await places()).includes('(tarmi skari lerfu klesi)'),
    await places());
  await page.click('#propose');
  report('proposal brings topics back', await seat.text('#kept-count') ===
    'Kept: 7 topics, 13 places' && await page.isDisabled('#propose'),
  await seat.text('#kept-count'));
  await page.fill('#places', first.replace('(tarmi skari lerfu)', '(taiska valsi zzz)'));
  report('word that is no word is named', /zzz/.test(await seat.text('#places-problems')),
    await seat.text('#places-problems'));
  await page.reload();
  report('text of project stays after reload', (await places()).includes('(taiska valsi zzz)'),
    await places());
}

async function driveEditorViews(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  const seen = (): Promise<string> => page.$$eval('[role=tabpanel]', (all) =>
    all.filter((node) => (node as HTMLElement).offsetParent !== null).map((node) => node.id)
      .join());
  for (const [view, is_beside] of [['text', true], ['project', false], ['ways', false],
    ['editor', true]] as const) {
    await page.click(`#tab-${view}`);
    report(`view of ${view} stands alone`, await seen() === `view-${view}` &&
      await page.isVisible('#sample') === is_beside, await seen());
  }
  await seat.keys('ArrowRight');
  report('arrows walk tabs', await seen() === 'view-text' && await seat.focused() === 'tab-text',
    await seen());
  await seat.keys('/');
  report('key of line leads to it', await seen() === 'view-editor' &&
    await seat.focused() === 'line', await seen());
  await seat.line('settings text');
  report('line opens view', await seen() === 'view-text', await seen());
}

async function driveEditorPhone(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser,
    { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  const { page } = seat;
  const top = (): Promise<number> => page.$eval(branch('ciska'), (node) =>
    Math.round(node.getBoundingClientRect().top));
  const before = await top();
  await page.tap(branch('ciska'));
  await page.tap(row('spacing'));
  report('row stays where finger took it', Math.abs(await top() - before) <= 1,
    `${before} ${await top()}`);
  await seat.line('hide the glasses');
  report('phone asks on near miss', await page.isVisible('#yes'), await seat.told());
}

async function driveEditorWords(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  await page.click('[data-language="jbo"]');
  await page.click(branch('ciska'));
  await page.click(branch('ciska-pagbu'));
  report('menu stands in lojban', await seat.rows() === 'ciska ·lerfu ·valsi ·pagbu ' +
    '··pagbu linji ··pagbu linji cmene ·jufra canlu ·ciska cmene tarmi' &&
    await page.getAttribute('html', 'lang') === 'jbo', await seat.rows());
  report('last name of title turns too',
    await page.title() === 'Delegations › Common › Tailor › ciska tutci cuxna cipra',
    await page.title());
  await page.fill('#line', 'lerfu tarmi dunli');
  report('name in menu is line that works', await seat.text('#next-typeface') === '→ dunli',
    await seat.text('#next-typeface'));
  await page.reload();
  report('language stays after reload', (await seat.rows()).startsWith('ciska'),
    await seat.rows());
  await seat.line('in english');
  report('line turns language back', (await seat.rows()).startsWith('Text'), await seat.rows());
  await seat.checkExample();

  // Read each view in each language and width, then in false language, whose words are longer.
  for (const path of [PAGE, PAGE_FALSE]) {
    const is_dressed = path === PAGE_FALSE;
    const other = await Desk.start(browser, {}, path);
    for (const topic of ['ciska', 'ciska-lerfu']) await other.page.click(branch(topic));
    await other.page.click(row('typeface'));
    for (const width of WIDTHS) {
      await other.page.setViewportSize({ width, height: 844 });
      for (const language of ['jbo', 'en']) {
        for (const view of ['editor', 'text', 'project', 'ways']) {
          await other.page.click('#tab-editor');
          await other.page.click(`[data-language="${language}"]`);
          await other.page.click(`#tab-${view}`);
          const loose = await findWordsLoose(other.page, is_dressed);
          report(`words of ${view} stand in their boxes, ${is_dressed ? 'dressed, ' : ''}` +
            `${language}, ${width} wide`, loose.length === 0, loose.join('; '));
        }
      }
    }

    // Board of letters is narrowest place for words, and stands open here alone.
    await other.page.click('#tab-editor');
    await other.page.click(row('heading'));
    await other.page.click('#abc');
    for (const width of WIDTHS) {
      await other.page.setViewportSize({ width, height: 844 });
      for (const language of ['jbo', 'en']) {
        await other.page.click(`[data-language="${language}"]`);
        const loose = await findWordsLoose(other.page, is_dressed);
        report(`words of board stand in their boxes, ${is_dressed ? 'dressed, ' : ''}` +
          `${language}, ${width} wide`,
        loose.length === 0 && await other.page.isVisible('#letters'), loose.join('; '));
      }
    }
  }
}

/** Open page with each letter that it draws in view, for judge of font faces. */
export async function openEditor(browser: Browser): Promise<Page> {
  const seat = await Desk.start(browser);
  for (const topic of ['ciska']) await seat.page.click(branch(topic));
  await seat.page.click(row('heading'));
  await seat.page.click('#abc');
  return seat.page;
}

/** Key of browser under which page keeps text of person. */
const KEPT = 'tailor-proof-file';

/** Text that browser keeps: later key comes once, other tab joins, and refusal is said. */
async function driveEditorKept(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  const older = '(.nif27)\n(tailor 1\n  (size 20)\n  (spacing 1)\n  (key "Alt+B" (bars flip))\n)\n';
  const kept = (): Promise<string | null> =>
    page.evaluate((key) => localStorage.getItem(key), KEPT);
  await page.evaluate(([key, text]) => { localStorage.setItem(key, text); },
    [KEPT, older] as const);
  await page.reload();
  report('kept text takes each later key at once, and no older one',
    /"Alt\+Comma" \(spacing -=/.test(await seat.file()) && !(await seat.file()).includes('Alt+T') &&
    await kept() === await seat.file() && await seat.value('size') === '20', await seat.file());
  await seat.keys('Alt+.');
  report('later key acts', await seat.value('spacing') === '1.25', await seat.file());
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace(/ *\(key "Alt\+Comma".*\n/, ''));
  await page.reload();
  report('later key that person took out stays out', !(await seat.file()).includes('Alt+Comma') &&
    (await seat.file()).includes('Alt+Period'), await seat.file());

  // Other tab of same browser shows what this one does, and one undo there takes it back.
  await page.click('#tab-editor');
  const other = new Desk(await page.context().newPage());
  await other.page.goto(page.url());
  await seat.line('size 33');
  await other.page.waitForFunction(() =>
    (document.querySelector('#file') as HTMLTextAreaElement).value.includes('(size 33)'));
  report('grid gives no way of input to what other tab did',
    await other.page.locator('#marks .alone').count() === 0, await other.text('#marks-count'));
  await other.page.click('#undo');
  await page.waitForFunction(() =>
    (document.querySelector('#file') as HTMLTextAreaElement).value.includes('(size 20)'));
  report('two tabs show one text, and undo in one reaches other',
    await seat.value('size') === '20' && await other.value('size') === '20',
    `${await seat.value('size')} ${await other.value('size')}`);
  const heard = page.evaluate(() => new Promise<void>((done) => {
    window.addEventListener('storage', () => { done(); });  // Page listens first, so it is done.
  }));
  await other.page.evaluate(() => { localStorage.setItem('other', '(tailor 1 (size 44))'); });
  await heard;
  report('text of other program changes nothing', await seat.value('size') === '20',
    await seat.value('size'));
  report('page that keeps its text says nothing of it', await page.isHidden('#unkept'), 'it does');

  // Tab that hears text sends none back, and caret stays at words of person who writes.
  const shows = (each: Page, words: string): Promise<unknown> => each.waitForFunction((words) =>
    (document.querySelector('#file') as HTMLTextAreaElement).value.includes(words), words);
  await page.click('#tab-text');
  await page.evaluate((key) => {
    Reflect.set(window, 'heard', 0);
    window.addEventListener('storage', (event) => {
      if (event.key === key) Reflect.set(window, 'heard', Number(Reflect.get(window, 'heard')) + 1);
    });
    const field = document.querySelector('#file') as HTMLTextAreaElement;
    field.focus();
    field.setSelectionRange(field.value.indexOf('(tailor'), field.value.indexOf('(tailor'));
  }, KEPT);
  await page.keyboard.type('my no');
  await shows(other.page, 'my no(tailor');
  await other.line('size 31');
  await shows(page, '(size 31)');
  await page.keyboard.type('te ');
  await shows(other.page, 'my note (tailor');
  const echoes = await page.evaluate(() => Number(Reflect.get(window, 'heard')));
  report('tab that takes text sends none back, and caret stays in words', echoes === 1,
    `${echoes} ${await seat.file()}`);
  await page.keyboard.type('#mine ');
  await other.line('size 32');
  await page.waitForFunction(() => Reflect.get(window, 'heard') === 2);
  report('comment that is not whole stays while other tab changes setting',
    (await seat.file()).includes('#mine (tailor'), await seat.file());
  await page.keyboard.type('# ');

  // Tab whose own text browser refuses takes none, since that text stands nowhere else.
  await page.evaluate(() => {
    Reflect.set(window, 'setItem', Storage.prototype.setItem);
    Storage.prototype.setItem = () => { throw new Error('full'); };
  });
  await page.click('#tab-editor');
  await seat.line('size 29');
  await other.line('size 28');
  await page.waitForFunction(() => Reflect.get(window, 'heard') === 3);
  report('tab whose text is not kept holds on to it, and says so',
    await seat.value('size') === '29' && await page.isVisible('#unkept'), await seat.value('size'));
  await page.evaluate(() => {
    Storage.prototype.setItem = Reflect.get(window, 'setItem') as Storage['setItem'];
  });
  await seat.line('size 27');
  await shows(other.page, '(size 27)');
  report('notice goes once browser keeps text again', await page.isHidden('#unkept'), 'it stands');

  // Text of project goes along too.
  await other.page.click('#tab-project');
  await other.page.locator('[data-without]').first().click();
  const places = await other.page.inputValue('#places');
  await page.waitForFunction((text) =>
    (document.querySelector('#places') as HTMLTextAreaElement).value === text, places);
  report('two tabs show one text of project', await page.inputValue('#places') === places, places);
  await other.page.evaluate(() => { localStorage.clear(); });
  await page.waitForFunction(() =>
    (document.querySelector('#file') as HTMLTextAreaElement).value.includes('(size 26)'));
  report('tab shows first text once other one emptied storage',
    (await seat.file()).includes('"Alt+Comma"'), await seat.file());
  await other.page.close();

  // Browser that refuses to keep anything, on computer whose keyboard has Command.
  await page.addInitScript(() => {
    Object.defineProperty(window, 'localStorage', { get() { throw new Error('refused'); } });
    Object.defineProperty(navigator, 'platform', { get: () => 'MacIntel' });
  });
  await page.reload();
  await page.click('#tab-editor');
  report('page that keeps nothing says so where person changes settings',
    await page.isVisible('#unkept') && await page.isVisible('#menu'), await seat.text('#unkept'));
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace('"Alt+G" (glosses', '"Ctrl+G" (glosses'));
  await seat.keys('Meta+g');
  report('page of Apple names Command, and takes it as Control',
    await seat.value('glosses') === 'off' &&
    await page.getAttribute(row('glosses'), 'aria-keyshortcuts') === 'Meta+G' &&
    (await page.getAttribute(row('glosses'), 'title'))?.endsWith(' · Cmd+G') === true,
    `${await seat.value('glosses')} ${await page.getAttribute(row('glosses'), 'title')}`);
}

/** File that page gives by its host, where it stands in frame of one, and file that gives none. */
async function driveEditorHost(browser: Browser): Promise<void> {
  const seat = await Desk.start(browser);
  const { page } = seat;
  await page.addInitScript(() => {
    const given: string[] = [];
    const save = (file: { filename: string; data: Blob }): Promise<void> => {
      const answer = Reflect.get(window, 'answerHost') as string | undefined;
      const error = Object.assign(new Error(answer), { code: answer });
      if (answer === 'unavailable') throw error;  // Host can refuse at once, or later.
      if (answer !== undefined) return Promise.reject(error);
      return file.data.text().then((text) => { given.push(`${file.filename} ${text}`); });
    };
    Reflect.set(window, 'givenHost', given);
    Reflect.set(window, 'claude', { use: async (name: string) => {
      if (name !== 'downloads' || Reflect.has(window, 'refusing')) throw new Error('refused');
      return { save };
    } });
  });
  await page.reload();
  await page.click('#tab-text');
  await page.click('#save');
  await page.waitForFunction(() => document.querySelector('#told')?.textContent?.includes('saved'));
  const given = await page.evaluate(() => Reflect.get(window, 'givenHost') as string[]);
  report('host gets whole text with its name',
    given.join() === `editor-settings.nif.txt ${await seat.file()}`, given.join());
  for (const [answer, told] of [['declined', 'Not saved.'], ['rate_limited', 'no more files'],
    ['unavailable', 'cannot save']] as const) {
    await page.evaluate((code) => { Reflect.set(window, 'answerHost', code); }, answer);
    await page.click('#save');
    await page.waitForFunction((words) =>
      document.querySelector('#told')?.textContent?.includes(words), told);
    report(`page says what host answered: ${answer}`, (await seat.told()).includes(told),
      await seat.told());
  }

  // Words that person drags into text go where browser puts them, and file that they drop opens.
  const drops = (is_file: boolean): Promise<boolean> => page.evaluate((is_file) => {
    const data = new DataTransfer();
    if (is_file) data.items.add(new File(['(tailor 1 (size 21))'], 'dropped.nif'));
    else data.items.add('words', 'text/plain');
    const event = new DragEvent('drop', { bubbles: true, cancelable: true, dataTransfer: data });
    document.querySelector('#file')?.dispatchEvent(event);
    return event.defaultPrevented;
  }, is_file);
  report('page leaves words that person drags to browser', !await drops(false), 'it took them');
  const is_taken = await drops(true);
  await page.waitForFunction(() =>
    document.querySelector('#told')?.textContent?.includes('dropped.nif'));
  report('page opens file that person drops, with each later key', is_taken &&
    await seat.value('size') === '21' && (await seat.file()).includes('"Alt+Comma"'),
    await seat.file());

  // File that cannot be read, as folder that person drops, changes nothing and is named.
  const before = await seat.file();
  await page.evaluate(() => {
    File.prototype.text = async () => { throw new Error('refused'); };
  });
  await page.setInputFiles('#pick',
    { name: 'mine', mimeType: 'text/plain', buffer: Buffer.from('(tailor 1)') });
  await page.waitForFunction(() => document.querySelector('#told')?.textContent?.includes('mine'));
  report('file that gives no text is named, and changes nothing',
    /Cannot read mine/.test(await seat.told()) && await seat.file() === before, await seat.told());

  // Host that lends no downloads leaves link of browser, and frame then shows no button for file.
  //   Host that throws at once counts alike.
  await page.addInitScript(() => {
    Reflect.set(window, 'claude', { use: () => { throw new Error('at once'); } });
  });
  await page.reload();
  await page.click('#tab-text');
  await page.evaluate(() => {
    Reflect.set(window, 'freed', 0);
    URL.revokeObjectURL = () => { Reflect.set(window, 'freed', 1); };
  });
  const [alone] = await Promise.all([page.waitForEvent('download'), page.click('#save')]);
  report('page alone gives file itself where host gives none',
    alone.suggestedFilename() === 'editor-settings.nif.txt', alone.suggestedFilename());
  await seat.pass(59_000);
  const freed = await page.evaluate(() => Reflect.get(window, 'freed') as number);
  await seat.pass(1_000);
  report('address of file stays for minute, and no longer', freed === 0 &&
    await page.evaluate(() => Reflect.get(window, 'freed') === 1), freed);
  await page.evaluate((address) => {
    const frame = document.createElement('iframe');
    frame.src = address; frame.width = '900'; frame.height = '700';
    document.body.replaceChildren(frame);
  }, page.url());
  const framed = page.frameLocator('iframe');
  await framed.locator('#tab-text').click();
  report('page in frame shows no button for file where host gives none',
    await framed.locator('#copy').isVisible() && !await framed.locator('#save').isVisible(),
    'it does');
}

/** Drives of this page, each on page of its own. */
export const DRIVES_EDITOR = [driveEditorTouch, driveEditorKeys, driveEditorUndo, driveEditorSteps,
  driveEditorText, driveEditorVoice, driveEditorFile, driveEditorEyes, driveEditorSwipes,
  driveEditorButton, driveEditorMeeting, driveEditorLost, driveEditorProject, driveEditorViews,
  driveEditorPhone, driveEditorWords, driveEditorKept, driveEditorHost];

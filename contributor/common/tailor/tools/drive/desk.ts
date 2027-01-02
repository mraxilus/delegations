// Drive page of desk by real events, one modality at time and then two together; not Nim because
//   Playwright's API gives trusted press, touch and key, which no import reaches.
//   Suites hold rules of actions over all their parameters, so this holds only that events reach
//       them.

import { type Browser, type Page } from '@playwright/test';
import { findWordsLoose, report, Seat, WIDTHS } from './pages.js';

const PAGE = 'build/page/desk.html';
const PAGE_FALSE = 'build/page/desk_false.html';
const LETTERS = 'abcdefghijklmnopqrstuvwxyz,. \'';

/** Choices of board past its letters: end of words, and turn to next board. */
const [FINISH, TURN] = [LETTERS.length + 1, LETTERS.length + 2];

/** Actions of desk, in order of their names on page. */
const ACTIONS = ['move', 'push', 'size', 'join', 'draw', 'write', 'remove'];

/** Screens on which note is read; browser of phone of 390 by 844 leaves about 700 for page. */
const SCREENS = [[1280, 800], [390, 844], [390, 700], [360, 700], [320, 844],
  [320, 560]] as const;

const card = (name: string): string => `[data-thing="${name}"]`;
const choice = (index: number): string => `[data-choice="${index}"]`;
const action = (name: string): string => choice(ACTIONS.indexOf(name));

async function driveDeskTouch(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const { page } = seat;
  const [x, y] = await seat.spot('27');
  const [goal_x, goal_y] = await seat.spot('55');
  await seat.drag([x + 20, y + 10], [goal_x + 20, goal_y + 10]);
  report('drag moves thing by where pointer holds it',
    /\(move clock 55(\d\d)*\)/.test(await seat.file()), await seat.file());
  await seat.drag(await seat.spot('55'), await seat.spot('65'), 40);
  report('flick pushes to edge', /push clock down/.test(await seat.told()), await seat.told());
  await seat.tap(await seat.spot('67'));
  report('tap takes hold of thing', await page.locator('.held').count() === 1, 'no card is held');
  const [corner_x, corner_y] = await seat.middle(`${card('cup')} .corner`);
  const cell = goal_x - (await seat.spot('54'))[0];
  await seat.drag([corner_x, corner_y], [corner_x + cell / 2, corner_y]);
  report('corner sizes', await seat.holds('size cup 3)'), await seat.file());
  await seat.tap(await seat.spot('98'));
  report('tap on bare desk lets go', await page.locator('.held').count() === 0, 'card held');
  await page.click(action('join'));
  await seat.tap(await seat.spot('34'));
  await seat.tap(await seat.spot('73'));
  report('two taps join, and thread shows', await seat.holds('join note picture)') &&
    await page.locator('#threads line').count() === 1, await seat.file());
  await seat.drag(await seat.spot('11'), await seat.spot('91'));
  report('drag over bare desk draws', await seat.holds('draw line '), await seat.file());

  // Double tap writes, and board of letters gives words without keys.
  await seat.pass(1000);
  await page.mouse.dblclick(...await seat.spot('98'));
  await page.click('#abc');
  for (const hint of ['Capitals', 'Digits and signs', 'Small letters']) {
    const turn = page.locator(choice(TURN));
    report(`turn of board says that it leads to ${hint}`,
      await turn.getAttribute('title') === hint, `${await turn.getAttribute('title')}`);
    await turn.click();
  }
  report('turn of board keeps focus off desk',
    await page.evaluate(() => document.activeElement?.id) !== 'desk', 'desk has focus');
  for (const letter of 'tea') await page.click(`#letters ${choice(LETTERS.indexOf(letter))}`);
  await page.click(`#strip ${choice(FINISH)}`);
  report('double tap and letters write note', /\(write tea \d+ "tea"\)/.test(await seat.file()),
    await seat.file());
  await seat.tap(await seat.spot('34'));
  await page.click(action('remove'));
  await seat.checkAlone('Touch', ACTIONS.length);

  // Line is thing, and draw goes over things once its name is pressed.
  const line = /\(draw line (.*)\)/.exec(await seat.file())?.[1];
  await seat.drag(await seat.spot('51'), await seat.spot('54'));
  report('line moves by its stroke', line !== /\(draw line (.*)\)/.exec(await seat.file())?.[1],
    await seat.file());
  await page.click(action('draw'));
  await seat.drag(await seat.spot('71'), await seat.spot('75'));
  report('draw goes over things', await seat.holds('draw line2 '), await seat.file());
  const last = await seat.file();
  for (let i = 0; i < 20; i += 1) await seat.keys('Control+z');
  report('undo leads back to first desk', await seat.holds('move picture 34)') &&
    !(await seat.file()).includes('line'), await seat.file());
  for (let i = 0; i < 20; i += 1) await seat.keys('Control+y');
  report('redo leads on', await seat.file() === last, await seat.file());
  await page.reload();
  report('desk stays after reload', await seat.file() === last, await seat.file());
}

async function driveDeskKeys(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const { page } = seat;
  const isAtDesk = (): Promise<boolean> =>
    page.evaluate(() => document.activeElement?.id === 'desk');
  for (let i = 0; i < 20 && !(await isAtDesk()); i += 1) await seat.keys('Tab');
  report('tab reaches desk', await isAtDesk(), 'focus stands elsewhere');
  await seat.keys('ArrowRight', 'm');
  report('numbers show while action wants place', await page.locator('#desk.places').count() === 1,
    'desk shows none');
  await seat.keys('4', '5', 'Enter');
  report('digits give place', await seat.holds('move clock 45)'), await seat.file());
  await seat.keys('m', 'ArrowDown', 'ArrowRight');
  report('ghost shows where thing would stand', await page.isVisible('#ghost'), 'no ghost');
  await seat.keys('Enter', 'm', '2', '7', '3', '3', 'Enter');
  report('four digits give exact place', await seat.holds('move clock 2733)'), await seat.file());
  await seat.keys('p', 'ArrowDown');
  report('arrow gives direction', /push clock down/.test(await seat.told()), await seat.told());
  await seat.keys('s', '3', 's', 'ArrowDown', 'Enter');
  report('digit and arrow give size', await seat.holds('size clock 2)'), await seat.file());
  await seat.keys('Escape', 'ArrowRight', 'j', 'ArrowRight', 'Enter');
  report('keys join', (await seat.file()).includes('(join '), await seat.file());
  await seat.keys('d', '1', '1', 'Enter', '1', '4', 'Enter', '4', '4', 'Enter', 'Enter');
  report('same place twice ends line', await seat.holds('draw line 11 14 44)'), await seat.file());
  await seat.keys('w', '8', '2', 'Enter');
  await page.keyboard.type('call Mia: 4 pm');
  await seat.keys('Enter');
  report('keys write note', await seat.holds('write call 82 "call Mia: 4 pm")'), await seat.file());
  await seat.keys('Delete');
  report('delete removes thing under focus', !(await seat.file()).includes('Mia'),
    await seat.file());
  await seat.keys('m', 'Escape');
  report('escape leaves action', await page.isVisible(action('join')), 'action still waits');
  await seat.checkAlone('Keys', ACTIONS.length);
}

async function driveDeskText(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const { page } = seat;
  const lines = ['move the clock to 45', 'push clock left', 'make the cup bigger',
    'join clock and note', 'draw a line from the clock to the note', 'write milk at 82',
    'remove the picture'];
  for (const line of lines) await seat.line(line);
  await seat.checkAlone('Text', ACTIONS.length);
  await seat.line('move the lamp to 45');
  report('word that nobody knows is named', /lamp/.test(await seat.told()), await seat.told());

  // Person points in middle of typed line.
  await page.focus('#line');
  await page.keyboard.type('move ');
  await seat.tap(await seat.spot('82'));
  await page.keyboard.type('this ');
  await seat.tap(await seat.spot('98'));
  await page.keyboard.type('here');
  await seat.keys('Enter');
  report('typed line takes thing and place from finger',
    /move milk 98.*thing: Touch.*place: Touch.*activation: Text/.test(await seat.told()),
    await seat.told());

  // File and desk follow each other.
  await page.click('#tab-text');
  const text = await seat.file();
  await page.fill('#file', text.replace(/\(move cup \d+\)/, '(move cup 22)'));
  report('desk follows file', await page.locator(card('cup')).getAttribute('style')
    .then((style) => /left: 16\.667%/.test(style ?? '')), await seat.told());
  await page.fill('#file', text.replace(/\(move cup \d+\)/, '(move cup 20)'));
  report('file names bad line', /\d+.*45/.test(await seat.text('#file-problems')),
    await seat.text('#file-problems'));
  await page.fill('#file', text);
  await seat.line('(move cup 88)');
  report('line in brackets works', await seat.holds('move cup 88)'), await seat.file());

  // Letters that follow in quick turn are one step of undo, and no more than that.
  await seat.pass(1000);
  const [stood, written] = [await page.locator(card('cup')).getAttribute('style'),
    await seat.file()];
  for (const digits of ['33', '44'])
    await page.fill('#file', written.replace('(move cup 88)', `(move cup ${digits})`));
  await page.click('#undo');
  const back = await page.locator(card('cup')).getAttribute('style');
  report('typing in file is one step of undo', back === stood, `${stood}, then ${back}`);
  await page.setInputFiles('#pick', { name: 'other.nif', mimeType: 'text/plain',
    buffer: Buffer.from('(.nif27)\n(desk 1\n  (size cup 4)\n  (move cup 55)\n  (fly cup)\n)\n') });
  await page.waitForFunction(() =>
    /other/.test(document.querySelector('#told')?.textContent ?? ''));
  report('opened file gives whole desk, and names bad line',
    await page.locator('.thing').count() === 1 && /5/.test(await seat.told()), await seat.told());
}

async function driveDeskVoice(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  await seat.page.click('#voice');
  const lines = ['Move the clock to forty five.', 'Push the clock left.', 'Make the cup bigger.',
    'Join the clock and the note.', 'Draw from twenty two to twenty eight to eighty eight.',
    'Write call Anna at thirty three.', 'Remove the picture.'];
  for (const line of lines) await seat.say(line);
  await seat.checkAlone('Voice', ACTIONS.length);
  for (const line of ['move', 'the cup', 'to the bottom right']) await seat.say(line);
  report('voice gives parameters one by one', /move cup 88/.test(await seat.told()),
    await seat.told());
  await seat.say('fly to the moon');
  report('page repeats what it heard', /fly to the moon/.test(await seat.told()),
    await seat.told());

  // Finger points while voice names, and focus is read as each word comes.
  await seat.tap(await seat.spot('73'));
  await seat.mumble('put this');
  await seat.tap(await seat.spot('95'));
  await seat.mumble('put this here');
  await seat.say('put this here');
  report('voice and finger make one action',
    /move note 95.*place: Touch.*activation: Voice/.test(await seat.told()), await seat.told());
}

async function driveDeskEyes(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const { page } = seat;
  await page.click('#eyes');
  const place = async (digits: string): Promise<void> => {
    await seat.rest(await seat.spot(digits));
    await seat.restOn('#here');
  };
  const first = await seat.file();
  await seat.rest(await seat.spot('55'));
  await seat.restOn(card('clock'));
  report('look alone changes nothing', await seat.file() === first, await seat.file());
  await seat.restOn(action('move'));
  await seat.restOn(card('clock'));
  await seat.rest(await seat.spot('45'));
  report('rest on bare place only marks it', await seat.file() === first &&
    await page.isVisible('#here') && await page.isVisible('#ghost'), await seat.file());
  await seat.restOn('#here');
  report('button beside mark takes it', /\(move clock 45(\d\d)*\)/.test(await seat.file()),
    await seat.file());
  for (const target of [action('push'), card('clock'), choice(0), action('size'), card('cup'),
    choice(2), action('join'), card('cup'), card('note'), action('draw')]) {
    await seat.restOn(target);
  }
  await place('11');
  await place('19');
  await seat.restOn('#strip .choice');
  await seat.restOn(action('write'));
  await place('88');
  await seat.restOn(`#strip ${choice(TURN)}`);
  for (const letter of 'tea') await seat.restOn(`#letters ${choice(LETTERS.indexOf(letter))}`);
  await seat.restOn(`#strip ${choice(FINISH)}`);
  report('eyes turn board to capitals', (await seat.file()).includes('"TEA"'), await seat.file());
  await seat.restOn(action('remove'));
  await seat.restOn(card('picture'));
  await seat.checkAlone('Eyes', ACTIONS.length);

  // Eyes reach buttons of file, and are led to one that wants press.
  await seat.restOn('#tab-text');
  await seat.unpressed(true);
  await seat.restOn('#open');
  report('eyes are led to button that lists files', await page.isVisible('#open:focus-visible') &&
    /after a press/.test(await seat.told()), await seat.told());
  await seat.unpressed(false);
  await seat.restOn('#tab-desk');

  // Eyes aim, and key takes: two keys move thing.
  await seat.look(await seat.spot('88'));
  await seat.keys('m');
  await seat.look(await seat.spot('22'));
  await seat.keys('Enter');
  report('eyes aim and key takes',
    /move tea 2\d.*thing: Eyes.*place: Eyes.*activation: Keys/.test(await seat.told()),
    await seat.told());

  // Eyes go on while voice speaks, and each word keeps place of its moment.
  await seat.keys('Escape');
  await page.click('#voice');
  await page.click('#eyes');
  await seat.look(await seat.spot('22'));
  await seat.mumble('put this');
  await seat.look(await seat.spot('84'));
  await seat.mumble('put this there');
  await seat.look(await seat.spot('19'));
  await seat.say('put this there');
  report('eyes give place at time of word',
    /move tea 8[34].*place: Eyes.*activation: Voice/.test(await seat.told()), await seat.told());
}

async function driveDeskSwipes(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const { page } = seat;
  await page.click('#swipes');
  const tap = async (): Promise<void> => { await seat.tap(await seat.spot('55')); };
  const reach = async (goal: number): Promise<void> => {
    for (let i = 0; i < 12; i += 1) {
      const at = Number(await page.getAttribute('.stepped', 'data-choice'));
      if (at === goal) return;
      const side = goal > at ? 1 : -1;
      if (goal > 6 && Math.floor(goal / 8) !== Math.floor(at / 8)) await seat.swipe(0, side);
      else await seat.swipe(side, 0, Math.min(5, Math.abs(goal - at)));
    }
  };
  const begin = async (name: string): Promise<void> => {
    await tap();
    await reach(ACTIONS.indexOf(name));
    await tap();
  };
  await seat.swipe(1, 0);
  report('swipe goes to first thing', await page.locator('.near').count() === 1, 'no thing near');
  await begin('move');
  await seat.swipe(-1, 0, 3);
  await seat.swipe(0, 1, 2);
  await tap();
  report('swipes give place, cell by cell', await seat.holds('move clock 44)'), await seat.file());
  await begin('push');
  await seat.swipe(-1, 0);
  await begin('size');
  await seat.swipe(1, 0);
  await tap();
  await begin('join');
  await seat.swipe(1, 0);
  await tap();
  await begin('draw');
  await tap();
  await seat.swipe(1, 0, 2);
  await tap();
  await tap();
  await begin('write');
  await seat.swipe(0, 1, 2);
  await tap();
  const [first_h, first_i] = [LETTERS.indexOf('h'), LETTERS.indexOf('i')];
  for (const at of [first_h, first_i, TURN, first_h, FINISH]) {
    await reach(at);
    await tap();
  }
  report('swipes turn board to capitals', (await seat.file()).includes('"hiH"'),
    await seat.file());
  await begin('remove');
  await seat.checkAlone('Swipes', ACTIONS.length);

  // Long press leaves action.
  await tap();
  await tap();
  await page.mouse.down();
  await seat.pass(700);
  await page.mouse.up();
  report('long press leaves action', await page.isVisible(action('join')), 'action still waits');
}

async function driveDeskButton(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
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
  for (const target of [action('move'), card('clock'), '#cell-45', action('push'), card('clock'),
    choice(0), action('size'), card('cup'), choice(2), action('join'), card('cup'), card('note'),
    action('draw'), '#cell-11', '#cell-19', '#strip .choice', action('write'), '#cell-82',
    choice(LETTERS.indexOf('h')), choice(LETTERS.indexOf('i')), choice(TURN), choice(TURN),
    choice(7), choice(FINISH), action('remove'), card('picture')]) await take(target);
  report('one button turns board to digits', (await seat.file()).includes('"hi7"'),
    await seat.file());
  await seat.checkAlone('Button', ACTIONS.length);
  await take('#undo');
  report('one button undoes', (await seat.file()).includes('picture'), await seat.file());
  await take(action('move'));
  await take('.leave');
  report('one button leaves action', await page.isVisible(action('join')), 'action still waits');
}

async function driveDeskHidden(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const { page } = seat;

  // Line and covered thing have nothing to rest on, so each has its own way to eyes.
  for (const line of ['draw 91 95', 'move cup 34', 'move picture 34']) await seat.line(line);
  await page.click('#eyes');
  await seat.restOn(action('remove'));
  await seat.rest(await seat.spot('93'));
  report('eyes take line', !(await seat.file()).includes('(draw line'), await seat.file());
  await seat.restOn(action('remove'));
  await seat.restOn('#strip .choice');
  report('eyes take thing that another one covers', !(await seat.file()).includes('cup'),
    await seat.file());

  // Empty desk asks, offers way out, and stays.
  for (const thing of ['clock', 'note', 'picture']) await seat.line(`remove ${thing}`);
  await page.click('#eyes');
  await seat.keys('Escape', 'm');
  report('empty desk asks which thing, and offers way out',
    /which thing/.test(await seat.text('#strip')) && await page.isVisible('.leave'),
    await seat.text('#strip'));

  // Steps there go over names of actions, and page shows each stop, undo among them.
  const stood = (): Promise<string> => page.$$eval('.stepped', (all) =>
    all.map((node) => node.id || (node.textContent ?? '')).join());
  const stops: string[] = [];
  await seat.keys('Escape');
  for (const key of ['ArrowRight', 'ArrowLeft']) {
    await seat.keys(key);
    stops.push(await stood());
  }
  await seat.line('next');
  stops.push(await stood());
  report('empty desk shows where steps of keys and of line stand', stops.join() ===
    'Move,undo,Move', stops.join());
  await page.reload();
  report('empty desk stays after reload', await page.locator('.thing').count() === 0,
    await seat.file());
}

async function driveDeskMeeting(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const { page } = seat;
  const count = (selector: string): Promise<number> => page.locator(selector).count();
  await page.click('#voice');

  // Near miss waits for yes, and strip gives it to finger and to one button.
  await seat.say('remove the pictura');
  report('near miss offers yes and no', await seat.text('#strip .choice') === 'Yes' &&
    await seat.text('#strip .leave') === 'No', await seat.text('#strip'));
  await page.click('#strip .leave');
  report('no drops it', await count(card('picture')) === 1 && await page.isVisible(action('join')),
    await seat.told());
  await page.click('#single');
  const wait = async (selector: string): Promise<void> => {
    for (let i = 0; i < 40 && await count(`${selector}.scanned`) === 0; i += 1)
      await seat.pass(1100);
    await seat.keys('Space');
  };
  await seat.say('remove the pictura');
  await wait('#strip .choice');
  report('one button says yes', await count(card('picture')) === 0, await seat.told());

  // Voice ends action inside group of one button, and frame goes on from start.
  await wait(action('move'));
  await wait(card('clock'));
  await wait('#cell-91');
  report('group of one button is open', await count('.scanned') === 1, await count('.scanned'));
  await seat.say('forty five');
  await seat.pass(1100);
  report('frame goes on after voice ended action', await seat.holds('move clock 45)') &&
    await count('.scanned') === 1, await count('.scanned'));
  await wait(action('push'));
  await wait(card('clock'));
  await wait(choice(0));
  report('one button acts again', /push clock left/.test(await seat.told()), await seat.told());
  await page.click('#single', { force: true });
  await seat.keys('Escape');

  // Word that points takes focus of its own line, and none that never ended.
  await seat.tap(await seat.middle(card('clock')));
  await page.focus('#line');
  await page.keyboard.type('remove this');
  await seat.tap(await seat.middle(card('cup')));
  await seat.say('remove this');
  report('voice takes focus as it stands, past line that waits',
    await count(card('cup')) === 0 && await count(card('clock')) === 1, await seat.told());
  await page.fill('#line', '');
  await seat.tap(await seat.middle(card('clock')));
  await seat.mumble('remove this');
  for (let i = 0; i < 2; i += 1) await page.click('#voice');
  await seat.tap(await seat.middle(card('note')));
  await seat.say('remove this');
  report('words that never ended leave no focus behind',
    await count(card('note')) === 0 && await count(card('clock')) === 1, await seat.told());
}

async function driveDeskFields(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const { page } = seat;
  await seat.line('move clock 55');
  await page.focus('#line');
  await page.keyboard.type('put the');
  await seat.keys('Control+z');
  report('undo in line leaves desk alone', await seat.holds('move clock 55)'), await seat.file());
  await page.fill('#line', '');

  // Drag that browser takes away leaves nothing held.
  await page.mouse.move(...await seat.middle(card('cup')));
  await page.mouse.down();
  await page.mouse.move(...await seat.spot('88'), { steps: 4 });
  await page.dispatchEvent('#desk', 'pointercancel');
  await page.mouse.up();
  report('cancelled drag lets go', await page.locator('.held').count() === 0 &&
    await seat.holds('move cup 67)'), await seat.file());

  // Bad line of file loses itself alone, also once other modality acts.
  await page.click('#tab-text');
  await page.fill('#file', (await seat.file()).replace('(move clock 55)', '(move clock 22)')
    .replace('(move cup 67)', '(move cup 60)'));
  await seat.line('push picture up');
  report('bad line keeps other edits', await seat.holds('move clock 22)'), await seat.file());
  await page.fill('#file', '');
  report('text without desk changes nothing', await page.locator('.thing').count() === 4,
    await seat.text('#file-problems'));
}

async function driveDeskPhone(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE,
    { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true });
  const { page } = seat;
  const client = await page.context().newCDPSession(page);
  const slide = async (from: string, to: string, milliseconds: number): Promise<void> => {
    const [a, b] = [await seat.spot(from), await seat.spot(to)];
    const send = async (type: 'touchStart' | 'touchMove' | 'touchEnd', share?: number):
        Promise<void> => {
      const touchPoints = share === undefined ? [] :
        [{ x: a[0] + (b[0] - a[0]) * share, y: a[1] + (b[1] - a[1]) * share }];
      await client.send('Input.dispatchTouchEvent', { type, touchPoints });
    };
    await send('touchStart', 0);
    for (const share of [0.25, 0.5, 0.75]) await send('touchMove', share);
    await seat.pass(milliseconds);
    await send('touchMove', 1);
    await send('touchEnd');
  };
  await slide('27', '55', 500);
  report('finger drags thing, and page does not scroll', /move clock 55/.test(await seat.told()) &&
    await page.evaluate(() => scrollY === 0), await seat.told());
  await slide('92', '98', 500);
  report('finger draws', await seat.holds('draw line '), await seat.file());
  await slide('55', '45', 30);
  report('finger flicks', /push clock up/.test(await seat.told()), await seat.told());
  const height = async (): Promise<number> =>
    (await page.locator('#desk').boundingBox())?.height ?? 0;
  const before = await height();
  await page.click(action('move'));
  report('desk keeps its height as action begins', before === await height(), await height());
}

async function driveDeskWords(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const { page } = seat;
  await page.click('[data-language="jbo"]');
  report('page names its language on root and outer element', await page.evaluate(() =>
    document.documentElement.lang === 'jbo' && document.querySelector('.page[lang=jbo]') !== null),
  'language stayed');
  report('last name of title turns too',
    await page.title() === 'Delegations › Common › Tailor › jubme cipra', await page.title());
  await seat.line('muvdu junla 45');
  report('lojban line works', await seat.holds('move clock 45)'), await seat.file());
  await page.reload();
  report('language stays after reload', (await seat.text('#strip')).startsWith('muvdu'),
    await seat.text('#strip'));
  await seat.line('in english');
  report('line turns language back', (await seat.text('#strip')).startsWith('Move'),
    await seat.text('#strip'));
  await seat.line(await seat.text('[data-language="jbo"]'));
  report('name on control of language turns page too',
    (await seat.text('#strip')).startsWith('muvdu'), await seat.text('#strip'));
  await seat.checkExample();

  // Words on buttons of answer work as line, as voice says them and as phone types them.
  for (const [button, left] of [['.leave', 1], ['.choice', 0]] as const) {
    for (const form of ["'", '’']) {
      await seat.line('vimcu pixro');
      const words = (await seat.text(`#strip ${button}`)).replace("'", form);
      await seat.line(words);
      report(`“${words}” answers as its button does`,
        await page.locator(card('picture')).count() === left, await seat.told());
      if (left === 0) await seat.line('xruti');
    }
  }

  // Read each view in each language and width, then in false language, whose words are longer.
  for (const path of [PAGE, PAGE_FALSE]) {
    const is_dressed = path === PAGE_FALSE;
    const other = is_dressed ? await Seat.open(browser, path) : seat;
    for (const width of WIDTHS) {
      await other.page.setViewportSize({ width, height: 844 });
      for (const language of ['jbo', 'en']) {
        for (const view of ['desk', 'text', 'ways']) {
          await other.page.click('#tab-desk');
          await other.page.click(`[data-language="${language}"]`);
          await other.page.click(`#tab-${view}`);
          const loose = await findWordsLoose(other.page, is_dressed);
          report(`words of ${view} stand in their boxes, ${is_dressed ? 'dressed, ' : ''}` +
            `${language}, ${width} wide`, loose.length === 0, loose.join('; '));
        }
      }
    }

    // Board of letters is narrowest place for words, and stands open here alone.
    await other.page.click('#tab-desk');
    for (const line of ['write', '55']) await other.line(line);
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

/** Read short and long note at each size, on desk that phone leaves between bars of its browser. */
async function driveDeskNote(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE, { reducedMotion: 'reduce' });
  const { page } = seat;
  for (const line of ['write', '55', 'bring the blue book back to the library before friday'])
    await seat.line(line);
  for (const [width, height] of SCREENS) {
    await page.setViewportSize({ width, height });
    const loose: string[] = [];
    for (const size of [1, 3, 5, 9, 2]) {
      for (const note of ['note', 'note2']) {
        await seat.line(`size ${note} ${size}`);
        const { shown, whole, bound, gap } = await readNote(page, note);
        const what = `${note} of size ${size} shows ${shown} of ${whole} lines`;
        if (shown < 1) loose.push(what);
        if (shown < whole && bound !== shown) loose.push(`${what} with no ellipsis`);
        if (gap < -0.6) loose.push(`${what}, ${-gap} pixels over its name`);
        if (note === 'note' && size === 2 && height >= 700 && shown < whole) loose.push(what);
      }
    }
    report(`notes stand clear of their names, and say where they go on, ${width} by ${height}`,
      loose.length === 0, loose.join('; '));
  }
}

/** Read lines of note that show, lines that it has, bound of lines, and pixels above its name. */
async function readNote(page: Page, note: string):
    Promise<{ shown: number, whole: number, bound: number, gap: number }> {
  return page.locator(card(note)).evaluate(async (node) => {
    const [words, name] = [node.querySelector('p'), node.querySelector('.name')];
    if (words === null || name === null) throw new Error('Note should hold words and name.');

    // Page counts lines as browser tells it of new size, so wait until browser told.
    await new Promise<void>((told) => { new ResizeObserver(() => { told(); }).observe(node); });
    const style = getComputedStyle(words);
    const line = parseFloat(style.lineHeight);
    const is_named = getComputedStyle(name).display !== 'none';
    return {
      shown: Math.round(words.clientHeight / line), whole: Math.round(words.scrollHeight / line),
      bound: Number(style.webkitLineClamp),
      gap: is_named ? name.getBoundingClientRect().top - words.getBoundingClientRect().bottom : 0,
    };
  });
}

/** Second tab of desk, which shows what first one does. */
async function driveDeskTabs(browser: Browser): Promise<void> {
  const seat = await Seat.open(browser, PAGE);
  const other = new Seat(await seat.page.context().newPage());
  await other.page.goto(seat.page.url());
  const shows = (page: Page, words: string): Promise<unknown> => page.waitForFunction((words) =>
    (document.querySelector('#file') as HTMLTextAreaElement).value.includes(words), words);
  await seat.line('(move clock 52)');
  await shows(other.page, '(move clock 52)');
  await other.line('undo');
  await seat.page.waitForFunction(() =>
    !(document.querySelector('#file') as HTMLTextAreaElement).value.includes('(move clock 52)'));
  report('two tabs show one desk, and undo in one reaches other',
    await seat.file() === await other.file(), `${await seat.file()} ${await other.file()}`);

  // Note that person is writing goes on, and so does text that is not whole yet.
  await seat.line('write');
  await seat.line('15');
  await seat.page.fill('#words', 'tea and mi');
  await other.line('(move clock 53)');
  await shows(seat.page, '(move clock 53)');
  await seat.page.focus('#words');
  await seat.page.keyboard.press('End');
  await seat.page.keyboard.type('lk');
  await seat.page.keyboard.press('Enter');
  await shows(other.page, '"tea and milk"');
  report('note goes on while other tab changes desk', (await seat.file()).includes('clock 53'),
    await seat.file());
  await seat.page.click('[data-view="text"]');
  await seat.page.fill('#file', (await seat.file()).replace(/\)\s*$/, '  (write 95 "half a no'));
  const heard = seat.page.evaluate(() => new Promise<void>((done) => {
    window.addEventListener('storage', () => { done(); });  // Page listens first, so it is done.
  }));
  await other.line('(move clock 54)');
  await heard;
  report('text that is not whole stays while other tab changes desk',
    (await seat.file()).endsWith('"half a no'), await seat.file());
}

/** Open page with each letter that it draws in view, for judge of font faces. */
export async function openDesk(browser: Browser): Promise<Page> {
  const seat = await Seat.open(browser, PAGE);
  await seat.line('write');
  await seat.line('55');
  await seat.page.click('#abc');
  return seat.page;
}

/** Drives of this page, each on page of its own. */
export const DRIVES_DESK = [driveDeskTouch, driveDeskKeys, driveDeskText, driveDeskVoice,
  driveDeskEyes, driveDeskSwipes, driveDeskButton, driveDeskHidden, driveDeskMeeting,
  driveDeskFields, driveDeskPhone, driveDeskWords, driveDeskNote, driveDeskTabs];

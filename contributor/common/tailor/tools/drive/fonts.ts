// Collect each run of text that page draws, with font faces that page declares; not Nim because
//   check of types that `tsc` makes covers whole DOM, and drive around it is TypeScript already.
//   `koch drive` judges what this writes against files of font faces, so this file judges nothing.
//   Original: `curator/teacher/tools/drive/collector.nim`, whose reading this takes (II.9).
//     Fix to one is finished only when other is checked.

import { type Page } from '@playwright/test';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';

const DIRECTORY = 'build/font-faces';
const DIRECTORY_FILES = `${DIRECTORY}/files`;
const PATH_CONTROL = `${DIRECTORY}/control.html`;

interface Run { element: string; stack: string; weight: number; codepoints: number[] }
interface Rule { family: string; weight: string; range: string; source: string }
interface Refused { family: string; weight: string; status: string }
interface Collected { runs: Run[]; rules: Rule[]; refused: Refused[] }

/** Read page: each text node, placeholder, content of pseudo, and each font face. */
async function collect(page: Page): Promise<Collected> {
  return page.evaluate(async () => {
    const silent = 'script, style, title, desc, metadata, noscript';
    const runs: Run[] = [];
    const name = (element: Element): string => element.tagName.toLowerCase() +
      (element.id === '' ? '' : `#${element.id}`) +
      Array.from(element.classList, (each) => `.${each}`).join('');
    const add = (element: Element, pseudo: string, text: string, at?: string): void => {
      const style = getComputedStyle(element, at);
      const shown = style.textTransform === 'uppercase' ? text.toUpperCase() :
        style.textTransform === 'lowercase' ? text.toLowerCase() :
          style.textTransform === 'capitalize' ? text + text.toUpperCase() : text;
      const codepoints = [...new Set(Array.from(shown, (each) => each.codePointAt(0) ?? 0))];
      if (codepoints.length === 0) return;
      runs.push({ element: name(element) + pseudo, stack: style.fontFamily,
        weight: Number(style.fontWeight), codepoints });
    };

    // Reveal each part, so that text hidden at load is read too.
    const revealed = document.createElement('style');
    revealed.textContent = 'body * { display: revert !important; }';
    document.head.append(revealed);
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    for (let node = walker.nextNode(); node !== null; node = walker.nextNode()) {
      const parent = node.parentElement;
      if (parent !== null && parent.closest(silent) === null)
        add(parent, '', node.textContent ?? '');
    }
    for (const element of document.body.querySelectorAll('*')) {
      if (element.closest(silent) !== null) continue;
      const placeholder = element.getAttribute('placeholder');
      if (placeholder !== null) add(element, '::placeholder', placeholder);
      if (element instanceof HTMLTextAreaElement) add(element, '', element.value);
      for (const pseudo of ['::before', '::after', '::marker']) {
        const strings = getComputedStyle(element, pseudo).content.match(/"((?:[^"\\]|\\.)*)"/g);
        for (const text of strings ?? []) add(element, pseudo, text.slice(1, -1), pseudo);
      }
    }

    // Read font faces, and each one that browser does not load.
    const rules: Rule[] = [];
    for (const sheet of document.styleSheets) {
      for (const rule of sheet.cssRules) {
        if (!(rule instanceof CSSFontFaceRule)) continue;
        const read = (property: string): string => rule.style.getPropertyValue(property);
        rules.push({ family: read('font-family'), weight: read('font-weight'),
          range: read('unicode-range'), source: read('src') });
      }
    }
    const refused: Refused[] = [];
    for (const face of document.fonts) {
      await face.load().catch(() => undefined);
      if (face.status !== 'loaded')
        refused.push({ family: face.family, weight: face.weight, status: face.status });
    }
    return { runs, rules, refused };
  });
}

/** Write font face that page inlines beside `written.json`, and give its name there. */
function writeFile(source: string): string {
  const match = /url\("?data:font\/([a-z0-9]+);base64,([^")]+)"?\)/.exec(source);
  if (match === null)
    throw new Error(`Font face should be inlined; got \`${source.slice(0, 60)}\`.`);
  const bytes = Buffer.from(match[2] ?? '', 'base64');
  const file = `files/${createHash('sha256').update(bytes).digest('hex')}.${match[1] ?? ''}`;
  writeFileSync(`${DIRECTORY}/${file}`, bytes);
  return file;
}

/** Write what each page and control page draw, for `koch drive` to judge. */
export async function writeFonts(pages: ReadonlyMap<string, Page>, blank: Page): Promise<void> {
  rmSync(DIRECTORY_FILES, { recursive: true, force: true });
  mkdirSync(DIRECTORY_FILES, { recursive: true });
  const written: Record<string, unknown> = {};
  for (const [name, page] of pages) {
    const { runs, rules, refused } = await collect(page);
    const declared = rules.map(({ family, weight, range, source }) =>
      ({ family, weight, range, file: writeFile(source) }));
    written[name] = { runs, declared, refused };
  }
  if (existsSync(PATH_CONTROL)) {
    await blank.setContent(readFileSync(PATH_CONTROL, 'utf8'));
    const { runs, refused } = await collect(blank);
    written['control'] = { runs, declared: [], refused };
  }
  writeFileSync(`${DIRECTORY}/written.json`, `${JSON.stringify(written, null, 2)}\n`);
}

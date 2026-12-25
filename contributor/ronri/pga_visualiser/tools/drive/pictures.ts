// Compare picture of each state that page and window both walked, pixel by pixel; not Nim because
//   browser decodes PNG.
//   Log of state (`alike.ts`) holds place, size and colour of each text and box. Picture holds what
//   log names none of: rings, curves and marks, letters themselves, and 3D scene.
//   Each front end smooths edges of letters and lines in its own way, so thin difference says
//   nothing. Spot is told where each pixel of square of three by three differs.
//   Cost: difference one or two pixels wide passes here, as caret that blinks, and log holds lines.

import type { Browser } from '@playwright/test';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { report } from './report';

/** Least difference in one channel, of 255, that counts: over edges that both smooth. */
const CHANNEL_APART_LEAST = 48;
/** Side of squares that spots are gathered into, for person who looks for them. */
const PIXELS_TILE = 32;

/** Find squares of both pictures that hold spot where they differ. */
async function tilesApart(
  [picture, other, apart_least, side]: readonly [string, string, number, number],
): Promise<string[]> {
  const read = async (encoded: string): Promise<ImageData> => {
    const image = new Image();
    image.src = `data:image/png;base64,${encoded}`;
    await image.decode();
    const pen = new OffscreenCanvas(image.width, image.height).getContext('2d');
    if (pen === null) throw new Error('Browser gives no canvas to decode picture on.');
    pen.drawImage(image, 0, 0);
    return pen.getImageData(0, 0, image.width, image.height);
  };
  const [one, two] = [await read(picture), await read(other)];
  const { width, height } = one;
  if (two.width !== width || two.height !== height) {
    return [`${two.width} by ${two.height} for ${width} by ${height}`];
  }
  const isApart = (x: number, y: number): boolean => {
    const at = 4 * (y * width + x);
    return [0, 1, 2].some(
      (channel) =>
        Math.abs((one.data[at + channel] ?? 0) - (two.data[at + channel] ?? 0)) > apart_least,
    );
  };
  const tiles = new Set<string>();
  for (let y = 1; y < height - 1; y += 1) {
    for (let x = 1; x < width - 1; x += 1) {
      if (!isApart(x, y)) continue;
      let is_whole = true;
      for (let near = 0; near < 9 && is_whole; near += 1) {
        is_whole = isApart(x - 1 + (near % 3), y - 1 + Math.floor(near / 3));
      }
      if (is_whole) tiles.add(`${x - (x % side)}, ${y - (y % side)}`);
    }
  }
  return Array.from(tiles);
}

/** Compare both pictures of each state in `directory` whose figures stand still. */
export async function comparePictures(browser: Browser, directory: string): Promise<void> {
  const page = await browser.newPage();
  for (const line of readFileSync(join(directory, 'script.txt'), 'utf8').split('\n')) {
    const [act, state = '', moving] = line.split('\t');
    if (act !== 'state' || moving === 'moving') continue;
    const [picture = '', other = ''] = ['page', 'window'].map(
      (side) => readFileSync(join(directory, side, `${state}.png`)).toString('base64'));
    const tiles = await page.evaluate(
      tilesApart, [picture, other, CHANNEL_APART_LEAST, PIXELS_TILE] as const);
    report(
      `the picture of \`${state}\` is the same from the page and the window`, tiles.length === 0,
      tiles.length === 0 ? 'no spot apart' : `spots at ${tiles.slice(0, 12).join('; ')}`,
    );
  }
  await page.close();
}

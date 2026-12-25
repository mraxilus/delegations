// Compare picture of each state that page and window both walked, pixel by pixel; not Nim because
//   browser decodes PNG.
//   Log of state (`alike.ts`) holds place, size and colour of each text and box. Picture holds what
//   log names none of: rings, curves and marks, letters themselves, and 3D scene.
//   Each front end smooths letters in its own way, so thin difference says little by itself.
//     Spot is told where each pixel of square of three by three differs.
//     Run is told where pixels in line differ, by less: no letter is that long, but edge of box is,
//       and so is step of line that is drawn ragged.
//   Cost: thing thin and short passes, as caret that blinks, and log holds places of letters.

import type { Browser } from '@playwright/test';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { report } from './report';

/** Least difference in one channel, of 255, that counts: over edges that both smooth. */
const CHANNEL_APART_LEAST = 48;
/** Side of squares that spots are gathered into, for person who looks for them. */
const PIXELS_TILE = 32;
/** Least difference along run: pixel that line half covers parts by less than spot does. */
const CHANNEL_RUN_LEAST = 24;
/** Pixels in line that make run, across or down.
 *
 *  Stems of letters part over ten at most, and line that is almost level over twenty: each side
 *    smooths step of it at place of its own.
 */
const PIXELS_RUN = 24;
/** Pixels in line that make run where nothing stands: thickness of thinnest line, and one more. */
const PIXELS_RUN_CLEAR = 3;
/** Size of each picture, which both sides are walked at. */
const SIZE_PICTURE = { width: 1440, height: 900 };
/** Drawer under its headings, whose figures move in diagnostics; left, top, right, foot. */
const BOXES_MOVING = [[0, 148, 400, 900]] as const;
/** All but margin between those figures and bar that scrolls them, where nothing may stand. */
const BOXES_BESIDE_MARGIN = [
  [0, 0, SIZE_PICTURE.width, 148], [0, 148, 386, 900], [394, 148, SIZE_PICTURE.width, 900],
] as const;

/** What picture is judged by. */
interface Judged {
  spot_least: number;
  side: number;
  run_least: number;
  length: number;
  /** Boxes that are left out, each by its left, top, right and foot. */
  boxes: readonly (readonly number[])[];
}

/** Find where both pictures differ, but inside boxes that are left out: by spot, then by run. */
async function placesApart(
  [picture, other, judged]: readonly [string, string, Judged],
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
  const isApart = (x: number, y: number, least: number): boolean => {
    if (x >= width || y >= height) return false;
    const at = 4 * (y * width + x);
    return [0, 1, 2].some(
      (channel) =>
        Math.abs((one.data[at + channel] ?? 0) - (two.data[at + channel] ?? 0)) > least,
    ) && !judged.boxes.some(
      ([left = 0, top = 0, right = 0, foot = 0]) => x >= left && x < right && y >= top && y < foot,
    );
  };
  const tiles = new Set<string>();
  const runs: string[] = [];
  for (let y = 1; y < height - 1; y += 1) {
    for (let x = 1; x < width - 1; x += 1) {
      if (!isApart(x, y, judged.run_least)) continue;
      for (const [across, down] of [[1, 0], [0, 1]] as const) {
        if (isApart(x - across, y - down, judged.run_least)) continue;
        let reach = 1;
        while (isApart(x + across * reach, y + down * reach, judged.run_least)) reach += 1;
        const way = across === 1 ? 'across' : 'down';
        if (reach >= judged.length) runs.push(`run of ${reach} ${way} from ${x}, ${y}`);
      }
      let is_whole = true;
      for (let near = 0; near < 9 && is_whole; near += 1) {
        is_whole = isApart(x - 1 + (near % 3), y - 1 + Math.floor(near / 3), judged.spot_least);
      }
      if (is_whole) tiles.add(`${x - (x % judged.side)}, ${y - (y % judged.side)}`);
    }
  }
  return [...Array.from(tiles, (corner) => `spot at ${corner}`), ...runs];
}

/** Compare both pictures of each state in `directory`, whole or around figures that move. */
export async function comparePictures(browser: Browser, directory: string): Promise<void> {
  const page = await browser.newPage();
  for (const line of readFileSync(join(directory, 'script.txt'), 'utf8').split('\n')) {
    const [act, state = '', moving] = line.split('\t');
    if (act !== 'state') continue;
    const is_moving = moving === 'moving';
    const [picture = '', other = ''] = ['page', 'window'].map(
      (side) => readFileSync(join(directory, side, `${state}.png`)).toString('base64'));
    const judged = {
      spot_least: CHANNEL_APART_LEAST, side: PIXELS_TILE,
      run_least: CHANNEL_RUN_LEAST, length: PIXELS_RUN,
      boxes: is_moving ? BOXES_MOVING : [],
    };
    const reportPlaces = (what: string, places: readonly string[]): void => report(
      what, places.length === 0,
      places.length === 0 ? 'no place apart'
        : `${places.length} places apart: ${places.slice(0, 12).join('; ')}`,
    );
    reportPlaces(
      `the picture of \`${state}\` is the same from the page and the window` +
        (is_moving ? ', but for its figures' : ''),
      await page.evaluate(placesApart, [picture, other, judged] as const),
    );
    if (!is_moving) continue;
    // Plot that runs past its edge ends in margin, few pixels long.
    reportPlaces(
      `the margin beside the figures of \`${state}\` is the same from both`,
      await page.evaluate(placesApart, [picture, other, {
        ...judged, length: PIXELS_RUN_CLEAR, boxes: BOXES_BESIDE_MARGIN,
      }] as const),
    );
  }
  await page.close();
}

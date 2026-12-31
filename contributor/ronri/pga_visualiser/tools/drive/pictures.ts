// Compare picture of each state that page and window both walked, pixel by pixel; not Nim because
//   browser decodes PNG.
//   Log of state (`alike.ts`) holds place, size and colour of each text and box. Picture holds what
//   log names none of: rings, curves and marks, letters themselves, and 3D scene.
//   Both sides draw scene on one driver, and window inks letters and shapes by rules of browser
//     (`ink.nim`). So still pictures are near equal, and limits stand little over what they reach.
//     Blot is told where many pixels of small square differ, as in letter of other shape.
//     Run is told where pixels in line differ, as along edge that stands one pixel off.
//   Cost: single pixel passes, as on corner of box; and limits hold for browser that draws by
//     processor, since graphics card smooths corners by rules of its own.

import type { Browser } from '@playwright/test';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { report } from './report';

/** Size of each picture, which both sides are walked at. */
const SIZE_PICTURE = { width: 1440, height: 900 };
/** Side of squares that blots are counted in: letter of small text fills one. */
const PIXELS_SQUARE = 8;
/** Drawer under its headings, whose figures move in diagnostics; left, top, right, foot. */
const BOXES_MOVING = [[0, 148, 400, 900]] as const;
/** All but margin between those figures and bar that scrolls them, where nothing may stand. */
const BOXES_BESIDE_MARGIN = [
  [0, 0, SIZE_PICTURE.width, 148], [0, 148, 386, 900], [394, 148, SIZE_PICTURE.width, 900],
] as const;

/** What picture is judged by. */
interface Judged {
  /** Difference in one channel, of 255, that pixel of blot is over, and count that makes blot. */
  blot_over: number;
  blot_count: number;
  /** Same for pixel of run, and how many in line make run. */
  run_over: number;
  run_length: number;
  /** Boxes that are left out, each by its left, top, right and foot. */
  boxes: readonly (readonly number[])[];
}

/** Limits of still picture: widest blot measured 7 pixels, and longest run 4, on 2026-12-25.
 *
 *  Straight side of smallest button is 10 pixels long, so run is shorter than that.
 */
const JUDGED_STILL: Judged = {
  blot_over: 24, blot_count: 11, run_over: 20, run_length: 8, boxes: [],
};
/** Limits of picture taken while something slides.
 *
 *  Browser moves layer that it has drawn already, and blurs its letters where it stands between
 *    pixels. So only thing that is missing or misplaced by more than pixel is told.
 */
const JUDGED_SLIDING: Judged = {
  blot_over: 112, blot_count: 11, run_over: 112, run_length: 12, boxes: [],
};

/** State with outline that crosses view, by scale of screen. Browser seems to round corners of such
 *  outline to quarter of pixel: run of 8 pixels beside one stands up to 47 apart, and 5 of them
 *  over this limit.
 */
const STATE_OUTLINED_BY_SCALE: Readonly<Record<string, string>> = { 1: 'picked', 1.25: 'picker' };
const RUN_OVER_OUTLINED = 32;

/** Find where both pictures differ, but inside boxes that are left out: by blot, then by run. */
async function placesApart(
  [picture, other, judged, side]: readonly [string, string, Judged, number],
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

  // Measure each pixel once, by channel that differs most; one that is left out differs by none.
  const apart = new Uint8Array(width * height);
  for (let at = 0; at < apart.length; at += 1) {
    for (let channel = 0; channel < 3; channel += 1) {
      const difference = Math.abs(
        (one.data[4 * at + channel] ?? 0) - (two.data[4 * at + channel] ?? 0));
      if (difference > (apart[at] ?? 0)) apart[at] = difference;
    }
  }
  for (const [left = 0, top = 0, right = 0, foot = 0] of judged.boxes) {
    for (let y = top; y < foot; y += 1) apart.fill(0, y * width + left, y * width + right);
  }

  // Count pixels of each square, half square apart, so blot that lies astride two is whole in one.
  const places: string[] = [];
  for (let y = 0; y + side <= height; y += side / 2) {
    for (let x = 0; x + side <= width; x += side / 2) {
      let count = 0;
      for (let row = y; row < y + side; row += 1) {
        for (let at = row * width + x; at < row * width + x + side; at += 1) {
          if ((apart[at] ?? 0) > judged.blot_over) count += 1;
        }
      }
      if (count >= judged.blot_count) places.push(`blot of ${count} at ${x}, ${y}`);
    }
  }

  // Follow pixels in line, across and then down.
  for (const [way, lines, length, across, down] of [
    ['across', height, width, 1, width], ['down', width, height, width, 1],
  ] as const) {
    for (let line = 0; line < lines; line += 1) {
      let reach = 0;
      for (let step = 0; step <= length; step += 1) {
        const is_apart = step < length &&
          (apart[line * down + step * across] ?? 0) > judged.run_over;
        if (is_apart) {
          reach += 1;
          continue;
        }
        const [x, y] = way === 'across' ? [step - reach, line] : [line, step - reach];
        if (reach >= judged.run_length) places.push(`run of ${reach} ${way} from ${x}, ${y}`);
        reach = 0;
      }
    }
  }
  return places;
}

const MARK_ABOVE = 'above '; // As in `tools/alike.nim`.
const REACH_PICTURE = 8192; // Past edge of any picture.

/** Choose limits that picture of state is held to, by how script marks it. */
function limitsOf(state: string, scale: string, mark: string | undefined): Judged {
  if (mark === 'sliding') return JUDGED_SLIDING;
  if (mark?.startsWith(MARK_ABOVE)) {
    // Leave out what stands under that height, where browser draws open list itself.
    const foot = Math.floor(Number(mark.slice(MARK_ABOVE.length)) * Number(scale));
    return { ...JUDGED_STILL, boxes: [[0, foot, REACH_PICTURE, REACH_PICTURE]] };
  }
  return {
    ...JUDGED_STILL,
    run_over:
      STATE_OUTLINED_BY_SCALE[scale] === state ? RUN_OVER_OUTLINED : JUDGED_STILL.run_over,
    boxes: mark === 'moving' ? BOXES_MOVING : [],
  };
}

/** Compare both pictures of each state in `directory`, whole or around figures that move.
 *
 *  Pictures were taken at `scale` of screen, and limits hold at each: letter and side of box only
 *    grow with it.
 */
export async function comparePictures(
  browser: Browser, directory: string, scale: string,
): Promise<void> {
  const page = await browser.newPage();
  for (const line of readFileSync(join(directory, 'script.txt'), 'utf8').split('\n')) {
    const [act, state = '', mark] = line.split('\t');
    if (act !== 'state') continue;
    const is_moving = mark === 'moving';
    const [picture = '', other = ''] = ['page', 'window'].map(
      (side) => readFileSync(join(directory, side, `${state}.png`)).toString('base64'));
    const judged = limitsOf(state, scale, mark);
    const compare = async (what: string, limits: Judged): Promise<void> => {
      const places = await page.evaluate(
        placesApart, [picture, other, limits, PIXELS_SQUARE] as const);
      report(
        what, places.length === 0,
        places.length === 0 ? 'no place apart'
          : `${places.length} places apart: ${places.slice(0, 12).join('; ')}`,
      );
    };
    await compare(
      `the picture of \`${state}\` at scale ${scale} is the same from the page and the window` +
        (is_moving ? ', but for its figures' : ''),
      judged,
    );
    if (!is_moving) continue;
    // Plot that runs past its edge ends in margin, few pixels long.
    await compare(
      `the margin beside the figures of \`${state}\` is the same from both`,
      { ...judged, run_length: 3, boxes: BOXES_BESIDE_MARGIN },
    );
  }
  await page.close();
}

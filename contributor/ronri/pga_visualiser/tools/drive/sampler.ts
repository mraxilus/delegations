// Check Claude's artifact host finds no canvas under any press of page; not Nim because what
//   is under check is what browser's own hit test returns, which only browser holds.
//   Host samples each canvas that drag starts on, reading it back from GPU twice in each drag
//   (repository issue 1562). It finds each with `document.elementsFromPoint` at `pointerdown`,
//   from listener on window in capture phase, so stand-in here looks same way and counts.
//   On host, page takes input on layer over canvas, so no press may find canvas.
//   Off host, page holds no layer, so each press on view finds canvas: stand-in can see one.

import type { Page } from '@playwright/test';
import { report } from './report';

/** Floor on presses each reading takes before its verdict means anything.
 *    Input checks press far more often; this guards against stand-in hearing nothing.
 */
const PRESSES_LEAST = 20;

/** Define stand-in sampler's tally, on page's window: presses, and those that found canvas. */
interface SamplerStandIn {
  presses: number;
  presses_canvas: number;
}


/** Put host's own lookup of canvases into page before its script runs, and count what it finds.
 *    Listener on window in capture phase, as host's is, so it runs before page's own.
 */
export async function standInSampler(page: Page): Promise<void> {
  await page.addInitScript(() => {
    const tally: SamplerStandIn = { presses: 0, presses_canvas: 0 };
    (window as unknown as { sampler_stand_in: SamplerStandIn }).sampler_stand_in = tally;
    addEventListener('pointerdown', (e) => {
      tally.presses += 1;
      const found_canvas = document.elementsFromPoint(e.clientX, e.clientY)
        .some((element) => element instanceof HTMLCanvasElement);
      if (found_canvas) tally.presses_canvas += 1;
    }, { capture: true, passive: true });
  });
}


/** Stand in for host's namespace before page's script runs, as host defines it first.
 *    Every capability resolves `null`, as on view that serves none.
 */
export async function standInHost(page: Page): Promise<void> {
  await page.addInitScript(() => {
    (window as unknown as { claude: { use: (name: string) => Promise<unknown> } }).claude = {
      use: async () => null,
    };
  });
}


/** Report what stand-in sampler found under presses that drove page, on host or off it. */
export async function driveSampled(page: Page, { as_host }: { as_host: boolean }): Promise<void> {
  const reading = await page.evaluate(() => {
    const tally = (window as unknown as { sampler_stand_in: SamplerStandIn }).sampler_stand_in;
    const view = document.getElementById('gl');
    return {
      ...tally,
      has_layer: document.getElementById('layer-input') !== null,
      events_view: view === null ? '' : getComputedStyle(view).pointerEvents,
    };
  });
  const said = `${reading.presses_canvas} of ${reading.presses} presses found canvas, ` +
    `layer ${reading.has_layer ? 'present' : 'absent'}, ` +
    `pointer events of view \`${reading.events_view}\``;

  // On host: input through layer, and sampler finds nothing to read back.
  if (as_host) {
    report(
      'on the Claude host, a layer takes the view\'s input, and no press finds a canvas',
      reading.has_layer && reading.events_view === 'none' &&
        reading.presses >= PRESSES_LEAST && reading.presses_canvas === 0,
      said,
    );
    return;
  }

  // Off host: no layer, and stand-in finds canvas at each press, so it can see one.
  report(
    'off the host, the page holds no layer, and each press on the view finds its canvas',
    !reading.has_layer && reading.events_view !== 'none' &&
      reading.presses >= PRESSES_LEAST && reading.presses_canvas === reading.presses,
    said,
  );
}


/** Report that press on view keeps keys' focus on canvas, as press on canvas did, on host.
 *    Layer takes press, so canvas would lose focus, and its `blur` lets go of every held key.
 */
export async function driveFocusKept(page: Page, x: number, y: number): Promise<void> {
  const readFocus = () => page.evaluate(() => {
    const view = document.getElementById('gl');
    return {
      active: document.activeElement?.id ?? '',
      is_ring: view?.matches(':focus-visible') ?? false,
      blurs: (window as unknown as { blurs_view: number }).blurs_view,
    };
  });
  await page.evaluate(() => {
    const window_counted = window as unknown as { blurs_view: number };
    window_counted.blurs_view = 0;
    document.getElementById('gl')?.addEventListener('blur', () => {
      window_counted.blurs_view += 1;
    });
  });

  // Click from no focus, then click again with focus on view: focus lands and stays.
  //   Count of blurs starts after blur that clears focus, which is this check's own.
  await page.evaluate(() => {
    (document.activeElement as HTMLElement | null)?.blur();
    (window as unknown as { blurs_view: number }).blurs_view = 0;
  });
  await page.mouse.click(x, y);
  const clicked = await readFocus();
  await page.mouse.click(x, y);
  const again = await readFocus();
  report(
    'on the Claude host, a click on the view focuses its canvas with no ring, and keeps focus',
    clicked.active === 'gl' && !clicked.is_ring && again.active === 'gl' && !again.is_ring &&
      again.blurs === 0,
    `first: \`${clicked.active}\`, ring ${clicked.is_ring}; ` +
      `again: \`${again.active}\`, ring ${again.is_ring}, ${again.blurs} blurs`,
  );

  // Click from text field, which shows ring whenever focused: view takes focus with no ring.
  //   Focus that script moves follows ring of element it leaves, unless told not to.
  await page.evaluate(() => {
    const field = document.createElement('input');
    field.id = 'field-focus-probe';
    field.style.cssText = 'position: fixed; left: 0; top: 0;';
    document.body.append(field);
    field.focus();
  });
  await page.mouse.click(x, y);
  const from_field = await readFocus();
  await page.evaluate(() => document.getElementById('field-focus-probe')?.remove());
  report(
    'and a click from a text field focuses its canvas with no ring',
    from_field.active === 'gl' && !from_field.is_ring,
    `\`${from_field.active}\`, ring ${from_field.is_ring}`,
  );

  // Tap from no focus: same, since tap sends mouse's own press after it.
  await page.evaluate(() => (document.activeElement as HTMLElement | null)?.blur());
  await page.touchscreen.tap(x, y);
  const tapped = await readFocus();
  report(
    'and a tap on the view focuses its canvas too',
    tapped.active === 'gl' && !tapped.is_ring,
    `\`${tapped.active}\`, ring ${tapped.is_ring}`,
  );
}

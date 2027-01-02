// Checks for what drawer's own list costs, and for how it is kept up to date; not Nim because
//   crossing forfeits check compiler makes over bodies naming `list_objects`, `openPanelTo`
//   and `refreshObjectsUI`, page's own scope which `page.d.ts` states.
//   Row reader cannot see is not built: every row used to be, with whole edit form -- label
//   field, ink picker, and grid with input per basis element -- hidden by stylesheet, which at
//   this size was tens of thousands of elements on page and most of second frozen on one tap;
//   then every row without its form, in slices, which was seconds of list filling instead.

import type { Page } from '@playwright/test';
import { MILLISECONDS_FRAME, advanceFrames, evaluateOver, waitUntil } from './clock';
import { openEveryBranch } from './ramp';
import { report } from './report';

/** Elements one collapsed row may cost, with slack for rest of page.
 *
 *  Bound per row rather than outright: row count is scene's, and check written against fixed
 *  ceiling stops meaning anything moment capacity moves.
 */
const ELEMENTS_ROW_MAX = 12;

/** Open drawer and its objects section, then wait for list to stand for scene.
 *
 *  List nobody is looking at builds nothing, which is point of gate this check is on other
 *  side of. Rows it builds are those near viewport, so what is waited on is count list says it
 *  stands for, against scene's own count rather than size that was loaded.
 */
async function openObjects(page: Page): Promise<void> {
  await page.evaluate(() => {
    const section = document.querySelector('.section[data-section="objects"]');
    if (!drawer.classList.contains('open')) document.getElementById('button-drawer')?.click();
    if (!(section?.classList.contains('open') ?? false)) {
      (section?.querySelector('.section-header') as HTMLElement | null)?.click();
    }
  });
  await waitUntil(
    page,
    () => document.getElementById('objects-list')?.dataset['count'] === String(nimSceneCount()),
    null,
  );
}

/** Rows window may hold over scroller this tall: screens it covers, over shortest row there is.
 *
 *  Stated here as well as in page (`SCREENS_SLACK_WINDOW`), and that is deliberate: check
 *  reading window out of page would pass whatever page happened to do. Floor of 40 px is well
 *  under 61 px collapsed row measures, so bound is loose where it must be and still tens of rows
 *  against thousands.
 */
const SCREENS_WINDOW = 3;
const PIXELS_ROW_LEAST = 40;
function rowsMost(height_scroller: number): number {
  return Math.ceil((SCREENS_WINDOW * height_scroller) / PIXELS_ROW_LEAST) + 2;
}

/** Assert heading naming section stays reachable while that section's list scrolls under it.
 *
 *  Reader collapsing long list had to scroll all way back to top to reach control that
 *  collapses it. Heading sticks to scroller's own top edge and holds there however far list
 *  runs.
 *  Flush to that edge, with no band above it: sticky offset is inset by scroller's padding, so
 *  heading pinned inside padded scroller cannot cover padding above itself, and rows rode up
 *  through it in plain sight. Clearance chip row needs therefore sits on drawer, outside what
 *  scrolls. Band is sampled rather than inferred -- gap of zero is what *should* follow, and
 *  what is asserted is what reader sees: nothing of list drawn above heading.
 *  Scroll itself is asserted, not only where heading ended: check reading stuck heading while
 *  nothing moved passes on page with no stickiness in it at all.
 *  Band above heading is not whole of it. Pill is round-ended, and radius cuts four notches out
 *  of box heading occupies; rows ran on under those and poked past pill's ends while list moved.
 *  So box itself is swept too, and nothing out of any section's body may answer inside it.
 *  Desktop answers same rule by bounding its list in its own scrolling region, so heading sits
 *  outside what moves; see `panel.layoutObjects`. One rule, two mechanisms.
 */
export async function driveHeaderPinned(page: Page): Promise<void> {
  await openObjects(page);
  const pinned = await evaluateOver(page, 3 * MILLISECONDS_FRAME, async () => {
    const scroller = document.querySelector('.drawer-scroll') as HTMLElement | null;
    const heading = document.querySelector(
      '.section[data-section="objects"] .section-header',
    ) as HTMLElement | null;
    if (scroller === null || heading === null) return null;
    const settle = () => new Promise((done) => { requestAnimationFrame(() => done(null)); });
    scroller.scrollTop = 0;
    await settle();
    const started = heading.getBoundingClientRect().top;
    const room = scroller.scrollHeight - scroller.clientHeight;
    scroller.scrollTop = room;
    await settle();
    const box = scroller.getBoundingClientRect();
    const held = heading.getBoundingClientRect();
    // Walk band from scroller's own top edge down to heading's underside, asking page itself
    //   what reader would hit there. Row answering anywhere in it is row drawn above heading.
    //   Swept across width, not down one line: first form sampled midline alone and passed
    //   while rows showed in strip 28px wide down right edge, which is where heading's own
    //   band fell short.
    let bled = 0;
    for (let x = Math.ceil(box.left) + 1; x < box.right - 1; x += 4) {
      for (let y = Math.ceil(box.top) + 1; y < held.bottom - 1; y += 3) {
        // Point answering nothing at all is not row. Written out rather than left to `?.`,
        //   which reports `undefined` there and would count every such point as bleed.
        const hit = document.elementFromPoint(x, y);
        if (hit !== null && hit.closest('.object-row') !== null) bled += 1;
      }
    }
    // Sweep heading's own box, which sweep above stops at and which pill does not fill. Pill
    //   is round-ended, so its four corners are cut away from box it occupies, and rows ran on
    //   under those notches and showed past its ends. Hit test honours that radius, so point
    //   in notch answers with row rather than with heading -- which is what reader sees there.
    //   Stepped pixel at time, not in fours: notch is about 3 px deep where rows reach it, and
    //   coarser step walks straight over it. Whole box, rather than four corners alone: rule
    //   is that nothing of list draws inside pill's own box, and corners are only where it
    //   broke.
    //   Far edges are left out, and have to be: box covers `[top, bottom)`, so point at
    //   `bottom` belongs to row under heading rather than to heading, and sweep closing on it
    //   counted whole row below as bleed -- hundreds of points, on fixed page and broken one
    //   alike, wherever box's own height landed on whole pixel.
    let poked = 0;
    for (let x = Math.ceil(held.left); x < held.right; x += 1) {
      for (let y = Math.ceil(held.top); y < held.bottom; y += 1) {
        const hit = document.elementFromPoint(x, y);
        if (hit !== null && hit.closest('.section-body') !== null) poked += 1;
      }
    }
    return {
      moved: scroller.scrollTop,
      room,
      started,
      top: held.top,
      bottom: held.bottom,
      edge: box.top,
      floor: box.bottom,
      bled,
      poked,
      width: held.width,
      height: held.height,
    };
  });
  report(
    "the heading naming a section holds its place while that section's list scrolls under it",
    pinned !== null && pinned.moved > 0
      && pinned.top >= pinned.edge - 0.5 && pinned.bottom <= pinned.floor + 0.5
      && Math.abs(pinned.top - pinned.edge) < 1.5,
    pinned === null ? 'no drawer to scroll'
      : `scrolled ${pinned.moved.toFixed(0)} of ${pinned.room.toFixed(0)} px, and the heading`
        + ` sat at ${pinned.started.toFixed(0)} px and holds at ${pinned.top.toFixed(0)},`
        + ` flush to that scroller's own top edge at ${pinned.edge.toFixed(0)}`,
  );
  report(
    'nothing of that list is drawn above the heading it scrolls under',
    pinned !== null && pinned.bled === 0,
    pinned === null ? 'no drawer to scroll'
      : `${pinned.bled} of the sampled points between the scroller's edge and the heading's`
        + ` underside answered with a row`,
  );
  report(
    "nor through the corners its pill's own radius cuts away",
    pinned !== null && pinned.poked === 0,
    pinned === null ? 'no drawer to scroll'
      : `${pinned.poked} of the points inside that heading's own`
        + ` ${pinned.width.toFixed(0)} by ${pinned.height.toFixed(0)} px box answered with`
        + ` something out of a section's body`,
  );
}


/** Read how opaque computed fill is, whatever notation browser reported it in.
 *
 *  `rgb(…)` and `color(srgb …)` are opaque; `rgba(…, a)` and `color(srgb … / a)` carry own
 *  alpha. Written because fill is `color-mix`, which computes to `color(srgb …)`, and check
 *  spelling out one notation holds syntax where it means to hold paint.
 *  Said again inside `waitForFunction` above, which runs in page and cannot see this.
 *  Exported for `surface.ts`, which reads fill of each surface over scene same way.
 */
export function alphaOfFill(fill: string): number {
  const sliced = fill.match(/\/\s*([0-9.]+)\s*\)/);
  if (sliced !== null) return Number(sliced[1]);
  const listed = fill.match(/^rgba\(.*,\s*([0-9.]+)\s*\)$/);
  if (listed !== null) return Number(listed[1]);
  return fill === 'transparent' ? 0 : 1;
}


/** Alpha at which band hides what passes under it: that moves channel by half of level at most.
 *
 *  Never 1, since browser may colour edges of letters over opaque ground; see `shell.html`.
 */
const ALPHA_HIDING = 0.998;

/** Assert every heading wears its band at rest and while rows pass under it alike.
 *
 *  Band only while pinned changed heading's look between list at rest and list moving. Read
 *  as colour rather than as class: fill is what reader sees, and check that watched class
 *  would pass on heading whose rule had been deleted. `elementFromPoint` cannot stand in for
 *  this: it answers with element whatever its fill, so `driveHeaderPinned` holds geometry and
 *  this holds paint.
 */
export async function driveHeaderBanded(page: Page): Promise<void> {
  await openObjects(page);
  const readAt = async (where: 'top' | 'floor'): Promise<{ fills: string[]; moved: number }> => {
    await page.evaluate((edge) => {
      const scroller = document.querySelector('.drawer-scroll') as HTMLElement | null;
      if (scroller === null) return;
      scroller.scrollTop = edge === 'top' ? 0 : scroller.scrollHeight - scroller.clientHeight;
    }, where);
    await advanceFrames(page, 1);
    return page.evaluate(() => ({
      fills: Array.from(document.querySelectorAll('.section-header'))
        .map((each) => getComputedStyle(each).backgroundColor),
      moved: (() => {
        const scroller = document.querySelector('.drawer-scroll') as HTMLElement | null;
        return scroller === null ? -1 : Math.round(scroller.scrollTop);
      })(),
    }));
  };
  const at_rest = await readAt('top');
  const pinned = await readAt('floor');
  const hides = (fills: string[]): boolean => fills.length > 0 &&
    fills.every((fill) => Math.abs(alphaOfFill(fill) - ALPHA_HIDING) < 1e-4);
  report(
    'every heading wears its band at rest and while its list passes under it alike',
    hides(at_rest.fills) && pinned.moved > 0 && hides(pinned.fills),
    `${at_rest.fills.length} headings at ${at_rest.moved} px read ${at_rest.fills[0] ?? 'none'},`
      + ` and at ${pinned.moved} px ${pinned.fills[0] ?? 'none'}`,
  );
}


/** Assert pinned heading wears shape page's own floating controls wear.
 *
 *  Architect asked for heading that floats to read as same kind of thing as chip row's own
 *  pills, which is requirement about *sameness* rather than about any figure. So radius and
 *  border are read off heading and off pill and compared, never spelled out here: check
 *  naming `999px` would pass page whose pills had all moved somewhere else, which is drift this
 *  exists to catch.
 *  Pill read against is `.toggles`, not `.brand`, although `.brand` is one Architect named.
 *  `.brand` is itself drawer's toggle, and `.drawer-toggle.on` takes accent border while drawer
 *  is open -- which it has to be for this check to have heading to read. First form compared
 *  against it and reported `rgb(0, 167, 165)` where heading held `rgb(42, 50, 61)`: exemplar
 *  was in state, not idiom. `.toggles` wears same pill and has no state of its own.
 *  Fill is deliberately *not* compared. Those pills are see-through `--surface`; this one is
 *  as good as opaque, because rows pass under it and heading asked to hide them cannot be seen
 *  through.
 *  `driveHeaderBanded` holds that opacity; this holds shape. Read while pinned, where shape
 *  matters most; heading wears same pill at rest.
 *  Shape is read off `.section-header::before`, which draws pill. Heading's own box is square,
 *  and deliberately: radius clips fill it hides rows with, which left rows showing through four
 *  corners that radius cut away. Box hides, pill is seen; sameness asserted is still pill's.
 */
export async function driveHeaderStyled(page: Page): Promise<void> {
  await openObjects(page);
  const worn = await evaluateOver(page, 2 * MILLISECONDS_FRAME, async () => {
    const scroller = document.querySelector('.drawer-scroll') as HTMLElement | null;
    const heading = document.querySelector(
      '.section[data-section="objects"] .section-header',
    ) as HTMLElement | null;
    const pill = document.querySelector('.toggles') as HTMLElement | null;
    if (scroller === null || heading === null || pill === null) return null;
    // Read while pinned: shape is what heading wears once it has lifted off list.
    scroller.scrollTop = scroller.scrollHeight - scroller.clientHeight;
    await new Promise((done) => { requestAnimationFrame(() => done(null)); });
    // Heading's own box is square -- it is what hides rows, and radius would clip fill it
    //   hides them with -- so pill is drawn over that box by `::before`, and that is what is
    //   read here. Reading heading itself would report `0px none`, which is box, not pill.
    const shapeOf = (node: HTMLElement, part?: string) => {
      const style = getComputedStyle(node, part);
      return {
        radius: style.borderTopLeftRadius,
        width: style.borderTopWidth,
        style: style.borderTopStyle,
        colour: style.borderTopColor,
      };
    };
    // Pills part sections by themselves; rule under each section beside them read as
    //   residual line over next pill, so none may stand.
    const rules = Array.from(document.querySelectorAll('.section'))
      .map((section) => getComputedStyle(section).borderBottomWidth);
    return { heading: shapeOf(heading, '::before'), pill: shapeOf(pill), rules };
  });
  report(
    'a heading that has lifted off its list wears the pill the page\'s own controls wear',
    worn !== null
      && worn.heading.radius === worn.pill.radius
      && worn.heading.width === worn.pill.width
      && worn.heading.style === worn.pill.style
      && worn.heading.colour === worn.pill.colour,
    worn === null ? 'no drawer to scroll'
      : `heading wears ${worn.heading.radius}`
        + ` with ${worn.heading.width} ${worn.heading.style} ${worn.heading.colour};`
        + ` the chip row's pill wears ${worn.pill.radius} with ${worn.pill.width}`
        + ` ${worn.pill.style} ${worn.pill.colour}`,
  );
  report(
    'and nothing but the pills parts one section from the next',
    worn !== null && worn.rules.length > 0 && worn.rules.every((rule) => rule === '0px'),
    worn === null ? 'no drawer to scroll'
      : `${worn.rules.length} sections wear rules of ${worn.rules.join(', ')} under them`,
  );
}


/** Assert long list stands as its section opens, and only rows near viewport are built.
 *
 *  Every row used to be built, in time-bounded slices: 5,038 rows took 33 frames of 80 ms and
 *  2.9 s in front of reader on every first opening at that size, and 45,813 elements stood
 *  after. List is window over its keys now, so opening it builds tens of rows whatever scene
 *  holds, and scrolling to either end finds that end's row standing and no more than window.
 *  Section is shut and reopened rather than read on first build: closed section builds
 *  nothing, so this times opening itself and not load that preceded it.
 *  Time is reported, never asserted: how long tens of rows take is runner's business, and what
 *  holds on every runner is count.
 */
export async function driveListWindowed(page: Page): Promise<void> {
  await openObjects(page);
  const stood = await evaluateOver(page, 8 * MILLISECONDS_FRAME, async () => {
    const section = document.querySelector('.section[data-section="objects"]');
    const header = section?.querySelector('.section-header') as HTMLElement | null;
    const list = document.getElementById('objects-list');
    const scroller = document.querySelector('.drawer-scroll') as HTMLElement | null;
    if (header === null || list === null || scroller === null) return null;
    const settle = () => new Promise((done) => { requestAnimationFrame(() => done(null)); });
    const rowsNow = () => list.querySelectorAll('.object-row').length;
    header.click();                                   // shut it
    await settle();
    const started = performance.now();
    header.click();                                   // open again; rows stand before this returns
    const milliseconds = performance.now() - started;
    const at_once = rowsNow();
    const count = Number(list.dataset['count'] ?? '0');
    const elements = list.querySelectorAll('*').length;
    const page = document.querySelectorAll('*').length;
    await settle();
    // Newest object heads list and oldest ends it: list reads most recently added first.
    const created = nimSceneHandlesCreated();
    const key_last = String(created[0] ?? -1);
    const key_first = String(created[created.length - 1] ?? -1);
    // Two frames, not one: scroll event lands in next frame and window settles in it.
    scroller.scrollTop = scroller.scrollHeight - scroller.clientHeight;
    await settle();
    await settle();
    const box_scroller = scroller.getBoundingClientRect();
    const box_last = list.querySelector('.object-row[data-key="' + key_last + '"]')
      ?.getBoundingClientRect() ?? null;
    const at_floor = rowsNow();
    // List's own top, not scroller's: sections above it stand open, so at scroll 0 list lies
    //   below fold and its first rows, standing, are off screen.
    scroller.scrollTop = list.getBoundingClientRect().top - box_scroller.top + scroller.scrollTop;
    await settle();
    await settle();
    const box_first = list.querySelector('.object-row[data-key="' + key_first + '"]')
      ?.getBoundingClientRect() ?? null;
    const at_top = rowsNow();
    const isShown = (box: DOMRect | null) =>
      box !== null && box.bottom > box_scroller.top && box.top < box_scroller.bottom;
    return {
      milliseconds, at_once, count, want: nimSceneCount(), height: scroller.clientHeight,
      at_floor, is_last_shown: isShown(box_last), at_top, is_first_shown: isShown(box_first),
      elements, page,
    };
  });
  const most = stood === null ? 0 : rowsMost(stood.height);
  report(
    'a long list stands the moment its section opens, and only the rows near the viewport exist',
    stood !== null && stood.count === stood.want && stood.at_once > 0 && stood.at_once <= most,
    stood === null ? 'no list to open'
      : `${stood.at_once} rows stood for ${stood.count} objects ${stood.milliseconds.toFixed(1)}`
        + ` ms after the click, against ${most} allowed over a ${stood.height} px scroller;`
        + ` ${stood.elements} elements in the list and ${stood.page} on the page`,
  );
  report(
    "scrolling to either end of it finds that end's row on screen, within the same bound",
    stood !== null && stood.is_last_shown && stood.at_floor <= most
      && stood.is_first_shown && stood.at_top <= most,
    stood === null ? 'no list to scroll'
      : `at the floor the oldest object's row is ${stood.is_last_shown ? 'shown' : 'not shown'}`
        + ` among ${stood.at_floor} rows, and back at the top the newest is`
        + ` ${stood.is_first_shown ? 'shown' : 'not shown'} among ${stood.at_top}`,
  );
}


/** Drive objects list open, and assert closed rows build no forms and unseen rows nothing. */
export async function driveObjectsList(page: Page, objects: number): Promise<void> {
  await openObjects(page);
  const standing = await page.evaluate(() => {
    const list = document.getElementById('objects-list');
    return {
      elements: list?.querySelectorAll('*').length ?? 0,
      rows: document.querySelectorAll('#objects-list > .object-row').length,
      forms: document.querySelectorAll('#objects-list .object-edit').length,
      count: Number(list?.dataset['count'] ?? '0'),
      height: document.querySelector('.drawer-scroll')?.clientHeight ?? 0,
    };
  });
  const most = rowsMost(standing.height);
  report(
    'a closed row builds no edit form, and a row the reader cannot see is not built at all',
    standing.count >= objects && standing.rows > 0 && standing.rows <= most
      && standing.forms === 0 && standing.elements < ELEMENTS_ROW_MAX * standing.rows,
    `${standing.rows} rows stand for ${standing.count} objects, against ${most} allowed; ` +
      `${standing.elements} elements in them ` +
      `(${(standing.elements / standing.rows).toFixed(1)} each), ${standing.forms} edit forms`,
  );

  // Keeps guard above from being way to break editing rather than way to make it cheap.
  const opened = await page.evaluate(() => {
    document.querySelector('.section[data-section="objects"]')?.classList.add('open');
    // Open row that stands in view, as reader does: list drops one beyond it at any refresh.
    const top = document.querySelector('.drawer-scroll')?.getBoundingClientRect().top ?? 0;
    Array.from(document.querySelectorAll<HTMLElement>('#objects-list .object-edit-toggle'))
      .find((one) => one.getBoundingClientRect().top >= top)?.click();
    const open = document.querySelector('#objects-list .object-edit.open');
    return {
      forms: document.querySelectorAll('#objects-list .object-edit').length,
      inputs: open === null ? 0 : open.querySelectorAll('input').length,
    };
  });
  report(
    'and opening a row builds one, with its coefficient grid intact',
    opened.forms === 1 && opened.inputs >= 16,
    `${opened.forms} form, ${opened.inputs} inputs in it`,
  );
  await page.evaluate(() => {
    (document.querySelector('#objects-list .object-edit-cancel') as HTMLElement | null)?.click();
  });
  await waitUntil(
    page, () => document.querySelectorAll('#objects-list .object-edit').length === 0, null,
  );
}

/** Assert edit from selection menu opens onto its row, however deep in list it is.
 *
 *  Row outside window does not exist until list is scrolled to it, and opening panel used to
 *  query that row at once, find none, and never scroll: panel opened onto top of list with
 *  wanted row thousands of pixels down it. Panel now scrolls to row's offset and renders window
 *  there before returning, so row is read as standing before any frame has run. Deep handle,
 *  so row stands only at its own offset. In view means under pinned heading, which covers
 *  scroller's own top edge, with whole form above scroller's floor.
 */
export async function driveEditFromMenu(page: Page): Promise<void> {
  const reached = await evaluateOver(page, 500 + 2 * MILLISECONDS_FRAME, async () => {
    // Shut section and drawer, state load with section shut leaves them in.
    document.querySelector('.section[data-section="objects"]')?.classList.remove('open');
    drawer.classList.remove('open');
    await new Promise((done) => setTimeout(done, 200));

    const handle = nimSceneHandlesCreated()[40] ?? 0;
    const rowOf = () => list_objects.querySelector('.object-row[data-handle="' + handle + '"]');
    const started = performance.now();
    nimSelectOnly(handle);
    openPanelTo(handle);
    const milliseconds = performance.now() - started;
    const is_standing_at_once = rowOf() !== null;
    await new Promise((done) => setTimeout(done, 300));
    const row = rowOf();
    const box = row === null ? null : row.getBoundingClientRect();
    const ceiling = document.querySelector('.section[data-section="objects"] .section-header')
      ?.getBoundingClientRect().bottom ?? 0;
    const floor = document.querySelector('.drawer-scroll')?.getBoundingClientRect().bottom ?? 0;
    return {
      milliseconds, is_standing_at_once,
      is_in_view: box !== null && box.top >= ceiling - 1 && box.bottom <= floor + 1,
      top: box === null ? null : box.top, bottom: box === null ? null : box.bottom,
      ceiling, floor,
      has_form: row !== null && row.querySelector('.coefficient-grid') !== null,
      rows: list_objects.querySelectorAll('.object-row').length,
      count: Number(list_objects.dataset['count'] ?? '0'), want: nimSceneCount(),
    };
  });
  const span = (at: number | null) => (at === null ? 'none' : at.toFixed(0));
  report(
    'edit from the selection menu opens onto its row, however deep, with its whole form in view',
    reached.is_standing_at_once && reached.is_in_view && reached.has_form
      && reached.count === reached.want,
    `row spans ${span(reached.top)} to ${span(reached.bottom)} px, under a heading ending at ` +
      `${reached.ceiling.toFixed(0)} and above a floor at ${reached.floor.toFixed(0)}; it stood ` +
      `${reached.is_standing_at_once ? 'before' : 'only after'} the call returned, ` +
      `${reached.milliseconds.toFixed(1)} ms; form ${reached.has_form}, ${reached.rows} rows ` +
      `for ${reached.count} objects`,
  );
  await page.evaluate(() => {
    endEditSession();
    nimSelectClear();
    refreshObjectsUI();
  });
}

/** Assert `add` brings its row into view where open diagnostics push list off drawer.
 *
 *  Window's `--drive-reveal:diagnostics` asks same, and once found list that nothing scrolled to.
 */
export async function driveAddUnderDiagnostics(page: Page): Promise<void> {
  const is_open_before = await page.evaluate(() => document.querySelector(
    '.section[data-section="diagnostics"]')?.classList.contains('open') ?? false);
  await openEveryBranch(page);
  const reached = await evaluateOver(page, 500 + 2 * MILLISECONDS_FRAME, async () => {
    const scroller = document.querySelector('.drawer-scroll');
    if (scroller !== null) scroller.scrollTop = 0;
    await new Promise((done) => setTimeout(done, 200));
    const floor = scroller?.getBoundingClientRect().bottom ?? 0;
    const top_before = list_objects.getBoundingClientRect().top;
    document.getElementById('button-add')?.click();
    await new Promise((done) => setTimeout(done, 300));
    const row = list_objects.querySelector('.object-row'); // Composing row heads list.
    const box = row?.getBoundingClientRect() ?? null;
    return {
      floor, top_before, top: box?.top ?? NaN, bottom: box?.bottom ?? NaN,
      ceiling: scroller?.getBoundingClientRect().top ?? 0,
      has_form: row?.querySelector('.coefficient-grid') !== null && session_edit !== null,
    };
  });
  report(
    'add brings its row into view where open diagnostics push the list off the drawer',
    reached.top_before > reached.floor && reached.has_form &&
      reached.top >= reached.ceiling - 1 && reached.bottom <= reached.floor + 1,
    `list at ${reached.top_before.toFixed(0)} px before; then row spans ` +
      `${reached.top.toFixed(0)} to ${reached.bottom.toFixed(0)} in a view of ` +
      `${reached.ceiling.toFixed(0)} to ${reached.floor.toFixed(0)}; form ${reached.has_form}`,
  );
  await page.evaluate((is_kept) => {
    endEditSession();
    refreshObjectsUI();
    if (is_kept) return;
    const header = document.querySelector('.section[data-section="diagnostics"] .section-header');
    (header as HTMLElement | null)?.click();
  }, is_open_before);
}

/** Assert search narrows long list to what reader typed, and hands matches over as selection.
 *
 *  List of five thousand could only be scrolled, and one body in it was not findable. Search
 *  keeps objects whose label or kind word holds every word typed, by rule `scene` states once
 *  for both front-ends; this counts same rule again here, in page's own strings, and holds
 *  list to that count, so neither can drift without other noticing.
 *  Driven through keys as reader presses them: `/` from page with drawer shut, then typing,
 *  then escape, so field's own handlers are what is exercised and not function they call.
 */
export async function driveListSearched(page: Page): Promise<void> {
  // Deep object whose label no other label holds, so typing it leaves its row alone.
  const wanted = await page.evaluate(() => {
    clearSelection();
    document.querySelector('.section[data-section="objects"]')?.classList.remove('open');
    drawer.classList.remove('open');
    (document.activeElement as HTMLElement | null)?.blur();
    const created = Array.from(nimSceneHandlesCreated());
    const labels = created.map((handle) => nimObjectLabel(handle).toLowerCase());
    for (let at = 40; at < created.length; at += 1) {
      const label = labels[at] ?? '';
      if (label.trim() === '' || /\s/.test(label)) continue;
      if (labels.filter((other) => other.includes(label)).length !== 1) continue;
      if (nimObjectKindWord(created[at] ?? 0).includes(label)) continue;
      return { handle: created[at] ?? -1, label: nimObjectLabel(created[at] ?? 0) };
    }
    return null;
  });

  await page.keyboard.press('/');
  const reached = await page.evaluate(() => ({
    is_focused: document.activeElement?.id === 'objects-search-field',
    is_open: drawer.classList.contains('open') && (document
      .querySelector('.section[data-section="objects"]')?.classList.contains('open') ?? false),
  }));
  report(
    'pressing / with the drawer shut opens the objects list and puts the caret in its search',
    reached.is_focused && reached.is_open,
    `focused ${reached.is_focused}, list open ${reached.is_open}`,
  );

  // Count every object this query names, by labels and kind words page reads itself, and every
  //   row list shows for it: those, and every pick.
  const expected = (query: string) => page.evaluate((typed) => {
    const words = typed.toLowerCase().split(/\s+/).filter((word) => word !== '');
    const picked = Array.from(nimSelectionHandles());
    const created = Array.from(nimSceneHandlesCreated());
    const isMatched = (handle: number) => {
      const label = nimObjectLabel(handle).toLowerCase();
      const kind = nimObjectKindWord(handle).toLowerCase();
      return words.every((word) => label.includes(word) || kind.includes(word));
    };
    return {
      matched: created.filter(isMatched).length,
      shown: created.filter((handle) => isMatched(handle) || picked.includes(handle)).length,
    };
  }, query);
  const listed = () => page.evaluate(() => ({
    count: Number(list_objects.dataset['count'] ?? '-1'),
    shown: document.getElementById('objects-shown')?.textContent ?? '',
    handles: Array.from(list_objects.querySelectorAll('.object-row'))
      .map((row) => Number((row as HTMLElement).dataset['handle'] ?? '-1')),
    labels: Array.from(list_objects.querySelectorAll('.object-label'))
      .map((node) => node.textContent ?? ''),
    note: list_objects.querySelector('.help-text')?.textContent ?? '',
    is_note_first: list_objects.querySelector('.help-text, .object-row')
      ?.classList.contains('help-text') ?? false,
  }));
  // Time read off page's own clock, so figure beside verdict is simulated span, same each run.
  const typeQuery = async (query: string) => {
    await page.fill('#objects-search-field', '');
    const started = await page.evaluate(() => performance.now());
    await page.keyboard.type(query);
    const want = await expected(query);
    await waitUntil(
      page, (count) => list_objects.dataset['count'] === String(count), want.shown,
    ).catch(() => undefined);
    const milliseconds = Math.round(await page.evaluate(() => performance.now()) - started);
    return { milliseconds, want, got: await listed() };
  };

  const one = await typeQuery(wanted?.label ?? '');
  report(
    'typing part of a deep object\'s label leaves its row alone in the list, counted as shown',
    wanted !== null && one.want.matched === 1 && one.got.count === 1
      && one.got.labels.length === 1 && one.got.labels[0] === wanted.label
      && one.got.shown.startsWith('1 of '),
    wanted === null ? 'no object with a label of its own to search for'
      : `"${wanted.label}" left ${one.got.count} row (${one.got.labels.join(', ')}), ` +
        `"${one.got.shown}", ${one.milliseconds} simulated ms from first key to settled list`,
  );

  // Pick that row by its own box, as reader does, then search for something it is not.
  await page.evaluate((handle) => {
    const row = list_objects.querySelector(`.object-row[data-handle="${handle}"]`);
    (row?.querySelector('input[type="checkbox"]') as HTMLElement | null)?.click();
  }, wanted?.handle ?? -1);
  const kinds = await typeQuery('horizon');
  const handle_picked = wanted?.handle ?? -1;
  report(
    'a kind word lists every object of that kind, and keeps the pick it does not match',
    kinds.want.matched > 0 && kinds.got.count === kinds.want.matched + 1
      && kinds.got.handles.includes(handle_picked)
      && kinds.got.shown.startsWith(`${kinds.want.matched + 1} of `),
    `"horizon" listed ${kinds.got.count}: ${kinds.want.matched} the rule counts, and pick ` +
      `${handle_picked} listed ${kinds.got.handles.includes(handle_picked)}; ` +
      `"${kinds.got.shown}"`,
  );

  const picked = await page.evaluate(() => {
    const shown = Array.from(list_objects.querySelectorAll('.object-row'))
      .map((row) => Number((row as HTMLElement).dataset['handle'] ?? '-1'));
    (document.getElementById('objects-select') as HTMLElement | null)?.click();
    return { shown, selected: Array.from(nimSelectionHandles()) };
  });
  const order_wanted = [handle_picked, ...picked.shown.filter((h) => h !== handle_picked)];
  report(
    'select all adds every row the search shows after the pick already made, in the order shown',
    picked.shown.length === kinds.want.matched + 1
      && picked.selected.join() === order_wanted.join(),
    `rows ${picked.shown.join(', ')}; selection ${picked.selected.join(', ')}`,
  );

  const none = await typeQuery('qqzzqq');
  report(
    'a search nothing answers says so, above the picks it keeps listed',
    none.want.matched === 0 && none.got.count === picked.selected.length
      && none.got.is_note_first && none.got.note === (await page.evaluate(
        () => nimWording(Wording.NoteListUnmatched),
      )),
    `${none.got.count} rows for ${picked.selected.length} picks; note first ` +
      `${none.got.is_note_first}, "${none.got.note}"`,
  );

  await page.keyboard.press('Escape');
  const cleared = await page.evaluate(() => ({
    value: (document.getElementById('objects-search-field') as HTMLInputElement | null)?.value,
    count: Number(list_objects.dataset['count'] ?? '-1'), want: nimSceneCount(),
    is_count_hidden: document.getElementById('objects-shown')?.hidden ?? false,
  }));
  await page.keyboard.press('Escape');
  const is_left = await page.evaluate(
    () => document.activeElement?.id !== 'objects-search-field',
  );
  report(
    'escape clears the search and lists everything again, and a second escape leaves the field',
    cleared.value === '' && cleared.count === cleared.want && cleared.is_count_hidden && is_left,
    `value "${cleared.value}", ${cleared.count} of ${cleared.want} listed, count hidden ` +
      `${cleared.is_count_hidden}, field left ${is_left}`,
  );
  await page.evaluate(() => { clearSelection(); });
}

/** Assert Tab walks long list as if each row stood, wherever list is scrolled.
 *
 *  Rows out of view do not stand, so browser alone would land in first row that does, and would
 *  forget control whose row went. Window's `--drive-list` holds same walk.
 */
export async function driveListTabbed(page: Page): Promise<void> {
  const scrollTo = (share: number) => page.evaluate((given) => {
    const part = document.querySelector('.drawer-scroll');
    if (part !== null) part.scrollTop = given * part.scrollHeight;
    renderObjectWindow();
  }, share);
  // Name row that holds focus by its place in list, and control by its place in row.
  const readFocus = () => page.evaluate(() => {
    const row = document.activeElement?.closest<HTMLElement>('.object-row') ?? null;
    const view = document.querySelector('.drawer-scroll')?.getBoundingClientRect();
    const box = document.activeElement?.getBoundingClientRect();
    return {
      row: row === null ? -1 : keys_list.indexOf(row.dataset['key'] ?? ''),
      control: row === null ? -1
        : Array.from(row.querySelectorAll('button, input, select'))
          .indexOf(document.activeElement as Element),
      is_seen: view !== undefined && box !== undefined && box.top >= view.top - 1 &&
        box.bottom <= view.bottom + 1,
    };
  });
  type Reading = Awaited<ReturnType<typeof readFocus>>;
  const isAt = (one: Reading, row: number, control: number): boolean =>
    one.row === row && one.control === control && one.is_seen;
  const said = (one: Reading): string =>
    `row ${one.row}, control ${one.control}, in view ${one.is_seen}`;

  await page.evaluate(() => {
    clearSelection();
    focusObjectsSearch();
  });
  await scrollTo(0.5);
  await page.keyboard.press('Tab');
  const entered = await readFocus();
  await scrollTo(0.5);
  await page.keyboard.press('Tab');
  const moved = await readFocus();
  report(
    'Tab enters a long list at its first row from the search, and walks on from a row out of view',
    isAt(entered, 0, 0) && isAt(moved, 0, 1), `${said(entered)}; then ${said(moved)}`,
  );

  const count = await page.evaluate(() => {
    document.querySelector<HTMLElement>('.section[data-section="view"] .section-header')
      ?.focus({ preventScroll: true });
    return keys_list.length;
  });
  await page.keyboard.press('Shift+Tab');
  const last = await readFocus();
  report(
    'and at its last row from the heading under it', isAt(last, count - 1, 3),
    `${said(last)}, of ${count}`,
  );

  // Row is built again where object in it is picked, and control that did so keeps keyboard.
  await page.keyboard.press('Shift+Tab');
  await page.keyboard.press('Shift+Tab');
  await page.keyboard.press('Shift+Tab');
  await page.keyboard.press('Space');
  const picked = await readFocus();
  const count_picked = await page.evaluate(() => handles_selection.length);
  report(
    'and Space picks the object of a row, and leaves the keyboard on its box',
    isAt(picked, count - 1, 0) && count_picked === 1, `${said(picked)}, ${count_picked} picked`,
  );

  // Pointer leaves keys to view, so no control holds them; Tab still goes on from what it pressed.
  await scrollTo(0.5);
  const pressed = await page.evaluate(() => {
    const view = document.querySelector('.drawer-scroll')?.getBoundingClientRect();
    const rows = Array.from(list_objects.querySelectorAll<HTMLElement>('.object-row'));
    const row = rows.find((one) => one.getBoundingClientRect().top > (view?.top ?? 0) + 120);
    const box = row?.querySelector('input')?.getBoundingClientRect();
    return {
      row: keys_list.indexOf(row?.dataset['key'] ?? ''),
      x: box === undefined ? 0 : box.left + 0.5 * box.width,
      y: box === undefined ? 0 : box.top + 0.5 * box.height,
    };
  });
  await page.mouse.click(pressed.x, pressed.y);
  await scrollTo(0.0);
  const left = await readFocus();
  await page.keyboard.press('Tab');
  const resumed = await readFocus();
  report(
    'and Tab goes on from a box that the pointer pressed, once its row is out of view',
    pressed.row > 0 && left.row === -1 && isAt(resumed, pressed.row, 1),
    `pressed in row ${pressed.row}, then ${said(left)}; Tab reached ${said(resumed)}`,
  );
  await page.evaluate(() => {
    clearSelection();
    (document.activeElement as HTMLElement | null)?.blur();
  });
}

/** Assert list reconciles against what is standing rather than rebuilding.
 *
 *  Two properties, and first is what makes second safe to rely on: refresh that changes
 *  nothing keeps very same elements, and refresh that changes one row keeps every other one.
 *  Held on element identity rather than on clock, so it cannot flake -- and identity is
 *  exactly claim, since rebuilt row is different object however fast it was made.
 */
export async function driveReconcile(page: Page): Promise<void> {
  const reconciled = await evaluateOver(page, 42 * MILLISECONDS_FRAME, async () => {
    const rowsNow = (): Element[] =>
      Array.from(document.querySelectorAll('#objects-list > .object-row'));
    const isSame = (a: Element[], b: Element[]): boolean =>
      a.length === b.length && a.every((node, i) => node === b[i]);
    const settle = () => new Promise((done) => { requestAnimationFrame(() => done(null)); });

    // List at rest first. Row's height is read frame after it is built or changes size, and
    //   window's far edge follows on next render: form check before this closed is 530 px
    //   shorter as row, so refresh read as idle here would extend window by nine rows, and
    //   rows built at that edge are measured frame later still, so rest arrives over several
    //   frames. Settled by identity, refresh per frame until one keeps every element, rather
    //   than by fixed two frames, which slower runner overran once rows wrapped long
    //   coefficients; bound is many times what fast container needs.
    refreshObjectsUI();
    let rows_last = rowsNow();
    let frames_settling = 0;
    for (; frames_settling < 40; frames_settling += 1) {
      await settle();
      refreshObjectsUI();
      const rows_now = rowsNow();
      if (isSame(rows_now, rows_last)) break;
      rows_last = rows_now;
    }
    const before_idle = rowsNow();
    refreshObjectsUI();
    const after_idle = rowsNow();
    // Handle off row that stands: rows outside window are not there to be kept or rebuilt.
    const handle = Number((rowsNow()[0] as HTMLElement | undefined)?.dataset['handle'] ?? '0');
    const before_hide = rowsNow();
    nimSetVisible(handle, false);
    refreshObjectsUI();
    const after_hide = rowsNow();
    let moved = 0;
    for (let i = 0; i < after_hide.length; i += 1) {
      if (after_hide[i] !== before_hide[i]) moved += 1;
    }
    nimSetVisible(handle, true);
    refreshObjectsUI();
    return {
      is_idle_kept: isSame(before_idle, after_idle), touched_by_hide: moved,
      rows: after_hide.length, frames_settling,
    };
  });
  report(
    'an unchanged refresh writes nothing, and a hide rebuilds one row alone',
    reconciled.is_idle_kept && reconciled.touched_by_hide === 1,
    `idle kept every element: ${reconciled.is_idle_kept} after ${reconciled.frames_settling} ` +
      `settling frame(s); a hide rebuilt ${reconciled.touched_by_hide} of ${reconciled.rows} rows`,
  );
}

/** Assert diagnostics tick writes rows that moved and no others.
 *
 *  Every one of those writes is text node browser must re-style and re-lay out afterwards, and
 *  that work lands in what is left of frame rather than in tick's own row -- so tick that
 *  looked like few milliseconds of script was closer to twice that of frame, several times
 *  second, which is what reader saw as stutter.
 *  Counts writes that set text row already holds, and wants none: `writeText` exists to skip
 *  them, and correct tick makes none whatever machine's load.
 *    Not bounded by how many rows moved: which rows change is page's business, and on real
 *    clock it moves with load.
 *  Wants same row elements after ticks as before, so tick that rebuilt tree cannot pass by
 *  writing into fresh nodes; and wants some write, so tick that wrote nothing cannot pass.
 *    Write comes from removal halfway through, undone after: on simulated clock every timing
 *    row holds still, and pool row's count is one that moves on any clock.
 */
export async function driveTickWrites(page: Page): Promise<void> {
  const written = await evaluateOver(page, 2000 + 2 * MILLISECONDS_FRAME, async () => {
    const wait = (milliseconds: number): Promise<void> =>
      new Promise((done) => setTimeout(done, milliseconds));
    if (!drawer.classList.contains('open')) document.getElementById('button-drawer')?.click();
    for (const node of document.querySelectorAll('.diagnostic-node')) {
      node.classList.add('open');
    }
    await wait(400);

    const rows_before = new Map(
      Array.from(document.querySelectorAll('[id^="diagnostic-"]'), (row) => [row.id, row]),
    );
    // Count both ways that text is written: whole content, and letters of node that stands.
    const ways = ([[Node.prototype, 'textContent'], [CharacterData.prototype, 'data']] as const)
      .map(([owner, name]) => (
        { owner, name, descriptor: Object.getOwnPropertyDescriptor(owner, name) }));
    let writes = 0;
    let repeated = 0;
    let is_ticking = false;
    for (const { owner, name, descriptor } of ways) {
      Object.defineProperty(owner, name, {
        ...descriptor,
        set(value: string) {
          if (is_ticking) {
            writes += 1;
            if (descriptor?.get?.call(this) === value) repeated += 1;
          }
          descriptor?.set?.call(this, value);
        },
      });
    }
    const scope = globalThis as unknown as { refreshDiagnostics: typeof refreshDiagnostics };
    const original = scope.refreshDiagnostics;
    const per_tick: number[] = [];
    scope.refreshDiagnostics = function (): void {
      const writes_before = writes;
      is_ticking = true;
      original();
      is_ticking = false;
      per_tick.push(writes - writes_before);
    };
    await wait(800);
    const removed = nimSceneHandles().at(-1);
    if (removed !== undefined) nimRemoveObject(removed);
    await wait(800);
    scope.refreshDiagnostics = original;
    for (const { owner, name, descriptor } of ways) {
      if (descriptor !== undefined) Object.defineProperty(owner, name, descriptor);
    }
    if (removed !== undefined) nimUndo();
    let kept = 0;
    for (const [id, row] of rows_before) {
      if (document.getElementById(id) === row) kept += 1;
    }
    return {
      ticks: per_tick.length, worst: Math.max(0, ...per_tick), writes, repeated,
      rows: rows_before.size, kept,
    };
  });
  report(
    'the diagnostics tick writes only the rows that moved',
    written.ticks > 2 && written.writes > 0 && written.repeated === 0 &&
      written.kept === written.rows,
    `${written.repeated} of ${written.writes} text writes over ${written.ticks} ticks set text ` +
      `a row already held, ${written.worst} at most in one tick; ` +
      `${written.kept} of ${written.rows} rows kept`,
  );
}

/** Assert figure whose last draw outlasted every idle period is still drawn, once latest time of
 *    slow pass has come.
 *
 *  One dear draw is enough to make it so, as on machine that was busy right then. Browser grants
 *    idle period after idle period and each one is too short, so its own timeout never comes.
 *  Periods here are short ones of this check, since simulated clock grants 50 ms at each.
 *  Ticks are kept away meanwhile, so no other ask reaches pass.
 */
export async function driveSlowPassLate(page: Page): Promise<void> {
  const late = await evaluateOver(page, 60 * MILLISECONDS_FRAME, async (ms_frame) => {
    const wait = (milliseconds: number): Promise<void> =>
      new Promise((done) => setTimeout(done, milliseconds));
    const scope = globalThis as unknown as {
      refreshDiagnostics: typeof refreshDiagnostics; writeSlowest: typeof writeSlowest;
    };
    const original_tick = scope.refreshDiagnostics;
    const original_write = scope.writeSlowest;
    const original_idle = window.requestIdleCallback;
    const ms_before = ms_job_slow_pass.slowest;
    scope.refreshDiagnostics = (): void => { /* Kept: no tick asks for job meanwhile. */ };
    for (let i = 0; i < 20 && is_slow_pass_scheduled; i += 1) await wait(ms_frame);

    // Ask once, for job that no period here has room for.
    let periods = 0, wrote_after = -1;
    window.requestIdleCallback = (job) => {
      periods += 1;
      return window.setTimeout(
        () => { job({ didTimeout: false, timeRemaining: () => 3 }); }, ms_frame,
      );
    };
    const asked = performance.now();
    scope.writeSlowest = function (): void {
      if (wrote_after < 0) wrote_after = performance.now() - asked;
      original_write();
    };
    ms_job_slow_pass.slowest = 40;
    askSlowPass('slowest');
    await wait(MILLISECONDS_SLOW_PASS_LATEST + 4 * ms_frame);
    const is_owed = is_slow_pass_scheduled;

    // Put page back, with pass that still waits let go by periods of its own clock.
    window.requestIdleCallback = original_idle;
    scope.writeSlowest = original_write;
    scope.refreshDiagnostics = original_tick;
    ms_job_slow_pass.slowest = ms_before;
    return { periods, wrote_after, is_owed, latest: MILLISECONDS_SLOW_PASS_LATEST };
  }, MILLISECONDS_FRAME);
  report(
    'a figure that no idle period has room for is drawn once its latest time has come',
    late.periods > 1 && !late.is_owed && late.wrote_after >= late.latest &&
      late.wrote_after <= late.latest + MILLISECONDS_FRAME,
    `${late.periods} periods asked for, written ${late.wrote_after.toFixed(0)} ms after the ` +
      `ask, latest ${late.latest}${late.is_owed ? ', still owed' : ''}`,
  );
}

/** Assert slow figures are asked for on their own slower clock, and not at all when shut.
 *
 *  Exceedance curve covers whole window and sparkline and ring medians span seconds: none of
 *  them can change inside one tick, and redrawing them at panel's own rate was half of it.
 *  Counted rather than timed, so no clock decides verdict -- but count has to be of thing
 *  claim is about. Asks are tick's; redraws are not, since axis switch draws on press and
 *  frame loop draws every frame while axis glides. Counting redraws made this check pass
 *  only while those two stayed quiet, which is what reddened it.
 */
export async function driveTickCadence(page: Page): Promise<void> {
  const cadence = await evaluateOver(page, 4480 + 2 * MILLISECONDS_FRAME, async () => {
    const wait = (milliseconds: number): Promise<void> =>
      new Promise((done) => setTimeout(done, milliseconds));
    const scope = globalThis as unknown as {
      askSlowPass: typeof askSlowPass; drawExceedance: typeof drawExceedance;
      refreshDiagnostics: typeof refreshDiagnostics;
    };
    const original_ask = scope.askSlowPass;
    let curves = 0;
    scope.askSlowPass = function (job): void {
      if (job === 'curve') curves += 1;
      original_ask(job);
    };
    const original_curve = scope.drawExceedance;
    let draws = 0;
    scope.drawExceedance = function (): void {
      draws += 1;
      original_curve();
    };
    const original_tick = scope.refreshDiagnostics;
    let ticks = 0;
    scope.refreshDiagnostics = function (): void {
      ticks += 1;
      original_tick();
    };
    // Axis switch redraws curve on spot, which is its own claim and not tick's: four
    //   presses inside window leave switch as it was found and add four redraws that no
    //   cadence asked for.
    const toggle = document.getElementById('toggle-exceedance-log');
    await wait(1200);
    let pressed = 0, drew_on_press = 0;
    for (let i = 0; i < 4; i += 1) {
      const drawn_before = draws;
      toggle?.click();
      pressed += 1;
      // Handler draws synchronously, so its redraw has landed by time `click` returns.
      if (draws === drawn_before + 1) drew_on_press += 1;
      await wait(120);
    }
    await wait(1300);
    const open = { ticks, curves, draws, pressed, drew_on_press };

    // Whole tick is skipped with section collapsed inside open drawer: both canvases would
    //   otherwise fall back to made-up width and draw for nobody.
    const section = document.querySelector('.section[data-section="diagnostics"]');
    section?.classList.remove('open');
    ticks = 0;
    curves = 0;
    draws = 0;
    await wait(1500);
    const collapsed = { ticks, curves, draws };
    section?.classList.add('open');
    scope.askSlowPass = original_ask;
    scope.drawExceedance = original_curve;
    scope.refreshDiagnostics = original_tick;
    return { open, collapsed };
  });
  report(
    'the panel asks for its slower figures on their own slower clock',
    cadence.open.ticks >= 8 && cadence.open.curves > 0 &&
      cadence.open.curves * 3 <= cadence.open.ticks,
    `${cadence.open.curves} curve asks over ${cadence.open.ticks} ticks, ` +
      `${cadence.open.draws} redraws in all`,
  );
  report(
    'and the axis switch redraws on the press, without the tick asking',
    cadence.open.drew_on_press === cadence.open.pressed &&
      cadence.open.draws > cadence.open.curves,
    `${cadence.open.drew_on_press} of ${cadence.open.pressed} presses drew on the spot; ` +
      `${cadence.open.draws} redraws against ${cadence.open.curves} asks`,
  );
  report(
    'and a collapsed diagnostics section costs the tick nothing at all',
    cadence.collapsed.draws === 0,
    `${cadence.collapsed.draws} curve redraws over ${cadence.collapsed.ticks} ticks ` +
      `with the section shut, against ${cadence.collapsed.curves} ask(s) dropped`,
  );
}

/** Assert burst of pointer and wheel events costs one pick and one dolly per frame.
 *
 *  Pick walks every live handle, so answer computed per input event and thrown away is most
 *  expensive thing pointer can ask for; trackpad reports several wheel notches between two
 *  frames and mouse several moves.
 */
export async function drivePerFrame(page: Page): Promise<void> {
  const counted = await evaluateOver(page, 33 * MILLISECONDS_FRAME, async () => {
    const canvas = document.getElementById('gl') as HTMLCanvasElement;
    const rect = canvas.getBoundingClientRect();
    const x = rect.left + rect.width * 0.5, y = rect.top + rect.height * 0.5;
    let picks = 0, dollies = 0;
    const scope = globalThis as unknown as {
      nimUpdateHover: typeof nimUpdateHover; nimCameraDollyAt: typeof nimCameraDollyAt;
    };
    const original_hover = scope.nimUpdateHover;
    scope.nimUpdateHover = function (width: number, height: number): void {
      picks += 1;
      original_hover(width, height);
    };
    const original_dolly = scope.nimCameraDollyAt;
    scope.nimCameraDollyAt = function (
      notches: number, width: number, height: number,
    ): void {
      dollies += 1;
      original_dolly(notches, width, height);
    };
    const send = (kind: string, at_x: number, at_y: number, buttons: number): void => {
      canvas.dispatchEvent(new PointerEvent(kind, {
        pointerId: 1, pointerType: 'mouse', isPrimary: true, bubbles: true, cancelable: true,
        clientX: at_x, clientY: at_y, buttons, button: buttons === 0 ? -1 : 0,
      }));
    };

    send('pointerdown', x, y, 1);
    picks = 0; // Press picks inside its own handler, by design.
    dollies = 0;
    let frames = 0;
    await new Promise((done) => {
      const step = (): void => {
        // Six of each frame, which is ordinary trackpad against sixty-hertz display. All
        //   notches one way: frame's travel summing to nothing is no zoom, and frame loop
        //   rightly does not spend pick on it.
        for (let k = 0; k < 6; k += 1) {
          send('pointermove', x + k * 3, y + k * 2, 1);
          canvas.dispatchEvent(new WheelEvent('wheel', {
            deltaY: frames % 2 ? 6 : -6, clientX: x, clientY: y,
            bubbles: true, cancelable: true,
          }));
        }
        frames += 1;
        if (frames < 30) requestAnimationFrame(step); else requestAnimationFrame(() => done(null));
      };
      requestAnimationFrame(step);
    });
    send('pointerup', x, y, 0);
    scope.nimUpdateHover = original_hover;
    scope.nimCameraDollyAt = original_dolly;
    return { frames, picks, dollies, events: frames * 6 };
  });
  report(
    'a burst of pointer and wheel events costs one pick and one dolly a frame, not one each',
    counted.picks <= counted.frames + 2 && counted.dollies <= counted.frames + 2 &&
      counted.picks > 0 && counted.dollies > 0,
    `${counted.events} moves and ${counted.events} notches over ${counted.frames} frames ` +
      `drew ${counted.picks} picks and ${counted.dollies} dollies`,
  );
  await page.evaluate(() => {
    if (drawer.classList.contains('open')) document.getElementById('button-drawer')?.click();
  });
}

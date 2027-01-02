// Drive built page through real events, and assert what they reached; not Nim because
//   Playwright's API and node's process are what this speaks, and Nim reaches them only
//   through glue that would leave every browser-side expression unchecked string.
//   Run it by `nim r tools/build.nim drive`, which builds page first when it is stale.
//   Chromium is one `PGA_CHROMIUM` names, else Playwright's own pinned build, else one on
//   `PATH`; `chromiumChosen` says why that order. Software rendering is forced, so figures
//   here are not this machine's GPU.

import {
  chromium, type Browser, type CDPSession, type LaunchOptions, type Page,
} from '@playwright/test';
import { accessSync, constants, existsSync, readFileSync, writeFileSync } from 'node:fs';
import { basename, delimiter, join } from 'node:path';
import { countFailed, countRun, report, reportUnder } from './report';
import { focusCanvas } from './gestures';
import {
  driveBulkUndo, driveDemoAfresh, driveFieldsHeld, driveHoverWhileMoving, driveNamePicks,
} from './acts';
import {
  driveHoverLeaves, driveMenuStands, drivePickHidden, drivePicksKept, drivePreviewFollows,
  driveSceneEmpty,
} from './picks';
import { driveKeys, driveKeysChorded } from './keys';
import { driveEscape, driveEscapeField } from './escape';
import { driveMenuHung, driveMenuHungCopies, driveMoreAtPointer } from './menus';
import { driveAim, driveLook, drivePan, driveStretch } from './pan';
import { driveWheel } from './wheel';
import {
  driveFingerBesideMouse, driveFingerTurntable, drivePinch, driveTapHovers, driveTouchIds,
  driveTouchSelect, openTouch,
} from './touch';
import { driveCullHeld } from './held';
import {
  driveBackdropPlane, driveCrowd, driveEmptyRelease, drivePausedDrag, drivePointFills,
  driveTouchConstruct, driveTwoFingerPan,
} from './construct';
import { driveApply, driveApplyNamed, driveReachable, driveUndo } from './apply';
import { driveMessageGoes } from './message';
import {
  driveFarOrbit, driveFarPick, driveGroupTurnedAtOnce, drivePanWhileSelected, drivePickOrbit,
  drivePlaneLifted, drivePlanePick, drivePointerPick,
} from './framing';
import {
  driveFrameLabelCorner, driveLabelFirstFrame, driveLabelGlide, driveLabelHeldInView,
  driveLabelWorn,
} from './label';
import {
  driveChipRowFits, driveHelp, driveHoverDuringGesture, driveHoverFollowsMouse,
} from './chrome';
import { driveTypeDecoded, driveTypeDrawn, driveTypeLigatures, driveTypeRoles } from './type';
import { readFontFaces, writeFontFaces } from './font_faces';
import { driveCreep, drivePlaneBuilt, driveRuler } from './finger';
import { driveSceneBuilt } from './built';
import { driveTurnScale } from './turn';
import { driveDrawerCost, drivePlotsSharp } from './pool';
import {
  driveCulling, driveDemo, driveDiscUnderfoot, driveFarSky, driveLineCrossing, driveOccluded,
  driveZoomLoaded, loadDemo, objectsDefault, objectsLargest,
} from './demo';
import {
  driveFullRefused, driveLoadedAccounting, drivePinPickLoaded, drivePlacingCost,
  driveTimelineCost, driveUndoDrawn,
} from './loaded';
import {
  driveAddUnderDiagnostics, driveEditFromMenu, driveHeaderBanded, driveHeaderPinned,
  driveHeaderStyled, driveListSearched, driveListTabbed, driveListWindowed, driveObjectsList,
  drivePerFrame, driveReconcile, driveSlowPassLate, driveTickCadence, driveTickWrites,
} from './objects';
import { driveComet } from './comet';
import { driveOutlineShapedOnce } from './outline';
import { driveClassifiedOnce } from './classified';
import { driveShadedFromAbove } from './shade';
import { driveStyleDeclared } from './style';
import { driveSurfacesFilled } from './surface';
import {
  driveActs, driveHeapUnit, drivePhaseSums, drivePhaseSumsCoarse, driveTree, driveVertices,
} from './diagnostics';
import { driveCrossingsCounted, driveShareAgrees, driveShareRefused } from './share';
import { driveAxis, driveAxisGlide, driveCurve, driveScaleSwitch } from './exceedance';
import {
  coarsenClock, driveBracketsCoarse, driveBracketsFine, driveSidesCarryTime, driveSums,
  driveTint, openEveryBranch,
} from './ramp';
import {
  drivePinAnchor, drivePinGrid, drivePinOutline, drivePinPick, drivePinPool,
  MILLISECONDS_PICK_HOVER_LOADED,
} from './pins';
import { driveRings, driveRingsTimed } from './rings';
import {
  driveAllowance, driveKinds, driveMoving, driveSceneryBound, driveSceneryEvery, driveSceneryPicked,
} from './scenery';
import { driveGround } from './ground';
import { driveBufferCovered } from './buffer';
import { driveAntialias, driveBlankRefused } from './canvas';
import { driveContextPaths } from './context';
import {
  driveBuiltStill, driveCopiesStill, driveFrameWork, driveHiddenSkipped, driveLoopRuns,
  driveStanceReadOnce, watchFrames,
} from './frame';
import { driveHostSave, driveHostStyled } from './host';
import { driveKeysKept, driveSampled, standInHost, standInSampler } from './sampler';
import { driveVeilCovers } from './veil';
import { driveViewSection } from './view';
import { driveLoadTimed, driveOpened, markOpening } from './waited';
import { advance, hastenTransitions, simulateClock, waitUntil } from './clock';
import { driveCounted } from './counted';
import { driveMeasure } from './measure';
import { driveWords } from './words';
import { driveAlike, PictureMissing, SYSTEMS } from './alike';
import { comparePictures } from './pictures';

declare global {
  interface Window {
    /** Whether page's context multisamples; see `src/browser/gl.ts`. */
    should_antialias?: boolean;
  }
}

/** Simulated span tree stands open for before curve and rows are read: five of its ticks. */
const MILLISECONDS_TREE_TICKS = 1000;

/** Viewport every check below is written against. */
const SIZE_VIEW = { width: 1200, height: 900 };

/** Phone that page is read on under host's style, where drawer lies along bottom. */
const SIZE_PHONE = { width: 390, height: 844 };

/** Assembled page, as `tools/build.nim web` writes it. */
const PATH_PAGE = join(__dirname, '..', '..', 'build', 'pga_visualiser.html');
/** Page whose every word is longer than catalogue holds it, as `stretched` writes it. */
const PATH_PAGE_STRETCHED = join(__dirname, '..', '..', 'build', 'pga_visualiser_stretched.html');
/** Directory that page and window log one script of states into, in one of its own for each scale
 *  of screen; see `alike.ts`.
 */
const DIRECTORY_ALIKE = join(__dirname, '..', 'alike');
/** Argument that bends letters to pixels as hard as any Linux system does.
 *
 *  So page's own ask for plain ones is what holds them, in every check here and in comparison
 *    of page and window (`alike.ts`): without it, each width is rounded to whole pixel.
 */
const ARGUMENT_HINTING = '--font-render-hinting=full';
/** Draw scene on browser's own driver, which needs no display. */
const ARGUMENTS_DRIVER_OWN = ['--use-gl=swiftshader', '--enable-unsafe-swiftshader'];
/** Draw scene on driver of machine, as window does, and everything else by processor.
 *
 *  Browser's own driver rounds corners of each triangle to sixteenth of pixel and that of machine
 *    does not, so two pictures of one scene part along each edge. On one driver they are equal.
 *  Rings and boxes stay with processor, whose rules window follows; graphics card has others.
 *  View is one tile too, wider than any size walked: processor otherwise draws tiles of 256 pixels,
 *    and cuts long outline at edge of each, up to quarter of pixel off its place.
 *  Cost: driver of machine needs display, so this walk alone runs under one.
 */
const ARGUMENTS_DRIVER_SHARED = [
  '--use-gl=angle', '--use-angle=gl', '--ignore-gpu-blocklist', '--disable-gpu-rasterization',
  '--disable-accelerated-2d-canvas', '--default-tile-width=4096', '--default-tile-height=4096',
];
/** Let browser begin its next frame as soon as last one is done.
 *
 *  Each simulated frame waits for one of browser's own (`clock.ts`), which otherwise comes 60 times
 *    in second and no sooner.
 *  For simulated clock alone: page on real clock is then not one that person meets.
 */
const ARGUMENT_UNPACED = '--disable-frame-rate-limit';
/** Settings of fonts for walk of page: those of machine, then edges of letters coloured.
 *
 *  Screen of coarse pixels often asks for that, and window never colours one. Page keeps its
 *    letters plain by grounds that are not opaque (`shell.html`), and picture of each state holds
 *    that where browser would colour them otherwise. Machine that asks for plain ones hid it.
 */
const FONTS_COLOURED = `<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <include ignore_missing="yes">/etc/fonts/fonts.conf</include>
  <match target="pattern">
    <edit name="antialias" mode="assign"><bool>true</bool></edit>
    <edit name="rgba" mode="assign"><const>rgb</const></edit>
    <edit name="lcdfilter" mode="assign"><const>lcddefault</const></edit>
  </match>
</fontconfig>
`;
/** Address served page stands at; route answers it, and no server stands behind it. */
const URL_SERVED = 'http://visualiser.test/';

/** Chromium to drive, in order of what pins each candidate.
 *
 *  `PGA_CHROMIUM` names one outright and stays first, since that is what override is for;
 *  nothing outside this project sets it. Failing that, Playwright's own build is what
 *  `package-lock.json` pins -- lock fixes `@playwright/test`, version fixes browser
 *  revision -- so this machine and runner drive one binary rather than two. Last is
 *  `chromium` on `PATH`, which on Ubuntu 24.04 carries no version of its own, and is here
 *  for machine that cannot fetch Playwright's.
 *  Undefined lets Playwright resolve its own, which is what `launch` does given no path.
 *  `tools/build.nim drive` fetches that build before running this, so reaching `PATH` at
 *  all means fetch was skipped or refused.
 */
function chromiumChosen(): string | undefined {
  const named = process.env['PGA_CHROMIUM'];
  if (named !== undefined && named.length > 0) return named;
  if (existsSync(chromium.executablePath())) return undefined;
  return chromiumOnPath();
}

/** First executable `chromium` on `PATH`, or undefined where none is. */
function chromiumOnPath(): string | undefined {
  for (const directory of (process.env['PATH'] ?? '').split(delimiter)) {
    for (const name of ['chromium', 'chromium-browser']) {
      const candidate = join(directory, name);
      // Executable bit rather than existence: directory of that name is not browser, and
      //   `command -v` tests same thing.
      try {
        accessSync(candidate, constants.X_OK);
        return candidate;
      } catch {
        continue;
      }
    }
  }
  return undefined;
}

/** Wait until page's own scene stands, not for fixed time.
 *
 *  Build carries whole compiled module inline, and how long that takes to run is machine's
 *  business rather than check's.
 *  Page that raised as it loaded fails at once, with what it raised.
 *    Its script stopped there, so no scene stands, and wait would end on frame bound instead.
 *    Shader that fails to compile throws so, and its message names shader.
 */
async function waitScene(page: Page, errors: readonly string[]): Promise<void> {
  if (errors.length > 0) {
    throw new Error(`Page must load without error; got \`${errors.join(' | ')}\`.`);
  }
  await waitUntil(page, () => typeof nimSceneCount === 'function' && nimSceneCount() > 0, null);
}

/** Drive every correctness check, on page whose time moves only when check moves it.
 *
 *  Verdicts here are same on every machine: slow one takes longer to reach them. Page's own
 *  timing readouts all read zero on this clock, so checks of them run in `driveMeasured`.
 */
async function driveSimulated(browser: Browser): Promise<void> {
  const page = await browser.newPage({ viewport: SIZE_VIEW, hasTouch: true });
  const errors_page: string[] = [];
  page.on('pageerror', (error) => errors_page.push(error.message));

  await simulateClock(page);
  // Draw without multisampling, set before page's script asks for its context: no verdict here
  //   reads edge's sample, so its GPU work buys nothing; `PROVENANCE.md` gives measured pair.
  //   Reader's page and real-clock page below keep it, and `driveAntialias` reads both.
  await page.addInitScript(() => { window.should_antialias = false; });
  // Host's lookup of canvases, read after input below; off host, each press finds canvas.
  await standInSampler(page);
  await page.goto(`file://${PATH_PAGE}`);
  await waitScene(page, errors_page);
  // Two fingers go through Chrome's own protocol, and so does style engine's timeline, so
  //   channel opens once here.
  const devtools = await openTouch(page);
  await hastenTransitions(devtools);
  await focusCanvas(page);
  // Counts and flags each frame carries, for growth and rim checks; times on this page read zero.
  await watchFrames(page);

  // Stylesheet first, before anything reads what it drew: declaration browser dropped is
  //   layout nobody wrote, and every check below is against page it styled.
  await driveStyleDeclared(page);
  await driveSurfacesFilled(page);

  // Reader every pixel check leans on, checked before any of them lean on it.
  await driveBlankRefused(page);
  await driveAntialias(page, false);
  // Ids every finger check below wears, checked before any finger goes down here.
  await driveTouchIds(browser);
  await driveTapHovers(browser, `file://${PATH_PAGE}`);
  await driveInput(page, devtools);
  // Beside last of them, and its opposite: what *is* said goes away again by itself.
  await driveMessageGoes(page);
  await driveSampled(page, { as_host: false });

  await driveApply(page);
  await drivePickOrbit(page);
  await drivePointerPick(page);
  await drivePlanePick(page);
  await drivePlaneLifted(page);
  await driveLabelGlide(page);
  await driveLabelWorn(page);
  await driveBackdropPlane(page, SIZE_VIEW.width, SIZE_VIEW.height);
  await drivePointFills(page);
  await drivePanWhileSelected(page, devtools);
  await driveStretch(page);
  await driveGroupTurnedAtOnce(page, devtools);
  await driveUndo(page);
  await driveReachable(page);
  await driveViewSection(page);

  await driveHoverDuringGesture(page, SIZE_VIEW.width, SIZE_VIEW.height);
  await driveHoverFollowsMouse(page);
  await driveHelp(page, SIZE_VIEW.width, SIZE_VIEW.height);
  // Sweeps viewport and puts it back; kept beside other chrome checks rather than among
  //   drawer's, since what it reads is row above drawer and not drawer itself.
  await driveChipRowFits(page);
  // After help, so tab strip exists to be asked which font face it is drawn in.
  await driveTypeRoles(page);
  await driveTypeDrawn(page);
  await driveTypeLigatures(page);
  await driveTypeDecoded(page);
  // After role checks, with help open, so its tab strip stands to be read; `koch drive` judges
  //   what this reads, once whole drive passes.
  await readFontFaces(page, basename(PATH_PAGE, '.html'), true);
  await driveShadedFromAbove(page);
  await driveVeilCovers(page);
  await driveOutlineShapedOnce(page);
  await driveComet(page);
  // Before ground, which clears selection and sends camera home again, so no check after it
  //   inherits drag this one makes.
  await driveStanceReadOnce(page, SIZE_VIEW.width);
  await driveGround(page);
  await driveLoopRuns(page);
  // Curve, rows and rings below are what tree shows, so tree is open while they are read, and
  //   long enough for its tick to have asked curve and rows of it at least once.
  await openEveryBranch(page);
  await advance(page, MILLISECONDS_TREE_TICKS);
  await driveCurve(page);
  await driveAxis(page);
  await driveAxisGlide(page);
  await driveScaleSwitch(page);
  await driveRings(page);
  driveAllowance();
  await driveSceneryEvery(page);
  await drivePinPool(page);

  await driveCreep(page, devtools);
  await drivePlaneBuilt(page, devtools);
  await driveRuler(page);
  await driveTurnScale(page, 'in the opening scene');
  await driveSceneBuilt(page);
  await driveDrawerCost(page);
  // Key and menu checks, and acts both front-ends share, last on opening scene: demo below
  //   replaces it.
  await driveKeysChorded(page);
  await driveEscape(page);
  await driveEscapeField(page);
  await driveMenuHung(page);
  await driveMenuHungCopies(page);
  await driveMoreAtPointer(page);
  await driveNamePicks(page);
  await drivePicksKept(page);
  await drivePreviewFollows(page);
  await drivePickHidden(page);
  await driveHoverLeaves(page);
  await driveMenuStands(page);
  await driveSceneEmpty(page);
  await driveAddUnderDiagnostics(page);
  await driveBulkUndo(page);
  await driveFieldsHeld(page);
  await driveHoverWhileMoving(page);

  // Demo runs last, and under load: it builds thousands of objects, and every check above is
  //   written against opening scene's own weight.
  await driveDemo(page, await objectsDefault(page));
  await driveDemoAfresh(page, await objectsDefault(page));
  // Under default size, where arena has room: largest size below fills it to capacity.
  await driveApplyNamed(page);
  const objects_largest = await objectsLargest(page);
  await loadDemo(page, objects_largest);
  // First, while demo stands as loaded and nothing in it moves.
  await driveCopiesStill(page, objects_largest);
  await driveBuiltStill(page, objects_largest);
  await driveCulling(page);
  await driveTurnScale(page, 'among the objects of the largest demo');
  // Beside cull, under largest demo, where objects stand at every edge of frame.
  await driveCullHeld(page, devtools);
  await driveOccluded(page);
  await driveFarSky(page);
  await driveDiscUnderfoot(page);
  await driveLineCrossing(page, SIZE_VIEW.width, SIZE_VIEW.height);
  await driveLabelHeldInView(page);
  await driveLabelFirstFrame(page);
  await driveFrameLabelCorner(page);
  await driveZoomLoaded(page);
  await driveFarOrbit(page);
  await driveFarPick(page);
  // After far orbit and far pick, which each send camera home: every state below is counted
  //   against largest demo.
  await driveClassifiedOnce(page);
  await driveUndoDrawn(page);
  await driveFullRefused(page, errors_page);
  await driveObjectsList(page, objects_largest);
  await driveHeaderPinned(page);
  await driveHeaderBanded(page);
  await driveHeaderStyled(page);
  // After heading checks, since it shuts section and opens it again and scrolls list to
  //   either end: one above reads shape heading wears where it stands.
  await driveListWindowed(page);
  await driveEditFromMenu(page);
  await driveListSearched(page);
  await driveListTabbed(page);
  await driveReconcile(page);
  await driveTickWrites(page);
  await driveTickCadence(page);
  await driveSlowPassLate(page);
  await drivePerFrame(page);

  // Page erroring at all is failure, whatever every check above said.
  report('the page raised no error', errors_page.length === 0, errors_page.join(' | '));
  await page.close();
}

/** Drive checks of view's input that both pages run: keys, wheel, mouse drags and fingers.
 *    Host's page takes input on layer, so it runs them again, through same real events.
 */
async function driveInput(page: Page, devtools: CDPSession): Promise<void> {
  await driveKeys(page);
  await driveWheel(page);
  await drivePan(page);
  await driveLook(page);
  await driveAim(page, SIZE_VIEW.width, SIZE_VIEW.height);

  // Fingers, one and two at once, through Chrome's own protocol.
  await drivePinch(page, devtools);
  await driveFingerTurntable(page, devtools);
  await driveTouchSelect(page, devtools);
  await driveFingerBesideMouse(page, devtools);
  await driveTwoFingerPan(page, devtools);
  await driveTouchConstruct(page, devtools);
  await driveCrowd(page, devtools);
  await drivePausedDrag(page, devtools);
  await driveEmptyRelease(page, SIZE_VIEW.width, SIZE_VIEW.height);
}


/** Drive view's input again on page that stands on Claude's artifact host, on simulated clock.
 *    There page takes input on layer over canvas, and host's sampler must find no canvas.
 *    Checks `driveInput` names, then mouse pick, hover and menu, under their own prefix.
 */
async function driveHosted(browser: Browser): Promise<void> {
  const page = await browser.newPage({ viewport: SIZE_VIEW, hasTouch: true });
  const errors_page: string[] = [];
  page.on('pageerror', (error) => errors_page.push(error.message));

  // Load page as host serves it, with host's lookup standing in, on simulated clock.
  await simulateClock(page);
  await page.addInitScript(() => { window.should_antialias = false; });
  await standInHost(page);
  await standInSampler(page);
  await page.goto(`file://${PATH_PAGE}`);
  await waitScene(page, errors_page);
  const devtools = await openTouch(page);
  await hastenTransitions(devtools);
  await focusCanvas(page);
  await watchFrames(page);

  // Picture drawn first, as on plain page, so frustum's reach reads drawn objects.
  await reportUnder('on the Claude host: ', async () => {
    await driveBlankRefused(page);
    await driveInput(page, devtools);
    await drivePointerPick(page);
    await driveHoverFollowsMouse(page);
    await driveMenuHung(page);
  });
  await driveSampled(page, { as_host: true });
  await driveKeysKept(page, SIZE_VIEW.width / 2, SIZE_VIEW.height / 2);

  // Hold that hosted page raised no error, whatever each check above said.
  report('the hosted page raised no error', errors_page.length === 0, errors_page.join(' | '));
  await page.close();
}


/** Drive speed checks, and checks of page's own timing readouts, on real clock.
 *
 *  Speed check is only kind that may read real clock, and its bound is upper limit runner and
 *  delegate meet with measured margin; see `PROVENANCE.md`. Readout checks need real clock to
 *  read anything, and sample fixed count of frames, so their verdict does not move with speed.
 */
async function driveMeasured(browser: Browser): Promise<void> {
  const page = await browser.newPage({ viewport: SIZE_VIEW, hasTouch: true });
  const errors_page: string[] = [];
  page.on('pageerror', (error) => errors_page.push(error.message));

  await markOpening(page);
  await page.goto(`file://${PATH_PAGE}`);
  await waitScene(page, errors_page);
  await focusCanvas(page);
  // Multisampled as reader's page is, so every bound below times what reader runs.
  await driveAntialias(page, true);

  await driveOpened(page);
  await driveFrameWork(page);
  await driveShareRefused(page);
  await driveCrossingsCounted(page);
  await drivePhaseSums(page);
  await driveTree(page);
  await driveTint(page);
  await driveSums(page);
  await driveBracketsFine(page);
  await driveHeapUnit(page);
  await driveVertices(page);
  await driveHiddenSkipped(page);
  await driveRingsTimed(page);
  await driveKinds(page);
  await driveSceneryBound(page);
  await driveSceneryPicked(page);
  await driveMoving(page, SIZE_VIEW.width);
  await drivePinPick(page);
  await drivePinAnchor(page);
  await drivePinOutline(page);
  await drivePinGrid(page);
  // Loads smallest demo, so it comes after every check of opening scene.
  await driveActs(page);

  const objects_largest = await objectsLargest(page);
  await driveLoadTimed(page, objects_largest);
  await loadDemo(page, objects_largest);
  await driveTimelineCost(page, objects_largest);
  await drivePlacingCost(page, objects_largest);
  await drivePinPickLoaded(page, MILLISECONDS_PICK_HOVER_LOADED);
  await driveLoadedAccounting(page);
  // Last: its frames turn camera, which checks above read as framed.
  await driveSidesCarryTime(page);

  report(
    'the measured page raised no error', errors_page.length === 0, errors_page.join(' | '),
  );
  await page.close();
}

/** Drive PGA share on page served as browser's profiler needs, on real clock.
 *
 *  Page of its own: profiler runs only where page's own response carries
 *  `Document-Policy: js-profiling`, which no page opened from file has. Route serves built
 *  page so, at address no server stands behind.
 */
async function driveServed(browser: Browser): Promise<void> {
  const page = await browser.newPage({ viewport: SIZE_VIEW, hasTouch: true });
  const errors_page: string[] = [];
  page.on('pageerror', (error) => errors_page.push(error.message));
  const html = readFileSync(PATH_PAGE);
  await page.route(URL_SERVED, (route) => route.fulfill({
    status: 200, contentType: 'text/html',
    headers: { 'Document-Policy': 'js-profiling' }, body: html,
  }));
  await page.goto(URL_SERVED);
  await waitScene(page, errors_page);
  await driveShareAgrees(page);
  report('the served page raised no error', errors_page.length === 0, errors_page.join(' | '));
  await page.close();
}

/** Drive brackets and phase sums of breakdown under clock that steps 1 ms, as Firefox's does.
 *
 *  Page of its own, since clock is cut before page's scripts run, and page reads its step once.
 */
async function driveCoarse(browser: Browser): Promise<void> {
  const page = await browser.newPage({ viewport: SIZE_VIEW, hasTouch: true });
  const errors_page: string[] = [];
  page.on('pageerror', (error) => errors_page.push(error.message));
  await coarsenClock(page);
  await page.goto(`file://${PATH_PAGE}`);
  await waitScene(page, errors_page);
  await driveBracketsCoarse(page);
  await drivePhaseSumsCoarse(page);
  await page.close();
}

/** Parts of page's drive, which run one after other, or each alone where it is named.
 *
 *  Correctness checks run on simulated clock or wait in frames, so all but last can share machine
 *    with any other program. Last one reads real clock, so nothing may run beside it.
 *  `tools/build.nim` reads their names here, so new part runs without word there.
 */
const PARTS_DRIVE = ['simulated', 'beside', 'timed'] as const;

/** Drive one part of page's checks, in browsers of its own. */
async function drivePart(
  part: typeof PARTS_DRIVE[number], options: LaunchOptions & { args: string[] },
): Promise<void> {
  const url = `file://${PATH_PAGE}`;
  // Page on real clock takes browser paced as person's is, and page on simulated one does not.
  const browser_paced = await chromium.launch(options);
  const browser = await chromium.launch({
    ...options, args: [...options.args, ARGUMENT_UNPACED],
  });
  if (part === 'simulated') {
    await driveSimulated(browser);
    // Last, so control page is read once page itself was.
    await writeFontFaces(browser_paced);
  } else if (part === 'beside') {
    await driveHosted(browser);
    // Blank page of its own, since comparison panel's measure reads its arguments alone.
    await driveMeasure(browser_paced);
    // Page of its own, since host it stands in has to be there before page's script runs.
    await driveHostSave(browser, url, SIZE_VIEW);
    for (const size of [SIZE_VIEW, SIZE_PHONE]) await driveHostStyled(browser, url, size);
    // Pages of their own, since what each browser refuses has to stand before page's script runs.
    await driveContextPaths(browser, url, SIZE_VIEW);
    // Pages of their own, at sizes of their own.
    await driveWords(browser, url, SIZE_VIEW, `file://${PATH_PAGE_STRETCHED}`);
    // Page of its own too, since limit it runs under has to be there before page's script runs.
    await driveBufferCovered(browser, url);
    await drivePlotsSharp(browser, url);
    // Browser of its own, since engine flags it counts under are whole process's.
    await driveCounted(options, url, SIZE_VIEW);
  } else {
    await driveMeasured(browser_paced);
    await driveServed(browser_paced);
    await driveCoarse(browser_paced);
  }
  await browser.close();
  await browser_paced.close();
}

async function main(): Promise<void> {
  const executable = chromiumChosen();
  const [subcommand, name = '', scale = '1', host = 'linux'] = process.argv.slice(2);
  const system = SYSTEMS.get(host);
  if (system === undefined) throw new Error(`Walk has no system \`${host}\`.`);
  const is_alike = subcommand === 'alike';
  const directory = join(DIRECTORY_ALIKE, name);
  const path_fonts = join(directory, 'fonts.conf');
  if (is_alike) writeFileSync(path_fonts, FONTS_COLOURED);
  const options = {
    ...(is_alike ? { env: { ...process.env, FONTCONFIG_FILE: path_fonts } } : {}),
    ...(executable === undefined ? {} : { executablePath: executable }),
    args: [
      ...(is_alike ? ARGUMENTS_DRIVER_SHARED : ARGUMENTS_DRIVER_OWN),
      '--no-sandbox', ARGUMENT_HINTING,
      // Give screen size of window: browser lays list that `select` opens out over whole screen.
      ...(is_alike ? [
        ...system.switches, `--force-device-scale-factor=${scale}`,
        `--screen-info={${SIZE_VIEW.width * Number(scale)}x${SIZE_VIEW.height * Number(scale)}}`,
      ] : []),
    ],
    // Leave bars that scroll in view, as reader has them: Playwright hides them by default.
    ignoreDefaultArgs: ['--hide-scrollbars'],
  };
  // Person who works on look of either front end asks for walk alone.
  //   Window has to walk its script before pictures of both can be compared.
  if (is_alike || subcommand === 'pictures') {
    const launch = (): Promise<Browser> => chromium.launch({
      ...options, args: [...options.args, ARGUMENT_UNPACED],
    });
    const walk = async (): Promise<void> =>
      driveAlike(await launch(), `file://${PATH_PAGE}`, directory, system);
    if (is_alike) {
      // Walk whole script again in new browser, once, where first one stopped to give pictures.
      await walk().catch(async (refusal: unknown) => {
        if (!(refusal instanceof PictureMissing)) throw refusal;
        console.log(`Walk begins again in new browser: ${refusal.message}.`);
        await walk();
      });
    } else await comparePictures(await launch(), directory, scale);
    process.exit(countFailed() === 0 ? 0 : 1);
  }

  const parts = PARTS_DRIVE.filter((part) => subcommand === undefined || subcommand === part);
  if (parts.length === 0) throw new Error(`Drive has no part \`${subcommand}\`.`);
  for (const part of parts) await drivePart(part, options);
  console.log(`\n${countRun() - countFailed()} of ${countRun()} checks passed.`);
  process.exit(countFailed() === 0 ? 0 : 1);
}

void main();

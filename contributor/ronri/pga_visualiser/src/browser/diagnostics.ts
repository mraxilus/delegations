// Diagnostics section, its canvases and curves; not Nim because these reach browser APIs Nim's JS
//   backend does not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Diagnostics: browser-appropriate stand-ins for desktop build's own     */
/* arena/frame-time section -- see `bridge.nim`'s own doc comment   */
/* for why numbers differ in kind. Drawer states none of this:            */
/* reader opening diagnostics section wants numbers, not essay.             */
/* ---------------------------------------------------------------------- */

// Least workable frame rate, from `timings.RATE_FRAME_LEAST`, which desktop reads too.
const RATE_FRAME_LEAST = nimRateFrameLeast();
// Frames sparkline keeps, from `timings.FRAMES_HISTORY`, which desktop's plot keeps too.
const FRAMES_HISTORY = nimFramesHistory();
// Fastest reference line, from `timings.RATE_FRAME_FAST`: frame twice as fast as floor.
const RATE_FRAME_FAST = nimRateFrameFast();
let time_frame_last = performance.now();
const sparkline = elementById<HTMLCanvasElement>('sparkline');
const context_sparkline_found = sparkline.getContext('2d');
if (context_sparkline_found === null) throw new Error('Sparkline canvas has no context.');
const context_sparkline: CanvasRenderingContext2D = context_sparkline_found;
const size_sparkline = sizeObserved(sparkline, () => askSlowPass('sparkline'));
const diagnostic_frame_time = elementById('diagnostic-frametime');
const diagnostic_vertices = elementById('diagnostic-vertices');
const diagnostic_slowest = elementById('diagnostic-slowest');
const diagnostic_slowest_split = elementById('diagnostic-slowest-split');
const diagnostic_heap = elementById('diagnostic-heap');
const diagnostic_pool = elementById('diagnostic-pool');
// Why brackets hold mean rather than median, shown where clock steps too far for one.
const note_clock_coarse = elementById('diagnostic-clock-coarse');
const grid_pool = elementById<HTMLCanvasElement>('pool-grid');
grid_pool.title = nimWording(Wording.TipDiagnosticsPool);
sparkline.title = nimWording(Wording.TipDiagnosticsFrames);
const context_pool = grid_pool === null ? null : grid_pool.getContext('2d');
// Scene revision grid was last drawn at; -1 until it has been drawn once. Grid
//   is picture of which handles are occupied and in what ink, so it changes exactly when
//   scene does -- see `scene.revision`. Its own
//   geometry joins key because canvas cleared by resize has to be redrawn whatever
//   scene did, and because section opens onto canvas that had no size at all.
let revision_pool_last = -1;
let ratio_pool_last = 0;
// Redraw owed for canvas's own reasons: resized, or never drawn.
//   Set by observer below, which fires once when it starts watching -- what makes first
//   draw happen.
let is_pool_stale = true;
// What last draw actually chose, for check to read rather than re-derive.
//   derivation is thing being checked, so test that repeated it would agree with
//   itself no matter what reached canvas.
let geometry_pool_drawn = { cell: 0, gap: 0, columns: 0, rows: 0, height: 0 };
// **One square per handle, wrapped**, at largest size that keeps whole grid inside.
//   block rather than page. Cell cannot be constant: at 1,024 handles six pixels with
//   gap is 53 columns of 20 rows and 139px tall, and at 10,080 same cell is 191 rows
//   and over 1,300px -- which is not grid reader scans, it is scroll. So size is
//   chosen against capacity and measured width, largest first, and gap goes
//   before cell does: below four pixels one-pixel gap is half strip.
//   At 10,080 handles in 371px drawer this lands on 2px cells, 185 columns by 55 rows and
//   110px tall -- density map rather than set of squares, which is honest reading at
//   ten thousand.
const CELLS_POOL: Array<[number, number]> = [[6, 1], [5, 1], [4, 1], [3, 0], [2, 0], [1, 0]];
const HEIGHT_POOL_MAX = 150;
// CSS colour per packed triple, so palette that cycles is converted dozen times.
//   rather than thousand. Cleared with nothing: palette is fixed, so it converges.
const css_pool = new Map();
// Width last draw laid grid out for; `NaN` before first, equal to nothing.
let width_pool_drawn = NaN;
// Watched in its own box rather than window's:
//   drawer is fixed-width column on wide screen and full-width sheet on narrow one, and
//   either can change without window doing so. Width alone: draw sets canvas's own
//   height, and observer answering that with second identical draw was 4 ms for nobody.
const size_pool = sizeObserved(grid_pool, () => {
  if (size_pool.width !== width_pool_drawn) is_pool_stale = true;
});

/** Read one row of times off tally that bridge holds, in ms; NaN where it holds none. */
interface ReaderRow {
  /** Give mean over this many newest frames, which reader watches while changing something. */
  readonly recent: (frames: number) => number;
  /** Give settled figure over every frame kept, which one slow frame does not move. */
  readonly settled: () => number;
}

/** Read row of one stage, with what stages inside it hold, or without. */
function readerOfStage(stage: StageFrame, as_own = false): ReaderRow {
  return {
    recent: (frames) => nimStageMean(stage, frames, as_own),
    settled: () => nimStageSettled(stage, as_own),
  };
}

/** Read row of one side of algebra boundary. */
function readerOfSide(side: SideFrame): ReaderRow {
  return {
    recent: (frames) => nimSideMean(side, frames), settled: () => nimSideSettled(side),
  };
}

// Every row of breakdown, by name its element's id carries after `diagnostic-`, and what reads it.
//   Curator's tallier times each stage, behind bridge (`timings.Stage`), so no ring stands here.
//   Each row shows short mean beside settled figure: single frame flickers too fast to read, and
//     settled figure is what reader means by "how long does this step take".
const ROWS_DIAGNOSTIC: Record<string, ReaderRow> = {
  build: readerOfStage(StageFrame.Build),
  camera: readerOfStage(StageFrame.Camera),
  place: readerOfStage(StageFrame.Place),
  furniture: readerOfStage(StageFrame.Furniture),
  grid: readerOfStage(StageFrame.Grid),
  axes: readerOfStage(StageFrame.Axes),
  scene: readerOfStage(StageFrame.Scene),
  points: readerOfStage(StageFrame.Points),
  lines: readerOfStage(StageFrame.Lines),
  planes: readerOfStage(StageFrame.Planes),
  sky: readerOfStage(StageFrame.Sky),
  preview: readerOfStage(StageFrame.Preview),
  selected: readerOfStage(StageFrame.Selected),
  matrix: readerOfStage(StageFrame.Matrix),
  flatten: readerOfStage(StageFrame.Flatten),
  // What build takes and no stage inside it holds, shown rather than inferred.
  unaccounted: readerOfStage(StageFrame.Build, true),
  // Second cut, not stages: these re-divide very milliseconds above them.
  placing: readerOfSide(SideFrame.Placing),
  emitting: readerOfSide(SideFrame.Emitting),
  hover: readerOfStage(StageFrame.Hover),
  upload: readerOfStage(StageFrame.Upload),
  overlay: readerOfStage(StageFrame.Overlay),
  ui: readerOfStage(StageFrame.Ui),
  // Rest of frame, so rows account for all of it: display wait, and browser's own work.
  idle: { recent: (frames) => nimRestMean(frames), settled: () => nimRestSettled() },
  // Third cut: browser's main-thread share of `idle`.
  render: { recent: (frames) => nimBrowserMean(frames), settled: () => nimBrowserSettled() },
};
// Rows that carry count beside their time, and field each count comes in.
//   Time alone cannot tell "one of these is expensive" from "there are many of them",
//   which is whole question reader opens this branch to answer.
const COUNTS_DIAGNOSTIC: Record<string, keyof FrameData> = {
  grid: 'count_grid_segments',
  points: 'count_points', lines: 'count_lines', planes: 'count_planes',
  sky: 'count_sky', preview: 'count_preview', selected: 'count_selected',
};
// Acts of reader that panel times whole, each with element its row's figure stands in.
const ROWS_ACT = ([
  [Act.Load, 'diagnostic-act-load'], [Act.Edit, 'diagnostic-act-edit'],
  [Act.Undo, 'diagnostic-act-undo'], [Act.Save, 'diagnostic-act-save'],
  [Act.List, 'diagnostic-act-list'],
] as const).map(([act, id]) => ({ act, element: elementById(id) }));
elementById('diagnostic-placing-where').textContent = nimSideModules(SideFrame.Placing);
elementById('diagnostic-emitting-where').textContent = nimSideModules(SideFrame.Emitting);
// Every element is keyed by row's name, which `ROWS_DIAGNOSTIC` and `COUNTS_DIAGNOSTIC`
//   supply; maps are open rather than fixed shapes, since that table says which rows exist.
const count_phase: Record<string, number> = {};
let count_points_culled = 0; // Points skipped this frame for lying outside view.
const element_phase: Record<string, HTMLElement | null> = {};
const element_row: Record<string, Element | null> = {};
const element_tally: Record<string, Element | null> = {};
for (const name in ROWS_DIAGNOSTIC) {
  element_phase[name] = elementIfPresent('diagnostic-' + name);
  // Whole row as well as its number, so row can be tinted entire. `closest` rather.
  //   than `parentElement`: leaf's value sits in plain div and parent's in button,
  //   and both carry `.diagnostic-line`.
  const element = element_phase[name] ?? null;
  element_row[name] = element === null ? null : element.closest('.diagnostic-line');
  // And slot beside row's own name where its count goes, on rows that have one.
  //   Written into rather than label being rewritten, so label's words stay in
  //   markup and this file never holds second copy of them to keep in step.
  const row = element_row[name] ?? null;
  element_tally[name] = row === null ? null : row.querySelector('.diagnostic-tally');
}
for (const name in COUNTS_DIAGNOSTIC) count_phase[name] = 0;

// How long reading is averaged over, and how often it is rewritten, from
//   `timings.MILLISECONDS_READING`, which window's rows keep too.
//   Same span governs averaging and refresh, so number shown is number for interval since last
//   one -- not average over one window sampled on cadence of another.
const MILLISECONDS_WINDOW_READING = nimMillisecondsReading();

// Each row's last settled figure, so 200 ms rows can state one without walking every frame kept,
//   which are four seconds of them. Taken again by `recomputeSettled` on slow pass.
const settled_phase_last: Record<string, number> = {};
function settledHeld(name: string, reader: ReaderRow): number {
  // Ask on spot where nothing is held, or what is held says row never ran.
  //   Row coming alive between slow passes would otherwise stay em dash for up to second.
  const held = settled_phase_last[name] ?? NaN;
  if (!Number.isNaN(held)) return held;
  const settled = reader.settled();
  settled_phase_last[name] = settled;
  return settled;
}
// Take every shown row's settled figure again. Rows inside closed node keep theirs:
//   nobody is reading them.
function recomputeSettled() {
  for (const [name, reader] of Object.entries(ROWS_DIAGNOSTIC)) {
    if (isPhaseShown(name)) settled_phase_last[name] = reader.settled();
  }
}
// Show one row as never read, in no colour.
function clearRow(name: string) {
  settled_phase_last[name] = NaN;
  writeText(element_phase[name] ?? null, nimWording(Wording.NameDiagnosticsAbsent));
  writeColour(element_row[name] ?? null, '');
  writeColour(element_phase[name] ?? null, '');
}
// Show each row as never read, as section opens: figures of last opening are none of this one's.
function clearRows() {
  const absent = nimWording(Wording.NameDiagnosticsAbsent);
  for (const name in ROWS_DIAGNOSTIC) clearRow(name);
  writeText(diagnostic_frame_time, absent);
  writeText(diagnostic_vertices, absent);
  writeText(diagnostic_slowest, absent);
  writeText(diagnostic_slowest_split, absent);
}

// Rows that have children, and whether each is open. **Every one starts closed**:
//   reader opens diagnostics section to see whether frame is slow, and goes looking for
//   which step only once it is. Closed node's rows are skipped by `refreshDiagnostics`
//   entirely, so subtotal nobody is reading costs nothing to keep offering.
//   Nesting is read off markup itself rather than declared here second time:
//   tree's shape used to live in both places, agreeing only by care, and row moved
//   in one without other would silently stop hiding -- or stop updating -- with its
//   branch. DOM is one copy now, and this file only asks it questions.
for (const node of document.querySelectorAll('.diagnostic-node')) {
  // Node's *own* parent row, not descendant's: nested branch puts another.
  //   `.diagnostic-parent` inside this one, and `querySelector` would find that one first.
  const header = node.querySelector(':scope > .diagnostic-parent');
  if (header === null) throw new Error('Diagnostic node carries no header.');
  header.addEventListener('click', () => {
    const is_open = node.classList.toggle('open');
    sayOpen(header, is_open);
    // Read revealed rows on spot: while node was shut nobody wrote them, so they hold old figures.
    if (!is_open) return;
    for (const name in ROWS_DIAGNOSTIC) {
      if (node.contains(element_row[name] ?? null)) clearRow(name);
    }
    refreshDiagnostics();
  });
  sayOpen(header, false);
}
function isPhaseShown(name: string) {
  // Walk up: row is shown only where every branch holding it is open. Branch's own.
  //   header row starts walk *above* its node -- header is what reader clicks
  //   to open it, so it stays visible while its node is closed.
  const row = element_row[name] ?? null;
  if (row === null) return false;
  let node = row.closest('.diagnostic-node');
  if (node !== null && row.classList.contains('diagnostic-parent')) {
    node = node.parentElement?.closest('.diagnostic-node') ?? null;
  }
  while (node !== null) {
    if (!node.classList.contains('open')) return false;
    node = node.parentElement?.closest('.diagnostic-node') ?? null;
  }
  return true;
}

// **How often frame runs long, over window long enough to answer that.**
//   sparkline holds four seconds and shows *when*; reader chasing stall that happens
//   once minute needs *how often*, which is distribution rather than trace.
//   Window is every frame time that tally keeps since section opened: 2,048 of them at most,
//     seventeen seconds at least workable rate. That is long enough to hold stall, and short
//     enough that one ages out again rather than flattening chart for minute.
//   Tally summarises them as share at or over each duration, only when curve is drawn.
//   Reference lines, bands, buckets and axis are core's; window reads `exceedance.nim` too.
const MILLISECONDS_BUCKET = nimMillisecondsBucket();
/** Hold share of frames at or over each bucket's own duration, as curve last read them. */
let shares_exceedance: number[] = [];
const exceedance = elementById<HTMLCanvasElement>('exceedance');
exceedance.title = nimWording(Wording.TipDiagnosticsCurve);
const context_exceedance = exceedance === null ? null : exceedance.getContext('2d');
const size_exceedance = sizeObserved(exceedance, () => askSlowPass('curve'));
const diagnostic_exceedance = elementById('diagnostic-exceedance');
const label_exceedance_axis = elementById('diagnostic-exceedance-axis');
// Vertical axis's own switch, wired here rather than beside header's chips because.
//   it reads chart it belongs to. Linear by default: chart exists to say what share
//   of session ran at each speed, and proportion reads as proportion on linear
//   axis. Log answers narrower question -- how bad slowest one percent is, which
//   linear squeezes flat against ceiling -- so it is offered rather than assumed.
const toggle_exceedance_log = elementIfPresent('toggle-exceedance-log');
let is_exceedance_log = false;
if (toggle_exceedance_log !== null) {
  toggle_exceedance_log.addEventListener('click', (e) => {
    is_exceedance_log = !is_exceedance_log;
    turnSwitch(e.currentTarget as HTMLElement, is_exceedance_log);
    // Redrawn on spot rather than at diagnostics section's own six-frame cadence:
    //   switch that answers sixth of second late reads as one that did not work.
    drawExceedance();
  });
}

/** Read shares again off tally, and report how many frames they are taken of.
 *
 *  Frame past last bucket's duration counts at or over it too, so 1,300 ms stall stays in curve,
 *    and curve that discarded it would read as calmer than session actually was.
 */
function scanExceedance(): number {
  const shared = nimFrameShares();
  shares_exceedance = shared.shares;
  return shared.count_frames;
}

// What label is haloed against where curve runs through it: drawer's own solid.
//   surface, which is what shows through this canvas, at most of full strength -- enough to
//   part curve around digits, little enough that it reads as ground rather than
//   as box drawn behind them.
const HALO_LABEL_EXCEEDANCE = 'rgba(22, 27, 34, 0.85)';
// Reference lines of curve, fastest first, each named by rate it is; see `LINES_REFERENCE`.
const LINES_REFERENCE = (() => {
  const flat = nimLinesReference();
  const lines: Array<{ label: string; milliseconds: number }> = [];
  for (let at = 0; at < flat.length; at += 3) {
    lines.push({ label: String(flatAt(flat, at)), milliseconds: flatAt(flat, at + 1) });
  }
  return lines;
})();
// Resolved once, like colours below: this is redrawn at frame rate while axis.
//   glides, and each draw was asking layout for same font token.
const FONT_EXCEEDANCE = '9px ' +
  (getComputedStyle(document.documentElement).getPropertyValue('--mono').trim() ||
    'monospace');
const colours_exceedance = (() => {
  const flat = nimColoursSpeed();
  const colours: string[] = [];
  for (let at = 0; at < flat.length; at += 3) colours.push(rgbToCss(flat.slice(at, at + 3)));
  return colours;
})();
// **Which timing rows are expensive, said in colour.** Twenty-odd numbers down drawer,
//   and nothing in them says which one to look at. Each row's colour answers one question
//   -- what fraction of this frame went here -- read continuously off CET-I1.
//   **Denominator is whole frame, idle included, and ramp spans all of it.**
//   row is drawn at fraction it actually occupies, so scale is absolute: tenth of
//   fast frame and tenth of slow one wear same colour, and curve above says
//   which of two session is in. Shares nest correctly, parent's being sum
//   of its children's, and they sum with `idle` to whole ramp.
// **Far end of ramp is whole frame**, so row in map's last colour is frame itself.
//   `ramp.nim` holds ramp and walk along it; see `nimRampAt`.

// Legend bar is ramp **as rows are actually tinted**:
//   across its width sits share, not ramp position, so colours crowd into its left exactly as they
//   do down tree and reader can lay row's colour against it and read share off.
//   Painted by calling same function rows are tinted by, so key that disagreed with tree would have
//   to be bug in one line rather than second declaration left behind.
const STOPS_LEGEND_RAMP = 48;
(() => {
  const bar = elementIfPresent('diagnostic-legend-ramp');
  if (bar === null) return;
  const stops = [];
  for (let i = 0; i <= STOPS_LEGEND_RAMP; i += 1) {
    const share = i / STOPS_LEGEND_RAMP;
    stops.push(`${rampTreeAt(share).label} ${(share * 100).toFixed(1)}%`);
  }
  bar.style.background = `linear-gradient(to right, ${stops.join(', ')})`;
})();

function rampTreeAt(share: number) {
  // Sample ramp at one row's share of frame, as window's own rows are tinted.
  const flat = nimRampAt(share);
  return { label: rgbToCss(flat.slice(0, 3)), value: rgbToCss(flat.slice(3, 6)) };
}
// **Axis follows window, but not at window's own speed.** Fitted frame for.
//   frame it snapped: one slow frame widened it, and moment that frame aged out of
//   window it snapped back, so curve jumped about and two glances second apart could
//   not be compared. Two things fix that without going back to fixed axis.
//   *Wait before anything moves.* Extent that differs from what is drawn starts
//   clock, and only difference that stands for `MILLISECONDS_AXIS_WAIT` moves axis at
//   all -- so window that dips and comes back, which is what ageing spike does, leaves
//   axis exactly where it was rather than travelling out and back.
//   *Then glide, not jump.* Exponential ease toward extent, on time constant
//   rather than step count, so it runs at same speed however often it is drawn.
//   Deadband is proportional: half millisecond matters on 33 ms axis and is noise
//   on 130 ms one.
//   All of it is core's; see `exceedance.Axis`. These hold what it said last.
let milliseconds_axis = 0; // What is drawn; zero until first extent arrives.
// True while axis is still travelling, so frame loop can redraw curve at its.
//   own rate instead of section's five-a-second, which would show glide as steps.
let is_axis_gliding = false;
function axisEased(bucket_last: number) {
  milliseconds_axis = nimEaseAxis(bucket_last, performance.now());
  is_axis_gliding = nimIsAxisGliding();
  return milliseconds_axis;
}

// Axis layer of exceedance curve: rules, reference lines and their labels, cached between draws.
//   Same size as curve's canvas; `drawExceedance` composites it under curve.
const axis_exceedance = document.createElement('canvas');
const context_axis_found = axis_exceedance.getContext('2d');
if (context_axis_found === null) throw new Error('Axis canvas has no context.');
const context_axis_exceedance: CanvasRenderingContext2D = context_axis_found;
let key_axis_exceedance = ''; // Size, extent and mode layer was drawn for; empty before first.

function drawAxisExceedance(
  context: CanvasRenderingContext2D, w: number, h: number, milliseconds_full: number,
  xOf: (milliseconds: number) => number, yOf: (share_below: number) => number,
) {
  fitCanvas(axis_exceedance, context, w, h, exceedance.width);
  context.clearRect(0, 0, w + 1, h + 1);
  context.font = FONT_EXCEEDANCE;
  context.textRendering = 'geometricPrecision'; // As style sheet asks of every other text.
  context.textBaseline = 'top';
  // Recessive rules at heights axis actually resolves, each named except floor.
  //   Linear takes quarter at time up to 100%, which is what curve's own arrival is
  //   read against. Log takes decades instead, up to 99.9% its three decades
  //   actually reach -- ceiling is whole reason to switch to it, so it is last
  //   thing that should go unnamed. **Neither names 0%**: it is where every curve starts,
  //   so label states what shape already says, and at very bottom of canvas
  //   it has nowhere to sit that is not either off plot or on top of label above.
  const labels_rule = nimRulesLabels(is_exceedance_log);
  context.strokeStyle = 'rgba(139, 150, 163, 0.18)';
  context.lineWidth = 1;
  for (const [index, share] of nimRulesCurve(is_exceedance_log).entries()) {
    // Held half-pixel inside canvas at two ends, where line would otherwise.
    //   straddle edge and render at half its weight or not at all.
    const y = Math.min(h - 0.5, Math.max(0.5, Math.round(yOf(share)) + 0.5));
    context.beginPath();
    context.moveTo(0, y);
    context.lineTo(w, y);
    context.stroke();
    const label_rule = labels_rule[index] ?? '';
    if (label_rule === '') continue;
    // Under its own line and at left margin, which rates along top and.
    //   curve's own climb both leave clear.
    context.fillStyle = 'rgba(139, 150, 163, 0.75)';
    context.fillText(label_rule, 2, y + 1);
  }
  // Reference lines themselves, **each named twice**: rate at top of line and.
  //   duration at its foot, so one dashed line answers both "how smooth is that" and "how
  //   long is that" and reader never has to convert between them in their head.
  //   Both sit *over* plot rather than in rows of their own. Rows were tried, and they
  //   do buy clearance -- curve reaches 100% in top right, under slowest line's
  //   label, and 0% in bottom left, under fastest line's duration -- but they cost
  //   22px of drawer that has none to spare, and number reader can find beside its
  //   own line is worth more than guarantee it is never crossed. Labels are drawn
  //   before curve, so where two meet it is curve that reads as continuous.
  //   Drawn only where axis actually reaches them: 15 fps line stays away until window
  //   holds frame that slow. Floor is set so slowest line
  //   axis is guaranteed to reach -- 30 fps -- stands clear of right edge with room
  //   for its own labels; see `exceedance.SHARE_LINE_LEAST`.
  //   **Line gives way where its labels would run into slower line beside it.** Walked
  //   slowest first, so line nearer floor keeps its place. On axis of 90 ms, 240 fps line
  //   stood 17 px from 120's, and its labels covered 120's own line. Curve keeps its
  //   bands either way, since they come from list and not from what is drawn.
  context.setLineDash([2, 3]);
  const widths_label = LINES_REFERENCE.map((line) => Math.max(
    context.measureText(line.label).width,
    context.measureText(line.milliseconds.toFixed(1)).width,
  ));
  const width_rules = Math.max(...labels_rule.map((label) => context.measureText(label).width));
  const places = nimPlaceLines(widths_label, w, milliseconds_full, width_rules);
  for (const [index, line] of LINES_REFERENCE.entries()) {
    if (flatAt(places, 3 * index) === 0) continue;
    const is_label_left = flatAt(places, 3 * index + 1) === 1;
    const x = flatAt(places, 3 * index + 2);
    context.strokeStyle = 'rgba(139, 150, 163, 0.30)';
    context.beginPath();
    context.moveTo(x, 0);
    context.lineTo(x, h);
    context.stroke();
    context.fillStyle = 'rgba(139, 150, 163, 0.75)';
    // Inside line where it would otherwise run off right edge. Both rows take.
    //   same side, so rate and its duration stay in one column whichever way they go.
    context.textAlign = is_label_left ? 'right' : 'left';
    const x_label = x + (is_label_left ? -2 : 2);
    // Haloed against drawer's own surface before being filled. These sit over plot.
    //   and curve crosses fastest ones outright -- duration bisected by stroke
    //   of same weight is unreadable, and this is what buys numbers their place
    //   inside without asking chart for height it does not have.
    const write = (text: string, y: number, baseline: CanvasTextBaseline) => {
      context.textBaseline = baseline;
      context.strokeStyle = HALO_LABEL_EXCEEDANCE;
      context.lineWidth = 3;
      context.setLineDash([]);
      context.strokeText(text, x_label, y);
      context.fillText(text, x_label, y);
      context.lineWidth = 1;
      context.setLineDash([2, 3]);
    };
    write(line.label, 1, 'top');
    write(line.milliseconds.toFixed(1), h - 1, 'bottom');
  }
  context.setLineDash([]);
  context.textAlign = 'left';
  context.textBaseline = 'top';
}

function drawExceedance() {
  if (context_exceedance === null) return;
  // Observer's size, not canvas's own; see `sizeObserved`.
  //   Fallback stands for canvas without layout, as inside shut section; checks drawing
  //   with drawer shut lean on it.
  const w = size_exceedance.width || 300, h = size_exceedance.height || 74;
  fitCanvas(exceedance, context_exceedance, w, h, size_exceedance.width_screen);
  context_exceedance.clearRect(0, 0, w + 1, h + 1); // Last pixel can stand past layout's edge.
  const counted = scanExceedance();
  if (counted === 0) return;

  const [bucket_first, bucket_last] = nimSpanCurve(Array.from(shares_exceedance));
  if (bucket_first === undefined || bucket_last === undefined) return;
  const milliseconds_full = axisEased(bucket_last);
  const xOf = (milliseconds: number) => (milliseconds / milliseconds_full) * w;
  // Proportion **below**, rising: question reader is asking is how much of.
  //   session came in under duration, and curve that answers it climbing left to right
  //   is read without translation.
  //   Linear, where axis is proportion itself; or, on switch, three decades of
  //   distance from top -- share still at or over -- which is only way
  //   slowest one percent is legible at all, since linear squeezes it flat against
  //   ceiling for last third of chart.
  const yOf = (share_below: number) => h - nimHeightAt(share_below, is_exceedance_log) * h;

  // Rules, marks and labels come off cached layer, redrawn only where axis moved.
  //   Some thirty text operations, each haloed, were most of what drawing curve cost, for
  //   axis that changes only while it glides; figures in `PROVENANCE.md`.
  const key_axis = exceedance.width + 'x' + exceedance.height + ' ' + w + 'x' + h + '@' +
    milliseconds_full.toFixed(3) + (is_exceedance_log ? 'L' : 'l');
  if (key_axis !== key_axis_exceedance) {
    key_axis_exceedance = key_axis;
    drawAxisExceedance(context_axis_exceedance, w, h, milliseconds_full, xOf, yOf);
  }
  context_exceedance.save();
  context_exceedance.resetTransform(); // Lay picture down pixel for pixel.
  context_exceedance.drawImage(axis_exceedance, 0, 0);
  context_exceedance.restore();
  context_exceedance.textAlign = 'left';
  context_exceedance.textBaseline = 'top';

  // Curve, in one run per band, each stroked in that band's own colour and each.
  //   starting where last ended so line is continuous across change. Drawn
  //   band by band rather than sampling colour per segment: run is one path and one
  //   stroke, and join at boundary is exact rather than pixel of wrong hue.
  context_exceedance.lineWidth = 1.5;
  let band_open = -1;
  for (let i = bucket_first; i <= bucket_last; i += 1) {
    const milliseconds = i * MILLISECONDS_BUCKET;
    const band = nimSpeedAt(milliseconds);
    // `shares_exceedance[i]` is share at or over this duration, so its complement is.
    //   share below it -- histogram stays exceedance and only drawing turns
    //   over, which is what keeps scan plain suffix sum.
    const point: [number, number] =
      [xOf(milliseconds), yOf(1 - flatAt(shares_exceedance, i))];
    if (band !== band_open) {
      if (band_open >= 0) {
        // Carry run into boundary before closing it, so two runs meet on.
        //   dashed line rather than bucket short of it.
        context_exceedance.lineTo(point[0], point[1]);
        context_exceedance.stroke();
      }
      context_exceedance.beginPath();
      context_exceedance.moveTo(point[0], point[1]);
      context_exceedance.strokeStyle = colours_exceedance[band] ?? '';
      band_open = band;
    } else {
      context_exceedance.lineTo(point[0], point[1]);
    }
  }
  // Last bucket's own upper edge, where share below reaches one: slowest frame.
  //   window holds, standing at 100% and at axis's own end.
  context_exceedance.lineTo(xOf((bucket_last + 1) * MILLISECONDS_BUCKET), yOf(1));
  if (band_open >= 0) context_exceedance.stroke();

  // One number worth stating outright beside curve: what slowest frame in.
  //   hundred took. Reader tuning for smoothness is tuning that, not median.
  const milliseconds_tail = nimTailCurve(Array.from(shares_exceedance));
  writeText(diagnostic_exceedance, nimTailReading(milliseconds_tail, counted));
  // Axis's own extent, said where reader is looking rather than left to be.
  //   inferred from curve that now moves with window.
  writeText(label_exceedance_axis, nimAxisReading(milliseconds_full, is_exceedance_log));
}

// Scale bar's own reading, as map carries one: span of world at its true screen length,
//   with distance it covers written under it. Main instrument now that no ground is ruled:
//   one length and its label, both from bridge.
//   Span and pixels come from `nimRuler`, which reads `camera.rulerFor`, and label from
//   `nimRulerReading`; nothing here re-derives either, so window draws same bar.
const ruler = elementIfPresent('ruler');
const ruler_bar = elementById('ruler-bar');
const ruler_label = elementById('ruler-label');
// Reading bar was last laid out for, so still view formats and writes nothing.
//   Both `NaN` before first tick: equal to nothing, so first comparison always writes.
let span_ruler_written = NaN;
let pixels_ruler_written = NaN;
function refreshRuler() {
  if (ruler === null) return;
  // Observer's size, not canvas's own; see `sizeObserved`.
  const metrics = nimRuler(size_canvas.height);
  const span = flatAt(metrics, 0), pixels = flatAt(metrics, 1);
  if (span === span_ruler_written && pixels === pixels_ruler_written) return;
  const is_span_moved = span !== span_ruler_written;  // Label states span alone.
  span_ruler_written = span;
  pixels_ruler_written = pixels;
  // Nothing measured, so there is nothing to claim.
  if (!(span > 0) || !(pixels > 0)) { ruler.hidden = true; return; }
  ruler.hidden = false;
  ruler_bar.style.width = pixels.toFixed(1) + 'px';
  if (is_span_moved) rewriteText(ruler_label, nimRulerReading(span));
}

// **Write only where value moved.** Every one of these is text node or inline.
//   style browser must re-style and re-lay out afterwards, and measured on full tree
//   only about **10 of 29 rows actually change** -- so two thirds of writes were
//   dirtying layout to set string that was already there. Same rule pool strip
//   and objects list already follow, at grain of single element.
//   `WeakMap` rather than table keyed by row name: row's element can be replaced, and
//   stale entry keyed by name would then suppress first write to its successor.
const text_written = new WeakMap();
const colour_written = new WeakMap<Element, string>();

function writeText(element: HTMLElement | Element | null, value: string) {
  if (element === null || element === undefined) return;
  if (text_written.get(element) === value) return;
  text_written.set(element, value);
  rewriteText(element, value);
}

function writeColour(element: HTMLElement | Element | null, value: string) {
  if (element === null || element === undefined) return;
  if (!(element instanceof HTMLElement)) return;
  if (colour_written.get(element) === value) return;
  colour_written.set(element, value);
  element.style.color = value;
}

// Panel's own collapsible section, read by guard below rather than by class on.
//   drawer: drawer holds several sections and only this one owns these figures.
const section_diagnostics_found =
  document.querySelector('.section[data-section="diagnostics"]');
if (section_diagnostics_found === null) throw new Error('Missing diagnostics section.');
const section_diagnostics: Element = section_diagnostics_found;
// Report whether figures are on screen at all: drawer open, and section open inside it.
function isDiagnosticsShown() {
  return drawer.classList.contains('open') && section_diagnostics.classList.contains('open');
}

// **Figures are redrawn on cadence of window they are averaged over, not on section's.**
//   Rows are 200 ms readings and belong at 200 ms. Sparkline, slowest frame and settled
//   figures hold four seconds, exceedance curve seventeen, and pool grid changes with scene:
//   none can visibly change in fifth of second, and redrawing them at that rate was single
//   most expensive thing page did. Not slower still: second is longest reader will watch
//   curve without deciding it has stopped, and sparkline has to scroll rather than jump.
//   One job per tick rather than three on one: three together made one tick in five
//   cost three to four times its neighbours, spike reader saw once second on
//   `ui refresh`. Jobs run off frame besides -- see `askSlowPass` -- and each is
//   still kept short for idle window it runs in.
//   Every job runs on first tick that has frame to read, so section never opens half drawn.
/** Name job of slow pass. */
type JobSlowPass = 'curve' | 'sparkline' | 'slowest' | 'settled' | 'pool';
const TICKS_DISTRIBUTION = 5; // Five 200 ms ticks is window's own second.
// Tick of rota that asks for each job; pool grid is asked for when scene changes instead.
const TICKS_BY_JOB: Record<Exclude<JobSlowPass, 'pool'>, number> =
  { curve: 0, sparkline: 1, slowest: 2, settled: 3 };
let ticks_diagnostics = 0; // Ticks since section was shown, driving rota above.
let is_diagnostics_shown_last = false; // Whether last tick found section open.

// **Slow pass runs in idle time, off frame.** Tick only asks; `runSlowPass` draws.
//   Curve, sparkline, medians and pool grid are drawn in `requestIdleCallback`, between
//   one frame's callback and next, where page was waiting on display anyway. Its
//   work goes into same frame's `ui` stage, so row still states everything section cost -- on
//   frame's path or off it -- and frame-time row above it is what says whether frame stalled.
//   Latest is one reading window after ask: browser finding no idle time still draws figure
//   within 200 ms rather than never. Each new idle callback gets only what is left of it, and
//   pass reads clock itself: callback that finds too short period is no timeout.
//     Job whose one dear draw outlasts every idle period would wait for ever otherwise.
//   `setTimeout` where idle callbacks are missing: still task of its own, off frame's
//   callback, only without browser's word that frame had slack.
const MILLISECONDS_SLOW_PASS_LATEST = MILLISECONDS_WINDOW_READING;
// Deadline stand-in where engine offers no idle callback: nothing is known about
//   frame's slack, so pass runs as if hurried and jobs decide for themselves.
const DEADLINE_HURRIED: IdleDeadline =
  { didTimeout: true, timeRemaining: () => 0 };
const scheduleIdle: (job: IdleRequestCallback, milliseconds: number) => void =
  typeof requestIdleCallback === 'function'
  ? (job: IdleRequestCallback, milliseconds: number) => {
      requestIdleCallback(job, { timeout: milliseconds });
    }
  : (job: IdleRequestCallback) => { setTimeout(() => job(DEADLINE_HURRIED), 0); };
// Jobs of slow pass, in order pass runs them.
const JOBS_SLOW_PASS: Record<JobSlowPass, () => void> = {
  curve: () => drawExceedance(),
  sparkline: () => drawSparkline(),
  slowest: () => writeSlowest(),
  settled: () => recomputeSettled(),
  pool: () => drawPoolGrid(nimSceneCount(), nimSceneCapacity()),
};
// Jobs owed, each once however many ticks asked before pass ran.
const due_slow_pass: Record<JobSlowPass, boolean> =
  { curve: false, sparkline: false, slowest: false, settled: false, pool: false };
// What each job cost last time, weighed against idle period's remaining time.
//   2 ms before first run: first draws measured 2.6 and 6.1 ms on desktop, so first
//   period is asked for room rather than assumed to have it.
const ms_job_slow_pass: Record<JobSlowPass, number> =
  { curve: 2, sparkline: 2, slowest: 2, settled: 2, pool: 2 };
let is_slow_pass_scheduled = false;
let ms_slow_pass_asked = 0; // When first job that waits was asked for.
/** Ask slow pass for this job, which it runs once in next idle period. */
function askSlowPass(job: JobSlowPass) {
  due_slow_pass[job] = true;
  if (is_slow_pass_scheduled) return;
  is_slow_pass_scheduled = true;
  ms_slow_pass_asked = performance.now();
  scheduleIdle(runSlowPass, MILLISECONDS_SLOW_PASS_LATEST);
}
function runSlowPass(deadline: IdleDeadline) {
  is_slow_pass_scheduled = false;
  nimEnterStage(StageFrame.Ui);
  // Section shut since ask: owed jobs are dropped.
  //   First tick after it is shown again asks for all of them.
  const is_shown = isDiagnosticsShown();
  // Callback without deadline, or past latest time of pass, runs every job:
  //   `setTimeout` fallback has no deadline, and latest time promised figure within window,
  //   whatever frame is doing.
  const ms_left = ms_slow_pass_asked + MILLISECONDS_SLOW_PASS_LATEST - performance.now();
  const is_hurried = deadline === undefined || deadline.didTimeout || ms_left <= 0;
  let is_owed = false;
  for (const name of Object.keys(JOBS_SLOW_PASS) as JobSlowPass[]) {
    if (!due_slow_pass[name]) continue;
    if (!is_shown) { due_slow_pass[name] = false; continue; }
    // Job that would overrun idle period waits for next one:
    //   overrun lands on very frame job was moved off, and browser's own estimate of
    //   period's end is only word there is on when that frame is due.
    if (!is_hurried && deadline.timeRemaining() < ms_job_slow_pass[name]) {
      is_owed = true;
      continue;
    }
    const ms_job = performance.now();
    JOBS_SLOW_PASS[name]();
    ms_job_slow_pass[name] = performance.now() - ms_job;
    due_slow_pass[name] = false;
  }
  nimLeaveStage(StageFrame.Ui);
  if (!is_owed) return;
  is_slow_pass_scheduled = true;
  scheduleIdle(runSlowPass, Math.ceil(ms_left)); // Up, since timeout of 0 is none at all.
}

/** Write slowest frame that tally keeps, split between page and browser; bridge words both lines.
 *
 *  Off frame: building form of one reading took 0.8 ms, on 21 stages.
 */
function writeSlowest() {
  const slowest = nimFrameSlowest();
  if (slowest.time === null) return; // No frame closed yet.
  writeText(diagnostic_slowest, slowest.time);
  writeText(diagnostic_slowest_split, slowest.split);
}

// Draw last four seconds of frame times as one line, scaled to slowest of them.
//   Range floors at least workable rate, as desktop's plot does, so smooth run does not
//   zoom in on noise.
function drawSparkline() {
  // Observer's size, not canvas's own; see `sizeObserved`.
  const w = size_sparkline.width || 300, h = size_sparkline.height || 40;
  fitCanvas(sparkline, context_sparkline, w, h, size_sparkline.width_screen);
  const times = nimFrameTimes();
  let highest = 1000 / RATE_FRAME_LEAST;
  for (const v of times) if (v > highest) highest = v;
  context_sparkline.clearRect(0, 0, w + 1, h + 1);
  context_sparkline.strokeStyle = '#00a7a5';
  context_sparkline.lineWidth = 1.5;
  context_sparkline.beginPath();
  // Newest frame stands at right edge, so line of section just opened grows leftward.
  const at_first = FRAMES_HISTORY - times.length;
  for (let i = 0; i < times.length; i++) {
    const v = flatAt(times, i);
    const x = ((at_first + i) / (FRAMES_HISTORY - 1)) * w;
    const y = h - (Math.min(v, highest) / highest) * h;
    if (i === 0) context_sparkline.moveTo(x, y); else context_sparkline.lineTo(x, y);
  }
  context_sparkline.stroke();
}

// **PGA share: browser's own sampling profiler, run while section is shown.**
//   Each sample is stack of calls; bridge names owner of each function by name JS backend
//   gave it, and pools counts over `share.SECONDS_SHARE`, as desktop's sampler is pooled.
//   Busy samples alone count: sample with no stack is browser waiting or working outside
//   page's script, which no side owns.
//   Profiler exists in Chromium alone, and only on page whose own response carries
//   `Document-Policy: js-profiling`; page opened from file is refused. There rows say why,
//   rather than guess figure.
//   One profiler for each `MILLISECONDS_WINDOW_SHARE`: trace arrives only on `stop`, and
//   new one starts at once, so section keeps sampling. Restart measured at 0.2 to 0.3 ms.
type TraceShare = {
  frames: { name: string }[];
  stacks: { parentId?: number; frameId: number }[];
  samples: { stackId?: number }[];
};
type ProfilerShare = { stop(): Promise<TraceShare> };
type ConstructorProfilerShare =
  new (options: { sampleInterval: number; maxBufferSize: number }) => ProfilerShare;
const ProfilerOffered =
  (globalThis as { Profiler?: ConstructorProfilerShare }).Profiler;
const MILLISECONDS_WINDOW_SHARE = 2000; // Span of one profiler, whose trace is counted at its end.
const MILLISECONDS_SAMPLE_SHARE = 10; // Interval asked of profiler; Chromium gives no finer.
// Room for one window's samples at that interval, with margin for late stop.
const SAMPLES_WINDOW_SHARE = 2 * MILLISECONDS_WINDOW_SHARE / MILLISECONDS_SAMPLE_SHARE;
// Owners `share.Owner` names, rest first; each row below reads one by its ordinal.
const OWNERS_SHARE = 5;
// One row for each side, by its `share.Owner` ordinal: PGA, algebra, boundary, Euclidean.
const rows_share = ([
  [1, 'diagnostic-share-pga', Wording.TipDiagnosticsPga],
  [2, 'diagnostic-share-algebra', Wording.TipDiagnosticsAlgebra],
  [3, 'diagnostic-share-boundary', Wording.TipDiagnosticsBoundary],
  [4, 'diagnostic-share-euclidean', Wording.TipDiagnosticsEuclidean],
] as const).map(([owner, id, tip]) => ({ owner, element: elementById(id), tip }));
for (const row of rows_share) row.element.parentElement!.title = nimWording(row.tip);
// Why page cannot sample, said once in place of four shares, as desktop's panel says it.
const note_share = elementById('diagnostic-share-reason');
let is_shown_rows_share = true; // Whether four shares stand, rather than reason in their place.
let profiler_share: ProfilerShare | null = null; // Profiler sampling now, if any.
let ms_profiler_share_opened = 0; // When it began, on page's clock.
let reason_share: Wording | null = null; // Why page cannot sample, once known.
// Owner of each function name already asked of bridge, as `share.Owner` ordinal.
//   Few hundred names recur in every trace, so each crosses into bridge once.
const owner_by_name_share = new Map<string, number>();

// Count one trace's busy samples by owner, in `share.Owner` order.
//   Stack's owner is owner of its innermost frame that has one, as `share` rules.
function countTraceShare(trace: TraceShare): number[] {
  const owner_frame = trace.frames.map((frame) => {
    let owner = owner_by_name_share.get(frame.name);
    if (owner === undefined) {
      owner = nimShareOwner(frame.name);
      owner_by_name_share.set(frame.name, owner);
    }
    return owner;
  });
  // Stack's owner, filled from its parent's, walked up to first stack already known.
  //   Frame with owner of its own decides; frame with none leaves its caller's.
  const owner_stack = new Int8Array(trace.stacks.length).fill(-1);
  const pending: number[] = [];
  function ownerOfStack(id: number): number {
    let at: number | undefined = id;
    while (at !== undefined && owner_stack[at] === -1) {
      pending.push(at);
      at = trace.stacks[at]?.parentId;
    }
    let owner = at === undefined ? 0 : owner_stack[at] ?? 0;
    while (pending.length > 0) {
      const next = pending.pop()!;
      owner = owner_frame[trace.stacks[next]?.frameId ?? -1] || owner;
      owner_stack[next] = owner;
    }
    return owner;
  }
  const counts = new Array<number>(OWNERS_SHARE).fill(0);
  for (const sample of trace.samples) {
    if (sample.stackId === undefined) continue;
    const owner = ownerOfStack(sample.stackId);
    counts[owner] = (counts[owner] ?? 0) + 1;
  }
  return counts;
}

// Stop profiler sampling now, and count its trace once it arrives.
function closeProfilerShare() {
  if (profiler_share === null) return;
  const closing = profiler_share;
  profiler_share = null;
  void closing.stop().then((trace) => {
    const [rest, pga, algebra, boundary, euclidean] = countTraceShare(trace);
    nimShareAdd(rest ?? 0, pga ?? 0, algebra ?? 0, boundary ?? 0, euclidean ?? 0);
  });
}

// Start profiler, or learn why page cannot: no profiler here, or page not allowed one.
function openProfilerShare() {
  if (ProfilerOffered === undefined) { reason_share = Wording.NoteDiagnosticsShareBrowser; return; }
  try {
    profiler_share = new ProfilerOffered(
      { sampleInterval: MILLISECONDS_SAMPLE_SHARE, maxBufferSize: SAMPLES_WINDOW_SHARE },
    );
    ms_profiler_share_opened = performance.now();
  } catch {
    reason_share = Wording.NoteDiagnosticsSharePolicy;
  }
}

// Show four shares, or reason in their place; DOM is touched on change alone.
function showRowsShare(is_shown: boolean) {
  if (is_shown === is_shown_rows_share) return;
  is_shown_rows_share = is_shown;
  note_share.hidden = is_shown;
  for (const row of rows_share) row.element.parentElement!.hidden = !is_shown;
}

// Keep profiler running while section is shown, turn it each window, and write every row.
function tickShare(is_shown: boolean) {
  if (!is_shown) { closeProfilerShare(); return; }
  if (reason_share === null) {
    if (profiler_share !== null &&
        performance.now() - ms_profiler_share_opened >= MILLISECONDS_WINDOW_SHARE) {
      closeProfilerShare();
    }
    if (profiler_share === null) openProfilerShare();
  }
  if (reason_share !== null) {
    writeText(note_share, nimWording(reason_share));
    showRowsShare(false);
    return;
  }
  showRowsShare(true);
  const pooled = nimSharePooled();
  const busy = pooled.reduce((sum, count) => sum + count, 0);
  for (const row of rows_share) {
    writeText(row.element, busy === 0
      ? nimWording(Wording.NoteDiagnosticsShareWaiting)
      : nimShareReading(100 * (pooled[row.owner] ?? 0) / busy, busy));
  }
}

// **Values crossing algebra boundary: `boundary`'s own tally, open while section is shown.**
//   Bridge drains tally once each frame build and pools it over `share.SECONDS_SHARE`, so each
//   row reads mean for each frame. Counting needs no profiler, so rows stand in every browser.
// One row for each way, by its `boundary.Crossing` ordinal; ordinal 0 counts frames.
const rows_crossing = ([
  [1, 'diagnostic-crossing-to-algebra', Wording.TipDiagnosticsToAlgebra],
  [2, 'diagnostic-crossing-to-euclidean', Wording.TipDiagnosticsToEuclidean],
] as const).map(([way, id, tip]) => ({ way, element: elementById(id), tip }));
for (const row of rows_crossing) row.element.parentElement!.title = nimWording(row.tip);
let is_counting_crossings = false; // Whether bridge's tally is open, as last told.

// Open tally while section is shown and close it after, then write both rows.
function tickCrossings(is_shown: boolean) {
  if (is_shown !== is_counting_crossings) {
    is_counting_crossings = is_shown;
    nimSetCountingCrossings(is_shown);
  }
  if (!is_shown) return;
  const pooled = nimCrossingsPooled();
  const frames = pooled[0] ?? 0;
  for (const row of rows_crossing) {
    writeText(row.element, frames === 0
      ? nimWording(Wording.NoteDiagnosticsCrossingWaiting)
      : nimCrossingReading((pooled[row.way] ?? 0) / frames, frames));
  }
}

function refreshDiagnostics() {
  // **Nothing here is worth millisecond while drawer is shut.** Every figure this.
  //   writes is inside it, and with drawer closed whole refresh was still running
  //   five times second: measured on 1,024-object demo at 2.8 ms typical and 5.7 ms
  //   worst, landing on one frame in twelve. On frame that otherwise costs about
  //   millisecond -- opening scene's -- that is not overhead, it is stutter reader can see,
  //   and it was largest single source of frame-time variance left in build.
  //   Two canvases could not skip themselves either: each fell back to 300-pixel
  //   width where its own was zero, so canvas nobody could see was drawn at made-up
  //   size. That fallback is for canvas that has not been laid out yet, not for one
  //   inside closed drawer, and this guard is what tells two apart.
  //   **And same argument one level down**: diagnostics section is collapsible
  //   inside open drawer, and collapsed one gave both canvases zero width again --
  //   so they fell back to 300 pixels and drew, five times second, for reader looking
  //   at objects list. Drawer guard above did not catch it because drawer is
  //   genuinely open.
  // PGA share samples while section is shown, and stops when it is not.
  tickShare(isDiagnosticsShown());
  tickCrossings(isDiagnosticsShown());
  if (!isDiagnosticsShown()) { is_diagnostics_shown_last = false; return; }
  if (!is_diagnostics_shown_last) {
    ticks_diagnostics = 0;
    clearRows();
  }
  is_diagnostics_shown_last = true;

  // Write what no tally gives: heap, and pool of objects.
  const memory = (performance as Performance & {
    memory?: { usedJSHeapSize: number; jsHeapSizeLimit: number };
  }).memory;
  if (memory !== undefined) {
    writeText(diagnostic_heap, nimMemoryReading(memory.usedJSHeapSize, memory.jsHeapSizeLimit));
  }
  writeText(diagnostic_pool, nimPoolReading());
  for (const { act, element } of ROWS_ACT) {
    const milliseconds = nimActTaken(act);
    writeText(element, Number.isNaN(milliseconds)
      ? nimWording(Wording.NameDiagnosticsAbsent) : nimDurationReading(milliseconds));
  }
  if (isPoolGridStale()) askSlowPass('pool');

  // Averaged over last 200 ms rather than taken from newest frame: per-frame.
  //   reading changes several times faster than it can be read, and frame rate quoted
  //   off one frame swings by tens of fps between glances.
  const frames_recent = nimFramesRecent();
  const mean_frame = nimFrameMean(frames_recent);
  // Tally that opens with section has closed no frame yet, so there is nothing to say.
  //   Until page starts it, it keeps readings of last opening, which are none of this one's.
  if (!nimIsMeasuring() || Number.isNaN(mean_frame)) return;
  note_clock_coarse.hidden = !nimIsClockCoarse();
  // Ask for slow-pass job of this tick, and for each one on first tick that has frames to read;
  //   see `TICKS_DISTRIBUTION` and `askSlowPass`. Rows below run every tick, here on frame.
  const slot = ticks_diagnostics % TICKS_DISTRIBUTION;
  const is_first = ticks_diagnostics === 0;
  ticks_diagnostics += 1;
  for (const [name, tick] of Object.entries(TICKS_BY_JOB)) {
    if (is_first || slot === tick) askSlowPass(name as JobSlowPass);
  }
  // **No band ceiling any more, and no share-of-work denominator.** Both belonged to.
  //   four-band tint this replaced: bands had to agree with curve above them, so
  //   tree was capped at whatever band that curve was drawing. Ramp is absolute --
  //   row's share of *frame*, over whole of it -- so it says same thing
  //   whatever curve happens to show, and there is nothing left to contradict.
  writeText(diagnostic_frame_time, nimFrameReading(mean_frame));
  writeText(diagnostic_vertices, nimVerticesReading());
  // Each step of drawing process, as `mean over 200 ms (median over the ring)`:
  //   short mean is what reader watches while changing something, long median is settled figure to
  //   act on. Where clock is coarse, mean stands in for median; see `MILLISECONDS_STEP_COARSE`.
  //   Phase that ran in no kept frame reads em dash, as window's row does.
  for (const [name, reader] of Object.entries(ROWS_DIAGNOSTIC)) {
    if (!isPhaseShown(name)) continue; // Inside closed node; nobody is reading it.
    // Count beside row's own name, so **every** value ends in `ms` and times.
    //   down tree finish in one column. Zero is shown rather than left off: kind
    //   present but empty says something kind that is absent does not.
    // Points drawn of points standing, where cull skipped any; see `isPointInView`.
    const element = element_tally[name] ?? null;
    if (element !== null) {
      const drawn = count_phase[name] ?? 0;
      const standing = name === 'points' ? drawn + count_points_culled : drawn;
      writeText(element, ' ' + nimTallyReading(drawn, standing));
    }
    const settled = settledHeld(name, reader);
    if (Number.isNaN(settled)) { clearRow(name); continue; }
    // Phase idle for whole window shows its settled figure rather than nothing: it is step.
    //   that runs, and "0.00" would claim it had run for free this window.
    const recent = reader.recent(frames_recent);
    const shown = Number.isNaN(recent) ? settled : recent;
    writeText(element_phase[name] ?? null, nimPhaseReading(shown, settled));
    // And what that number is worth, in curve's own colours.
    if (element_row[name] === null) continue;
    // Some rows keep neutral ink instead. **`idle` always**: it is frame's.
    //   leftover rather than work done, so on healthy frame it is largest share of
    //   all and tinting it would paint best case in ramp's loudest colour. And
    //   where nothing has been measured yet there is no share to take.
    if (name === 'idle' || !(mean_frame > 0)) {
      writeColour(element_row[name] ?? null, '');
      writeColour(element_phase[name] ?? null, '');
      continue;
    }
    // **Against whole frame, not against work in it.** Row's colour answers.
    //   `how much of a frame goes here`, so denominator is frame -- which makes
    //   ramp absolute reading reader can compare between sessions, rather than
    //   share of total that shrinks as page gets faster and repaints every row
    //   louder for it.
    const tint = rampTreeAt(shown / mean_frame);
    writeColour(element_row[name] ?? null, tint.label);
    writeColour(element_phase[name] ?? null, tint.value);
  }
}

// Object pool, one square per handle in ink of whatever object holds it.
//   `nimPoolCellColors` decides every cell's colour, free ones included, so no palette rule
//   lives out here -- it returns one [r, g, b] triple per handle, in handle order, and this only
//   arranges them.
//   **Drawn when scene changes and at no other time.** At capacity of 1,024 walk
//   that fills that buffer is about millisecond, and this refresh runs five times second
//   for picture that moves when object is added or removed. Scene's own revision is
//   exactly that question.
//   canvas's own geometry is part of key as well, because resize clears what was drawn
//   and because section opens onto canvas that had no size until it did.
// Report whether grid's picture is behind:
//   scene edited, pixel ratio moved, or canvas itself resized or never drawn. Plain
//   reads all; tick asks this and slow pass draws.
function isPoolGridStale() {
  const ratio = window.devicePixelRatio || 1;
  return is_pool_stale || revision_pool_last !== nimSceneRevision() || ratio_pool_last !== ratio;
}

function drawPoolGrid(count: number, capacity: number) {
  if (context_pool === null) return;
  const ratio = window.devicePixelRatio || 1;
  // Observer's width, not canvas's own; see `sizeObserved`.
  const width = size_pool.width;
  if (!(width > 0)) return; // Laid out inside something closed; nothing to draw on.
  revision_pool_last = nimSceneRevision();
  ratio_pool_last = ratio;
  is_pool_stale = false;
  width_pool_drawn = width;

  // First size whose grid fits budget, or smallest offered where none does.
  const smallest = CELLS_POOL[CELLS_POOL.length - 1];
  if (smallest === undefined) throw new Error('Pool offers no cell sizes.');
  let [cell, gap] = smallest;
  let columns = 1, rows = capacity, height = 0;
  for (const [side, between] of CELLS_POOL) {
    const pitch_try = side + between;
    const columns_try = Math.max(1, Math.floor((width + between) / pitch_try));
    const rows_try = Math.ceil(capacity / columns_try);
    const height_try = rows_try * pitch_try - between;
    if (height_try > HEIGHT_POOL_MAX && side !== smallest[0]) continue;
    cell = side; gap = between;
    columns = columns_try; rows = rows_try; height = height_try;
    break;
  }
  const pitch = cell + gap;
  // **Each cell takes whole pixels of screen**, as window's does: at scale like 1.25, cell that
  //   ends inside pixel would leave seam to next one. Cost: some are pixel wider than others.
  geometry_pool_drawn = { cell, gap, columns, rows, height };
  const toPixels = (length: number): number => Math.round(length * ratio);
  fitCanvas(grid_pool, context_pool, width, height, size_pool.width_screen);
  context_pool.resetTransform(); // Count pixels of screen here, and not of layout.
  context_pool.clearRect(0, 0, grid_pool.width, grid_pool.height);
  const cells = nimPoolCellColors();
  for (let handle = 0; handle < capacity; handle += 1) {
    const at = handle * 3;
    // Keyed on bytes rather than floats, so triple that rounds to same colour.
    //   is same entry; `rgbToCss` rounds to bytes anyway.
    const red = flatAt(cells, at), green = flatAt(cells, at + 1);
    const blue = flatAt(cells, at + 2);
    const key = (Math.round(red * 255) << 16) | (Math.round(green * 255) << 8) |
      Math.round(blue * 255);
    let colour = css_pool.get(key);
    if (colour === undefined) {
      colour = rgbToCss([red, green, blue]);
      css_pool.set(key, colour);
    }
    context_pool.fillStyle = colour;
    const across = (handle % columns) * pitch, down = Math.floor(handle / columns) * pitch;
    const left = toPixels(across), top = toPixels(down);
    context_pool.fillRect(left, top, toPixels(across + cell) - left, toPixels(down + cell) - top);
  }
  // What picture says, for reader who cannot see it. `title` beside it in.
  //   markup carries legend, which does not change.
  grid_pool.setAttribute('aria-label', nimHandlesSaid(count, capacity));
}

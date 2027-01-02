// Page's own script-scope names harness drives; not Nim because these are what browser holds
//   at run time, and only TypeScript can state them to type-checker.
//   Bridge's exports are *not* here: they are derived into `build/bridge.d.ts` by
//   `tools/build.nim declare`, so no signature of theirs is written twice.
//   These are exception, hand-written because nothing derives them: they live in
//   `src/browser/*.ts` at script scope, which no generator reads yet.
//   Two groups only: page's own selection and chrome entries, and exceedance window, whose
//   buckets and axis no bridge export reaches. Add here only where neither bridge export
//   nor DOM can say it.

/** Drop every selected object, as `state` does for chrome that asks. */
declare function clearSelection(): void;

/** Open edit on object, or composing one where null, and bring its row into view. */
declare function openPanelTo(handle: number | null): void;

/** Bring drawer and its objects section open. */
declare function openObjectsSection(): void;

/** Select one object alone, and tell page, as every pick path does.
 *
 *  Not `nimSelectOnly`: that moves Nim's own selection and leaves page's render snapshot
 *  behind it, so overlay draws no outline and its comet never advances.
 */
declare function selectOnly(handle: number, position_local: null): void;

/** Add or drop one object from selection, and tell page, as shift-click does. */
declare function toggleSelection(handle: number, position_local: null): void;

/** Rebuild selection menu against selection standing now, as every pick path does. */
declare function refreshSelectionMenu(position_local: { x: number; y: number } | null): void;

/** Shut selection menu, which standing open swallows pointer events over canvas. */
declare function hideSelectionMenu(): void;

/** Whether floating selection menu stands up, as Escape asks before selection itself. */
declare function isSelectionMenuShown(): boolean;

/** Read Nim's selection into page's own snapshot, which overlay marks each object of. */
declare function refreshSelectionSnapshot(): void;

/** Keep selection menu beside last object picked, as frame loop does after its overlay. */
declare function updateSelectionMenuPosition(): void;

/** Run diagnostics tick now, rather than waiting for its own slower cadence. */
declare function refreshDiagnostics(): void;

/** Say one line to reader, in transient bar. Harness reads it to check what was said. */
declare function toast(message: string): void;

/** Say outcome with link to tap under it, as save does where frame may have refused it. */
declare function toastWithLink(
  message: string, url: string, filename: string, label: string, url_image?: string,
): void;

/** Show or hide help, as its own button does. */
declare function showHelp(is_shown: boolean): void;

/** Outline kind page draws horizon line's bands as; mirrors `outline.OutlineKind`. */
declare const OUTLINE_BANDS: number;

/* Exceedance window, which `src/browser/diagnostics.ts` owns. */

/** Read `shares_exceedance` off tally again, and report how many frames window holds. */
declare function scanExceedance(): number;

/** Redraw curve now, rather than waiting for section's own slower cadence. */
declare function drawExceedance(): void;

/** Ask slow pass for one job, which it runs once in next idle period. */
declare function askSlowPass(
  job: 'curve' | 'sparkline' | 'slowest' | 'settled' | 'pool',
): void;

/** Whether slow pass is asked for and has not run yet. */
declare let is_slow_pass_scheduled: boolean;

/** Most milliseconds that job of slow pass waits for idle time. */
declare const MILLISECONDS_SLOW_PASS_LATEST: number;

/** What each job of slow pass cost when it last ran, in milliseconds. */
declare const ms_job_slow_pass: Record<
  'curve' | 'sparkline' | 'slowest' | 'settled' | 'pool', number
>;

/** Write slowest frame's two lines now, rather than waiting for slow pass. */
declare function writeSlowest(): void;

/** Show each row as never read, as section opens. */
declare function clearRows(): void;

/** Take every shown row's settled figure again now, rather than waiting for slow pass. */
declare function recomputeSettled(): void;

/** How many milliseconds one bucket spans. */
declare const MILLISECONDS_BUCKET: number;

/** Narrowest axis may draw, whatever window holds. */

/** Share of frames at or over each bucket's own duration, filled by `scanExceedance`. */
declare let shares_exceedance: number[];

/** When axis's extent first differed from what is drawn; zero while it is settled. */

/** Extent axis is drawn to, in milliseconds; its label rounds it. */
declare let milliseconds_axis: number;

/* Frame-time tree and its ramp, which `src/browser/diagnostics.ts` owns. */

/** Every timing row, by name that id of element carrying its reading ends with. */
declare const ROWS_DIAGNOSTIC: Record<
  string, { recent: (frames: number) => number; settled: () => number }
>;

/** Element each row's reading is written into. */
declare const element_phase: Record<string, HTMLElement | null>;

/** Line each row's reading sits on, name and all. */
declare const element_row: Record<string, Element | null>;

/** Colour ramp rows are tinted along, each step as label and value colour. */

/** Where along ramp this share of frame sits. */

/** Share of frame ramp's far end stands for. */

/** Share of frame ramp's linear toe reaches to. */

/** Write colour as CSS, way page writes every one it draws. */
declare function rgbToCss(rgb: number[]): string;

/** Clock panel's own reading last ran on; every field, row and ruler is written there. */
declare let ms_refresh_ui: number;

/* Frame loop's own entry, which `src/browser/frame.ts` owns. */

/** Draw one frame, which is where every record page uploaded is issued. */
declare function renderFrame(now_seconds: number): void;

/** Pool grid's own geometry, as its last draw laid it out. */
declare const geometry_pool_drawn: {
  cell: number; gap: number; columns: number; rows: number; height: number;
};

/** How many objects of each kind last frame drew. */
declare const count_phase: Record<string, number>;

/** How many points last frame skipped for lying outside view. */
declare let count_points_culled: number;

/* Drawer and its objects list, which `src/browser/drawer.ts` and `objects_section.ts` own. */

/** Drawer itself, for reading whether it stands open. */
declare const drawer: HTMLElement;

/** List every live object gets one row in, near viewport; `data-count` says how many. */
declare const list_objects: HTMLElement;

/** Keys of every row that list stands for, in order, whether row stands or not. */
declare let keys_list: string[];

/** Build rows near what scroller shows now, as frame loop does after scroll. */
declare function renderObjectWindow(): void;

/** Open drawer at list, and give its search keyboard, as `/` does. */
declare function focusObjectsSearch(): void;

/** Picks, in order they were made. */
declare let handles_selection: number[];

/** Open drawer onto this object's own row, scrolled to before this returns. */
declare function openPanelTo(handle: number | null): void;

/** Open edit session on one object, as edit buttons of its row and of its menu do. */
declare function beginEditSession(handle: number | null): void;

/** Close whatever edit session stands, discarding its staged values. */
declare function endEditSession(): void;

/** Whether next frame is read back as image; `captureFrameIfAsked` clears it. */
declare let is_capture_wanted: boolean;

/** Edit session standing, or null where none is; `objects_section` stages edits in it. */
declare let session_edit: object | null;

/** Rebuild objects list against scene standing now. */
declare function refreshObjectsUI(): void;

/** Take up what construction or removal left picked, as page does after each. */
declare function adoptConstructionSelection(): void;

/** Step timeline one way, as undo and redo buttons do. */
declare function stepHistory(is_undo: boolean): void;

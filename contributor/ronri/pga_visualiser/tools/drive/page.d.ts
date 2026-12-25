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
 *  behind it, so overlay draws no marker and its comet never advances.
 */
declare function selectOnly(handle: number, position_local: null): void;

/** Add or drop one object from selection, and tell page, as shift-click does. */
declare function toggleSelection(handle: number, position_local: null): void;

/** Rebuild selection menu against selection standing now, as every pick path does. */
declare function refreshSelectionMenu(position_local: null): void;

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

/** Marker kind page draws horizon line's bands as; mirrors `marker.MarkerKind`. */
declare const MARKER_BANDS: number;

/* Exceedance window, which `src/browser/diagnostics.ts` owns. */

/** Take one frame's duration into rolling window, as frame loop does every frame. */
declare function recordExceedance(delta_milliseconds: number): void;

/** Refill `shares_exceedance` from buckets, and report how many frames window holds. */
declare function scanExceedance(): number;

/** Redraw curve now, rather than waiting for section's own slower cadence. */
declare function drawExceedance(): void;

/** Ask slow pass for each figure named, which it draws once in next idle period. */
declare function askSlowPass(
  is_curve: boolean, is_sparkline: boolean, is_medians: boolean, is_pool: boolean,
): void;

/** Whether page's clock steps 1 ms or more, so brackets hold mean; read once, on load. */
declare const is_clock_coarse: boolean;

/** How many buckets window is cut into. */
declare const BUCKETS_EXCEEDANCE: number;

/** How many milliseconds one bucket spans. */
declare const MILLISECONDS_BUCKET: number;

/** Lowest span from input to paint, in ms, of event entry that page observes. */
declare const MILLISECONDS_EVENT_SPAN: number;

/** Narrowest axis may draw, whatever window holds. */
declare const MILLISECONDS_AXIS_LEAST: number;

/** Share of frames at or over each bucket's own duration, filled by `scanExceedance`. */
declare const shares_exceedance: Float64Array;

/** How many frames fell in each bucket. */
declare const buckets_exceedance: Int32Array;

/** Every frame duration window holds, oldest overwritten first. */
declare const history_exceedance: Float32Array;

/** When axis's extent first differed from what is drawn; zero while it is settled. */
declare let ms_axis_restless: number;

/** Extent axis is drawn to, in milliseconds; its label rounds it. */
declare let milliseconds_axis: number;

/* Frame-time tree, its ramp and rings, which `src/browser/diagnostics.ts` owns. */

/** Every timing row, as name paired with id of element carrying its reading. */
declare const PHASES_DIAGNOSTIC: Array<[string, string]>;

/** Rows page's own frame is broken into, whose sum with idle is whole frame. */
declare const PHASES_TOP_DIAGNOSTIC: string[];

/** Element each row's reading is written into. */
declare const element_phase: Record<string, HTMLElement | null>;

/** Line each row's reading sits on, name and all. */
declare const element_row: Record<string, Element | null>;

/** Colour ramp rows are tinted along, each step as label and value colour. */
declare const RAMP_TREE: Array<{ label: number[]; value: number[] }>;

/** Where along ramp this share of frame sits. */
declare function positionRampTree(share: number): number;

/** Share of frame ramp's far end stands for. */
declare const SHARE_RAMP_FULL_DIAGNOSTIC: number;

/** Share of frame ramp's linear toe reaches to. */
declare const SHARE_RAMP_KNEE_DIAGNOSTIC: number;

/** Write colour as CSS, way page writes every one it draws. */
declare function rgbToCss(rgb: number[]): string;

/** How many frames every ring holds. */
declare const FRAMES_HISTORY: number;

/** Each frame's whole duration, oldest overwritten first. */
declare const history_frame: number[];

/** Slot next frame is written into. */
declare let index_history_frame: number;

/** Clock panel's own reading last ran on; every field, row and ruler is written there. */
declare let ms_refresh_ui: number;

/** Each row's own readings, over same ring. */
declare const history_phase: Record<string, Float64Array>;

/** Whether each slot of each row's ring was written this time round. */
declare const written_phase: Record<string, Uint8Array>;

/** Advance frame ring by one, as draw loop does every frame. */
declare function recordFrameTime(delta_milliseconds: number): void;

/** Whether this browser reports long tasks at all. */
declare const is_long_task_supported: boolean;

/** Whether this browser reports long animation frames, whose scripts give `script`. */
declare const is_long_frame_supported: boolean;

/** Each slot's own end, on page's clock, where entries find it. */
declare const history_frame_end: Float64Array;

/** Long tasks that start inside each slot, past frame's own task. */
declare const history_tasks: Float64Array;

/** Scripts of long frames that start inside each slot, past frame's own callback. */
declare const history_script: Float64Array;

/** Whether each slot was listened for whole, so zero there means no long task. */
declare const written_tasks: Uint8Array;

/** Own time of largest script of each slot. */
declare const history_script_largest: Float64Array;

/** Name of largest script of each slot, by its listener's target and event, call or kind. */
declare const history_script_largest_name: string[];

/** Time of largest event handler of each slot, from event-timing entries. */
declare const history_event_largest: Float64Array;

/** Name of largest event handler of each slot, by event's target and type. */
declare const history_event_largest_name: string[];

/** Start of slot frame ring has open, where its next entries land. */
declare let ms_slot_open: number;

/** Add each long task, and each script of long frame, to slot it starts inside. */
declare function attributeLongTasks(entries: ReadonlyArray<PerformanceEntry>): void;

/** Find listened slot that instant falls inside, after its start and by its end. */
declare function findSlotListened(instant: number): number | undefined;

/** Write one row's reading into frame ring's current slot. */
declare function recordPhaseTime(name: string, delta_milliseconds: number): void;

/** Median of one row's readings over reading window. */
declare function medianPhase(name: string): number;

/** How many frames reading window spans. */
declare function framesRecent(): number;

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

/** Open drawer onto this object's own row, scrolled to before this returns. */
declare function openPanelTo(handle: number | null): void;

/** Open edit session on one object, as edit buttons of its row and of its menu do. */
declare function beginEditSession(handle: number | null): void;

/** Close whatever edit session stands, discarding its staged values. */
declare function endEditSession(): void;

/** Edit session standing, or null where none is; `objects_section` stages edits in it. */
declare let session_edit: object | null;

/** Rebuild objects list against scene standing now. */
declare function refreshObjectsUI(): void;

// Hover ring and drag rubber-band, as SVG over canvas; not Nim because these reach browser APIs
//   Nim's JS backend does not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Overlay: hover ring + drag rubber-band, as plain 2D SVG drawn on top of */
/* WebGL canvas -- mirrors `main.drawInteractionOverlay` exactly           */
/* (same radius, same tint per operation), just drawn through SVG rather   */
/* than through Dear ImGui's own immediate-mode draw list.                */
/* ---------------------------------------------------------------------- */

const svg_overlay = elementById<SVGSVGElement>('overlay');
// Read from outline.nim's own constants via nimOverlayMetrics.
//   Never hand-copied literal that could drift out of sync with them.
const METRICS_OVERLAY = nimOverlayMetrics();
const WIDTH_OVERLAY_LINE = flatAt(METRICS_OVERLAY, 0);
const ALPHA_OUTLINE_SELECTED = flatAt(METRICS_OVERLAY, 1);
const ALPHA_OUTLINE_HOVER = flatAt(METRICS_OVERLAY, 2);
const HEIGHT_LABEL_OUTLINE = flatAt(METRICS_OVERLAY, 3);
const WIDTH_LABEL_HALO = flatAt(METRICS_OVERLAY, 4);
const ALPHA_LABEL_HALO = flatAt(METRICS_OVERLAY, 5);
// Every ink's colour as CSS string, read once: name label wears its object's ink, and.
//   `nimInkColor` builds sequence per call, which per selected object per frame was
//   allocation per frame. Indexed by ink ordinal, `nimObjectInk`'s answer.
const COLOUR_INK_CSS: string[] = [];
for (let ink = 0; ink < nimInkCount(); ink += 1) {
  const rgb = nimInkColor(ink);
  const red = Math.round(flatAt(rgb, 0) * 255);
  const green = Math.round(flatAt(rgb, 1) * 255);
  const blue = Math.round(flatAt(rgb, 2) * 255);
  COLOUR_INK_CSS.push('rgb(' + red + ',' + green + ',' + blue + ')');
}
// Label's font face sized to box outline.nim placed it in, so one number decides both.
svg_overlay.style.fontSize = HEIGHT_LABEL_OUTLINE + 'px';
// Halo in scene's own backdrop colour, at halo width and alpha outline.nim states.
//   Halo that blends with ground knocks surroundings out of letters; outline's white
//   dominated them. See `outline.WIDTH_OUTLINE_LABEL_HALO`.
const COLOUR_LABEL_HALO = (() => {
  const rgb = nimInkColor(nimInkBackdrop());
  return 'rgba(' + Math.round((rgb[0] ?? 0) * 255) + ',' + Math.round((rgb[1] ?? 0) * 255) + ',' +
    Math.round((rgb[2] ?? 0) * 255) + ',' + ALPHA_LABEL_HALO + ')';
})();
// Mirrors outline.OutlineKind's own ordinals; nimSelectionOutline leads with one of these.
const OUTLINE_RING = 0, OUTLINE_RAILS = 1, OUTLINE_LOOP = 2, OUTLINE_BANDS = 3,
  OUTLINE_FRAME = 4;
// Read from interaction.nim's own constants via nimMenuMetrics, as outline's sizes are, since
//   hand-copied literal here would drift from desktop's menu.
const METRICS_MENU = nimMenuMetrics();
const HEIGHT_MENU_WEDGE = flatAt(METRICS_MENU, 0);
const PADDING_MENU_WEDGE = flatAt(METRICS_MENU, 1);
const ROUNDING_MENU_WEDGE = flatAt(METRICS_MENU, 2);
const WIDTH_MENU_WEDGE_BORDER = flatAt(METRICS_MENU, 3);
const RADIUS_MENU_CENTRE = flatAt(METRICS_MENU, 4);
const ALPHA_MENU_WEDGE = flatAt(METRICS_MENU, 5);
const ALPHA_MENU_UNOFFERED = flatAt(METRICS_MENU, 6);
// Floats per wedge in nimDragMenuLayout:
//   x, y, offered.
//   Wedge's own colours come from `.menu-wedge`, which is `.selection-menu button` -- see
//   shell.html.
const FLOATS_MENU_WEDGE = 3;

// **Overlay keeps its elements in place rather than rebuilding DOM each frame.**
//   Each frame *stages* what it wants drawn, in order, so z-order reads straight down calls.
//   `stageElement` takes element that stood at that place last frame, where its tag is right, and
//     strips whatever attributes last use left on it.
//   So frame that draws same shapes as last one writes attributes alone, and neither adds nor
//     drops child. Chromium ends run of typed letters at each child that page adds or drops, and
//     undo in name of picked object then took back one letter at time.
//   Rejected: pool of elements by tag, and `replaceChildren` of whole layer, which did that.
//     Cost: frame that draws other shapes than last one makes elements for those that moved.
const elements_overlay: SVGElement[] = [];
let count_staged = 0;
function stageElement(tag: string, attrs: Record<string, string | number>): SVGElement {
  const held = elements_overlay[count_staged];
  let element = held;
  if (element === undefined || element.tagName !== tag) {
    element = document.createElementNS('http://www.w3.org/2000/svg', tag) as SVGElement;
    if (held === undefined) svg_overlay.appendChild(element);
    else held.replaceWith(element);
    elements_overlay[count_staged] = element;
  }
  count_staged += 1;
  for (let i = element.attributes.length - 1; i >= 0; i -= 1) {
    const name = element.attributes[i]?.name;
    if (name === undefined) continue;
    if (!(name in attrs)) element.removeAttribute(name);
  }
  for (const k in attrs) element.setAttribute(k, String(attrs[k]));
  return element;
}

// Stroke one object's outline into overlay.
//   Every geometric decision -- which path, how far off object it sits, where its points land on
//   screen -- was made by outline.nim; this only turns flat array it reports into SVG elements.
//
// **Interaction layer works in CSS pixels; render layer works in framebuffer
// pixels.** Two layers, two units, and each is told which it is in: cursor, hover,
// outlines and menus are all asked and answered in CSS pixels, while `nimBuildFrame` and
// WebGL uniforms below take framebuffer size and scale their own constants by
// device pixel ratio. This used to be half-done -- positions were converted from
// framebuffer to CSS but every *length* was not, so outline's radius and menu wedge's
// height were drawn at ratio times their intended size, and wish for larger outline had
// no stable meaning. Converting nothing is simpler than converting some of it.
// Rails arrive as consecutive pairs, one per drawn piece, so pairwise loop below
// covers line clipped into any number of them without knowing how many to expect.
// Orientation pulse travelling along selected object's outline: which way it goes is
// object's own orientation, and shape of every run comes across bridge already
// in screen space. Filled rather than stroked, because each run tapers from swollen head
// back to path's own width and stroke carries one width for its whole length --
// outline.ribbonAlong shapes that path, this only fills what it is handed. Only caller
// passing time gets one -- hover and focus wear same outline standing still.
// Asked with every input outline call was asked with, `swell` included: bridge reuses outline's
// path only where all match, and omitted argument reaches it as `undefined`, which matches
// nothing. Miss shapes path again, and drops it before label reads it.
function appendOutlinePulse(
  handle: number, alpha: number, w: number, h: number, progress: number, is_touch: boolean,
  swell: number,
) {
  const flat = nimSelectionPulse(handle, w, h, progress, is_touch === true, swell);
  // Draw all runs as one path, and stage it with none too: count of runs moves as pulse travels.
  let runs = '', at = 1;
  for (let run = 0; run < (flat[0] ?? 0); run++) {
    const count = flatAt(flat, at++);
    const points: string[] = [];
    for (let i = 0; i < count; i++) {
      points.push(flatAt(flat, at + 2 * i) + ',' + flatAt(flat, at + 2 * i + 1));
    }
    at += 2 * count;
    if (count > 0) runs += 'M' + points.join(' ') + 'Z';
  }
  stageElement('path', { d: runs, fill: 'rgba(255,255,255,' + alpha + ')', stroke: 'none' });
}

// Write selected object's name above its outline.
//   Filled in object's own ink and haloed in backdrop's colour, so letters read against
//   whatever they stand over. Where it sits is `outline.Outline.label_at`'s decision,
//   centred here on both axes; font face is `svg#overlay text`'s in shell.html.
//   Text set on element rather than through attributes: `stageElement` strips and sets
//   attributes only, and <text> of last frame keeps its content unless overwritten.
//   Line's label comes as anchor on line plus direction to push it: text is measured
//   here, where its font face is, and pushed by `nimLabelClearance` so its own box clears
//   line at any angle; see `outline.Outline.is_label_beside`. Every label is then held
//   wholly inside canvas by `nimLabelInView`, with same measured text.
//   Measured on layer, where `stageElement` has put it: off document text has no length, and
//   hold would keep centre alone inside view.
//   So name is staged here, and `refreshOverlay` places it once whole layer stands: text that is
//   measured between two changes has browser lay whole layer out again, for each name in turn.
interface LabelStaged {
  element: SVGTextElement; x: number; y: number; half: number;
  // Direction that label is pushed in until it clears its line, 0 and 0 for none.
  push_x: number; push_y: number;
}
const labels_staged: LabelStaged[] = [];
function appendLabel(handle: number, w: number, h: number) {
  const at = nimSelectionLabelAt(handle, w, h);
  if (flatAt(at, 2) < 0.5) return;
  const x = flatAt(at, 0), y = flatAt(at, 1), is_beside = flatAt(at, 3) > 0.5;
  const element = stageElement('text', {
    x: x, y: y, 'text-anchor': 'middle', 'dominant-baseline': 'central',
    fill: COLOUR_INK_CSS[nimObjectInk(handle)] ?? '',
    stroke: COLOUR_LABEL_HALO, 'stroke-width': WIDTH_LABEL_HALO,
    'stroke-linejoin': 'round', 'paint-order': 'stroke',
  });
  rewriteText(element, nimObjectLabel(handle));
  labels_staged.push({
    element: element as SVGTextElement, x, y, half: 0,
    push_x: is_beside ? flatAt(at, 4) : 0, push_y: is_beside ? flatAt(at, 5) : 0,
  });
}

function appendOutline(
  handle: number, alpha: number, w: number, h: number, progress: number,
  is_touch?: boolean, swell?: number,
) {
  const outline = nimSelectionOutline(handle, w, h, progress, is_touch === true, swell || 0);
  if (outline.length === 0) return;
  const kind = flatAt(outline, 0), is_closed = flatAt(outline, 1) > 0.5;
  const radius = flatAt(outline, 2), fraction = flatAt(outline, 3);
  const stroke = 'rgba(255,255,255,' + alpha + ')';
  const points: Array<[number, number]> = [];
  for (let i = 4; i + 1 < outline.length; i += 2) {
    points.push([flatAt(outline, i), flatAt(outline, i + 1)]);
  }

  if (kind === OUTLINE_RING) {
    // Keep whole ring as <circle>; only partial one becomes line of points.
    //   Outline that is not filling draws exactly as plain ring.
    if (fraction >= 1) {
      stageElement('circle', {
        cx: pointAt(points, 0)[0], cy: pointAt(points, 0)[1], r: radius,
        fill: 'none', stroke: stroke, 'stroke-width': WIDTH_OVERLAY_LINE,
      });
    } else if (fraction > 0) {
      // Ring that fills is line of points, which window strokes too: browser rounds arc of its own.
      stageElement('polyline', {
        points: points.slice(1).map((p) => p[0] + ',' + p[1]).join(' '),
        fill: 'none', stroke: stroke, 'stroke-width': WIDTH_OVERLAY_LINE,
      });
    }
  } else if (kind === OUTLINE_RAILS) {
    for (let i = 0; i < points.length; i += 2) {
      stageElement('line', {
        x1: pointAt(points, i)[0], y1: pointAt(points, i)[1],
        x2: pointAt(points, i + 1)[0], y2: pointAt(points, i + 1)[1],
        stroke: stroke, 'stroke-width': WIDTH_OVERLAY_LINE,
      });
    }
  } else if (kind === OUTLINE_LOOP || kind === OUTLINE_FRAME) {
    // Stroke frame through very same element plane's loop does, as closed polyline.
    //   Circle while it expands, screen's own rectangle once it arrives.
    //   One `path` for every closed one rather than <rect> of its own, and nothing to
    //   keep in step when one of them changes.
    stageElement(is_closed ? 'polygon' : 'polyline', {
      points: points.map((p) => p[0] + ',' + p[1]).join(' '),
      fill: 'none', stroke: stroke, 'stroke-width': WIDTH_OVERLAY_LINE,
    });
  } else if (kind === OUTLINE_BANDS) {
    // Two runs in one array:
    //   header says how many points first band holds and whether each band closed, since either can
    //   be cut into arc by eye on its own.
    const count_first = Math.round(flatAt(outline, 2)), is_closed_second = flatAt(outline, 3) > 0.5;
    const bands = [
      { run: points.slice(0, count_first), closed: is_closed },
      { run: points.slice(count_first), closed: is_closed_second },
    ];
    for (const band of bands) {
      if (band.run.length === 0) continue;
      stageElement(band.closed ? 'polygon' : 'polyline', {
        points: band.run.map((p) => p[0] + ',' + p[1]).join(' '),
        fill: 'none', stroke: stroke, 'stroke-width': WIDTH_OVERLAY_LINE,
      });
    }
  }
}

function refreshOverlay(cursor: PointLocal | null) {
  count_staged = 0;
  labels_staged.length = 0;
  // Size of view is asked for once, before layer changes: each later ask lays it out again.
  const w = canvas.clientWidth, h = canvas.clientHeight;
  // One clock reading for whole overlay, before any pulse is shaped:
  //   every selected object's comet advances by that same step.
  //   Pulse carries its phase between frames rather than computing it from time -- see
  //   selection.PulseClock for why reading it off clock made every comet lurch moment camera moved.
  nimTickPulse(now());

  // Draw one outline per selected object, shaped to that object by outline.nim.
  //   Ring about point, rails flanking line, loop lying on plane.
  //   Hover draws very same outline at lower opacity, so both read as one family and
  //   hovering line previews exactly what selecting it will draw.
  for (const handle of handles_selection) {
    if (handle === nimHoldHandle()) continue; // Its own swollen outline is drawn below.
    if (!nimObjectVisible(handle)) continue; // Picked still, and marks would float over nothing.
    appendOutline(handle, ALPHA_OUTLINE_SELECTED, w, h, 1);
    appendOutlinePulse(handle, ALPHA_OUTLINE_SELECTED, w, h, 1, false, 0);
    appendLabel(handle, w, h);
  }

  // Fill pressed object's own outline as press matures into selection.
  //   Wait then reads as filling rather than as nothing happening.
  //   Drawn at selected weight it is about to become, and skipped for object already
  //   selected, whose finished outline is on screen already.
  // Swell filled outline clear of finger doing filling.
  //   `fingers.press` alone begins hold, so hold in progress on this build is finger's by
  //   construction.
  //   Flag is passed rather than inferred inside outline.nim, which cannot see what kind
  //   of pointer is on glass.
  // Draw even once handle is selected, unlike every other overlay rule here.
  //   Matured hold keeps its swollen outline until finger lifts and it settles, and
  //   plain selected outline underneath it is very size this is animating away from.
  const handle_hold = nimHoldHandle();
  if (handle_hold >= 0) {
    appendOutline(handle_hold, ALPHA_OUTLINE_SELECTED, w, h, nimHoldProgress(now()), true,
      nimSwellHold(now()));
    // Name rides up with swollen outline, once hold has selected it.
    if (handles_selection.includes(handle_hold)) appendLabel(handle_hold, w, h);
  }

  // Hover and keyboard focus wear same outline at same weight:
  //   reader driving by key sees exactly what reader driving by pointer sees, and focus indicator
  //   WCAG 2.4.7 asks for is machinery already built rather than second one invented beside it.
  for (const handle of [nimHoverHandle(), nimFocusHandle()]) {
    if (handle >= 0 && handle !== handle_hold && !handles_selection.includes(handle)) {
      appendOutline(handle, ALPHA_OUTLINE_HOVER, w, h, 1);
    }
  }

  if (nimDragActive()) {
    const src = nimAnchorScreen(nimDragSourceHandle(), w, h);
    if (flatAt(src, 2) > 0.5 && cursor) {
      const sx = flatAt(src, 0), sy = flatAt(src, 1);
      // Tinted by what releasing would do, not by which button started drag:
      //   operation's own colour over pair that makes something, reserved magenta over one that
      //   makes nothing, neutral while crossing empty space.
      const tint = nimDragTint();
      const stroke = 'rgba(' + Math.round(flatAt(tint, 0) * 255) + ',' +
        Math.round(flatAt(tint, 1) * 255) + ',' + Math.round(flatAt(tint, 2) * 255) + ',0.85)';
      stageElement('line', {
        x1: sx, y1: sy, x2: cursor.x, y2: cursor.y,
        stroke: stroke, 'stroke-width': WIDTH_OVERLAY_LINE,
      });
      // Which way round pair is being taken:
      //   band swelling into its own last stretch, same shape orientation pulse wears.
      //   Shaped by `outline.cometFor` across bridge rather than worked out here: direction of band
      //   is gesture's own business, and this layer fills what it is handed.
      //   Empty while cursor rests on its own source, which points nowhere.
      const comet = nimDragComet(w, h);
      if (comet.length) {
        const points = [];
        for (let i = 0; i + 1 < comet.length; i += 2) points.push(comet[i] + ',' + comet[i + 1]);
        stageElement('polygon', {
          points: points.join(' '), fill: stroke, stroke: 'none',
        });
      }
    }
    appendChoiceMenu(w, h);
  }

  // Take off layer what this frame did not stage.
  while (elements_overlay.length > count_staged) elements_overlay.pop()?.remove();

  // Place each name by its own length: measure all of them first, then move all of them.
  for (const label of labels_staged) label.half = label.element.getComputedTextLength() / 2;
  for (const { element, x, y, half, push_x, push_y } of labels_staged) {
    const clearance =
      push_x === 0 && push_y === 0 ? 0 : nimLabelClearance(push_x, push_y, half);
    const held = nimLabelInView(x + clearance * push_x, y + clearance * push_y, half, w, h);
    element.setAttribute('x', String(flatAt(held, 0)));
    element.setAttribute('y', String(flatAt(held, 1)));
  }
}

// Draw four wedges of open choice menu.
//   Every position, colour, label and whether wedge is offered comes from interaction.nim through
//   nimDragMenuLayout/Labels, and which one cursor stands in from nimDragMenuHighlighted -- same
//   call release resolves through, so highlight is never second opinion about where cursor is.
//   Wedge label's laid-out width, measured once per label and remembered.
//   Still measured from what browser actually laid it out as -- never estimated from character
//   count, which drifts moment font face loaded is not one estimate was tuned against -- but
//   label's metrics cannot change between frames, and `getBBox` forces layout, so paying it once
//   per label is whole point.
//   Cache empties when document's fonts finish loading, in case early measure ran against fallback
//   font face.
const widths_menu_label = new Map<string, number>();
document.fonts.ready.then(() => widths_menu_label.clear());
function widthMenuLabel(label: string) {
  const held = widths_menu_label.get(label);
  if (held !== undefined) return held;
  const text = document.createElementNS('http://www.w3.org/2000/svg', 'text');
  text.setAttribute('class', 'menu-wedge-label');
  text.textContent = label;
  svg_overlay.appendChild(text);
  const width = text.getBBox().width;
  text.remove();
  widths_menu_label.set(label, width);
  return width;
}

// Cache wedge labels: fixed for build, so bridge is asked once rather than per frame.
let labels_menu: string[] | null = null;

function appendChoiceMenu(w: number, h: number) {
  const layout = nimDragMenuLayout();
  if (layout.length === 0) return;
  if (labels_menu === null) labels_menu = nimDragMenuLabels();
  const labels = labels_menu;
  const highlighted = nimDragMenuHighlighted();
  const centre = nimDragMenuCentre();
  for (let i = 0; i * FLOATS_MENU_WEDGE < layout.length; i += 1) {
    const at = i * FLOATS_MENU_WEDGE;
    const x = flatAt(layout, at), y = flatAt(layout, at + 1);
    const is_offered = flatAt(layout, at + 2) > 0.5;
    const width = widthMenuLabel(labels[i] ?? '') + PADDING_MENU_WEDGE;
    stageElement('rect', {
      x: x - width / 2, y: y - HEIGHT_MENU_WEDGE / 2,
      width: width, height: HEIGHT_MENU_WEDGE, rx: ROUNDING_MENU_WEDGE,
      'fill-opacity': is_offered ? ALPHA_MENU_WEDGE : ALPHA_MENU_UNOFFERED,
      'stroke-width': WIDTH_MENU_WEDGE_BORDER,
      class: i === highlighted ? 'menu-wedge on' : 'menu-wedge',
    });
    const text = stageElement('text', {
      x: x, y: y, 'text-anchor': 'middle', 'dominant-baseline': 'central',
      // Unoffered wedge is dimmed rather than dropped:
      //   gap where wedge should be is unreadable, and point of fixed compass is that choice never
      //   moves.
      'fill-opacity': is_offered ? 1 : 0.6,
      class: i === highlighted ? 'menu-wedge-label on' : 'menu-wedge-label',
    });
    rewriteText(text, labels[i] ?? '');
  }
  // Middle is where nothing is chosen, and way out of menu that opened unasked.
  stageElement('circle', {
    cx: flatAt(centre, 0), cy: flatAt(centre, 1),
    r: RADIUS_MENU_CENTRE,
    fill: 'none', class: 'menu-centre', 'stroke-width': WIDTH_OVERLAY_LINE,
  });
}

// CSS sizes, kept by observer rather than read per frame; not Nim because these reach browser APIs
//   Nim's JS backend does not express.
//   Presentation alone: every join, meet, pick, drag and camera move is computed by
//   bridge, compiled from same modules desktop draws through (Article II.9).
//   Concatenated into page in order `tools/build.nim` names; see its `SCRIPTS`.

/* ---------------------------------------------------------------------- */
/* Sizes: every CSS size low-cadence tick reads, kept by observer.        */
/* ---------------------------------------------------------------------- */

// **Kept by `ResizeObserver`, never measured inside tick.** `clientWidth` read after
//   tick's own writes forces browser to lay whole document out there and then, inside
//   frame: measured at 0.9 ms of 1.3 ms tick on pool grid. Ruler, curve and
//   sparkline each read theirs same way, after writes tick had just made; that cost
//   is unmeasured on desktop, where layout is cheap, and is only mechanism found for
//   once-second spike phone showed. Observer answers same question for nothing,
//   after layout browser was doing anyway, and fires once when it starts watching.
//   Measured once here, before any frame: observer's first report lands after first
//   frame's own callback, and 0x0 canvas until then would draw nothing.
//   Callback runs after layout, so reads inside it are free.
//   `onResize` is where size's readers ask for their redraw.
//   `width_screen` is how many pixels of screen browser draws element on. Width times ratio can be
//   one off at scale like 1.25, since browser rounds each side where it stands. Browser that
//   emulates other screen tells pixels of its own one instead, so answer further off is not taken.
//   Without observer size stands as first measured; every browser this build runs in
//   has one, and pool grid already leant on it.
function sizeObserved(element: HTMLElement | null, onResize: () => void) {
  const size = { width: 0, height: 0, width_screen: 0 };
  if (element === null) return size;
  size.width = element.clientWidth;
  size.height = element.clientHeight;
  const widthRounded = (): number => Math.round(size.width * (window.devicePixelRatio || 1));
  size.width_screen = widthRounded();
  if (typeof ResizeObserver !== 'function') return size;
  new ResizeObserver((entries) => {
    size.width = element.clientWidth;
    size.height = element.clientHeight;
    const told = entries[0]?.devicePixelContentBoxSize?.[0]?.inlineSize ?? NaN;
    size.width_screen = Math.abs(told - widthRounded()) <= 1 ? told : widthRounded();
    onResize();
  }).observe(element);
  return size;
}
// Give canvas each pixel of screen that browser draws it on, and let its pen count in layout.
//   Canvas of layout's own resolution is enlarged by browser on dense screen, or where system
//   scales it, and letters on it go soft. Window draws its plots at resolution of screen too.
//   Height goes to whole pixels, so browser finds no part of one to stretch picture over.
//   Cost: picture of `ratio` squared as many pixels. Canvas that fits already is left alone.
function fitCanvas(
  canvas: HTMLCanvasElement, context: CanvasRenderingContext2D, width: number, height: number,
  width_screen: number,
): void {
  const ratio = window.devicePixelRatio || 1;
  const across = width_screen || Math.round(width * ratio), down = Math.round(height * ratio);
  if (canvas.width !== across) canvas.width = across;
  if (canvas.height !== down) {
    canvas.height = down;
    canvas.style.height = down / ratio + 'px';
  }
  context.setTransform(ratio, 0, 0, ratio, 0, 0);
}
// Canvas's own, read by ruler's tick.
//   Window's resize handler still measures for itself: it runs once per resize event,
//   not five times second.
const size_canvas = sizeObserved(canvas, () => {});

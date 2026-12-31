## Hold style that both pages share: shades, font faces, bar, tabs and buttons.
##   Shades and font families are those of `contributor/bangu/ricysoho/src/ricysoho/style.nim`,
##       so pages of repository look alike (II.9).
##     That project shares them by import, and this one copies few that it needs.
##     Ruling on repository issue 1058 asks each project for as few imports as it can.
##     Cost: shade that changes there stays old here until somebody copies it.
##   One colour, accent, says one thing: what next action goes to. All else is grey.
##   Style stands in Nim, since no file kind of repository is style sheet.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof


const STYLE_SHARED* = """
@font-face { font-family: "Noto Sans"; font-weight: 400;
  src: url(@EMBED:NotoSans-Regular.ttf@) format("truetype"); }
@font-face { font-family: "Noto Sans"; font-weight: 600;
  src: url(@EMBED:NotoSans-SemiBold.ttf@) format("truetype"); }
@font-face { font-family: "Noto Serif"; font-weight: 400;
  src: url(@EMBED:NotoSerif-Regular.ttf@) format("truetype"); }
@font-face { font-family: "Noto Serif"; font-weight: 600;
  src: url(@EMBED:NotoSerif-SemiBold.ttf@) format("truetype"); }
@font-face { font-family: "Commit Mono"; font-weight: 400;
  src: url(@EMBED:commit-mono-latin-400-normal.woff2@) format("woff2"); }
@font-face { font-family: "Commit Mono"; font-weight: 700;
  src: url(@EMBED:commit-mono-latin-700-normal.woff2@) format("woff2"); }
:root { color-scheme: light dark;
  --bg: light-dark(#fbfbfa, #11141a); --surface: light-dark(#ffffff, #181c24);
  --ink: light-dark(#1a2130, #e4e8ef); --ink-soft: light-dark(#3f4859, #c3cad6);
  --muted: light-dark(#5a6475, #98a2b3); --rule: light-dark(#ccd3de, #2f3644);
  --line: light-dark(#e6e9ef, #262c37); --edge: light-dark(#dde2ea, #2f3644);
  --wash: light-dark(#f7f8fa, #1d222c); --note: light-dark(#f3f6fc, #1c2433);
  --accent: light-dark(#2650c4, #8aa8ff); --accent-ink: light-dark(#1a3a94, #b9c9ff);
  --accent-wash: light-dark(#e5ebfa, #1c2640); --fail: light-dark(#b3261e, #ff8b73);
  --on-accent: light-dark(#ffffff, #11141a);
  --shadow: light-dark(rgba(26, 33, 48, .08), rgba(0, 0, 0, .35));
  --pick: light-dark(var(--surface), #434c5e);
  --serif: "Noto Serif", serif; --sans: "Noto Sans", sans-serif; --mono: "Commit Mono", monospace; }
* { box-sizing: border-box; }
[hidden] { display: none !important; }
body { margin: 0; background: var(--bg); color: var(--ink); font: 15px/1.55 var(--sans);
  font-variant-ligatures: common-ligatures contextual; }
button, input, textarea { font: inherit; color: inherit; }
button { cursor: pointer; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.unseen { position: absolute; width: 1px; height: 1px; overflow: hidden; clip-path: inset(50%); }
.page { display: flex; flex-direction: column; min-height: 100vh; }
.bar { display: flex; align-items: center; gap: 10px 20px; min-height: 45px; padding: 4px 32px;
  border-bottom: 1px solid var(--line); background: var(--bg); }
.bar nav { font-size: 12px; line-height: 1.4; color: var(--muted); white-space: nowrap; }
.bar nav a { color: var(--accent); text-underline-offset: 2px; }
.brand { margin: 0; font: 600 15px/1.3 var(--serif); }
.tools { display: flex; align-items: center; gap: 14px; margin-left: auto; }
.find { display: inline-flex; align-items: center; gap: 8px; min-height: 36px;
  padding: 4px 0 4px 8px; border: 0; background: none; color: var(--muted); font-size: 13px; }
.find:hover { color: var(--ink); }
.find:disabled { opacity: .4; cursor: default; }
.find kbd { padding: 1px 5px; border: 1px solid var(--rule); border-radius: 4px;
  font: 12px/1.32 var(--mono); }
.tabs { display: flex; gap: 2px; padding: 3px; border-radius: 8px; background: var(--line); }
.tabs button { min-height: 32px; padding: 5px 12px; border: 0; border-radius: 6px; background: none;
  color: var(--ink-soft); font-size: 14px; }
.tabs button[aria-pressed=true], .tabs button[aria-selected=true] { background: var(--pick);
  color: var(--ink); font-weight: 600; box-shadow: 0 1px 3px rgba(0, 0, 0, .2); }
.chip { min-height: 36px; padding: 4px 14px; border: 1px solid var(--rule); border-radius: 999px;
  background: var(--surface); color: var(--ink-soft); font-size: 14px; }
.chip:hover { border-color: var(--accent); }
.chip[aria-pressed=true] { border-color: var(--accent); background: var(--accent-wash);
  color: var(--accent-ink); }
.board { border: 1px solid var(--edge); border-radius: 14px; background: var(--surface);
  box-shadow: 0 6px 24px var(--shadow); }
.ask-line { display: flex; align-items: center; gap: 8px; padding: 6px 8px 6px 18px; }
.entry { flex: 1; display: grid; align-items: center; min-width: 0; min-height: 40px;
  font: 17px/1.25 var(--sans); }
.entry > * { grid-area: 1 / 1; min-width: 0; }
#line { width: 100%; height: 100%; padding: 0; border: 0; outline: none; background: none; }
#hint { visibility: hidden; color: var(--muted); text-wrap: balance; pointer-events: none; }
/* Placeholder of one space tells that line is empty, so page keeps it. */
#line:placeholder-shown + #hint { visibility: visible; }
@media (forced-colors: active) { #hint { forced-color-adjust: none; color: GrayText; } }
.ask-line:focus-within:has(#line:focus) { box-shadow: inset 0 -2px 0 var(--accent); }
#voice { flex: none; display: grid; place-items: center; width: 40px; height: 40px; padding: 0;
  border: 0; border-radius: 10px; background: none; color: var(--ink-soft); }
#voice:hover { background: var(--wash); }
#voice[aria-pressed=true] { background: var(--accent); color: var(--on-accent); }
.ways { display: flex; flex-wrap: wrap; align-items: center; gap: 8px; }
.ways > span { font-size: 13px; color: var(--muted); }
.help-mode { margin: 10px 0 0; padding: 10px 14px; border-radius: 8px; background: var(--note);
  font-size: 14px; }
.resting { background-image: linear-gradient(var(--accent), var(--accent)) !important;
  background-repeat: no-repeat !important; animation: rest 1s linear forwards; }
@keyframes rest { from { background-size: 0 4px; } to { background-size: 100% 4px; } }
#gaze { position: fixed; z-index: 60; left: -20px; top: -20px; width: 40px; height: 40px;
  border: 2px solid var(--accent); border-radius: 50%; box-shadow: 0 0 0 1px var(--surface);
  pointer-events: none; }
.eyed, .eyed button { cursor: none; }
.sheet { display: flex; flex-direction: column; gap: 12px; min-height: 0; }
.sheet p { margin: 0; color: var(--ink-soft); }
#file { flex: 1; min-height: 160px; width: 100%; padding: 14px 16px; border: 1px solid var(--edge);
  border-radius: 10px; background: var(--surface); font: 14px/1.6 var(--mono); resize: none;
  white-space: pre; overflow: auto; }
#file-problems { margin: 0; padding-left: 20px; color: var(--fail); font-size: 14px; }
#file-problems:empty { display: none; }
.buttons { display: flex; flex-wrap: wrap; gap: 8px; }
.buttons button { min-height: 40px; padding: 6px 14px; border: 1px solid var(--rule);
  border-radius: 8px; background: var(--surface); font-size: 14px; }
.buttons button:hover { border-color: var(--muted); }
.lower { flex: 1; min-height: 0; overflow: auto; }
.lower > div { display: grid; gap: 14px; max-width: 1000px; margin: 0 auto; padding: 32px; }
.lower p { margin: 0; max-width: 62ch; color: var(--ink-soft); }
.lower table { width: 100%; border-collapse: collapse; table-layout: fixed; }
.lower th { padding: 8px 4px; font-weight: 400; font-size: 14px; color: var(--muted); }
.lower th:first-child { width: 20%; text-align: left; color: var(--ink); }
.lower tr + tr { border-top: 1px solid var(--line); }
.lower td { height: 40px; text-align: center; line-height: 0; }
.lower i { display: inline-block; width: 12px; height: 12px; border-radius: 50%;
  background: var(--line); }
.lower i.alone { background: var(--ink-soft); }
.lower i.together { background: none; border: 3px solid var(--ink-soft); }
.keyed { display: flex; flex-wrap: wrap; gap: 6px 22px; font-size: 14px; color: var(--muted); }
.keyed i { margin-right: 8px; vertical-align: -1px; }
@media (max-width: 860px) {
  .bar { flex-wrap: wrap; }
  #views { order: 1; flex: 1 0 100%; }
  #views button { flex: 1; }
}
@media (max-width: 700px) {
  .bar { padding-inline: 16px; }
  .find kbd, .ways > span { display: none; }
  .lower tr:first-child th span { display: inline-block; writing-mode: vertical-rl;
    transform: rotate(180deg); }
  .lower th:first-child { width: 30%; }
  .ask-line { gap: 4px; padding: 6px 6px 6px 14px; }
  .entry { font-size: 16px; }
  #languages button { padding-inline: 7px; font-size: 13px; }
}
@media (hover: none) and (pointer: coarse) {
  .tabs button, #voice, .chip, .buttons button { min-height: 44px; }
}
@media (prefers-reduced-motion: reduce) {
  .resting { animation: none; outline: 3px solid var(--accent); }
}
"""
  ## Hold rules of style, each font face as token that build fills.

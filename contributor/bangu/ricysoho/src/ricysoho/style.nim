## ralte le tarmi be ro jbopapri pe `delegations` to `#1605D4 a` toi
##   .i pa drata selgu'a cu cpacu le tarmi ta'i `import ricysoho/style` gi'e punji ri pa `style`
##   .i se ki'u bo ro papri cu mintu lo ka se viska
##   .i la rictaigau cu krasi le pamoi tarmi
##
##   |----------------|----------------------------------------------------------------------------|
##   | lo cmene       | lo smuni                                                                   |
##   |----------------|----------------------------------------------------------------------------|
##   | `STYLE_SHARED` | lo lertai .e lo skari .e lo batke .e lo liste .e lo valsi .e lo merli      |
##   | `STYLE_TREE`   | lo linji .e lo tanxe pe lo tricu                                           |
##   | `STYLE_SIDE`   | lo mlana poi jarco le se cuxna .e le karda pe ri                           |
##   | `CLASS_GROUP`  | lo klesi pe `CSS` pe ro girzu be lo valsi                                  |
##   | `CLASS_MARK`   | lo klesi pe `CSS` pe ro klesi be lo linji                                  |
##   | `HUE_CATEGORY` | le skari be ro klesi be lo linji                                           |
##   |----------------|----------------------------------------------------------------------------|
##
## ni'o le tarmi cu selci'a fi `Nim` gi'e na datnyvei fi `CSS`
##   .i ki'u bo `kinds.nim` pe `curator` na liste `.css`
##   .i ji'a ro skari be le manku tarmi cu se ciska pa roi gi'e jalge pa liste to `II.1` toi
##   .i ji'a va'o lo nu pa cnino klesi cu ponse no skari kei no papri cu se fanva
##   .i jdima fa lo nu no samtci poi jimpe `CSS` cu cipra le selci'a pu lo nu lo papri cu se pixra
##
## ni'o ro lertai pe `STYLE_SHARED` cu ponse pa sinxa poi cfari `@EMBED:`
##   .i le zbasu be pa papri cu basti ro sinxa pa lertai pe le sorcu
##   .i ro papri cu punji lo tarmi pe vo'a ba le vi tarmi
##   .i ki'u bo le porsi be lo javni pe `CSS` cu jdice va'o lo nu re javni cu dunli

{.experimental: "strictFuncs".}

import std/strutils

import ./layers


type  # lo tarmi be lo skari
  Theme* {.pure.} = enum  ## le tarmi be lo gusni ja manku papri
    Light, Dark

  Shade* {.pure.} = enum  ## ro skari ta'i le cmene pe `CSS`
    Background = "bg", Surface = "surface", Ink = "ink", InkSoft = "ink-soft", Muted = "muted",
    Rule = "rule", Line = "line", Edge = "edge", Wash = "wash", Note = "note", Accent = "accent",
    AccentInk = "accent-ink", AccentWash = "accent-wash", Ok = "ok", Fail = "fail",
    FailWash = "fail-wash", FailEdge = "fail-edge", OnFail = "on-fail", Open = "open",
    OpenWash = "open-wash", Predicate = "c-pred", Sumti = "c-sumti", Number = "c-num",
    Tag = "c-tag", Link = "c-link", Bridi = "c-bridi", Shadow = "shadow", SpeedFast = "speed-fast",
    SpeedGood = "speed-good", SpeedFair = "speed-fair", SpeedPoor = "speed-poor",
    WorkTyping = "work-typing", WorkPointing = "work-pointing", WorkScrolling = "work-scrolling",
    WorkControls = "work-controls", WorkReading = "work-reading", WorkDrawing = "work-drawing",
    WorkLoading = "work-loading", WorkBrowser = "work-browser"


const  # lo skari
  SHADES*: array[Shade, array[Theme, string]] = [
    Shade.Background: ["#fbfbfa", "#11141a"],
    Shade.Surface: ["#ffffff", "#181c24"],
    Shade.Ink: ["#1a2130", "#e4e8ef"],
    Shade.InkSoft: ["#3f4859", "#c3cad6"],
    Shade.Muted: ["#5a6475", "#98a2b3"],
    Shade.Rule: ["#ccd3de", "#2f3644"],
    Shade.Line: ["#e6e9ef", "#262c37"],
    Shade.Edge: ["#dde2ea", "#2f3644"],
    Shade.Wash: ["#f7f8fa", "#1d222c"],
    Shade.Note: ["#f3f6fc", "#1c2433"],
    Shade.Accent: ["#2650c4", "#8aa8ff"],
    Shade.AccentInk: ["#1a3a94", "#b9c9ff"],
    Shade.AccentWash: ["#e5ebfa", "#1c2640"],
    Shade.Ok: ["#3d6b2e", "#8fcf7a"],
    Shade.Fail: ["#b3261e", "#ff8b73"],
    Shade.FailWash: ["#fbe8e6", "#3a1f1c"],
    Shade.FailEdge: ["#e8c3be", "#6b3029"],
    Shade.OnFail: ["#ffffff", "#11141a"],
    Shade.Open: ["#8a5300", "#f0c060"],
    Shade.OpenWash: ["#fdf3dc", "#3a3018"],
    Shade.Predicate: ["#277c99", "#77d2f5"],
    Shade.Sumti: ["#991451", "#faa9c1"],
    Shade.Number: ["#524806", "#ebd229"],
    Shade.Tag: ["#418032", "#5cbb45"],
    Shade.Link: ["#513f91", "#9d95d3"],
    Shade.Bridi: ["#5a6475", "#98a2b3"],
    Shade.Shadow: ["rgba(26, 33, 48, .08)", "rgba(0, 0, 0, .35)"],
    Shade.SpeedFast: ["#2a6fc0", "#3d8ee0"],
    Shade.SpeedGood: ["#0f7d55", "#14a06e"],
    Shade.SpeedFair: ["#9a6200", "#bb8215"],
    Shade.SpeedPoor: ["#c0392b", "#d03b3b"],
    Shade.WorkTyping: ["#257de0", "#338ced"],
    Shade.WorkPointing: ["#f47230", "#e76624"],
    Shade.WorkScrolling: ["#00b894", "#00a888"],
    Shade.WorkControls: ["#f2a600", "#d28e05"],
    Shade.WorkReading: ["#ee7fac", "#e24d8b"],
    Shade.WorkDrawing: ["#008a17", "#0aac23"],
    Shade.WorkLoading: ["#6a4ce2", "#9887ef"],
    Shade.WorkBrowser: ["#ec4647", "#eb6263"],
  ]
    ## le skari be lo gusni papri .e le skari be lo manku papri
    ##   .i `Predicate` bi'o `Bridi` cu skari lo girzu be lo valsi .e lo linji
    ##   .i `Speed` cmene lo skari be lo temci be pa pixra
    ##   .i `Work` cmene lo skari be pa klesi be lo nu gunka

  FAMILIES* = [("serif", "\"Noto Serif\", serif"), ("sans", "\"Noto Sans\", sans-serif"),
      ("mono", "\"Commit Mono\", monospace"),
      ("label", "\"Noto Sans\", \"Commit Mono\", sans-serif")]
    ## le cmene pe `CSS` pe ro girzu be lo lertai
    ##   .i `Noto Sans` cu vasru no `●` .e no `○`
    ##   .i se ki'u bo le cmene be lo linji cu pilno `Commit Mono` fi ri to `D1 b` pe `#1256` toi
  FACES = """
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
"""
    ## ro lertai to `X.8` toi
    ##   .i le zbasu be pa papri cu basti ro sinxa le selci'a be pa lertai


const  # lo klesi pe `CSS` pe lo valsi .e lo linji
  CLASS_GROUP*: array[Group, string] = [
    Group.Predicate: "g-pred", Group.Sumti: "g-sumti", Group.Number: "g-num", Group.Tag: "g-tag",
    Group.Link: "g-link", Group.Free: "g-free", Group.Structure: "g-struct",
    Group.Refused: "g-bad",
  ]
    ## lo klesi pe `CSS` pe ro girzu be lo valsi
  CLASS_MARK*: array[Category, string] = [
    Category.Bridi: "thin", Category.Tail: "dot", Category.Sumti: "", Category.Selbri: "",
    Category.Tanru: "", Category.Unit: "half", Category.Clause: "", Category.Abstraction: "",
    Category.Linked: "half", Category.Tagged: "", Category.Tag: "half", Category.Number: "",
    Category.Free: "dash",
  ]
    ## lo klesi pe `CSS` pe le tarmi be ro klesi be lo linji
    ##   .i lo kunti lerpoi cu sinxa lo culno linji
  HUE_CATEGORY*: array[Category, string] = [
    Category.Bridi: "var(--c-bridi)", Category.Tail: "var(--c-bridi)",
    Category.Sumti: "var(--c-sumti)", Category.Selbri: "var(--c-pred)",
    Category.Tanru: "var(--c-pred)", Category.Unit: "var(--c-pred)",
    Category.Clause: "var(--c-link)", Category.Abstraction: "var(--c-link)",
    Category.Linked: "var(--c-link)", Category.Tagged: "var(--c-tag)",
    Category.Tag: "var(--c-tag)", Category.Number: "var(--c-num)", Category.Free: "var(--muted)",
  ]
    ## le skari be ro klesi be lo linji


const  # lo javni pe `CSS`
  BASE = """
html { scrollbar-gutter: stable; }
* { box-sizing: border-box; }
[hidden] { display: none !important; }
summary { counter-increment: none; }
details:not([open])::details-content { content-visibility: visible; display: none; }
body { margin: 0; background: var(--bg); color: var(--ink); font: 15px/1.55 var(--sans); }
button, input { font: inherit; color: inherit; }
@property --bar-room { syntax: "<length>"; inherits: false; initial-value: 72px; }
html { scroll-padding: min(var(--bar-room, 72px), 45vh) 0 96px; }
:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
.page { min-height: 100vh; display: flex; flex-direction: column; }
.hidden-text { position: absolute; width: 1px; height: 1px; overflow: hidden;
  clip-path: inset(50%); white-space: nowrap; }
"""
    ## le papri .e lo selci'a be ri .e le sinxa be lo nu lo batke cu se cuxna
    ##   .i le stuzi be le jitro be lo nu muvdu cu stali va'o lo nu le papri cu cmalu
    ##   .i ki'u bo pa selci'a poi barda binxo cu galfi no ni ganra gi'e muvdu no valsi to `#1561`
    ##       toi
    ##   .i `counter-increment` .e `::details-content` cu fanta lo nu le samtci cu cadzu ro dacti
    ##       pe le papri ca ro nu lo vasru cu cfari ja sisti lo ka se viska to `#1489` toi
    ##   .i le se jdima cu du lo nu lo nu sisku pe le samtci cu na kalri pa `details`
    ##   .i `scroll-padding` cu punji pa linji poi se sisku ku'o le cnita be le gapru linji
    ##   .i `toggleSide` cu ciska `--bar-room` ca lo nu le gapru linji cu cenba le ni clani
    ##   .i `45vh` cu rinka lo nu pa linji poi clani zmadu na catke pa dacti le bartu be le canko
    ##   .i ki'u bo `45vh` `96px` cu sumji pa namcu poi mleca le ni clani be ro canko poi zmadu
    ##       `175px`
    ##   .i `@property` cu fanta lo nu ro dacti pe le papri cu cpacu le namcu
    ##   .i da'i pa nu ciska cu nitcu `14 ms` ne'i pa papri poi vasru 10000 valsi de'i `2027-01-01`
    ##       ne'i `headless Chromium` pe le sabji skami
  BAR = """
.bar { position: sticky; top: 0; z-index: 10; display: flex; align-items: center;
  justify-content: space-between; gap: 12px; min-height: 44px; background: var(--bg);
  padding: 4px max(16px, env(safe-area-inset-right, 0px)) 4px
    max(16px, env(safe-area-inset-left, 0px)); }
@media (min-width: 761px) {
  .bar { padding-inline: max(32px, env(safe-area-inset-left, 0px))
    max(32px, env(safe-area-inset-right, 0px)); }
}
.place { font-size: 12px; line-height: 16px; color: var(--muted); }
.place a { display: inline-block; margin-block: -4px; padding-block: 4px; color: inherit;
  text-underline-offset: 3px; }
.place a:hover { color: var(--accent-ink); }
.place a:focus-visible { outline-offset: -2px; }
.brand { margin: 0; font: 600 15px/1.3 var(--serif); color: var(--muted); }
.tools { display: flex; align-items: center; gap: 14px; }
.chip { display: inline-flex; align-items: center; min-height: 32px; padding: 4px 12px;
  border: 1px solid var(--rule); border-radius: 999px; background: var(--surface);
  color: var(--ink-soft); font-size: 13px; line-height: 1.2; cursor: pointer; }
.chip:hover { border-color: var(--accent); }
.chip input { position: absolute; opacity: 0; width: 1px; height: 1px; margin: 0;
  pointer-events: none; }
.chip:has(input:focus-visible) { outline: 2px solid var(--accent); outline-offset: 2px; }
.chip:has(input:checked), .chip[aria-pressed="true"] { border-color: var(--accent);
  background: var(--accent-wash); color: var(--accent-ink); }
.chips { display: flex; flex-wrap: wrap; gap: 6px; min-width: 0; }
.chips:empty { display: none; }
.status.bad { color: var(--fail); }
.state { display: inline-flex; align-items: center; color: var(--muted); }
.state:has(.status.bad) { color: var(--fail); }
.state:has(.status.bad) .tick { display: none; }
.problems { display: inline-flex; align-items: center; gap: 14px; font-size: 13px; }
.count { display: inline-flex; align-items: center; gap: 6px; min-height: 32px; }
button.count { border: 0; background: none; padding: 0; color: var(--fail); font-size: 13px;
  cursor: pointer; }
button.count:hover { text-decoration: underline; }
.count.open { color: var(--open); }
.find { display: inline-flex; align-items: center; gap: 8px; min-height: 36px;
  padding: 4px 0 4px 8px; border: 0; background: none; color: var(--muted); font-size: 13px;
  cursor: pointer; }
.find:hover { color: var(--ink); }
.notice { margin: 0; font-size: 13px; color: var(--ok); opacity: 0; }
.notice.shown { animation: notice 2.4s ease forwards; }
@keyframes notice { 0%, 75% { opacity: 1; } 100% { opacity: 0; } }
@media (prefers-reduced-motion: reduce) { .notice.shown { animation: none; opacity: 1; } }
"""
    ## le linji poi gapru le selci'a gi'e vasru le cmene .e le se tcidu .e lo batke
  MENU = """
.palette-back { position: fixed; inset: 0; z-index: 40; }
.palette { position: absolute; top: 48px;
  right: max(16px, env(safe-area-inset-right, 0px)); box-sizing: content-box;
  width: min(420px, calc(100% - 32px)); max-height: calc(100vh - 64px);
  display: flex; flex-direction: column; background: var(--surface); border: 1px solid var(--edge);
  border-radius: 14px; box-shadow: 0 18px 50px rgba(26, 33, 48, .18); overflow: hidden; }
@media (min-width: 761px) { .palette { right: max(32px, env(safe-area-inset-right, 0px)); } }
.palette-body { overflow-y: auto; overscroll-behavior: contain; }
.menu { display: grid; grid-template-columns: max-content minmax(0, 1fr); gap: 10px 14px;
  padding: 14px 16px; border-bottom: 1px solid var(--line); }
.menu .label { font-size: 13px; line-height: 32px; color: var(--muted); }
.palette.searched .menu, .palette.searched .about { display: none; }
.menu .chip { max-width: 100%; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.palette .find-row { display: flex; align-items: center; gap: 10px; padding: 14px 16px;
  border-bottom: 1px solid var(--line); color: var(--muted); }
.palette input { flex: 1; min-width: 0; min-height: 34px; border: 0; outline: none;
  background: transparent; color: var(--ink); font: 18px var(--sans); }
.palette kbd, .palette .k { padding: 0; border: 0; background: none; font: 12px/1.32 var(--mono);
  color: var(--muted); white-space: nowrap; }
.menu .chip kbd { margin-left: 8px; }
.menu .chips > kbd { align-self: center; margin-left: 4px; }
.palette-list { display: flex; flex-direction: column; padding: 6px 6px 8px; }
.palette-list .row:focus-visible { outline-offset: -2px; }
.palette .grp { padding: 10px 10px 4px; font-size: 11.5px; font-weight: 600; line-height: normal;
  letter-spacing: .06em; text-transform: uppercase; color: var(--muted); }
.palette .row { display: flex; flex-shrink: 0; justify-content: space-between; align-items: center;
  gap: 12px; min-height: 36px; padding: 7px 10px; border-radius: 8px; font-size: 14px;
  cursor: pointer; }
.palette .row > span:first-child { flex: 1; min-width: 0; }
.palette .row[aria-selected="true"] { background: var(--accent-wash); }
.palette .row.word { flex-direction: column; align-items: flex-start; gap: 4px; }
.palette .word-top { display: flex; justify-content: space-between; align-items: baseline;
  gap: 10px; width: 100%; color: var(--ink-soft); }
.palette .word .title { font: 600 19px var(--serif); }
.palette .definition { font-size: 13px; line-height: 1.5; color: var(--ink-soft); }
.about { padding: 0 16px 14px; border-top: 1px solid var(--line); font-size: 13px;
  color: var(--muted); }
.about summary { padding: 12px 0 0; cursor: pointer; }
.about dl { display: grid; grid-template-columns: max-content minmax(0, 1fr); gap: 6px 12px;
  margin: 12px 0 0; }
.about dt, .about dd { margin: 0; }
.about .legend { margin-top: 12px; }
.about .credit { margin: 12px 0 0; font-size: 12px; line-height: 1.5; }
.about a { color: inherit; }
.tabs { display: flex; gap: 2px; background: var(--wash); border-radius: 8px; padding: 3px; }
.tabs button { border: 0; background: transparent; border-radius: 6px; padding: 5px 12px;
  font-size: 13px; min-height: 30px; color: var(--muted); cursor: pointer; }
.tabs button[aria-selected="true"] { background: var(--surface); color: var(--ink);
  box-shadow: 0 1px 2px rgba(0, 0, 0, .08); }
"""
    ## le liste be lo batke .e lo mupli .e lo skari .e lo krasi
    ##   .i ri cu zvati le pritu ki'u lo nu le prenu cu viska lo nu pa batke cu galfi le selci'a
  WORDS = """
.w { border-radius: 3px; }
.w.g-pred { color: var(--c-pred); } .w.g-sumti { color: var(--c-sumti); }
.w.g-num { color: var(--c-num); } .w.g-tag { color: var(--c-tag); }
.w.g-link { color: var(--c-link); } .w.g-struct { color: var(--muted); }
.w.g-free { color: var(--muted); font-style: italic; }
.w.g-bad { color: var(--fail); text-decoration: wavy underline; }
.w.tail { opacity: .55; }
.sw { width: 18px; height: 6px; border-radius: 3px; display: inline-block; background: var(--k); }
.sw.dash { background: repeating-linear-gradient(90deg, var(--k) 0 4px, transparent 4px 7px); }
.sw.half { background: color-mix(in oklab, var(--k) 55%, var(--surface)); }
.sw.thin { height: 3px; }
"""
    ## le skari be ro girzu be lo valsi .e le sinxa be ro skari
  LEGEND = """
.legend { display: flex; flex-wrap: wrap; gap: 4px 14px; font-size: 13px; margin-top: 6px; }
.legend b { font-weight: 600; }
.legend .key { display: inline-flex; align-items: center; gap: 6px; }
kbd { font: 11px/1.2 var(--mono); color: var(--ink-soft); background: var(--wash);
  border: 1px solid var(--edge); border-bottom-width: 2px; border-radius: 4px; padding: 1px 5px;
  white-space: nowrap; }
@media (hover: none) and (pointer: coarse) {
  .find kbd, .find-row kbd, .menu kbd, .palette-list kbd, .palette-list .k,
  .count kbd { display: none; }
}
@media (prefers-reduced-motion: reduce) { * { transition: none !important; } }
"""
    ## le liste be lo skari .e lo cmene be lo batke pe le skami
    ##   .i lo skami poi lo degji cu jitro ke'a cu ponse no batke
    ##   .i se ki'u bo no cmene be lo batke cu se jarco va'o ti
  PROFILE = """
.frames { position: fixed; right: 16px; bottom: 16px; z-index: 30; width: 320px;
  max-width: calc(100vw - 32px); max-height: calc(100dvh - 32px); overflow-y: auto;
  padding: 8px 10px; background: var(--surface);
  border: 1px solid var(--edge); border-radius: 8px; box-shadow: 0 4px 16px var(--shadow);
  font: 11px var(--mono); color: var(--ink-soft); }
.frames[hidden] { display: none; }
.frames-top { display: flex; justify-content: space-between; align-items: center;
  margin-bottom: 4px; }
.frames-top b { font: 600 12px var(--sans); color: var(--ink); }
.frames canvas { display: block; width: 100%; height: 74px; }
.frames-legend { display: flex; flex-wrap: wrap; justify-content: space-between; gap: 2px 8px;
  margin-top: 4px; }
.frames-legend > * { white-space: nowrap; }
.frames-legend b { font-weight: 600; color: var(--ink); }
.frames-split { display: grid; grid-template-columns: max-content 1fr max-content; gap: 4px 8px;
  align-items: center; margin-top: 8px; }
.frames-row { display: contents; }
.frames-row b { font-weight: 600; color: var(--ink); text-align: right; }
.frames-bar { display: flex; gap: 2px; height: 8px; min-width: 0; }
.frames-bar i { display: block; min-width: 1px; border-radius: 4px; background: var(--work); }
.frames-bar i[hidden] { display: none; }
.frames-tasks { width: 100%; margin-top: 8px; border-collapse: collapse;
  font-variant-numeric: tabular-nums; }
.frames-tasks th { font-weight: 400; color: var(--muted); text-align: right; padding: 0 0 2px; }
.frames-tasks td { text-align: right; padding: 1px 0; color: var(--ink-soft); }
.frames-tasks th:first-child, .frames-tasks td:first-child { text-align: left; }
.frames-tasks th + th, .frames-tasks td + td { padding-left: 8px; }
.frames-tasks td.over { font-weight: 700; color: var(--ink); }
.frames-tasks tbody th { padding: 4px 0 2px; }
.frames-dot { display: inline-block; width: 8px; height: 8px; margin-right: 6px;
  border-radius: 50%; background: var(--work); vertical-align: -1px; }
[data-task="Typing"] { --work: var(--work-typing); }
[data-task="Pointing"] { --work: var(--work-pointing); }
[data-task="Scrolling"] { --work: var(--work-scrolling); }
[data-task="Controls"] { --work: var(--work-controls); }
[data-task="Reading"] { --work: var(--work-reading); }
[data-task="Drawing"] { --work: var(--work-drawing); }
[data-task="Loading"] { --work: var(--work-loading); }
[data-task="Browser"] { --work: var(--work-browser); }
[data-task="Profiling"] { --work: var(--muted); }
[data-task="Untimed"] { --work: var(--line); }
"""
    ## le vreji be lo temci be lo nu gunka
    ##   .i pa linji cu sinxa pa nu gunka gi'e se fendi ja'i lo klesi be ri
    ##   .i le skari be ro klesi cu ckaji le klesi po'o gi'e na ckaji le porsi
    ##   .i `2px` cu sepli lo pagbu poi lamji
    ##   .i le temci poi na se ralte cu se skari le skari be le linji po'o
    ##   .i `curator/tallier` cu merli ro temci
  FORMS = """
.flow { font: 1em/1.3 var(--sans); --surface-flow: var(--bg); }
.editor { --gl-c: 17px; --gl-g: 17px; --gl: calc(var(--gl-c) + var(--gl-g)); }
.brk { display: block; height: 6px; }
.chunk.far { content-visibility: auto; }
.unit.off { overflow: hidden; }
.unit { isolation: isolate; }
.unit.off .tx { white-space: pre-wrap; }
.tk { display: inline-block; vertical-align: top; white-space: nowrap; margin-bottom: 10px; }
.col { display: inline-block; vertical-align: top; position: relative; white-space: pre;
  min-width: calc(var(--n, 0) * var(--gl-ch, 6.5px)); padding-bottom: var(--pb, 0px); }
.col .tx { white-space: pre; min-height: 1.3em; }
.ann { position: absolute; left: 0; right: 0; top: 1.3em; }
.ann > span { display: block; }
.ann .gl { height: 17px; padding-top: 1px; font: 10.5px/13px var(--mono);
  color: var(--muted); white-space: pre; letter-spacing: .02em;
  font-variant-ligatures: common-ligatures contextual; }
.ann .gl.g { color: var(--ink-soft); }
.ann .gl::before { content: attr(data-gl); }
.cell { height: var(--h, 7px); }
.ann > .cell { display: flow-root; }
.cell i { display: block; height: 3px; margin-top: calc((var(--h, 7px) - 3px) / 2);
  background: var(--k); cursor: pointer; }
.cell i.host { position: relative; }
.cell i.thin, .cell i.dot { height: 2px; margin-top: calc((var(--h, 7px) - 2px) / 2); }
.cell i.s { margin-left: 1px; border-top-left-radius: 3px; border-bottom-left-radius: 3px; }
.cell i.e { margin-right: 1px; border-top-right-radius: 3px; border-bottom-right-radius: 3px; }
.unit.chosen .cell i:not(.hl) { opacity: .3; }
.no-gloss { --gl-c: 0px; } .no-gloss .ann .gl.c { display: none; }
.no-english { --gl-g: 0px; } .no-english .ann .gl.g { display: none; }
.no-gloss.no-english .col { min-width: 0; }
.no-bars { --bars: 0; } .no-bars .cell { display: none; }
.cell i b { position: absolute; top: -5px; left: 0; font: 600 10px/13px var(--label);
  letter-spacing: .02em; font-kerning: none; color: var(--k); white-space: pre; z-index: 1;
  pointer-events: none; }
.cell i.thin b, .cell i.dot b { top: -5.5px; }
.cell i b span { background: var(--bg); }
.cell i b span::before { content: attr(data-c); }
.cell i .fill { position: absolute; top: 0; bottom: 0; left: 0; border-radius: 3px;
  background: var(--k); pointer-events: none; }
.cell i.half, .cell i.half .fill {
  background: color-mix(in oklab, var(--k) 55%, var(--bg)); }
.cell i.dash, .cell i.dash .fill {
  background: repeating-linear-gradient(90deg, var(--k) 0 5px, transparent 5px 8px); }
.cell i.dot, .cell i.dot .fill {
  background: repeating-linear-gradient(90deg, var(--k) 0 2px, transparent 2px 5px); }
.cell i.solo { background: none; }
.cell i .more { position: absolute; top: 0; bottom: 0; left: 0; color: var(--k);
  background: radial-gradient(circle closest-side, currentColor 90%, transparent) 0 0 repeat-x;
  pointer-events: none; }
.cell i .more.e { left: auto; }
.cell i.half .more { color: color-mix(in oklab, var(--k) 55%, var(--bg)); }
"""
    ## le linji poi cnita lo valsi
    ##   .i ro valsi cu du pa tanxe be lo selci'a
    ##   .i ro linji .e ro cmene cu zvati lo bartu be le selci'a
    ##   .i `.bars path` pe `pages/tree.html` cu fukpi le tarmi be ro klesi be lo linji
    ##   .i `content-visibility` cu fanta lo nu le skami cu stuzi le selci'a pe pa girzu poi darno
    ##       le se viska to `#1489` toi
    ##   .i `isolation` cu ralte pa liste be lo dacti poi stuzi ne'i ro pagbu
    ##   .i ki'u bo pa nu facki le dacti poi le pevycpu cu zvati ke'a cu na tcidu ro dacti be le
    ##       papri to `#1489` toi
    ##   .i ro sinxa be pa linji cu pixra ta'i le skari be vo'a gi'e cenba no tarmi
    ##   .i `more` cu sinxa pa linji poi le korbi be le papri cu katna ke'a to `#1395` toi
  BOXES = """
.trail { display: flex; flex-wrap: wrap; align-items: center; gap: 4px; font-size: 13px; }
.trail button { border: 1px solid var(--edge); border-radius: 999px; padding: 3px 10px;
  background: var(--surface); color: var(--ink-soft); cursor: pointer; font-size: 13px; }
.trail button:last-child { border-color: var(--accent); background: var(--accent-wash);
  color: var(--accent-ink); }
.trail .sep { color: var(--muted); }
.view { margin: 0; min-height: 0; overflow: auto; }
.boxes .n { display: flex; flex-direction: column; gap: 6px; border: 1px solid var(--edge);
  border-radius: 8px; padding: 6px 8px 8px; background: var(--surface); cursor: pointer; }
.boxes > .n { background: var(--wash); }
.boxes .n.on { border-color: var(--k, var(--edge)); }
.boxes .n.here { border: 2px solid var(--accent); background: var(--note); }
.boxes .r { display: flex; flex-wrap: wrap; gap: 6px; align-items: stretch; }
.boxes .lab { font-size: 12px; color: var(--ink-soft); white-space: nowrap; }
.boxes .rule, .boxes .sm { font: 10.5px/1.4 var(--mono); color: var(--muted); }
.boxes .lf { display: flex; flex-direction: column; align-items: flex-start;
  border: 1px solid var(--line); border-radius: 6px; padding: 4px 8px; background: var(--bg);
  font-size: 16px; cursor: pointer; }
.boxes .n:focus-visible, .boxes .lf:focus-visible { outline: 2px solid var(--accent);
  outline-offset: 2px; }
.nif { font: 12px/1.5 var(--mono); white-space: pre; color: var(--ink-soft); }
.structure .hint { margin: 0; font-size: 13px; color: var(--muted); }
.w.pt { background: var(--accent-wash); }
"""
    ## lo tanxe poi nenri lo tanxe .e le pluta be le se cuxna .e le selci'a be fi `NIF`
  SIDE = """
@property --side-room { syntax: "<length>"; inherits: false; initial-value: 0px; }
html { scroll-padding-bottom: max(96px, var(--side-room, 0px) + 28px); }
.page { --side-structure: clamp(196px, 46vw, 640px); }
.side { position: fixed; inset: 0; z-index: 31; display: none; flex-direction: column;
  justify-content: flex-end; padding: var(--view-top, 0px) 0 var(--view-foot, 0px);
  container-type: inline-size; pointer-events: none; }
.side > * { pointer-events: auto; }
.page.sided .side { display: flex; }
.side-body { max-height: calc(50% - 36px); min-height: 0; overflow-y: auto;
  overscroll-behavior: contain;
  padding: 12px max(16px, env(safe-area-inset-right, 0px))
    calc(12px + max(0px, env(safe-area-inset-bottom, 0px) - var(--view-foot, 0px)))
    max(16px, env(safe-area-inset-left, 0px));
  background: var(--surface); box-shadow: 0 -1px var(--edge), 0 1px var(--edge);
  animation: risen .18s ease-out; }
@keyframes risen { from { transform: translateY(100%); } }
@media (min-width: 761px) {
  .side-body { padding-inline: max(32px, env(safe-area-inset-left, 0px))
    max(32px, env(safe-area-inset-right, 0px)); }
  .frames { bottom: calc(var(--side-room, 0px) + 16px);
    max-height: calc(100dvh - var(--side-room, 0px) - 32px); }
}
.page.structured .side { inset: 0 0 0 auto; width: var(--side-structure);
  justify-content: flex-start; pointer-events: auto;
  background: var(--surface); border-left: 1px solid var(--edge); animation: slid .18s ease-out; }
@keyframes slid { from { transform: translateX(100%); } }
.page.structured .side-body { max-height: none; box-shadow: none; animation: none;
  padding: 14px calc(20px + env(safe-area-inset-right, 0px)) 20px 20px; }
@container (max-width: 300px) { .page.structured .side-body { padding: 12px 12px 16px; } }
@media (max-width: 760px) {
  .page.structured .side { overflow-y: auto; overscroll-behavior: contain; }
  .page.structured .side-body { flex: none; overflow: visible; }
}
@media (prefers-reduced-motion: reduce) {
  .side-body, .page.structured .side { animation: none; }
}
.page.structured .bar { flex-wrap: wrap; padding-right: calc(var(--side-structure) + 16px); }
.page.structured .bar .place { white-space: normal; }
.page.structured .tools { flex-wrap: wrap; }
@media (max-width: 480px) {
  .page.structured .bar { padding-left: 8px; padding-right: calc(var(--side-structure) + 8px); }
}
.page.cut.deep .work { padding-right: calc(var(--side-structure) + 20px); }
@media (min-width: 761px) {
  .page.structured .frames { right: calc(var(--side-structure) + 16px); }
}
.start { position: sticky; bottom: 0; margin: 16px 0 0; padding: 8px 0; background: var(--bg);
  font-size: 14px; line-height: 1.6; color: var(--muted); }
.page.met .start { display: none; }
@media (hover: none) and (pointer: coarse) { .start .hint { display: none; } }
"""
    ## lo mlana poi jarco le se cuxna to `#1920` toi
    ##   .i ri zvati le dizlo be le canko gi'e ponse le mulno ni ganra
    ##   .i se ki'u bo no linji cu se katna
    ##   .i `.sided` cu sinxa lo nu ri kalri
    ##   .i `.met` cu sinxa lo nu da pu se cuxna
    ##   .i `sidebar.nim` cu punji le re klesi
    ##
    ## ni'o `.side` cu du le mulno canko gi'e na se viska gi'e na cpacu lo nu samcu'a
    ##   .i `.side-body` cu du le pagbu poi le prenu cu viska ke'a
    ##   .i se ki'u bo le ni `.side` cu clani cu du le ni le canko cu clani
    ##   .i `calc(50% - 36px)` cu du le xadba be le canlu poi zvati le cnita be le gapru linji
    ##   .i ki'u bo `36px` cu du le xadba be `72px` poi pa linji be le gapru linji cu nitcu ke'a
    ##   .i ta'i la'e di'u le selci'a cu ponse su'o le xadba be le canlu
    ##   .i `--view-foot` cu punji le mlana le gapru be le jbobatke pe pa fonxa to `sidebar.nim` toi
    ##   .i le canlu poi zvati le cnita be le mlana cu jarco le selci'a
    ##   .i ki'u bo da'i pa nu srera smadi cu mipri le xadba be le canko
    ##   .i `--side-room` cu du le ni le mlana cu gapru le dizlo be le canko
    ##   .i pa dacti poi le samtci cu muvdu le papri ke'a cu zvati le gapru be le mlana ja'i ri
    ##   .i `28px` cu du `GAP_EDGE` pe `sidebar.nim`
    ##   .i pa drata dacti poi zvati le dizlo be le canko cu cpacu le namcu ta'i le klesi po'u
    ##       `.floating`
    ##   .i `32px` .e `16px` cu du le canlu poi le gapru linji cu ponse ke'a fi le korbi
    ##   .i `env` cu zmadu gau ri ne'i pa fonxa poi le korbi be ke'a cu se katna
    ##
    ## ni'o `.structured` cu sinxa lo nu le mlana cu vasru pa tricu
    ##   .i ca la'e di'u ri zvati le pritu be le canko gi'e clani le mulno se viska
    ##   .i ki'u bo pa tricu cu clani gi'e na ganra
    ##   .i `.cut` .e `.deep` cu sinxa lo nu ro linji cu se katna le korbi be ri
    ##   .i la rictaigau cu punji le ci klesi
    ##   .i le gapru linji ka'e ponse so'o porsi ca la'e di'u
    ##   .i ki'u bo da'i le mlana cu gapru pa batke be ri ne'i pa fonxa
    ##   .i pa cmalu mlana cu se muvdu ta'i pa pagbu
    ##   .i ki'u bo ca la'e di'u le karda cu ka'e klama ro stuzi be le mlana
    ##   .i no nu gasnu cu galfi `--side-structure`
    ##   .i ki'u bo ri klama ro dacti pe `.page`
    ##   .i se ki'u bo pa nu galfi cu rinka lo nu le skami cu jdice le tarmi be ro valsi za'u re'u
    ##
    ## ni'o `z-index` cu zmadu le namcu be `.frames` po'o
    ##   .i ki'u bo ne'i pa cmalu canko le re tanxe cu cpana
    ##   .i ne'i pa ganra canko `.frames` cu zvati le gapru be le mlana
    ##   .i pa valsi poi ganra zmadu le canlu be pa linji cu se jitro le papri
  CARD = """
:where(.side .card) {
  display: flex; flex-direction: column; gap: 8px; overflow-wrap: anywhere;
  :where(*) { margin: 0; }
  .top { display: flex; justify-content: space-between; align-items: flex-start; gap: 12px; }
  .titles { display: flex; flex-wrap: wrap; align-items: baseline; gap: 2px 12px; min-width: 0; }
  .title { font: 600 24px/1.25 var(--serif); quotes: none; background: none; }
  .title:where(.long), :where(li) q, :where(.places .filler) button { display: -webkit-box;
    -webkit-box-orient: vertical; -webkit-line-clamp: 2; overflow: hidden; }
  .title:where(.long) { font-size: 18px; }
  .kind { font-size: 13px; color: var(--muted); }
  .close { flex: none; display: inline-flex; align-items: center; justify-content: center; gap: 8px;
    min-width: 36px; height: 36px; padding: 0 8px; margin: -3px -8px -3px 0; border: 0;
    border-radius: 8px; background: transparent; color: var(--muted); font-size: 20px;
    line-height: 1; cursor: pointer; }
  .close:hover { background: var(--wash); }
  .meaning { font-size: 15px; line-height: 1.55; }
  .key { font: 19px/1.4 var(--serif); }
  .key:where(.none) { color: var(--muted); font-size: 16px; }
  .parts { display: flex; flex-direction: column; gap: 2px; }
  .part { font-size: 14px; color: var(--muted); }
  :where(.part) b { font-weight: 600; }
  .heading { display: block; font-size: 12px; font-weight: 600; letter-spacing: .06em;
    text-transform: uppercase; color: var(--muted); }
  .places { width: 100%; border-collapse: collapse; font-size: 14px; }
  :where(.places) caption { position: absolute; width: 1px; height: 1px; overflow: hidden;
    clip-path: inset(50%); }
  :where(.places) th { text-align: left; width: 42px; padding: 2px 8px 2px 0;
    font: 12px/21px var(--mono); color: var(--muted); vertical-align: top; white-space: nowrap; }
  :where(.places) td { padding: 2px 8px 2px 0; line-height: 21px; vertical-align: top; }
  :where(.places td).name { color: var(--ink-soft); width: 108px; }
  :where(.places td).none { color: var(--muted); font-style: italic; }
  :where(.places td).filler { font-weight: 600; color: var(--c-sumti); }
  :where(.places .filler) button { font: inherit; color: inherit;
    background: none; border: 0; padding: 0; cursor: pointer; text-align: left; }
  :where(.places .filler) button:hover { text-decoration: underline; }
  .note { font-size: 14px; line-height: 1.55; background: var(--note);
    border-radius: 8px; padding: 10px 12px; }
  :where(.note) p + p { margin-top: 6px; }
  ol { list-style: none; padding: 0; display: flex; flex-direction: column; }
  li:where(:has(> .sw)) { display: grid; grid-template-columns: 22px minmax(0, 1fr); gap: 2px 8px;
    align-items: baseline; padding: 6px 0; border-top: 1px solid var(--line); font-size: 14px;
    line-height: 1.45; cursor: pointer; }
  :where(li:has(> .sw):hover) .kind, :where(li:has(> .sw):hover) b { text-decoration: underline; }
  :where(li) .sw { align-self: center; }
  :where(li) .sw:where(.dotted) { width: 5px; height: 5px; border-radius: 50%;
    background: var(--rule); justify-self: center; }
  :where(li) .top { display: flex; flex-wrap: wrap; justify-content: flex-start;
    align-items: baseline; gap: 2px 8px; }
  :where(li) .kind { font-weight: 600; font-size: 14px; color: var(--ink); }
  :where(li) q { font: 12.5px/1.4 var(--mono); quotes: none; }
  :where(li) .sel { font: 12px/1 var(--mono); color: var(--muted); }
  :where(li) .en, :where(li) .what { display: block; color: var(--muted); }
  :where(li .top) .en { display: inline; }
  .path { display: flex; flex-wrap: wrap; align-items: baseline; gap: 0 8px; font-size: 13px;
    color: var(--muted); }
  :where(.path) button { min-height: 24px; padding: 0; border: 0; background: none;
    color: var(--ink-soft); font-size: 13px; text-decoration: underline;
    text-decoration-color: var(--rule); text-underline-offset: 3px; cursor: pointer; }
  :where(.path) button:hover { color: var(--accent-ink); text-decoration-color: currentColor; }
  .actions { display: flex; flex-wrap: wrap; gap: 0 16px; }
  :where(.actions) button { display: inline-flex; align-items: center; gap: 8px; min-height: 32px;
    padding: 4px 0; border: 0; background: none; color: var(--ink-soft); font-size: 13px;
    cursor: pointer; }
  :where(.actions) button:hover { color: var(--accent-ink); }
  &:where(.problem) .title { font-size: 20px; color: var(--fail); }
  .waited { font-size: 14px; line-height: 1.55; color: var(--ink-soft); }
  :where(.waited) .heading { margin-bottom: 4px; }
  :where(.actions) .danger { padding: 4px 12px; border-radius: 8px; background: var(--fail);
    color: var(--on-fail); }
  :where(.actions .danger) kbd { border-color: currentColor; background: none; color: inherit; }
  :where(.actions) .danger:hover { color: var(--on-fail); filter: brightness(1.08); }
  .raw { font: 11.5px/1.6 var(--mono); color: var(--muted); }
  .entry { font-size: 13px; color: var(--muted); }
  :where(.entry) summary { cursor: pointer; min-height: 28px; }
  :where(.entry) p { margin: 6px 0 0; line-height: 1.5; }
  :where(.entry) .credit { font-size: 11px; }
}
:where(.side .card:not([hidden]) + .card) { margin-top: 24px; padding-top: 16px;
  border-top: 1px solid var(--line); }
@container (min-width: 740px) {
  .side-body { display: flex; gap: 40px; align-items: flex-start; }
  :where(.side .card, .side .card:not([hidden]) + .card) { margin-top: 0; padding-top: 0;
    border-top: 0; }
  :where(.side .card) {
    position: relative; display: block; flex: 1 1 0; min-width: 0; columns: 2;
    column-gap: 40px; padding-right: 76px;
    > :where(* + *) { margin-top: 6px; }
    > :where(.raw) { column-span: all; }
    .close { position: absolute; right: 0; margin-right: 0; }
    .heading { break-after: avoid; }
    :where(.titles, .parts, .places, .note, li, .waited, .path, .actions) { break-inside: avoid; }
  }
}
@container (min-width: 1200px) {
  :where(.side .card) {
    columns: 3;
    > :where(.top, .key, .meaning, .parts) + :where(:not(.top, .key, .meaning, .parts, .raw)) {
      break-before: column; margin-top: 0; }
  }
}
@container (min-width: 740px) {
  :where(.side .card:not([hidden]) ~ .card, .side .card:has(~ .card:not([hidden]))) {
    columns: auto;
    > :where(* + *) { margin-top: 6px; }
  }
}
@container (max-width: 300px) {
  :where(.side .card) {
    .title { font-size: 22px; }
    .title:where(.long) { font-size: 18px; }
    .key:where(:not(.none)) { font-size: 17px; }
    .places { display: grid; column-gap: 6px;
      grid-template-columns: minmax(20px, max-content) minmax(0, 1fr); }
    :where(.places) tbody { display: contents; }
    :where(.places) tr { display: grid; grid-column: 1 / -1; grid-template-columns: subgrid;
      padding: 2px 0; }
    :where(.places) th, :where(.places) td { padding: 0; width: auto; }
    :where(.places td).name { width: auto; }
    :where(.places) td + td { grid-column: 2; }
  }
}
@media (max-width: 760px) {
  :where(.side .card) {
    .close { min-width: 44px; height: 44px; margin-block: -7px; }
  }
}
@media (hover: none) and (pointer: coarse) {
  :where(.side .card) {
    kbd { display: none; }
  }
}
"""
    ## le karda poi zvati le mlana gi'e ctuca fi pa valsi .a pa linji .a pa srera
    ##   .i le ni ganra be le mlana cu jdice le tarmi be ri
    ##   .i se ki'u bo pa fonxa .e pa cmalu canko .e pa tricu cu pilno le mintu javni
    ##
    ## ni'o pa ganra mlana cu dunda so'o kamju le karda
    ##   .i ki'u bo ca la'e di'u le mlana cu tordu gi'e mipri no so'i linji
    ##   .i `columns` cu fatri ro dacti ja'e lo nu le ni clani be ro kamju cu simsa
    ##   .i se to'e cuxna fa `grid`
    ##   .i ki'u bo pa karda ka'e ponse so'o dacti poi skicu le valsi
    ##   .i da'i ne'i `grid` le re dacti cu cpana simxu
    ##   .i `740px` cu dunda su'o `280px` ro kamju be fi re mei
    ##   .i `1200px` cu dunda su'o `320px` ro kamju be fi ci mei
    ##   .i ne'i ci kamju le pamoi kamju cu vasru le cmene .e le smuni po'o to `break-before` toi
    ##   .i ne'i re kamju no kamju cu se jitro
    ##   .i ki'u bo da'i le pamoi kamju cu kunti
    ##   .i ji'a le remoi kamju cu clani
    ##   .i `76px` cu du le canlu be le batke poi ganlo
    ##
    ## ni'o re karda ka'e zvati pa mlana
    ##   .i ne'i pa ganra mlana ri cu lamji gi'e ponse pa kamju ro ri
    ##   .i ki'u bo da'i le remoi cu zvati le cnita be le korbi be le mlana gi'e se ki'u bo se mipri
    ##   .i ne'i pa cmalu mlana le remoi cu cnita le pamoi
    ##   .i la tsicrepu cu jarco pa valsi pagbu .e lo temci
    ##
    ## ni'o pa clani se sitna cu sisti ba re linji to `-webkit-line-clamp` toi
    ##   .i ki'u bo le selci'a cu jarco le mulno se sitna
    ##   .i ki'u ji'a bo da'i pa clani se sitna cu catke le drata pagbu le bartu be le mlana
    ##
    ## ni'o le cmene be `.places` cu stali fi le samtci poi tcidu fi lo voksa po'o
    ##   .i ki'u bo le namcu be ro stuzi cu cusku le mintu
    ##   .i ne'i pa cmalu mlana le pamoi kamju be `.places` cu ganra le traji cmene mu'u `cus1`
    ##   .i `overflow-wrap` cu klama ro pagbu be le karda
    ##   .i ki'u bo pa clani valsi cu ka'e zmadu pa cmalu mlana
    ##   .i `nowrap` cu ralte ro cmene mu'u `cus1` pa linji
    ##   .i ki'u bo da'i `overflow-wrap` cu katna pa cmene poi ganra zmadu le kamju
    ##   .i `21px` cu punji le cmene .e le valsi be pa stuzi le mintu linji
    ##   .i ki'u bo `baseline` na gunka ne'i `columns` ne'i `Chromium`
    ##
    ## ni'o `:where` cu dunda no ni jinga
    ##   .i ro javni ti cu cmene su'e pa klesi bartu `:where`
    ##   .i se ki'u bo pa javni pe pa papri cu jinga va'o lo nu ri bavla'i gi'e cmene pa klesi
    ##   .i `.key` cu bavla'i `.meaning` ki'u lo nu pa linji pe pa papri cu ponse le re klesi


func toVariables(theme: Theme, indent: string): string =
  ## ciska ro skari be pa tarmi ta'i `CSS`
  for shade in Shade: result.add indent & "--" & $shade & ": " & SHADES[shade][theme] & ";\n"


func toColors(): string =
  ## ciska ro skari .e ro girzu be lo lertai ta'i `CSS`
  ##   .i lo manku tarmi cu fasnu va'o lo nu le skami .a `data-theme` cu cpedu ri
  result = ":root {\n" & Theme.Light.toVariables("  ")
  for (name, family) in FAMILIES: result.add "  --" & name & ": " & family & ";\n"
  result.add "}\n@media (prefers-color-scheme: dark) {\n  :root:not([data-theme=\"light\"]) {\n"
  result.add "    color-scheme: dark;\n" & Theme.Dark.toVariables("    ") & "  }\n}\n"
  result.add ":root[data-theme=\"dark\"] {\n  color-scheme: dark;\n"
  result.add Theme.Dark.toVariables("  ") & "}\n"


const  # lo tarmi poi lo papri cu cpacu ke'a
  STYLE_SHARED* = [FACES, toColors(), BASE, BAR, MENU, WORDS, LEGEND, PROFILE].join
    ## le tarmi be ro papri
  STYLE_TREE* = [FORMS, BOXES].join
    ## le tarmi be lo linji .e lo tanxe pe lo tricu
    ##   .i ti sepli ki'u lo nu re papri po'o cu pixra lo tricu
  STYLE_SIDE* = [SIDE, CARD].join
    ## le tarmi be lo mlana poi jarco le se cuxna
    ##   .i ti sepli ki'u lo nu le papri pe lo tricu cu ponse no se cuxna

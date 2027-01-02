## Write page of app as one whole file, which app carries and shows in view of browser.
##
##   Usage: `page <dir>` reads `<dir>/phone.js` and writes `<dir>/phone.html`.
##   Every word comes from table of recorder, and script writes those that change.
##   It says which app it is under its title, so person knows whether newer one is there.
##   Page is made for phone that is held upright: one column, and each control wide as thumb.
##   Cards of bands are written by script, since nobody knows how many bands join.
##   List of bands to add stands above cards while it holds any.
##     So next one comes under finger that added last one, and no card pushes list away.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strformat]

import ./manifest
import ../capture/bands
import ../design/page
import ../recorder/words


const
  LANGUAGE_PAGE = Language.English  ## Name language of page, as `view.nim` does.
  SHEET = """<style>
body { padding: 1rem 1rem 2.5rem; }
[hidden] { display: none !important; }
main { max-width: 32rem; margin: 0 auto; display: grid; gap: 1rem; }
h1 { font-size: 1.5rem; margin: 0; }
p { margin: 0; }
button, select { font: 500 0.95rem/1.2 var(--sans); color: var(--ink); background: var(--card);
  border: 1px solid var(--rule-strong); border-radius: 8px; padding: 0.75rem 0.9rem;
  min-height: 3rem; max-width: 100%; }
button:disabled, select:disabled { opacity: 0.45; }
:focus-visible { outline: 2px solid var(--ink); outline-offset: 2px; }
.lede, .stand, .state, .hint { color: var(--dim); font-size: 0.9rem; }
.stand { font: 0.8rem/1.5 var(--mono); }
.go { width: 100%; font-size: 1.15rem; font-weight: 600; min-height: 4rem;
  background: var(--ink); color: var(--paper); border-color: var(--ink); }
[data-phase="Recording"] .go { background: #c02626; border-color: #c02626; color: #fff; }
[data-phase="Waiting"] .go { background: var(--card); color: var(--ink); font-size: 0.95rem;
  min-height: 3rem; }
[data-phase="Waiting"] .stand { font: 600 1rem/1.4 var(--sans); color: var(--ink); }
.elapsed { font: 600 2rem/1 var(--mono); font-variant-numeric: tabular-nums; text-align: center; }
.elapsed:empty { display: none; }
.pair { display: flex; flex-wrap: wrap; gap: 0.6rem; }
.pair > * { flex: 1 1 8rem; }
.notice { padding: 0.8rem 1rem; border-radius: 8px; background: var(--card);
  border: 1px solid var(--right); border-left-width: 4px; overflow-wrap: anywhere; }
.kept { padding: 0.8rem 1rem; border-radius: 8px; background: var(--wash);
  overflow-wrap: anywhere; font-size: 0.9rem; }
.kept ul { margin: 0.4rem 0 0; padding-left: 1.1rem; }
.card { margin: 0; border: 1px solid var(--rule); border-radius: 12px; background: var(--card);
  padding: 0.7rem 0.9rem; display: grid; gap: 0.5rem; min-width: 0; }
.row { display: flex; align-items: center; gap: 0.6rem; flex-wrap: wrap; margin: 0; }
.row > select { flex: 1 1 10rem; min-width: 0; }
.light { width: 1.1rem; height: 1.1rem; border-radius: 50%; flex: none;
  background: var(--light); box-shadow: 0 0 0 1px var(--rule-strong); }
[data-standing="Linked"] .light { box-shadow: 0 0 0 1px var(--rule-strong),
  0 0 0.8rem var(--light); }
.name { font: 0.75rem/1.2 var(--mono); color: var(--dim); flex: none; }
.strip { display: block; width: 100%; height: 3.25rem; border-radius: 6px;
  background: var(--wash); color: var(--left); }
.sound { color: var(--faint); }
.ends { display: flex; flex-wrap: wrap; align-items: center; gap: 0.3rem 0.8rem; }
.ends > :first-child { flex: 1 1 8rem; min-width: 0; overflow-wrap: anywhere; }
[data-standing="Broken"] .state { color: var(--ink); font-weight: 600; }
[data-finds="true"] #cards, [data-finds="true"] details { order: 1; }
details { border-top: 1px solid var(--rule); padding-top: 0.6rem; }
summary { min-height: 3rem; display: flex; align-items: center; color: var(--dim); }
.sets { display: grid; gap: 0.8rem; }
.sets label { display: flex; flex-wrap: wrap; gap: 0.6rem; align-items: center;
  font-size: 0.92rem; }
.sets input { width: 1.4rem; height: 1.4rem; flex: none; }
</style>"""
    ## Hold style that page of app adds to shared one.


func say(message: Message): string = LUT_WORDS_BY_MESSAGE[message][LANGUAGE_PAGE].escapeMarkup
  ## Get words of message as markup.


func document(script: string): string =
  ## Write whole page round its script.
  var rests = ""
  for minutes in [15, 30, 60, 120, 240, 480]:
    rests.add &"""<option value="{minutes}">{LANGUAGE_PAGE.restShown(minutes)}</option>"""
  &"""<!doctype html>
<html lang="{LANGUAGE_PAGE}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{Message.Recorder.say}</title>
</head>
<body>
{STYLE}{SHEET}
<main>
<h1 id="title">{Message.Recorder.say}</h1>
<p class="stand" id="version">{LANGUAGE_PAGE.versionShown(VERSION_APP, PROGRAM_BAND)}</p>
<p class="lede" id="lede">{Message.LedeNight.say}</p>
<p class="notice" id="notice" role="alert" hidden></p>
<div class="elapsed" id="elapsed"></div>
<button type="button" class="go" id="go"></button>
<p class="stand" id="stand" role="status" hidden></p>
<p class="hint" id="muted" hidden></p>
<div class="pair" id="films"><button type="button" id="film"></button>
  <button type="button" id="wide" hidden></button></div>
<div class="sets" id="placing">
  <label><input type="checkbox" id="place"> {Message.KeepPlace.say}</label></div>
<div class="kept" id="kept" hidden><p id="kept-line"></p>
  <p id="kept-muted" hidden></p><ul id="kept-bands"></ul></div>
<div id="cards" class="sets"></div>
<section class="card" id="search">
  <p class="hint" id="search-line"></p>
  <div id="heard" class="sets"></div>
  <button type="button" id="look"></button>
</section>
<details><summary>{Message.More.say}</summary><div class="sets">
  <label>{Message.BandsSleep.say} <select id="rest">{rests}</select></label>
  <div class="pair"><button type="button" id="copy">{Message.CopyLog.say}</button>
    <button type="button" id="forget">{Message.StartLogAnew.say}</button></div>
</div></details>
</main>
<script>
{script}
</script>
</body>
</html>
"""


when isMainModule:
  doAssert paramCount() == 1, "Usage: page <dir>; got `" & $paramCount() & "` arguments."
  writeFile(paramStr(1) / "phone.html", readFile(paramStr(1) / "phone.js").document)
  echo "wrote ", paramStr(1) / "phone.html"

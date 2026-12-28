## Write recorder as one whole file, which person opens from disk.
##
##   Usage: `page <dir>` reads `<dir>/recorder.js` and writes `<dir>/recorder.html`.
##   File is whole document, where each other page here is fragment that host wraps.
##     Browser lets no page that claude.ai serves reach Bluetooth, so nobody hosts this one.
##   Every word comes from `words`, and script writes those that change.
##   Cards stand as wrists of both, which script changes as person chooses (`places`).
##   Font faces are put in by verb `pages`, as in every other page (`tools/build.nim`, `dress`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[os, strformat]

import ./[places, words]
import ../design/page


const
  LANGUAGE_PAGE = Language.English  ## Name language of page, as `recorder.nim` does.
  STEPS = [Message.StepConnect, Message.StepFilm, Message.StepClap, Message.StepDance,
           Message.StepSend]
  SHEET = """<style>
body { padding: 1.5rem 1.25rem 3rem; }
[hidden] { display: none !important; }
main { max-width: 62rem; margin: 0 auto; }
h1 { margin: 0; }
h2 { font-size: 1.05rem; margin: 0; letter-spacing: -0.01em; }
button, select { font: 500 0.88rem/1.2 var(--sans); color: var(--ink); background: var(--card);
  border: 1px solid var(--rule-strong); border-radius: 6px; padding: 0.5rem 0.8rem;
  max-width: 100%; }
button { cursor: pointer; }
button:hover:not(:disabled) { border-color: var(--ink); }
button:disabled, select:disabled { opacity: 0.45; cursor: default; }
:focus-visible { outline: 2px solid var(--ink); outline-offset: 2px; }
.lede { color: var(--dim); max-width: 44rem; margin: 0.6rem 0 0; }
.steps { margin: 0.9rem 0 0; padding-left: 1.2rem; max-width: 44rem; font-size: 0.92rem; }
.steps li { margin: 0.2rem 0; }
.trouble { margin: 1rem 0 0; padding: 0.8rem 1rem; border-radius: 6px; max-width: 44rem;
  background: var(--card); border: 1px solid var(--right); border-left-width: 4px; }
.bar { position: sticky; top: 0; z-index: 1; display: flex; flex-wrap: wrap; gap: 0.5rem 1rem;
  align-items: center; margin: 1.25rem 0 1rem; padding: 0.75rem 0; background: var(--paper);
  border-bottom: 1px solid var(--rule); }
.start { font-weight: 600; font-size: 1rem; padding: 0.7rem 1.2rem; background: var(--ink);
  color: var(--paper); border-color: var(--ink); min-width: 11rem; }
[data-recorder="Recording"] .start { background: #c02626; border-color: #c02626; color: #fff; }
.elapsed { font: 600 1.5rem/1 var(--mono); font-variant-numeric: tabular-nums; }
.elapsed:empty { display: none; }
.wearing { margin-left: auto; font-size: 0.88rem; color: var(--dim); max-width: 100%; }
.saved { color: var(--dim); font-size: 0.9rem; overflow-wrap: anywhere; }
.cards { display: grid; gap: 1rem;
  grid-template-columns: repeat(auto-fit, minmax(min(19rem, 100%), 1fr)); }
@media (min-width: 44rem) { .cards { grid-template-columns: 1fr 1fr; } }
.card { border: 1px solid var(--rule); border-radius: 10px; background: var(--card);
  padding: 0.9rem 1rem 1rem; min-width: 0; margin: 0; }
.top { display: flex; align-items: center; gap: 0.6rem; border: 0; margin: 0; padding: 0; }
.light { width: 0.95rem; height: 0.95rem; border-radius: 50%; flex: none;
  box-shadow: 0 0 0 1px var(--rule-strong); }
[data-standing="Linked"] .light { box-shadow: 0 0 0 1px var(--rule-strong),
  0 0 0.7rem var(--light); }
.name { margin-left: auto; font: 0.75rem/1.2 var(--mono); color: var(--dim); }
.strip { display: block; width: 100%; height: 6.5rem; margin: 0.7rem 0 0.5rem;
  border-radius: 5px; background: var(--wash); }
.state { margin: 0; font-size: 0.88rem; color: var(--dim); min-height: 1.4rem; }
.state:empty { display: none; }
.facts { margin: 0; padding: 0; list-style: none; display: flex; flex-wrap: wrap;
  gap: 0.1rem 1.1rem; font: 0.78rem/1.5 var(--mono); color: var(--dim); }
[data-is-wrong="true"] { color: var(--right); font-weight: 600; }
.acts { display: flex; flex-wrap: wrap; align-items: center; gap: 0.6rem; margin-top: 0.7rem; }
.acts label { font-size: 0.85rem; color: var(--dim); display: flex; flex-wrap: wrap;
  align-items: center; gap: 0.5rem; max-width: 100%; }
.keys { display: flex; flex-wrap: wrap; gap: 0.3rem 1.4rem; margin: 0.9rem 0 0;
  font-size: 0.85rem; color: var(--dim); }
.keys span::before { content: ""; display: inline-block; width: 0.8rem; height: 0.8rem;
  border-radius: 2px; margin-right: 0.4rem; vertical-align: -0.08rem; }
.key-turn::before { background: linear-gradient(135deg, var(--left) 50%, var(--right) 50%); }
.key-sound::before { background: var(--faint); }
.light { background: var(--light); }
[data-limb="1"] .strip { color: #2f62c8; } [data-limb="2"] .strip { color: #1f8bbf; }
[data-limb="3"] .strip { color: #c43a35; } [data-limb="4"] .strip { color: #c9762a; }
[data-limb="5"] .strip { color: #7a45c9; } [data-limb="6"] .strip { color: #23935a; }
.sound { color: var(--faint); }
@media (prefers-color-scheme: dark) {
  [data-limb="1"] .strip { color: #7ea6ff; } [data-limb="2"] .strip { color: #6cc7ee; }
  [data-limb="3"] .strip { color: #ff8a80; } [data-limb="4"] .strip { color: #f5ad66; }
  [data-limb="5"] .strip { color: #b795f5; } [data-limb="6"] .strip { color: #6fd6a0; }
}
</style>"""
    ## Hold style that recorder adds to shared one.
    ##   Strip has colour near light of its band, dark or bright enough to read on page.


func say(message: Message): string = LUT_WORDS_BY_MESSAGE[message][LANGUAGE_PAGE].escapeMarkup
  ## Get words of message as markup.


func markup(place: Place): string =
  ## Write card, with no band on it yet; script writes names that change with choice.
  var options = ""
  for other in Place:
    let chosen = if other == place: " selected" else: ""
    options.add &"""<option value="{ord(other)}" id="{place.id("to-" & $ord(other))}"{chosen}>""" &
        "</option>"
  &"""
<section class="card" id="{place.id("card")}" data-standing="Empty">
  <div class="top"><span class="light"></span><h2 id="{place.id("limb")}"></h2>
    <span class="name" id="{place.id("name")}"></span></div>
  <canvas class="strip" id="{place.id("strip")}" role="img"></canvas>
  <span class="sound" id="{place.id("sound")}" hidden></span>
  <p class="state" id="{place.id("state")}" role="status"></p>
  <ul class="facts" id="{place.id("facts")}" hidden><li id="{place.id("readings")}"></li>
    <li id="{place.id("lost")}"></li><li id="{place.id("behind")}"></li></ul>
  <div class="acts"><button type="button" id="{place.id("connect")}">{Message.Connect.say}</button>
    <label id="{place.id("where")}" hidden>{Message.WornOn.say}
      <select id="{place.id("move")}">{options}</select></label>
    <button type="button" id="{place.id("remove")}" hidden>{Message.Remove.say}</button></div>
</section>
"""


func document(script: string): string =
  ## Write whole page round its script.
  var steps, cards, wearings = ""
  for step in STEPS: steps.add &"<li>{step.say}</li>"
  for place in Place: cards.add place.markup
  for wearing in Wearing:
    let name = LUT_MESSAGE_BY_WEARING[wearing].say
    wearings.add &"""<option value="{ord(wearing)}">{name}</option>"""
  let name = LUT_WORDS_BY_MESSAGE[Message.Recorder][LANGUAGE_PAGE]
  &"""<!doctype html>
<html lang="{LANGUAGE_PAGE}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{name.toTitle.escapeMarkup}</title>
</head>
<body>
{STYLE}{SHEET}
<main>
<h1>{name.toTitle.escapeMarkup}</h1>
<p class="lede">{Message.Lede.say}</p>
<p class="trouble" id="trouble" role="alert" hidden></p>
<ol class="steps">{steps}</ol>
<div class="bar">
  <button type="button" class="start" id="start" disabled>{Message.Start.say}</button>
  <span class="elapsed" id="elapsed"></span><span class="saved" id="saved" role="status"></span>
  <button type="button" id="again" hidden>{Message.SaveAgain.say}</button>
  <label class="wearing">{Message.Wearing.say} <select id="wearing">{wearings}</select></label>
</div>
<div class="cards">{cards}</div>
<p class="keys"><span class="key-turn">{Message.Turn.say}</span>
  <span class="key-sound">{Message.Sound.say}</span></p>
</main>
<script>
{script}
</script>
</body>
</html>
"""


when isMainModule:
  doAssert paramCount() == 1, "Usage: page <dir>; got `" & $paramCount() & "` arguments."
  writeFile(paramStr(1) / "recorder.html", readFile(paramStr(1) / "recorder.js").document)
  echo "wrote ", paramStr(1) / "recorder.html"

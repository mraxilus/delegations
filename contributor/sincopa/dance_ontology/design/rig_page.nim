## Write rig viewer: markup and its two scripts, which verb `pages` then dresses in font faces.
##
##   Three built things are folded into one self-contained document.
##     Sweeps and stills are recorded by `design/rig`.
##     Viewer is compiled from `design/rig_view` by `nim js`.
##     Page is published as single file, so nothing may be left to fetch.
##   Page is laid out as Reference is, section by section and card by card.
##     Simulation's own still of each card is drawn beside Reference's drawing of it.
##     Architect: lay Reference and simulation side by side, to compare each card with model.
##     Cards are cut from built Reference itself rather than drawn again.
##       So what is compared is what was ruled on, badge for badge.
##   Font faces are put in by verb `pages`.
##     It dresses every page it wrote once all are written (`tools/build.nim`, `dress`).
##     Article X.8: presentation target ships font faces it draws with,
##         never naming one reader may lack.
##   Recording's stamp is left out (`foldRecording`): it says what physics gave recording.
##     Page that carried it would change on every change to physics, where page shows none.
##   Reflected twin card is folded in as still it names, mirrored and its arms recoloured.
##     `design/twins` does that, so viewer draws every card from same fields.
##
##   Usage: rig_page <dir>   reads design/rig.json, <dir>/rig_view.js and
##       <dir>/reference.html, writes <dir>/rig.html

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[json, options, os, strformat, strutils, tables]

import ./[page, rig_recording, twins]
import ../tools/title


const  #  Name page, and hold markup and style rules it adds to shared ones.
  TITLE* = "Simulation"
    ## Hold page's own name, after work's name: what browser tab, gallery and heading show.
  SECTIONS_STILL = ["A", "B", "C", "D"]
    ## Name sections of Reference that hold still cards, as their headings letter them.
  HEAD_BODY = """
<main class="rigview">
  <header>
    """ & LINK_HOME & """

    <p class="kicker">Body simulation</p>
    <h1>""" & TITLE.toTitle & """</h1>
    <p class="lede">The stage draws every capsule the engine tests for contact, and
      nothing more. Each capsule runs between the two points the engine reports, at
      the radius the engine gives it. A gap shows below the hips because the rig stops
      there. It holds the trunk, the head and the arms, and it has no legs.</p>
    <p class="lede">Each dancer carries their own light, in front of them. So the
      brighter side of a torso or a head shows which way that dancer faces. The shape
      cannot show it, because a torso is the same front and back, and a head is a
      sphere. Drag the stage to turn the view. Scroll to zoom.</p>
    <p class="lede">Below the stage, each still card of the Reference appears in
      that page's order, with the simulation's still beside the drawing. For each card the
      simulation turns the dancer that the card turns, and lifts the joined hands over that
      dancer's crown. Then it lets the pose settle. An orbit is the dancer at the centre
      turning the other way, so the hands go over their crown. Where that does not hold, it
      plans every arm through the turn, and the engine stands each moment of the plan. A wound still
      keeps the distance where the pose carries the least strain, and a planned still keeps
      the distance of its plan.</p>
    <p class="lede">Click a card to put it on the stage. The arrow buttons or the arrow keys
      step from one card to the next. One list holds the stills first and the sweeps after
      them.</p>
  </header>

  <div class="rigwrap">
    <div class="stage"><div class="view"><canvas id="view"></canvas></div>
      <p class="where" id="where"></p></div>
    <aside class="panel">
      <div class="nav">
        <button id="prev" type="button" title="previous">&larr;</button>
        <select id="pick"></select>
        <button id="next" type="button" title="next">&rarr;</button>
      </div>
      <p class="verdict" id="verdict"></p>
      <div class="transport" id="transport">
        <button id="play" type="button">Pause</button>
        <input id="scrub" type="range" min="0" max="0" value="0" step="1">
      </div>
      <div class="ref" id="ref"></div>
      <div class="reads" id="reads"></div>
      <p class="note">A joint within five degrees of either end of its range reads
        <span class="strained-key">strained</span>. Every range here is the rig's own value
        for that arm. A shoulder's twist is mirrored between left and right, so its two
        ends belong to the arm and not to this table.</p>
    </aside>
  </div>
""" ## Hold markup of viewer's head and stage.
    ##   Reached by `tests/suites/test_marks` through `{.all.}`.
  STYLE_SHEET = """<style>
.rigview { max-width: 76rem; margin: 0 auto; padding: 2rem 1.5rem 4rem; }
.rigview header { max-width: 44rem; margin-bottom: 1.5rem; }
.rigview h1 { font-size: 1.6rem; line-height: 1.2; font-weight: 600; margin: 0.2rem 0 0.6rem; }
.rigview .lede { font: 0.95rem/1.55 var(--sans); color: var(--dim); margin: 0 0 0.6rem; }
.rigwrap { display: grid; grid-template-columns: minmax(0, 1fr) 20rem;
  gap: 1.25rem; align-items: start; }
.stage { background: var(--card); border: 1px solid var(--rule);
  border-radius: 0.4rem; padding: 0.5rem; position: relative; }
.view { position: relative; }
.stage canvas { width: 100%; height: 30rem; display: block; }
.stage canvas, .drag { touch-action: none; cursor: grab; }
.drag { position: absolute; inset: 0; -webkit-user-select: none; user-select: none; }
.where { position: absolute; left: 0.9rem; bottom: 0.7rem; margin: 0;
  font: 0.72rem/1 var(--mono); color: var(--dim); }
.panel { background: var(--card); border: 1px solid var(--rule);
  border-radius: 0.4rem; padding: 0.9rem; }
.nav { display: flex; gap: 0.4rem; align-items: center; }
.nav select { flex: 1; min-width: 0; font: 0.82rem/1.3 var(--sans);
  padding: 0.3rem; background: var(--paper); color: var(--ink);
  border: 1px solid var(--rule); border-radius: 0.25rem; }
.nav button { font: 600 0.8rem/1 var(--mono); padding: 0.4rem 0.55rem;
  background: var(--wash); color: var(--ink); border: 1px solid var(--rule);
  border-radius: 0.25rem; cursor: pointer; }
.verdict { font: 0.8rem/1.45 var(--sans); color: var(--ink);
  margin: 0.7rem 0 0.6rem; }
.transport { display: flex; gap: 0.5rem; align-items: center;
  margin-bottom: 0.8rem; }
.transport button { font: 600 0.62rem/1 var(--mono); letter-spacing: 0.1em;
  text-transform: uppercase; padding: 0.4rem 0.6rem; background: var(--wash);
  color: var(--ink); border: 1px solid var(--rule); border-radius: 0.25rem;
  cursor: pointer; }
.transport input { flex: 1; min-width: 0; }
.ref { margin: 0 0 0.8rem; }
.ref .art { position: relative; max-width: 14rem; }
.ref .art svg { display: block; width: 100%; height: auto; }
.ref figcaption { display: flex; flex-direction: column; gap: .1rem;
  font: .7rem/1.35 var(--sans); padding-top: .35rem; }
.ref code { font: .64rem var(--mono); color: var(--faint); }
.ref span { color: var(--dim); font: .64rem/1.3 var(--mono); }
.arm { margin-bottom: 0.7rem; }
.arm .who { font: 600 0.62rem/1 var(--mono); letter-spacing: 0.1em;
  text-transform: uppercase; color: var(--dim); margin: 0 0 0.3rem;
  display: flex; align-items: center; gap: 0.35rem; }
.arm .who i { width: 0.6rem; height: 0.6rem; border-radius: 50%; display: block; }
.dof { display: grid; grid-template-columns: 3.6rem 1fr 2.2rem 3.4rem;
  gap: 0.35rem; align-items: center; font: 0.64rem/1.4 var(--mono);
  color: var(--dim); }
.dof .track { position: relative; height: 0.42rem; background: var(--wash);
  border-radius: 0.21rem; }
.dof .track b { position: absolute; top: -0.1rem; width: 0.2rem;
  height: 0.62rem; background: var(--rule-strong); border-radius: 0.1rem;
  transform: translateX(-50%); }
.dof em { font-style: normal; text-align: right; color: var(--ink); }
.dof u { text-decoration: none; color: var(--faint); font-size: 0.9em; }
.dof.strained { color: var(--right); }
.dof.strained em { color: var(--right); font-weight: 700; }
.dof.strained .track b { background: var(--right); width: 0.3rem; }
.strained-key { color: var(--right); font-weight: 700; }
.note { font: 0.68rem/1.5 var(--sans); color: var(--faint);
  margin: 0.9rem 0 0; }
.cards { margin-top: 2rem; }
.cards .lede { font: 0.88rem/1.5 var(--sans); }
.pair { display: grid; grid-template-columns: 1fr 1fr; gap: .4rem;
  align-items: start; }
.pair .simulation { min-width: 0; }
.thumb { display: block; width: 100%; aspect-ratio: 1 / 1; cursor: pointer;
  background: var(--paper); border-radius: 3px; }
.held { margin: .2rem 0 0; font: .6rem/1.3 var(--mono); color: var(--dim); }
figure.pic.picked { outline: 2px solid var(--ink); outline-offset: 2px; }
@media (max-width: 56rem) {
  .rigwrap { grid-template-columns: minmax(0, 1fr); }
  .stage canvas { height: 22rem; }
}
</style>""" ## Hold style rules viewer adds to shared sheet.

type  #  Define still card of Reference.
  Card = object  ## Define one still card of Reference, as built page holds it.
    id: string
    asks: seq[string]  ## List questions it stands for, as `design/asks` keys them.
    classes: string  ## Hold its own classes, carrying kept and modelled.
    art: string  ## Hold inner markup of its drawing, badges and all.
    caption: string  ## Hold its caption, whole.


func between(text, opener, closer: string; start: int): Option[tuple[at, stop: int]] =
  ## Find where text between one opener and closer after it lies, or none.
  let opener_at = text.find(opener, start)
  if opener_at < 0: return
  let closer_at = text.find(closer, opener_at + opener.len)
  if closer_at < 0: return
  some((at: opener_at + opener.len, stop: closer_at))


func attribute(tag, name: string): string =
  ## Read one attribute's value off one opening tag.
  let span = between(tag, name & "=\"", "\"", 0)
  if span.isNone: "" else: tag[span.get.at..<span.get.stop]


func toCards(html: string): Table[string, seq[Card]] =
  ## Read every still card of Reference, by section letter, in page's order.
  ##   Cards are cut from built page, since drawing there is what was ruled on.
  var
    section = ""
    at = 0
  while true:
    let
      heading_start = html.find("<h2>", at)
      figure_start = html.find("<figure class=\"pic", at)
    if figure_start < 0: break
    if heading_start >= 0 and heading_start < figure_start:
      section = $html[heading_start+4]
      at = heading_start + 4
      continue
    let shut = html.find("</figure>", figure_start)
    doAssert shut > figure_start, "A card on Reference never closes."
    let whole = html[figure_start..<shut+"</figure>".len]
    at = shut + 1
    if section notin SECTIONS_STILL: continue
    let
      tag_end = whole.find('>')
      opening = whole[0..tag_end]
    var card = Card(classes: attribute(opening, "class"))
    let asks = attribute(opening, "data-asks")
    if asks.len > 0: card.asks = asks.split(' ')
    let id = between(whole, "<code>", "</code>", 0)
    doAssert id.isSome, "A card on Reference carries no identifier."
    card.id = whole[id.get.at..<id.get.stop]
    let art = whole.find("<div class=\"art")
    doAssert art >= 0, &"A card carries no drawing; got `{card.id}`."
    let
      art_open = whole.find('>', art) + 1
      art_shut = whole.find("</div>", art_open)
    card.art = whole[art_open..<art_shut]
    let caption = between(whole, "<figcaption>", "</figcaption>", 0)
    doAssert caption.isSome, &"A card on Reference carries no caption; got `{card.id}`."
    card.caption = "<figcaption>" & whole[caption.get.at..<caption.get.stop] & "</figcaption>"
    result.mgetOrPut(section, @[]).add card


func styleSheetReference(html: string): string =
  ## Extract Reference's own style, so its cards look here as they do there.
  var at = 0
  while true:
    let span = between(html, "<style>", "</style>", at)
    doAssert span.isSome, "Reference carries no style block for its cards."
    let style = html[span.get.at..<span.get.stop]
    if ".pic {" in style: return "<style>" & style & "</style>"
    at = span.get.stop


proc cardsBody(reference: string, data: JsonNode): string =
  ## Lay every still card out as Reference does, simulation's still beside it.
  ##   Reached by `tests/suites/test_marks` through `{.all.}`.
  var
    lut_entry_by_key: Table[string, int]
    lut_held_by_key: Table[string, string]
  for i, still in data["stills"].getElems:
    let key = still["key"].getStr
    lut_entry_by_key[key] = i
    let apart = still["apart"].getFloat
    lut_held_by_key[key] =
      if still.hasKey("at") and still["at"].len > 0: &"holds, {apart:.2f} m apart"
      else: "no pose holds at any distance"
  let cards = reference.toCards
  # Each heading is read off Reference, which names each chain's rest through model.
  #   So two pages cannot name one section two ways.
  var titles: seq[tuple[letter, title: string]]
  for letter in SECTIONS_STILL:
    let
      head = &"<h2>{letter} &middot; "
      opens = reference.find(head)
      start = opens + head.len
    if opens < 0:
      quit(&"Reference has no section `{letter}`; run `pages` first.", 1)
    titles.add (letter, reference[start..<reference.find("</h2>", start)])
  result.add """<section class="cards"><p class="lede">Every card here comes from the
    Reference, with the same badges, and the simulation's still stands beside it. Where
    one card asks more than one question, the still beside it shows the first, and the badge
    covers them all. The picker above reaches every card.</p>"""
  for (letter, title) in titles:
    result.add &"<h2>{letter} &middot; {title}</h2><div class=\"grid wide\">"
    for card in cards.getOrDefault(letter):
      var entries: seq[string]
      for key in card.asks:
        if key in lut_entry_by_key: entries.add $lut_entry_by_key[key]
      result.add &"""<figure class="{card.classes}" data-id="{card.id}" """ &
          &"""data-entries="{entries.join(" ")}"><div class="pair">""" &
          &"""<div class="art">{card.art}</div><div class="simulation">"""
      if entries.len > 0:
        result.add &"""<canvas class="thumb" data-entry="{entries[0]}"></canvas>""" &
            &"""<p class="held">{escapeMarkup(lut_held_by_key[card.asks[0]])}</p>"""
      else:
        result.add """<p class="held">not asked of simulation</p>"""
      result.add &"""</div></div>{card.caption}</figure>"""
    result.add "</div>"
  result.add "</section></main>"


proc foldRecording*(recording: JsonNode): JsonNode =
  ## Read recording as page folds it in: stamp left out, and each twin card as still it names,
  ##     mirrored.
  result = recording.copy
  if result.hasKey("stamp"): result.delete("stamp")
  result["stills"] = %stillsShown(recording)


proc main() =
  ## Fold recording, viewer and Reference into `rig.html`, in directory first argument names.
  let
    directory = if paramCount() >= 1: paramStr(1) else: "."
    view = directory / "rig_view.js"
    reference = directory / "reference.html"
  if not fileExists(PATH_RIG):
    quit(&"Rig viewer has no sweeps; run `nim r tools/build.nim rig`: got `{PATH_RIG}`.", 1)
  if not fileExists(view):
    quit(&"Rig viewer has no script; run `pages` first: got `{view}`.", 1)
  if not fileExists(reference):
    quit(&"Rig viewer has no Reference to lay beside; run `pages` first: got `{reference}`.", 1)
  let
    reference_html = readFile(reference)
    shown = foldRecording(parseFile(PATH_RIG))
    html = document(
      TITLE,
      styleSheetReference(reference_html) & STYLE_SHEET & HEAD_BODY &
      cardsBody(reference_html, shown) &
      "<script>var RIG = " & $shown & ";</script>\n" &
      "<script>" & readFile(view) & "</script>\n",
    )
  writeFile(directory / "rig.html", html)
  echo "wrote ", directory / "rig.html"


when isMainModule:
  main()

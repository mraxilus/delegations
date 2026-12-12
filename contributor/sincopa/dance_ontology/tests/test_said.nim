discard """
action: run
targets: "js"
cmd: "nim $target --hints:off -d:testing -d:nodejs -d:nimUnittestAbortOnError:on $options $file"
"""
## Hold prose browser writes to same two rules as prose written into markup.
##   Explorer and rig viewer build their pages in browser, so no page on disk
##     carries their sentences and `test_marks` cannot read them.  Gap was recorded
##     rather than closed, and Explorer held nine sentences and two paragraphs
##     past bounds when this first ran.
##   Two shapes, because two pages are built two ways.  Explorer builds markup
##     in pure functions that return it, so law calls them and reads what they
##     return: law runs where mechanism runs (Article IX.5).  Viewer writes its
##     sentences straight into elements, so they are held in one table
##     (`rig_view.VERDICTS`) that law reads instead.
##   No law needs browser.  Laws that count touch no document, and law of verdict writes only
##     into one `std/dom` keeps in node for tests (`-d:nodejs`).
##   Runs on JS target alone, because both pages import `std/dom`.
##   Also holds what viewer says of where couple stand to recording it plays: its line is
##     built from recording (`rig_view.where`), so law reads recording itself, through node.
##   Also holds verdict viewer gives each still to how simulation reached it, as recording
##     marks it: `showCaption` writes verdict into element, so law runs it and reads element.
##   Also holds viewer to listening for each change of scheme, through whichever call
##     browser's query offers.  Node has no window, so law stands one in for browser's own.
##     No suite drives viewer in browser, so two laws of scheme are placeholders that skip
##       (Article IX.9), and record holds what was driven by hand (`PROVENANCE.md`, Rig viewer).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, json, math, options, strutils, unittest]
from std/dom import `id=`, appendChild, createElement, document, getElementById

import ../design/[plain, rig_recording, rig_view, twins]
from ../design/rig_view {.all.} import ENTRIES_ALL, onSchemeChange, PICK, showCaption, toFixed,
    where
import ../app/app {.all.}
import ../src/dance_ontology


const  #  Set floors of what laws read, and count failures listed.
  FLOOR_MOMENTS = 394
    ## Set floor of moments read: half of 788, every still's and sweep's, read 2026-10-12.  Reader
    ##   that loses its way, by wrong file or wrong keys, reads nearly none.
  FLOOR_STILLS_PLANNED = 4
    ## Set floor of planned stills read that hold: half of nine, rounded down, read 2026-10-23.
  FLOOR_STILLS_WOUND = 43  ## Set floor of wound stills read that hold: half of 86, read 2026-10-23.
  WORST_SHOWN = 6  ## Count moments of wrong distance that failure lists.


proc readText(path: cstring): cstring {.importjs: "require('fs').readFileSync(#, 'utf8')".}
  ## Read whole file as text, through node.
func parsed(text: cstring): JsObject {.importjs: "JSON.parse(#)".}
  ## Read JSON text as object, read in place as viewer reads it.
proc holdWindow(window: JsObject) {.importjs: "globalThis.window = #".}
  ## Stand `window` in for browser's own, which node lacks.
proc dropWindow() {.importjs: "delete globalThis.window@".}
  ## Take stand-in window away again, so no later law reads it.


func pages(): seq[(string, string)] =
  ## List every markup Explorer builds, named, over states that carry its prose.
  let
    start = frameStart()
    still = default(Motion)
  result.add ("key", renderKey())
  result.add ("arms", renderArms())
  result.add ("marks", renderMarks())
  result.add ("matrix", renderMatrix())
  result.add ("gallery", renderGallery(default(Filter)))
  result.add ("filters", renderFilters(default(Filter)))
  result.add ("spokes", renderViewSpokes(start, still, none(Frame)))
  result.add ("map", renderViewMap(start, still, none(Frame)))
  result.add ("moves", renderMoves(start))
  result.add ("elsewhere", renderElsewhere(start))
  for view in View:
    result.add ("controls " & $view, renderControls(view))



suite "Internal: The Explorer says its prose in few words":
  let built = pages()


  test "every view builds prose to read":
    # Laws below say nothing about markup that holds no paragraph.
    check built.len > 0
    var paragraphs = 0
    for (_, markup) in built:
      paragraphs += markup.prose.len
    check paragraphs > 0


  test "no sentence runs past the bound":
    for (name, markup) in built:
      for said in markup.longSentences:
        checkpoint name & ": " & said
        fail()


  test "no paragraph runs past the bound":
    for (name, markup) in built:
      for said in markup.longParagraphs:
        checkpoint name & ", opening: " & said
        fail()



suite "Internal: The rig viewer says its prose in few words":
  test "every verdict is one paragraph inside both bounds":
    # Viewer writes each verdict into element rather than into markup, so each
    # one stands as its own paragraph.
    for said in VERDICTS:
      let markup = "<p>" & said & "</p>"
      for long in markup.longSentences:
        checkpoint "sentence: " & long
        fail()
      for long in markup.longParagraphs:
        checkpoint "paragraph, opening: " & long
        fail()



suite "Internal: The rig viewer says where couple stand":
  test "every moment of every entry says how far apart couple stand at that moment":
    #  Check that viewer's line of where couple stand (`rig_view.where`) names metres between two
    #    dancers' axes at moment shown, to two places, as recording has each stand there (`faces`).
    #    Walk keeps one distance through sweep, and planned sweep moves couple as plan has them.
    #    Domain: every moment of every entry of rig's recording, stills and sweeps; still that
    #      holds no pose keeps no moment, and says so instead.
    #    Regression of pull request 629, as found on 2026-10-12 in review of `cd9ec9a8`: viewer
    #      said 0.96 m at every moment of `Chain, cross name · above`, where couple stand 0.37 to
    #      1.18 m apart, and 0.42 m for `Chain, same name · above`, where they stand 0.36 to
    #      1.00 m apart.
    let kept = parsed(readText(cstring(PATH_RIG)))
    var
      wrong: seq[string]
      read = 0
    for kind in ["stills", "sweeps"]:
      let entries = kept[cstring(kind)]
      for i in 0..<entries.length.to(int):
        let entry = entries[i]
        if isUndefined(entry.at): continue
        # Copy of name viewer gives (`rig_view.start`), as `test_asks.cardSweep` is, read in node.
        let name = (if kind == "stills": $entry.key.to(cstring)
                    else: $entry.hold.to(cstring) & " · " & $entry.band.to(cstring))
        for at in 0..<entry.at.length.to(int):
          inc read
          let
            look = entry.faces[at]
            apart = hypot(look[4].to(float) - look[0].to(float),
                          look[5].to(float) - look[1].to(float))
            said = $where(entry, at)
            meant = "stood <b>" & $toFixed(apart, 2) & "</b> m apart"
          if meant notin said: wrong.add name & " moment " & $at
    checkpoint "Moments read: `" & $read & "`.  Wrong distance: `" & $wrong.len & "`, from: `" &
        wrong[0..<min(wrong.len, WORST_SHOWN)].join(", ") & "`."
    check read >= FLOOR_MOMENTS
    check wrong.len == 0



suite "Internal: The rig viewer says how the simulation reached each still":
  test "every still that holds is said to be planned or wound, as the recording marks it":
    #  Check that viewer's verdict on still that holds (`rig_view.showCaption`) says how simulation
    #    reached it: wound from rest and let settle (`walk.stood`), or planned arm by arm, engine
    #    standing each moment of plan (`walk.plannedStill`), as recording marks it (`planned`).
    #    Domain: every still page shows (`twins.stillsShown`), twin card as still it names,
    #      mirrored, so C06 and C07 keep mark of C02 and C01.  Still that holds no pose keeps no
    #      moment and is passed over; recording keeps none now.
    #    Caption writes into element rather than returning markup, so law gives it two elements
    #      it writes into, and reads verdict back (Article IX.5).
    #    Regression of finding B-15 of issue 698, as found on 2026-10-22 in audit of project:
    #      viewer said every still that holds was wound from rest and let settle, where seven
    #      kept stills come from plan, A11, C01, C02, D01, D03, D06 and D07, and C06 and C07
    #      mirror two of them.
    document.body = document.createElement("body")
    for name in [cstring"where", cstring"verdict"]:
      let element = document.createElement("p")
      element.id = name
      document.body.appendChild(element)
    let shown = stillsShown(parseJson($readText(cstring(PATH_RIG))))
    ENTRIES_ALL = parsed(cstring($ %shown))
    var
      wrong: seq[string]
      planned, wound = 0
    for i, still in shown:
      if not still.hasKey("at") or still["at"].len == 0: continue
      PICK = i
      showCaption()
      let said = $document.getElementById("verdict").innerHTML
      if still{"planned"}.getBool:
        inc planned
        # Whole verdict that bounds above count, saying still holds, planned and never wound.
        if said notin VERDICTS or not said.startsWith("Holds.") or "planned" notin said or
            "wound" in said:
          wrong.add still["key"].getStr
      else:
        inc wound
        if said != VERDICTS[0]: wrong.add still["key"].getStr
    checkpoint "Planned read: `" & $planned & "`.  Wound read: `" & $wound & "`.  " &
        "Said wrongly: `" & $wrong.len & "`, of: `" & wrong.join(", ") & "`."
    check planned >= FLOOR_STILLS_PLANNED
    check wound >= FLOOR_STILLS_WOUND
    check wrong.len == 0



suite "Internal: The rig viewer listens for each change of scheme":
  test "viewer listens through whichever call browser's query offers, and its handler runs":
    #  Check that viewer asks to hear each change of scheme (`rig_view.onSchemeChange`) through
    #    `addEventListener` where query offers it, else through `addListener`, else not at all.
    #    Domain: every shape query can take of those two calls: both, either alone, or neither.
    #    Query of Safari before 14 offers `addListener` alone, so viewer falls back to it.
    #    Stand-in query runs each handler it hears, so law holds handler that viewer gives.
    #    Law holds call viewer makes on query, and not page it draws: no suite drives browser.
    for (has_event, has_listener) in [(true, true), (true, false), (false, true), (false, false)]:
      var
        heard: seq[string]
        asked: seq[string]
        fired = 0
      let
        query = newJsObject()
        window = newJsObject()
        meant =
          if has_event: @["event change"]
          elif has_listener: @["listener"]
          else: @[]
      if has_event:
        query.addEventListener = proc (kind: cstring, handler: proc ()) =
          heard.add "event " & $kind
          handler()
      if has_listener:
        query.addListener = proc (handler: proc ()) =
          heard.add "listener"
          handler()
      window.matchMedia = proc (text: cstring): JsObject =
        asked.add $text
        query
      holdWindow(window)
      try:
        onSchemeChange(proc () = inc fired)
      finally:
        dropWindow()
      checkpoint "Query offers `addEventListener`: `" & $has_event & "`, `addListener`: `" &
          $has_listener & "`.  Heard: `" & heard.join(", ") & "`."
      check heard == meant
      check fired == meant.len  # Run handler viewer gave once for each call heard.
      check asked == @["(prefers-color-scheme: dark)"]


  test "change of scheme draws stage, readout and every thumb again in new colours":
    #  Mark gap: no suite drives viewer in browser, so no law reads canvas after change of scheme.
    #    Driven by hand instead (`PROVENANCE.md`, Rig viewer).
    skip()


  test "failure to listen for scheme never stops first draw":
    #  Mark gap: no suite drives viewer in browser, so no law reads stage once `start` has run.
    #    Driven by hand instead (`PROVENANCE.md`, Rig viewer).
    skip()

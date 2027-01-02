## Do once what person waits on teacher for, so `koch check-costs` can count it.
##   That is one lean frame of each work, since each planted fault is slow on purpose.
##     It is also each text that page reads at act of person: line, settings and kept views.
##   Each probe takes same seconds and same turns, so it does same work in each run.
##   `probes.nim.cfg` gives sheet of 64 cells to side, so count of whole file ends in seconds.
##     Cost: cost that only sheet of page shows, 512 to side, stays unseen here.
##   Each other routine that project imports has its reason here, where nobody waits for it.
##     Frame of `app/window.nim` needs screen, and count of machine has none.
##     Unprobed: clear, clearColor, draw, fill, initTexture, present: `app/window.nim` draws so.
##     Unprobed: sizeLaid, rename: `app/window.nim` lays picture and title out so.
##     Unprobed: awaitEvent, followScale, isSeen: `app/window.nim` hears so.
##     Unprobed: takeEvent, toEventKind: `app/window.nim` hears so too.
##     Unprobed: addBox, addLine, addText, cut, initPane: `panel_window.nim` draws frame so.
##     Unprobed: begin, finish, isDragCut, isMoving, take: `panel_window.nim` asks controls so.
##     Unprobed: group, part, press, sheet, slide: `panel_window.nim` lays its controls out so.
##     Unprobed: breakLines, height, lay, scale, width: `texts_window.nim` sets text so, once.
##     Unprobed: answer: `settings_window.nim` takes what dialog of system says so.
##     Unprobed: read: `texts_window.nim` reads each font face once, as window opens.
##     Unprobed: toCode, toScancode: `settings_window.nim` reads key of `app/window.nim` so.
##     Unprobed: ask: `settings_window.nim` opens dialog of system for `app/window.nim`.
##     Unprobed: openWindow, show, fit: `app/window.nim` calls each once as it opens.
##     Unprobed: readPixels, resize, sizeDrawn: trial of `app/window.nim` alone calls them.
##     Unprobed: writePng: poster is written once, and glazier counts its own writer.
##     Unprobed: mapParallel: it starts threads once for poster, and system sets their waits.
##     Unprobed: formOutput, isColored, render: `crier` prints few findings of program that refuses.
##     Unprobed: initDialogue: `lines_page.nim` opens one as page starts.
##     Unprobed: initSettings: build works it out.
##     Unprobed: initTypeId, typeid: one press makes identifier of kept views, and build its type.
##     Unprobed: lengthen: suite alone asks for longer words.

{.experimental: "strictFuncs".}

import std/math

import pkg/tailor/[dialogues, lines, parameters]  # For `sayLine`.
import pkg/tallier/probes

import ../app/[
  picks,
  searches,  # For `sayLine`, which asks it for word that no whole name holds.
  settings,
  views,
]
import ../src/works


const  #  Fix what person asks of one frame, or of one text.
  SECONDS = 0.1  ## Give time since last frame.
  TURNS = [1.0]  ## Turn colours once, as one drag of person does.
  QUERIES = ["c", "co", "cor"]  ## Give letters that person typed since last frame.
  FRAMES_BEFORE = int(SECONDS_ROUND / SECONDS) - 1
    ## Count frames before each probe, so that frame of probe brings next round of lace.
  LINE = "plant blur"  ## Give `sayLine` one word of name, so that it searches names too.
  VIEWS_LAST = "0123456789abcdefghjk"
    ## Give each view of file letter of its own, so file holds twenty under fixed identifiers.


var  #  Hold state of works in globals, since their size would cross stack; probes write it.
  STUDIO: Studio
  TEXTS = initTexts()
  TALK = initDialogue[Kept, Setting](KEPT_FIRST)  ## Hold dialogue of `sayLine`.
  TEXT_SETTINGS = settings.TEXT_FIRST  ## Hold text of settings, as page of new person does.
  TEXT_VIEWS: string  ## Hold list of page, which takes each view of file.
  VIEWS_FILE: string  ## Hold file of views that person opens.


proc draw(work: WorkDrawn) =
  ## Draw next frame of work, with census open, as page does while its reader is open.
  STUDIO.draw(work, SECONDS, TURNS, {}, is_census_open = true)


proc drawAttractor() {.apart.} = draw(Work.Attractor)
  ## Move each point and shade sheet, as page does in each frame.


proc drawJulia() {.apart.} = draw(Work.Julia)
  ## Compute whole picture anew and shade sheet, as page does in each frame.


proc drawLace() {.apart.} = draw(Work.Lace)
  ## Bring next round of lace and colour it, as page does once in 1.6 seconds.


proc searchTexts() {.apart.} = TEXTS.draw(QUERIES, {})
  ## Search each text for last query, as terminal does after letters that person typed.


proc sayLine() {.apart.} = TALK.say(LINE, Modality.Text)
  ## Do line that person typed or said, as page does before it answers.


proc writeSettings() {.apart.} =
  ## Read whole text of settings and write one change into it, as page does at each press.
  let before = TEXT_SETTINGS.readSettings(settings.ROOT, KEPT_FIRST).settings
  var now = before
  now.put(Picks(faults: {Fault.Blurred}))
  TEXT_SETTINGS = TEXT_SETTINGS.withSettings(settings.ROOT, before, now)


func fileViews(lasts: string): string =
  ## Write file of views under fixed identifiers, one for each last letter.
  result = "(views 1\n"
  for last in lasts:
    result.add "  (view view_01h455vb4pex5vsknk084sn0" & last & "q lace 0.25 blurred)\n"
  result.add ")\n"


proc joinViews() {.apart.} =
  ## Write views of file into list that holds one, as page does where person opens file.
  ##   Page then reads list again, and asks what button for broken views would take out.
  TEXT_VIEWS = TEXT_VIEWS.withViews(VIEWS_FILE.readViews.views)
  discard TEXT_VIEWS.readViews
  discard TEXT_VIEWS.withoutBroken


proc main() =
  ## Run each probe once, and leave by failure where one leaves out part of its work.
  ##   Frames before probe are its own, so picture that changes is work of its frame.
  STUDIO.prepare
  for (probe, work) in {
    drawAttractor: Work.Attractor, drawJulia: Work.Julia, drawLace: Work.Lace
  }:
    for _ in 1..FRAMES_BEFORE: STUDIO.draw(work, SECONDS, [], {}, is_census_open = false)
    let (levels, round) = (STUDIO.sheet(work).levels, STUDIO.lace.round)
    probe()
    if STUDIO.sheet(work).levels == levels: quit "Frame must move picture of `" & $work & "`."
    if work == Work.Lace and STUDIO.lace.round == round: quit "Frame must bring next round."
    if STUDIO.sheet(work).census.sum != CELLS: quit "Frame must count levels of `" & $work & "`."
  searchTexts()
  if TEXTS.found == 0: quit "Search must find some text."

  # Run acts that read text, and hold what each one wrote.
  sayLine()
  if not TALK.state.isOn(Setting.Blurred): quit "`sayLine` must plant fault."
  writeSettings()
  let read = TEXT_SETTINGS.readSettings(settings.ROOT, KEPT_FIRST)
  if not read.settings.isOn(Setting.Blurred): quit "Text must hold fault."
  (TEXT_VIEWS, VIEWS_FILE) = (fileViews("m"), fileViews(VIEWS_LAST))
  joinViews()
  if TEXT_VIEWS.readViews.views.len != VIEWS_LAST.len + 1: quit "List of views must hold each one."


main()

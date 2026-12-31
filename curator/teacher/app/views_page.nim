## List views that person keeps, show one at press, and give whole list as file and back.
##   `views.nim` holds text, which browser keeps from one visit to next; page shows it as rows.
##     Row names view by its place, so person types or says `view 2` as they press it.
##   View that person shows is pick as any other, so undo takes it back.
##   View that goes is not lost: one button brings back text from before last change of whole list.
##   File joins views that stand here, and view of same identifier takes place of its twin.
##   Two tabs show one list, since list holds nothing that belongs to one tab.
##   Module makes its own elements, so project that leaves it out changes no other file but lines
##       that name it.
##   Page gives routine that reads its picks, and one that takes picks as act of person.
##   Cost: person who keeps views in storage of browser alone loses them with it, so file is there.

{.experimental: "strictFuncs".}

import std/[jsffi, sequtils]

import bouncer
import pkg/tailor/texts

import ./[
  browser,
  files_page,
  picks,
  shown,
  storage_page,
  texts_page,
  views,
  wording,
]


const
  KEY = "teacher.views"  ## Name text in storage.
  NAME_FILE = "teacher.views.nif.txt"  ## Name file that person saves; host refuses `.nif`.

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  TEXT: string  ## Hold text of views; empty until person keeps one.
  TEXT_BEFORE: string  ## Hold text from before view went, or before file joined.
  VIEWS: seq[View]  ## Hold views of text, in its order.
  PROBLEMS: seq[Problem]
  READ: proc (): Picks  ## Hold routine of page that gives picks as they stand.
  SHOW: proc (picks: Picks)  ## Hold routine of page that takes picks as act.
  ROWS, LIST, LINE, BUTTON_BEFORE: JsObject
  LINE_SAID: Saying  ## Hold what line says, for change of language.



#[ Text ]#

proc tell(saying: Saying) =
  ## Write line under list, in language that page shows now.
  LINE_SAID = saying
  LINE.textContent = cstring(if saying.isNil: "" else: saying(language()))


proc drawRows()


proc take(text: string) =
  ## Read text as views, and show each one and all that page passes over.
  let read = text.readViews
  (TEXT, VIEWS, PROBLEMS) = (text, read.views, read.problems)
  if text.len == 0: PROBLEMS = @[]  # Person has kept nothing yet, which is no fault.
  drawRows()


proc change(text: string) =
  ## Take text that person changed, and keep old one for button that brings it back.
  TEXT_BEFORE = TEXT
  take(text)
  keep(KEY, cstring(TEXT))


proc offerBefore() =
  ## Show button that brings text back, and give it focus, since pressed row can be gone.
  BUTTON_BEFORE.hidden = false
  discard BUTTON_BEFORE.focus()



#[ Acts ]#

proc keepView() =
  ## Keep what page shows now, unless it stands in list already.
  let picks = READ()
  var view = View(work: picks.work, turn: picks.turns[picks.work], faults: picks.faults)
  if VIEWS.anyIt(it.isSame(view)):
    tell(Message.LineViewHeld.toSaying)
    return
  view.id = initTypeId(View)
  change(TEXT.withView(view))
  tell(Message.LineViewKept.toSaying)


proc showView(view: View) =
  ## Show view; each other picture keeps turn of its colours.
  var picks = READ()
  (picks.work, picks.faults) = (view.work, view.faults)
  picks.turns[view.work] = view.turn
  SHOW(picks)


proc openViews(text: string) =
  ## Join views of file that person chose, unless it holds none of this page.
  let read = text.readViews
  if read.is_foreign:
    tell(Message.LineViewsForeign.toSaying)
    return
  var joined = TEXT
  if joined.len == 0: joined = text  # Whole file, with comments that person wrote there.
  else:
    for view in read.views: joined = joined.withView(view)
  change(joined)
  offerBefore()
  PROBLEMS = read.problems  # Those of file, since person can mend them there.
  LIST.draw(PROBLEMS.map(toSaying))
  tell(nil)


proc makeRow(place: int, view: View): JsObject =
  ## Make row of view: button that shows it, and button that removes it.
  let
    shown = language().viewShown(place, view.work, view.turn, view.faults.card)
    row = make("li")
    showing = make("button", text = shown)
    removal = makeAct(Message.NameViewRemove, proc () =
      change(TEXT.withoutView(view.id))
      tell(nil)
      offerBefore())
  showing["type"] = cstring("button")
  showing.dataset.said = cstring("view " & $place & "|" & $place & "moi se catlu")
  showing.listen("click", proc (event: JsObject) = showView(view))
  removal.dataset.said = cstring(
    "remove view " & $place & "|vimcu le " & $place & "moi se catlu")
  removal.setAttribute("aria-label", cstring(language().removalShown(place)))
  row.append(showing, removal)
  row


proc drawRows() =
  ## Show row of each view, in language that page shows now.
  ROWS.replaceChildren()
  for i, view in VIEWS: ROWS.append(makeRow(i + 1, view))
  LIST.draw(PROBLEMS.map(toSaying))


proc sayViews*() =
  ## Write each sentence of module anew, in language that page shows now.
  if ROWS.isNil: return
  drawRows()
  tell(LINE_SAID)



#[ Entry ]#

proc prepareViews*(read: proc (): Picks, show: proc (picks: Picks)) =
  ## Add list of views under what page has, with views of earlier visit.
  (READ, SHOW) = (read, show)
  let
    part = make("details", "views")
    acts = make("div", "acts")
    (opening, file) = makeOpening(Message.NameViewsOpen, openViews)
  ROWS = make("ol")
  LIST = makeProblems()
  LINE = make("p")
  LINE.setAttribute("role", "status")
  BUTTON_BEFORE = makeAct(Message.NameViewBefore, proc () =
    let text = TEXT_BEFORE
    change(text)
    tell(nil))
  BUTTON_BEFORE.hidden = true
  acts.append(makeAct(Message.NameViewKeep, keepView), opening, BUTTON_BEFORE, file)
  whenGiving(proc () = opening.before(makeAct(
    Message.NameViewsSave, proc () = giveText(TEXT, NAME_FILE, tell))))
  part.append(
    make("summary", Message.HeadViews),
    make("p", Message.LineViews, "about"),
    ROWS,
    LIST,
    acts,
    LINE,
  )
  discard all(".side")[0].append(part)
  take($readKept(KEY))
  whenOther(KEY, take)
  if PROBLEMS.len > 0: part.open = true  # So person sees view that page passes over.

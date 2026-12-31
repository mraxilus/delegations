## List views that person keeps, show one at press, and give whole list as file and back.
##   `views.nim` holds text, which browser keeps from one visit to next; page shows it as rows.
##     Row names view by its place, so person types or says `view 2` as they press it.
##   View that person shows is pick as any other, so undo takes it back.
##   View that goes is not lost: one button takes back each act that can lose views, last first.
##     Views that person kept since then stay, and so do those of other tab.
##   File joins views that stand here, and view of same identifier takes place of its twin.
##     What page cannot read stays in file, where person can mend it, and page names each such line.
##     Cost: comments of file come along only where list was empty.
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


type Change = object  ## Define act that person can take back.
  before, after: string  ## Hold text on both sides of it.
  name: Message  ## Hold what button says that takes it back.

const
  KEY = "teacher.views"  ## Name text in storage.
  NAME_FILE = "teacher.views.nif.txt"  ## Name file that person saves; host refuses `.nif`.

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  TEXT: string  ## Hold text of views.
  CHANGES: seq[Change]  ## Hold each act that person can take back, last one at end.
  VIEWS: seq[View]  ## Hold views of text, in its order.
  PROBLEMS: seq[Problem]
  READ: proc (): Picks  ## Hold routine of page that gives picks as they stand.
  SHOW: proc (picks: Picks)  ## Hold routine of page that takes picks as act.
  ROWS, LIST, LINE, LIST_FILE, BUTTON_KEEP, BUTTON_BROKEN, BUTTON_BEFORE: JsObject
  LINE_SAID: Saying  ## Hold what line says, for change of language.
  PROBLEMS_FILE: seq[Problem]  ## Hold what page passed over in last file, under that line.



#[ Text ]#

proc tell(saying: Saying, problems: seq[Problem]) =
  ## Write line under list, and what page passed over in file, in language that page shows now.
  (LINE_SAID, PROBLEMS_FILE) = (saying, problems)
  LINE.textContent = cstring(if saying.isNil: "" else: saying(language()))
  LIST_FILE.draw(problems.map(toSaying))

proc tell(saying: Saying) = tell(saying, @[])
  ## Write line under list that concerns no line of file.


proc drawRows()


proc take(text: string) =
  ## Read text as views, and show each one and all that page passes over.
  let read = text.readViews
  (TEXT, VIEWS, PROBLEMS) = (text, read.views, read.problems)
  BUTTON_BROKEN.hidden = text.withoutBroken == text
  drawRows()


proc change(text: string) =
  ## Take text that person changed, and have browser keep it.
  take(text)
  keep(KEY, cstring(TEXT))


proc offerBack() =
  ## Show button that takes last act back, by what that act was; hide it once none is left.
  BUTTON_BEFORE.hidden = CHANGES.len == 0
  if CHANGES.len > 0: BUTTON_BEFORE.say(CHANGES[^1].name)


proc change(text: string, name: Message) =
  ## Take text that lacks what it had, and offer to take that act back under name.
  if text == TEXT: return
  CHANGES.add Change(before: TEXT, after: text, name: name)
  change(text)
  offerBack()


proc isAt(element: JsObject): bool = element.contains(DOCUMENT.activeElement).to(bool)
  ## Tell whether focus stands on element or inside it.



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
  let is_whole = TEXT == TEXT_FIRST and read.problems.len == 0  # Comments of file come along.
  change((if is_whole: text else: TEXT.withViews(read.views)), Message.NameViewsOut)
  let message = (if read.problems.len == 0: Message.LineViewsJoined else: Message.LineViewsPassed)
  tell(message.toSaying, read.problems)


proc takeBack() =
  ## Take last act back that can take views away, and leave what came past it.
  let last = CHANGES.pop
  change(TEXT.withoutChange(last.before, last.after))
  let is_here = BUTTON_BEFORE.isAt
  offerBack()
  if CHANGES.len == 0 and is_here: discard BUTTON_KEEP.focus()  # Hidden button holds no focus.
  tell(nil)


proc removeView(view: View, row: JsObject) =
  ## Take view out of list, and move focus from its row to button that brings it back.
  ##   Focus that stands elsewhere stays, as in field where person typed line.
  let is_here = row.isAt or DOCUMENT.activeElement == DOCUMENT.body
  change(TEXT.withoutViews([view.id]), Message.NameViewBefore)
  tell(nil)
  if is_here: discard BUTTON_BEFORE.focus()


proc removeBroken() =
  ## Take each node out of list that nobody can read.
  let is_here = BUTTON_BROKEN.isAt
  change(TEXT.withoutBroken, Message.NameViewBefore)
  tell(nil)
  if is_here: discard BUTTON_BEFORE.focus()


proc makeRow(place: int, view: View): JsObject =
  ## Make row of view: button that shows it, and button that removes it.
  let
    saying: Saying = proc (language: Language): string =
      language.viewShown(place, view.work, view.turn, view.faults.card)
    row = make("li")
    showing = make("button", text = saying(language()))
    removal = makeAct(Message.NameViewRemove, proc () = removeView(view, row))
  showing["type"] = cstring("button")
  showing["saying"] = saying.toJs  # So answer to line follows language too (`lines_page.nim`).
  showing.dataset.said = cstring("view " & $place & "|" & $place & "moi se catlu")
  showing.listen("click", proc (event: JsObject) = showView(view))
  removal.dataset.said = cstring(
    "remove view " & $place & "|vimcu le " & $place & "moi se catlu")
  removal.setAttribute("aria-label", cstring(language().removalShown(place)))
  row.append(showing, removal)
  row


proc drawRows() =
  ## Show row of each view, in language that page shows now.
  ##   Focus stays at its place in list, since rows are new and old one takes it away.
  let at = all(".views li button").mapIt(it.isAt).find(true)
  ROWS.replaceChildren()
  for i, view in VIEWS: ROWS.append(makeRow(i + 1, view))
  let buttons = all(".views li button")
  if at >= 0 and buttons.len > 0: discard buttons[min(at, buttons.high)].focus()
  LIST.draw(PROBLEMS.map(toSaying))


proc sayViews*() =
  ## Write each sentence of module anew, in language that page shows now.
  if ROWS.isNil: return
  drawRows()
  tell(LINE_SAID, PROBLEMS_FILE)



#[ Entry ]#

proc prepareViews*(read: proc (): Picks, show: proc (picks: Picks)) =
  ## Add list of views under what page has, with views of earlier visit.
  (READ, SHOW) = (read, show)
  let
    part = make("details", "views")
    acts = make("div", "acts")
    (opening, file) = makeOpening(Message.NameViewsOpen, openViews)
  ROWS = make("ol")
  (LIST, LIST_FILE, LINE) = (makeProblems(), makeProblems(), make("p"))
  LINE.setAttribute("role", "status")
  BUTTON_KEEP = makeAct(Message.NameViewKeep, keepView)
  BUTTON_BROKEN = makeAct(Message.NameViewsBroken, removeBroken)
  BUTTON_BEFORE = makeAct(Message.NameViewBefore, takeBack)
  BUTTON_BEFORE.hidden = true
  acts.append(BUTTON_KEEP, opening, BUTTON_BROKEN, BUTTON_BEFORE, file)
  whenGiving(proc () = opening.before(makeAct(
    Message.NameViewsSave, proc () = giveText(TEXT, NAME_FILE, tell))))
  part.append(
    make("summary", Message.HeadViews),
    make("p", Message.LineViews, "about"),
    ROWS,
    LIST,
    acts,
    LINE,
    LIST_FILE,
  )
  discard all(".side")[0].append(part)
  let kept = $readKept(KEY)
  take(if kept.len > 0: kept else: TEXT_FIRST)
  whenOther(KEY, take)
  if PROBLEMS.len > 0: part.open = true  # So person sees view that page passes over.

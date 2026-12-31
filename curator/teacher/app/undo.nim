## Let person undo and redo each pick of page, by two buttons and by keys that editors use.
##   Module makes its own buttons, so project that leaves it out changes no other file but lines
##       that name it.
##   Page gives routine that reads its picks, and one that restores them.
##     Slider moves picks many times for one act, so step comes once act ends:
##         person lets slider go, or lets key go that moves it, or does another act.
##     So key that person holds is one step, and undo in middle of drag takes drag back alone.
##   Button with nothing to do stays in place and keeps focus of keyboard, so it says so by
##       `aria-disabled`.
##     Rejected: `disabled`, since focus goes to `body` one frame after person undoes last step.

{.experimental: "strictFuncs".}

import std/[jsffi, options]

import ./[browser, picks, shown, timeline, wording]


var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  TIMELINE: Timeline
  READ: proc (): Picks  ## Hold routine of page that gives picks as they stand.
  RESTORE: proc (picks: Picks)  ## Hold routine of page that shows picks.
  IS_KEY_DOWN = false  ## Tell whether person holds key at slider, which then moves it again.
  BUTTON_UNDO, BUTTON_REDO: JsObject


proc showButtons() =
  ## Say on each button whether it has step to go to.
  BUTTON_UNDO.setAttribute("aria-disabled", cstring($not TIMELINE.isUndoable))
  BUTTON_REDO.setAttribute("aria-disabled", cstring($not TIMELINE.isRedoable))


proc recordUndo*(picks: Picks) =
  ## Take picks that person made as step of its own, after act that no step holds yet.
  TIMELINE.record READ()
  TIMELINE.record(picks)
  showButtons()


proc endAct() =
  ## Take picks as they stand as step, once person ends act at slider.
  if not IS_KEY_DOWN: recordUndo(READ())


proc turnKey(is_down: bool) =
  ## Keep whether key is down at slider; act ends as person lets it go.
  IS_KEY_DOWN = is_down
  endAct()


proc go(is_back: bool) =
  ## Go by one step from what page shows now, and have page show it.
  recordUndo(READ())
  let picks = (if is_back: TIMELINE.undo else: TIMELINE.redo)
  if picks.isSome: RESTORE(picks.get)
  showButtons()


proc takeKey(event: JsObject) =
  ## Undo at Ctrl+Z, and redo at Ctrl+Shift+Z or Ctrl+Y; Command stands for Ctrl on Mac.
  ##   Person who knows no file of settings finds undo where each editor has it.
  ##   Field that person types into keeps its own undo.
  ##   Key that person gave to other act does that act alone.
  if event.isTyping or event.defaultPrevented.to(bool): return
  if not (event.ctrlKey.to(bool) or event.metaKey.to(bool)) or event.altKey.to(bool): return
  let is_shifted = event.shiftKey.to(bool)
  case $event.key.toLowerCase().to(cstring)
  of "z": go(is_back = not is_shifted)
  of "y": go(is_back = false)
  else: return
  event.preventDefault()


proc prepareUndo*(read: proc (): Picks, restore: proc (picks: Picks)) =
  ## Add both buttons beside acts of person, and start from picks that page opens on.
  TIMELINE = initTimeline(read())
  READ = read
  RESTORE = restore
  BUTTON_UNDO = make("button", Message.NameUndo)
  BUTTON_REDO = make("button", Message.NameRedo)
  BUTTON_UNDO.listen("click", proc (event: JsObject) = go(is_back = true))
  BUTTON_REDO.listen("click", proc (event: JsObject) = go(is_back = false))
  for button in [BUTTON_UNDO, BUTTON_REDO]:
    button["type"] = cstring("button")
    byId("acts").append(button)
  DOCUMENT.listen("keydown", takeKey)
  byId("turn").listen("change", proc (event: JsObject) = endAct())
  byId("turn").listen("keydown", proc (event: JsObject) = turnKey(is_down = true))
  for kind in ["keyup", "blur"]:  # Focus can leave while key is down, and key then ends elsewhere.
    byId("turn").listen(kind, proc (event: JsObject) = turnKey(is_down = false))
  showButtons()

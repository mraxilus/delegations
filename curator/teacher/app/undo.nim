## Let person undo and redo each pick of page, by two buttons and by keys that editors use.
##   Module makes its own buttons, so project that leaves it out changes no other file but lines
##       that name it.
##   Page gives routine that restores picks, and this module calls it with step that it goes to.
##   Button with nothing to do stays in place and keeps focus of keyboard, so it says so by
##       `aria-disabled`.
##     Rejected: `disabled`, since focus goes to `body` one frame after person undoes last step.

{.experimental: "strictFuncs".}

import std/[jsffi, options]

import ./[browser, picks, shown, timeline]


var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  TIMELINE: Timeline
  RESTORE: proc (picks: Picks)  ## Hold routine of page that shows picks.
  BUTTON_UNDO, BUTTON_REDO: JsObject


proc showButtons() =
  ## Say on each button whether it has step to go to.
  BUTTON_UNDO.setAttribute("aria-disabled", cstring($not TIMELINE.isUndoable))
  BUTTON_REDO.setAttribute("aria-disabled", cstring($not TIMELINE.isRedoable))


proc recordUndo*(picks: Picks) =
  ## Take picks that person made as step of its own.
  TIMELINE.record(picks)
  showButtons()


proc go(is_back: bool) =
  ## Go by one step, and have page show it.
  let picks = (if is_back: TIMELINE.undo else: TIMELINE.redo)
  if picks.isSome: RESTORE(picks.get)
  showButtons()


proc takeKey(event: JsObject) =
  ## Undo at Ctrl+Z, and redo at Ctrl+Shift+Z or Ctrl+Y; Command stands for Ctrl on Mac.
  if not (event.ctrlKey.to(bool) or event.metaKey.to(bool)) or event.altKey.to(bool): return
  let is_shifted = event.shiftKey.to(bool)
  case $event.key.toLowerCase().to(cstring)
  of "z": go(is_back = not is_shifted)
  of "y": go(is_back = false)
  else: return
  event.preventDefault()


proc prepareUndo*(picks: Picks, restore: proc (picks: Picks)) =
  ## Add both buttons beside acts of person, and start from picks that page opens on.
  TIMELINE = initTimeline(picks)
  RESTORE = restore
  BUTTON_UNDO = make("button", text = Message.NameUndo.words(LANGUAGE_PAGE))
  BUTTON_REDO = make("button", text = Message.NameRedo.words(LANGUAGE_PAGE))
  BUTTON_UNDO.listen("click", proc (event: JsObject) = go(is_back = true))
  BUTTON_REDO.listen("click", proc (event: JsObject) = go(is_back = false))
  for button in [BUTTON_UNDO, BUTTON_REDO]:
    button["type"] = cstring("button")
    byId("acts").append(button)
  DOCUMENT.listen("keydown", takeKey)
  showButtons()

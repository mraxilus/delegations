## Let person undo and redo each pick of window, by keys that page takes too (`timeline.nim`).
##   Module keeps steps, so project that leaves undo out changes no other file but lines that name
##       it, as at `undo.nim` of page.
##   Window gives routine that reads its picks, and one that restores them.
##     Slider tells end of each act. Key that person holds there ends one at each repeat, so step
##         waits until person lets it go, as on page.
##     Wheel turns colours many times for one act, and system tells no end of it.
##       So turns up to next act are one step, which that act closes.

{.experimental: "strictFuncs".}

import std/options

import glazier/sdl3

import ./[picks, timeline]


var  #  Hold steps, and routines of window; event comes alone, so they are global.
  TIMELINE: Timeline
  READ: proc (): Picks  ## Hold routine of window that gives picks as they stand.
  RESTORE: proc (picks: Picks)  ## Hold routine of window that shows picks.
  IS_KEY_DOWN: bool  ## Tell whether person holds key, which can move slider again.
  IS_ACT_OPEN: bool  ## Tell whether act at slider waits for end of that key.


proc isOpen*(way: Way): bool =
  ## Tell whether any step stands that way, so button can say so.
  ##   Act that no step holds yet can be undone too, and it drops each step that was undone.
  let is_new = not TIMELINE.isAt(READ())
  if way == Way.Undo: is_new or TIMELINE.isUndoable else: TIMELINE.isRedoable and not is_new


proc recordUndo*(picks: Picks) =
  ## Take picks that person made as step of its own, after act that no step holds yet.
  TIMELINE.record READ()
  TIMELINE.record(picks)


proc endActUndo*() =
  ## Take picks as they stand as step, once person ends act at slider.
  IS_ACT_OPEN = IS_KEY_DOWN
  if not IS_KEY_DOWN: recordUndo(READ())


proc turnKeyUndo*(is_down: bool) =
  ## Keep whether key is down; act at slider that waited for it ends as person lets it go.
  IS_KEY_DOWN = is_down
  if IS_ACT_OPEN and not is_down: endActUndo()


proc goUndo*(way: Way) =
  ## Go by one step from what window shows now, and have window show it.
  recordUndo(READ())
  let picks = (if way == Way.Undo: TIMELINE.undo else: TIMELINE.redo)
  if picks.isSome: RESTORE(picks.get)


proc takeKeyUndo*(event: KeyboardEvent): bool =
  ## Go over steps where key asks for it, and tell whether it does.
  if (event.modifiers and (MODIFIER_COMMAND or MODIFIER_CONTROL)) == 0: return
  if (event.modifiers and MODIFIER_ALT) != 0 or event.keycode > uint32('z'): return
  let way = toWay($chr(event.keycode), (event.modifiers and MODIFIER_SHIFT) != 0)
  if way.isNone: return
  goUndo(way.get)
  true


proc prepareUndo*(read: proc (): Picks, restore: proc (picks: Picks)) =
  ## Begin with picks that window opens on.
  (TIMELINE, READ, RESTORE) = (initTimeline(read()), read, restore)

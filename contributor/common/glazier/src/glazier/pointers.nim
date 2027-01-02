## Name shapes of pointer, which tell person what press does where it stands.
##   Internal of glazier: `controls.nim` says which one counts, and `windows.nim` shows it. Both
##       export it, so program reaches it by either.
##   Each has name that `cursor` of style sheet gives it, by which `windows.nim` finds its picture.
##   Cost: shape that no user needs yet has no name here. Page of repository shows few others.

{.experimental: "strictFuncs".}


type PointerShape* {.pure.} = enum
  ## Define how pointer looks, by name that style sheet has for it.
  Arrow = "default"
  Hand = "pointer"  ## Say that press goes on to other place, or does something.
  Beam = "text"  ## Say that press puts caret into text.
  Across = "ew-resize"  ## Say that drag moves number, or edge, across.
  Down = "ns-resize"  ## Say that drag moves edge up or down.
  Free = "move"  ## Say that drag moves thing any way.

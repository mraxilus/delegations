## Name shapes of pointer, which tell person what press does where it stands.
##   Internal of glazier: `controls.nim` says which one counts, and `windows.nim` shows it. Both
##       export it, so program reaches it by either.
##   |----------|-----------------------------------|
##   | Name     | `cursor` of style sheet           |
##   |----------|-----------------------------------|
##   | `Arrow`  | `default`                         |
##   | `Hand`   | `pointer`                         |
##   | `Beam`   | `text`                            |
##   | `Across` | `ew-resize`                       |
##   |----------|-----------------------------------|
##   Cost: shape that no user needs yet has no name here. Page of repository shows few others.

{.experimental: "strictFuncs".}


type PointerShape* {.pure.} = enum  ## Define how pointer looks.
  Arrow,
  Hand,  # Press goes on to other place, or does something.
  Beam,  # Press puts caret into text.
  Across,  # Drag moves number, or edge, across.

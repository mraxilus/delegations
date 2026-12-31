## Give parts of window, so one core serves browser page and desktop window alike; umbrella.
##   User brings its own looks, colours and words, and glazier holds none of them.
##   |------------------|------------------------------------------------------|---------|
##   | Module           | Holds                                                | Links   |
##   |------------------|------------------------------------------------------|---------|
##   | `alternates.nim` | letter in form that suits its neighbours             | nothing |
##   | `films.nim`      | film as file, i.e. animated PNG                      | zlib    |
##   | `kerning.nim`    | how far letter moves towards one before it           | nothing |
##   | `letters.nim`    | letter, its halo and its shadow in pixels            | nothing |
##   | `pictures.nim`   | picture as file, i.e. PNG                            | zlib    |
##   | `saves.nim`      | any file, and old one until that is whole            | nothing |
##   | `shapes.nim`     | box, border, line and shadow in pixels               | nothing |
##   |------------------|------------------------------------------------------|---------|
##   Umbrella is for program that opens window, and links what each of its modules links.
##     Cost: program that opens none imports module it needs alone, as `glazier/pictures`.
##   Two modules stand outside it, since test or build of program takes them, and no window does.
##     `words.nim` makes shown words longer, so test can ask whether their box holds them.
##     `literals.nim` finds words that source writes itself, past table that should hold them.
##
##   Order of types, each built from those before it:
##     Save -> saves
##     [saves, RowFirst] -> pictures
##     [saves, pictures] -> Film -> films
##     [Patch, Place] -> Area
##     Area -> [Placing, StepOutline] -> letters
##          -> Box -> shapes
##     Glyphs -> Kerning -> kerning
##     Alternates -> alternates
##
##   TODO: Add window of system, controls and comparison of both front-ends.
##     They stand in `contributor/ronri/pga_visualiser`, and #1986 gives order in which they move.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./glazier/[alternates, films, kerning, letters, pictures, saves, shapes]

export alternates, films, kerning, letters, pictures, saves, shapes

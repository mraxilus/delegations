## Give parts of window, so one core serves browser page and desktop window alike; umbrella.
##   User brings its own looks, colours and words, and glazier holds none of them.
##   |------------------|------------------------------------------------------|---------|
##   | Module           | Holds                                                | Links   |
##   |------------------|------------------------------------------------------|---------|
##   | `acts.nim`       | event of window on its way to control or to scene    | SDL3,   |
##   |                  |                                                      | OpenGL  |
##   | `alternates.nim` | letter in form that suits its neighbours             | nothing |
##   | `controls.nim`   | what pointer, finger and keys do to controls         | nothing |
##   | `dialogs.nim`    | question for file, in dialog of system               | SDL3,   |
##   |                  |                                                      | OpenGL  |
##   | `fields.nim`     | field of window for text or number that person types | SDL3    |
##   | `films.nim`      | film as file, i.e. animated PNG                      | zlib    |
##   | `glyphs.nim`     | font face: letters, their widths and their outlines  | nothing |
##   | `kerning.nim`    | how far letter moves towards one before it           | nothing |
##   | `letters.nim`    | letter, its halo and its shadow in pixels            | nothing |
##   | `lines.nim`      | line of text: its letters, their places, its breaks  | nothing |
##   | `lists.nim`      | list that opens, from which person chooses one name  | nothing |
##   | `numbers.nim`    | number in field: its text, its steps, its letters    | nothing |
##   | `panes.nim`      | text, boxes, lines and pictures over scene of window | SDL3,   |
##   |                  |                                                      | OpenGL  |
##   | `pictures.nim`   | picture as file, i.e. PNG                            | zlib    |
##   | `saves.nim`      | any file, and old one until that is whole            | nothing |
##   | `scrolls.nim`    | how part scrolls under wheel, key and finger         | nothing |
##   | `shapes.nim`     | box, border, line and shadow in pixels               | nothing |
##   | `textures.nim`   | picture of plain pixels in window                    | SDL3,   |
##   |                  |                                                      | OpenGL  |
##   | `typing.nim`     | what keys do in text field, and what undo takes back | nothing |
##   | `views.nim`      | scene in part of window, and where pointer is in it  | SDL3,   |
##   |                  |                                                      | OpenGL  |
##   | `windows.nim`    | window of system, with its scale and its events      | SDL3,   |
##   |                  |                                                      | OpenGL  |
##   |------------------|------------------------------------------------------|---------|
##   Umbrella is for program that opens window, and links what each of its modules links.
##     Cost: program that opens none imports module it needs alone, as `glazier/pictures`.
##
##   Five modules stand outside it.
##     `sdl3.nim` and `opengl.nim` bind libraries one to one, and share too plain words.
##     Test or build of program takes others, and no window does.
##       `builds.nim` stands SDL3 and font faces ready, gives flags that compile program, and lays
##           out folder that person on Windows gets.
##       `words.nim` makes shown words longer, so test can ask whether their box holds them.
##       `literals.nim` finds words that source writes itself, past table that should hold them.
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
##     [Programs, Alternates, Script] -> FontFace
##     [FontFace, StepOutline] -> glyphs
##     Letter -> Line
##     [FontFace, Style, Line] -> lines
##     [Extent, Frame, PointerShape] -> Window -> windows
##     Window -> Answer -> dialogs
##     [Glide, Finger, Run, Boost] -> Scroll -> scrolls
##     [Box, Scroll, Turns, PointerShape] -> Controls -> controls
##     [Window, Controls] -> acts
##     Typed -> Steps -> typing
##     [Typed, Stop] -> ActField
##     [Typed, Stop, ActField] -> Caret
##     [Controls, Steps, Caret, Line] -> Fields -> fields
##     [Controls, Word] -> Lists -> lists
##     [Window, FrameLaid] -> Texture -> textures
##     [Window, FrameLaid, Settings] -> views
##     [Key, Patch] -> Tile -> Store
##     [Colour, Shadow] -> StyleBox
##     [Area, Store, Quad, Step] -> Plan
##     [Plan, Texture, Line, FontFace, StyleBox] -> Pane -> panes
##
##   TODO: Add words said aloud; compare both front-ends.
##     They stand in `contributor/ronri/pga_visualiser`, and #1986 gives order in which they move.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./glazier/[
  acts, alternates, controls, dialogs, fields, films, glyphs, kerning, letters, lines, lists,
  numbers, panes, pictures, saves, scrolls, shapes, textures, typing, views, windows
]

export acts, alternates, controls, dialogs, fields, films, glyphs, kerning, letters, lines
export lists, numbers, panes, pictures, saves, scrolls, shapes, textures, typing, views, windows

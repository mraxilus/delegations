## Let every way of input reach every action of program, alone or with another.
##   Program lists its actions once, each with parameters that it takes, and module does all else.
##
##   |--------------|----------------------------------------------------------------------|
##   | Module       | Holds                                                                |
##   |--------------|----------------------------------------------------------------------|
##   | `amounts`    | amounts as short decimals, and their steps                           |
##   | `places`     | place as its row and its column, i.e. `45`, and strokes of them      |
##   | `words`      | each word that module shows, in English and in lojban                |
##   | `parameters` | six kinds of parameter, and what action needs of them                |
##   | `texts`      | nodes of NIF, each with place where it stands                        |
##   | `files`      | actions out of file, and out of line in brackets                     |
##   | `chords`     | key that person presses, by name that file gives it                  |
##   | `dialogues`  | action in making, input focus of all modalities, their few signals   |
##   | `lines`      | action out of line that person typed or spoke                        |
##   | `settings`   | program of settings out of one table, and its file                   |
##   | `topics`     | few topics that sort actions, out of tags of each                    |
##   | `outlines`   | rows of menu as tree, with one branch open                           |
##   |--------------|----------------------------------------------------------------------|
##
##   Import `tailor` for whole surface; `dialogues` and `lines` say which routines program gives.
##     Program of settings alone gives table in their place (`settings`).
##   Page imports `tailor/pages` too, for key, file and text that browser keeps.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import tailor/[
  amounts, chords, dialogues, files, lines, outlines, parameters, places, settings, texts, topics,
  words
]

export
  amounts, chords, dialogues, files, lines, outlines, parameters, places, settings, texts, topics,
  words

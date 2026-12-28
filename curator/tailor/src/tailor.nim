## Let every way of input reach every act of program, alone or with another.
##   Program lists its acts once, each with parts that it takes, and module does all else.
##
##   |-------------|-----------------------------------------------------------------|
##   | Module      | Holds                                                           |
##   |-------------|-----------------------------------------------------------------|
##   | `places`    | place as its row and its column, i.e. `45`, and strokes of them |
##   | `parts`     | six kinds of part, and what act needs of them                   |
##   | `texts`     | nodes of NIF, each with place where it stands                   |
##   | `files`     | acts out of file, and out of line in brackets                   |
##   | `dialogues` | act in making, hand that all media share, and their few signals |
##   |-------------|-----------------------------------------------------------------|
##
##   Import `tailor` for whole surface; `dialogues` says which routines program gives.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import tailor/[dialogues, files, parts, places, texts]

export dialogues, files, parts, places, texts

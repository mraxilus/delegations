## Let every way of input reach every act of program, alone or with another.
##   Program lists its acts once, each with parts that it takes, and module does all else.
##
##   |-------------|-----------------------------------------------------------------|
##   | Module      | Holds                                                           |
##   |-------------|-----------------------------------------------------------------|
##   | `amounts`   | amounts as short decimals, and their steps                      |
##   | `places`    | place as its row and its column, i.e. `45`, and strokes of them |
##   | `words`     | each word that module shows, in English and in lojban           |
##   | `parts`     | six kinds of part, and what act needs of them                   |
##   | `texts`     | nodes of NIF, each with place where it stands                   |
##   | `files`     | acts out of file, and out of line in brackets                   |
##   | `dialogues` | act in making, hand that all media share, and their few signals |
##   | `lines`     | act out of line that person typed or spoke                      |
##   | `settings`  | program of settings out of one table, and its file              |
##   | `topics`    | few topics that sort acts, out of tags of each                  |
##   | `outlines`  | rows of menu as tree, with one branch open                      |
##   |-------------|-----------------------------------------------------------------|
##
##   Import `tailor` for whole surface; `dialogues` and `lines` say which routines program gives.
##     Program of settings alone gives table in their place (`settings`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import tailor/[
  amounts, dialogues, files, lines, outlines, parts, places, settings, texts, topics, words
]

export
  amounts, dialogues, files, lines, outlines, parts, places, settings, texts, topics, words

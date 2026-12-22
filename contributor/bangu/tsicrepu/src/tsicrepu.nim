## Write lojban speech as text by its sounds, for parser to read as audio arrives.
##   Umbrella module: re-exports surface of each module, in order reader learns subject.
##   Authority is `The Complete Lojban Language` (CLL), chapter 3.
##
##   |---------|-------------------------------------------------|----------|
##   | Module  | Concept                                         | CLL      |
##   |---------|-------------------------------------------------|----------|
##   | sounds  | each sound of lojban, and its letters           | 3.1-5    |
##   | text    | text of sounds, with pause, syllable and stress | 3.3, 3.9 |
##   |---------|-------------------------------------------------|----------|
##
##   Nothing here hears audio yet: Architect rules first on how it does (`PROVENANCE.md`, Open
##       questions).
##   Whatever hears gives `Heard`, so text it writes stays same under each ruling.
##   Order of compile-time type bootstrapping:
##     Sound -> Heard
##     Heard -> Writer

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./tsicrepu/[sounds, text]

export sounds, text

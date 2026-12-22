## Write lojban speech as its syllables, as leaves of tree that parser builds.
##   Umbrella module: re-exports surface of each module, in order reader learns subject.
##   Authority is `The Complete Lojban Language` (CLL), chapter 3.
##
##   |---------|-----------------------------------------------------|----------|
##   | Module  | Concept                                             | CLL      |
##   |---------|-----------------------------------------------------|----------|
##   | sounds  | each sound of lojban, and its letters               | 3.1-5    |
##   | leaves  | sounds heard, gathered into syllables with stress   | 3.3, 3.9 |
##   |         | syllable missing, with chance of each likely reason |          |
##   | nif     | leaves in NIF of parser, and as text it reads       |          |
##   |---------|-----------------------------------------------------|----------|
##
##   Nothing here hears audio yet: Architect rules first on how it does (`PROVENANCE.md`, Open
##       questions).
##   Whatever hears gives `Heard`, so its leaves stay same under each ruling.
##   Order of compile-time type bootstrapping:
##     Reason -> Chances
##     [Chances, Moment, Sound] -> Heard
##     [Chances, Moment] -> Leaf
##     [Heard, Leaf] -> Collector

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./tsicrepu/[leaves, nif, sounds]

export leaves, nif, sounds

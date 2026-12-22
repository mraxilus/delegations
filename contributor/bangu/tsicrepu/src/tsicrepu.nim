## Write lojban speech as its syllables, as leaves of tree that parser builds.
##   Umbrella module: re-exports surface of each module, in order reader learns subject.
##   Authority is `The Complete Lojban Language` (CLL), chapter 3.
##
##   |-------------|-----------------------------------------------------|---------------|
##   | Module      | Concept                                             | CLL           |
##   |-------------|-----------------------------------------------------|---------------|
##   | waves       | recorded file as samples, and their loudness        |               |
##   | spectra     | loudness of each pitch band over time               |               |
##   | sounds      | each sound of lojban, and its letters               | 3.1-5         |
##   | leaves      | sounds heard, gathered into syllables with stress   | 3.3, 3.9      |
##   |             | syllable missing, with chance of each likely reason |               |
##   | nif         | leaves in NIF of parser, and as text it reads       |               |
##   |-------------|-----------------------------------------------------|---------------|
##
##   Order of compile-time type bootstrapping:
##     Reason -> Chances
##     [Chances, Moment, Sound] -> Heard
##     [Chances, KindLeaf, Moment] -> Leaf
##     [Heard, KindLeaf] -> Collector

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./tsicrepu/[leaves, nif, sounds, spectra, waves]

export leaves, nif, sounds, waves
export spectra except transform

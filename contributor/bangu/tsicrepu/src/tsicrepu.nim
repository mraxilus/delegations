## Write lojban speech as its syllables, as leaves of tree that parser builds.
##   Umbrella module: re-exports surface of each module, in order reader learns subject.
##   Authority is `The Complete Lojban Language` (CLL), chapter 3.
##
##   |-------------|-----------------------------------------------------|---------------|
##   | Module      | Concept                                             | CLL           |
##   |-------------|-----------------------------------------------------|---------------|
##   | waves       | recorded file as samples, and their loudness        |               |
##   | spectra     | loudness of each pitch band over time               |               |
##   | phones      | what each symbol of phonetic alphabet is to lojban  | 3.2, 3.8, 3.10|
##   | recognisers | published model that gives chance of each symbol    |               |
##   | hearing     | chances over time judged as sounds, clear or not    | 3.2-10        |
##   | sounds      | each sound of lojban, and its letters               | 3.1-5         |
##   | leaves      | sounds heard, gathered into syllables               | 3.3           |
##   |             | syllable with chance of its stress                  | 3.9           |
##   |             | syllable missing, with chance of each likely reason |               |
##   | nif         | leaves in NIF of parser, and as text it reads       |               |
##   |-------------|-----------------------------------------------------|---------------|
##
##   Whole path is `recogniser.hear(wave.toSpectrum).toHeards(wave).toLeaves` (`app/listen.nim`).
##   Whole recording is heard at once, so live speech waits for hearing that takes it in parts.
##   `Shares` and `Heard` part recogniser from judge, and judge from collector.
##     So model trained here can replace published one, and nothing after it changes.
##   Order of compile-time type bootstrapping:
##     [Percent, Reason] -> Chances
##     [Chances, Moment, Percent, Sound] -> Heard
##     [Chances, KindLeaf, Moment, Percent] -> Leaf
##     [Heard, KindLeaf] -> Collector
##     [Role, Sound] -> Phone
##     Sound -> Shares
##     Phone -> Recogniser
##     [Shares, Sound] -> Judged

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./tsicrepu/[hearing, leaves, nif, phones, recognisers, sounds, spectra, waves]

export hearing, leaves, nif, phones, recognisers, sounds, waves
export spectra except transform

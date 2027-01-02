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
##   | runtimes    | model of any file, run by library that opens it     |               |
##   | recognisers | model that gives chance of each symbol over time    |               |
##   | hearing     | chances over time judged as sounds, clear or not    | 3.2-10        |
##   | sounds      | each sound of lojban, and its letters               | 3.1-5         |
##   | leaves      | sounds heard, gathered into syllables               | 3.3           |
##   |             | syllable with chance of its stress                  | 3.9           |
##   |             | syllable missing, with chance of each likely reason |               |
##   | nif         | leaves in NIF of parser, and as text it reads       |               |
##   | listening   | each stage above, run while audio arrives           |               |
##   |             | recording of any length heard, in windows           |               |
##   | matches     | syllables heard, as nearest of few known lines      |               |
##   |-------------|-----------------------------------------------------|---------------|
##
##   Recorded speech is `wave.toSpectrum.hearWhole(hear).toHeards(wave).toLeaves`
##       (`app/listen.nim`).
##   Live speech is `listener.listen(samples, hear)` for each part of it (`app/live.nim`).
##   `Shares` and `Heard` part recogniser from judge, and judge from collector.
##     So one model can replace other, and nothing after it changes.
##   Order of compile-time type bootstrapping:
##     [Percent, Reason] -> Chances
##     [Chances, Moment, Percent, Sound] -> Heard
##     [Chances, KindLeaf, Moment, Percent] -> Leaf
##     [Heard, KindLeaf] -> Collector
##     [Role, Sound] -> Phone
##     Sound -> Shares
##     Phone -> Recogniser
##     [Shares, Sound] -> Judged
##     [Heard, Judged, Shares] -> Judge
##     [Shares, Spectrum] -> Hear
##     [Collector, Judge, Loudness, Spectrum] -> Listener

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./tsicrepu/[
  hearing, leaves, listening, matches, nif, phones, recognisers, sounds, spectra, waves
]

export leaves, listening, matches, nif, phones, recognisers, sounds, waves
export hearing except Judge, Loudness, add, finish, gather
export spectra except transform

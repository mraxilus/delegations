discard """
action: run
targets: "js"
cmd: "nim $target --hints:off -d:testing -d:release -d:nodejs $options $file"
"""
## Run suites of what page runs, compiled to JavaScript, since page runs them there (IX.5).
##   JavaScript is its own configuration of same suites, so this stub imports them (IX.7).
##   `test_suites.nim` runs every suite natively; this one runs each that page reaches.
##   Rest read files or processes, or teach model, which page never does.
##   Nim 2.4.4 lost each chance of foreign sound here, until `phones.nim` left `array[bool, …]`.
##   Abort define is left out, so every failing test reports in one run.
##   Laws of thousands of cases take one in `CASES_EACH` here (`suites/speaker.nim`).
##   Cost: each suite here compiles twice, once for each backend.

{.warning[UnusedImport]: off.}  # suite runs for effect and exports nothing

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./suites/[
  test_actions, test_commands, test_excerpts, test_hearing, test_leaves, test_listening,
  test_matches, test_nif, test_paces, test_phones, test_shown, test_sounds, test_spectra,
  test_waves, test_words,
]

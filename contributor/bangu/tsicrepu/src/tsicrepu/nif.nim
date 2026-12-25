## Spell leaves in NIF of parser, and as text that parser reads.
##   Tree of text and tree of syllables are one tree, as Architect ruled on #919.
##     Parser owns its form, so this module takes header from `ricysoho`.
##     Its `toLeaves` reads each leaf here, and its tree of speech holds them (#1577).
##
##   |---------------------------------------------------|--------------------------------------|
##   | NIF                                               | Leaf                                 |
##   |---------------------------------------------------|--------------------------------------|
##   | `(slaka 3 6 "KLA" 200 460 (basna 88))`            | syllable, chance of its stress       |
##   | `(claxu 7 8 "?" 460 620 (savru 60) (smaji 40))`   | missing syllable, chances of reasons |
##   | `(claxu 7 11 "¿e?" 460 620 (savru 60) (smaji 40))`| same, whose guess is `e` (#918D9)    |
##   | `(denpa 8 9 "." 620 620)`                         | pause, at time where it starts       |
##   |---------------------------------------------------|--------------------------------------|
##
##   First three children are bytes and letters, as each word of parser has them.
##   Next two are milliseconds of audio, which no word of parser has.
##   Tag is one gismu, as parser names node that CLL gives no name.
##     `slaka` is syllable, `denpa` pauses, `claxu` lacks something, and `basna` stresses.
##     Reason takes gismu too, as `savru` where noise hid sound (`PROVENANCE.md`, NIF).
##   Stress stands in either kind of syllable, and is left out where audio does not tell.
##   Letters take `h` for `'`, as words of parser do.
##   Reasons stand most likely first, and reason with no chance is left out.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, sequtils, strformat, strutils]

from ricysoho import HEADER
import ./leaves

export HEADER


const  #  Name tags of leaves; parser reads reason of any name.
  LUT_TAG_BY_KIND*: array[KindLeaf, string] = [
    KindLeaf.Syllable: "slaka",
    KindLeaf.Missing: "claxu",
    KindLeaf.Pause: "denpa",
  ]
    ## Name tag of each kind of leaf.
  LUT_TAG_BY_REASON*: array[Reason, string] = [
    Reason.Blend: "jbini",  # Between.
    Reason.Cut: "cirko",  # Loses.
    Reason.Foreign: "fange",  # Alien.
    Reason.Noise: "savru",  # Noise.
    Reason.Quiet: "smaji",  # Quiet.
  ]
    ## Name tag of each reason, as parser asked for on #1577.
  TAG_STRESS* = "basna"  ## Name tag of chance of stress.


func toNif*(leaf: Leaf): string =
  ## Spell one leaf as one line of NIF, which follows `HEADER` or line before.
  let letters = leaf.letters.replace('\'', 'h')
  result = &"({LUT_TAG_BY_KIND[leaf.kind]} {leaf.start} {leaf.finish} \"{letters}\" " &
      &"{leaf.time_start} {leaf.time_finish}"
  if leaf.stress.isSome: result.add &" ({TAG_STRESS} {leaf.stress.get})"
  if leaf.kind == KindLeaf.Missing:
    let reasons = Reason.toSeq.filterIt(leaf.chances[it] > 0)
    for reason in reasons.sortedByIt(-leaf.chances[it]):
      result.add &" ({LUT_TAG_BY_REASON[reason]} {leaf.chances[reason]})"
  result.add ")\n"


func toNif*(leaves: openArray[Leaf]): string =
  ## Spell whole speech as one module of NIF.
  ##   Live speech takes `HEADER` once, then each leaf by itself, or header comes again each time.
  result = HEADER
  for leaf in leaves: result.add leaf.toNif


func toText*(leaves: openArray[Leaf], start = 0): string =
  ## Spell leaves as text that parser reads, with comma between two syllables (3.3).
  ##   Each leaf stands at its own bytes, so byte that parser gives leads back to its leaf.
  ##   Live speech gives its leaves in parts, and `start` counts bytes of parts before.
  for leaf in leaves:
    if start + result.len < leaf.start: result.add ','
    result.add leaf.letters

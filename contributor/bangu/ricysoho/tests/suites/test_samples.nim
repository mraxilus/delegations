## cipra le mupli pe le papri pe lo nu ciska to `#1382` toi
##   .i le genturfa'i cu tcidu ro valsi pe ro mupli
##   .i le re cmalu mupli cu du le re xe fanva poi `D2 a` cuxna ke'a

{.experimental: "strictFuncs".}

import std/[options, sequtils, unittest]

import ../../src/ricysoho/prose

import ../../src/browser/samples_layers


const  # lo stodi pe le cipra pe lo mupli
  COUNTS_SHORT = [("la .gendlin.", 90), ("la .kits.", 219)]
    ## lo cmene be ro cmalu mupli be'o jo'u lo te kancu be lo valsi to `D2 a` pe `#1382` toi



suite "Internal: Samples":
  test "Each sample reads whole, with no word refused":
    for (name, text) in SAMPLES:
      let reading = text.readTextMarked
      checkpoint name
      check reading.tree.stop.isNone  # `#1382`
      check reading.occurrences.allIt(it.reading.is_word)  # `#1382`


  test "Short samples hold the two translations that #1382D2 a chose, by count of words":
    for (name, count) in COUNTS_SHORT:
      let found = SAMPLES.filterIt(it[0] == name)
      checkpoint name
      check found.len == 1  # `#1382D2 a`
      if found.len == 1: check found[0][1].readTextMarked.occurrences.len == count  # `#1382D2 a`

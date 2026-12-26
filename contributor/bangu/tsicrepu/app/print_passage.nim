## Print passage that speaker reads aloud: place, lojban and meaning of each sentence.
##   `nim r tools/build.nim passage` runs this.
##   Places are those that `judge` names, so speaker finds sentence to read again.
##   Exit: 0 done.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./teaching/passage


when isMainModule:
  stdout.write PASSAGE.toPage

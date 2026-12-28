## Present four works, and faults of speed that can be planted in each.
##   Profiler must name each fault, so this library is what profiler shows itself on (#1701).
##   Ring of `teacher.nim` stays small example, and needs nothing here; lace draws with it.
##     So project with no page copies `teacher.nim` alone.
##
##   |-------------|--------------------------------------------------------------|
##   | Module      | What it holds                                                |
##   |-------------|--------------------------------------------------------------|
##   | `faults`    | names of works, and of each fault that person can plant      |
##   | `pictures`  | sheet of cells, ramps of colour, shading and census          |
##   | `attractor` | points that all move in each frame                           |
##   | `julia`     | picture whose each cell comes from one long sum              |
##   | `lace`      | grid on ring, which changes seldom and fades                 |
##   | `texts`     | search of 20,000 short texts, for terminal                   |
##   | `hoards`    | past states that nobody reads, which is one fault            |
##   | `studios`   | three works that draw picture, and frame of picked one       |
##   | `stages`    | names of stages of frame, which profiler times               |
##   |-------------|--------------------------------------------------------------|
##
##   Cost: ring size must be prime here, so each build passes `-d:teacher.modulus=5`.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import ./works/[attractor, faults, julia, lace, pictures, stages, studios, texts]

export attractor, faults, julia, lace, pictures, stages, studios, texts

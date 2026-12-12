discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Run every suite that drives neither engine nor browser, as one binary (STYLE.md §6).
##
##   Each suite under `suites/` was its own binary, and each paid its own compile of
##     standard library and of whatever it imports.  Nineteen binaries took 62.4 s under
##     testament, measured on this container; this one took 18.5 s, 11.1 s of it compile.
##     Each suite still runs as it did, at import, under its own `suite` name.
##   No `-d:nimUnittestAbortOnError:on`: failing check does not stop run, so every failure
##     of every suite shows in one run.
##   Debug build, since compile is most of cold run and runner keeps no cache.  Cold, on
##     four cores on 2026-09-24, debug took 14.1 s to 16.4 s and `-d:release` 20.8 s.
##     Release keeps `doAssert`, `assert`, bounds and overflow checks too, so this choice
##     is about time alone.  `test_asks` and `test_limb` were `-d:danger`, which drops bounds,
##     overflow and `assert`; built here they keep all three.
##   Suites that drive engine (`test_engine`, `test_plan`, `test_read`, `test_rigid`) stay
##     binaries of their own, three of them with `-d:danger`, because sweeps are slow.
##     `test_said` is compiled to JavaScript, so it stays one too.
##   This binary links engine's C archive too, through `simulation/rigid.nim`, and calls
##     nothing in it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import
  ./suites/[test_asks, test_axle, test_diagram, test_drawn, test_font_faces, test_frame,
            test_glossary, test_limb, test_map, test_marks, test_plain, test_readme, test_record,
            test_render, test_rotation, test_route, test_shoulder, test_spokes, test_transition,
            test_words, test_workbook]

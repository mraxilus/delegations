discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
"""
## Run every suite that drives neither engine nor browser, as one binary (STYLE.md §6).
##
##   Compiler reads standard library, and each suite's imports, once for all suites.
##     Figures of that saving: `PROVENANCE.md`, Tests, measured 2026-09-24 and unmeasured since.
##     Each suite runs at import, under its own `suite` name.
##   No `-d:nimUnittestAbortOnError:on`: failing check does not stop run.
##     So every failure of every suite shows in one run.
##   Debug build, since compile is most of cold run and runner keeps no cache.
##     Cold, on four cores on 2026-09-24, debug took 14.1 s to 16.4 s and `-d:release` 20.8 s.
##       Binary joined fewer suites then, so both are unmeasured since.
##     Release keeps `doAssert`, `assert`, bounds and overflow checks too.
##       So this choice is about time alone.
##     `test_asks` and `test_limb` keep bounds, overflow and `assert`, which `-d:danger` drops.
##   Suites that drive engine stay binaries of their own, since sweeps are slow.
##     They are `test_engine`, `test_plan`, `test_read` and `test_rigid`, three with `-d:danger`.
##     `test_said` is compiled to JavaScript, so it stays one too.
##   Binary links engine's C archive too, through `simulation/rigid.nim`, and calls nothing in it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import
  ./suites/[test_asks, test_attitudes, test_axle, test_band, test_bridges, test_callers,
            test_cameras, test_clocks, test_cores, test_diagram, test_diaries, test_disks,
            test_drawn, test_equations, test_flacs, test_font_faces, test_forms, test_frame,
            test_gathering, test_glossary, test_greys, test_holds, test_lays, test_limb, test_links,
            test_map, test_marks, test_motions, test_nights, test_packets, test_paths, test_phones,
            test_plain, test_poses, test_readme, test_recalls, test_record, test_recorder_words,
            test_recordings, test_registers, test_render, test_renewals, test_returns,
            test_rotation, test_route, test_sessions, test_shoulder, test_slots, test_sounds,
            test_spans, test_spokes, test_streams, test_strips, test_takes, test_tallies,
            test_tilts, test_transcripts, test_transition, test_updates, test_waits, test_words,
            test_workbook]

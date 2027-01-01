discard """
action: run
cmd: "nim c --hints:off -d:testing -d:release --gcc.options.speed:-O1 $options $file"
"""
## Run every suite that drives neither engine nor browser, as one binary (STYLE.md §6).
##
##   Compiler reads standard library, and each suite's imports, once for all suites.
##     Figures of that saving: `PROVENANCE.md`, Tests, measured 2026-09-24 and unmeasured since.
##     Each suite runs at import, under its own `suite` name.
##   No `-d:nimUnittestAbortOnError:on`: failing check does not stop run.
##     So every failure of every suite shows in one run.
##   Release build at `-O1`, since laws now run for longer than binary compiles.
##     Figures of each build: `PROVENANCE.md`, Tests.
##     Release keeps `doAssert`, `assert`, bounds and overflow checks.
##       So `test_asks` and `test_limb` keep what `-d:danger` drops.
##     Cost: test that crashes prints no trace of where it came from.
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

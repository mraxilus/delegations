## Check invariants of visualiser against deterministically sampled pool of RGA objects.
##
## Suites are named after visualiser's modules rather than Lengyel's chapters:
##   visualiser is tool built on library, not replication of published equations.
##
## Pool is drawn once from seeded generator, so failure reproduces from test name alone.
##   Points are sampled inside box drawn extent covers, so nothing is degenerate.
##   Lines and planes are joined from those points, so collinear cases stay improbable.
##
## `renderer`, `gui` and `panel` are absent, deliberately:
##   each needs live OpenGL context, which test runner has no business opening.
##   What they would test sits below them:
##   `mesh` holds tessellation, `scene` operations and formatting, `camera` transforms.
##
## Each suite is module of its own under `suites/`, sharing `suites/fixtures.nim`.
##   Top-level tests compile into their module's init function.
##     So one module made one C function of whole suite, which one `gcc` compiled alone.
##   One module each gives compiler one C file each, compiled in parallel (PROVENANCE.md, Testing).
##   Imported in alphabetised order (X.5), never read from directory.
##   `test_camera` alone draws from seeded generator as it runs, and no suite before it draws.
##     So each of its tests meets same draws here as alone.
##     Suite drawing as it runs, sorted ahead of it, shifts its draws.
##   Each module also runs alone, e.g. `nim r -d:testing tests/suites/test_motors.nim`.
##
## Run holds every suite, or one part of them, which `visualiser.suites` names.
##   JS backend takes seven times as long as C, so its five parts run beside each other.
##   Parts are near one length there: suite of camera's aim is one alone.
##   Cost: suite that grows makes its part longest, and then moves by hand.

{.experimental: "strictFuncs".}
{.warning[UnusedImport]: off.}  # suite modules run for effect and export nothing

when compileOption("profiler"): import std/nimprof

const SUITES_RUN {.define: "visualiser.suites".} = "every"
  ## Name suites that this run holds.
static:
  doAssert SUITES_RUN in ["every", "aim", "view", "shapes", "scene", "rest"],
    "Run holds every suite, or those of one part; got `" & SUITES_RUN & "`."

when SUITES_RUN in ["every", "aim"]: import ./suites/test_camera_aim

when SUITES_RUN in ["every", "view"]: import ./suites/[test_camera, test_outline]

when SUITES_RUN in ["every", "shapes"]:
  import ./suites/[
    test_anchoring,
    test_exceedance,
    test_extent,
    test_image,
    test_ink,
    test_look,
    test_mesh,
    test_ramp,
    test_shaders,
  ]

when SUITES_RUN in ["every", "scene"]:
  import ./suites/[
    test_history,
    test_objects,
    test_orrery,
    test_saving,
    test_scene,
    test_selection,
    test_share,
  ]

when SUITES_RUN in ["every", "rest"]:
  import ./suites/[
    test_alike,
    test_arenas_frame,
    test_choosing,
    test_declarations,
    test_fingers,
    test_font_faces,
    test_front_ends,
    test_glide,
    test_head,
    test_help,
    test_interaction,
    test_literals,
    test_marking,
    test_message,
    test_motors,
    test_picking,
    test_sdl3,
    test_stretch,
    test_timings,
    test_typing,
    test_wander,
    test_windows,
    test_wording,
  ]

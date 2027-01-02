discard """
action: run
cmd: "nim c --hints:off -d:testing $options $file"
matrix: "--stackTrace:on; -d:release"
"""
## Run every suite that compiled program can run, as one program.
##   Last build is one that ships, with optimiser on (IX.7).

{.experimental: "strictFuncs".}
{.warning[UnusedImport]: off.}  # Suite runs for effect and exports nothing.

when compileOption("profiler"):
  import std/nimprof

import ./suites/[
  test_alternates, test_builds, test_choices, test_controls, test_entries, test_extents, test_faces,
  test_films, test_glyphs, test_kerning, test_letters, test_lines, test_lists, test_literals,
  test_numbers, test_pictures, test_plans, test_readers, test_saves, test_scripts, test_scrolls,
  test_shapes, test_stacking, test_stores, test_typing, test_words,
]

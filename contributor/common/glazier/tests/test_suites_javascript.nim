discard """
action: run
targets: "js"
"""
## Run every suite on backend of page, where parts of window alone refuse to build.

{.experimental: "strictFuncs".}
{.warning[UnusedImport]: off.}  # Suite runs for effect and exports nothing.

when compileOption("profiler"):
  import std/nimprof

import ./suites/[
  test_choices, test_controls, test_entries, test_extents, test_lists, test_literals,
  test_numbers, test_page, test_scrolls, test_typing, test_words,
]

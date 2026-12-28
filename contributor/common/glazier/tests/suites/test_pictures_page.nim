## Hold that page is told to ask its browser for file, since it can write none itself.
##   Suite runs as script alone; `test_pictures.nim` holds writer itself.

{.experimental: "strictFuncs".}

import std/unittest

import ../../src/glazier


suite "Internal: Page":
  test "a page cannot write a file, and the build says so":
    check compiles((Rgb(), RowFirst.Top))  # Page shares types, so writer alone refuses.
    check declared(writePng)  # `test_page_refusal.nim` holds words of refusal.
    check not compiles(writePng("picture.png", 1, [Rgb()]))
    check not compiles(writePng("picture.png", 1, [0'u32]))

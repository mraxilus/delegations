## Hold that page is told to ask its browser for file, since it can write none itself.
##   Suite runs as script alone; other suites hold parts themselves.

{.experimental: "strictFuncs".}

import std/[times, unittest]

import ../../src/glazier



suite "Internal: Page":
  test "a page cannot write a file, and the build says so":
    check compiles(RowFirst.Top)  # Page shares types, so writer alone refuses.
    check declared(writePng)  # `test_picture_page_refusal.nim` holds words of refusal.
    check not compiles(writePng("picture.png", 1, 1, [0'u8, 0, 0]))
    check not compiles(writePng("picture.png", 1, 1, [0'u32]))


  test "a page cannot begin a film, and the build says so":
    check declared(initFilm)  # `test_film_page_refusal.nim` holds words of refusal.
    check not compiles(initFilm("film.png", 1, 1))
    check not compiles((var film = Film(); film.add([0'u32], DurationZero)))
    check not compiles((var film = Film(); discard film.finish))
    check compiles((var film = Film(); film))  # So routines alone refuse.


  test "a page cannot save a file, and the build says so":
    check declared(initSave)  # `test_save_page_refusal.nim` holds words of refusal.
    check not compiles(initSave("file"))
    check not compiles((var save = Save(); save.add "new"))
    check not compiles((var save = Save(); discard save.finish))
    check compiles((var save = Save(); save))  # So routines alone refuse.

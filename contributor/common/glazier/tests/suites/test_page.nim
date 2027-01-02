## Hold that page is told to ask its browser for what it does itself, as files and letters.
##   Suite runs as script alone; other suites hold parts themselves.

{.experimental: "strictFuncs".}

import std/[times, unicode, unittest]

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


  test "a page cannot ink a letter, and the build says so":
    var
      room: Area
      pixels = [0'u8]
    const patch = Patch(width: 1, height: 1)
    check declared(inkLetter)  # `test_letter_page_refusal.nim` holds words of refusal.
    check not compiles(levelInk(0, 0, 0))
    check not compiles(room.inkLetter(patch, [StepOutline()], Placing(), 0, pixels))
    check not compiles(room.inkHalo(patch, [StepOutline()], Placing(), 1, 0, pixels))
    check not compiles(room.inkShadow(patch, [StepOutline()], Placing(), 1, pixels))
    check compiles((var copy = room; discard copy))  # So routines alone refuse.


  test "a page cannot ink a box or a line, and the build says so":
    var
      room: Area
      pixels = [0'u8]
    const patch = Patch(width: 1, height: 1)
    check declared(inkBox)  # `test_box_page_refusal.nim` holds words of refusal.
    check not compiles(room.inkBox(patch, Box(), pixels))
    check not compiles(room.inkBorder(patch, Box(), 1, pixels))
    check not compiles(room.inkShadow(patch, Box(), 1, pixels))
    check declared(inkLine)  # `test_line_page_refusal.nim` holds words of refusal.
    check not compiles(room.inkLine(patch, [Place()], 1, 4, false, pixels))
    check not compiles(room.inkInside(patch, [Place()], pixels))


  test "a page cannot read a font face, and the build says so":
    var
      kerning: Kerning
      glyphs: Glyphs
      alternates: Alternates
      line = [0'u16]
    check not compiles(kerning.read([0'u8], glyphs))
      # `test_kerning_page_refusal.nim` holds words of refusal.
    check kerning.move(Rune('A'), Rune('V')) == 0  # No pair is read, so none moves.
    check not compiles(alternates.read([0'u8]))
      # `test_alternates_page_refusal.nim` holds words of refusal.
    check not compiles(alternates.shape(line))


  test "a page cannot open a window or its dialog, and the build says so":
    check declared(openWindow)  # `test_window_page_refusal.nim` holds words of refusal.
    check not compiles(openWindow("Window", (640, 400)))
    check declared(ask)  # `test_dialog_page_refusal.nim` holds words of refusal.
    check not compiles(ask(Window(), Asked.Save, "Picture", "png"))
    check not compiles(answer())
    check compiles((var window = Window(); discard window))  # So routines alone refuse.


  test "a page cannot take events for controls, and the build says so":
    var
      controls: Controls
      (window, event) = (Window(), 0)
    check declared(takeEvent)  # `test_act_page_refusal.nim` holds words of refusal.
    check not compiles(controls.takeEvent(window, event))
    check not compiles(controls.awaitEvent(window, event, 20))
    check not compiles(controls.take(window, event))
    check not compiles(controls.begin(window))
    check compiles(controls.begin(400.0, 0.0))  # Rules open no window, so they stay.


  test "a page cannot make a texture, and the build says so":
    check declared(initTexture)  # `test_texture_page_refusal.nim` holds words of refusal.
    check not compiles(initTexture())
    check compiles((var texture = Texture(); discard texture))  # So routine alone refuses.

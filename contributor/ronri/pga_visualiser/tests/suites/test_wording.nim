## Run `Wording` suite: one module of shared suite, which `../suites.nim` imports in order.

{.experimental: "strictFuncs".}

import ./fixtures
import ../../tools/catalogue



template written(call: untyped): string =
  ## Run one appender into fresh line, and read what it wrote.
  block:
    var
      line {.inject.}: array[64, char]
      cursor {.inject.} = 0
    call
    finishChars(line, cursor)
    line.toText



suite "Wording":
  test "no two prose keys carry the same text":
    # Empty cell is refused at build time, by `static` block under table.
    #   Two prose keys sharing text is copy-paste: one control took another's key.
    #     Both then move together when only one should.
    #   Labels are held to no such rule, and deliberately.
    #     `NameRowHide` and `NamePickHide` both read "hide", as two buttons honestly wear one word.
    #     Translator may still need them apart.
    #   Key names control, not word.
    for language in Language:
      var seen: Table[string, Wording]
      for key in Wording:
        if key.isNamingControl or key.isSaid or key.isTerm: continue
        let text = $wordingText(language, key)
        if text in seen:
          checkpoint(&"`{key}` says what `{seen[text]}` says: {text}")
          fail()
        seen[text] = key


  test "each language is named by a tag of its own":
    # Page writes that tag into `lang`, and screen reader picks its voice by it.
    var tags: HashSet[string]
    for language in Language:
      check ($language).len in 2..3  # Primary subtag of BCP 47 alone.
      check ($language).allCharsInSet({'a'..'z'})
      tags.incl $language
    check tags.len == ord(Language.high) + 1


  test "every piece of prose reads as one finished sentence":
    # Tooltip and note are prose reader reads, not labels.
    #   Each stops at full stop, carries no stray space, and starts with capital.
    #   Eye notices these three things, and no reviewer reliably does.
    for key in Wording:
      if key.isNamingControl or key.isHelpCell or key.isSaid or key.isTerm: continue
      let text = said(key)
      check text == strip(text)
      check "  " notin text
      check text.endsWith(".")
      check text[0].isUpperAscii


  test "every help cell reads as a fragment, across its row":
    # Cell is neither label nor sentence: reader reads action and outcome across one row.
    #   So capital opening cell or full stop closing it breaks that reading.
    #   Held to fragment's own shape, and to prose's rule that no two say one thing.
    for key in Wording:
      if not key.isHelpCell: continue
      let text = said(key)
      check text == strip(text)
      check "  " notin text
      check not text.endsWith(".")
      check not text[0].isUpperAscii


  test "every name a screen reader says, and every term, is a name and not a sentence":
    # Term stands inside sentence, list or picker, so full stop in it would end that early.
    for key in Wording:
      if not (key.isSaid or key.isTerm): continue
      let text = said(key)
      check text == strip(text)
      check "  " notin text
      check not text.endsWith(".")


  test "every label stays a label":
    # Label is word on control, and holding it to sentence's shape would be wrong check:
    #   "add" ends in no full stop and begins in no capital, and both are right.
    #   What label may not be is padded, doubled-spaced, or long enough to be prose.
    #     Window padded `?` to size its button once, and that put layout in catalogue.
    for key in Wording:
      if not key.isNamingControl: continue
      let text = said(key)
      check text == strip(text)
      check "  " notin text
      check not text.endsWith(".")
      check runeLen(text) <= RUNES_LABEL_MOST


  test "the three that had drifted now read one way, and keep what each side knew":
    # Page and window each said these differently before one catalogue held them.
    #   Pinned here because surviving wording is decision rather than accident.
    #     Where one side knew more, fuller sentence won.
    # Window worded radius tersely; page's prose won.
    check said(TipRowRadius) ==
        "Radius the point is drawn at, in world units; it shrinks with distance."
    # Page named picking alone; window said why view rings what is picked.
    check "rings each one" in said(TipRowSelect)


  test "the application names itself as a name, and every other label stays a word":
    # Label is word on control and stays lower case.
    #   This one is proper noun both front-ends show, window's own caption included.
    #   It was once cased two ways: first word carried its capital where second word did not.
    for word in strutils.splitWhitespace(said(NameTitle)):
      check word[0].isUpperAscii
    for key in Wording:
      if not key.isNamingControl or key == NameTitle: continue
      let text = said(key)
      check not text[0].isUpperAscii


  test "the window's caption reads the catalogue rather than spelling the name again":
    # Window carried its own copy of product's name, which no sweep reached. Title-casing
    #   catalogue alone would have left one build spelling its own name two ways.
    #   Held here rather than beside window because `main` links SDL and GL.
    #     No test binary carries them.
    #   Composition lives in catalogue for exactly that reason.
    check captionWindow(LANGUAGE_DEFAULT).endsWith(said(NameTitle))
    check captionWindow(LANGUAGE_DEFAULT).startsWith(NAME_AUTHORITY)
    check captionWindow(LANGUAGE_DEFAULT).count(said(NameTitle)) == 1


  test "a demo size names itself, and only the opening size says so":
    # Sentence carries figure no catalogue row can hold.
    #   So it is composed from parts catalogue does hold.
    #   Composing is held to here rather than in two front-ends writing it out.
    let told = demoWording(LANGUAGE_DEFAULT, 33, is_default = false)
    check "33 objects" in told
    check "The size everything opens on." notin told
    let told_opening = demoWording(LANGUAGE_DEFAULT, 33, is_default = true)
    check told_opening.endsWith("The size everything opens on.")
    check told.endsWith(".")


  test "a button of a row names its object to the ear, by words that stand on the button":
    # Speech input finds control by words that eye reads on it, so name opens with them.
    for act in [NameRowCommit, NameRowEdit, NameRowHide, NameRowShow, NameRowDelete]:
      check actSaid(LANGUAGE_DEFAULT, act, "ground") == said(act) & " ground"
    # Cross is no word, so its button says one of its own.
    check actSaid(LANGUAGE_DEFAULT, SayRowDiscard, "a ∧ b") == "discard a ∧ b"


  test "one act has one word, and one mark stands on each control that puts something away":
    for language in Language:
      check $wordingText(language, NameRowDelete) == $wordingText(language, NamePickDelete)
      for name in [NameHelpClose, NameListClear, NamePickClose]:
        check $wordingText(language, name) == $wordingText(language, NameRowDiscard)


  test "the view's readings write degrees and multiples of light, as both builds show them":
    var
      line: array[32, char]
      cursor = 0
    appendDegrees(line, cursor, LANGUAGE_DEFAULT, PI / 3.0)
    finishChars(line, cursor)
    check line.toText == "60°"
    cursor = 0
    appendSpeedLight(line, cursor, LANGUAGE_DEFAULT, 3712.84)
    finishChars(line, cursor)
    check line.toText == "3713 c"
    cursor = 0
    appendSpeedLight(line, cursor, LANGUAGE_DEFAULT, 0.0)
    finishChars(line, cursor)
    check line.toText == "0 c"
    # Scale bar's claim, singular at one.
    for (span, text) in [
      (0.5, "0.5 units"), (1.0, "1 unit"), (2.0, "2 units"), (500.0, "500 units"),
    ]:
      cursor = 0
      appendRuler(line, cursor, LANGUAGE_DEFAULT, span)
      finishChars(line, cursor)
      check line.toText == text


  test "a reading the page shares with the window is written once, for both":
    # Page wrote its own copy of each, joined in script from pieces.
    const language = LANGUAGE_DEFAULT
    check written(appendObjectsHeld(line, cursor, language, 3, 5040)) == "(3 of 5040)"
    check written(appendShare(line, cursor, language, 12.34, 400)) == "12.3%, n 400"
    check written(appendCrossing(line, cursor, language, 3.0, 1)) == "3.0, n 1"
    check written(appendMemory(line, cursor, language, 1.5 * 1048576.0, 64.0 * 1048576.0)) ==
        "1.5 / 64 MiB"
    check written(appendFrame(line, cursor, language, 16.7)) == "16.70 ms (60 fps)"
    # Coarse clock can read frame as none at all, and rate then stops.
    check written(appendFrame(line, cursor, language, 0.0)) == "0.00 ms (1000 fps)"
    check written(appendPool(line, cursor, language, 3, 5037)) == "3 active, 5037 free"


  test "the window's own readings put each figure in its place":
    const language = LANGUAGE_DEFAULT
    for milliseconds in [0.0, 27.24, 1234.56]:
      check written(appendDuration(line, cursor, language, milliseconds)) ==
          durationReading(language, milliseconds)
    for (vertices, text) in [(0, "0 vertices"), (1, "1 vertex"), (2, "2 vertices")]:
      check written(appendVertices(line, cursor, language, vertices)) == text
    # Column of times holds figure of five characters twice, whatever time stage took.
    for (milliseconds, text) in [
      (0.0, "0.00 (0.00) ms"),
      (99.99, "99.99 (99.99) ms"),
      (99.996, "100.0 (100.0) ms"),
      (999.96, "1000 (1000) ms"),
    ]:
      check written(appendStageTime(line, cursor, language, milliseconds, milliseconds)) == text
    check written(appendMemoryPeak(line, cursor, language, 2048.0, 65536.0)) ==
        "peak 2 KiB / 64 KiB"
    check written(appendMemoryTotal(line, cursor, language, 1.5 * 1048576.0)) == "1.5 MiB"
    check written(appendHandleMemory(line, cursor, language, 184)) == "184 B/handle"


  test "the page's own readings put each figure in its place":
    const language = LANGUAGE_DEFAULT
    check durationReading(language, 27.24) == "27.2 ms"
    check axisReading(language, 50.0, is_logarithmic = false) == "frames under · 0–50 ms"
    check axisReading(language, 50.0, is_logarithmic = true) == "frames under · 0–50 ms · log"
    check tallyReading(language, 0, 0) == "(0)"
    check tallyReading(language, 3, 5) == "(3 of 5)"
    check slowestPart(language, said(NameSlowestBuild), 14.6) == "build 14.6"
    check slowestReading(language, 27.2, ["build 14.6", "ui 12.1"], 3.1, ["render 3.0"]) ==
        "27.2 (build 14.6, ui 12.1) · 3.1 (render 3.0)"
    check slowestReading(language, 0.0, [], 3.1, []) == "0.0 · 3.1"
    check handlesSaid(language, 3, 5040) == "3 of 5040 object handles in use, one cell each"


  test "a search says how many objects it shows, of how many the scene holds":
    # Same line on both builds: window writes it every frame and page reads it through bridge.
    #   So integer formatting has branch per backend and this holds them to one answer.
    var
      line: array[32, char]
      cursor = 0
    appendShownCounted(line, cursor, LANGUAGE_DEFAULT, 12, 5038)
    finishChars(line, cursor)
    check line.toText == "12 of 5038 shown"


  test "every codepoint the build writes is gathered once, in order, with printable ASCII":
    # Both front-ends ask their font faces for this gathering.
    #   So codepoint missing here is asked of no font face at all.
    let codepoints = codepointsShown()
    for i in 1..<codepoints.len: check codepoints[i-1] < codepoints[i]
    for codepoint in 0x20..0x7E: check codepoint in codepoints
    for accent in [0x2CD, 0x2F7]: check accent in codepoints  # Left complement, antireverse.
    # Fault: sentences composed with value were left out, so en dash and `×` were asked of none.
    #   Bound once, since JS builds constant text again at each read of it.
    let source = static(staticRead("../../src/pga_visualiser/wording.nim"))
    var written: HashSet[int]
    for line in source.splitLines:
      if line.strip.startsWith("#"): continue
      for rune in line.split("  #")[0].runes: written.incl int(rune)
    check int("×".runeAt(0)) in written
    check len(written - codepoints.toHashSet) == 0


  test "each member of a list of the program is named by its own row":
    # Pairs stand by hand in `scene` and `interaction`, so swapped pair would teach wrong button.
    for language in Language:
      for operation in Operation:
        check notationNamed(language, operation) ==
            $wordingText(language, parseEnum[Wording]("TermOperation" & $operation))
      for button in PointerButton:
        check nameSpoken(language, button) ==
            $wordingText(language, parseEnum[Wording]("TermButton" & $button))
      for choice in DragChoice:
        check word(language, choice) ==
            $wordingText(language, parseEnum[Wording]("TermChoice" & $choice))
      for key in Key:
        let spoken = nameSpoken(language, key)
        if spoken.runeLen == 1: continue  # Prints one character, which every language keeps.
        check spoken == $wordingText(language, parseEnum[Wording]("TermKey" & $key))
    for button in PointerButton:
      check nameSpoken(Language.English, button) == toLowerAscii($button)


  test "the build script's reading of the catalogue as text holds every key and every row":
    # Build script reads `wording.nim` as text and imports none of it.
    #   So type check compiles no project code on koch's compiler (#385).
    #   Here, on pin, reading meets compiled enum and table.
    #     Key moved or row written in form reading cannot follow fails here.
    const source = staticRead("../../src/pga_visualiser/wording.nim")
    let
      keys = keysWording(source)
      names = keysEnum(source, "Language")
    check keys.len == ord(high(Wording)) + 1
    for key in Wording: check keys[ord(key)] == $key
    check names.len == ord(high(Language)) + 1
    check source.languageDefault == names[ord(LANGUAGE_DEFAULT)]
    for language in Language:
      let words = source.wordsByKey(names[ord(language)])
      check words.len == keys.len
      for key in Wording: check words.getOrDefault($key, "") == $wordingText(language, key)


  test "the build script's reading of what escape sheds holds every member, in order":
    # Page names `BackOut` through declarations build script derives from source, as it names keys.
    const source = staticRead("../../src/pga_visualiser/interaction.nim")
    var names: seq[string]
    for one in BackOut: names.add $one
    check source.keysEnum("BackOut") == names

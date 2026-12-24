## Replicate `font_stacks.nim` header.
##   Each character is resolved down font stack of its element, against font faces page ships.
##     It resolves as CSS Fonts 4 matches family and weight.
##   Suite holds what `found.json` holds for each page.
##   It holds verdict `koch drive` gives over it, control page included.
##   Files are built here (`fixtures.nim`) into temporary folder, so suite needs no network.

{.experimental: "strictFuncs".}

import std/[algorithm, json, math, os, sequtils, strutils, tempfiles, unittest]
import ./fixtures
import ../../src/[assets, findings, font_stacks]


const  #  Pick characters that some font faces lack, and project that holds page.
  OMEGA = 0x3A9  ## Pick Greek capital omega, which Latin font faces lack.
  ARROW = 0x2192  ## Pick rightwards arrow, which text font faces often lack.
  E_ACUTE = 0xE9  ## Pick Latin small e with acute, which Latin font faces hold.
  PROJECT = "contributor/test/project"  ## Name project checked, relative to temporary root.


proc writeFontFace(directory, name: string, codepoints: openArray[Slice[int]]): string =
  ## Write TrueType file mapping `codepoints` into `directory`, and return its name.
  writeFile(directory / name, fileFontFace(codepoints))
  name


func rule(family, weight, file: string, range = ""): JsonNode =
  ## Render one `@font-face` rule as browser part writes it.
  %*{"family": family, "weight": weight, "range": range, "file": file}


func page(
  stack: string, weight: int, codepoints: openArray[int], declared: openArray[JsonNode],
  element = "p"
): JsonNode =
  ## Render `written.json` of one page `index`, drawing one run.
  %*{"index": {
    "runs": [{"element": element, "stack": stack, "weight": weight, "codepoints": codepoints}],
    "declared": declared,
    "refused": [],
  }}


func charactersFound(found: JsonNode): seq[int] =
  ## Read codepoints `found.json` reports for page `index`, sorted.
  found["index"]["characters"].getElems.mapIt(it["codepoint"].getInt).sorted


func synthesisedFound(found: JsonNode): seq[(string, string, int, int)] =
  ## Read each run `found.json` reports for page `index` drawn in bold browser synthesises:
  ##   element, family, weight asked and weight its font face holds.
  found["index"]["synthesised"].getElems.mapIt(
    (it["element"].getStr, it["family"].getStr, it["weight"].getInt, it["matched"].getInt)
  )


func control(skipped, dropped: openArray[int] = []): JsonNode =
  ## Render control page as collector writes it, each place in run of its own, but `skipped`:
  ##   ASCII digit of numeral's value, then numeral, but digit of each numeral in `dropped`.
  result = %*{"runs": [], "declared": [], "refused": []}
  for index, (codepoint, place) in NUMERALS_CONTROL:
    if codepoint in skipped: continue
    let codepoints = if codepoint in dropped: @[codepoint] else: @[ord('1') + index, codepoint]
    result["runs"].add %*{
      "element": place, "stack": "serif", "weight": 400, "codepoints": codepoints,
    }


func foundControl(skipped: openArray[int] = []): JsonNode =
  ## Render what `found.json` holds for control page, each numeral found but `skipped`.
  var characters = newJArray()
  for (codepoint, place) in NUMERALS_CONTROL:
    if codepoint notin skipped: characters.add %*{"element": place, "codepoint": codepoint}
  %*{"characters": characters, "refused": []}


suite "Font stacks":
  let directory = createTempDir("delegations_", "_font_stacks")
  let
    sans = directory.writeFontFace("sans.ttf", [0x20 .. 0x7E, E_ACUTE .. E_ACUTE])
    math = directory.writeFontFace("math.ttf", [OMEGA .. OMEGA, ARROW .. ARROW])


  test "character first family lacks falls to next family page ships, and is drawn":
    let found = page(
      "\"Noto Sans\", \"Noto Sans Math\", sans-serif", 400, [E_ACUTE, OMEGA, ARROW],
      [rule("Noto Sans", "400", sans), rule("Noto Sans Math", "400", math)],
    ).toFound(directory)
    check found.charactersFound.len == 0


  test "end of stack, generic family included, is font face of system":
    let found = page(
      "\"Noto Sans\", sans-serif", 400, [E_ACUTE, OMEGA], [rule("Noto Sans", "400", sans)],
    ).toFound(directory)
    check found.charactersFound == @[OMEGA]
    check found["index"]["characters"][0]["element"].getStr == "p"


  test "family page does not ship ends search, whatever stands after it (Article X.8)":
    # Viewer whose machine holds `Inter` sees its glyph, though `Noto Sans Math` would draw it.
    let found = page(
      "Inter, \"Noto Sans Math\"", 400, [OMEGA], [rule("Noto Sans Math", "400", math)],
    ).toFound(directory)
    check found.charactersFound == @[OMEGA]


  test "family matches without case and without quotes":
    let found = page(
      "\"noto sans math\"", 400, [OMEGA], [rule("'Noto Sans Math'", "400", math)],
    ).toFound(directory)
    check found.charactersFound.len == 0


  test "weight no rule holds moves to bound CSS Fonts 4 picks":
    # Each rule maps one marker, so marker drawn names weight matching settled on.
    var markers: seq[(int, string)]
    for weight in [300, 400, 500, 600, 700]:
      markers.add (0x4E00 + weight, directory.writeFontFace(
        "weight" & $weight & ".ttf", [0x4E00 + weight .. 0x4E00 + weight]))

    proc matched(wanted: int, declared: openArray[int]): int =
      ## Resolve every marker at `wanted`, and return weight whose marker is drawn.
      let
        rules = markers.filterIt(it[0] - 0x4E00 in declared)
        found = page(
          "Test", wanted, rules.mapIt(it[0]), rules.mapIt(rule("Test", $(it[0] - 0x4E00), it[1])),
        ).toFound(directory)
        drawn = rules.mapIt(it[0]).filterIt(it notin found.charactersFound)
      check drawn.len == 1
      drawn[0] - 0x4E00

    check matched(600, [400, 700]) == 700  # past 500, upward first
    check matched(800, [400, 700]) == 700  # past 500, downward where nothing stands above
    check matched(450, [300, 500]) == 500  # inside 400 to 500, upward to 500 first
    check matched(450, [300, 600]) == 300  # then downward, before past 500
    check matched(450, [600]) == 600  # then upward past 500
    check matched(350, [300, 400]) == 300  # below 400, downward first
    check matched(350, [400, 700]) == 400  # then upward


  test "rule whose weight range holds weight wanted serves it":
    let found = page(
      "Test", 500, [OMEGA], [rule("Test", "400 600", math)],
    ).toFound(directory)
    check found.charactersFound.len == 0
    check page("Test", 700, [OMEGA], [rule("Test", "bold", math)]).toFound(directory)
      .charactersFound.len == 0  # keyword `bold` is `700`


  test "where two sets hold weight wanted, each set or family after it must draw":
    # Browser picks one of two tied sets by its own rule, so neither may be trusted alone.
    let
      tied = [rule("Test", "400", sans), rule("Test", "400 600", math)]
      alone = page("Test", 400, [E_ACUTE, OMEGA], tied).toFound(directory)
      covered = page(
        "Test, Fallback", 400, [E_ACUTE, OMEGA],
        @tied & @[rule("Fallback", "400", sans), rule("Fallback", "400", math)],
      ).toFound(directory)
    check alone.charactersFound == @[E_ACUTE, OMEGA]  # each set lacks what other holds
    check covered.charactersFound.len == 0  # family after them draws both


  test "unicode-range limits its rule, and wildcard spans each hex digit it stands for":
    let
      narrow = page(
        "Test", 400, [OMEGA], [rule("Test", "400", math, "U+0-FF")],
      ).toFound(directory)
      wildcard = page(
        "Test", 400, [OMEGA], [rule("Test", "400", math, "U+3??")],
      ).toFound(directory)
      segmented = page(
        "Test", 400, [E_ACUTE, OMEGA],
        [rule("Test", "400", sans, "U+0-FF"), rule("Test", "400", math, "U+370-3FF, U+2190-21FF")],
      ).toFound(directory)
    check narrow.charactersFound == @[OMEGA]  # file maps it, range leaves it out
    check wildcard.charactersFound.len == 0  # `U+3??` is `300` to `3ff`
    check segmented.charactersFound.len == 0  # rules of one weight form one set


  test "character is found once for each element, and refused font faces are copied":
    var written = page(
      "Test", 400, [OMEGA], [rule("Test", "400", sans)], element = "h1#title",
    )
    written["index"]["runs"].add %*{
      "element": "h1#title", "stack": "Other", "weight": 700, "codepoints": [OMEGA],
    }
    written["index"]["refused"] = %*[{"family": "Test", "weight": "400", "status": "error"}]
    let found = written.toFound(directory)
    check found["index"]["characters"].len == 1
    check found["index"]["refused"][0]["status"].getStr == "error"


  test "run asking bold of family whose matched font face is lighter is synthesised (#730)":
    # Case as found: pga_visualiser cut its maths font face to 400 alone, in copy of its page.
    #   Chromium drew operators at 600 with 39% more ink, in bold it synthesised.
    #   Resolver found nothing, since character counted as drawn.
    let found = page(
      "\"Noto Sans Math\"", 600, [OMEGA, ARROW], [rule("Noto Sans Math", "400", math)],
    ).toFound(directory)
    check found.charactersFound.len == 0  # drawn by font face page ships
    check found.synthesisedFound == @[("p", "noto sans math", 600, 400)]  # once for family


  test "bold is synthesised from weight 600 asked, where set matched is lighter":
    # Chromium (`kBoldThreshold`) and Firefox (`SupportsBold`) bound it at 600; CSS Fonts 4 names
    #   no bound (2.2.2).

    proc synthesised(wanted: int, declared: openArray[string]): seq[(string, string, int, int)] =
      ## Resolve omega at `wanted` against one rule for each weight `declared`.
      page("Test", wanted, [OMEGA], declared.mapIt(rule("Test", it, math))).toFound(directory)
        .synthesisedFound

    check synthesised(600, ["400"]) == @[("p", "test", 600, 400)]  # first reading of #730
    check synthesised(700, ["400", "600"]).len == 0  # second reading: 600 matched is bold
    check synthesised(599, ["400"]).len == 0  # under bound, drawn as font face holds it
    check synthesised(600, ["400 600"]).len == 0  # range holds weight asked
    check synthesised(600, ["400 599"]) == @[("p", "test", 600, 599)]  # heaviest under bound
    check synthesised(600, ["400", "700"]).len == 0  # past 500, upward first, to bold
    check synthesised(900, ["300", "500"]) == @[("p", "test", 900, 500)]  # downward, to light
    check synthesised(700, ["bold"]).len == 0  # keyword `bold` is `700`


  test "family that draws character is judged, and family that lacks it is passed by":
    # Mono ships 400 alone and lacks omega, so Sans draws omega at 600 it ships.
    let rules = [rule("Mono", "400", sans), rule("Sans", "400", math), rule("Sans", "600", math)]
    check page("Mono, Sans", 600, [E_ACUTE, OMEGA], rules).toFound(directory)
      .synthesisedFound == @[("p", "mono", 600, 400)]  # e acute, which Mono draws
    check page("Mono, Sans", 600, [OMEGA], rules).toFound(directory).synthesisedFound.len == 0
    check page("Inter, Test", 700, [OMEGA], [rule("Test", "400", math)]).toFound(directory)
      .synthesisedFound.len == 0  # font face of system draws, finding of its own


  test "run of ASCII is judged for its bold, and character beyond ASCII alone for its font face":
    # Case held: pages of pga_benchmark drew 267 runs of ASCII in bold browser synthesised.
    #   Verdict saw none, since collector wrote runs past ASCII alone (#750).
    #   Architect ruled that collector writes every run, ASCII included (D1 b of #751).
    let code = [ord('a'), ord('{'), ord('~')]
    check page("Mono", 700, code, [rule("Mono", "400", sans)]).toFound(directory)
      .synthesisedFound == @[("p", "mono", 700, 400)]  # bold code, as found
    check page("Mono", 700, code, [rule("Mono", "700", sans)]).toFound(directory)
      .synthesisedFound.len == 0  # bold page ships
    # Rule judges font face of system past ASCII alone.
    #   Last ASCII character passes, and first one past it is finding.
    #     This holds where font face page ships lacks both.
    check page("Mono", 400, @code & @[0x7F, 0x80, E_ACUTE], [rule("Mono", "400", math)])
      .toFound(directory).charactersFound == @[0x80, E_ACUTE]


  removeDir(directory)


suite "Font faces judged":
  test "control page holds ASCII digit beside each numeral in its kind of place, in ASCII source":
    # Digit stands first, since CSS escape `\4E09` would read digit after it as hex.
    let html = pageControl()
    check "<p id=\"paragraph\">1&#x4E00;</p>" in html  # paragraph
    check "placeholder=\"2&#x4E8C;\"" in html  # placeholder of field
    check "#before::before { content: \"3\\4E09\"; }" in html  # `::before`
    check ">4&#x56DB;</text></svg>" in html  # SVG text
    check "\"5\" + String.fromCodePoint(0x4E94)" in html  # script builds string five on load
    check html.count("4E94") == 1  # nowhere else, so it stands only once script runs
    check html.allIt(it.ord < 0x80)
    check NUMERALS_CONTROL.mapIt(it[0]) == @[0x4E00, 0x4E8C, 0x4E09, 0x56DB, 0x4E94]


  test "no font face of store maps numeral of control page (Article X.8)":
    # So each numeral collector reads is found, whatever font faces project ships.
    for (file, _, _, ranges) in ASSETS:
      for (codepoint, place) in NUMERALS_CONTROL:
        if ranges.toRanges.anyIt(codepoint in it):
          checkpoint "`" & file & "` maps numeral in " & place & "."
        check not ranges.toRanges.anyIt(codepoint in it)


  test "character page other than control draws from font face of system is finding":
    let found = %*{
      "index": {"characters": [{"element": "p.note", "codepoint": E_ACUTE}], "refused": []},
      "control": foundControl(),
    }
    let verdict = found.toVerdict("written.json")
    check verdict.len == 1
    check "`index`: `p.note` draws `U+00E9`" in verdict[0].brief
    check verdict.anyIt(it.rule == "koch.system-font-face")
    check verdict[0].path == "written.json"


  test "font face browser refused is finding, on any page":
    var found = %*{"index": {"characters": [], "refused": [
      {"family": "Noto Sans", "weight": 700, "status": "error"},
    ]}}
    found["control"] = foundControl()
    let verdict = found.toVerdict("written.json")
    check verdict.len == 1
    check "`Noto Sans` at weight `700`, status `error`" in verdict[0].brief
    check verdict.anyIt(it.rule == "koch.font-face-load")


  test "run drawn in bold browser synthesises is finding, naming weight asked and found (#730)":
    let found = %*{
      "index": {"characters": [], "synthesised": [
        {"element": "div#ruler", "family": "commit mono ui", "weight": 600, "matched": 400},
      ], "refused": []},
      "control": foundControl(),
    }
    let verdict = found.toVerdict("written.json")
    check verdict.len == 1
    check "`index`: `div#ruler` asks `commit mono ui` for weight `600`" in verdict[0].brief
    check verdict.anyIt(it.rule == "koch.bold-synthesis")
    check "font face of weight `400`" in verdict[0].brief
    check verdict[0].path == "written.json"


  test "control page holding each numeral passes, and its characters are no finding":
    check (%*{"index": {"characters": [], "refused": []}, "control": foundControl()})
      .toVerdict("written.json").len == 0


  test "numeral control page lacks is finding naming place collector skips":
    let verdict = (%*{"control": foundControl(skipped = [0x4E09])}).toVerdict("written.json")
    check verdict.len == 1
    check "`U+4E09` in `::before` uncollected" in verdict[0].brief


  test "written file without control page is finding":
    let verdict = (%*{"index": {"characters": [], "refused": []}}).toVerdict("written.json")
    check verdict.len == 1
    check "page `control`" in verdict[0].brief


  test "control page is written into folder of font faces of project":
    let root = createTempDir("delegations_", "_font_faces")
    writeControl(root, PROJECT)
    check readFile(root / PROJECT / DIRECTORY_FONT_FACES / FILE_CONTROL) == pageControl()
    removeDir(root)


  test "project writing no written file is finding naming file it lacks":
    # Verdict over no file would pass pages nobody read.
    let root = createTempDir("delegations_", "_font_faces")
    createDir(root / PROJECT)
    let missing = checkFontFaces(root, PROJECT)
    check missing.len == 1
    check missing[0].path == PROJECT / DIRECTORY_FONT_FACES / FILE_WRITTEN
    check "got `no file`" in missing[0].brief
    check not fileExists(root / PROJECT / DIRECTORY_FONT_FACES / FILE_FOUND)
    removeDir(root)


  test "written file resolves into found file beside it, and is judged":
    # Worked example: page draws é in font face it ships; collector reads every place but one.
    let
      root = createTempDir("delegations_", "_font_faces")
      folder = root / PROJECT / DIRECTORY_FONT_FACES
    createDir(folder)
    let sans = folder.writeFontFace("sans.ttf", [0x20 .. 0x7E, E_ACUTE .. E_ACUTE])
    var written = page("\"Noto Sans\"", 400, [E_ACUTE], [rule("Noto Sans", "400", sans)])
    written["control"] = control()
    writeFile(folder / FILE_WRITTEN, $written)
    check checkFontFaces(root, PROJECT).len == 0
    check readFile(folder / FILE_FOUND).endsWith("\n")
    check parseFile(folder / FILE_FOUND).charactersFound.len == 0  # relative file read

    written["control"] = control(skipped = [0x56DB])
    writeFile(folder / FILE_WRITTEN, $written)
    let verdict = checkFontFaces(root, PROJECT)
    check verdict.len == 1
    check "in SVG text uncollected" in verdict[0].brief
    check verdict[0].path == PROJECT / DIRECTORY_FONT_FACES / FILE_WRITTEN
    removeDir(root)


  test "place whose run drops ASCII digit beside its numeral is finding naming place (#822)":
    # Case as found: control page held numerals alone, and `found.json` holds no ASCII.
    #   So collector writing runs past ASCII alone passed, and hid bold of ASCII text (#822).
    #   Domain is each state of each place, i.e. whole, digit dropped or skipped: 3^5 states.
    let
      root = createTempDir("delegations_", "_font_faces")
      folder = root / PROJECT / DIRECTORY_FONT_FACES
    createDir(folder)
    for state in 0 ..< 3^NUMERALS_CONTROL.len:
      var skipped, dropped: seq[int]
      for index, (codepoint, _) in NUMERALS_CONTROL:
        case (state div 3^index) mod 3
        of 1: dropped.add codepoint
        of 2: skipped.add codepoint
        else: discard
      writeFile(folder / FILE_WRITTEN, $(%*{"control": control(skipped, dropped)}))
      let messages = checkFontFaces(root, PROJECT).mapIt(it.brief)
      checkpoint "Skipped `" & skipped.mapIt(it.toHex(4)).join(" ") & "`, digit dropped at `" &
          dropped.mapIt(it.toHex(4)).join(" ") & "`."
      check messages.len == skipped.len + dropped.len  # one finding for each place at fault
      for index, (codepoint, place) in NUMERALS_CONTROL:
        let
          uncollected = "`U+" & codepoint.toHex(4) & "` in " & place & " uncollected"
          unwritten = "`U+" & toHex(ord('1') + index, 4) & "` in " & place & " unwritten"
        check messages.countIt(uncollected in it) == ord(codepoint in skipped)
        check messages.countIt(unwritten in it) == ord(codepoint in dropped)
    removeDir(root)


  test "digit counts in run of its numeral alone, and one such run serves its place":
    # Digit elsewhere proves nothing of its place, as source of style and script holds digits.
    let
      root = createTempDir("delegations_", "_font_faces")
      folder = root / PROJECT / DIRECTORY_FONT_FACES
    createDir(folder)
    var apart = control(dropped = [0x4E09])
    apart["runs"].add %*{
      "element": "`::before`", "stack": "serif", "weight": 400, "codepoints": [ord('3')],
    }
    writeFile(folder / FILE_WRITTEN, $(%*{"control": apart}))
    let verdict = checkFontFaces(root, PROJECT)
    check verdict.len == 1
    check "`U+0033` in `::before` unwritten" in verdict[0].brief
    check verdict.anyIt(it.rule == "koch.font-collector")

    # Pass place whose run holds whole string, whatever run of numeral alone stands beside it.
    var beside = control()
    beside["runs"].add %*{
      "element": "`::before`", "stack": "serif", "weight": 400, "codepoints": [0x4E09],
    }
    writeFile(folder / FILE_WRITTEN, $(%*{"control": beside}))
    check checkFontFaces(root, PROJECT).len == 0
    removeDir(root)


  test "file absent, or page breaking shape, is finding naming what broke":
    let
      root = createTempDir("delegations_", "_font_faces")
      folder = root / PROJECT / DIRECTORY_FONT_FACES
    createDir(folder)
    writeFile(
      folder / FILE_WRITTEN, $page("Test", 400, [OMEGA], [rule("Test", "400", "absent.ttf")]),
    )
    let absent = checkFontFaces(root, PROJECT)
    check absent.len == 1
    check "absent.ttf" in absent[0].brief
    check absent.anyIt(it.rule == "koch.written-font-faces")
    writeFile(folder / FILE_WRITTEN, """{"index": {"runs": [{"element": "p"}]}}""")
    check checkFontFaces(root, PROJECT).len == 1  # run without stack
    writeFile(folder / FILE_WRITTEN, "[]")
    check checkFontFaces(root, PROJECT).len == 1  # pages are object, never list
    removeDir(root)

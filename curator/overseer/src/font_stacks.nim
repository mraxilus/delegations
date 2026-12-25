## Judge font faces each page of project draws, for `koch drive`.
##   Rules from Article X.8 and CONTRIBUTOR.md, Pages and assets.
##   Each character page draws is resolved down font stack of its element, against font faces page
##       ships.
##   Character past ASCII is judged for font face drawing it.
##   Every character is judged for bold browser synthesises.
##   Verdict is curator's, never project's: project's collector writes what browser computed.
##     Judge of project's own could let finding through.
##     Three copies of resolver had drifted and disagreed (repository issue 671).
##     So one serves every project.
##
##   For each project with pages that `koch drive` drives (`runDriven` of `plan.nim`):
##     Control page is written to `build/font-faces/control.html`, before project's `drive`.
##     Project's `drive` reads each page it builds, and control page as page `control`, with one
##         collector.
##     It writes `build/font-faces/written.json`.
##     Once `drive` passes, that file resolves into `found.json` beside it, and both are judged.
##   Project writing no `written.json` is finding: rule asks every project with pages for it.
##     Verdict over no file would pass pages nobody read.
##
##   Control page holds numerals one to five, each as ASCII digit then Chinese numeral in one
##       string.
##     Each numeral stands in one kind of place text stands.
##     Places are paragraph, placeholder of field, `::before`, SVG text, and text script writes on
##         load.
##     No font face of store maps any of five numerals, which suite holds to rows of `assets.nim`.
##       So each is found wherever collector reads its place.
##       Numeral missing names place collector skips.
##     `characters` of `found.json` hold codepoints past ASCII alone, so digit never reaches them.
##       Verdict reads runs of control page in `written.json` instead.
##       Run holding numeral holds its digit, or digit missing names place where collector drops
##           ASCII.
##       Digit elsewhere proves nothing of its place, as source of style and script holds digits.
##     Script builds its string on load, so no literal of numeral stands for reader of source.
##   Verdict: finding for each of these:
##     Character page other than control draws from font face of system.
##     Run drawn in bold browser synthesises.
##     Font face browser refused.
##     Numeral control page lacks.
##     Digit run of its numeral lacks.
##
##   Input, `written.json`, maps each page to three lists:
##     `runs`: each string page draws, ASCII included.
##       Each holds `element`, `stack` (computed `font-family`), `weight` (computed `font-weight`)
##           and `codepoints`.
##       ASCII is written as Architect ruled (D1 b of #751), since most bold browser synthesises
##           falls on it.
##     `declared`: each `@font-face` rule, as `family`, `weight`, `range` and `file`.
##       `weight` is keyword, number, or range of two.
##       `range` is `unicode-range` as rule writes it.
##       `file` is path, relative to folder of `written.json` where it is not absolute.
##     `refused`: each font face browser did not load, as `family`, `weight` and `status`.
##   Output, `found.json`, maps each page to:
##     `characters`: each `element` and `codepoint` that font face of system would draw, once for
##         each element.
##     `synthesised`: each `element` and `family` drawn in bold browser synthesises, once for each
##         element and family.
##       Each holds `weight` asked, and `matched` weight its font face holds.
##     `refused`, copied as read.
##
##   Matching follows CSS Fonts 4 for `font-family` and `font-weight`:
##     Family names match without case, quotes stripped.
##     Family page does not ship ends search, and so does end of stack (Article X.8).
##       Font face of that name, or of generic family, on machine of viewer would draw character.
##     Within family, rules declaring one weight range form one set. Weight wanted that no set
##         holds moves to bound CSS Fonts 4 picks.
##       Each set holding that weight is one browser may pick.
##       So character counts as drawn only where each such set, or family after it, draws it.
##     Rule of set draws character where both hold:
##       Its `unicode-range` holds character, or it sets none.
##       Its file maps character (`font_files.nim`).
##     Family draws character in bold browser synthesises where both hold:
##       It draws character at weight of 600 or more.
##       It draws from set matched at lighter weight.
##     That bold is glyphs no file page ships holds (Article X.8; repository issue 730).
##       Each engine thickens them its own way.
##     CSS Fonts 4 names no bound (2.2.2); Chromium (`kBoldThreshold`) and Firefox
##         (`SupportsBold`) both set 600.
##   Each file is read once, however many rules and pages name it.
##
##   Cost: weight alone is matched; `font-style` and `font-stretch` are unread, as no copy read
##     them. Italic that page ships is later step, and so is oblique browser synthesises.
##   Cost: collector writes no `font-synthesis`, so page turning synthesis off still gets finding
##       for bold.
##     Its text then draws lighter than it asks.
##   Cost: every string of control page mixes ASCII with numeral.
##     So collector dropping string of ASCII alone, and keeping mixed string whole, passes.
##     Such collector hides bold of such text.
##   Cost: collector writing one string as two runs gets finding at each place.
##     Yet bold check would read both runs.
##   Cost: character is resolved alone, as `cmap` maps it.
##     Browser picks font face per cluster.
##     So combining mark whose base font face lacks it can draw from font face this does not name.
##   Cost: text script writes only once reader acts stands in no place of control page.
##     Collectors differ there.
##     Static half (`coverage.nim`) holds such text, where source writes it, against every font face
##         project ships.
##   Cost: collector skipping page of its own project, or reading control page apart, passes.
##     Either stands in diff, and static half still holds each character of every file.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, os, sequtils, sets, strutils, tables]
import ./[findings, font_files]


type FontFace = object  ## Define one `@font-face` rule page declares, with codepoints file maps.
  family: string  ## Name family, lowercase.
  weights: Slice[int]  ## Hold weight range rule declares; one weight is range of one.
  ranges: seq[Slice[int]]  ## Hold `unicode-range` of rule; empty where rule sets none.
  codepoints: HashSet[int]  ## Hold codepoints its file maps to glyph other than `.notdef`.


const  #  Hold weights and file names that matching of font faces takes.
  WEIGHT_NORMAL = 400  ## Hold weight keyword `normal` names, and weight of rule setting none.
  WEIGHT_BOLD = 700  ## Hold weight keyword `bold` names.
  WEIGHTS_UPWARD = 400 .. 500
    ## Span weights wanted that look upward to 500 before they look downward (CSS Fonts 4).
  WEIGHT_SYNTHESIS = 600
    ## Bound weight asked from which browser synthesises bold, where set matched is lighter.
    ##   Bound is Chromium's `kBoldThreshold`, and bold of `SupportsBold` in Firefox.
  LAST_ASCII = 0x7F
    ## Bound ASCII by its last codepoint.
    ##   Rule judges font face of system past it alone (CONTRIBUTOR.md, Pages and assets).
    ##   Bold is judged on every character.
  DIRECTORY_FONT_FACES* = "build" / "font-faces"
    ## Name folder of project, from its root, holding control page, `written.json` and `found.json`.
  FILE_CONTROL* = "control.html"  ## Name control page, written before project's `drive`.
  FILE_WRITTEN* = "written.json"  ## Name what project's collector writes.
  FILE_FOUND* = "found.json"  ## Name what resolver writes beside it.
  PAGE_CONTROL* = "control"  ## Name page `written.json` names for control page.
  NUMERALS_CONTROL* = [
    (0x4E00, "paragraph"),
    (0x4E8C, "placeholder of field"),
    (0x4E09, "`::before`"),
    (0x56DB, "SVG text"),
    (0x4E94, "text script writes on load"),
  ]
    ## List Chinese numerals one to five, each with kind of place control page holds it in.
    ##   Each numeral follows ASCII digit of its value.
  TEMPLATE_CONTROL = """<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Control of font faces</title>
<style>#before::before { content: "3\$3"; }</style>
</head>
<body>
<p id="paragraph">1&#x$1;</p>
<input id="placeholder" placeholder="2&#x$2;">
<p id="before"></p>
<svg width="48" height="48"><text id="svg" x="0" y="32">4&#x$4;</text></svg>
<p id="script"></p>
<script>document.getElementById("script").textContent = "5" + String.fromCodePoint(0x$5);</script>
</body>
</html>
"""
    ## Hold control page; `$n` stands for hex digits of numeral `n`, after ASCII digit `n` in one
    ##   string. Digit stands first, since CSS escape `\4E09` would read digit after it as hex.
    ##   References and escapes keep source ASCII.
    ##   Script builds its string, so it stands only once script runs.


func toFamilies(stack: string): seq[string] =
  ## Split font stack into families, unquoted and lowercase, in order browser tries them.
  var
    family = ""
    quote = '\0'
  for character in stack & ",":
    if quote != '\0':
      if character == quote: quote = '\0' else: family.add character
    elif character in {'"', '\''}: quote = character
    elif character == ',':
      if family.strip.len > 0: result.add family.strip.toLowerAscii
      family = ""
    else: family.add character


func toWeights(descriptor: string): Slice[int] =
  ## Read `font-weight` descriptor, keyword, number or range of two, as its bounds.
  var weights: seq[int]
  for word in descriptor.splitWhitespace:
    weights.add(
      case word
      of "normal": WEIGHT_NORMAL
      of "bold": WEIGHT_BOLD
      else: int(word.parseFloat)
    )
  if weights.len == 0: WEIGHT_NORMAL .. WEIGHT_NORMAL else: weights[0] .. weights[^1]


func toRanges(descriptor: string): seq[Slice[int]] =
  ## Read `unicode-range` descriptor as inclusive bounds.
  ##   `?` spans each hex digit it stands for, as `U+4??` spans `400` to `4ff`.
  for part in descriptor.split(','):
    let token = part.strip.toUpperAscii
    if token.len == 0: continue
    if not token.startsWith("U+"):
      raise newException(ValueError, "Range opens with `U+`; got `" & token & "`.")
    let
      bounds = token[2 .. ^1]
      dash = bounds.find('-')
    if dash >= 0: result.add bounds[0 ..< dash].parseHexInt .. bounds[dash + 1 .. ^1].parseHexInt
    else: result.add bounds.replace('?', '0').parseHexInt .. bounds.replace('?', 'F').parseHexInt


func weightMatched(wanted: int, bounds: seq[int]): int =
  ## Pick weight CSS Fonts 4 settles on for `wanted`, among bounds family's rules declare.
  let
    above = bounds.filterIt(it > wanted).sorted
    below = bounds.filterIt(it < wanted).sorted(Descending)
    window = above.filterIt(it <= WEIGHTS_UPWARD.b)
  if wanted in bounds: wanted
  elif wanted in WEIGHTS_UPWARD and window.len > 0: window[0]
  elif wanted <= WEIGHTS_UPWARD.b: (if below.len > 0: below[0] else: above[0])
  else: (if above.len > 0: above[0] else: below[0])


func weightFamily(own: seq[FontFace], wanted: int): int =
  ## Pick weight family's rules settle on for `wanted`.
  ##   It is `wanted` where range of rule holds it.
  ##   Else it is bound CSS Fonts 4 picks among bounds rules declare.
  if own.anyIt(wanted in it.weights): wanted
  else: weightMatched(wanted, own.mapIt(@[it.weights.a, it.weights.b]).concat)


func isHolding(font_face: FontFace, codepoint: int): bool =
  ## Tell whether rule draws `codepoint`: its range holds it, or it sets none, and its file maps it.
  (font_face.ranges.len == 0 or font_face.ranges.anyIt(codepoint in it)) and
    codepoint in font_face.codepoints


func isDrawn(
  font_faces: seq[FontFace], families: openArray[string], weight, codepoint: int
): bool =
  ## Tell whether font faces page ships draw `codepoint` at `weight` down `families`.
  if families.len == 0: return false  # end of stack: font face of system draws
  let own = font_faces.filterIt(it.family == families[0])
  if own.len == 0: return false  # family page does not ship ends search (Article X.8)
  var sets: OrderedTable[(int, int), seq[FontFace]]
  for font_face in own:
    sets.mgetOrPut((font_face.weights.a, font_face.weights.b), @[]).add font_face
  let matched = own.weightFamily(weight)
  for (bounds, set) in sets.pairs:
    if matched notin bounds[0] .. bounds[1]: continue
    if not set.anyIt(it.isHolding(codepoint)) and
        not font_faces.isDrawn(families.toOpenArray(1, families.high), weight, codepoint):
      return false
  true


func boldSynthesised(
  font_faces: seq[FontFace], families: openArray[string], weight, codepoint: int
): Option[tuple[family: string, matched: int]] =
  ## Find family drawing `codepoint` at `weight` in bold browser synthesises.
  ##   Result carries weight its set holds.
  ##   Result is none under bound, where font face of system draws, or where set matched is bold.
  ##   Family draws where set matching weight holds `codepoint`, as browser falls back per
  ##       character.
  ##     Where one of tied sets holds it, family is taken to draw it.
  if weight < WEIGHT_SYNTHESIS: return
  for family in families:
    let own = font_faces.filterIt(it.family == family)
    if own.len == 0: return  # family page does not ship ends search (Article X.8)
    let matched = own.weightFamily(weight)
    if not own.anyIt(matched in it.weights and it.isHolding(codepoint)): continue
    if matched < WEIGHT_SYNTHESIS: return some((family: family, matched: matched))
    return


proc toFontFaces(
  declared: JsonNode, directory: string, read: var Table[string, HashSet[int]]
): seq[FontFace] =
  ## Read every `@font-face` rule page declares, with codepoints its file maps; each file once.
  for rule in declared.getElems:
    let
      file = rule["file"].getStr
      path = if file.isAbsolute: file else: directory / file
    if path notin read: read[path] = readFile(path).cmap.codepoints.toHashSet
    result.add FontFace(
      family: rule["family"].getStr.toFamilies.join(","),
      weights: rule{"weight"}.getStr.toWeights,
      ranges: rule{"range"}.getStr.toRanges,
      codepoints: read[path],
    )


proc toFound*(written: JsonNode, directory: string): JsonNode =
  ## Resolve each run of each page `written` holds into what `found.json` holds.
  ##   Relative file of rule reads from `directory`.
  if written.kind != JObject:
    raise newException(ValueError, "Written file maps each page to its lists; got `" &
      $written.kind & "`.")
  result = newJObject()
  var read: Table[string, HashSet[int]]
  for page, entry in written.pairs:
    let font_faces = entry{"declared"}.toFontFaces(directory, read)
    var
      characters = newJArray()
      synthesised = newJArray()
      reported: HashSet[(string, int)]
      bolded: HashSet[(string, string)]
    for run in entry{"runs"}.getElems:
      let
        element = run["element"].getStr
        families = run["stack"].getStr.toFamilies
        weight = int(run["weight"].getFloat)
      for node in run["codepoints"].getElems:
        let
          codepoint = node.getInt
          bold = font_faces.boldSynthesised(families, weight, codepoint)
        if bold.isSome and (element, bold.get.family) notin bolded:
          bolded.incl (element, bold.get.family)
          synthesised.add %*{
            "element": element, "family": bold.get.family, "weight": weight,
            "matched": bold.get.matched,
          }
        if codepoint <= LAST_ASCII or (element, codepoint) in reported or
            font_faces.isDrawn(families, weight, codepoint):
          continue
        reported.incl (element, codepoint)
        characters.add %*{"element": element, "codepoint": codepoint}
    let refused = if entry{"refused"}.isNil: newJArray() else: entry["refused"]
    result[page] = %*{"characters": characters, "synthesised": synthesised, "refused": refused}


func pageControl*(): string =
  ## Render control page, each numeral of `NUMERALS_CONTROL` after its ASCII digit, in its kind
  ##   of place.
  TEMPLATE_CONTROL % NUMERALS_CONTROL.mapIt(it[0].toHex(4))


func toText(node: JsonNode): string =
  ## Render scalar as it reads: string unquoted, number as JSON writes it.
  if node.isNil: "" elif node.kind == JString: node.getStr else: $node


func toVerdict*(found: JsonNode, path: string): seq[Finding] =
  ## Judge what `found.json` holds; each finding names `path`, file project's collector wrote.
  for page, entry in found.pairs:
    for refused in entry{"refused"}.getElems:
      result.add finding(
        path, 0,
        Check.LoadFace,
        "Font face page ships loads, or font face of system draws in its place (Article X.8); " &
          "got `" & page & "`: `" & refused{"family"}.toText & "` at weight `" &
          refused{"weight"}.toText & "`, status `" & refused{"status"}.toText & "`.",
      )
    if page == PAGE_CONTROL: continue
    for character in entry{"characters"}.getElems:
      result.add finding(
        path, 0,
        Check.FaceSystem,
        "Character falls to font face of system, which viewer may lack (Article X.8); got `" &
          page & "`: `" & character{"element"}.toText & "` draws `" &
          character{"codepoint"}.getInt.toNotation & "`.",
      )
    for bold in entry{"synthesised"}.getElems:
      result.add finding(
        path, 0,
        Check.SynthesisBold,
        "Page ships font face of each weight it draws, never bold browser synthesises (Article " &
          "X.8); got `" & page & "`: `" & bold{"element"}.toText & "` asks `" &
          bold{"family"}.toText & "` for weight `" & bold{"weight"}.toText &
          "`, which draws from font face of weight `" & bold{"matched"}.toText & "`.",
      )
  if found{PAGE_CONTROL}.isNil:
    result.add finding(
      path, 0,
      Check.CollectorFont,
      "Collector reads control page `koch drive` writes, as page `" & PAGE_CONTROL & "`.",
    )
    return
  let collected = found[PAGE_CONTROL]{"characters"}.getElems.mapIt(it{"codepoint"}.getInt)
  for (codepoint, place) in NUMERALS_CONTROL:
    if codepoint notin collected:
      result.add finding(
        path, 0,
        Check.CollectorFont,
        "Collector reads text in every kind of place control page holds; got `" &
          codepoint.toNotation & "` in " & place & " uncollected.",
      )


func toVerdictDigits(written: JsonNode, path: string): seq[Finding] =
  ## Judge runs `written` holds for control page.
  ##   Run holding numeral holds ASCII digit of its value too, which `found.json` never holds
  ##       (header).
  ##   Each finding names `path`.
  ##   Place collector skips is numeral `toVerdict` reports, so it takes no second finding here.
  let runs = written{PAGE_CONTROL}{"runs"}.getElems.mapIt(
    it{"codepoints"}.getElems.mapIt(it.getInt)
  )
  for index, (numeral, place) in NUMERALS_CONTROL:
    let digit = ord('1') + index  # ASCII digit of numeral's value
    if not runs.anyIt(numeral in it) or runs.anyIt(numeral in it and digit in it): continue
    result.add finding(
      path, 0,
      Check.CollectorFont,
      "Collector writes each string page draws whole, ASCII included (CONTRIBUTOR.md, Pages " &
        "and assets); got `" & digit.toNotation & "` in " & place & " unwritten.",
    )


proc writeControl*(root, project: string) =
  ## Write control page into folder of font faces of `project`, where its `drive` reads it.
  let folder = root / project / DIRECTORY_FONT_FACES
  createDir(folder)
  writeFile(folder / FILE_CONTROL, pageControl())


proc checkFontFaces*(root, project: string): seq[Finding] =
  ## Resolve `written.json` of `project`, write `found.json` beside it, and judge both.
  ##   Project writing none is finding (header).
  let
    folder = root / project / DIRECTORY_FONT_FACES
    path = project / DIRECTORY_FONT_FACES / FILE_WRITTEN
  if not fileExists(folder / FILE_WRITTEN):
    return @[finding(
      path, 0,
      Check.FacesWritten,
      "Drive of project with pages writes what its collector read, control page included " &
        "(CONTRIBUTOR.md, Pages and assets); got no file.",
    )]
  var written, found: JsonNode
  try:
    written = parseFile(folder / FILE_WRITTEN)
    found = written.toFound(folder)
    writeFile(folder / FILE_FOUND, found.pretty & "\n")
  except IOError, OSError, ValueError, KeyError:
    return @[finding(
      path, 0,
      Check.FacesWritten,
      "Written file resolves where each page holds runs, rules and refused font faces, and " &
        "each file of rule reads; got `" & getCurrentExceptionMsg() & "`.",
    )]
  found.toVerdict(path) & written.toVerdictDigits(path)

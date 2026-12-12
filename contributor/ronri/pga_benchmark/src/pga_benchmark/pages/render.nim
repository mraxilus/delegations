## Judge where blocks of card touch when harness rendered pages.
##   Hold that judgement to control that proves layout read sees.
##   Harness (`tools/drive/`) renders each page. It writes, as data, every pair of blocks of card
##     that stand closer than 4 px. It judges nothing: wording and verdict are here, where suites
##     reach them (Article II.9).
##   Verdict on font faces is not here. Harness writes what each page draws, and font faces it
##     ships, into `build/font-faces/written.json`. `koch drive` judges that file
##     (`font_stacks.nim` of curator; CONTRIBUTOR.md, Pages and assets). Harness reads control
##     page `koch drive` writes there as page `control`, which proves collector sees.
##   Control page here is positive control of layout read. Its cards come from fixture
##     `tests/fixtures/control_render.json`, built into page through shell, so it ships styles
##     every page ships. Card marked crowded sets inline margin of zero on its second block. No
##     style of shell outranks that margin. Other card keeps margins shell gives, so it holds
##     shell to spacing each block.
##     Control's expected findings are never page's failure. Expected finding absent is finding
##     instead, since read that misses it is blind. Finding control does not expect is one too.
##     Harness reads it for layout alone, so it stays out of `written.json`. It is no page project
##     ships, and `koch drive` would judge it as one.
##   Fixture lives under `tests/`, since suites read it as `drive` does.
##   Written file is held here too. Each page must write every character of bar it draws. Some
##     string must mix ASCII with characters past it. Collector keeping characters past ASCII
##     alone fails both. `koch drive` judges runs collector writes alone (D1 b of #751).
##   Harness names element with id as `<tag>#<id>`, then its classes (`tools/drive/layout.ts`). So
##     control's card `crowded` is `details#crowded.card`. Misnamed one reads as blind, so drive
##     holds naming too.

{.experimental: "strictFuncs".}

import std/[json, options, os, sets]

import ../[guard, markdown]
from ./shell import VIEWS


type CardControl* = object  ## Define one card of control page.
  id*: string  ## Name card by id, as harness selects it: `details#<id>.card`.
  is_crowded*: bool  ## Tell whether second block of card sits on first, so pair must raise finding.


const  # Name control page, and options page harness reads.
  CONTROL* = "control_render"  ## Name control page renders under, beside every page.
  FLAG_LAYOUT_ONLY = "--layout-only"
    ## Flag page harness reads for layout alone; twin in `tools/drive/main.ts`.
  FLAG_TEXT_ONLY = "--text-only"
    ## Flag page harness reads for text alone; twin in `tools/drive/main.ts`.



#[ Control ]#

func cards*(control: JsonNode): seq[CardControl] =
  ## Read cards of control fixture, in order written.
  for card in control{"cards"}.getElems:
    result.add CardControl(id: card{"id"}.getStr, is_crowded: card{"is_crowded"}.getBool)


func bodyControl*(cards: openArray[CardControl]): string =
  ## Render control's body: one open card each, of two blocks, second set on first where card is
  ##   crowded.
  for card in cards:
    let style = if card.is_crowded: " style=\"margin-top: 0 !important\"" else: ""
    result.add "<details class=\"card\" id=\"" & escapeHtml(card.id) & "\" open>" &
        "<summary><h3>Card</h3></summary><p>First block.</p><p" & style &
        ">Second block.</p></details>"


func crowdedExpected*(cards: openArray[CardControl]): seq[string] =
  ## List cards control must raise as crowded, each as harness names it.
  for card in cards:
    if card.is_crowded: result.add "details#" & card.id & ".card"



#[ Harness ]#

func argumentsHarness*(
  written, crowded, control: string; pages: openArray[string]; control_font_faces: Option[string]
): seq[string] =
  ## List command line of harness: files it writes, `written` and `crowded`, then each page.
  ##   Each page is for both reads; `control` follows, for layout alone.
  ##   Control page of font faces comes last, for text alone.
  ##   Control page of font faces is one `koch drive` writes and leaves in place. Where none
  ##     exists, `written` holds pages alone, and nothing judges it.
  result = @[written, crowded]
  result.add pages
  result.add [FLAG_LAYOUT_ONLY, control]
  if control_font_faces.isSome: result.add [FLAG_TEXT_ONLY, control_font_faces.get]



#[ Verdict ]#

func checkCrowded*(
  crowded: JsonNode; expected: openArray[string]; control, directory: string
): seq[Finding] =
  ## Turn each pair of blocks of card that harness found too close into finding at its page.
  ##   Hold control to exactly cards it expects crowded.
  ##   Document maps page name to its pairs (element, between, gap). Control absent from it
  ##     raised nothing, so each expected is blind.
  var seen: seq[string]
  for page, pairs in crowded.pairs:
    let path = directory / page & ".html"
    for pair in pairs.getElems:
      let element = pair{"element"}.getStr
      if page == control and element in expected:
        if element notin seen: seen.add element
        continue
      result.add Finding(
        path: path,
        message: element & ": Blocks of card touch; got `" & pair{"between"}.getStr & "` at `" &
            $pair{"gap"}.getInt & " px`.",
      )
  let path_control = directory / control & ".html"
  if expected.len == 0:
    result.add Finding(
      path: path_control,
      message: "Control expects no crowded card, so layout check proves nothing; got `0` " &
          "expected.",
    )
  for element in expected:
    if element in seen: continue
    result.add Finding(
      path: path_control,
      message: element & ": Check is blind, since control raised no crowded pair here; got none.",
    )


func checkWritten*(
  written: JsonNode; pages: openArray[string]; directory, path_written: string
): seq[Finding] =
  ## Turn each page whose strings lack character of bar into finding at its page.
  ##   Turn file where no string mixes ASCII with characters past it into finding at file.
  ##   Bar of every page draws title of home and of each view (`VIEWS`), all ASCII.
  ##   Document maps page name to its `runs`, each with `codepoints`; page absent wrote nothing.
  var bar: seq[int]
  for (_, title) in VIEWS:
    for character in title:
      if character != ' ' and ord(character) notin bar: bar.add ord(character)
  var is_mixed = false
  for page in pages:
    var drawn: HashSet[int]
    for run in written{page, "runs"}.getElems:
      var is_ascii, is_past = false
      for codepoint in run{"codepoints"}.getElems:
        drawn.incl codepoint.getInt
        if codepoint.getInt <= 0x7F: is_ascii = true else: is_past = true
      if is_ascii and is_past: is_mixed = true
    var unwritten = ""
    for codepoint in bar:
      if codepoint notin drawn: unwritten.add chr(codepoint)
    if unwritten.len > 0:
      result.add Finding(
        path: directory / page & ".html",
        message: "Collector writes every string page draws, ASCII included (D1 b of #751); " &
            "got `" & unwritten & "` of bar unwritten.",
      )
  if pages.len > 0 and not is_mixed:
    result.add Finding(
      path: path_written,
      message: "Collector writes each character of string, ASCII beside characters past it " &
          "(D1 b of #751); got no string that mixes them.",
    )

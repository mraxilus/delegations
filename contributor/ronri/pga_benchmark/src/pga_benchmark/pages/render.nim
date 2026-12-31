## Judge where blocks of card touch, box of layers clips, or card of layers misleads, as rendered.
##   Hold that judgement to control that proves layout read sees.
##   Harness (`tools/drive/`) renders each page. It writes, as data, every pair of blocks of card
##     that stand closer than 4 px. It judges nothing: wording and verdict are here, where suites
##     reach them (Article II.9).
##   Harness also writes each box of layers (`layers.nim`) whose content passes its edge. Box has
##     fixed height and hides what passes it, so clipped chip reads as absent, not as broken.
##     Harness reads boxes at narrowest width of each band shell's `@media (max-width)` rules
##     mark, and at `WIDTH_NARROWEST`. Within one band, wider box wraps no more, so narrowest
##     width of band is its worst case. Widths come from shell here, so new breakpoint is read
##     without edit of harness.
##     Cost: box behind closed reading is hidden, so read skips it; its own page reads it.
##   Harness also clicks each card of layers that selects, at widest and narrowest width.
##     Links selection shows change with layout of layers alone, and those widths take one each.
##     Cost: layout `@media` would add between them goes unclicked.
##     Click at five widths took harness 79 to 82 s per run, and at two 49 s (measured, Dec 2026).
##     It writes each card whose click scrolls page.
##     It writes each card that then shows piece of link outside its lineage, or hides one of its
##       lineage. Piece names selections that draw it in `data-solid` and `data-dashed`.
##     It writes each card that then runs links of two sources along one line.
##       Eye reads them as one link (Architect, on #1481). Piece names its link in `data-link`.
##     It writes each card that leaves card clicked before it selected, or that second click
##       leaves selected. Selection holds one card alone (Architect, on #1544).
##     Card stays where reader clicked it, and draws its lineage, own links solid (Architect, on
##       #1481).
##   Harness also taps each box of library map with lineage, and each control of walker it opens,
##     at same widths, at height of phone (`tools/drive/layout.ts`).
##     It writes each box tap leaves outside room above walker, with px it stands outside.
##     It writes each tap that rings other box than one tapped or named, or that `Escape` leaves.
##     Each tap keeps its box in view (#1514D10), since mock-up's taps left box under walker.
##   Harness also types in search box of page that has one, with keys (`tools/drive/search.ts`).
##     It writes each text whose rows are not those that hold its words, with words of each row.
##     Suites hold rule of search natively. Script keeps words of rows by place alone, so only
##       page itself shows whether word finds its own row.
##   Harness also reads each page in false language, whose messages run longer (`words.nim`), at
##     narrowest width of each band. It writes each element whose message leaves its box (XIII.9).
##     Control page of its own proves that read sees. Message marked spilling stands in box
##       narrower than its one line. Message marked cut stands in box that hides its second line.
##       Each must raise at each width read. Message in box that wraps must raise nothing, nor may
##       one in box that scrolls.
##     Words that no table holds are found without browser (`worded.nim`).
##   Verdict on font faces is not here. Harness writes what each page draws, and font faces it
##     ships, into `build/font-faces/written.json`. `koch drive` judges that file
##     (`font_stacks.nim` of curator; CONTRIBUTOR.md, Pages and assets). Harness reads control
##     page `koch drive` writes there as page `control`, which proves collector sees.
##   Control page here is positive control of layout read. Its cards come from fixture
##     `tests/fixtures/control_render.json`, built into page through shell. So it ships styles
##     every page ships. Card marked crowded sets inline margin of zero on its second block. No
##     style of shell outranks that margin. Other card keeps margins shell gives, so it holds
##     shell to spacing each block.
##     Box marked clipped sets inline height below what it holds. It must raise at each width
##     read, so read that skips width reads as blind there. Other box takes height of what it
##     holds, so read that raises every box raises it too.
##     Card of layers marked scrolling ticks box that stands far below it, so focus of box scrolls
##     page. Card marked straying shows piece of link that names no card of its own. Card
##     marked hiding leaves its own piece hidden. Card marked overlapping shows two pieces of
##     links that share no end, end to end `GAP_OVERLAPPING` px apart. Card marked doubling shows
##     two pieces of one link, one over other. Card marked jogging shows link that turns twice
##     within `LENGTH_JOG` px. Card marked crossing shows two links of one base crossing with no
##     gap (#1481D9 rejected). Card marked covering shows arrowhead its line runs under, its
##     point on card. Card marked drifting shows arrowhead its line stops at, its point off every
##     card.
##     Card marked notching shows corner whose vertical starts half line under its horizontal.
##     So part of its square stands open. Card marked stacking shows corner whose two pieces each
##     run half line past it. So both cover its square. Jogging card draws its corners as layers
##     draw them, so it raises jogging alone. Each must raise its fault at each width read.
##     Card marked adding ticks checkbox out of group of radios, so card selected before it
##       stays so. Card marked sticking takes no twin, so second click on it keeps it selected.
##       Every other card takes twin, as Proposals page does (`layers.nim`).
##     Card marked none of these takes box `display: none`, as shell sets, and must raise nothing.
##     Map of control stands below all else, so its foot ends page, and runs walker of
##       Progress page. Box marked covered stands at foot, so no scroll lifts it over walker.
##     Box marked astray names other box as cell does, so tap on it rings that box.
##     Each must raise its fault at each width read. Box marked neither must raise nothing.
##     Rows of control stand under its cards, with box and script of Performance page. Row marked
##       kept outranks rule of shell that hides row. Row marked lost hides once anything is typed.
##       Each must raise its fault. Row marked neither must raise nothing.
##     Control's expected findings are never page's failure. Expected finding absent is finding
##     instead, since read that misses it is blind. Finding control does not expect is one too.
##     Harness reads it for layout alone, so it stays out of `written.json`. It is no page project
##     ships, and `koch drive` would judge it as one.
##   Fixture lives under `tests/`, since suites read it as `drive` does.
##   Written file is held here too. Each page must write every character of bar it draws. Some
##     string must mix ASCII with characters past it. Collector keeping characters past ASCII
##     alone fails both. `koch drive` judges runs collector writes alone (D1 b of #751).
##   Harness names element with id as `<tag>#<id>`, then its classes (`tools/drive/layout.ts`).
##     So control's card `crowded` is `details#crowded.card`. Its box `clipped` is
##     `div#clipped.node`, and its card of layers `scrolling` is `label#scrolling.node`. Misnamed
##     one reads as blind, so drive holds naming too.
##     Box of map takes no classes, since selection changes them on each tap: `rect#covered`.

{.experimental: "strictFuncs".}

import std/[algorithm, json, options, os, sequtils, sets, strutils, sugar]

import ../[guard, markdown]
from ./layers import ID_PICK_NONE, STYLE_UNPICK
from ./shell import TITLES_PATH, VIEWS
from ./words import MARK_MESSAGE_CLOSE, MARK_MESSAGE_OPEN, Message, words


type  # Define cards, boxes and cards of layers of control page.
  CardControl* = object  ## Define one card of control page.
    id*: string  ## Name card by id, as harness selects it: `details#<id>.card`.
    is_crowded*: bool
      ## Tell whether second block of card sits on first, so pair must raise finding.
  BoxControl* = object  ## Define one box of layers on control page.
    id*: string  ## Name box by id, as harness selects it: `div#<id>.node`.
    is_clipped*: bool  ## Tell whether box stands lower than what it holds, so it must raise.
  PickControl* = object  ## Define one card of layers on control page, which selects on click.
    id*: string  ## Name card by id, as harness selects it: `label#<id>.node`.
    is_scrolling*: bool  ## Tell whether its box stands far below card, so click scrolls page.
    is_straying*: bool  ## Tell whether selection shows piece of link of no card of its own.
    is_hiding*: bool  ## Tell whether selection leaves piece of its own link hidden.
    is_overlapping*: bool
      ## Tell whether selection shows pieces of links that share no end along one line.
    is_doubling*: bool  ## Tell whether selection shows one stretch of line drawn twice.
    is_jogging*: bool  ## Tell whether selection shows link that turns twice within `LENGTH_JOG` px.
    is_crossing*: bool
      ## Tell whether selection shows two links of one base crossing, with no gap.
    is_covering*: bool  ## Tell whether selection shows arrowhead its own line runs under.
    is_drifting*: bool  ## Tell whether selection shows arrowhead whose point stands off every card.
    is_notching*: bool  ## Tell whether selection shows corner whose square stands open in part.
    is_stacking*: bool  ## Tell whether selection shows corner whose square both its pieces cover.
    is_adding*: bool  ## Tell whether card ticks box of its own, so card before it stays selected.
    is_sticking*: bool  ## Tell whether card takes no twin, so second click keeps it selected.
  WalkControl* = object  ## Define one box of map on control page, which walker walks to on tap.
    id*: string  ## Name box by id, as harness selects it: `rect#<id>`.
    is_covered*: bool  ## Tell whether box stands at foot of page, under walker at any scroll.
    is_astray*: bool  ## Tell whether box names first plain box as cell does, so tap rings that.
  RowControl* = object  ## Define one row of control page, which search box shows or hides.
    id*: string  ## Name row by its first word, as harness names it by its words.
    is_kept*: bool  ## Tell whether row stands though its words lack what is typed.
    is_lost*: bool  ## Tell whether row hides once anything is typed, though its words hold it.
  MessageControl* = object  ## Define one message of control page of false language, in box.
    id*: string  ## Name box by id, as harness selects it: `p#<id>`.
    is_spilling*: bool  ## Tell whether box is narrower than its one line, so it must raise.
    is_cut*: bool  ## Tell whether box hides second line of message, so it must raise.
    is_scrolling*: bool  ## Tell whether box scrolls its one line, so it must raise nothing.
    is_heading*: bool  ## Tell whether box is head of layer over its card, so it must raise.


const  # Name control page, options page harness reads, and narrowest width it reads.
  CONTROL* = "control_render"  ## Name control page renders under, beside every page.
  CONTROL_WORDED* = "control_worded"  ## Name control page of false language renders under.
  FLAG_LAYOUT_ONLY = "--layout-only"
    ## Flag page harness reads for layout alone; twin in `tools/drive/main.ts`.
  FLAG_TEXT_ONLY = "--text-only"
    ## Flag page harness reads for text alone; twin in `tools/drive/main.ts`.
  FLAG_WORDS_ONLY = "--words-only"
    ## Flag page harness reads for its messages alone; twin in `tools/drive/main.ts`.
  FLAG_WIDTHS = "--widths"
    ## Flag widths harness reads boxes of layers at, comma apart; twin in `tools/drive/main.ts`.
  FLAG_WIDTHS_PICKED = "--widths-picked"
    ## Flag widths harness clicks cards of layers at, comma apart; twin in `tools/drive/main.ts`.
  WIDTH_NARROWEST* = 320
    ## Set narrowest viewport, in CSS px, pages lay out for.
  HEIGHT_CLIPPED = 24
    ## Set height of control's clipped box, in px: below one line of name and one of chips.
  TOP_SCROLLING = 4000
    ## Set how far down control's scrolling card stands its box, in px: past any viewport read.
  WIDTH_OVERLAPPING = 40
    ## Set width of each piece of control's overlapping, doubling and heading cards, in px.
    ##   Wider than any slack of read.
  GAP_OVERLAPPING = 4
    ## Set px between ends of control's overlapping pieces: under `GAP_LINE` of `layout.ts`.
  LENGTH_JOG = 8
    ## Set length of control's jog, in px: under `MIN_JOG` of `tools/drive/layout.ts`.
  LENGTH_TURN = 20  ## Set length of control's pieces either side of its jog, in px.
  LENGTH_CROSSING = 30
    ## Set length of each piece of control's crossing card, in px; pieces cross at their middles.
  TOP_HEADING = 10
    ## Set px under top of cards where heads of control stand: inside first card, over its edge.
  LENGTH_CORNER = 20  ## Set length of each piece of control's notching and stacking cards, in px.
  HEIGHT_PICK = 36
    ## Set height of each card of layers of control, in px: past one line and padding of shell.
    ##   Twin of card takes it as height, and less it as top margin, so it stands over card.
  TOP_MAP = 6000
    ## Set how far down control's map stands, in px: past box of scrolling card, so map ends page.
  HEIGHT_MAP = 400  ## Set height of control's map, in px: under height of view harness walks at.
  WIDTH_BOX_MAP = 100  ## Set width of each box of control's map, in px: inside narrowest view.
  HEIGHT_BOX_MAP = 20  ## Set height of each box of control's map, in px.
  STEP_BOX_MAP = 40  ## Set px from top of one plain box of control's map to next.
  WIDTH_MESSAGE = 120  ## Set width of each box of control's messages, in px: inside narrowest view.
  FOOT_COVERED = 10
    ## Set px under covered box, to foot of page: under 56 px walker stands over foot.



#[ Control ]#

func cards*(control: JsonNode): seq[CardControl] =
  ## Read cards of control fixture, in order written.
  for card in control{"cards"}.getElems:
    result.add CardControl(id: card{"id"}.getStr, is_crowded: card{"is_crowded"}.getBool)


func boxes*(control: JsonNode): seq[BoxControl] =
  ## Read boxes of layers of control fixture, in order written.
  for box in control{"boxes"}.getElems:
    result.add BoxControl(id: box{"id"}.getStr, is_clipped: box{"is_clipped"}.getBool)


func picks*(control: JsonNode): seq[PickControl] =
  ## Read cards of layers of control fixture, in order written.
  for pick in control{"picks"}.getElems:
    result.add PickControl(
      id: pick{"id"}.getStr,
      is_scrolling: pick{"is_scrolling"}.getBool,
      is_straying: pick{"is_straying"}.getBool,
      is_hiding: pick{"is_hiding"}.getBool,
      is_overlapping: pick{"is_overlapping"}.getBool,
      is_jogging: pick{"is_jogging"}.getBool,
      is_doubling: pick{"is_doubling"}.getBool,
      is_crossing: pick{"is_crossing"}.getBool,
      is_covering: pick{"is_covering"}.getBool,
      is_drifting: pick{"is_drifting"}.getBool,
      is_notching: pick{"is_notching"}.getBool,
      is_stacking: pick{"is_stacking"}.getBool,
      is_adding: pick{"is_adding"}.getBool,
      is_sticking: pick{"is_sticking"}.getBool,
    )


func walks*(control: JsonNode): seq[WalkControl] =
  ## Read boxes of map of control fixture, in order written.
  for walk in control{"walks"}.getElems:
    result.add WalkControl(
      id: walk{"id"}.getStr,
      is_covered: walk{"is_covered"}.getBool,
      is_astray: walk{"is_astray"}.getBool,
    )


func rows*(control: JsonNode): seq[RowControl] =
  ## Read rows of control fixture, in order written.
  for row in control{"rows"}.getElems:
    result.add RowControl(
      id: row{"id"}.getStr, is_kept: row{"is_kept"}.getBool, is_lost: row{"is_lost"}.getBool
    )


func messages*(control: JsonNode): seq[MessageControl] =
  ## Read messages of control fixture, in order written.
  for message in control{"messages"}.getElems:
    result.add MessageControl(
      id: message{"id"}.getStr,
      is_spilling: message{"is_spilling"}.getBool,
      is_cut: message{"is_cut"}.getBool,
      is_scrolling: message{"is_scrolling"}.getBool,
      is_heading: message{"is_heading"}.getBool,
    )


func bodyWorded*(messages: openArray[MessageControl]): string =
  ## Render body of control page of false language: one message in box each, at `WIDTH_MESSAGE`.
  ##   Message holds more than one line of its box, so box that neither wraps nor scrolls it
  ##     leaves some of it out. Head of layer has card right under its first line.
  const text = MARK_MESSAGE_OPEN & "Control of message that wraps" & MARK_MESSAGE_CLOSE
  for message in messages:
    if message.is_heading:
      result.add "<div class=\"layers\" style=\"width: " & $WIDTH_MESSAGE & "px; height: 8em\">" &
          "<div id=\"" & escapeHtml(message.id) & "\" class=\"layer-head\">" & text & "</div>" &
          "<div class=\"node\" style=\"top: 1.5em; width: " & $WIDTH_MESSAGE & "px\"></div></div>"
      continue
    let style =
      if message.is_spilling: "white-space: nowrap"
      elif message.is_cut: "height: 1.5em; overflow: hidden"
      elif message.is_scrolling: "white-space: nowrap; overflow-x: auto"
      else: ""
    result.add "<p id=\"" & escapeHtml(message.id) & "\" style=\"width: " & $WIDTH_MESSAGE &
        "px; " & style & "\">" & text & "</p>"


func svgControl(walks: openArray[WalkControl]): string =
  ## Render control's map: plain boxes down from top, covered ones at foot, all on one path.
  ##   Each box of path lists others by hop, in order written; astray box lists lineage of first
  ##     plain box, and names it as cell does, so walker takes tap on it for that box.
  let
    members = walks.filterIt(not it.is_astray)
    plain = walks.filterIt(not it.is_astray and not it.is_covered)
  doAssert plain.len > 0 or not walks.anyIt(it.is_astray),
    "Astray box of control names first plain box; got `0` plain boxes."
  var (top, rectangles) = (STEP_BOX_MAP div 4, "")
  for walk in walks:
    let
      at = if walk.is_astray: members.mapIt(it.id).find(plain[0].id)
        else: members.mapIt(it.id).find(walk.id)
      hops = collect:
        for other, member in members:
          if other != at: member.id & ":" & $(other - at)
      y = if walk.is_covered: HEIGHT_MAP - FOOT_COVERED - HEIGHT_BOX_MAP else: top
      named = if walk.is_astray: " data-box=\"" & escapeHtml(plain[0].id) & "\"" else: ""
    if not walk.is_covered: top += STEP_BOX_MAP
    rectangles.add "<rect id=\"" & escapeHtml(walk.id) & "\" x=\"10\" y=\"" & $y &
        "\" width=\"" & $WIDTH_BOX_MAP & "\" height=\"" & $HEIGHT_BOX_MAP & "\" data-hops=\"" &
        escapeHtml(hops.join(" ")) & "\" data-name=\"" & escapeHtml(walk.id) &
        "\" data-block=\"Control\"" & named & "/>"
  "<svg class=\"map\" width=\"" & $(WIDTH_BOX_MAP + 20) & "\" height=\"" & $HEIGHT_MAP &
      "\" style=\"position: absolute; left: 0; top: " & $TOP_MAP & "px\">" & rectangles & "</svg>"


func words(row: RowControl): string = row.id & " control row"
  ## Spell words of control's row, which name it: one of its own, then two that each row holds.


func htmlRows(rows: openArray[RowControl]; script: string): string =
  ## Render control's search box and its rows, then `script` of Performance page (`find.nim`).
  ##   Kept row sets `display` past rule of shell that hides row. Lost row hides under style of its
  ##     own once box holds text. So neither fault needs change to script that page ships.
  ##   Script runs in function of its own, since walker of control brings runtime under same names.
  result = "<input type=\"search\" id=\"find\" placeholder=\"control\">"
  for row in rows:
    let style = if row.is_kept: " style=\"display: block !important\"" else: ""
    if row.is_lost:
      result.add "<style>#find:not(:placeholder-shown)~#row-" & escapeHtml(row.id) &
          "{display:none}</style>"
    result.add "<details class=\"row\" id=\"row-" & escapeHtml(row.id) & "\" data-find=\"" &
        escapeHtml(row.words) & "\"" & style & "><summary>Control</summary></details>"
  result.add "<script>(() => {" & script & "})();</script>"


func bodyControl*(
  cards: openArray[CardControl];
  boxes: openArray[BoxControl];
  picks: openArray[PickControl];
  walks: openArray[WalkControl] = [];
  walker = "";
  rows: openArray[RowControl] = [];
  finder = "";
): string =
  ## Render control's body: one open card each, of two blocks, second set on first where card is
  ##   crowded. Then boxes of layers, in flow, one stood lower than it holds where box is clipped.
  ##   Then cards of layers in flow, each with piece of its own link, rules that show it, and box.
  ##     Straying card shows piece of link named for none; hiding one has no rule for its own.
  ##     Overlapping card has two more pieces of its own, end to end, of links sharing no end.
  ##     Doubling card has two more, of one link, one over other.
  ##     Jogging card has three more, of one link: across, down `LENGTH_JOG` px, across.
  ##       Vertical takes square of each corner, as layers draw it, so card raises jogging alone.
  ##     Crossing card has two more, of links of one base, crossing at their middles.
  ##     Covering card has headed piece left of first card, its head pulled over line's end.
  ##       Its point meets left edge of first card, so it raises covering alone.
  ##     Drifting card has headed piece over first card, as shell draws it, point off every edge.
  ##     Notching card has corner of two pieces of one link, vertical half line under horizontal.
  ##     Stacking card has corner of two pieces of one link, each half line past other.
  ##   Then boxes of cards, as Proposals page holds them: radios of one group, with one that clears.
  ##     Twin label stands over each card, shown once card is selected, and checks that one.
  ##     Adding card ticks checkbox of its own, out of group, and takes no twin. It stands last,
  ##       since harness selects card before each card first, and it would stay selected.
  ##     Sticking card takes no twin, so second click on it keeps it selected.
  ##   Then map of boxes walker walks, with `walker`, style and script of Progress page
  ##     (`htmlWalker`), where control has boxes of map.
  ##   Rows stand after cards, with search box and `finder`, script of Performance page, where
  ##     control has rows.
  for card in cards:
    let style = if card.is_crowded: " style=\"margin-top: 0 !important\"" else: ""
    result.add "<details class=\"card\" id=\"" & escapeHtml(card.id) & "\" open>" &
        "<summary><h3>Card</h3></summary><p>First block.</p><p" & style &
        ">Second block.</p></details>"
  if rows.len > 0: result.add htmlRows(rows, finder)
  result.add "<div class=\"layers\">"
  for box in boxes:
    let height = if box.is_clipped: "height: " & $HEIGHT_CLIPPED & "px" else: "height: auto"
    result.add "<div class=\"node\" id=\"" & escapeHtml(box.id) & "\" style=\"position: " &
        "relative; " & height & "\"><span class=\"name\"><b>P00</b> Control</span>" &
        "<span class=\"chips\"><span class=\"chip\">needs P00</span></span></div>"
  result.add "</div>"
  if walks.len > 0: result.add svgControl(walks) & walker
  if picks.len == 0: return

  # Draw each card of layers, with piece of its own link, then piece named for no card.
  result.add "<div class=\"layers\">"
  var rules: seq[string]
  for pick in picks:
    let
      (id, picked) = (escapeHtml(pick.id), "body:has(#pick-" & pick.id & ":checked) .layers ")
      own = "<i class=\"segment h\" data-solid=\"" & id & "\""
    result.add "<label class=\"node\" id=\"" & id & "\" for=\"pick-" & id & "\" style=\"" &
        "position: relative; height: " & $HEIGHT_PICK & "px\"><span class=\"name\"><b>P00</b> " &
        "Control</span></label>"
    if not (pick.is_adding or pick.is_sticking):
      result.add "<label class=\"node unpick\" for=\"" & ID_PICK_NONE & "\" data-pick=\"" & id &
          "\" style=\"position: relative; height: " & $HEIGHT_PICK & "px; margin-top: -" &
          $HEIGHT_PICK & "px\"></label>"
      rules.add picked & ".unpick[data-pick=\"" & pick.id & "\"]{display:block}"
    result.add own & "></i>"
    if pick.is_overlapping:
      for at, source in ["first", "second"]:
        result.add own & " data-link=\"" & source & " " & source & "-" & id &
            "\" style=\"left: " & $(at * (WIDTH_OVERLAPPING + GAP_OVERLAPPING)) & "px; width: " &
            $WIDTH_OVERLAPPING & "px\"></i>"
    if pick.is_doubling:
      for _ in 0..1:
        result.add own & " data-link=\"double-" & id & " " & id & "\" style=\"width: " &
            $WIDTH_OVERLAPPING & "px\"></i>"
    if pick.is_jogging:
      let (linked, turn, down) = (" data-link=\"jog-" & id & " " & id & "\"", $LENGTH_TURN & "px",
          $(LENGTH_TURN + LENGTH_JOG) & "px")
      result.add own & linked & " style=\"left: 0; top: " & turn & "; width: calc(" & turn &
          " - var(--line-w) / 2)\"></i>" & own.replace("segment h", "segment v") & linked &
          " style=\"left: " & turn & "; top: calc(" & turn & " - var(--line-w) / 2); height: " &
          "calc(" & $LENGTH_JOG & "px + var(--line-w))\"></i>" & own & linked &
          " style=\"left: calc(" & turn & " + var(--line-w) / 2); top: " & down &
          "; width: calc(" & turn & " - var(--line-w) / 2)\"></i>"
    for (is_cornering, kind, across, down) in [
      (pick.is_notching, "notch", "", " + var(--line-w) / 2"),
      (pick.is_stacking, "stack", " + var(--line-w) / 2", " - var(--line-w) / 2"),
    ]:
      if not is_cornering: continue
      let (linked, length) = (" data-link=\"" & kind & "-" & id & " " & id & "\"",
          $LENGTH_CORNER & "px")
      result.add own & linked & " style=\"left: 0; top: " & length & "; width: calc(" & length &
          across & ")\"></i>" & own.replace("segment h", "segment v") & linked &
          " style=\"left: " & length & "; top: calc(" & length & down & "); height: " & length &
          "\"></i>"
    if pick.is_crossing:
      let (middle, length) = ($(LENGTH_CROSSING div 2) & "px", $LENGTH_CROSSING & "px")
      result.add own & " data-link=\"west east\" style=\"left: 0; top: " & middle &
          "; width: " & length & "\"></i>" & own.replace("segment h", "segment v") &
          " data-link=\"west south\" style=\"left: " & middle & "; top: 0; height: " & length &
          "\"></i>"
    for (is_heading, kind) in [(pick.is_covering, "cover"), (pick.is_drifting, "drift")]:
      if not is_heading: continue
      let left = if kind == "cover": -WIDTH_OVERLAPPING else: 0
      result.add own.replace("segment h", "segment h arrow-right") & " data-link=\"" & kind &
          "-" & id & " " & id & "\" style=\"left: " & $left & "px; top: " & $TOP_HEADING &
          "px; width: " & $WIDTH_OVERLAPPING & "px\"></i>"
      if kind == "cover":
        rules.add ".layers .segment.arrow-right[data-link=\"cover-" & id & " " & id &
            "\"]::after{right:0}"  # Outranks head of shell, so head covers end of line.
    if not pick.is_hiding: rules.add picked & "[data-solid~=\"" & pick.id & "\"]{display:block}"
    if pick.is_straying: rules.add picked & "[data-solid~=\"stray\"]{display:block}"
  result.add "<i class=\"segment h\" data-solid=\"stray\"></i></div><style>" & STYLE_UNPICK &
      rules.join("") & "</style>"

  # Stand each box where focus scrolls nothing, but scrolling card's far below its card.
  #   Every box but adding one is radio of one group, as is box that clears it.
  result.add "<input type=\"radio\" name=\"pick\" id=\"" & ID_PICK_NONE & "\" hidden>"
  for pick in picks:
    let
      style =
        if pick.is_scrolling: "position: absolute; top: " & $TOP_SCROLLING & "px; opacity: 0"
        else: "display: none"
      typed = if pick.is_adding: "type=\"checkbox\"" else: "type=\"radio\" name=\"pick\""
    result.add "<input " & typed & " id=\"pick-" & escapeHtml(pick.id) & "\" style=\"" & style &
        "\">"


func crowdedExpected*(cards: openArray[CardControl]): seq[string] =
  ## List cards control must raise as crowded, each as harness names it.
  for card in cards:
    if card.is_crowded: result.add "details#" & card.id & ".card"


func clippedExpected*(boxes: openArray[BoxControl]): seq[string] =
  ## List boxes control must raise as clipped, at each width read, each as harness names it.
  for box in boxes:
    if box.is_clipped: result.add "div#" & box.id & ".node"


func pickedExpected*(picks: openArray[PickControl]): seq[(string, string)] =
  ## List cards of layers control must raise, each as harness names it, with fault it must raise.
  ##   Fault names count harness writes, as field of `Picked` of `tools/drive/layout.ts`.
  for pick in picks:
    let element = "label#" & pick.id & ".node"
    if pick.is_scrolling: result.add (element, "scrolled")
    if pick.is_straying: result.add (element, "foreign")
    if pick.is_hiding: result.add (element, "missing")
    if pick.is_overlapping: result.add (element, "overlapping")
    if pick.is_doubling: result.add (element, "doubled")
    if pick.is_jogging: result.add (element, "jogging")
    if pick.is_crossing: result.add (element, "crossing")
    if pick.is_covering: result.add (element, "hidden")
    if pick.is_drifting: result.add (element, "adrift")
    if pick.is_notching: result.add (element, "notched")
    if pick.is_stacking: result.add (element, "stacked")
    if pick.is_adding: result.add (element, "others")
    if pick.is_sticking: result.add (element, "stuck")


func walkedExpected*(walks: openArray[WalkControl]): seq[(string, string)] =
  ## List boxes of map control must raise, each as harness names it, with fault it must raise.
  ##   Fault names count harness writes, as field of `Walked` of `tools/drive/layout.ts`.
  for walk in walks:
    let element = "rect#" & walk.id
    if walk.is_covered: result.add (element, "outside")
    if walk.is_astray: result.add (element, "wrong")


func searchedExpected*(rows: openArray[RowControl]): seq[(string, string)] =
  ## List rows control must raise, each by its words, with fault it must raise.
  ##   Fault names list harness writes, as field of `Searched` of `tools/drive/search.ts`.
  for row in rows:
    if row.is_kept: result.add (row.words, "kept")
    if row.is_lost: result.add (row.words, "lost")


func spilledExpected*(messages: openArray[MessageControl]): seq[string] =
  ## List messages control must raise as leaving their box, at each width read, as harness names
  ##   their elements.
  for message in messages:
    if message.is_spilling or message.is_cut: result.add "p#" & message.id
    elif message.is_heading: result.add "div#" & message.id & ".layer-head"


func widthsPicked*(widths: openArray[int]): seq[int] =
  ## List widths harness clicks cards of layers at: widest and narrowest it reads, each once.
  if widths.len == 0: return
  result = @[widths[0]]
  if widths[^1] != widths[0]: result.add widths[^1]


func widthsNarrowest*(shell: string): seq[int] =
  ## List narrowest viewport of each band of width shell's `@media (max-width)` rules mark.
  ##   Band above breakpoint `N px` starts at `N + 1`; band below every one starts at
  ##     `WIDTH_NARROWEST`. Widest first, as harness reads them.
  const mark = "@media (max-width: "
  var at = shell.find(mark)
  while at >= 0:
    let
      start = at + mark.len
      stop = shell.find("px)", start)
    if stop > start and shell[start..<stop].allCharsInSet(Digits):
      let width = parseInt(shell[start..<stop]) + 1
      if width > WIDTH_NARROWEST and width notin result: result.add width
    at = shell.find(mark, start)
  result.sort(SortOrder.Descending)
  result.add WIDTH_NARROWEST



#[ Harness ]#

func argumentsHarness*(
  written, crowded, clipped, picked, walked, searched, spilled, control: string;
  widths: openArray[int];
  pages, pages_worded: openArray[string];
  control_font_faces: Option[string];
): seq[string] =
  ## List command line of harness: files it writes, then widths it reads at, then pages.
  ##   Files are `written`, `crowded`, `clipped`, `picked`, `walked`, `searched` and `spilled`, in
  ##     that order.
  ##   Widths are those it reads boxes at, then those it clicks cards and taps map at
  ##     (`widthsPicked`).
  ##   Each page is for both reads; `control` follows, for layout alone.
  ##   Pages in false language follow, their own control among them, for messages alone.
  ##   Control page of font faces comes last, for text alone.
  ##   Control page of font faces is one `koch drive` writes and leaves in place. Where none
  ##     exists, `written` holds pages alone, and nothing judges it.
  result = @[
    written, crowded, clipped, picked, walked, searched, spilled, FLAG_WIDTHS,
    widths.mapIt($it).join(","), FLAG_WIDTHS_PICKED, widthsPicked(widths).mapIt($it).join(","),
  ]
  result.add pages
  result.add [FLAG_LAYOUT_ONLY, control]
  for page in pages_worded: result.add [FLAG_WORDS_ONLY, page]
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


func checkClipped*(
  clipped: JsonNode; expected: openArray[string]; widths: openArray[int]; control, directory: string
): seq[Finding] =
  ## Turn each box of layers that harness found clipping what it holds into finding at its page.
  ##   Hold control to exactly boxes it expects clipped, at each width read.
  ##   Document maps page name to its boxes (element, holds, width, overflow). Control absent
  ##     from it raised nothing, so each expected is blind at each width.
  var seen: HashSet[(string, int)]
  for page, entries in clipped.pairs:
    let path = directory / page & ".html"
    for entry in entries.getElems:
      let (element, width) = (entry{"element"}.getStr, entry{"width"}.getInt)
      if page == control and element in expected:
        seen.incl (element, width)
        continue
      result.add Finding(
        path: path,
        message: element & " `" & entry{"holds"}.getStr & "`: Box of layers clips what it holds " &
            "at `" & $width & " px` wide; got `" & $entry{"overflow"}.getInt & " px` past edge.",
      )
  let path_control = directory / control & ".html"
  if expected.len == 0:
    result.add Finding(
      path: path_control,
      message: "Control expects no clipped box, so clip check proves nothing; got `0` expected.",
    )
  for element in expected:
    for width in widths:
      if (element, width) in seen: continue
      result.add Finding(
        path: path_control,
        message: element & ": Check is blind at `" & $width & " px`, since control raised no " &
            "clipped box there; got none.",
      )


func checkSpilled*(
  spilled: JsonNode; expected: openArray[string]; widths: openArray[int]; control, directory: string
): seq[Finding] =
  ## Turn each message that harness found outside its box into finding at its page.
  ##   Hold control to exactly messages it expects outside, at each width read.
  ##   Document maps page name to its messages (element, words, width, overflow). Control absent
  ##     from it raised nothing, so each expected is blind at each width.
  var seen: HashSet[(string, int)]
  for page, entries in spilled.pairs:
    let path = directory / page & ".html"
    for entry in entries.getElems:
      let (element, width) = (entry{"element"}.getStr, entry{"width"}.getInt)
      if page == control and element in expected:
        seen.incl (element, width)
        continue
      result.add Finding(
        path: path,
        message: element & " `" & entry{"words"}.getStr & "`: Longer words leave their box, " &
            "which grows or wraps in every language (XIII.9), at `" & $width & " px` wide; got `" &
            $entry{"overflow"}.getInt & " px` past edge.",
      )
  let path_control = directory / control & ".html"
  if expected.len == 0:
    result.add Finding(
      path: path_control,
      message: "Control expects no message outside its box, so check of words proves nothing; " &
          "got `0` expected.",
    )
  for element in expected:
    for width in widths:
      if (element, width) in seen: continue
      result.add Finding(
        path: path_control,
        message: element & ": Check is blind at `" & $width & " px`, since control raised no " &
            "message outside its box there; got none.",
      )


func checkPicked*(
  picked: JsonNode; expected: openArray[(string, string)]; widths: openArray[int];
  control, directory: string;
): seq[Finding] =
  ## Turn each fault harness found when it clicked card of layers into finding at its page.
  ##   Hold control to exactly faults it expects of each card, at each width read.
  ##   Document maps page name to its cards: element, holds, width, then count of each fault.
  ##     Control absent from it raised nothing, so each expected is blind at each width.
  const faults = [  # Word each fault of `FAULTS_PICKED` of `tools/drive/layout.ts`, its twin.
    ("scrolled", "Click on card of layers scrolls page; got `", " px`"),
    ("foreign", "Selected card of layers shows pieces of links outside its lineage; got `",
        "` pieces"),
    ("missing", "Selected card of layers hides pieces of links of its lineage; got `", "` pieces"),
    ("overlapping", "Selected card of layers runs links that share no end along one line; got `",
        "` pairs"),
    ("doubled", "Selected card of layers draws one stretch of line twice; got `", "` pairs"),
    ("jogging", "Selected card of layers draws short jogs between two turns of one link; got `",
        "` pieces"),
    ("crossing", "Selected card of layers crosses links with no gap; got `", "` crossings"),
    ("hidden", "Selected card of layers runs line past base of arrowhead, over its point; got `",
        "` heads"),
    ("adrift", "Selected card of layers points arrowhead off edge of every card; got `", "` heads"),
    ("notched", "Selected card of layers leaves square of joint of two lines open in part; got `",
        "` joints"),
    ("stacked", "Selected card of layers covers square of joint with both its lines; got `",
        "` joints"),
    ("others", "Click on card of layers leaves card before it selected, or itself not; got `",
        "` cards"),
    ("stuck", "Second click on selected card of layers keeps it selected; got `", "` cards"),
  ]
  var seen: HashSet[(string, string, int)]
  for page, entries in picked.pairs:
    let path = directory / page & ".html"
    for entry in entries.getElems:
      let (element, width) = (entry{"element"}.getStr, entry{"width"}.getInt)
      for (fault, words, unit) in faults:
        let count = entry{fault}.getInt
        if count == 0: continue
        if page == control and (element, fault) in expected:
          seen.incl (element, fault, width)
          continue
        result.add Finding(
          path: path,
          message: element & " `" & entry{"holds"}.getStr & "`: " & words & $count & unit &
              " at `" & $width & " px` wide.",
        )
  let path_control = directory / control & ".html"
  if expected.len == 0:
    result.add Finding(
      path: path_control,
      message: "Control expects no fault of card of layers, so pick check proves nothing; got " &
          "`0` expected.",
    )
  for (element, fault) in expected:
    for width in widths:
      if (element, fault, width) in seen: continue
      result.add Finding(
        path: path_control,
        message: element & ": Check is blind at `" & $width & " px`, since control raised no `" &
            fault & "` there; got none.",
      )


func checkWalked*(
  walked: JsonNode; expected: openArray[(string, string)]; widths: openArray[int];
  control, directory: string;
): seq[Finding] =
  ## Turn each tap harness found leaving box of map out of view, or on wrong box, into finding.
  ##   Hold control to exactly faults it expects of each box, at each width read.
  ##   Document maps page name to its taps: element, tap, width, `outside` in px, and `wrong`.
  ##     Control absent from it raised nothing, so each expected is blind at each width.
  const faults = [
    ("outside", "Tap on walker leaves box of map outside room above walker; got `", " px`"),
    ("wrong", "Tap on map or walker rings other box than one tapped, or `Escape` leaves it; got `",
        "` taps"),
  ]
  var seen: HashSet[(string, string, int)]
  for page, entries in walked.pairs:
    let path = directory / page & ".html"
    for entry in entries.getElems:
      let (element, width) = (entry{"element"}.getStr, entry{"width"}.getInt)
      for (fault, words, unit) in faults:
        let count = entry{fault}.getInt
        if count == 0: continue
        if page == control and (element, fault) in expected:
          seen.incl (element, fault, width)
          continue
        result.add Finding(
          path: path,
          message: element & " `" & entry{"tap"}.getStr & "`: " & words & $count & unit &
              " at `" & $width & " px` wide.",
        )
  let path_control = directory / control & ".html"
  if expected.len == 0:
    result.add Finding(
      path: path_control,
      message: "Control expects no fault of box of map, so walk check proves nothing; got `0` " &
          "expected.",
    )
  for (element, fault) in expected:
    for width in widths:
      if (element, fault, width) in seen: continue
      result.add Finding(
        path: path_control,
        message: element & ": Check is blind at `" & $width & " px`, since control raised no `" &
            fault & "` there; got none.",
      )


func checkSearched*(
  searched: JsonNode; expected: openArray[(string, string)]; control, directory: string
): seq[Finding] =
  ## Turn each text typed whose rows are not those that hold its words into finding at its page.
  ##   Text that fails many rows is one finding for each fault, with their count and first of them,
  ##     since script that fails keeps hundreds.
  ##   Hold control to exactly faults it expects of each row, over every text typed.
  ##   Document maps page name to its texts: tab, typed, then words of rows `kept` and `lost`.
  ##     Control absent from it raised nothing, so each expected is blind.
  const faults = [
    ("kept", "Search box keeps rows that lack words typed; got `"),
    ("lost", "Search box hides rows that hold every word typed; got `"),
  ]
  var seen: HashSet[(string, string)]
  for page, entries in searched.pairs:
    for entry in entries.getElems:
      for (fault, message) in faults:
        var unexpected: seq[string]
        for row in entry{fault}.getElems:
          if page == control and (row.getStr, fault) in expected: seen.incl (row.getStr, fault)
          else: unexpected.add row.getStr
        if unexpected.len == 0: continue
        result.add Finding(
          path: directory / page & ".html",
          message: "input#find `" & entry{"typed"}.getStr & "`: " & message & $unexpected.len &
              "` rows, first `" & unexpected[0] & "`, on tab `" & entry{"tab"}.getStr & "`.",
        )
  let path_control = directory / control & ".html"
  if expected.len == 0:
    result.add Finding(
      path: path_control,
      message: "Control expects no fault of search box, so search check proves nothing; got `0` " &
          "expected.",
    )
  for (row, fault) in expected:
    if (row, fault) in seen: continue
    result.add Finding(
      path: path_control,
      message: "details.row `" & row & "`: Check is blind, since control raised no `" & fault &
          "` here; got none.",
    )


func checkWritten*(
  written: JsonNode; pages: openArray[string]; directory, path_written: string
): seq[Finding] =
  ## Turn each page whose strings lack character of bar into finding at its page.
  ##   Turn file where no string mixes ASCII with characters past it into finding at file.
  ##   Bar of every page draws titles of its path (`TITLES_PATH`) and of each view (`VIEWS`), all
  ##     ASCII. Home names itself in its heading in place of its path.
  ##   Document maps page name to its `runs`, each with `codepoints`; page absent wrote nothing.
  var is_mixed = false
  for page in pages:
    var
      bar: seq[int]
      drawn: HashSet[int]
    for message in @TITLES_PATH & VIEWS.mapIt(it[1]):
      for character in words(message):
        if character != ' ' and ord(character) notin bar: bar.add ord(character)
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

## Draw controls as page draws them, from one table of looks.
##
## `look.LUT_LOOK_BY_CONTROL` holds text and box of each kind, which page's style sheet reads too.
##   Dear ImGui keeps input, focus, lists and text editing, and draws no widget of its own here.
##   Rejected: its own widgets in other colours. Their shapes, paddings and centred figures stay.
##   Cost: each control is told its place, since Dear ImGui's line layout knows no margins.
## Each control says what it is as it is laid out, in words that browser says of page's own.
##   Its words name it, or `said` does where it wears mark; `told` is both its tooltip and what
##       describes it, as `title` is on page.
## Places are pixels of window, from its top left, as page's CSS pixels are.
##   Top of line of text is top of its letters' box, which browser calls same.
## Desktop-only; unreachable from browser build.

{.experimental: "strictFuncs".}

import std/[hashes, math, options]

import ../pga_visualiser/[interaction, look, mesh, picking, typing, wording]
import ./[choosing, glide, gui, speech, texts]
export texts.widthLine



#[ Types and Constants ]#

type
  Press* = object  ## Define what pointer and keyboard do to box this frame.
    is_pressed*, is_held*, is_over*, is_focused*: bool
    is_entered*: bool  ## Tell whether Enter pressed it, which ticks no box in browser.
    is_spaced*: bool  ## Tell whether Space pressed it, which opens no link in browser.
    is_begun*: bool  ## Tell whether pointer pressed it this frame, before it lifts.
    is_under*: bool  ## Tell whether pointer is over it, where `is_over` counts keyboard too.

  Edited* = object  ## Define what became of number in field this frame.
    is_typed*: bool  ## Tell whether reader typed, so number moved with each key.
    is_dragged*: bool  ## Tell whether pointer dragged it.
    is_settled*: bool  ## Tell whether reader left field with other number than it opened with.

  Edge* {.pure.} = enum  ## Define sides of box that wear border.
    Top, Right, Bottom, Left,

  Told = object  ## Define control under pointer that has words, by its box and those words.
    x, y, width, height: float
    words: Hash
    row: cuint  ## Tell it from same control of next row, which can come under pointer by itself.

  Slide* = object  ## Define passage of control between shut and open, over span of every one.
    ##   Page's transitions run over same span and curve.
    is_open*: bool
    said: float  ## Hold clock reading that it turned at.
    share_from: float  ## Hold how far open it stood then, so turning back starts there.

const
  LANGUAGE_WINDOW* = LANGUAGE_DEFAULT
    ## Name language window shows: default, while table holds one (Article XIII.7).
  SECONDS_SLIDE = float(ANIMATION_MILLISECONDS) / 1000.0
    ## Take this long from shut to open, as page's `--anim` does.
  SIDES_ALL* = {Edge.Top .. Edge.Left}
  WIDTH_MARK* = 14.0  ## Give triangle that folds column this wide.
  HEIGHT_MARK* = 16.0  ## Give it line this tall, so it turns about whole pixel.
  WIDTH_TIP = 338.0  ## Bound box of tooltip, as style sheet does.
  SIDE_TICK* = 15.0  ## Draw ticked box this wide and tall.
  OFFSET_RING_FIELD = -1.0  ## Draw ring of field on its own edge, as style sheet does.
  BYTES_TIP_MOST = 1024  ## Bound words of one tooltip, whose longest says what memory holds.
  LUT_ID_BY_WORDING = block:
    ## Hold name that Dear ImGui knows control by, one for each entry of catalogue.
    ##   Rejected: words themselves, since heading and button of `apply` say same one.
    var lut: array[Wording, string]
    for key in Wording: lut[key] = "##" & $ord(key)
    # Keep name of button whose word turns, so keyboard stays on it, and Tab goes on from it.
    for (word, turned) in [
      (NameRowEdit, NameRowCommit), (NameRowHide, NameRowShow), (NamePickHide, NamePickShow),
    ]:
      lut[turned] = lut[word]
    lut


func words*(key: Wording): cstring {.inline.} = wordingText(LANGUAGE_WINDOW, key)
  ## Read words of `key` in language window shows.
  ##   One place names that language for every control, since each control reads through here.


func toId*(key: Wording): cstring = cstring(LUT_ID_BY_WORDING[key])
  ## Name control by entry of catalogue that names it.


func share*(slide: Slide, now: float): float =
  ## Measure how far open control stands, from 0 to 1.
  ##   Passage that turned back takes only its share of span, as transitions of browsers do.
  let
    target = float(ord(slide.is_open))
    way = target - slide.share_from
  if way == 0.0: return target
  let along = clamp((now - slide.said) / (SECONDS_SLIDE * abs(way)), 0.0, 1.0)
  slide.share_from + way * easeOutCubic(along)


func isTurning*(slide: Slide, now: float): bool = slide.share(now) != float(ord(slide.is_open))
  ## Report whether control is still on its way.


func turn*(slide: var Slide; is_open: bool; now: float) =
  ## Set control on its way to open or shut, from where it stands.
  if slide.is_open == is_open: return
  slide.share_from = slide.share(now)
  slide.is_open = is_open
  slide.said = now


func initSlide*(is_open: bool): Slide =
  ## Construct control that stands open or shut, on its way to nowhere.
  Slide(is_open: is_open, share_from: float(ord(is_open)))



#[ Text ]#

proc writeAt*(
  control: Control; x, top: float; text: cstring; ink: Rgba; alpha = 1.0; count = -1; first = 0
) =
  ## Write one line with its letters' box at `x` and `top`, in colour given.
  ##   `first` counts bytes of its text before it, where that runs over several lines.
  let look = LUT_LOOK_BY_CONTROL[control]
  control.tellLine(x, top, text, count, first)
  gui.lineWrite(
    look.face,
    cfloat(look.size),
    cfloat(look.spaced),
    look.is_upper,
    cfloat(x),
    cfloat(top + look.ascent),
    ink.channels,
    cfloat(alpha),
    text,
    cint(count),
  )
  if isHeard():
    sayText(x, top, control.widthLine(text, count), look.height, text, count)


proc writeAt*(
  control: Control; x, top: float; text: cstring; alpha = 1.0; count = -1; first = 0
) =
  ## Write one line in colour of its kind.
  control.writeAt(
    x, top, text, LUT_RGBA_BY_TONE[LUT_LOOK_BY_CONTROL[control].ink], alpha, count, first
  )


proc writeEndingAt*(control: Control; x_end, top: float; text: cstring; ink: Rgba) =
  ## Write one line that ends at `x_end`, as figure of row does.
  control.writeAt(x_end - control.widthLine(text), top, text, ink)


proc writeCut*(control: Control; x, top, width: float; text: cstring; ink: Rgba) =
  ## Write one line, cut short where it is wider than this, with mark that says so.
  let look = LUT_LOOK_BY_CONTROL[control]
  if control.widthLine(text) <= width:
    control.writeAt(x, top, text, ink)
    return
  # Drop letter after letter until rest and mark fit; name holds forty at most.
  let width_kept = width - control.widthLine("…")
  var count = 0
  while text[count] != '\0':
    var after = count + 1
    while (uint8(text[after]) and 0xc0'u8) == 0x80'u8: inc after
    if control.widthLine(text, after) > width_kept: break
    count = after
  control.tellLine(x, top, text, text.len, count_shown = count)
  hideTexts(true):
    control.writeAt(x, top, text, ink, count = count)
    control.writeAt(x + control.widthLine(text, count) - look.spaced, top, "…", ink)


proc writeAround(
  control: Control; x, top: float; text: cstring; colour: Rgba; reach: float; is_soft: bool
) =
  ## Write what stands around letters of one line.
  let look = LUT_LOOK_BY_CONTROL[control]
  gui.lineAround(
    look.face, cfloat(look.size), cfloat(look.spaced), look.is_upper, cfloat(x),
    cfloat(top + look.ascent), colour.channels, text, cfloat(reach), is_soft,
  )


proc writeHaloed*(
  control: Control; x, top: float; text: cstring; ink, halo: Rgba; reach: float; alpha = 1.0
) =
  ## Write one line over halo that reaches so far around each letter, as stroke of page does.
  control.writeAround(x, top, text, halo, reach, is_soft = false)
  control.writeAt(x, top, text, ink, alpha)


proc writeShadowed*(control: Control; x, top: float; text: cstring; shadow, ink: Rgba) =
  ## Write one line over shadow that hangs one pixel under it, two pixels soft, as page's does.
  control.writeAround(x, top + 1.0, text, shadow, 1.0, is_soft = true)
  control.writeAt(x, top, text, ink)


proc writeShadowed*(control: Control; x, top: float; text: cstring; shadow: Rgba) =
  ## Write one line so in colour of its kind.
  control.writeShadowed(x, top, text, shadow, LUT_RGBA_BY_TONE[LUT_LOOK_BY_CONTROL[control].ink])


iterator lines*(
  control: Control; text: cstring; width: float; tail = 0.0
): tuple[first, count: int] =
  ## Yield each line that text breaks into at this width, as first byte and count of bytes.
  ##   `tail` is width of what stands glued to last word, which takes that word along to next line.
  let look = LUT_LOOK_BY_CONTROL[control]
  var first = 0
  while text[first] != '\0':
    var next: cint
    let count = gui.lineFit(
      look.face, cfloat(look.size), cfloat(look.spaced), look.is_upper,
      cast[cstring](addr text[first]), cfloat(width), addr next,
    )
    let is_last = text[first+int(next)] == '\0'
    var at = int(count) - 1
    if tail > 0.0 and is_last and
        control.widthLine(cast[cstring](addr text[first]), int(count)) + tail > width:
      while at > 0 and text[first+at] != ' ' and
          not gui.breaksAt(cast[cstring](addr text[first]), cint(at)): dec at
    else: at = 0
    if at > 0:
      yield (first, at)
      first += at
      if text[first] == ' ': inc first
      continue
    yield (first, int(count))
    if next <= 0: break
    first += int(next)


proc countLines*(control: Control; text: cstring; width: float; tail = 0.0): int =
  ## Count lines that text takes at this width, with `tail` glued to its last word.
  for _ in control.lines(text, width, tail): inc result


proc writeLines*(
  control: Control; x, top, width: float; text: cstring; ink: Rgba; alpha = 1.0; tail = 0.0;
  slid = 0.0;
): int {.discardable.} =
  ## Write text over as many lines as it takes at this width; report their count.
  ##   First line box opens at `top`; its letters stand in middle of it, as in browser.
  ##   `slid` moves whole text down by what browser slides its box by. Each line goes to whole
  ##       pixels inside that box first, and so to other ones than where it would stand by itself.
  let look = LUT_LOOK_BY_CONTROL[control]
  var count_lines = 0
  sayLines(x, top, width, look.heightLine, text):
    for first, count in control.lines(text, width, tail):
      let y = top + float(count_lines) * look.heightLine + look.leading
      if tail > 0.0 and text[first+count] == '\0': joinLine()
      control.writeAt(
        x,
        if slid > 0.0: slid + roundScreen(y + look.ascent) - look.ascent else: y,
        cast[cstring](addr text[first]),
        ink,
        alpha,
        count,
        first,
      )
      inc count_lines
  count_lines


proc writeLines*(
  control: Control; x, top, width: float; text: cstring; alpha = 1.0; tail = 0.0
): int {.discardable.} =
  ## Write text over as many lines as it takes, in colour of its kind; report their count.
  control.writeLines(
    x, top, width, text, LUT_RGBA_BY_TONE[LUT_LOOK_BY_CONTROL[control].ink], alpha, tail
  )



#[ Boxes ]#

func bits(sides: set[Edge]): cint =
  ## Write sides as bits, which shim takes.
  for side in sides: result = result or cint(1 shl ord(side))


proc drawBox*(
  x, y, width, height, radius: float; fill, border: Rgba; sides = SIDES_ALL; alpha = 1.0
) =
  ## Draw box in two colours, its border inside it.
  gui.plate(
    cfloat(x), cfloat(y), cfloat(width), cfloat(height), cfloat(radius), fill.channels,
    border.channels, sides.bits, cfloat(alpha),
  )


proc drawBox*(
  x, y, width, height, radius: float; fill, border: Tone; sides = SIDES_ALL; alpha = 1.0
) =
  ## Draw box in two tones.
  drawBox(
    x, y, width, height, radius, LUT_RGBA_BY_TONE[fill], LUT_RGBA_BY_TONE[border], sides, alpha
  )


proc drawBox*(control: Control; x, y, width, height: float; sides = SIDES_ALL; alpha = 1.0) =
  ## Draw box of control.
  let look = LUT_LOOK_BY_CONTROL[control]
  drawBox(x, y, width, height, look.radius, look.fill, look.border, sides, alpha)


proc drawRule*(x, y, width: float) =
  ## Draw rule of one pixel that parts what stands above from what stands below.
  drawBox(x, y, width, border(), 0.0, Tone.None, Tone.Border, {Edge.Top})


proc drawFill*(x, y, width, height: float; colour: Rgba; radius = 0.0) =
  ## Fill box in colour that no tone names, as circle of object's own.
  drawBox(x, y, width, height, radius, colour, LUT_RGBA_BY_TONE[Tone.None], {})


proc drawMenu*(control: Control; x, y, width, height: float) =
  ## Draw box of menu that stands over scene, and its shadow.
  gui.shade(
    cfloat(x), cfloat(y), cfloat(width), cfloat(height),
    cfloat(LUT_LOOK_BY_CONTROL[control].radius), 8.0, 24.0, 0.4,
  )
  control.drawBox(x, y, width, height)


proc drawMark*(
  control: Control; x, baseline, left, top, turn: float; ink: Rgba; down = 0.5 * HEIGHT_MARK
) =
  ## Draw triangle that says whether what stands under it is open, from `x` on `baseline`.
  ##   Turned about middle of its column, `down` from `top` of its box, whose corner is at `left`.
  ##   Browser moves box that it turns to whole pixels of screen, and leaves other one be.
  let
    look = LUT_LOOK_BY_CONTROL[control]
    (right, under) =
      if turn > 0.0: (roundScreen(left) - left, roundScreen(top) - top) else: (0.0, 0.0)
  gui.mark(
    look.face, cfloat(look.size), cfloat(x + right), cfloat(baseline + under),
    cfloat(left + right + 0.5 * WIDTH_MARK), cfloat(top + under + down), cfloat(turn),
    ink.channels, 1.0,
  )



#[ Input ]#

var
  # Mutable, since control asks for its words while it is laid out, and they stand over all others.
  TIP_SOUGHT, TIP_SHOWN: array[BYTES_TIP_MOST, char]
    ## Hold words that this frame asks for beside pointer, and those that last one showed.
  TIP_OVER, TIP_OVER_LAST: Option[Told]  ## Hold what pointer is over, in this frame and last one.
  IS_TIP_HUSHED = false  ## Tell whether press or key took words away, until pointer leaves.

proc press*(
  id: cstring; x, y, width, height: float; radius = 0.0; is_hand = true; is_stop = true;
  offset = 2.0; is_cut = true;
): Press =
  ## Take pointer and keyboard over box; draws nothing but ring where keyboard stands on it.
  ##   Tab passes it by unless `is_stop`: page has no button there, or one that is disabled.
  ##   Ring stands `offset` clear of box, and on edge of field.
  ##   Pointer misses box outside round corners, unless `is_cut` leaves those to ring alone.
  let bits = gui.pressOf(
    id, cfloat(x), cfloat(y), cfloat(width), cfloat(height), cfloat(radius), cfloat(offset),
    is_hand, is_stop, is_cut,
  )
  Press(
    is_pressed: (bits and 1) != 0,
    is_held: (bits and 2) != 0,
    is_over: (bits and 4) != 0,
    is_focused: (bits and 8) != 0,
    is_entered: (bits and 16) != 0,
    is_spaced: (bits and 32) != 0,
    is_begun: (bits and 64) != 0,
    is_under: (bits and 128) != 0,
  )


func isSame(a, b: Told): bool =
  ## Tell whether these are one control, whose box can move with its word, as `hide` does.
  a.words == b.words and a.row == b.row and a.x < b.x + b.width and b.x < a.x + a.width and
    a.y < b.y + b.height and b.y < a.y + a.height


proc tip*(x, y, width, height: float; text: cstring; radius = 0.0) =
  ## Ask for words beside pointer where it rests over box; `drawTip` shows last ones asked for.
  ##   None show after press or key until pointer has left control, as on page (`tooltip.ts`).
  if text[0] == '\0' or
      not gui.isOver(cfloat(x), cfloat(y), cfloat(width), cfloat(height), cfloat(radius)): return
  TIP_OVER = some(
    Told(x: x, y: y, width: width, height: height, words: hash(text), row: gui.idHere())
  )
  TIP_SOUGHT[0] = '\0'  # Control laid out last lies over others, as cross of search over its field.
  if IS_TIP_HUSHED and TIP_OVER_LAST.isSome and TIP_OVER.get.isSame(TIP_OVER_LAST.get): return
  if not gui.isRested(cfloat(x), cfloat(y), cfloat(width), cfloat(height), cfloat(radius)): return
  # Copy words, since caller composes some in storage that ends with its own frame.
  var count = 0
  while count < TIP_SOUGHT.high and text[count] != '\0':
    TIP_SOUGHT[count] = text[count]
    inc count
  TIP_SOUGHT[count] = '\0'


proc tipShown*(): cstring = cast[cstring](addr TIP_SHOWN[0])
  ## Report words that last frame showed, empty where it showed none, for scripted run.


proc hushTip*() = IS_TIP_HUSHED = true
  ## Take words away from pointer, as press and key do, until it leaves their control.


proc drawTip*() =
  ## Show words that this frame asked for, over all else; call once every control is laid out.
  let is_over_same =
    TIP_OVER.isSome and TIP_OVER_LAST.isSome and TIP_OVER.get.isSame(TIP_OVER_LAST.get)
  # Open list covers its field, and pointer has not left that.
  if not gui.isListMet():
    if not is_over_same: IS_TIP_HUSHED = false
    TIP_OVER_LAST = TIP_OVER
  TIP_OVER = none(Told)
  TIP_SHOWN = TIP_SOUGHT
  TIP_SOUGHT[0] = '\0'
  if TIP_SHOWN[0] == '\0': return
  let
    look = LUT_LOOK_BY_CONTROL[Control.Tip]
    text = tipShown()
    width_around = 2.0 * look.pad_x + 2.0 * border()
    width_most =
      min(WIDTH_TIP, float(gui.viewportWidth()) - 2.0 * PIXELS_MARGIN_MENU_SELECTION) -
        width_around
    count = Control.Tip.countLines(text, width_most)
    # Box around broken text is as wide as text may be, as browser's is.
    width_text = if count == 1: Control.Tip.widthLine(text) else: width_most
    width = width_text + width_around
    height = float(count) * look.heightLine + 2.0 * look.pad_y + 2.0 * border()
    corner = pointTipBeside(
      # Browser tells place of mouse in whole pixels of layout.
      ScreenPosition(x: floor(gui.pointerX()), y: floor(gui.pointerY())),
      gui.viewportWidth(), gui.viewportHeight(), width, height,
    )
  # Draw box where it falls, since browser slides it there without moving it to whole pixels.
  gui.drawOn(Layer.Above)
  gui.plateFree(
    cfloat(corner.x), cfloat(corner.y), cfloat(roundScreen(width)), cfloat(roundScreen(height)),
    cfloat(look.radius), LUT_RGBA_BY_TONE[look.fill].channels,
    LUT_RGBA_BY_TONE[look.border].channels, 1.0,
  )
  Spoken.Tooltip.say(corner.x, corner.y, roundScreen(width), roundScreen(height), text)
  Control.Tip.writeLines(
    corner.x + border() + look.pad_x, border() + look.pad_y, width_text, text,
    LUT_RGBA_BY_TONE[look.ink], slid = corner.y,
  )
  gui.drawOn(Layer.Sheet)


proc widthAct*(control: Control; label: cstring): float =
  ## Measure button that holds these words, its border included.
  control.widthLine(label) + 2.0 * LUT_LOOK_BY_CONTROL[control].pad_x + 2.0 * border()


proc act*(
  control: Control; id: cstring; x, y: float; label: cstring; width = 0.0; drop = 0.0;
  is_enabled = true; is_centred = false; told = cstring""; said = cstring"";
  turned = none(Turned);
): bool =
  ## Draw button with these words in its middle; report whether it was pressed.
  ##   Width of zero takes one that words and padding ask for.
  ##   `drop` is more height than they ask for: room under letters, as font face of cross wants,
  ##       or half of it on either side where `is_centred`.
  # Name controls that style sheet darkens while they are held.
  const controls_held = {Control.Act, Control.ActFirst, Control.ActRow}
  let
    look = LUT_LOOK_BY_CONTROL[control]
    across = if width > 0.0: width else: control.widthAct(label)
    tall = look.heightBox + drop
    weight = if is_enabled: 1.0 else: ALPHA_DISABLED
    state = press(
      id, x, y, across, tall, look.radius, is_enabled and control in controls_held, is_enabled
    )
  drawBox(
    x, y, across, tall, look.radius,
    if is_enabled and state.is_held and control in controls_held: Tone.SurfaceHeld else: look.fill,
    look.border,
    alpha = weight,
  )
  tip(x, y, across, tall, told, look.radius)
  Spoken.Button.say(
    x, y, across, tall, if said[0] == '\0': label else: said, told, turned = turned,
    is_enabled = is_enabled,
  )
  let is_cross = drop > 0.0 and not is_centred
  control.writeAt(
    # Middle of box may fall between two units of browser.
    floor(unitsLayout() * (x + 0.5 * (across - control.widthLine(label))) + 0.01) / unitsLayout(),
    y + border() + look.pad_y + look.leading + (if is_centred: 0.5 * drop else: 0.0) +
        (if is_cross: look.ascentCross - look.ascent else: 0.0),
    label,
    LUT_RGBA_BY_TONE[look.ink],
    weight,
  )
  is_enabled and state.is_pressed


proc act*(
  control: Control; key: Wording; x, y: float; width = 0.0; drop = 0.0; is_enabled = true;
  is_centred = false; told = cstring""; said = cstring""; turned = none(Turned);
): bool =
  ## Draw button with words that catalogue holds for it.
  control.act(
    key.toId, x, y, words(key), width, drop, is_enabled, is_centred, told, said, turned
  )


proc switch*(
  key: Wording; x, y: float; is_on: bool; width = 0.0; is_small = false; told = cstring"";
  said = cstring"";
): bool =
  ## Draw switch that shows whether it is on; report whether it was pressed.
  let control =
    if is_small: (if is_on: Control.SwitchSmallOn else: Control.SwitchSmall)
    else: (if is_on: Control.SwitchOn else: Control.Switch)
  control.act(
    key, x, y, width, told = told, said = said, turned = some((State.Pressed, is_on))
  )


proc tick*(
  id: cstring; x, y: float; is_on: bool; is_enabled = true; told = cstring"";
  said = cstring"";
): bool =
  ## Draw box that is ticked or not; report whether it was pressed.
  let state = press(id, x, y, SIDE_TICK, SIDE_TICK, is_hand = false, is_stop = is_enabled)
  gui.tick(
    cfloat(x), cfloat(y), SIDE_TICK, is_on, is_enabled, state.is_under, state.is_held
  )
  tip(x, y, SIDE_TICK, SIDE_TICK, told)
  Spoken.CheckBox.say(
    x, y, SIDE_TICK, SIDE_TICK, said, told, turned = some((State.Checked, is_on)),
    is_enabled = is_enabled,
  )
  is_enabled and state.is_pressed and not state.is_entered



#[ Fields ]#

proc editText*(
  control: Control; id: cstring; x, y, width: float; buffer: var openArray[char]; said: cstring;
  hint = cstring""; room = 0.0; told = cstring"";
): bool {.discardable.} =
  ## Draw field that text is typed into; report whether it changed.
  ##   Text keeps clear of `room` at its right end, where button inside field stands.
  let look = LUT_LOOK_BY_CONTROL[control]
  control.drawBox(x, y, width, look.heightBox)
  tip(x, y, width, look.heightBox, told, look.radius)
  result = gui.fieldText(
    id, cfloat(x), cfloat(y), cfloat(width), cfloat(look.heightBox), look.face,
    cfloat(look.size), cfloat(look.pad_x), cfloat(look.pad_y), cfloat(look.radius),
    LUT_RGBA_BY_TONE[look.ink].channels, hint, cast[cstring](addr buffer[0]), cint(buffer.len),
    cfloat(room),
  )
  let spoken = if hint[0] == '\0': Spoken.FieldText else: Spoken.FieldSearch
  spoken.say(x, y, width, look.heightBox, said, told, cast[cstring](addr buffer[0]))


proc numberStepped(number, step: cdouble, is_up: cint): cdouble {.
  cdecl, exportc: "numberStepped"
.} = cdouble(number.stepped(step, is_up != 0))
  ## Give shim rule that arrow key moves number by.

proc isTextStanding(said, number: cdouble): cint {.cdecl, exportc: "isTextStanding".} =
  ## Give shim rule that field keeps typed text by.
  cint(said.isStanding(number))

proc isLetterTaken(text: cstring; length, start, finish, letter: cint): cint {.
  cdecl, exportc: "isLetterTaken"
.} =
  ## Give shim rule that number field takes letter by, between ends of what is marked in `text`.
  var (left, right) = ("", "")
  for i in 0..<start: left.add text[i]
  for i in finish..<length: right.add text[i]
  cint(isLetterTaken(left, right, char(letter)))


var STEPS_FIELDS = Steps()
  ## Hold what was typed into fields, for undo; mutable, since each key adds to it.
  ##   Global, as fields that shim lays out are: undo in one can give keyboard to another.

const IS_WINDOWS = defined(windows)  ## Tell whether words end as browser ends them on Windows.

template toLetters(text: cstring): untyped = text.toOpenArray(0, text.len - 1)
  ## Read text of shim in place.

proc typedJoin(text: cstring) {.cdecl, exportc: "typedJoin".} =
  ## Join lines of text that field is about to take; see `typing.joinLines`.
  if text.len == 0: return
  let letters = cast[ptr UncheckedArray[char]](text)
  letters[letters.toOpenArray(0, text.len - 1).joinLines] = '\0'

proc typedNote(
  field: uint32; before: cstring; start_before, caret_before: cint; text: cstring;
  start, caret, edit: cint;
) {.cdecl, exportc: "typedNote".} =
  ## Keep one change of text for undo; see `typing.note`.
  STEPS_FIELDS.note(
    field, before.toLetters.toTyped(start_before, caret_before),
    text.toLetters.toTyped(start, caret), Edit(edit),
  )

proc typedClose() {.cdecl, exportc: "typedClose".} = STEPS_FIELDS.close()
  ## Give shim end of run of letters.

proc typedMeet(field: uint32, text: cstring) {.cdecl, exportc: "typedMeet".} =
  ## Forget steps of field that program wrote to since.
  ##   Cost: while steps are kept, each field laid out reads 100 of them each frame at most.
  if STEPS_FIELDS.isHolding: STEPS_FIELDS.meet(field, text.toLetters)

proc typedSift() {.cdecl, exportc: "typedSift".} =
  ## Forget steps of each field that is laid out no longer, as those of form that was shut.
  if not STEPS_FIELDS.isHolding: return
  for field in STEPS_FIELDS.fields:
    if not gui.isFieldLaid(field):
      STEPS_FIELDS.drop(field)
      return  # One for each frame, since walk stands on what this drops from.

proc give(typed: Typed; text: cstring; start, caret: var cint) =
  ## Write text of field and its marks where shim keeps them; it holds as many bytes.
  copyMem(text, unsafeAddr typed.text[0], typed.len + 1)
  (start, caret) = (cint(typed.start), cint(typed.caret))

proc typedStrike(
  field: uint32; text: cstring; start, caret: var cint; stroke, is_marking: cint
): cint {.cdecl, exportc: "typedStrike".} =
  ## Answer key of field, keeping what it erases for undo; tell whether it changed text.
  let
    before = text.toLetters.toTyped(start, caret)
    after = before.struck(Stroke(stroke), is_marking != 0, IS_WINDOWS)
    edit = Stroke(stroke).toEdit
    is_changed = after.text != before.text
  if is_changed: STEPS_FIELDS.note(field, before, after, edit.get)
  elif edit.isNone: STEPS_FIELDS.close()
  after.give(text, start, caret)
  cint(is_changed)

proc typedStep(
  is_back: cint; field: var uint32; text: cstring; start, caret: var cint
): cint {.cdecl, exportc: "typedStep".} =
  ## Undo one step of typed text, or redo it; tell whether there was one.
  let step = if is_back != 0: STEPS_FIELDS.stepBack else: STEPS_FIELDS.stepOn
  if step.isNone: return 0
  field = step.get[0]
  step.get[1].give(text, start, caret)
  1

var
  CHOOSING = Choosing()
    ## Hold list that stands open; mutable, since keys and pointer move what is lit.
    ##   Global, as glide is: no more than one list stands open at time.
  LETTERS_LIST = Letters()
    ## Hold letters that find entry; mutable, since each one joins those before it.

proc listOpen(index, is_pointed: cint) {.cdecl, exportc: "listOpen".} =
  ## Take from shim that list opened.
  CHOOSING = initChoosing(int(index), is_pointed != 0)
proc listLit(): cint {.cdecl, exportc: "listLit".} = cint(CHOOSING.lit)
  ## Give shim entry that is lit.
proc listShown(): cint {.cdecl, exportc: "listShown".} = cint(CHOOSING.shown)
  ## Give shim entry that field shows.
proc listMove(index: cint) {.cdecl, exportc: "listMove".} = CHOOSING.moveTo(int(index))
  ## Move what is lit to entry that key reached.
proc listPoint(over, is_moved, is_pressed: cint) {.cdecl, exportc: "listPoint".} =
  ## Take from shim entry that pointer stands on, or -1.
  CHOOSING.point(
    if over < 0: none(int) else: some(int(over)), is_moved = is_moved != 0,
    is_pressed = is_pressed != 0,
  )
proc isListLeaving(index, taken: cint): cint {.cdecl, exportc: "isListLeaving".} =
  ## Tell shim whether field lets go of keyboard as its list shuts.
  cint(CHOOSING.isLettingGo(int(index), int(taken)))
proc listPlace(
  top, foot, entries, row, edges, screen: cfloat; top_list, height: var cfloat
) {.cdecl, exportc: "listPlace".} =
  ## Give shim place of list.
  let placed = place(
    float(top), float(foot), float(entries), float(row), float(edges), float(screen)
  )
  (top_list, height) = (cfloat(placed.top), cfloat(placed.height))
proc choiceStep(index, count, step, is_open: cint): cint {.cdecl, exportc: "choiceStep".} =
  ## Move choice for shim by key, named by its place in `Step`.
  cint(step(int(index), int(count), Step(step), is_open != 0))
proc choiceFind(
  letter: cint; now: cdouble; index: cint; entries: ptr UncheckedArray[cstring]; count: cint
): cint {.cdecl, exportc: "choiceFind".} =
  ## Move choice for shim to entry that typed letters name.
  cint(
    LETTERS_LIST.find(char(letter), float(now), int(index), entries.toOpenArray(0, count - 1))
  )

var GLIDING = Glide()
  ## Hold glide of part that scrolls; mutable, since each frame brings it on.
  ##   Global, as parts that shim lays out are: wheel and keys of any of them start it.

proc isGliding(): cint {.cdecl, exportc: "isGliding".} = cint(GLIDING.isGliding)
  ## Tell shim whether part moves.
proc glideAsk(aim: cfloat, is_key: cint) {.cdecl, exportc: "glideAsk".} =
  ## Send part to place from next frame on.
  GLIDING.ask(float(aim), if is_key != 0: Mover.Key else: Mover.Wheel)
proc glideGoal(): cfloat {.cdecl, exportc: "glideGoal".} = cfloat(GLIDING.goal)
  ## Give shim place that it goes to.
proc glideRest(top: cfloat) {.cdecl, exportc: "glideRest".} = GLIDING.rest(float(top))
  ## Stand part still.
proc glideShift(by: cfloat) {.cdecl, exportc: "glideShift".} = GLIDING.shift(float(by))
  ## Move whole glide, as rows above what shows grew.
proc glideStep(seconds: cfloat): cfloat {.cdecl, exportc: "glideStep".} =
  ## Bring it on by one frame, and give shim where it stands.
  cfloat(GLIDING.step(float(seconds)))
when defined(windows):
  proc systemParametersInfo(
    action, parameter: cuint; value: ptr cuint; flags: cuint
  ): cint {.header: "<windows.h>", importc: "SystemParametersInfoW".}
    ## Ask Windows for setting of person.

proc linesTurn*(): Option[int] =
  ## Read how many lines person told system to scroll for one notch of wheel.
  ##   Windows alone has such setting, and browser asks for it at each event of wheel.
  when defined(windows):
    const action = 0x0068'u32  # `SPI_GETWHEELSCROLLLINES`.
    var lines = cuint(3)
    discard systemParametersInfo(action, 0, addr lines, 0)
    some(int(lines))
  else: none(int)

proc pixelsTurn(height: cfloat): cfloat {.cdecl, exportc: "pixelsTurn".} =
  ## Give shim way of one turn of wheel, over part of this height.
  cfloat(linesTurn().pixelsTurn(float(height)))

var RUN_TURN = TurnRun()
  ## Hold run of wheel, for its next turn; mutable, since each turn adds to it.
  ##   Global, as glide is: shim hears wheel, whichever part it stands over.

proc isTurnOfPanel(
  now: cdouble; x, y: cfloat; modifiers, is_field: cint
): cint {.cdecl, exportc: "isTurnOfPanel".} =
  ## Tell shim whether turn of wheel moves panel, and not number of field under pointer.
  cint(RUN_TURN.isOfPanel(float(now), float(x), float(y), int(modifiers), is_field != 0))

proc notchesTurn*(): float =
  ## Say how many notches of zoom one turn of wheel counts.
  ##   Page counts pixels that browser gives it, and whole page as one notch.
  let lines = linesTurn()
  if lines == some(LINES_PAGE): 1.0 else: lines.pixelsTurn(0.0) / PIXELS_NOTCH


proc typedPiece(
  text: cstring; place, is_pressed: cint; first, last: var cint
) {.cdecl, exportc: "typedPiece".} =
  ## Give shim word under pointer; on Windows, press takes blanks behind it too.
  let (start, finish) = text.toLetters.pieceAround(place, IS_WINDOWS and is_pressed != 0)
  (first, last) = (cint(start), cint(finish))


proc editNumber*(
  control: Control; id: cstring; x, y, width: float; value: var float; step: float;
  said: cstring; told = cstring"";
): Edited =
  ## Draw field that number is typed into or dragged along; report what became of it.
  ##   Arrow keys move it by `step`, and drag by one step for each `PIXELS_STEP_DRAG`.
  let look = LUT_LOOK_BY_CONTROL[control]
  control.drawBox(x, y, width, look.heightBox)
  let bits = gui.fieldNumber(
    id, cfloat(x), cfloat(y), cfloat(width), cfloat(look.heightBox), look.face,
    cfloat(look.size), cfloat(look.pad_x), cfloat(look.pad_y), cfloat(look.radius),
    LUT_RGBA_BY_TONE[look.ink].channels, addr value, step, step / PIXELS_STEP_DRAG,
    PIXELS_DRAG_LEAST,
  )
  tip(x, y, width, look.heightBox, told, look.radius)
  Spoken.FieldNumber.say(
    x, y, width, look.heightBox, said, told, gui.numberShown(), number = some((value, step))
  )
  Edited(
    is_typed: (bits and 1) != 0,
    is_dragged: (bits and 2) != 0,
    is_settled: (bits and 4) != 0,
  )


proc choose*(
  control: Control; id: cstring; x, y, width: float; index: var cint; entries: openArray[cstring];
  said: cstring; is_forced = false; told = cstring""; names: openArray[cstring] = [];
): bool {.discardable.} =
  ## Draw field that shows one of `entries` and opens list of them; report whether it changed.
  ##   `names` are what is said of entries, where their symbols say nothing aloud.
  let look = LUT_LOOK_BY_CONTROL[control]
  control.drawBox(x, y, width, look.heightBox)
  let state = press(  # Ring covers border of its field, so it is drawn after it.
    id, x, y, width, look.heightBox, look.radius, is_hand = false, offset = OFFSET_RING_FIELD
  )
  if entries.len == 0: return
  index = clamp(index, 0, cint(entries.len - 1))
  tip(x, y, width, look.heightBox, told, look.radius)
  let
    is_begun = state.is_begun and not gui.isTouched()  # Finger opens list as it lifts.
    taken = gui.choose(
      id, cfloat(x), cfloat(y), cfloat(width), cfloat(look.heightBox),
      state.is_pressed or is_begun or is_forced, is_begun, look.face, cfloat(look.size),
      cfloat(look.pad_x), LUT_RGBA_BY_TONE[look.ink].channels,
      LUT_RGBA_BY_TONE[look.fill].channels, LUT_RGBA_BY_TONE[Tone.Border].channels, index,
      addr entries[0], cint(entries.len),
    )
  let is_open = gui.isListOpen(id)
  if is_open:  # Field keeps its ring under list, as in browser.
    gui.ringField(
      cfloat(x), cfloat(y), cfloat(width), cfloat(look.heightBox), cfloat(look.radius),
      cfloat(OFFSET_RING_FIELD),
    )
  template nameSaid(at: int): cstring = (if names.len > 0: names[at] else: entries[at])
    ## Name entry as ear hears it.
  # Keys move what field shows, and choice waits until list shuts. Ear hears name of choice where
  #   entries have names, and else what field shows: so does browser.
  let
    index_shown = gui.choiceShown(id)
    shown = if index_shown in 0..<entries.len: index_shown else: index
  Spoken.ComboBox.say(
    x, y, width, look.heightBox, said, told, nameSaid(if names.len > 0: index else: shown),
    some((State.Expanded, is_open)),
  )
  control.writeAt(x + border() + look.pad_x, y + border() + look.pad_y, entries[shown])
  if not is_open:
    # Say entry that shows, since reader takes value of shut list from it.
    Spoken.Entry.say(
      x, y, width, look.heightBox, nameSaid(index), turned = some((State.Selected, true))
    )
  elif isHeard():
    for at in 0..<entries.len:
      var box: array[4, cfloat]
      let id_entry = gui.choiceLaid(cint(at), box)
      if id_entry == 0: break
      Spoken.Entry.say(
        float(box[0]), float(box[1]), float(box[2]), float(box[3]), nameSaid(at),
        turned = some((State.Selected, at == int(index))), id_entry = id_entry,
      )
  if taken < 0 or taken == index: return
  index = taken
  true

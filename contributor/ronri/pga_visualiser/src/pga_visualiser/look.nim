## Define look of each control in window, as style sheet of page has it (`pages/shell.html`).
##
## Page and window are one product on two front ends, so each control looks same on both.
##   Window draws each control from this table, through `src/desktop/controls.nim`.
##   Its places stand in `src/desktop/panel.nim`, since browser flows its boxes and window takes
##       coordinates.
## Drive holds both equal: it reads place, size and colour of each text and box off both front ends,
##     in one state after another (`tools/alike.nim`).
##   Rejected: style sheet that takes its declarations from here. Driver that builds page compiles
##       no code of this project, and drive must hold places anyway.
##   Cost: change of look is written in two files, and drive names what second one lacks.
##
##   |--------------|--------------------------------------|-----------------------------|
##   | Name here    | Meaning                              | Style sheet                 |
##   |--------------|--------------------------------------|-----------------------------|
##   | `Face`       | role whose font face sets text       | `font-family`, `font-weight`|
##   | `Tone`       | colour by what it is for             | custom property, as `--ink` |
##   | `Look`       | text and box of one kind of control  | rule of its class           |
##   | `Control`    | kind of control                      | class                       |

{.experimental: "strictFuncs".}

import std/math

import ./mesh



#[ Types ]#

type
  Face* {.pure, size: sizeof(cint).} = enum  ## Define role whose font face sets text.
    ##   Ordinal is what `gui_shim.cpp` reads, so order here is order there.
    Interface,  ## Mark every text that no other role takes.
    Strong,  ## Mark name of object, and words of button.
    Title,  ## Mark name of application, and each heading.
    Mono,  ## Mark notation, figures, fields and messages.

  Tone* {.pure.} = enum  ## Define colour by what it is for.
    None,  ## Mark no colour, so scene or surface under it shows.
    Surface,  ## Mark ground of panel, which scene shows through.
    SurfaceSolid,  ## Mark ground of button, field and menu.
    SurfaceRaised,  ## Mark ground of button that stands on menu.
    SurfaceHeld,  ## Mark ground of button that pointer holds down.
    Border,
    Body,  ## Mark text that is read first.
    Muted,
    Faint,
    Accent,  ## Mark what is on, open or in focus.
    AccentBody,  ## Mark text that stands on accent, or beside it.
    AccentWash,  ## Mark ground of switch that is on.
    AccentAct,  ## Mark ground of one button that leads its section.
    AccentRow,  ## Mark ground of object that is picked.

  Look* = object  ## Define text of control, and box around it.
    face*: Face
    size*: float  ## Set height of letters, in pixels of their em square.
    spacing*: float  ## Set room added after each letter, as share of `size`.
    line*: float  ## Set height of line as multiple of `size`; zero takes height of font face.
    is_upper*: bool  ## Tell whether text is drawn in capitals.
    ink*, fill*, border*: Tone
    pad_x*, pad_y*: float  ## Set room between border and text, in pixels.
    radius*: float  ## Round corners by this much, in pixels, and at most to half circle.

  Control* {.pure.} = enum  ## Define kinds of control, each with look of its own.
    Path,  ## Mark path above name of application, which opens page of repository.
    Brand,  ## Mark name of application, which opens panel.
    Act,  ## Mark button that does one thing once.
    ActFirst,  ## Mark one button that leads its section.
    ActRow,  ## Mark small button in row of object.
    ActPick,  ## Mark button in menu of picks.
    Track,  ## Mark pill that switches stand in.
    Switch,  ## Mark switch that is off.
    SwitchOn,
    SwitchSmall,  ## Mark switch in line of diagnostics.
    SwitchSmallOn,
    MenuTop,  ## Mark menu that holds files and demos.
    MenuTitle,
    MenuPick,  ## Mark menu that stands over picks.
    Wedge,  ## Mark one choice of drag.
    HelpOpen,
    HelpPanel,
    HelpClose,
    HelpTab,
    HelpTabOn,
    HelpNote,
    HelpAction,
    HelpOutcome,
    HelpTouch,  ## Mark word beside action that takes finger.
    Message,
    Tip,  ## Mark words that stand beside pointer while it rests on control.
    Ruler,  ## Mark words under scale bar.
    Drawer,
    Heading,
    HeadingMark,  ## Mark triangle that says whether section is open.
    HeadingCount,
    FieldName,
    Field,
    FieldClear,  ## Mark cross inside field of search, which empties it.
    Reading,  ## Mark value that is read and never typed.
    CellName,  ## Mark name over coefficient.
    Cell,
    Note,
    ObjectName,
    ObjectLine,  ## Mark kind and coefficients under name of object.
    Shown,  ## Mark count beside search.
    LabelObject,  ## Mark name of picked object over scene.
    FigureName,
    Figure,
    FigureMuted,  ## Mark count that stands where name of row would.
    FigureWhere,  ## Mark modules behind row of diagnostics.
    FigureNote,
    FigureMark,  ## Mark triangle that folds rows of diagnostics.
    Legend,
    LegendAxis,  ## Mark what axis of curve reads.
    LegendFigure,
    Plot,  ## Mark figures written over curve itself.
    Cut,  ## Mark heading of second cut through one frame.



#[ Colours ]#

const
  RADIUS_PILL* = 999.0  ## Round corners to half circle, whatever height of box.

func rgb(red, green, blue: int; alpha = 1.0): Rgba =
  ## Read colour as style sheets write it, channels in `0..255`.
  Rgba(
    red: float32(red) / 255.0'f32,
    green: float32(green) / 255.0'f32,
    blue: float32(blue) / 255.0'f32,
    alpha: float32(alpha),
  )

const
  LUT_RGBA_BY_TONE*: array[Tone, Rgba] = [
    Tone.None: rgb(0, 0, 0, 0.0),
    Tone.Surface: rgb(22, 27, 34, 0.88),
    Tone.SurfaceSolid: rgb(22, 27, 34),
    Tone.SurfaceRaised: rgb(27, 33, 43),
    Tone.SurfaceHeld: rgb(34, 42, 53),
    Tone.Border: rgb(42, 50, 61),
    Tone.Body: rgb(231, 236, 241),
    Tone.Muted: rgb(139, 150, 163),
    Tone.Faint: rgb(91, 102, 115),
    Tone.Accent: rgb(0, 167, 165),
    Tone.AccentBody: rgb(189, 243, 240),
    Tone.AccentWash: rgb(0, 167, 165, 0.16),
    Tone.AccentAct: rgb(0, 167, 165, 0.18),
    Tone.AccentRow: rgb(0, 167, 165, 0.10),
  ]
    ## Hold each colour of interface, but colours of objects, which `mesh.Ink` names.

  ALPHA_DISABLED* = 0.4  ## Dim button that does nothing now to this share.
  ALPHA_HIDDEN* = 0.45  ## Dim row of object that is hidden to this share.
  ALPHA_WHERE* = 0.55  ## Dim modules beside name of row to this share, in colour of row.



#[ Looks ]#

func constructLooks(): array[Control, Look] {.compileTime.} =
  ## Construct look of each kind of control.
  ##   Control that differs from other one in little is copied from it, then changed.
  result[Control.Path] = Look(size: 10, line: 1.4, ink: Tone.Muted)
  result[Control.Brand] = Look(
    face: Face.Title, size: 12.5, spacing: 0.01, ink: Tone.Body,
    fill: Tone.Surface, border: Tone.Border, pad_x: 14, pad_y: 7, radius: RADIUS_PILL,
  )
  result[Control.Act] = Look(
    face: Face.Strong, size: 12.5, ink: Tone.Body,
    fill: Tone.SurfaceSolid, border: Tone.Border, pad_x: 12, pad_y: 8, radius: 8,
  )
  result[Control.ActFirst] = result[Control.Act]
  result[Control.ActFirst].ink = Tone.AccentBody
  result[Control.ActFirst].fill = Tone.AccentAct
  result[Control.ActFirst].border = Tone.Accent
  result[Control.ActRow] = result[Control.Act]
  result[Control.ActRow].size = 10.5
  result[Control.ActRow].pad_x = 8
  result[Control.ActRow].pad_y = 4
  result[Control.ActPick] = Look(
    face: Face.Strong, size: 12, ink: Tone.Body,
    fill: Tone.SurfaceRaised, border: Tone.Border, pad_x: 12, pad_y: 9, radius: 8,
  )
  result[Control.Track] = Look(
    size: 11, fill: Tone.Surface, border: Tone.Border, pad_x: 5, pad_y: 5, radius: RADIUS_PILL
  )
  result[Control.Switch] = Look(
    size: 11, spacing: 0.03, line: 1, ink: Tone.Muted,
    pad_x: 11, pad_y: 7, radius: RADIUS_PILL,
  )
  result[Control.SwitchOn] = result[Control.Switch]
  result[Control.SwitchOn].ink = Tone.AccentBody
  result[Control.SwitchOn].fill = Tone.AccentWash
  result[Control.SwitchOn].border = Tone.Accent
  result[Control.SwitchSmall] = Look(
    size: 9.5, spacing: 0.03, line: 1, ink: Tone.Muted,
    fill: Tone.SurfaceRaised, border: Tone.Border, pad_x: 7, pad_y: 2, radius: RADIUS_PILL,
  )
  result[Control.SwitchSmallOn] = result[Control.SwitchSmall]
  result[Control.SwitchSmallOn].ink = Tone.AccentBody
  result[Control.SwitchSmallOn].fill = Tone.AccentWash
  result[Control.SwitchSmallOn].border = Tone.Accent
  result[Control.MenuTop] = Look(
    size: 12.5, fill: Tone.SurfaceSolid, border: Tone.Border, pad_x: 8, pad_y: 8, radius: 12
  )
  result[Control.MenuTitle] = Look(size: 10, spacing: 0.06, is_upper: true, ink: Tone.Faint)
  result[Control.MenuPick] = Look(
    size: 12, fill: Tone.SurfaceSolid, border: Tone.Border, pad_x: 6, pad_y: 6, radius: 12
  )
  result[Control.Wedge] = Look(
    face: Face.Strong, size: 12, spacing: 0.02, ink: Tone.Body,
    fill: Tone.SurfaceRaised, border: Tone.Border,
  )
  result[Control.HelpOpen] = Look(
    size: 19, ink: Tone.Muted, fill: Tone.Surface, border: Tone.Border, radius: RADIUS_PILL
  )
  result[Control.HelpPanel] = Look(
    size: 12.5, fill: Tone.SurfaceSolid, border: Tone.Border, pad_x: 14, pad_y: 12, radius: 14
  )
  result[Control.FieldClear] = Look(size: 15, line: 1, ink: Tone.Faint, pad_x: 8)
  result[Control.HelpClose] =
    Look(size: 17, line: 1, ink: Tone.Muted, pad_x: 8, pad_y: 4, radius: 8)
  result[Control.HelpTab] = Look(
    size: 10.5, spacing: 0.08, is_upper: true, ink: Tone.Faint,
    pad_x: 11, pad_y: 6, radius: RADIUS_PILL,
  )
  result[Control.HelpTabOn] = result[Control.HelpTab]
  result[Control.HelpTabOn].ink = Tone.AccentBody
  result[Control.HelpTabOn].border = Tone.AccentBody
  result[Control.HelpNote] = Look(size: 12, line: 1.45, ink: Tone.Muted)
  result[Control.HelpAction] = Look(face: Face.Mono, size: 11.5, line: 1.45, ink: Tone.AccentBody)
  result[Control.HelpOutcome] = Look(size: 12.5, line: 1.45, ink: Tone.Muted)
  result[Control.HelpTouch] = Look(
    face: Face.Mono, size: 9, spacing: 0.06, line: 1.45, ink: Tone.Faint,
    border: Tone.Border, pad_x: 5, radius: RADIUS_PILL,
  )
  result[Control.Message] = Look(  # Line of 12 pixels, which operator of other font face leaves so.
    face: Face.Mono, size: 11.5, line: 12.0 / 11.5, ink: Tone.Body,
    fill: Tone.SurfaceSolid, border: Tone.Border, pad_x: 13, pad_y: 8, radius: 10,
  )
  result[Control.Tip] = Look(
    size: 11.5, line: 1.35, ink: Tone.Body,
    fill: Tone.SurfaceSolid, border: Tone.Border, pad_x: 8, pad_y: 6, radius: 8,
  )
  result[Control.Ruler] = Look(face: Face.Mono, size: 10.5, ink: Tone.Muted)
  result[Control.Drawer] = Look(size: 12.5, fill: Tone.Surface, border: Tone.Border)
  result[Control.Heading] = Look(
    face: Face.Title, size: 13, spacing: 0.02, ink: Tone.Body,
    border: Tone.Border, pad_x: 10, pad_y: 10, radius: RADIUS_PILL,
  )
  result[Control.HeadingMark] = Look(
    face: Face.Title, size: 10, spacing: 0.02 * 13 / 10, line: 1.6, ink: Tone.Muted,
  )
  result[Control.HeadingCount] = Look(
    face: Face.Strong, size: 11, spacing: 0.02 * 13 / 11, ink: Tone.Faint,
  )
    # Browsers hand room between letters down as length, so both have that of their heading.
  result[Control.FieldName] = Look(size: 10.5, spacing: 0.04, is_upper: true, ink: Tone.Faint)
  result[Control.Field] = Look(  # Line of 14 pixels, which basis of other font face leaves so.
    face: Face.Mono, size: 12.5, line: 14.0 / 12.5, ink: Tone.Body,
    fill: Tone.SurfaceSolid, border: Tone.Border, pad_x: 8, pad_y: 7, radius: 8,
  )
  result[Control.Reading] = Look(face: Face.Mono, size: 12.5, ink: Tone.Muted, pad_y: 8)
  result[Control.CellName] = Look(size: 8.5, spacing: 0.04, is_upper: true, ink: Tone.Faint)
  result[Control.Cell] = result[Control.Field]
  result[Control.Cell].size = 10.5
  result[Control.Cell].line = 0.0  # Number holds no letter of other font face.
  result[Control.Cell].pad_x = 5
  result[Control.Cell].pad_y = 5
  result[Control.Note] = Look(size: 11, line: 1.4, ink: Tone.Faint)
  result[Control.ObjectName] = Look(face: Face.Strong, size: 12.5, line: 1.36, ink: Tone.Body)
  result[Control.ObjectLine] = Look(face: Face.Mono, size: 10.5, ink: Tone.Faint)
  result[Control.Shown] = Look(size: 11, ink: Tone.Faint)
  result[Control.LabelObject] = Look(face: Face.Strong, size: 16, spacing: 0.02, ink: Tone.Body)
  result[Control.FigureName] = Look(size: 11.5, line: 1, ink: Tone.Muted)
  result[Control.Figure] = Look(face: Face.Mono, size: 11.5, ink: Tone.Body)
  result[Control.FigureMuted] = Look(face: Face.Mono, size: 11.5, line: 1, ink: Tone.Muted)
  result[Control.FigureWhere] = Look(face: Face.Mono, size: 9.5, ink: Tone.Muted)
  result[Control.FigureNote] = Look(size: 11.5, line: 1.35, ink: Tone.Body)
  result[Control.FigureMark] = Look(size: 10, line: 1, ink: Tone.Muted)
  result[Control.Legend] = Look(size: 10.5, ink: Tone.Faint)
  result[Control.LegendAxis] = Look(face: Face.Mono, size: 10.5, ink: Tone.Faint)
  result[Control.LegendFigure] = Look(face: Face.Mono, size: 10.5, ink: Tone.Muted)
  result[Control.Plot] = Look(face: Face.Mono, size: 9, ink: Tone.Muted)
  result[Control.Cut] = Look(size: 10, spacing: 0.06, is_upper: true, ink: Tone.Faint)


const
  LUT_LOOK_BY_CONTROL*: array[Control, Look] = constructLooks()
    ## Hold look of each kind of control.



#[ Bounds of Narrow View ]#

const WIDTH_VIEW_SWITCHES* = 408.0
  ## Stand switches of axes and grid in row of chips from this width on, and in menu below it.
  ##   Row with its six controls and gaps takes 407.4 pixels, measured in both front-ends.



#[ Pixels of Screen ]#

const HAIR = 1.0 / 256.0
  ## Take half pixel up where sums of thirds fall just short of it, by quarter of browser's unit.

var SCALE_SCREEN = 1.0
  ## Hold pixels of screen for each pixel of layout.
  ##   Mutable, since window can move to another screen; page reads its browser's own instead.


proc scaleScreen*(): float = SCALE_SCREEN
  ## Read pixels of screen for each pixel of layout, as 1.5 where person set 150%.


proc setScaleScreen*(scale: float) = SCALE_SCREEN = scale
  ## Set that scale; `screen.followScale` alone does, before frame is laid out.


proc roundScreen*(length: float): float = floor(length * SCALE_SCREEN + 0.5 + HAIR) / SCALE_SCREEN
  ## Round length of layout to whole pixels of screen, as browsers do with each edge of box.


proc scrollMost*(content, view: float): float = max(0.0, roundScreen(content) - roundScreen(view))
  ## Measure how far part scrolls whose content is so tall, in view so tall; none where it fits.
  ##   Browsers round both to whole pixels of screen first, wherever part stands on it.


proc ceilScreen*(length: float): float = ceil(length * SCALE_SCREEN) / SCALE_SCREEN
  ## Round it up to them.


proc unitsLayout*(): float = 64.0 * SCALE_SCREEN
  ## Count units of browser in one pixel of layout: it keeps lengths in 1/64 of pixel of screen.


proc border*(width = 1.0): float = max(1.0, floor(width * SCALE_SCREEN)) / SCALE_SCREEN
  ## Measure border so wide in layout, which browsers cut down to whole pixels of screen.



#[ Font Face Metrics ]#

const
  LUT_ASCENT_BY_FACE*: array[Face, float] = [1.069, 1.069, 1.069, 0.9]
    ## Reach above baseline, as share of em square, as each file of font face states it.
  LUT_DESCENT_BY_FACE*: array[Face, float] = [0.293, 0.293, 0.293, 0.2]
    ## Reach below baseline, likewise.
  REACH_CROSS = (ascent: 1.069, descent: 0.63)
    ## Reach of Noto Sans Symbols 2, which draws cross of button that shuts.
  REACH_BASIS = (ascent: 1.069, descent: 0.423)
    ## Reach of Noto Sans Math, which draws basis elements.


type Reach = tuple[ascent, descent: float]  ## Define room that letters take over and under line.


proc sizeCut*(size: float): float = floor(size * SCALE_SCREEN * 100.0 + HAIR) / 100.0 / SCALE_SCREEN
  ## Cut size of letters to 1/100 pixel of screen, as Chromium does before it asks for font face.


proc sizeDrawn*(size: float): float = floor(size.sizeCut * unitsLayout() + HAIR) / unitsLayout()
  ## Measure size that letters are drawn at, which Chromium cuts to 1/64 pixel of screen too.
  ##   It cuts away nothing at scale 1, 1.5 or 2, and 1/64 pixel from some sizes at 1.25.


proc sizeDrawn*(look: Look): float = look.size.sizeDrawn
  ## Measure size that letters of look are drawn at.


func spaced*(look: Look): float = look.spacing * look.size
  ## Measure room after each letter, which browsers take from size before they cut it.


proc reachRounded(reach: Reach, size: float): Reach =
  ## Round reach of font face to whole pixels of screen, as browsers do.
  ##   Where room below rounds down, Chromium on Linux takes one pixel for it from room above.
  ##     It does so for letters that stand at fractions of pixel, as page asks for its own.
  let
    pixels = size.sizeDrawn * SCALE_SCREEN
    down = reach.descent * pixels
  result = (round(reach.ascent * pixels), round(down))
  if result.descent < down: result = (result.ascent - 1.0, result.descent + 1.0)
  result = (result.ascent / SCALE_SCREEN, result.descent / SCALE_SCREEN)


proc reach(look: Look): Reach =
  ## Measure room that letters of look take over and under their line.
  reachRounded((LUT_ASCENT_BY_FACE[look.face], LUT_DESCENT_BY_FACE[look.face]), look.size)


proc reachWith(look: Look, other: Reach): Reach =
  ## Measure room of line that holds letters of another font face too: browsers give it both.
  let (own, more) = (look.reach, reachRounded(other, look.size))
  (max(own.ascent, more.ascent), max(own.descent, more.descent))


proc ascent*(look: Look): float = look.reach.ascent
  ## Measure room above baseline of line.


proc ascentCross*(look: Look): float = look.reachWith(REACH_CROSS).ascent
  ## Measure room above baseline of line that holds cross, where line takes height of its own.


proc ascentBasis*(look: Look): float = look.reachWith(REACH_BASIS).ascent
  ## Measure room above baseline of line that names basis elements, likewise.


proc heightBasis*(look: Look): float =
  ## Measure line that names basis elements, where line takes height of its own.
  let (ascent, descent) = look.reachWith(REACH_BASIS)
  ascent + descent


proc height*(look: Look): float =
  ## Measure height of letters from top of line to its foot, whatever line height is set.
  let (ascent, descent) = look.reach
  ascent + descent


proc heightLine*(look: Look): float =
  ## Measure height that one line of text takes.
  if look.line > 0.0: look.line * look.size else: look.height


proc dropCross*(look: Look): float =
  ## Measure how much taller line is that holds cross too, where line takes height of its own.
  let (ascent, descent) = look.reachWith(REACH_CROSS)
  ascent + descent - look.height


proc leading*(look: Look): float =
  ## Measure room over letters in their line, where its height is set; negative in tight one.
  floor(0.5 * (look.heightLine - look.height) * SCALE_SCREEN + 0.001) / SCALE_SCREEN


proc insetLine*(look: Look, height: float): float =
  ## Measure from top of box this tall to letters of line that stands in its middle.
  0.5 * (height - look.heightLine) + look.leading


proc heightBox*(look: Look): float = look.heightLine + 2.0 * look.pad_y + 2.0 * border()
  ## Measure height of control around one line, its border of one pixel included.

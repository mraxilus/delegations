## Bind facade over Dear ImGui declared in `gui_shim.cpp`.
##
## Dear ImGui is depended on rather than derived.
##   Text editing, focus, popups and font atlas are external concern, like windowing and drivers.
##   Its interface is C++ with overloads and default arguments, which Nim cannot import.
##   `gui_shim.cpp` flattens slice used into C entry points and this module binds them.
##   Cost is that adding entry touches two files.
## No widget of Dear ImGui is bound: `controls.nim` draws each control as page draws it.
## Dear ImGui and its SDL3 and OpenGL 3 backends are compiled straight into binary.
##   No prebuilt library has to be found at link time.
##   Sources are expected at `PATH_IMGUI`; see `dependencies.list`.
## Built-in font carries no mathematical operators, so TrueType font face is loaded over it.
##   Where file is absent built-in font stands and notation degrades to boxes;
##   `isFontLoaded` reports which happened.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}

import std/[os, strutils]

import glazier/sdl3
import ../pga_visualiser/[look, mesh]
import ./[alternates, ink_letters, ink_shapes, kerning]
from ../pga_visualiser/typing import BYTES_TYPED



#[ Dependency Configuration ]#

const
  PATH_IMGUI* = "../../dependencies/imgui"  # Where `tools/build.nim` clones it.

  PATH_IMGUI_ROOTED = (currentSourcePath().parentDir / PATH_IMGUI).replace('\\', '/')
    ## Resolve dependency against this file, as C compiler runs from elsewhere.
    ##   `os` joins by separator of target, and compiler on Linux reads no `\` of Windows.

{.passC: "-I" & PATH_IMGUI_ROOTED.}

# Widen `ImWchar` to 32 bits, which Dear ImGui offers and defaults off.
#   Notation uses Lengyel's bold operands (`𝐦`, U+1D426).
#   16-bit `ImWchar` cannot express codepoint past U+FFFF.
#   Compiler flag rather than edit to checkout's `imconfig.h`.
#     Checkout is build-time dependency never committed, so edit would not survive reclone.
{.passC: "-DIMGUI_USE_WCHAR32".}

# Give shim room for text of field that rules of typing take, from their one home.
{.passC: "-DBYTES_TYPED=" & $BYTES_TYPED.}

# Compile Dear ImGui and its two backends into binary, alongside facade over them.
#   Each is made fast in debug build too, as modules of ink are: panels spend most of their time
#   there. Nim around them stays as it is, so sampler still reads its stack.
const FLAGS_FAST =  ## Give flags that C++ of window is compiled with, past those of its build.
  when defined(release): ""  # Keep its `-O3`, which flag given here would undo.
  else: "-O2"
{.compile(PATH_IMGUI_ROOTED & "/imgui.cpp", FLAGS_FAST).}
{.compile(PATH_IMGUI_ROOTED & "/imgui_draw.cpp", FLAGS_FAST).}
{.compile(PATH_IMGUI_ROOTED & "/imgui_tables.cpp", FLAGS_FAST).}
{.compile(PATH_IMGUI_ROOTED & "/imgui_widgets.cpp", FLAGS_FAST).}
{.compile(PATH_IMGUI_ROOTED & "/backends/imgui_impl_sdl3.cpp", FLAGS_FAST).}
{.compile(PATH_IMGUI_ROOTED & "/backends/imgui_impl_opengl3.cpp", FLAGS_FAST).}
{.compile("gui_shim.cpp", FLAGS_FAST).}



#[ Types ]#

const  #  Say how far joint of line reaches before it is cut, in halves of its thickness.
  MITER_DRAWING* = 4.0  ## Match marks over view, which page draws as elements of `svg`.
  MITER_CANVAS* = 10.0  ## Match plots, which page draws on canvases.

type
  Channels* = array[4, cfloat]  ## Define colour as shim takes it: red, green, blue and alpha.

  Layer* {.pure, size: sizeof(cint).} = enum  ## Define what drawing lands on.
    ##   Ordinal is what `guiLayer` reads, so order here is order there.
    Sheet,  ## Mark sheet being laid out.
    Scene,  ## Mark layer over 3D scene and under every sheet, for marks on objects.
    Above,  ## Mark layer over every sheet, for wheel of drag.

  Ask* {.pure, size: sizeof(cint).} = enum  ## Define what screen reader can ask of control.
    ##   Ordinal is what `guiAsk` reads.
    Nothing,
    Press,
    Focus,  ## Give keyboard to it.
    Write,  ## Put text into field, or number.
    Raise,  ## Move number up by one step.
    Lower,

  Sheet* {.pure, size: sizeof(cint).} = enum  ## Define parts that hold controls over 3D view.
    ##   Order is order that Tab walks them in, which page's document has too (`shell.html`).
    Brand, Chips, HelpOpen, HelpPanel, MenuTop, MenuSelection, Drawer, Message,


const BYTES_ASK* = 256
  ## Bound text that reader writes into field: `asked` of shim holds as much, and longest field
  ##     of window holds less.


func channels*(colour: Rgba): Channels =
  ## Write colour as shim takes it.
  [cfloat(colour.red), cfloat(colour.green), cfloat(colour.blue), cfloat(colour.alpha)]



#[ Pixels of Screen ]#

# Give rules of `look` to shim, so what it draws is rounded as what is laid out is.
proc onPixel(length: cfloat): cfloat {.cdecl, exportc: "onPixel".} = cfloat(roundScreen(length))
proc bordered(width: cfloat): cfloat {.cdecl, exportc: "bordered".} = cfloat(border(width))
proc cutSize(size: cfloat): cfloat {.cdecl, exportc: "sizeCut".} = cfloat(sizeCut(float(size)))
proc drawnSize(size: cfloat): cfloat {.cdecl, exportc: "sizeDrawn".} =
  ## Give `look.sizeDrawn` to shim.
  cfloat(sizeDrawn(float(size)))


func toLook(face: cint, size: cfloat): Look =
  ## Take look of plain text in font face of role, by place of role in `Face`.
  Look(face: Face(clamp(face, 0, cint(ord(Face.high)))), size: float(size))


proc ascentOf(face: cint, size: cfloat): cfloat {.cdecl, exportc: "ascentOf".} =
  ## Measure room above baseline.
  cfloat(toLook(face, size).ascent)


proc heightOf(face: cint, size: cfloat): cfloat {.cdecl, exportc: "heightOf".} =
  ## Measure letters from top to foot.
  cfloat(toLook(face, size).height)



#[ Facade Lifetime ]#

# Import `gui_shim.cpp` one to one; see that file for what each wraps.
# Mark every binding `sideEffect`.
#   Compiler assumes imported body is pure, so `func` calling one would compile.
#   Marked, only `proc` may reach effects, which is what makes `func` mean anything here.
proc init*(
  window: HandleWindow;
  context: HandleContext;
  path_interface, path_strong, path_title, path_mono, path_math, path_symbol: cstring;
): bool {.importc: "guiInit", sideEffect.}
  ## Start Dear ImGui over SDL3 window and OpenGL context, with font face for each `look.Face`.
  ##   Last two draw what first four lack.
  ##   Missing file leaves its role in interface font face rather than unset.

proc setTones*(accent, ground, border, ink: Channels) {.importc: "guiTones", sideEffect.}
  ## Set colours of what Dear ImGui draws itself: list, tooltip, caret, selection and focus.

proc shutdown*() {.importc: "guiShutdown", sideEffect.}
  ## Tear Dear ImGui and both its backends down.

proc isFontLoaded*(): bool {.importc: "guiFontLoaded", sideEffect.}
  ## Report whether requested font faces were accepted rather than default font.

proc isFontFaceLoaded*(face: Face): bool {.importc: "guiFontFaceLoaded", sideEffect.}
  ## Report whether role has font face of its own rather than interface font face.

proc hasGlyph*(
  face: Face, codepoint: uint32
): bool {.importc: "guiFontFaceHasGlyph", sideEffect.}
  ## Report whether font face draws `codepoint` from glyph of its own, never `.notdef`.

proc processEvent*(event: ptr Event): bool {.discardable, importc: "guiProcessEvent", sideEffect.}
  ## Forward SDL event to Dear ImGui, reporting whether it wanted it.

proc wantsMouse*(): bool {.importc: "guiWantsMouse", sideEffect.}
  ## Report whether pointer is over sheet rather than 3D view.

proc isWindowHovered*(): bool {.importc: "guiIsWindowHovered", sideEffect.}
  ## Report whether pointer is over sheet being laid out; call between its begin and end.

proc isControlHeld*(): bool {.importc: "guiIsControlHeld", sideEffect.}
  ## Report whether Dear ImGui reads control as held.

proc isTyping*(): bool {.importc: "guiIsTyping", sideEffect.}
  ## Report whether every key is meant for field being typed into, or for open list of choices.

proc isFieldTyped*(): bool {.importc: "guiIsFieldTyped", sideEffect.}
  ## Report whether field of text or number is typed into; open list is none.

proc isFocused*(): bool {.importc: "guiIsFocused", sideEffect.}
  ## Report whether control holds keyboard, which then answers Space and Enter.
  ##   One that Tab reached does while it stands, and one that pointer presses does until it lifts.
  ##     Else keys go to 3D view, as on page.

proc ringField*(x, y, width, height, radius, offset: cfloat) {.
  importc: "guiRingField", sideEffect
.}
  ## Draw ring of keyboard around field; `controls.press` does so by itself.

proc isPopupOpen*(): bool {.importc: "guiIsPopupOpen", sideEffect.}
  ## Report whether list of choices stands open.

proc isListMet*(): bool {.importc: "guiIsListMet", sideEffect.}
  ## Report whether list of choices stood open at any time of this frame.

proc tab*(is_back: bool) {.importc: "guiTab", sideEffect.}
  ## Move keyboard to next control, or to one before, once this frame is laid out.
  ##   Walks 3D view, then each `Sheet` in its order, then 3D view again.

proc key*(keycode: cint, is_alted: bool) {.importc: "guiKey", sideEffect.}
  ## Tell focused control of key: shut list moves by it, and part that scrolls control moves.

proc frameBegin*(scale: cfloat, now: cdouble) {.importc: "guiFrameBegin", sideEffect.}
  ## Open frame for both backends and Dear ImGui, at this many pixels of screen to one of layout.
  ##   Glide goes by `now`, clock of frame, so scripted run glides by its own.

proc frameEnd*() {.importc: "guiFrameEnd", sideEffect.}
  ## Render frame's draw lists through OpenGL backend.

proc viewportWidth*(): cfloat {.importc: "guiViewportWidth", sideEffect.}
  ## Report drawable area's width, for anchoring something to corner of it.

proc viewportHeight*(): cfloat {.importc: "guiViewportHeight", sideEffect.}
  ## Report drawable area's height, for anchoring something to corner of it.



#[ Drawing ]#

proc drawOn*(layer: Layer) {.importc: "guiLayer", sideEffect.}
  ## Draw on layer from here on; each caller that leaves sheet puts it back.

proc layerDrawn*(): Layer {.importc: "guiLayerDrawn", sideEffect.}
  ## Tell which layer drawing lands on now.

proc lineWidth*(
  face: Face; size, spacing: cfloat; is_upper: bool; text: cstring; count: cint; is_start: bool
): cfloat {.importc: "guiLineWidth", sideEffect.}
  ## Measure one line, or its first `count` bytes where that is not negative.
  ##   `is_start` asks where marks start after them, which browser takes down and not up.

proc lineWrite*(
  face: Face; size, spacing: cfloat; is_upper: bool; x, baseline: cfloat; colour: Channels;
  alpha: cfloat; text: cstring; count: cint;
) {.importc: "guiLineWrite", sideEffect.}
  ## Write one line from `x`, its letters standing on `baseline`.

proc lineFit*(
  face: Face; size, spacing: cfloat; is_upper: bool; text: cstring; width: cfloat;
  next: ptr cint;
): cint {.importc: "guiLineFit", sideEffect.}
  ## Count bytes of text that fit one line of `width`; `next` takes where line after it starts.

proc breaksAt*(text: cstring, at: cint): bool {.importc: "guiBreaksAt", sideEffect.}
  ## Tell whether line can end before byte `at`, though no blank stands there: after hyphen.

proc mark*(
  face: Face; size, x, baseline, middle_x, middle_y, turn: cfloat; colour: Channels;
  alpha: cfloat;
) {.importc: "guiMark", sideEffect.}
  ## Draw triangle that says whether what stands under it is open, turned about its middle.

proc plate*(
  x, y, width, height, radius: cfloat; fill, border: Channels; sides: cint; alpha: cfloat
) {.importc: "guiPlate", sideEffect.}
  ## Draw box: fill under border of one pixel, on each side that bits of `sides` name.

proc plateFooted*(
  x, y, width, height, radius: cfloat; fill, border: Channels; alpha: cfloat
) {.importc: "guiPlateFooted", sideEffect.}
  ## Draw box that stands on foot of window, round at its upper corners and ruled along its top.

proc plateFree*(
  x, y, width, height, radius: cfloat; fill, border: Channels; alpha: cfloat
) {.importc: "guiPlateFree", sideEffect.}
  ## Draw box with border, neither moved to whole pixels, as page draws box that it shifts.

proc wedge*(
  x, y, width, height, radius: cfloat; fill, border: Channels; alpha: cfloat
) {.importc: "guiWedge", sideEffect.}
  ## Draw box with line astride its edge, neither moved to whole pixels, as page draws wheel.

proc shade*(
  x, y, width, height, radius, drop, blur, alpha: cfloat
) {.importc: "guiShade", sideEffect.}
  ## Draw shadow around box that stands over scene.

proc tick*(
  x, y, side: cfloat; is_on, is_enabled, is_over, is_held: bool
) {.importc: "guiTick", sideEffect.}
  ## Draw box that is ticked or not, and has pointer over it or is held.

proc stroke*(
  points: ptr cfloat; count: cint; is_closed: bool; thickness, miter: cfloat; colour: Channels;
  alpha: cfloat;
) {.importc: "guiStroke", sideEffect.}
  ## Stroke one joined path through `count` points, `points` addressing that many x/y pairs.
  ##   Joint is cut where it would reach further than `miter` halves of thickness.

proc ring*(
  x, y, radius, thickness: cfloat; colour: Channels; alpha: cfloat
) {.importc: "guiRing", sideEffect.}
  ## Stroke circle.

proc ribbon*(
  points: ptr cfloat; count: cint; colour: Channels; alpha: cfloat
) {.importc: "guiRibbon", sideEffect.}
  ## Fill one closed outline through `count` points.
  ##   For mark whose width varies along its length: orientation pulse, and drag band's
  ##   head.

proc lineAround*(
  face: Face; size, spacing: cfloat; is_upper: bool; x, baseline: cfloat; colour: Channels;
  text: cstring; reach: cfloat; is_soft: bool;
) {.importc: "guiLineAround", sideEffect.}
  ## Write what stands around letters of line: halo that reaches so far, or shadow so soft.

proc lookKeep*(is_kept: bool) {.importc: "guiLookKeep", sideEffect.}
  ## Keep one line for each text and box drawn from here on, or stop keeping them.

proc lookPause*(is_paused: bool) {.importc: "guiLookPause", sideEffect.}
  ## Keep no line for what is drawn from here on, as halo under text, until told otherwise.

proc lookKept*(): cstring {.importc: "guiLookKept", sideEffect.}
  ## Report those lines: kind, place, size and colours, parted by tabs.

proc isKept*(): bool {.importc: "guiIsLookKept", sideEffect.}
  ## Tell whether lines are kept now.

proc say*(
  x, y, width, height: cfloat; role, name, value, states, told: cstring
) {.importc: "guiSay", sideEffect.}
  ## Keep line of what control in box says; `speech.say` composes its parts.

proc pointerShape*(): cstring {.importc: "guiPointerShape", sideEffect.}
  ## Name shape that pointer takes over what it stands on, as style sheets name it.


proc cells*(
  x, y, side, pitch: cfloat; columns: cint; colours: ptr cfloat; count: cint
) {.importc: "guiCells", sideEffect.}
  ## Draw one square for each three floats of `colours`, wrapped after `columns` of them.

proc clipBegin*(x, y, width, height: cfloat) {.importc: "guiClipBegin", sideEffect.}
  ## Draw and take pointer inside box alone, until `clipEnd`.

proc clipEnd*() {.importc: "guiClipEnd", sideEffect.}
  ## End box that `clipBegin` opened.

proc dimBegin*(share: cfloat) {.importc: "guiDimBegin", sideEffect.}
  ## Draw everything at this share of its opacity, ring of keyboard too, until `dimEnd`.

proc dimEnd*() {.importc: "guiDimEnd", sideEffect.}
  ## End what `dimBegin` began.



#[ Input ]#

proc ask*(id: uint32, ask: Ask, text: cstring) {.importc: "guiAsk", sideEffect.}
  ## Ask one control for what screen reader wants, in frame laid out next; 0 names 3D view.

proc idLaid*(): uint32 {.importc: "guiIdLaid", sideEffect.}
  ## Name control laid out last.

proc idFocused*(): uint32 {.importc: "guiIdFocused", sideEffect.}
  ## Name control that takes keys, or 0 where none does.

proc isViewHeld*(): bool {.importc: "guiIsViewHeld", sideEffect.}
  ## Tell whether 3D view takes keys because person went there, as canvas of page does.

proc sheetLaid*(): Sheet {.importc: "guiSheetLaid", sideEffect.}
  ## Tell which sheet is being laid out, or was last.

proc idPush*(id: cint) {.importc: "guiIdPush", sideEffect.}
  ## Push `id`, so repeated names in loop stay distinct controls.

proc idPop*() {.importc: "guiIdPop", sideEffect.}
  ## Pop id pushed by `idPush`.

proc idHere*(): cuint {.importc: "guiIdHere", sideEffect.}
  ## Read id that ids pushed so far make, which tells one row from next.

proc pressOf*(
  id: cstring; x, y, width, height, radius, offset: cfloat; is_hand, is_stop, is_cut: bool
): cint {.importc: "guiPress", sideEffect.}
  ## Take pointer over box, and keyboard where Tab stops at it.
  ##   `controls.press` reads bits of answer.

proc countPresses*(): cint {.importc: "guiCountPresses", sideEffect.}
  ## Count presses of first button that follow each other, in frame that hears last; zero in others.
  ##   Finger counts none, since person marks text by mouse alone.

proc isPressHeld*(): bool {.importc: "guiIsPressHeld", sideEffect.}
  ## Tell whether first button of mouse is down.

proc isShiftHeld*(): bool {.importc: "guiIsShiftHeld", sideEffect.}
  ## Tell whether shift is down.

proc markGrab*() {.importc: "guiMarkGrab", sideEffect.}
  ## Take part that scrolls under press that begins mark, which `markScroll` moves from there on.

proc markScroll*(down: cint) {.importc: "guiMarkScroll", sideEffect.}
  ## Scroll that part by so many pixels; nothing where press fell on none.

proc sheetPressed*(is_control_free: bool): cint {.importc: "guiSheetPressed", sideEffect.}
  ## Rank sheet that press of this frame fell on; -1 where none did, or where control took it.
  ##   `is_control_free` says that control under press lets go of it. Ask once all are laid out.

proc pinFoot*(y: cfloat) {.importc: "guiPinFoot", sideEffect.}
  ## Say where heading or search ends that rows pass under: pointer above that meets none of them.

proc isPressedOutside*(
  x, y, width, height, radius: cfloat
): bool {.importc: "guiPressedOutside", sideEffect.}
  ## Tell whether pointer was pressed this frame, and outside box with round corners.

proc isFocusWithin*(top, bottom: cfloat): bool {.importc: "guiIsFocusWithin", sideEffect.}
  ## Tell whether what holds keyboard stands between two heights of window.

proc isRefocused*(): bool {.importc: "guiIsRefocused", sideEffect.}
  ## Tell whether control of part being laid out gained or lost focus since this was asked last.

proc isTypedWithin*(): bool {.importc: "guiIsTypedWithin", sideEffect.}
  ## Tell whether field of part being laid out was typed into as last frame ended.

proc focusNext*() {.importc: "guiFocusNext", sideEffect.}
  ## Give keyboard to next field drawn.

proc isSheetAt*(x, y: cfloat): bool {.importc: "guiIsSheetAt", sideEffect.}
  ## Tell whether finger that lands at point belongs to sheets rather than to 3D view.

proc isTouched*(): bool {.importc: "guiIsTouched", sideEffect.}
  ## Tell whether last pointer that sheets took was finger, and mouse has not moved since.

proc mouseAt*(x, y: cfloat) {.importc: "guiMouseAt", sideEffect.}
  ## Give pointer of sheets back to mouse, which stands at point.

proc tap*(x, y: cfloat) {.importc: "guiTap", sideEffect.}
  ## Press and release at point, as finger that tapped it.

proc scrollGrab*(x, y: cfloat): bool {.importc: "guiScrollGrab", sideEffect.}
  ## Take part that scrolls under point, and tell whether there is one.

proc scrollBy*(moved: cfloat): bool {.importc: "guiScrollBy", sideEffect.}
  ## Move what that part holds by `moved` pixels down, and tell whether it moved.

proc pressView*() {.importc: "guiPressView", sideEffect.}
  ## Take keyboard from whatever control held it, as mouse's press on 3D view does.

proc isOver*(x, y, width, height, radius: cfloat): bool {.importc: "guiOver", sideEffect.}
  ## Tell whether pointer is over box with round corners, with nothing between them.

proc isRested*(x, y, width, height, radius: cfloat): bool {.importc: "guiRested", sideEffect.}
  ## Tell whether pointer has rested over box for `restSeconds`.

proc restSeconds*(seconds: cfloat) {.importc: "guiRestSeconds", sideEffect.}
  ## Say how long pointer rests before words show; zero for scripted run, which waits for none.

proc caretBlinks*(is_blinking: bool) {.importc: "guiCaretBlinks", sideEffect.}
  ## Say whether caret of field blinks; scripted run holds it in view, as page's walk does.

proc pointerX*(): cfloat {.importc: "guiPointerX", sideEffect.}
  ## Report where pointer is from left edge of window.

proc pointerY*(): cfloat {.importc: "guiPointerY", sideEffect.}
  ## Report where it is from top edge.



#[ Fields ]#

proc fieldText*(
  id: cstring; x, y, width, height: cfloat; face: Face; size, pad_x, pad_y, radius: cfloat;
  ink: Channels; hint, buffer: cstring; capacity: cint; room: cfloat;
): bool {.importc: "guiFieldText", sideEffect.}
  ## Edit text of `buffer` in place, `hint` showing while it is empty; report whether it changed.

proc fieldNumber*(
  id: cstring; x, y, width, height: cfloat; face: Face; size, pad_x, pad_y, radius: cfloat;
  ink: Channels; value: ptr float; step, speed: float; pull: cfloat;
): cint {.importc: "guiFieldNumber", sideEffect.}
  ## Edit number in place, by drag or by typing; `controls.editNumber` reads bits of answer.
  ##   Nim's `float` is C's `double` on every target this binds.

proc isFieldLaid*(id: uint32): bool {.importc: "guiIsFieldLaid", sideEffect.}
  ## Tell whether field that takes text was laid out this frame.

proc caretLaid*(origin, until: var cint) {.importc: "guiCaretLaid", sideEffect.}
  ## Tell which bytes of field laid out last are marked; -1 where nobody types into it.

proc choiceLaid*(index: cint, box: var array[4, cfloat]): uint32
  {.importc: "guiChoiceLaid", sideEffect.}
  ## Name one entry of list that stands open, and tell its box; 0 past last one.

proc isListOpen*(id: cstring): bool {.importc: "guiIsListOpen", sideEffect.}
  ## Tell whether list that field opens stands open.

proc numberShown*(): cstring {.importc: "guiNumberShown", sideEffect.}
  ## Report text that field of number laid out last shows.

proc choose*(
  id: cstring; x, y, width, height: cfloat; is_wanted, is_pointed: bool; face: Face;
  size, pad_x: cfloat; ink, ground, bar: Channels; index: cint; entries: ptr cstring; count: cint;
): cint {.importc: "guiChoose", sideEffect.}
  ## Open list of choices at box of field; report which was taken, -1 for none.

proc choiceShown*(id: cstring): cint {.importc: "guiChoiceShown", sideEffect.}
  ## Tell which entry keys reached in list that field opened, or -1 where none stands open.



#[ Sheets ]#

proc sheetBegin*(
  sheet: Sheet; x, y, width, height: cfloat; alpha = 1.0'f32; is_passing = false;
  radius = 0.0'f32;
): bool {.discardable, importc: "guiSheetBegin", sideEffect.}
  ## Begin window that draws nothing of its own, above each sheet begun before it.
  ##   It takes pointer over its box unless `is_passing`, and leaves it outside round corners.

proc sheetEnd*() {.importc: "guiSheetEnd", sideEffect.}
  ## End sheet begun last.

proc scrollBegin*(
  name: cstring; x, y, width, height: cfloat
): cfloat {.importc: "guiScrollBegin", sideEffect.}
  ## Begin part of sheet that scrolls, and clips what it holds; report how far it is scrolled.

proc scrollEnd*(
  height, most: cfloat; thumb: Channels; bar: var array[4, cfloat]
) {.importc: "guiScrollEnd", sideEffect.}
  ## End it, `height` tall inside, and draw thumb that says where it stands.
  ##   It scrolls by `most`, which `look.scrollMost` measures.
  ##   `bar` takes box of thumb, as left, top, width and height; all zero where nothing scrolls.

proc scrollSet*(top: cfloat) {.importc: "guiScrollSet", sideEffect.}
  ## Scroll part being laid out so that content at `top` stands at its upper edge, next frame.
  ##   Glide of it ends there.

proc scrollShift*(by: cfloat) {.importc: "guiScrollShift", sideEffect.}
  ## Scroll it by so much as rows above what shows grew, and glide of it goes on.

proc pinBegin*() {.importc: "guiPinBegin", sideEffect.}
  ## Draw over rows, for heading that they pass under, until `pinEnd`.

proc pinEnd*() {.importc: "guiPinEnd", sideEffect.}
  ## Draw under pinned headings again.

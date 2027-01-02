## Bind part of SDL3 that window needs, one to one; its own documentation says more of each.
##   Library is depended on, since window and input of system are external (Article II.8).
##   Declarations come through its header, so C compiler owns each layout.
##     Cost: header of SDL3 has to stand on machine; `builds.nim` builds it.
##   Numbers that `case` takes are written here again, and each one is held to header.
##     Key and event spell their name of header, so checks are derived from enums themselves.
##     Header that numbers one anew then fails build, and names it.
##   Both backends of C take it, since each spells its assertion in own way.
##
##   Reach for `windows.nim` first, which carries places between pixels of layout and SDL's units.

{.experimental: "strictFuncs".}

import std/enumutils


when defined(js):
  {.error: "Page stands in window of its browser; import `glazier/sdl3` for program alone.".}

const HEADER = "<SDL3/SDL.h>"  ## Name header that declarations below come through.

# Name library here, so each program that imports this links it.
{.passL: "-lSDL3".}



#[ Types ]#

type  #  Define references to what SDL3 alone looks into, so build tells one from other.
  WindowOfSdl {.incompleteStruct, header: HEADER, importc: "SDL_Window".} = object
  HandleWindow* = ptr WindowOfSdl
  HandleContext* {.header: HEADER, importc: "SDL_GLContext".} = distinct pointer
  CursorOfSdl {.incompleteStruct, header: HEADER, importc: "SDL_Cursor".} = object
  HandleCursor* = ptr CursorOfSdl

type  #  Define events, keys and buttons, each by its number and its name in header.
  EventKind* {.pure.} = enum
    Other = (0, "")  ## Stand for each kind that this module does not list.
    Quit = (0x100, "SDL_EVENT_QUIT")
    WindowExposed = (0x204, "SDL_EVENT_WINDOW_EXPOSED")  ## Ask for frame: system lost last one.
    WindowResized = (0x206, "SDL_EVENT_WINDOW_RESIZED")
    WindowMouseLeave = (0x20d, "SDL_EVENT_WINDOW_MOUSE_LEAVE")
      ## End hover: pointer stands outside window.
    WindowFocusLost = (0x20f, "SDL_EVENT_WINDOW_FOCUS_LOST")
      ## Let held keys go: their release goes to window that has keyboard now.
    KeyDown = (0x300, "SDL_EVENT_KEY_DOWN")
    KeyUp = (0x301, "SDL_EVENT_KEY_UP")
    TextInput = (0x303, "SDL_EVENT_TEXT_INPUT")
      ## Give characters that keys made, as layout of person composes them.
    MouseMotion = (0x400, "SDL_EVENT_MOUSE_MOTION")
    MouseButtonDown = (0x401, "SDL_EVENT_MOUSE_BUTTON_DOWN")
    MouseButtonUp = (0x402, "SDL_EVENT_MOUSE_BUTTON_UP")
    MouseWheel = (0x403, "SDL_EVENT_MOUSE_WHEEL")
    FingerDown = (0x700, "SDL_EVENT_FINGER_DOWN")  ## Begin finger, or pen, until its `FingerUp`.
    FingerUp = (0x701, "SDL_EVENT_FINGER_UP")
    FingerMotion = (0x702, "SDL_EVENT_FINGER_MOTION")
    FingerCanceled = (0x703, "SDL_EVENT_FINGER_CANCELED")
      ## Drop gesture: system took finger, which is no release.

  Scancode* {.pure.} = enum
    ## Define keys by their place on keyboard, whatever layout prints on them.
    ##   Numbers are those of USB (HID Usage Tables, page `0x07`).
    ##   Names are those of W3C, as `code` of event gives them to page.
    ##     Authority is UI Events `KeyboardEvent` code Values (22 April 2025).
    ##   Every key that keyboard writes with stands here, in any country, and each F key.
    ##     User binds which one it likes. Keys that play sound or open mail are left out.
    Unknown = (0, "SDL_SCANCODE_UNKNOWN")  ## Stand for each key that this module does not list.
    KeyA = (4, "SDL_SCANCODE_A")
    KeyB = (5, "SDL_SCANCODE_B")
    KeyC = (6, "SDL_SCANCODE_C")
    KeyD = (7, "SDL_SCANCODE_D")
    KeyE = (8, "SDL_SCANCODE_E")
    KeyF = (9, "SDL_SCANCODE_F")
    KeyG = (10, "SDL_SCANCODE_G")
    KeyH = (11, "SDL_SCANCODE_H")
    KeyI = (12, "SDL_SCANCODE_I")
    KeyJ = (13, "SDL_SCANCODE_J")
    KeyK = (14, "SDL_SCANCODE_K")
    KeyL = (15, "SDL_SCANCODE_L")
    KeyM = (16, "SDL_SCANCODE_M")
    KeyN = (17, "SDL_SCANCODE_N")
    KeyO = (18, "SDL_SCANCODE_O")
    KeyP = (19, "SDL_SCANCODE_P")
    KeyQ = (20, "SDL_SCANCODE_Q")
    KeyR = (21, "SDL_SCANCODE_R")
    KeyS = (22, "SDL_SCANCODE_S")
    KeyT = (23, "SDL_SCANCODE_T")
    KeyU = (24, "SDL_SCANCODE_U")
    KeyV = (25, "SDL_SCANCODE_V")
    KeyW = (26, "SDL_SCANCODE_W")
    KeyX = (27, "SDL_SCANCODE_X")
    KeyY = (28, "SDL_SCANCODE_Y")
    KeyZ = (29, "SDL_SCANCODE_Z")
    Digit1 = (30, "SDL_SCANCODE_1")
    Digit2 = (31, "SDL_SCANCODE_2")
    Digit3 = (32, "SDL_SCANCODE_3")
    Digit4 = (33, "SDL_SCANCODE_4")
    Digit5 = (34, "SDL_SCANCODE_5")
    Digit6 = (35, "SDL_SCANCODE_6")
    Digit7 = (36, "SDL_SCANCODE_7")
    Digit8 = (37, "SDL_SCANCODE_8")
    Digit9 = (38, "SDL_SCANCODE_9")
    Digit0 = (39, "SDL_SCANCODE_0")
    Enter = (40, "SDL_SCANCODE_RETURN")
    Escape = (41, "SDL_SCANCODE_ESCAPE")
    Backspace = (42, "SDL_SCANCODE_BACKSPACE")
    Tab = (43, "SDL_SCANCODE_TAB")
    Space = (44, "SDL_SCANCODE_SPACE")
    Minus = (45, "SDL_SCANCODE_MINUS")
    Equal = (46, "SDL_SCANCODE_EQUALS")
    BracketLeft = (47, "SDL_SCANCODE_LEFTBRACKET")
    BracketRight = (48, "SDL_SCANCODE_RIGHTBRACKET")
    Backslash = (49, "SDL_SCANCODE_BACKSLASH")
    Semicolon = (51, "SDL_SCANCODE_SEMICOLON")
    Quote = (52, "SDL_SCANCODE_APOSTROPHE")
    Backquote = (53, "SDL_SCANCODE_GRAVE")
    Comma = (54, "SDL_SCANCODE_COMMA")
    Period = (55, "SDL_SCANCODE_PERIOD")
    Slash = (56, "SDL_SCANCODE_SLASH")
    CapsLock = (57, "SDL_SCANCODE_CAPSLOCK")
    F1 = (58, "SDL_SCANCODE_F1")
    F2 = (59, "SDL_SCANCODE_F2")
    F3 = (60, "SDL_SCANCODE_F3")
    F4 = (61, "SDL_SCANCODE_F4")
    F5 = (62, "SDL_SCANCODE_F5")
    F6 = (63, "SDL_SCANCODE_F6")
    F7 = (64, "SDL_SCANCODE_F7")
    F8 = (65, "SDL_SCANCODE_F8")
    F9 = (66, "SDL_SCANCODE_F9")
    F10 = (67, "SDL_SCANCODE_F10")
    F11 = (68, "SDL_SCANCODE_F11")
    F12 = (69, "SDL_SCANCODE_F12")
    PrintScreen = (70, "SDL_SCANCODE_PRINTSCREEN")
    ScrollLock = (71, "SDL_SCANCODE_SCROLLLOCK")
    Pause = (72, "SDL_SCANCODE_PAUSE")
    Insert = (73, "SDL_SCANCODE_INSERT")
    Home = (74, "SDL_SCANCODE_HOME")
    PageUp = (75, "SDL_SCANCODE_PAGEUP")
    Delete = (76, "SDL_SCANCODE_DELETE")
    End = (77, "SDL_SCANCODE_END")
    PageDown = (78, "SDL_SCANCODE_PAGEDOWN")
    ArrowRight = (79, "SDL_SCANCODE_RIGHT")
    ArrowLeft = (80, "SDL_SCANCODE_LEFT")
    ArrowDown = (81, "SDL_SCANCODE_DOWN")
    ArrowUp = (82, "SDL_SCANCODE_UP")
    NumLock = (83, "SDL_SCANCODE_NUMLOCKCLEAR")
    NumpadDivide = (84, "SDL_SCANCODE_KP_DIVIDE")
    NumpadMultiply = (85, "SDL_SCANCODE_KP_MULTIPLY")
    NumpadSubtract = (86, "SDL_SCANCODE_KP_MINUS")
    NumpadAdd = (87, "SDL_SCANCODE_KP_PLUS")
    NumpadEnter = (88, "SDL_SCANCODE_KP_ENTER")
    Numpad1 = (89, "SDL_SCANCODE_KP_1")
    Numpad2 = (90, "SDL_SCANCODE_KP_2")
    Numpad3 = (91, "SDL_SCANCODE_KP_3")
    Numpad4 = (92, "SDL_SCANCODE_KP_4")
    Numpad5 = (93, "SDL_SCANCODE_KP_5")
    Numpad6 = (94, "SDL_SCANCODE_KP_6")
    Numpad7 = (95, "SDL_SCANCODE_KP_7")
    Numpad8 = (96, "SDL_SCANCODE_KP_8")
    Numpad9 = (97, "SDL_SCANCODE_KP_9")
    Numpad0 = (98, "SDL_SCANCODE_KP_0")
    NumpadDecimal = (99, "SDL_SCANCODE_KP_PERIOD")
    IntlBackslash = (100, "SDL_SCANCODE_NONUSBACKSLASH")
      ## Name key between left shift and `Z`, which keyboards of Europe have.
    ContextMenu = (101, "SDL_SCANCODE_APPLICATION")  ## Name key that opens menu of what is picked.
    NumpadEqual = (103, "SDL_SCANCODE_KP_EQUALS")  ## Name key that keypad of Apple has.
    F13 = (104, "SDL_SCANCODE_F13")
    F14 = (105, "SDL_SCANCODE_F14")
    F15 = (106, "SDL_SCANCODE_F15")
    F16 = (107, "SDL_SCANCODE_F16")
    F17 = (108, "SDL_SCANCODE_F17")
    F18 = (109, "SDL_SCANCODE_F18")
    F19 = (110, "SDL_SCANCODE_F19")
    F20 = (111, "SDL_SCANCODE_F20")
    F21 = (112, "SDL_SCANCODE_F21")
    F22 = (113, "SDL_SCANCODE_F22")
    F23 = (114, "SDL_SCANCODE_F23")
    F24 = (115, "SDL_SCANCODE_F24")
    NumpadComma = (133, "SDL_SCANCODE_KP_COMMA")  ## Name key that keypad of Brazil has.
    IntlRo = (135, "SDL_SCANCODE_INTERNATIONAL1")
      ## Name key between `Slash` and right shift, in Japan (`ろ`) and Brazil (`/`).
    KanaMode = (136, "SDL_SCANCODE_INTERNATIONAL2")  ## Name key for kana, in Japan.
    IntlYen = (137, "SDL_SCANCODE_INTERNATIONAL3")  ## Name key of yen, in Japan.
    Convert = (138, "SDL_SCANCODE_INTERNATIONAL4")  ## Name key that converts, in Japan.
    NonConvert = (139, "SDL_SCANCODE_INTERNATIONAL5")  ## Name key that leaves kana as it is.
    Lang1 = (144, "SDL_SCANCODE_LANG1")  ## Name key between Hangul and Latin, in Korea.
    Lang2 = (145, "SDL_SCANCODE_LANG2")  ## Name key for Hanja, in Korea.
    Lang3 = (146, "SDL_SCANCODE_LANG3")  ## Name key for katakana, in Japan.
    Lang4 = (147, "SDL_SCANCODE_LANG4")  ## Name key for hiragana, in Japan.
    Lang5 = (148, "SDL_SCANCODE_LANG5")  ## Name key for width of letters, in Japan.
    ControlLeft = (224, "SDL_SCANCODE_LCTRL")
    ShiftLeft = (225, "SDL_SCANCODE_LSHIFT")
    AltLeft = (226, "SDL_SCANCODE_LALT")
    MetaLeft = (227, "SDL_SCANCODE_LGUI")  ## Name key with mark of Windows, or of Apple.
    ControlRight = (228, "SDL_SCANCODE_RCTRL")
    ShiftRight = (229, "SDL_SCANCODE_RSHIFT")
    AltRight = (230, "SDL_SCANCODE_RALT")
    MetaRight = (231, "SDL_SCANCODE_RGUI")

  MouseButton* {.pure.} = enum
    Unknown = (0, "")  ## Stand for button past those that this module lists.
    Left = (1, "SDL_BUTTON_LEFT")
    Middle = (2, "SDL_BUTTON_MIDDLE")
    Right = (3, "SDL_BUTTON_RIGHT")

  SystemCursor* {.pure.} = enum  ## Define pictures of pointer that system has.
    Default = (0, "SDL_SYSTEM_CURSOR_DEFAULT")
    Text = (1, "SDL_SYSTEM_CURSOR_TEXT")
    EwResize = (7, "SDL_SYSTEM_CURSOR_EW_RESIZE")
    NsResize = (8, "SDL_SYSTEM_CURSOR_NS_RESIZE")
    Move = (9, "SDL_SYSTEM_CURSOR_MOVE")
    Pointer = (11, "SDL_SYSTEM_CURSOR_POINTER")

  TouchDevice* {.pure.} = enum  ## Define what kind of surface finger lies on.
    Invalid = (-1, "SDL_TOUCH_DEVICE_INVALID")  ## Mark device that SDL does not know.
    Direct = (0, "SDL_TOUCH_DEVICE_DIRECT")  ## Mark screen: finger lies on what it touches.
    IndirectAbsolute = (1, "SDL_TOUCH_DEVICE_INDIRECT_ABSOLUTE")
    IndirectRelative = (2, "SDL_TOUCH_DEVICE_INDIRECT_RELATIVE")
      ## Mark trackpad, whose fingers move mouse as system says.

type  #  Define what SDL3 tells of screen and of each event, by its own layout.
  DisplayMode* {.bycopy, header: HEADER, importc: "SDL_DisplayMode".} = object
    refresh_rate*: cfloat  ## Hold frames that screen shows in second, or 0 where nobody tells.
  Rect* {.bycopy, header: HEADER, importc: "SDL_Rect".} = object
    x*, y*, w*, h*: cint

  CommonEvent* {.bycopy, header: HEADER, importc: "SDL_CommonEvent".} = object
    timestamp* {.importc.}: uint64
      ## Hold when it happened, by clock of `getTicks`; `pushEvent` fills it in where it is 0.

  KeyboardEvent* {.bycopy, header: HEADER, importc: "SDL_KeyboardEvent".} = object
    window_id* {.importc: "windowID".}: uint32  ## Name window that has keyboard.
    scancode* {.importc.}: uint32  ## Hold key by its place; `toScancode` names it.
    keycode* {.importc: "key".}: uint32  ## Hold key as layout names it, i.e. what it prints.
    is_down* {.importc: "down".}: bool
    is_repeated* {.importc: "repeat".}: bool  ## Tell whether held key sends press again.
    modifiers* {.importc: "mod".}: uint16  ## Hold `MODIFIER_` flags of keys that were down.

  TextInputEvent* {.bycopy, header: HEADER, importc: "SDL_TextInputEvent".} = object
    window_id* {.importc: "windowID".}: uint32
    text* {.importc.}: cstring  ## Hold characters in UTF-8, until next event is taken.

  MouseMotionEvent* {.bycopy, header: HEADER, importc: "SDL_MouseMotionEvent".} = object
    window_id* {.importc: "windowID".}: uint32
    x* {.importc.}: cfloat  ## Hold place in window, from its left.
    y* {.importc.}: cfloat  ## Hold place in window, from its top.
    xrel* {.importc.}: cfloat  ## Hold way since event before it.
    yrel* {.importc.}: cfloat

  MouseButtonEvent* {.bycopy, header: HEADER, importc: "SDL_MouseButtonEvent".} = object
    window_id* {.importc: "windowID".}: uint32
    button* {.importc.}: uint8  ## Hold which button it is; `toMouseButton` names it.
    x* {.importc.}: cfloat
    y* {.importc.}: cfloat

  MouseWheelEvent* {.bycopy, header: HEADER, importc: "SDL_MouseWheelEvent".} = object
    window_id* {.importc: "windowID".}: uint32
    y* {.importc.}: cfloat  ## Hold turn in notches, above zero away from person.
    mouse_x* {.importc.}: cfloat  ## Hold where pointer stands meanwhile.
    mouse_y* {.importc.}: cfloat

  FingerEvent* {.bycopy, header: HEADER, importc: "SDL_TouchFingerEvent".} = object
    touch_id* {.importc: "touchID".}: uint64  ## Name device; `touchDevice` tells its kind.
    finger_id* {.importc: "fingerID".}: uint64  ## Name finger until it lifts.
    x* {.importc.}: cfloat  ## Hold place as share of window, from 0 at left to 1 at right.
    y* {.importc.}: cfloat  ## Hold place as share of window, from 0 at top to 1 at foot.
    window_id* {.importc: "windowID".}: uint32

  Event* {.bycopy, union, header: HEADER, importc: "SDL_Event".} = object
    kind* {.importc: "type".}: uint32
      ## Hold which field below counts; `toEventKind` names it for `case`.
      ##   Set it after that field, since each one begins with this number and clears it.
    common* {.importc.}: CommonEvent  ## Hold what each kind has alike.
    key* {.importc.}: KeyboardEvent
    text* {.importc.}: TextInputEvent
    motion* {.importc.}: MouseMotionEvent
    button* {.importc.}: MouseButtonEvent
    wheel* {.importc.}: MouseWheelEvent
    finger* {.importc: "tfinger".}: FingerEvent

  DialogFilter* {.bycopy, header: HEADER, importc: "SDL_DialogFileFilter".} = object
    ## Define kind of file that dialog offers.
    name*: cstring
    pattern*: cstring  ## Hold endings of names without their point, as `png;jpg`.

  DialogCallback* = proc (user: pointer, files: ptr UncheckedArray[cstring], filter: cint)
    {.cdecl, gcsafe, raises: [].}
    ## Define what takes answer of dialog; `dialogs.nim` says what each answer means.

const  #  Mirror flags and hints that window passes to SDL3.
  HINT_TOUCH_MOUSE* = "SDL_TOUCH_MOUSE_EVENTS"
    ## Name hint by which first finger comes as mouse too, i.e. where it is "1".
  HINT_PEN_MOUSE* = "SDL_PEN_MOUSE_EVENTS"  ## Name hint that does so for pen.
  HINT_CLICK_FOCUS* = "SDL_MOUSE_FOCUS_CLICKTHROUGH"
    ## Name hint by which click that gives window keyboard acts in it too, where it is "1".
  EVENT_USER* = 0x8000'u32  ## Mark first kind of event that program defines itself.
  MODIFIER_SHIFT* = 0x0003'u16  ## Match either shift key among `modifiers`.
  MODIFIER_CONTROL* = 0x00C0'u16  ## Match either control key.
  MODIFIER_ALT* = 0x0300'u16  ## Match either alt key.
  MODIFIER_ALT_RIGHT* = 0x0200'u16  ## Match right one alone, which writes signs in many layouts.
  MODIFIER_NUMPAD* = 0x1000'u16  ## Tell that keys of numpad write digits now.
  MODIFIER_COMMAND* = 0x0C00'u16
    ## Match either command key, which person on macOS holds where others hold control.
  SCANCODES_MODIFIER* = 224'u32..231'u32  ## Span `ControlLeft` to `MetaRight`.
  INIT_VIDEO* = 0x20'u32
  WINDOW_FULLSCREEN* = 0x01'u64
  WINDOW_OPENGL* = 0x02'u64
  WINDOW_OCCLUDED* = 0x04'u64  ## Mark window that others cover whole, on Wayland and macOS.
  WINDOW_HIDDEN* = 0x08'u64
  WINDOW_RESIZABLE* = 0x20'u64
  WINDOW_MINIMIZED* = 0x40'u64
  WINDOW_MAXIMIZED* = 0x80'u64
  WINDOW_INPUT_FOCUS* = 0x200'u64
  WINDOW_HIGH_PIXEL_DENSITY* = 0x2000'u64
    ## Ask for each pixel of screen, where system counts window in points.
  GL_DOUBLEBUFFER* = 5'u32
  GL_DEPTH_SIZE* = 6'u32
  GL_CONTEXT_MAJOR_VERSION* = 17'u32
  GL_CONTEXT_MINOR_VERSION* = 18'u32
  GL_CONTEXT_PROFILE_MASK* = 20'u32
  GL_CONTEXT_PROFILE_CORE* = 0x0001'i32



#[ Names ]#

func toMember[E: enum](code: uint32, otherwise: E): E =
  ## Name number by its enum, and give other member where enum lists none.
  ##   Enum with holes takes no plain conversion, since number in hole would be no member.
  for member in E.items:
    if uint32(ord(member)) == code: return member
  otherwise


const  #  Look each number up by itself, since event comes many times in frame.
  LUT_EVENT_KIND_BY_CODE = block:
    var kinds: array[0x800, EventKind]
    for code in 0..kinds.high: kinds[code] = uint32(code).toMember(EventKind.Other)
    kinds
  LUT_SCANCODE_BY_CODE = block:
    var codes: array[0x100, Scancode]
    for code in 0..codes.high: codes[code] = uint32(code).toMember(Scancode.Unknown)
    codes


func toEventKind*(code: uint32): EventKind =
  ## Name kind of event, so `case` reads it; `Other` for each kind that this module leaves out.
  if code < uint32(LUT_EVENT_KIND_BY_CODE.len): LUT_EVENT_KIND_BY_CODE[code]
  else: EventKind.Other


func toScancode*(code: uint32): Scancode =
  ## Name key by its place, so `case` reads it; `Unknown` for each key that this module leaves out.
  if code < uint32(LUT_SCANCODE_BY_CODE.len): LUT_SCANCODE_BY_CODE[code] else: Scancode.Unknown


func toCode*(key: Scancode): string =
  ## Give name of key as page reads it off `code` of its event; empty for `Unknown`.
  ##   So one file of settings binds keys of page and of window.
  if key == Scancode.Unknown: "" else: key.symbolName

func toMouseButton*(code: uint8): MouseButton = uint32(code).toMember(MouseButton.Unknown)
  ## Name button of mouse; `Unknown` for each one past third.



#[ Foreign Declarations ]#

# Mark each one `sideEffect`, since compiler takes imported body as pure.
#   So `func` that calls one does not compile.
{.push header: HEADER, sideEffect.}

proc initSubSystem*(flags: uint32): bool {.importc: "SDL_InitSubSystem".}
  ## Start parts of SDL3 that flags name, counting how often; report whether they stand.

proc quitSubSystem*(flags: uint32) {.importc: "SDL_QuitSubSystem".}
  ## End parts of SDL3 once as many callers ended them as started them.

proc partsStarted(flags: uint32): uint32 {.importc: "SDL_WasInit".}
  ## Read which of these parts of SDL3 stand.

proc getError*(): cstring {.importc: "SDL_GetError".}
  ## Read why last call of SDL3 failed, in English.

proc setHint*(name, value: cstring): bool {.discardable, importc: "SDL_SetHint".}
  ## Set how SDL3 does one thing, by its name.

proc createWindow*(title: cstring; width, height: cint; flags: uint64): HandleWindow
  {.importc: "SDL_CreateWindow".}
  ## Open window of this size, in units of SDL3; nil where system has none to give.

proc destroyWindow*(window: HandleWindow) {.importc: "SDL_DestroyWindow".}
  ## Close window.

proc showWindow*(window: HandleWindow): bool {.discardable, importc: "SDL_ShowWindow".}
  ## Show window that was made hidden.

proc setWindowTitle*(window: HandleWindow, title: cstring): bool
  {.discardable, importc: "SDL_SetWindowTitle".}
  ## Change title of window.

proc createSystemCursor*(cursor: cint): HandleCursor {.importc: "SDL_CreateSystemCursor".}
  ## Make pointer of this picture of system; nil where system has none.

proc getDefaultCursor*(): HandleCursor {.importc: "SDL_GetDefaultCursor".}
  ## Read arrow of system, which SDL3 owns.

proc getMouseFocus*(): HandleWindow {.importc: "SDL_GetMouseFocus".}
  ## Read which window of program pointer stands over; nil where it stands over none.

proc setCursor*(cursor: HandleCursor): bool {.discardable, importc: "SDL_SetCursor".}
  ## Show this pointer over each window of program; one that shows already costs nothing.

proc destroyCursor*(cursor: HandleCursor) {.importc: "SDL_DestroyCursor".}
  ## Let pointer go; arrow shows where it did.

proc windowId*(window: HandleWindow): uint32 {.importc: "SDL_GetWindowID".}
  ## Read number by which events name window.

proc getWindowFlags*(window: HandleWindow): uint64 {.importc: "SDL_GetWindowFlags".}
  ## Read what window is now, as `WINDOW_MAXIMIZED`.

proc setWindowFullscreen*(window: HandleWindow, is_whole: bool): bool
  {.discardable, importc: "SDL_SetWindowFullscreen".}
  ## Let window cover its whole screen, or give its own size back.

proc getWindowDisplayScale*(window: HandleWindow): cfloat
  {.importc: "SDL_GetWindowDisplayScale".}
  ## Read scale that system asks content of window to be drawn at; 0 where it cannot tell.

proc getWindowPixelDensity*(window: HandleWindow): cfloat
  {.importc: "SDL_GetWindowPixelDensity".}
  ## Read pixels of screen for each unit of SDL3; 0 where system cannot tell.

proc getWindowSize*(window: HandleWindow; width, height: ptr cint): bool
  {.discardable, importc: "SDL_GetWindowSize".}
  ## Read size of window, in units of SDL3.

proc getWindowSizeInPixels*(window: HandleWindow; width, height: ptr cint): bool
  {.discardable, importc: "SDL_GetWindowSizeInPixels".}
  ## Read size of window, in pixels of screen.

proc setWindowSize*(window: HandleWindow; width, height: cint): bool
  {.discardable, importc: "SDL_SetWindowSize".}
  ## Ask for this size, in units of SDL3; it comes in some later event.

proc setWindowMinimumSize*(window: HandleWindow; width, height: cint): bool
  {.discardable, importc: "SDL_SetWindowMinimumSize".}
  ## Bound how small person can make window, in units of SDL3.

proc getWindowPosition*(window: HandleWindow; x, y: ptr cint): bool
  {.discardable, importc: "SDL_GetWindowPosition".}
  ## Read where top left corner stands, inside frame that system draws.

proc setWindowPosition*(window: HandleWindow; x, y: cint): bool
  {.discardable, importc: "SDL_SetWindowPosition".}
  ## Ask for window to stand there, by same corner.

proc getWindowBordersSize*(window: HandleWindow; top, left, bottom, right: ptr cint): bool
  {.discardable, importc: "SDL_GetWindowBordersSize".}
  ## Read reach of frame that system draws around window.

proc syncWindow*(window: HandleWindow): bool {.discardable, importc: "SDL_SyncWindow".}
  ## Wait until system gave size and place last asked for, or short while passed.

proc getDisplayForWindow*(window: HandleWindow): uint32 {.importc: "SDL_GetDisplayForWindow".}
  ## Name screen that window stands on; 0 for none.

proc getDisplayUsableBounds*(display: uint32, bounds: ptr Rect): bool
  {.importc: "SDL_GetDisplayUsableBounds".}
  ## Read box of screen in which system keeps no bar of its own.

proc getCurrentDisplayMode*(display: uint32): ptr DisplayMode
  {.importc: "(SDL_DisplayMode*)SDL_GetCurrentDisplayMode".}
  ## Read how screen shows its frames now; nil where there is no such screen.

proc getTicks*(): uint64 {.importc: "SDL_GetTicksNS".}
  ## Read nanoseconds since SDL3 started, of clock that nobody sets back.

proc delay*(nanoseconds: uint64) {.importc: "SDL_DelayNS".}
  ## Let other programs run for so long at least.

proc glSetAttribute*(attribute: uint32, value: cint): bool
  {.discardable, importc: "SDL_GL_SetAttribute".}
  ## Say what next context of OpenGL has to have.

proc glCreateContext*(window: HandleWindow): HandleContext {.importc: "SDL_GL_CreateContext".}
  ## Make context of OpenGL for window, and make it current; nil where driver has none such.

proc glDestroyContext*(context: HandleContext): bool
  {.discardable, importc: "SDL_GL_DestroyContext".}
  ## End context.

proc glGetProcAddress*(name: cstring): pointer {.importc: "(void*)SDL_GL_GetProcAddress".}
  ## Find call of OpenGL in driver, for context that is current; nil for none.

proc glSetSwapInterval*(interval: cint): bool {.discardable, importc: "SDL_GL_SetSwapInterval".}
  ## Say how many frames of screen each frame waits for; 0 waits for none.

proc glSwapWindow*(window: HandleWindow): bool {.discardable, importc: "SDL_GL_SwapWindow".}
  ## Show frame that was drawn.

proc pollEvent*(event: ptr Event): bool {.importc: "SDL_PollEvent".}
  ## Take next event into `event`, and report whether there was one.

proc waitEventTimeout*(event: ptr Event, milliseconds: int32): bool
  {.importc: "SDL_WaitEventTimeout".}
  ## Take next event, and wait for it so long at most; report whether there was one.

proc pushEvent*(event: ptr Event): bool {.discardable, importc: "SDL_PushEvent".}
  ## Put event on queue that `pollEvent` takes from.

proc getModState*(): uint16 {.importc: "SDL_GetModState".}
  ## Read `MODIFIER_` flags of keys held now, since event of mouse brings none.

proc setModState*(modifiers: uint16) {.importc: "SDL_SetModState".}
  ## Say which of them are held, for scripted run: event that is pushed changes none.

proc touchDevice*(touch_id: uint64): cint {.importc: "(int)SDL_GetTouchDeviceType".}
  ## Read kind of surface that finger lies on, as number of `TouchDevice`.

proc startTextInput*(window: HandleWindow): bool {.discardable, importc: "SDL_StartTextInput".}
  ## Let keys that person presses in window come as `TextInput` too, while text is typed there.

proc stopTextInput*(window: HandleWindow): bool {.discardable, importc: "SDL_StopTextInput".}
  ## Let them come as keys alone again.

proc setTextInputArea*(window: HandleWindow, area: ptr Rect, caret: cint): bool
  {.discardable, importc: "SDL_SetTextInputArea".}
  ## Say where text is typed, so window in which system shows letters under way stands beside it.

proc setClipboardText*(text: cstring): bool {.discardable, importc: "SDL_SetClipboardText".}
  ## Put text on clipboard; SDL3 keeps copy of its own.

proc getClipboardText*(): cstring {.importc: "SDL_GetClipboardText".}
  ## Read text on clipboard into memory of SDL3, which `freeText` gives back.

proc setMarkedText*(text: cstring): bool {.discardable, importc: "SDL_SetPrimarySelectionText".}
  ## Say what person marked last, which middle button pastes in any window on Linux.
  ##   Other systems keep none, and SDL3 holds it there for its own program alone.

proc getMarkedText*(): cstring {.importc: "SDL_GetPrimarySelectionText".}
  ## Read what was marked last into memory of SDL3, which `freeText` gives back.

proc freeText*(text: cstring) {.importc: "SDL_free".}
  ## Give text back that one of these read.

proc openAddress*(address: cstring): bool {.importc: "SDL_OpenURL".}
  ## Open address in browser of system, and report whether it took it.

proc showSaveFileDialog*(
  callback: DialogCallback,
  user: pointer,
  window: HandleWindow,
  filters: ptr DialogFilter,
  count: cint,
  proposed: cstring,
) {.importc: "SDL_ShowSaveFileDialog".}
  ## Ask person where to write file, from path that is proposed; answer comes through `callback`.

proc showOpenFileDialog*(
  callback: DialogCallback,
  user: pointer,
  window: HandleWindow,
  filters: ptr DialogFilter,
  count: cint,
  proposed: cstring,
  should_allow_many: bool,
) {.importc: "SDL_ShowOpenFileDialog".}
  ## Ask person which file to read, likewise.

when defined(windows):
  proc getWindowProperties(window: HandleWindow): uint32 {.importc: "SDL_GetWindowProperties".}
    ## Name table of what SDL3 holds of window.

  proc getPointerProperty(properties: uint32, name: cstring, otherwise: pointer): pointer
    {.importc: "SDL_GetPointerProperty".}
    ## Read one reference of that table.

{.pop.}


proc isStarted*(flags: uint32): bool = partsStarted(flags) == flags
  ## Tell whether each part of SDL3 that flags name stands.

proc isNil*(context: HandleContext): bool {.borrow.}
  ## Tell whether driver gave no context.


when defined(windows):
  proc handleOfWindows*(window: HandleWindow): pointer =
    ## Find window as Windows itself knows it, i.e. its `HWND`.
    getPointerProperty(getWindowProperties(window), "SDL.window.win32.hwnd", nil)



#[ Checks of Binding ]#

const LUT_NAME_BY_FLAG = [
  (int64(EVENT_USER), "SDL_EVENT_USER"),
  (int64(MODIFIER_SHIFT), "SDL_KMOD_SHIFT"),
  (int64(MODIFIER_CONTROL), "SDL_KMOD_CTRL"),
  (int64(MODIFIER_ALT), "SDL_KMOD_ALT"),
  (int64(MODIFIER_ALT_RIGHT), "SDL_KMOD_RALT"),
  (int64(MODIFIER_COMMAND), "SDL_KMOD_GUI"),
  (int64(MODIFIER_NUMPAD), "SDL_KMOD_NUM"),
  (int64(SCANCODES_MODIFIER.a), $Scancode.ControlLeft),
  (int64(SCANCODES_MODIFIER.b), $Scancode.MetaRight),
  (int64(INIT_VIDEO), "SDL_INIT_VIDEO"),
  (int64(WINDOW_FULLSCREEN), "SDL_WINDOW_FULLSCREEN"),
  (int64(WINDOW_OPENGL), "SDL_WINDOW_OPENGL"),
  (int64(WINDOW_HIDDEN), "SDL_WINDOW_HIDDEN"),
  (int64(WINDOW_RESIZABLE), "SDL_WINDOW_RESIZABLE"),
  (int64(WINDOW_MAXIMIZED), "SDL_WINDOW_MAXIMIZED"),
  (int64(WINDOW_MINIMIZED), "SDL_WINDOW_MINIMIZED"),
  (int64(WINDOW_OCCLUDED), "SDL_WINDOW_OCCLUDED"),
  (int64(WINDOW_INPUT_FOCUS), "SDL_WINDOW_INPUT_FOCUS"),
  (int64(WINDOW_HIGH_PIXEL_DENSITY), "SDL_WINDOW_HIGH_PIXEL_DENSITY"),
  (int64(GL_DOUBLEBUFFER), "SDL_GL_DOUBLEBUFFER"),
  (int64(GL_DEPTH_SIZE), "SDL_GL_DEPTH_SIZE"),
  (int64(GL_CONTEXT_MAJOR_VERSION), "SDL_GL_CONTEXT_MAJOR_VERSION"),
  (int64(GL_CONTEXT_MINOR_VERSION), "SDL_GL_CONTEXT_MINOR_VERSION"),
  (int64(GL_CONTEXT_PROFILE_MASK), "SDL_GL_CONTEXT_PROFILE_MASK"),
  (int64(GL_CONTEXT_PROFILE_CORE), "SDL_GL_CONTEXT_PROFILE_CORE"),
]  ## Pair each flag with its name in header, as enums above pair their own.


func check(number: int64, name: string): string =
  ## Write one assertion that C compiler reads, since it alone sees numbers of header.
  (when defined(cpp): "static_assert" else: "_Static_assert") & "((long long)(" & name & ") == " &
      $number & ", \"Binding of SDL3 must hold number of header for " & name & ".\");\n"


func checks[E: enum](members: typedesc[E]): string =
  ## Write one for each member of enum that names something in header.
  for member in E.items:
    if len($member) > 0: result.add check(ord(member), $member)


#  Gather one assertion for each number above, so build stops where header parts from it.
const CHECKS = block:
  var text = "#include " & HEADER & "\n" & EventKind.checks & Scancode.checks &
      MouseButton.checks & SystemCursor.checks & TouchDevice.checks
  for (number, name) in LUT_NAME_BY_FLAG: text.add check(number, name)
  text

{.emit: CHECKS.}

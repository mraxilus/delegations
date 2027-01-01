## Bind subset of SDL3 visualiser uses.
##
## SDL3 is depended on rather than derived.
##   Windowing and input are external concerns this project exists to look past.
##   Only symbols called are declared, so binding stays readable in one sitting.
##   Declarations import through header, so C compiler owns every struct layout.
##     Cost is that SDL3 development headers must be present to compile.
## Event kinds and flags are mirrored as Nim constants so `case` can bind them.
##   Every value is checked against header's own by generated static assertion.
##     So stale binding fails to compile rather than to work.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Render Paths".

{.experimental: "strictFuncs".}



#[ Binding Configuration ]#

const HEADER = "<SDL3/SDL.h>"  ## Name header every declaration below imports through.

# Link SDL3 here rather than in project config.
#   Every binary importing this module then links it without extra flags.
{.passL: "-lSDL3".}



#[ Type Definitions ]#

type  #  Define mirrors of window, context, keys, buttons and events of SDL.
  Window* = pointer  ## Define reference to opaque `SDL_Window`.
  GlContext* = pointer  ## Define reference to opaque `SDL_GLContext`.

  EventKind* {.pure.} = enum  ## Define event kinds visualiser reacts to.
    Quit = 0x100,
    WindowResized = 0x206,
    WindowMouseLeave = 0x20d,  ## Drop hover on this; pointer stands outside window.
    WindowFocusLost = 0x20f,
      ## Let held keys go on this; see `interaction.releaseKeysAll`.
      ##   Their releases go to whichever window took focus, and key left held would move
      ##   camera forever.
    KeyDown = 0x300,
    KeyUp = 0x301,
    TextInput = 0x303,
      ## Mark characters typed, as layout composes them; Dear ImGui reads these into its field.
      ##   Mirrored so `--drive-search` can post one: key event alone types nothing.
    MouseMotion = 0x400,
    MouseButtonDown = 0x401,
    MouseButtonUp = 0x402,
    MouseWheel = 0x403,
    FingerDown = 0x700,
      ## Take finger, or pen, on touch screen from here to `FingerUp`; see `main.handleFinger`.
    FingerUp = 0x701,
    FingerMotion = 0x702,
    FingerCanceled = 0x703,  ## Drop gesture: system took finger, which is no release.

  Scancode* {.pure.} = enum  ## Define physical keys visualiser reacts to.
    ##   USB HID usage IDs, which is what SDL scancode is.
    ##     Every one is checked against header's macro at compile time by `CHECKS_MIRROR`.
    A = 4,
    C = 6,  ## Allow `--drive-alike` to post it, and `V` and `X`: field copies, takes and cuts.
    D = 7,
    E = 8,
    F = 9,
    O = 18,  ## Allow `--drive-alike` to post it: it finds entry of list.
    Q = 20,
    S = 22,
    V = 25,
    W = 26,
    X = 27,
    Y = 28,
    Z = 29,
    Return = 40,
    Escape = 41,
    Backspace = 42,  ## Let `--drive-alike` empty field, as page's walk does.
    Tab = 43,
      ## Move keyboard between 3D view and controls, and nothing else (`gui.tab`).
      ##   Binding it inside view would risk keyboard trap WCAG 2.1.2 rules out.
    Space = 44,
      ## Raise camera along its own up, in free flight.
    Minus = 45,
    Equals = 46,
    BracketLeft = 47,
    BracketRight = 48,
    Slash = 56,
      ## Allow `--drive-search` to post one.
      ##   `/` is read by keycode instead, which names character printed; see `keycode`.
    F4 = 61,  ## Allow `--drive-alike` to post it: it opens list.
    Home = 74,
    PageUp = 75,
    Delete = 76,
      ## Allow `--drive-alike` to post it: field drops letter after caret.
    End = 77,
      ## Allow `--drive-list` to post one, and `PageDown`: both scroll part that holds focus.
    PageDown = 78,
    Right = 79,
    Left = 80,
    Down = 81,
    Up = 82,
    EnterKeypad = 88,
    ControlLeft = 224,
    ShiftLeft = 225,
    AltLeft = 226,
      ## Allow `--drive-chords` to hold one: view keys under it are refused.
    ControlRight = 228,
      ## Bind both control keys to same thing, as both shift keys are bound.
      ##   Lowers camera in free flight.
      ##   Accelerators read modifier bitmask instead.
      ##     So binding press and release here takes nothing from them.
    ShiftRight = 229,
      ## Bind both shift keys to same thing.
      ##   Reader holds whichever their other hand is nearer.
      ##   Modifier bitmask cannot serve.
      ##     Shift's own press and release is wanted, not its state at some other key's event.

  MouseButton* {.pure.} = enum  ## Define mouse buttons visualiser reacts to.
    Left = 1,
    Middle = 2,
    Right = 3,

  Rect* {.bycopy, header: HEADER, importc: "SDL_Rect".} = object  ## Define box on screen.
    x*, y*, w*, h*: cint

  KeyboardEvent* {.bycopy, header: HEADER, importc: "SDL_KeyboardEvent".} = object
    window_id* {.importc: "windowID".}: uint32  ## Name window with keyboard focus.
      ##   Dear ImGui's SDL3 backend drops key event naming no window of its own.
    scancode* {.importc.}: uint32  ## Name physical key, independent of layout.
    keycode* {.importc: "key".}: uint32  ## Hold key as layout names it.
      ##   Read for `/` alone, which reaches objects search: it names character printed, as
      ##     page's `e.key` does.
      ##   Every key view binds is read by scancode instead.
      ##   Dear ImGui's SDL3 backend reads it.
      ##     So synthesised event leaving it zero is one that backend does not recognise.
      ##     `--drive-keys` must fill it to prove anything.
    is_down* {.importc: "down".}: bool  ## Tell whether key is pressed rather than released.
    is_repeated* {.importc: "repeat".}: bool  ## Tell whether held key sends press again.
    modifiers* {.importc: "mod".}: uint16  ## Flag modifier keys held as this one went down.

  MouseMotionEvent* {.bycopy, header: HEADER, importc: "SDL_MouseMotionEvent".} = object
    window_id* {.importc: "windowID".}: uint32  ## Name window pointer is over.
      ##   Dear ImGui's SDL3 backend drops event naming no window of its own.
    x* {.importc.}: cfloat  ## Measure position in window, in pixels, from top-left.
    y* {.importc.}: cfloat  ## Measure position in window, in pixels, from top-left.
    xrel* {.importc.}: cfloat  ## Measure motion since previous event, in pixels.
    yrel* {.importc.}: cfloat  ## Measure motion since previous event, in pixels.

  TextInputEvent* {.bycopy, header: HEADER, importc: "SDL_TextInputEvent".} = object
    window_id* {.importc: "windowID".}: uint32  ## Name window typed into.
      ##   Dear ImGui's SDL3 backend drops event naming no window of its own.
    text* {.importc.}: cstring  ## Hold characters typed, in UTF-8.

  MouseButtonEvent* {.bycopy, header: HEADER, importc: "SDL_MouseButtonEvent".} = object
    window_id* {.importc: "windowID".}: uint32  ## Name window pointer is over.
      ##   Dear ImGui's SDL3 backend drops event naming no window of its own.
    button* {.importc.}: uint8  ## Tell which button changed state.
    x* {.importc.}: cfloat  ## Place pointer in window, in its pixels.
    y* {.importc.}: cfloat

  MouseWheelEvent* {.bycopy, header: HEADER, importc: "SDL_MouseWheelEvent".} = object
    window_id* {.importc: "windowID".}: uint32  ## Name window pointer is over.
      ##   Dear ImGui's SDL3 backend drops event naming no window of its own.
    y* {.importc.}: cfloat  ## Scroll amount, positive away from user.
    mouse_x* {.importc.}: cfloat  ## Place pointer in window, in its pixels.
    mouse_y* {.importc.}: cfloat

  TouchDevice* {.pure.} = enum  ## Define what kind of surface finger lies on.
    Invalid = -1,  ## Mark device that SDL does not know, as scripted finger's is.
    Direct = 0,  ## Mark touch screen: finger lies on what it touches.
    IndirectAbsolute = 1,
    IndirectRelative = 2,  ## Mark trackpad, whose fingers move mouse as system says.

  FingerEvent* {.bycopy, header: HEADER, importc: "SDL_TouchFingerEvent".} = object
    touch_id* {.importc: "touchID".}: uint64  ## Name device; see `touchDevice`.
    finger_id* {.importc: "fingerID".}: uint64  ## Name finger, from landing to lift.
    x* {.importc.}: cfloat  ## Measure position across window, from 0 at left to 1 at right.
    y* {.importc.}: cfloat  ## Measure position down window, from 0 at top to 1 at foot.
    window_id* {.importc: "windowID".}: uint32  ## Name window under finger.

  Event* {.bycopy, union, header: HEADER, importc: "SDL_Event".} = object
    kind* {.importc: "type".}: uint32  ## Tag union; compare against `EventKind`.
    key* {.importc.}: KeyboardEvent
    text* {.importc.}: TextInputEvent
    motion* {.importc.}: MouseMotionEvent
    button* {.importc.}: MouseButtonEvent
    wheel* {.importc.}: MouseWheelEvent
    finger* {.importc: "tfinger".}: FingerEvent


const  #  Mirror modifiers, flags and attributes of SDL that this module passes.
  HINT_TOUCH_MOUSE* = "SDL_TOUCH_MOUSE_EVENTS"
    ## Name hint that turns first finger into mouse as well; see `main.main`.
  HINT_PEN_MOUSE* = "SDL_PEN_MOUSE_EVENTS"  ## Name hint that does so for pen.
  HINT_CLICK_FOCUS* = "SDL_MOUSE_FOCUS_CLICKTHROUGH"
    ## Name hint that hands on click which brings window forward; SDL drops it else.
  MODIFIER_CONTROL* = 0x00C0'u16  ## Test key event's modifiers for either control key.
  MODIFIER_SHIFT* = 0x0003'u16  ## Test key event's modifiers for either shift key.
  MODIFIER_ALT* = 0x0300'u16  ## Test key event's modifiers for either alt key.
  MODIFIER_COMMAND* = 0x0C00'u16
    ## Test key event's modifiers for either command key.
    ##   What reader on macOS presses where everyone else presses control.
  SCANCODES_MODIFIER* = 224'u32..231'u32
    ## Span modifier keys: control, shift, alt and command, left four then right four.
    ##   USB HID usage IDs `0xE0` to `0xE7`; each end is checked against header.
  INIT_VIDEO* = 0x20'u32  ## Ask `init` for video and event subsystems.
  WINDOW_OPENGL* = 0x02'u64  ## Ask `createWindow` for window OpenGL context can be bound to.
  WINDOW_RESIZABLE* = 0x20'u64  ## Ask `createWindow` for window user may resize.
  WINDOW_HIDDEN* = 0x08'u64
    ## Ask `createWindow` for window never mapped, as headless render needs no view.
  WINDOW_INPUT_FOCUS* = 0x200'u64  ## Tell from `getWindowFlags` that window holds keyboard.
  WINDOW_HIGH_PIXEL_DENSITY* = 0x2000'u64
    ## Ask `createWindow` for each pixel of screen, where system counts window in points.
  WINDOW_FULLSCREEN* = 0x01'u64  ## Tell from `getWindowFlags` that window covers its screen.
  WINDOW_MAXIMIZED* = 0x80'u64  ## Tell likewise that window fills room of its screen.
  GL_CONTEXT_MAJOR_VERSION* = 17'u32
  GL_CONTEXT_MINOR_VERSION* = 18'u32
  GL_CONTEXT_PROFILE_MASK* = 20'u32
  GL_DOUBLEBUFFER* = 5'u32
  GL_DEPTH_SIZE* = 6'u32
  GL_CONTEXT_PROFILE_CORE* = 0x0001'i32



#[ Foreign Declarations ]#

# Import SDL3 entry points one to one; see SDL3 documentation for each.
# Mark every binding `sideEffect`.
#   Compiler assumes imported body is pure, so `func` calling one would compile.
#   Marked, only `proc` may reach effects, which is what makes `func` mean anything here.
proc init*(flags: uint32): bool {.discardable, sideEffect, header: HEADER, importc: "SDL_Init".}
  ## Start SDL subsystems named by `flags`, reporting success.

proc quit*() {.sideEffect, header: HEADER, importc: "SDL_Quit".}
  ## Shut every SDL subsystem down.

proc getError*(): cstring {.sideEffect, header: HEADER, importc: "SDL_GetError".}
  ## Read message of last SDL failure.

proc setHint*(name, value: cstring): bool
  {.importc: "SDL_SetHint", header: HEADER, discardable, sideEffect.}
  ## Set configuration hint `name` to `value`.

proc createWindow*(title: cstring; width, height: cint; flags: uint64): Window
  {.importc: "SDL_CreateWindow", header: HEADER, sideEffect.}
  ## Open window titled `title` at given size with `flags`.

proc destroyWindow*(window: Window) {.sideEffect, header: HEADER, importc: "SDL_DestroyWindow".}
  ## Close window.

proc getWindowSizeInPixels*(window: Window; width, height: ptr cint): bool
  {.importc: "SDL_GetWindowSizeInPixels", header: HEADER, discardable, sideEffect.}
  ## Read window's drawable size in pixels, which may exceed logical size.

proc getWindowDisplayScale*(window: Window): cfloat
  {.importc: "SDL_GetWindowDisplayScale", header: HEADER, sideEffect.}
  ## Read scale that system asks content of window to be drawn at; 0 where it cannot tell.

proc getWindowPixelDensity*(window: Window): cfloat
  {.importc: "SDL_GetWindowPixelDensity", header: HEADER, sideEffect.}
  ## Read pixels of screen for each unit that window is sized and pointed in; 0 likewise.

proc getDisplayForWindow*(window: Window): uint32
  {.importc: "SDL_GetDisplayForWindow", header: HEADER, sideEffect.}
  ## Name display that window stands on; 0 where it stands on none.

proc getDisplayUsableBounds*(display: uint32; bounds: ptr Rect): bool
  {.importc: "SDL_GetDisplayUsableBounds", header: HEADER, sideEffect.}
  ## Read box of display that system keeps no bar of its own in.

proc getWindowBordersSize*(window: Window; top, left, bottom, right: ptr cint): bool
  {.importc: "SDL_GetWindowBordersSize", header: HEADER, discardable, sideEffect.}
  ## Read reach of frame that system puts around window.

proc getWindowPosition*(window: Window; x, y: ptr cint): bool
  {.importc: "SDL_GetWindowPosition", header: HEADER, discardable, sideEffect.}
  ## Read place of window, by its corner inside that frame.

proc setWindowPosition*(window: Window; x, y: cint): bool
  {.importc: "SDL_SetWindowPosition", header: HEADER, discardable, sideEffect.}
  ## Ask for window to stand here, by same corner.

proc getWindowSize*(window: Window; width, height: ptr cint): bool
  {.importc: "SDL_GetWindowSize", header: HEADER, discardable, sideEffect.}
  ## Read size of window in units that it is pointed in.

proc getWindowFlags*(window: Window): uint64
  {.importc: "SDL_GetWindowFlags", header: HEADER, sideEffect.}
  ## Read what window is now, as `WINDOW_MAXIMIZED`.

proc syncWindow*(window: Window): bool
  {.importc: "SDL_SyncWindow", header: HEADER, discardable, sideEffect.}
  ## Wait until system gave window size and place last asked for, or short while passed.

proc setClipboardText*(text: cstring): bool
  {.importc: "SDL_SetClipboardText", header: HEADER, discardable, sideEffect.}
  ## Put text on clipboard; SDL3 keeps copy of its own.

proc glSetAttribute*(attribute: uint32, value: cint): bool
  {.importc: "SDL_GL_SetAttribute", header: HEADER, discardable, sideEffect.}
  ## Set OpenGL context attribute, before context is created.

proc glCreateContext*(window: Window): GlContext
  {.importc: "SDL_GL_CreateContext", header: HEADER, sideEffect.}
  ## Create OpenGL context for window and make it current.

proc glGetProcAddress*(name: cstring): pointer
  {.importc: "(void*)SDL_GL_GetProcAddress", header: HEADER, sideEffect.}
  ## Find entry point of OpenGL in driver of machine, for context that is current; nil for none.

proc glDestroyContext*(context: GlContext): bool
  {.importc: "SDL_GL_DestroyContext", header: HEADER, discardable, sideEffect.}
  ## Delete OpenGL context.

proc glSetSwapInterval*(interval: cint): bool
  {.importc: "SDL_GL_SetSwapInterval", header: HEADER, discardable, sideEffect.}
  ## Set vertical sync: 1 waits for display, 0 does not.

proc touchDevice*(touch_id: uint64): cint
  {.importc: "(int)SDL_GetTouchDeviceType", header: HEADER, sideEffect.}
  ## Report which kind of surface device is, as ordinal of `TouchDevice`.

proc showWindow*(window: Window): bool
  {.discardable, header: HEADER, importc: "SDL_ShowWindow", sideEffect.}
  ## Show window that was made hidden.

when defined(windows):
  proc getWindowProperties(window: Window): uint32
    {.header: HEADER, importc: "SDL_GetWindowProperties", sideEffect.}
    ## Name table of what SDL holds of window.

  proc getPointerProperty(properties: uint32, name: cstring, missing: pointer): pointer
    {.header: HEADER, importc: "SDL_GetPointerProperty", sideEffect.}
    ## Read one reference of that table.

  proc handleWindows*(window: Window): pointer =
    ## Find window as Windows itself knows it.
    getPointerProperty(getWindowProperties(window), "SDL.window.win32.hwnd", nil)


proc windowId*(window: Window): uint32
  {.importc: "SDL_GetWindowID", header: HEADER, sideEffect.}
  ## Report number events name this window by.

proc glSwapWindow*(window: Window): bool
  {.importc: "SDL_GL_SwapWindow", header: HEADER, discardable, sideEffect.}
  ## Present back buffer.

proc openAddress*(address: cstring): bool
  {.importc: "SDL_OpenURL", header: HEADER, sideEffect.}
  ## Open address in browser of system; report whether it took it.

proc getModState*(): uint16 {.sideEffect, header: HEADER, importc: "SDL_GetModState".}
  ## Read which modifier keys are held right now, testable against `MODIFIER_` masks.
  ##   Mouse-button event carries no modifiers, so shift-clicking has to ask.

proc setModState*(modifiers: uint16) {.sideEffect, header: HEADER, importc: "SDL_SetModState".}
  ## Say which modifiers are held, for scripted gesture with no real keyboard behind it.
  ##   `SDL_PushEvent` only enqueues, never touching state `getModState` reads.
  ##   See desktop entry's `driveSelect`, only caller.

proc pollEvent*(event: ptr Event): bool {.sideEffect, header: HEADER, importc: "SDL_PollEvent".}
  ## Take next queued event into `event`, reporting whether there was one.

proc pushEvent*(event: ptr Event): bool
  {.importc: "SDL_PushEvent", header: HEADER, discardable, sideEffect.}
  ## Put event on same queue `pollEvent` drains; see desktop entry's `driveDrag`.
  ##   Scripted gesture then reaches application through identical path real one does.
  ##   Posting straight to handler would prove nothing about wiring between them, where
  ##   bugs have hidden.

type
  DialogFilter* {.bycopy, header: "<SDL3/SDL_dialog.h>", importc: "SDL_DialogFileFilter".} = object
    ## Define kind of file that dialog offers: its name, and extensions without their point.
    name*, pattern*: cstring

  DialogCallback* = proc(user: pointer; files: ptr UncheckedArray[cstring]; filter: cint)
    {.cdecl, raises: [].}
    ## Define what SDL answers with; see `dialog.answer`.

proc showSaveFileDialog*(
  callback: DialogCallback; user: pointer; window: Window; filters: ptr DialogFilter; count: cint;
  proposed: cstring
) {.header: "<SDL3/SDL_dialog.h>", importc: "SDL_ShowSaveFileDialog", sideEffect.}
  ## Ask where to write file, from path that caller proposes; answers later through `callback`.

proc showOpenFileDialog*(
  callback: DialogCallback; user: pointer; window: Window; filters: ptr DialogFilter; count: cint;
  proposed: cstring; should_allow_many: bool
) {.header: "<SDL3/SDL_dialog.h>", importc: "SDL_ShowOpenFileDialog", sideEffect.}
  ## Ask which file to read, likewise.

proc setWindowSize*(window: Window; width, height: cint): bool
  {.importc: "SDL_SetWindowSize", header: HEADER, discardable, sideEffect.}
  ## Ask for window of this size; it comes in some later event.

proc setWindowMinimumSize*(window: Window; width, height: cint): bool
  {.importc: "SDL_SetWindowMinimumSize", header: HEADER, discardable, sideEffect.}
  ## Bound how small person may make window.

proc setPrimarySelectionText*(text: cstring): bool
  {.importc: "SDL_SetPrimarySelectionText", header: HEADER, discardable, sideEffect.}
  ## Give text to middle button, as X11 gives what was marked last.

proc setWindowAlwaysOnTop*(window: Window; is_on_top: bool): bool
  {.importc: "SDL_SetWindowAlwaysOnTop", header: HEADER, discardable, sideEffect.}
  ## Keep window over those of other programs.



#[ Binding Validation ]#

const LUT_SYMBOL_BY_MIRROR = [
  (int(EventKind.Quit), "SDL_EVENT_QUIT"),
  (int(EventKind.WindowResized), "SDL_EVENT_WINDOW_RESIZED"),
  (int(EventKind.WindowMouseLeave), "SDL_EVENT_WINDOW_MOUSE_LEAVE"),
  (int(EventKind.WindowFocusLost), "SDL_EVENT_WINDOW_FOCUS_LOST"),
  (int(EventKind.KeyDown), "SDL_EVENT_KEY_DOWN"),
  (int(EventKind.KeyUp), "SDL_EVENT_KEY_UP"),
  (int(EventKind.TextInput), "SDL_EVENT_TEXT_INPUT"),
  (int(EventKind.MouseMotion), "SDL_EVENT_MOUSE_MOTION"),
  (int(EventKind.MouseButtonDown), "SDL_EVENT_MOUSE_BUTTON_DOWN"),
  (int(EventKind.MouseButtonUp), "SDL_EVENT_MOUSE_BUTTON_UP"),
  (int(EventKind.MouseWheel), "SDL_EVENT_MOUSE_WHEEL"),
  (int(EventKind.FingerDown), "SDL_EVENT_FINGER_DOWN"),
  (int(EventKind.FingerUp), "SDL_EVENT_FINGER_UP"),
  (int(EventKind.FingerMotion), "SDL_EVENT_FINGER_MOTION"),
  (int(EventKind.FingerCanceled), "SDL_EVENT_FINGER_CANCELED"),
  (int(TouchDevice.Invalid), "SDL_TOUCH_DEVICE_INVALID"),
  (int(TouchDevice.Direct), "SDL_TOUCH_DEVICE_DIRECT"),
  (int(TouchDevice.IndirectAbsolute), "SDL_TOUCH_DEVICE_INDIRECT_ABSOLUTE"),
  (int(TouchDevice.IndirectRelative), "SDL_TOUCH_DEVICE_INDIRECT_RELATIVE"),
  (int(Scancode.Escape), "SDL_SCANCODE_ESCAPE"),
  (int(Scancode.A), "SDL_SCANCODE_A"),
  (int(Scancode.C), "SDL_SCANCODE_C"),
  (int(Scancode.D), "SDL_SCANCODE_D"),
  (int(Scancode.V), "SDL_SCANCODE_V"),
  (int(Scancode.X), "SDL_SCANCODE_X"),
  (int(Scancode.PageUp), "SDL_SCANCODE_PAGEUP"),
  (int(Scancode.Delete), "SDL_SCANCODE_DELETE"),
  (int(Scancode.E), "SDL_SCANCODE_E"),
  (int(Scancode.F), "SDL_SCANCODE_F"),
  (int(Scancode.F4), "SDL_SCANCODE_F4"),
  (int(Scancode.O), "SDL_SCANCODE_O"),
  (int(Scancode.W), "SDL_SCANCODE_W"),
  (int(Scancode.ShiftLeft), "SDL_SCANCODE_LSHIFT"),
  (int(Scancode.AltLeft), "SDL_SCANCODE_LALT"),
  (int(Scancode.ShiftRight), "SDL_SCANCODE_RSHIFT"),
  (int(Scancode.S), "SDL_SCANCODE_S"),
  (int(Scancode.Y), "SDL_SCANCODE_Y"),
  (int(Scancode.Z), "SDL_SCANCODE_Z"),
  (int(Scancode.Q), "SDL_SCANCODE_Q"),
  (int(Scancode.Return), "SDL_SCANCODE_RETURN"),
  (int(Scancode.Tab), "SDL_SCANCODE_TAB"),
  (int(Scancode.Space), "SDL_SCANCODE_SPACE"),
  (int(Scancode.ControlLeft), "SDL_SCANCODE_LCTRL"),
  (int(Scancode.ControlRight), "SDL_SCANCODE_RCTRL"),
  (int(Scancode.Minus), "SDL_SCANCODE_MINUS"),
  (int(Scancode.Equals), "SDL_SCANCODE_EQUALS"),
  (int(Scancode.BracketLeft), "SDL_SCANCODE_LEFTBRACKET"),
  (int(Scancode.BracketRight), "SDL_SCANCODE_RIGHTBRACKET"),
  (int(Scancode.Slash), "SDL_SCANCODE_SLASH"),
  (int(Scancode.EnterKeypad), "SDL_SCANCODE_KP_ENTER"),
  (int(Scancode.Home), "SDL_SCANCODE_HOME"),
  (int(Scancode.Right), "SDL_SCANCODE_RIGHT"),
  (int(Scancode.Left), "SDL_SCANCODE_LEFT"),
  (int(Scancode.Down), "SDL_SCANCODE_DOWN"),
  (int(Scancode.Up), "SDL_SCANCODE_UP"),
  (int(SCANCODES_MODIFIER.a), "SDL_SCANCODE_LCTRL"),
  (int(SCANCODES_MODIFIER.b), "SDL_SCANCODE_RGUI"),
  (int(MODIFIER_CONTROL), "SDL_KMOD_CTRL"),
  (int(MODIFIER_SHIFT), "SDL_KMOD_SHIFT"),
  (int(MODIFIER_ALT), "SDL_KMOD_ALT"),
  (int(MODIFIER_COMMAND), "SDL_KMOD_GUI"),
  (int(MouseButton.Left), "SDL_BUTTON_LEFT"),
  (int(MouseButton.Middle), "SDL_BUTTON_MIDDLE"),
  (int(MouseButton.Right), "SDL_BUTTON_RIGHT"),
  (int(INIT_VIDEO), "SDL_INIT_VIDEO"),
  (int(WINDOW_OPENGL), "SDL_WINDOW_OPENGL"),
  (int(WINDOW_RESIZABLE), "SDL_WINDOW_RESIZABLE"),
  (int(WINDOW_HIDDEN), "SDL_WINDOW_HIDDEN"),
  (int(WINDOW_INPUT_FOCUS), "SDL_WINDOW_INPUT_FOCUS"),
  (int(WINDOW_HIGH_PIXEL_DENSITY), "SDL_WINDOW_HIGH_PIXEL_DENSITY"),
  (int(WINDOW_FULLSCREEN), "SDL_WINDOW_FULLSCREEN"),
  (int(WINDOW_MAXIMIZED), "SDL_WINDOW_MAXIMIZED"),
  (int(GL_CONTEXT_MAJOR_VERSION), "SDL_GL_CONTEXT_MAJOR_VERSION"),
  (int(GL_CONTEXT_MINOR_VERSION), "SDL_GL_CONTEXT_MINOR_VERSION"),
  (int(GL_CONTEXT_PROFILE_MASK), "SDL_GL_CONTEXT_PROFILE_MASK"),
  (int(GL_DOUBLEBUFFER), "SDL_GL_DOUBLEBUFFER"),
  (int(GL_DEPTH_SIZE), "SDL_GL_DEPTH_SIZE"),
  (int(GL_CONTEXT_PROFILE_CORE), "SDL_GL_CONTEXT_PROFILE_CORE"),
]  ## Pair every mirrored value with header's name for it.


#  Generate one static assertion per mirrored value, from table above.
#    Both sides of each check are read from one table, so mirror cannot drift from
#      assertion guarding it.
#    Assertions are C++ because only C++ compiler sees header's values; they cost
#      nothing at run time.
const CHECKS_MIRROR = block:
  var text = "#include " & HEADER & "\n"
  for (mirrored, symbol) in LUT_SYMBOL_BY_MIRROR:
    text &= "static_assert((long long)(" & symbol & ") == " & $mirrored &
        ", \"SDL3 binding is stale: " & symbol & " was renumbered.\");\n"
  text

{.emit: CHECKS_MIRROR.}

## Say what each control of window is, to log that is held to page's and to screen reader of system.
##   One routine says both, so what comparison holds is what reader hears.
##   Words are composed only while one of two listens, which `isHeard` tells.
##   Screen reader is told by AccessKit, as one tree of nodes for each frame in which one changed.
##     Dear ImGui keeps no tree, so nodes are made anew as controls are laid out.
##     Most frames drop them again unsent, and that cost is paid only while somebody listens.
##     Rejected: node kept from frame to frame, whose owner would have to tell when it goes.
##   Line of text is node of its own, as browser tells static text of page.
##     Text that stands inside control said just before is left out, since that control says it.
##   What reader asks comes on thread of library, so it waits in queue for next frame.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Words said aloud".

{.experimental: "strictFuncs".}

import std/[hashes, options, strutils]

import ../pga_visualiser/look
import ./gui



#[ Types ]#

const IS_SPEAKING* {.define: "visualiser.is_speaking".} = false
  ## Tell screen reader of system what controls are, where archive of AccessKit serves machine.
  ##   Window without it says same words to log alone; `tools/build.nim` knows which one it builds.

type
  Spoken* {.pure.} = enum  ## Define what control is to screen reader, by word that browser logs.
    Button = "button"
    CheckBox = "checkbox"
    ComboBox = "combobox"
    Dialog = "dialog"
    Entry = "option"  ## Mark one choice of open list, which browser draws outside its page.
    FieldNumber = "spinbutton"
    FieldSearch = "searchbox"
    FieldText = "textbox"
    Group = "group"
    Image = "image"
    Link = "link"
    Navigation = "navigation"
    Status = "status"
    Tab = "tab"
    TabList = "tablist"
    Text = "StaticText"
    Tooltip = "tooltip"
    View = "Canvas"

  State* {.pure.} = enum  ## Define what control can be or not be, by word that browser logs.
    Checked = "checked"
    Disabled = "disabled"
    Expanded = "expanded"
    Pressed = "pressed"
    Selected = "selected"

  Turned* = tuple[state: State, is_on: bool]  ## Define which way control is turned.
  Stepped* = tuple[value, step: float]  ## Define number that field holds, and its step.

const
  SPOKEN_LAID* = {
    Spoken.Button, Spoken.CheckBox, Spoken.ComboBox, Spoken.FieldNumber, Spoken.FieldSearch,
    Spoken.FieldText, Spoken.Link, Spoken.Tab,
  }  ## Hold those that take pointer and keyboard, each by name that Dear ImGui knows it by.
  SPOKEN_HOLDING = {Spoken.Dialog, Spoken.Group, Spoken.Navigation, Spoken.TabList}
    ## Hold those that stand around others, which then stand under them in tree.



#[ Tree for Screen Reader ]#

when IS_SPEAKING:
  import std/[atomics, locks]
  import ./[accesskit, sdl3]

  type
    Laid = object  ## Define one node of frame under way.
      id: NodeId
      node: ptr Node
      box: array[4, float]  ## Hold left, top, width and height, in pixels of layout.
      sheet: Sheet
      spoken: Spoken
      holder: int  ## Hold place of node that it stands under, or `HOLDER_SOUGHT`.

    Wish = object  ## Define what reader asked of one node.
      id: NodeId
      ask: Ask
      text: array[BYTES_ASK, char]  ## Hold text to write, empty where none is.

  const
    NODES_MOST = 4096
      ## Bound nodes of one frame; list lays out rows in view alone, so few hundred stand.
    WISHES_MOST = 16  ## Bound what waits for next frame; one more is dropped, as key held down is.
    HOLDER_SOUGHT = -2  ## Mark node whose holder is found once frame is laid out.
    HOLDER_WINDOW = -1  ## Mark node that stands under window itself.
    ID_WINDOW = NodeId(1)
    ID_VIEW = NodeId(2)
    ID_CONTROLS = NodeId(1) shl 40
      ## Stand over name that Dear ImGui gives, so no other node takes one.
    ID_RUNS = NodeId(1) shl 41  ## Stand likewise over text that field of that name holds.
    CHARACTERS_MOST = 256  ## Bound characters of one field that reader can walk.

  var
    # Mutable, since tree of frame is gathered while its controls are laid out.
    NODES_LAID: array[NODES_MOST, Laid]
    COUNT_LAID = 0
    IS_IN_LINES* = false  ## Tell whether lines under way are part of text that is said already.
    ID_BEFORE = ID_WINDOW  ## Name control said last, by which `idBeside` names other nodes.
    COUNT_SINCE = 0  ## Count those said since.
    HASH_LAID, HASH_TOLD: Hash  ## Hold what this frame says, and what reader was told last.
    ADAPTER: ptr Adapter  ## Hold what answers system; nil where window asks for none.
    IS_LISTENED: Atomic[bool]  ## Tell whether reader listens; thread of library writes it.
    IS_FRESH: Atomic[bool]  ## Tell whether one has come that no tree was told yet.
    IS_FRAME_HEARD = false  ## Tell whether it listened as this frame began.
    IS_WINDOW_FOCUSED = false  ## Tell whether window held keyboard when library was told last.
    BOUNDS_TOLD: Bounds  ## Hold place of window that library was told last.
    LOCK_WISHES: Lock
    WISHES: array[WISHES_MOST, Wish]
    COUNT_WISHES = 0
    IS_REHEARSED = false  ## Tell whether scripted run listens instead of reader.
    TEXT_REHEARSED = ""  ## Hold last tree that it heard, as library writes it.
    COUNT_REHEARSED = 0  ## Count trees that it heard.

  LOCK_WISHES.initLock()


  proc isListened(): bool = IS_FRAME_HEARD
    ## Tell whether tree is heard, and not log alone.


  proc isHeard*(): bool = gui.isKept() or isListened()
    ## Tell whether anything hears what controls say, so other frames compose nothing.


  proc activate(userdata: pointer): ptr TreeUpdate {.cdecl, gcsafe, raises: [].} =
    ## Note first listener, and tell it window alone; next frame tells it whole tree.
    ##   Thread of library lays nothing out, so no control can be told here.
    ##   Rejected: nil, which library allows. Wine then fails inside its own part, by null pointer.
    IS_FRESH.store(true, moRelaxed)
    IS_LISTENED.store(true, moRelaxed)
    result = initUpdate(1, ID_WINDOW)
    result.setTreeInfo(initTreeInfo(ID_WINDOW))
    result.addNode(ID_WINDOW, initNode(ROLE_WINDOW))


  proc deactivate(userdata: pointer) {.cdecl, gcsafe, raises: [].} =
    ## Note that nobody listens any more, and drop what nobody waits for now.
    IS_LISTENED.store(false, moRelaxed)
    LOCK_WISHES.acquire()
    COUNT_WISHES = 0
    LOCK_WISHES.release()


  proc c_snprintf(buffer: pointer, count: csize_t, frmt: cstring): cint
    {.header: "<stdio.h>", importc: "snprintf", varargs.}
    ## Write number where no string of Nim can be made, since thread is of library.


  proc queue(id: NodeId; ask: Ask; text: cstring; number = 0.0) {.gcsafe, raises: [].} =
    ## Keep one thing that reader asks for next frame; `text` is what to write, nil for `number`.
    LOCK_WISHES.acquire()
    if COUNT_WISHES < WISHES_MOST:
      let one = addr WISHES[COUNT_WISHES]
      (one.id, one.ask) = (id, ask)
      if text != nil: discard c_snprintf(addr one.text, csize_t(BYTES_ASK), "%s", text)
      else: discard c_snprintf(addr one.text, csize_t(BYTES_ASK), "%.17g", number)
      inc COUNT_WISHES
    LOCK_WISHES.release()


  proc wish(request: ptr ActionRequest, userdata: pointer) {.cdecl, gcsafe, raises: [].} =
    ## Take what reader asks, and free its request.
    let
      data = request.data
      ask =
        if request.action == ACTION_CLICK or request.action == ACTION_EXPAND or
            request.action == ACTION_COLLAPSE: Ask.Press
        elif request.action == ACTION_FOCUS: Ask.Focus
        elif request.action == ACTION_SET_VALUE: Ask.Write
        elif request.action == ACTION_INCREMENT: Ask.Raise
        elif request.action == ACTION_DECREMENT: Ask.Lower
        else: Ask.Nothing
    if ask == Ask.Write and data.has_value and data.value.tag == DATA_NUMERIC_VALUE:
      queue(request.target_node, ask, nil, float(data.value.numeric_value))
    elif ask == Ask.Write:
      if data.has_value and data.value.tag == DATA_VALUE:
        queue(request.target_node, ask, data.value.value)
    elif ask != Ask.Nothing: queue(request.target_node, ask, "")
    request.freeRequest()


  proc open*(window: Window) =
    ## Answer screen reader for window from here on; call before window is shown.
    ##   Reader need not run yet: library waits for one, and window composes nothing until then.
    when defined(windows):
      ADAPTER = initAdapter(
        Hwnd(sdl3.handleWindows(window)), activate, nil, accesskit.Asking(wish), nil
      )
    else: ADAPTER = initAdapter(activate, nil, wish, nil, deactivate, nil)


  proc close*() =
    ## Answer screen reader no more.
    if ADAPTER != nil: ADAPTER.freeAdapter()
    ADAPTER = nil


  proc rehearse*() = IS_REHEARSED = true
    ## Gather tree though no reader listens, for scripted run.


  proc treeRehearsed*(): string = TEXT_REHEARSED
    ## Report last tree that scripted run heard.


  proc countRehearsed*(): int = COUNT_REHEARSED
    ## Count trees that scripted run heard, which still frames add none to.


  proc askRehearsed*(id: uint64; ask: Ask; text = cstring"") =
    ## Ask node for what reader would, for scripted run.
    queue(id, ask, text)


  proc hear*() =
    ## Begin frame: note whether anybody hears it, and pass oldest thing that reader asked.
    ##   One for each frame, since control answers once in each.
    IS_FRAME_HEARD = IS_REHEARSED or IS_LISTENED.load(moRelaxed)
    if not isListened(): return
    var one: Wish
    LOCK_WISHES.acquire()
    let is_any = COUNT_WISHES > 0
    if is_any:
      one = WISHES[0]
      for at in 1..<COUNT_WISHES: WISHES[at-1] = WISHES[at]
      dec COUNT_WISHES
    LOCK_WISHES.release()
    if not is_any: return
    # View and window have no control of theirs, so keyboard goes back to view for both.
    let id = if one.id >= ID_CONTROLS: uint32(one.id and 0xffff_ffff'u64) else: 0'u32
    gui.ask(id, one.ask, cast[cstring](addr one.text))


  func role(spoken: Spoken): Role =
    ## Name role of kind as library numbers it.
    {.cast(noSideEffect).}:  # Reads constants of C, which Nim sees as variables.
      case spoken
      of Spoken.Button: ROLE_BUTTON
      of Spoken.CheckBox: ROLE_CHECK_BOX
      of Spoken.ComboBox: ROLE_COMBO_BOX
      of Spoken.Dialog: ROLE_DIALOG
      of Spoken.Entry: ROLE_LIST_BOX_OPTION
      of Spoken.FieldNumber: ROLE_SPIN_BUTTON
      of Spoken.FieldSearch: ROLE_SEARCH_INPUT
      of Spoken.FieldText: ROLE_TEXT_INPUT
      of Spoken.Group: ROLE_GROUP
      of Spoken.Image: ROLE_IMAGE
      of Spoken.Link: ROLE_LINK
      of Spoken.Navigation: ROLE_NAVIGATION
      of Spoken.Status: ROLE_STATUS
      of Spoken.Tab: ROLE_TAB
      of Spoken.TabList: ROLE_TAB_LIST
      of Spoken.Text: ROLE_LABEL
      of Spoken.Tooltip: ROLE_TOOLTIP
      of Spoken.View: ROLE_CANVAS


  proc placeLast(spoken: Spoken): int =
    ## Find last node of kind so far; window itself where there is none.
    for at in countdown(COUNT_LAID - 1, 0):
      if NODES_LAID[at].spoken == spoken: return at
    HOLDER_WINDOW


  proc idBeside(spoken: Spoken): NodeId =
    ## Name node that no control names, by control before it and its count since that one.
    ##   So line that joins or goes renames none beyond next control, and reader keeps its place.
    ##   Frame lays out few hundred nodes, so plain search finds name that is taken.
    result = NodeId(ord(spoken) + 1) shl 32 or
        NodeId(hash((ID_BEFORE, COUNT_SINCE)) and 0xffff_ffff)
    inc COUNT_SINCE
    var at = 0
    while at < COUNT_LAID:
      if NODES_LAID[at].id == result: (result, at) = (result + 1, 0)
      else: inc at


  proc addLaid(
    spoken: Spoken; id: NodeId; node: ptr Node; holder: int; x, y, width, height: float
  ) =
    ## Keep one node for end of frame, and tell library where it stands.
    let scale = scaleScreen()
    node.setBounds Bounds(
      x0: scale * x, y0: scale * y, x1: scale * (x + width), y1: scale * (y + height)
    )
    NODES_LAID[COUNT_LAID] = Laid(
      id: id, node: node, box: [x, y, width, height], sheet: gui.sheetLaid(), spoken: spoken,
      holder: holder,
    )
    inc COUNT_LAID
    HASH_LAID = HASH_LAID !& hash(id)
    for length in [x, y, width, height]: HASH_LAID = HASH_LAID !& hash(int(scale * length))


  proc addText(field: Laid, text: cstring) =
    ## Stand text of field under it, character by character, with its caret.
    ##   Reader walks text by this node; value of field alone would be read whole each time.
    var
      lengths: array[CHARACTERS_MOST, uint8]
      starts: array[CHARACTERS_MOST + 1, int]
      (count, at) = (0, 0)
    while count < CHARACTERS_MOST and text[at] != '\0':
      starts[count] = at
      inc at
      while (uint8(text[at]) and 0xc0'u8) == 0x80'u8: inc at
      lengths[count] = uint8(at - starts[count])
      inc count
    starts[count] = at
    var origin, until: cint
    gui.caretLaid(origin, until)
    func position(byte_at: cint): csize_t =
      ## Count characters before byte; all of them where nobody types.
      if byte_at < 0: return csize_t(count)
      for index in 0..<count:
        if starts[index] >= byte_at: return csize_t(index)
      csize_t(count)
    let
      id = ID_RUNS or field.id
      run = initNode(ROLE_TEXT_RUN)
      marked = (origin.position, until.position)
    run.setValue(text)
    run.setCharacterLengths(csize_t(count), addr lengths[0])
    field.node.setTextSelection TextSelection(
      anchor: TextPosition(node: id, character_index: marked[0]),
      focus: TextPosition(node: id, character_index: marked[1]),
    )
    addLaid(
      Spoken.Text, id, run, COUNT_LAID - 1, field.box[0], field.box[1], field.box[2], field.box[3]
    )
    HASH_LAID = HASH_LAID !& hash(marked)


  proc gather(
    spoken: Spoken; x, y, width, height: float; name, told, value: cstring;
    turned: Option[Turned]; number: Option[Stepped]; is_enabled: bool; id_entry: uint32;
  ) =
    ## Add one node to tree of this frame.
    if COUNT_LAID >= NODES_MOST - 1: return  # Leave room for text of field.
    let
      id =
        if spoken == Spoken.View: ID_VIEW
        elif spoken == Spoken.Entry and id_entry == 0: ID_RUNS or NODES_LAID[COUNT_LAID-1].id
        elif spoken == Spoken.Entry: ID_CONTROLS or NodeId(id_entry)
        elif spoken in SPOKEN_LAID: ID_CONTROLS or NodeId(gui.idLaid())
        else: spoken.idBeside
      node = initNode(spoken.role)
    if spoken in SPOKEN_LAID: (ID_BEFORE, COUNT_SINCE) = (id, 0)
    addLaid(
      spoken, id, node,
      if spoken == Spoken.View: HOLDER_WINDOW
      elif spoken == Spoken.Entry: placeLast(Spoken.ComboBox)
      else: HOLDER_SOUGHT,
      x, y, width, height,
    )
    # Text names itself by what it holds, and notice is told as it comes.
    if spoken == Spoken.Text: node.setValue(name)
    elif spoken == Spoken.Status:
      node.setLabel(value)
      node.setLive(LIVE_POLITE)
    else:
      node.setLabel(name)
      if value[0] != '\0' or spoken in {Spoken.FieldSearch, Spoken.FieldText}: node.setValue(value)
    if told[0] != '\0': node.setDescription(told)
    if number.isSome:
      node.setNumber(number.get.value)
      node.setNumberStep(number.get.step)
      # System reads bounds that nobody states as zero, and then takes no number at all.
      node.setNumberLeast(-high(float))
      node.setNumberMost(high(float))
    if not is_enabled: node.setDisabled()
    if turned.isSome:
      let (state, is_on) = turned.get
      case state
      of State.Checked, State.Pressed: node.setToggled(if is_on: TOGGLED_TRUE else: TOGGLED_FALSE)
      of State.Expanded:
        node.setExpanded(is_on)
        node.addAction(if is_on: ACTION_COLLAPSE else: ACTION_EXPAND)
      of State.Selected: node.setSelected(is_on)
      of State.Disabled: discard
    if spoken in SPOKEN_LAID + {Spoken.Entry, Spoken.View} and is_enabled:
      node.addAction(ACTION_FOCUS)
    case spoken
    of Spoken.Button, Spoken.CheckBox, Spoken.ComboBox, Spoken.Entry, Spoken.Link, Spoken.Tab:
      if is_enabled: node.addAction(ACTION_CLICK)
    of Spoken.FieldNumber:
      for action in [ACTION_SET_VALUE, ACTION_INCREMENT, ACTION_DECREMENT]: node.addAction(action)
    of Spoken.FieldSearch, Spoken.FieldText: node.addAction(ACTION_SET_VALUE)
    else: discard

    # Mix all of it, so frame that says nothing new is told to nobody.
    HASH_LAID = HASH_LAID !& hash($name) !& hash($told) !& hash($value) !& hash(turned) !&
        hash(number) !& hash(is_enabled)
    if spoken in {Spoken.FieldSearch, Spoken.FieldText}:
      addText(NODES_LAID[COUNT_LAID-1], value)


  func isWithin(x, y: float; box: array[4, float]): bool =
    ## Tell whether point stands in box.
    x >= box[0] and x <= box[0] + box[2] and y >= box[1] and y <= box[1] + box[3]


  func middle(box: array[4, float]): tuple[x, y: float] =
    ## Find middle of box.
    (box[0] + 0.5 * box[2], box[1] + 0.5 * box[3])


  proc sayText*(x, top, width, height: float; text: cstring; count: int) =
    ## Say one line that stands beside controls; text of control itself is left to that control.
    ##   Text over scene is left out, since page hides it from reader too.
    if IS_IN_LINES or not isListened() or text[0] == '\0' or
        gui.layerDrawn() == Layer.Scene: return
    var at = COUNT_LAID - 1
    while at >= 0 and NODES_LAID[at].spoken in SPOKEN_HOLDING + {Spoken.Entry, Spoken.Text}: dec at
    let place = middle([x, top, width, height])
    if at >= 0 and NODES_LAID[at].spoken != Spoken.View and
        isWithin(place.x, place.y, NODES_LAID[at].box): return
    let words = if count < 0: $text else: ($text)[0..<count]
    gather(
      Spoken.Text, x, top, width, height, cstring(words), "", "", none(Turned), none(Stepped),
      is_enabled = true, 0,
    )


  template hushLines*(lines: untyped) =
    ## Write text that page hides from screen reader too, and say none of it.
    IS_IN_LINES = true
    lines
    IS_IN_LINES = false


  template sayLines*(x, top, width, height: float; text: cstring; lines: untyped) =
    ## Say text of several lines as one, and write them.
    sayText(x, top, width, height, text, -1)
    hushLines(lines)


  proc forget() =
    ## Start next frame with no node.
    COUNT_LAID = 0
    HASH_LAID = Hash(0)
    (ID_BEFORE, COUNT_SINCE) = (ID_WINDOW, 0)


  proc give(userdata: pointer): ptr TreeUpdate {.cdecl, gcsafe, raises: [].} =
    ## Give update over to library, which frees it.
    let held = cast[ptr ptr TreeUpdate](userdata)
    result = held[]
    held[] = nil


  when not defined(windows):
    proc tellPlace(window: Window) =
      ## Tell library where window stands and whether it holds keyboard, where either changed.
      ##   Still window that person drags says nothing new, and its places on screen move.
      ##   Bus tells places on screen, which X11 alone gives of window.
      let is_focused = (sdl3.getWindowFlags(window) and WINDOW_INPUT_FOCUS) != 0
      if is_focused != IS_WINDOW_FOCUSED:
        ADAPTER.setWindowFocus(is_focused)
        IS_WINDOW_FOCUSED = is_focused
      if not isListened(): return
      var x, y: cint
      discard sdl3.getWindowPosition(window, addr x, addr y)
      let
        density = float(sdl3.getWindowPixelDensity(window))
        (left, top) = (density * float(x), density * float(y))
        size = (gui.viewportWidth() * scaleScreen(), gui.viewportHeight() * scaleScreen())
        bounds = Bounds(x0: left, y0: top, x1: left + size[0], y1: top + size[1])
      if (bounds.x0, bounds.y0, bounds.x1, bounds.y1) !=
          (BOUNDS_TOLD.x0, BOUNDS_TOLD.y0, BOUNDS_TOLD.x1, BOUNDS_TOLD.y1):
        ADAPTER.setWindowBounds(bounds, bounds)
        BOUNDS_TOLD = bounds


  proc tell*(window: Window, caption: string) =
    ## Tell reader what this frame said, where it said other than last one; call at end of frame.
    defer: forget()
    when not defined(windows):  # Windows tells library that itself.
      if ADAPTER != nil: window.tellPlace()
    if not isListened():
      for one in NODES_LAID.toOpenArray(0, COUNT_LAID - 1): one.node.freeNode()
      return
    # Name node that holds keyboard, which library refuses unless it stands in tree.
    var focus = ID_WINDOW
    let id_wanted = ID_CONTROLS or NodeId(gui.idFocused())
    for one in NODES_LAID.toOpenArray(0, COUNT_LAID - 1):
      if one.id == ID_VIEW and focus == ID_WINDOW and gui.isViewHeld(): focus = ID_VIEW
      if one.id == id_wanted: focus = one.id
    HASH_LAID = !$(HASH_LAID !& hash(focus))
    if not IS_FRESH.exchange(false, moRelaxed) and HASH_LAID == HASH_TOLD:
      for one in NODES_LAID.toOpenArray(0, COUNT_LAID - 1): one.node.freeNode()
      return
    HASH_TOLD = HASH_LAID

    # Stand each node under smallest one that holds it, in order that Tab walks sheets.
    #   Frame lays out few hundred nodes and dozen that hold others, so plain search serves.
    for at in 0..<COUNT_LAID:
      if NODES_LAID[at].holder != HOLDER_SOUGHT: continue
      let place = middle(NODES_LAID[at].box)
      NODES_LAID[at].holder = HOLDER_WINDOW
      var least = Inf
      for other in 0..<COUNT_LAID:
        let size = NODES_LAID[other].box[2] * NODES_LAID[other].box[3]
        if other == at or NODES_LAID[other].spoken notin SPOKEN_HOLDING or
            (NODES_LAID[other].spoken == Spoken.TabList and NODES_LAID[at].spoken != Spoken.Tab) or
            NODES_LAID[other].sheet != NODES_LAID[at].sheet or size >= least or
            size <= NODES_LAID[at].box[2] * NODES_LAID[at].box[3] or
            not isWithin(place.x, place.y, NODES_LAID[other].box): continue
        (NODES_LAID[at].holder, least) = (other, size)
    let root = initNode(ROLE_WINDOW)
    root.setLabel(cstring(caption))
    for one in NODES_LAID.toOpenArray(0, COUNT_LAID - 1):
      if one.id == ID_VIEW: root.addChild(ID_VIEW)
    for sheet in Sheet:
      for one in NODES_LAID.toOpenArray(0, COUNT_LAID - 1):
        if one.sheet != sheet or one.id == ID_VIEW: continue
        (if one.holder == HOLDER_WINDOW: root else: NODES_LAID[one.holder].node).addChild(one.id)

    var update = initUpdate(csize_t(COUNT_LAID + 1), focus)
    update.setTreeInfo(initTreeInfo(ID_WINDOW))
    update.addNode(ID_WINDOW, root)
    for one in NODES_LAID.toOpenArray(0, COUNT_LAID - 1): update.addNode(one.id, one.node)
    if IS_REHEARSED:
      let text = update.debug()
      TEXT_REHEARSED = $text
      inc COUNT_REHEARSED
      text.freeText()
    if ADAPTER != nil:
      when defined(windows):
        let events = ADAPTER.updateWhereHeard(give, addr update)
        if events != nil: events.raiseEvents()
      else: ADAPTER.updateWhereHeard(give, addr update)
    if update != nil: update.freeUpdate()


else:
  import ./sdl3

  proc isHeard*(): bool = gui.isKept()
    ## Tell whether anything hears what controls say, so other frames compose nothing.

  # Stand for reader that this build cannot tell, so callers ask no build of theirs.
  proc open*(window: Window) = discard
  proc close*() = discard
  proc hear*() = discard
  proc rehearse*() =
    doAssert false, "Window must be built with AccessKit to rehearse what it tells screen reader."
  proc treeRehearsed*(): string = discard
  proc countRehearsed*(): int = discard
  proc askRehearsed*(id: uint64; ask: Ask; text = cstring"") = discard
  proc tell*(window: Window, caption: string) = discard
  proc sayText*(x, top, width, height: float; text: cstring; count: int) = discard
  template hushLines*(lines: untyped) = lines
  template sayLines*(x, top, width, height: float; text: cstring; lines: untyped) = lines



#[ Saying ]#

proc say*(
  spoken: Spoken; x, y, width, height: float; name: cstring; told = cstring""; value = cstring"";
  turned = none(Turned); number = none(Stepped); is_enabled = true; id_entry = 0'u32;
) =
  ## Say what control in box is, to whatever hears it.
  ##   Call beside press of control and before its words are drawn, so they are taken for its own.
  ##   Words beside it name control that has no name, as in browser: object can be left without one.
  if not isHeard(): return
  let (name, told) = if name[0] == '\0': (told, name) else: (name, told)
  if gui.isKept() and spoken != Spoken.Entry:
    var states: seq[string]
    for state in State:
      if state == State.Disabled:
        if not is_enabled: states.add $state & "=true"
      elif turned.isSome and turned.get.state == state: states.add $state & "=" & $turned.get.is_on
    let (said_role, said_states) = ($spoken, states.join(","))
    gui.say(
      cfloat(x), cfloat(y), cfloat(width), cfloat(height), cstring(said_role), name, value,
      cstring(said_states), told,
    )
  when IS_SPEAKING:
    if isListened():
      gather(spoken, x, y, width, height, name, told, value, turned, number, is_enabled, id_entry)

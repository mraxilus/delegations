## Bind subset of AccessKit that window uses, to tell screen reader what each control is.
##
## AccessKit is depended on rather than derived (Article II.8).
##   Each system asks for controls its own way: Linux over bus, Windows by UI Automation.
##     Both are external concerns that this project exists to look past.
##   Window hands over one tree of nodes, and library answers each system from it.
## Declarations import through header, so C compiler owns every layout and every number of enum.
##   Cost: library is Rust, and stands here as archive that its project builds for each release.
##     `tools/build.nim` fetches it by digest, and says which machines it serves.
##
## Desktop-only; unreachable from browser build. See PROVENANCE.md's "Words said aloud".

{.experimental: "strictFuncs".}



#[ Binding Configuration ]#

const HEADER = "<accesskit.h>"  ## Name header every declaration below imports through.

# Link archive here rather than in project config, with libraries of system that it calls.
when defined(windows):
  # Archive holds names of UI Automation itself, which library of compiler here lacks.
  {.passL: "-laccesskit -lbcrypt -lntdll -lpropsys -lruntimeobject -lsynchronization".}
  {.passL: "-luserenv -lws2_32".}
else:
  {.passL: "-l:libaccesskit.a -lm".}



#[ Type Definitions ]#

type  #  Define mirrors of what tree is made of.
  Action* {.header: HEADER, importc: "accesskit_action".} = distinct uint8
    ## Define what screen reader can ask of node.
  Live* {.header: HEADER, importc: "accesskit_live".} = distinct uint8
    ## Define whether change of node is told as it comes.
  Role* {.header: HEADER, importc: "accesskit_role".} = distinct uint8
    ## Define what node is.
  Tag* {.header: HEADER, importc: "accesskit_action_data_Tag".} = distinct cint
    ## Define which value request carries.
  Toggled* {.header: HEADER, importc: "accesskit_toggled".} = distinct uint8
    ## Define whether switch is on.

  NodeId* = uint64  ## Define name of node, which stands from frame to frame.
  Node* {.header: HEADER, importc: "accesskit_node", incompleteStruct.} = object
    ## Define reference to one node of tree.
  TreeInfo* {.header: HEADER, importc: "accesskit_tree_info", incompleteStruct.} = object
    ## Define what stands for whole tree: node at its root.
  TreeUpdate* {.header: HEADER, importc: "accesskit_tree_update", incompleteStruct.} = object
    ## Define nodes that changed, and which node holds keyboard.

  TextPosition* {.bycopy, header: HEADER, importc: "accesskit_text_position".} = object
    ## Define place between two characters of text.
    node*: NodeId  ## Name node that holds text itself.
    character_index*: csize_t
  TextSelection* {.bycopy, header: HEADER, importc: "accesskit_text_selection".} = object
    ## Define what is marked of text, and caret at one end of it.
    anchor*, focus*: TextPosition

  Bounds* {.bycopy, header: HEADER, importc: "accesskit_rect".} = object
    ## Define box in pixels of screen, from top left of window.
    x0*, y0*, x1*, y1*: cdouble

  ActionData* {.bycopy, header: HEADER, importc: "accesskit_action_data".} = object
    ## Define value that request carries, by its tag.
    tag*: Tag
    value*: cstring  ## Hold text to write, under `DATA_VALUE`.
    numeric_value*: cdouble  ## Hold number to take, under `DATA_NUMERIC_VALUE`.

  ActionDataOptional* {.bycopy, header: HEADER, importc: "accesskit_opt_action_data".} = object
    ## Define value that request carries, or none.
    has_value*: bool
    value*: ActionData

  ActionRequest* {.bycopy, header: HEADER, importc: "accesskit_action_request".} = object
    ## Define what screen reader asks, and of which node.
    action*: Action
    target_node*: NodeId
    data*: ActionDataOptional

  Activation* = proc (userdata: pointer): ptr TreeUpdate {.cdecl, gcsafe, raises: [].}
    ## Define call that comes as first listener does; nil says that tree follows.
  Asking* = proc (request: ptr ActionRequest, userdata: pointer) {.cdecl, gcsafe, raises: [].}
    ## Define call that brings what listener asks, and hands request over to be freed.
  Deactivation* = proc (userdata: pointer) {.cdecl, gcsafe, raises: [].}
    ## Define call that comes as last listener leaves.
  Factory* = proc (userdata: pointer): ptr TreeUpdate {.cdecl, gcsafe, raises: [].}
    ## Define call that gives changed nodes, where somebody listens.


when defined(windows):
  type  #  Define mirrors of what answers UI Automation.
    Adapter* {.
      header: HEADER, importc: "accesskit_windows_subclassing_adapter", incompleteStruct
    .} = object  ## Define reference to what answers for window.
    Events* {.
      header: HEADER, importc: "accesskit_windows_queued_events", incompleteStruct
    .} = object  ## Define reference to events that change of tree raises.
    Hwnd* {.header: "<windows.h>", importc: "HWND".} = pointer
      ## Define reference to window as Windows knows it.
else:
  type Adapter* {.header: HEADER, importc: "accesskit_unix_adapter", incompleteStruct.} = object
    ## Define reference to what answers over bus.


{.push header: HEADER.}
let  #  Mirror members of enums that window passes; C compiler reads their numbers.
  ACTION_CLICK* {.importc: "ACCESSKIT_ACTION_CLICK".}: Action
  ACTION_COLLAPSE* {.importc: "ACCESSKIT_ACTION_COLLAPSE".}: Action
  ACTION_DECREMENT* {.importc: "ACCESSKIT_ACTION_DECREMENT".}: Action
  ACTION_EXPAND* {.importc: "ACCESSKIT_ACTION_EXPAND".}: Action
  ACTION_FOCUS* {.importc: "ACCESSKIT_ACTION_FOCUS".}: Action
  ACTION_INCREMENT* {.importc: "ACCESSKIT_ACTION_INCREMENT".}: Action
  ACTION_SET_VALUE* {.importc: "ACCESSKIT_ACTION_SET_VALUE".}: Action
  DATA_NUMERIC_VALUE* {.importc: "ACCESSKIT_ACTION_DATA_NUMERIC_VALUE".}: Tag
  DATA_VALUE* {.importc: "ACCESSKIT_ACTION_DATA_VALUE".}: Tag
  LIVE_POLITE* {.importc: "ACCESSKIT_LIVE_POLITE".}: Live
  ROLE_BUTTON* {.importc: "ACCESSKIT_ROLE_BUTTON".}: Role
  ROLE_CANVAS* {.importc: "ACCESSKIT_ROLE_CANVAS".}: Role
  ROLE_CHECK_BOX* {.importc: "ACCESSKIT_ROLE_CHECK_BOX".}: Role
  ROLE_COMBO_BOX* {.importc: "ACCESSKIT_ROLE_COMBO_BOX".}: Role
  ROLE_DIALOG* {.importc: "ACCESSKIT_ROLE_DIALOG".}: Role
  ROLE_GROUP* {.importc: "ACCESSKIT_ROLE_GROUP".}: Role
  ROLE_IMAGE* {.importc: "ACCESSKIT_ROLE_IMAGE".}: Role
  ROLE_LABEL* {.importc: "ACCESSKIT_ROLE_LABEL".}: Role
  ROLE_LINK* {.importc: "ACCESSKIT_ROLE_LINK".}: Role
  ROLE_LIST_BOX_OPTION* {.importc: "ACCESSKIT_ROLE_LIST_BOX_OPTION".}: Role
  ROLE_NAVIGATION* {.importc: "ACCESSKIT_ROLE_NAVIGATION".}: Role
  ROLE_SEARCH_INPUT* {.importc: "ACCESSKIT_ROLE_SEARCH_INPUT".}: Role
  ROLE_SPIN_BUTTON* {.importc: "ACCESSKIT_ROLE_SPIN_BUTTON".}: Role
  ROLE_STATUS* {.importc: "ACCESSKIT_ROLE_STATUS".}: Role
  ROLE_TAB* {.importc: "ACCESSKIT_ROLE_TAB".}: Role
  ROLE_TAB_LIST* {.importc: "ACCESSKIT_ROLE_TAB_LIST".}: Role
  ROLE_TEXT_INPUT* {.importc: "ACCESSKIT_ROLE_TEXT_INPUT".}: Role
  ROLE_TEXT_RUN* {.importc: "ACCESSKIT_ROLE_TEXT_RUN".}: Role
  ROLE_TOOLTIP* {.importc: "ACCESSKIT_ROLE_TOOLTIP".}: Role
  ROLE_WINDOW* {.importc: "ACCESSKIT_ROLE_WINDOW".}: Role
  TOGGLED_FALSE* {.importc: "ACCESSKIT_TOGGLED_FALSE".}: Toggled
  TOGGLED_TRUE* {.importc: "ACCESSKIT_TOGGLED_TRUE".}: Toggled
{.pop.}


proc `==`*(a, b: Action): bool {.borrow.}
  ## Compare what was asked, since `case` takes no number that C compiler alone knows.

proc `==`*(a, b: Tag): bool {.borrow.}
  ## Compare which value was carried, for same reason.



#[ Nodes ]#

# Mark every binding `sideEffect`, as `opengl` does and for its reason.
{.push header: HEADER, sideEffect.}

proc initNode*(role: Role): ptr Node {.importc: "accesskit_node_new".}
  ## Make node of role, which update takes over.

proc freeNode*(node: ptr Node) {.importc: "accesskit_node_free".}
  ## Drop node that no update took.

proc setLabel*(node: ptr Node, text: cstring) {.importc: "accesskit_node_set_label".}
  ## Name node.

proc setValue*(node: ptr Node, text: cstring) {.importc: "accesskit_node_set_value".}
  ## Say what node holds, as text.

proc setCharacterLengths*(node: ptr Node, count: csize_t, lengths: ptr uint8)
  {.importc: "accesskit_node_set_character_lengths".}
  ## Say how many bytes each character of text takes, so reader can walk them.

proc setTextSelection*(node: ptr Node, marked: TextSelection)
  {.importc: "accesskit_node_set_text_selection".}
  ## Say where caret stands in text, and what is marked.

proc setNumber*(node: ptr Node, number: cdouble)
  {.importc: "accesskit_node_set_numeric_value".}
  ## Say what node holds, as number.

proc setNumberLeast*(node: ptr Node, number: cdouble)
  {.importc: "accesskit_node_set_min_numeric_value".}
  ## Say least number that node takes.

proc setNumberMost*(node: ptr Node, number: cdouble)
  {.importc: "accesskit_node_set_max_numeric_value".}
  ## Say largest number that node takes.

proc setNumberStep*(node: ptr Node, step: cdouble)
  {.importc: "accesskit_node_set_numeric_value_step".}
  ## Say how far one step moves number.

proc setDescription*(node: ptr Node, text: cstring)
  {.importc: "accesskit_node_set_description".}
  ## Say more of node than its name does.

proc setBounds*(node: ptr Node, box: Bounds) {.importc: "accesskit_node_set_bounds".}
  ## Say where node stands.

proc setToggled*(node: ptr Node, toggled: Toggled) {.importc: "accesskit_node_set_toggled".}
  ## Say whether switch or tick is on.

proc setSelected*(node: ptr Node, is_selected: bool) {.importc: "accesskit_node_set_selected".}
  ## Say whether tab or entry is one chosen.

proc setExpanded*(node: ptr Node, is_expanded: bool) {.importc: "accesskit_node_set_expanded".}
  ## Say whether what node opens stands open.

proc setDisabled*(node: ptr Node) {.importc: "accesskit_node_set_disabled".}
  ## Say that node answers nothing now.

proc setLive*(node: ptr Node, live: Live) {.importc: "accesskit_node_set_live".}
  ## Say that change of node is told as it comes.

proc addAction*(node: ptr Node, action: Action) {.importc: "accesskit_node_add_action".}
  ## Say that node answers to action.

proc addChild*(node: ptr Node, id: NodeId) {.importc: "accesskit_node_push_child".}
  ## Stand node of that name under this one, after those before it.



#[ Trees ]#

proc initTreeInfo*(root: NodeId): ptr TreeInfo {.importc: "accesskit_tree_info_new".}
  ## Name node at root of tree, for update to take over.

proc initUpdate*(count: csize_t, focus: NodeId): ptr TreeUpdate
  {.importc: "accesskit_tree_update_with_capacity_and_focus".}
  ## Make update with room for so many nodes, and node that holds keyboard.

proc freeUpdate*(update: ptr TreeUpdate) {.importc: "accesskit_tree_update_free".}
  ## Drop update that no adapter took.

proc addNode*(update: ptr TreeUpdate, id: NodeId, node: ptr Node)
  {.importc: "accesskit_tree_update_push_node".}
  ## Give node over to update, under its name.

proc setTreeInfo*(update: ptr TreeUpdate, info: ptr TreeInfo)
  {.importc: "accesskit_tree_update_set_tree_info".}
  ## Give over what stands for whole tree.

proc debug*(update: ptr TreeUpdate): cstring {.importc: "accesskit_tree_update_debug".}
  ## Write update out, for scripted run; `freeText` takes it back.

proc freeText*(text: cstring) {.importc: "accesskit_string_free".}
  ## Drop text that library wrote.

proc freeRequest*(request: ptr ActionRequest) {.importc: "accesskit_action_request_free".}
  ## Drop request once it is read.

{.pop.}



#[ Adapters ]#

{.push header: HEADER, sideEffect.}
when defined(windows):
  proc initAdapter*(
    window: Hwnd; activation: Activation; userdata: pointer; asking: Asking;
    userdata_asking: pointer;
  ): ptr Adapter {.importc: "accesskit_windows_subclassing_adapter_new".}
    ## Answer for window from here on; window must not be shown yet.

  proc freeAdapter*(adapter: ptr Adapter)
    {.importc: "accesskit_windows_subclassing_adapter_free".}
    ## Answer no more.

  proc updateWhereHeard*(adapter: ptr Adapter, factory: Factory, userdata: pointer): ptr Events
    {.importc: "accesskit_windows_subclassing_adapter_update_if_active".}
    ## Ask factory for changed nodes, where somebody listens; events are nil where nobody does.

  proc raiseEvents*(events: ptr Events) {.importc: "accesskit_windows_queued_events_raise".}
    ## Tell listeners what changed, and drop events.
else:
  proc initAdapter*(
    activation: Activation, userdata: pointer, asking: Asking, userdata_asking: pointer,
    deactivation: Deactivation, userdata_deactivation: pointer,
  ): ptr Adapter {.importc: "accesskit_unix_adapter_new".}
    ## Answer over bus from here on; each call comes on thread of library.

  proc freeAdapter*(adapter: ptr Adapter) {.importc: "accesskit_unix_adapter_free".}
    ## Answer no more.

  proc updateWhereHeard*(adapter: ptr Adapter, factory: Factory, userdata: pointer)
    {.importc: "accesskit_unix_adapter_update_if_active".}
    ## Ask factory for changed nodes, where somebody listens.

  proc setWindowBounds*(adapter: ptr Adapter; outer, inner: Bounds)
    {.importc: "accesskit_unix_adapter_set_root_window_bounds".}
    ## Say where window stands on screen, with its frame and without.

  proc setWindowFocus*(adapter: ptr Adapter, is_focused: bool)
    {.importc: "accesskit_unix_adapter_update_window_focus_state".}
    ## Say whether window holds keyboard; Windows tells library that itself.
{.pop.}

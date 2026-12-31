## Count copies, typed arrays and elements of page, from import alone.
##   Each routine that makes one is replaced while tally measures, and put back as last one stops.
##     So page pays nothing while stopped, since its own routines stand there.
##     Cost: first calls after each start run slower, as engine compiles their callers again.
##   Other script can stand wrapper of its own on top, as second import of tallier does.
##     Wrapper that no longer stands on top stays as last tally stops, and hands each call on.
##       Later stop takes it away, once other script took its own away.
##     Next start asks each such wrapper whether calls still reach it, and then counts by it again.
##       So scripts that take turns pile up none, and none counts twice.
##     Cost: other script sees that call, as it sees each call of control.
##
##   |--------------------------------|-----------------------|--------------------------------|
##   | Routine replaced               | Measure               | What escapes                   |
##   |--------------------------------|-----------------------|--------------------------------|
##   | `nimCopy`                      | Copies, BytesCopied   | part of list passed as open    |
##   |                                |                       | array, which Nim slices        |
##   | constructor of each typed array| Allocations and bytes | literals, lists and objects,   |
##   |                                |                       | `slice` of typed array         |
##   | `createElement` and its kin,   | Elements              | `outerHTML`, `new Image()`,    |
##   |   `cloneNode`, `innerHTML`     |                       | `DOMParser`, `insertRow`,      |
##   |                                |                       | what `<template>` holds,       |
##   |                                |                       | parser of page                 |
##   | each one of `CALLS_LAYOUT`, as | SizesRead,            | time of style that page reads  |
##   |   `offsetWidth`, `scrollTo`,   | TimeLayoutForced      | from `getComputedStyle`,       |
##   |   `innerText` and `focus`      |                       | `visualViewport`, `showModal`  |
##   |--------------------------------|-----------------------|--------------------------------|
##
##   Typed array names its real constructor while its global name reaches wrapper.
##     So `made.constructor == Float64Array` is false while tally measures, and `instanceof` holds.
##     Rejected: wrapper as constructor of prototype too. `slice` then took 1.2 times as long, and
##         went on so once it was put back (Node 22, 2026-12-24).
##   Element of its own kind can move others as it joins page, from callback of its own.
##     Insert whose neighbours moved counts nothing but what that callback made one by one.
##     Cost: element that takes older ones in counts them as made, as nobody can tell them apart.
##   Reader can ask for routine behind each count too, and wrapper then reads stack
##       (`stacks_page.nim`).
##   Copy counts once, with all that it holds, since `nimCopy` calls itself for each part.
##     Its bytes are defined count, and no reading of engine. Typed array counts its real length,
##         and each number, flag, reference, character and member of set counts 8.
##       Character counts 8 too, since Nim holds string as list of numbers.
##     Cost: copy walks through wrapper once for each part, so page that is measured copies slower.
##   Read of size forces layout only where page wrote since last one, so count bounds layouts.
##     Its time tells rest: read that finds layout done takes under one step of clock.
##     Rejected: `forcedStyleAndLayoutDuration` of engine, which names script and no stage, and
##         stands for frames past 50 ms alone.
##   Call that moves focus runs handlers of page before it returns.
##     So wrapper reads size first, by itself, and times that alone; call then finds layout done.
##       Focus took 7.2 ms in page of 400 rows, and 0.1 ms after such read (Chromium 159,
##           2026-12-25).
##     Selection moves focus too, where it lands in part of page that person can edit.
##       Any other call of it runs no handler, so wrapper times that call whole.
##     Element that has focus needs no layout, so wrapper reads nothing there.
##       Else tallier itself would force layout that page never asked for.
##     Cost: it does so where element takes no focus, as button that is disabled. Call then holds
##         layout that next read of size would else force, and page rarely asks for such focus.
##     Cost: other script that wraps same routines, as second import of tallier, counts that read.
##   Style that page computed forces layout as page reads value, and no script can wrap that.
##     Object holds each value as its own, so its call counts, and its time escapes.
##   Memory held is absent: engine moves its figure only under flag of its own, and each read
##       takes 3 us then. Drive that sets flag reads `performance.memory` itself.
##   Fills are absent, since JS has no fill that compiler asks for by name.
##   Page may freeze or lack any routine here, so each counter must rise once under control.

{.experimental: "strictFuncs".}

import std/[jsffi, options]

import ./[clocks, measures, routines, stacks_page]


type  #  Define what is counted, and routine replaced.
  MeasureCounted = range[Measure.Copies..Measure.TimeLayoutForced]
    ## Define measures that wrappers count.

  Maker = proc(plain, owner, given: JsObject): JsObject
    ## Define wrapper, which takes routine it replaces, its owner and its arguments.

  Replacement = object  ## Define one routine that wrapper stands for.
    number: int  ## Tell wrapper apart from each other one of tallier, from 1 on.
    owner: JsObject  ## Name object that holds routine, null for `nimCopy`.
    name, key: cstring
    is_on_top: proc(): bool  ## Tell whether wrapper stands where start put it.
    call: proc()  ## Run whatever stands there now, on object that no page shows.
    restore: proc()  ## Put back what start found there.

  Storage* = object  ## Define memory that one tally keeps, of which page knows nothing.

  CallsOwned = object  ## Define calls of one interface of page that need layout.
    owner*: cstring  ## Name interface, or global that is owner itself.
    key*: cstring  ## Say which routine of property it is: `value`, `get` or `set`.
    is_heard: bool  ## Say that handlers of page can run inside, as call can move focus.
    names*: seq[cstring]

  Control = object  ## Define value that control copies, with list, so Nim copies it deep.
    list: seq[int]


const
  NAMES_ARRAY = [
    cstring"BigInt64Array", cstring"BigUint64Array", cstring"Float32Array",
    cstring"Float64Array", cstring"Int16Array", cstring"Int32Array", cstring"Int8Array",
    cstring"Uint16Array", cstring"Uint32Array", cstring"Uint8Array", cstring"Uint8ClampedArray",
  ]
    ## List constructors of typed arrays that `nim js` emits, and those that script asks for.
  CALLS_LAYOUT = [
    CallsOwned(owner: "Document", key: "value", names: @[
      cstring"caretPositionFromPoint", "caretRangeFromPoint", "elementFromPoint",
      "elementsFromPoint",
    ]),
    CallsOwned(owner: "Element", key: "get", names: @[
      cstring"clientHeight", "clientLeft", "clientTop", "clientWidth", "scrollHeight",
      "scrollLeft", "scrollTop", "scrollWidth",
    ]),
    CallsOwned(owner: "Element", key: "set", names: @[cstring"scrollLeft", "scrollTop"]),
    CallsOwned(owner: "Element", key: "value", names: @[
      cstring"getBoundingClientRect", "getClientRects", "scroll", "scrollBy", "scrollIntoView",
      "scrollTo",
    ]),
    CallsOwned(owner: "HTMLElement", key: "get", names: @[
      cstring"innerText", "offsetHeight", "offsetLeft", "offsetParent", "offsetTop",
      "offsetWidth",
    ]),
    CallsOwned(owner: "HTMLElement", key: "value", is_heard: true, names: @[cstring"focus"]),
    CallsOwned(owner: "HTMLImageElement", key: "get", names: @[cstring"height", "width"]),
    CallsOwned(owner: "HTMLInputElement", key: "value", is_heard: true, names: @[
      cstring"select",
    ]),
    CallsOwned(owner: "HTMLTextAreaElement", key: "value", is_heard: true, names: @[
      cstring"select",
    ]),
    CallsOwned(owner: "MouseEvent", key: "get", names: @[cstring"offsetX", "offsetY"]),
    CallsOwned(owner: "Range", key: "value", names: @[
      cstring"getBoundingClientRect", "getClientRects",
    ]),
    CallsOwned(owner: "SVGElement", key: "value", is_heard: true, names: @[cstring"focus"]),
    CallsOwned(owner: "SVGGraphicsElement", key: "value", names: @[
      cstring"getBBox", "getCTM", "getScreenCTM",
    ]),
    CallsOwned(owner: "SVGTextContentElement", key: "value", names: @[
      cstring"getComputedTextLength",
    ]),
    CallsOwned(owner: "Selection", key: "get", names: @[cstring"rangeCount"]),
    CallsOwned(owner: "Selection", key: "value", is_heard: true, names: @[
      cstring"addRange", "collapse", "extend", "modify", "selectAllChildren", "setBaseAndExtent",
    ]),
    CallsOwned(owner: "Selection", key: "value", names: @[cstring"toString"]),
    CallsOwned(owner: "ShadowRoot", key: "value", names: @[
      cstring"elementFromPoint", "elementsFromPoint",
    ]),
    CallsOwned(owner: "globalThis", key: "get", names: @[
      cstring"pageXOffset", "pageYOffset", "scrollX", "scrollY",
    ]),
    CallsOwned(owner: "globalThis", key: "value", names: @[
      cstring"getComputedStyle", "scroll", "scrollBy", "scrollTo",
    ]),
  ]
    ## List each call that reads size or place, or needs layout by itself.
    ##   Each one but `getComputedStyle` forces layout of page that changed (`tools/drive/`).
  BYTES_PART = 8.0  ## Count bytes of each number, flag, reference, character and member copied.
  KIND_SET = 19  ## Spell kind of set in type information that Nim emits.
  KIND_POINTER = 21  ## Spell kind of `ptr`, whose target no copy enters.
  KIND_REFERENCE = 22  ## Spell kind of `ref`, whose target no copy enters either.
  KIND_STRING = 28  ## Spell kind of string, which Nim holds as list of numbers.
  NODE_ELEMENT = 1  ## Spell `nodeType` of element.
  NODE_FRAGMENT = 11  ## Spell `nodeType` of fragment, which holds elements and is none.


var  #  Hold counts and replaced routines, global since engine reaches wrappers from everywhere.
  COUNTS: array[MeasureCounted, float]
  READERS = 0  ## Count tallies that measure, since two can cut same time.
  TRACERS = 0  ## Count tallies that ask for routine behind each count.
  TRACES = 0  ## Count traces begun, each of which forgets one before.
  DEPTH_QUIET* = 0  ## Count open stretches of tallier's own work.
  DEPTH_COPY = 0  ## Count copies open, of which outermost alone counts.
  REPLACED: seq[Replacement]  ## Hold each routine replaced, and wrapper that stop left there.
  WRAPPERS = 0  ## Count wrappers made, which numbers them.
  NUMBER_PROBED = 0  ## Say which wrapper start asks for, whether calls still reach it, 0 for none.
  HAS_REACHED = false  ## Say that call of probe did.
  CONTROL_COPIED = Control(list: @[1])  ## Hold value that control copies.



#[ Bindings ]#

proc isDefined(name: cstring): bool {.importjs: "(typeof globalThis[#] !== 'undefined')".}
  ## Tell whether page has global of that name.
proc globalNamed(name: cstring): JsObject {.importjs: "globalThis[#]".}
  ## Reach global of page by name.
proc described(owner: JsObject, name: cstring): JsObject {.
  importjs: "Object.getOwnPropertyDescriptor(#, #)"
.}
  ## Read how owner holds property.
proc define(owner: JsObject, name: cstring, descriptor: JsObject) {.
  importjs: "Object.defineProperty(#, #, #)"
.}
  ## Write how owner holds property.
proc cloned(descriptor: JsObject): JsObject {.importjs: "Object.assign({}, #)".}
  ## Copy descriptor, so that one found stays whole.
proc isRoutine(value: JsObject): bool {.importjs: "(typeof # === 'function')".}
  ## Tell whether value can be called.
proc isObject(value: JsObject): bool {.importjs: "(typeof # === 'object')".}
  ## Tell whether value is object, null too.
proc isView(value: JsObject): bool {.importjs: "ArrayBuffer.isView(#)".}
  ## Tell whether value is typed array.
proc countKeys(value: JsObject): int {.importjs: "Object.keys(#).length".}
  ## Count keys of object, as Nim holds members of set.
proc isOver(made, given: JsObject): bool {.importjs: "(#.buffer === #[0])".}
  ## Tell whether typed array views bytes that arguments gave, so that it made none.
proc routine(handler: proc(owner, given: JsObject): JsObject): JsObject {.
  importjs: """(function (handler) {
  return function tallierWrapper() { return handler(this, arguments); };
})(#)"""
.}
  ## Make routine of page that hands on its owner and each of its arguments.
  ##   Its name tells it apart in stack, where engine else writes name of routine it stands for.
proc applied(plain, owner, given: JsObject): JsObject {.importjs: "#.apply(#, #)".}
  ## Run routine for owner, with each argument.
proc constructed(target, given, asked: JsObject): JsObject {.
  importjs: "Reflect.construct(#, #, #)"
.}
  ## Construct value as `new` does.
proc trapped(
  plain: JsObject, construct: proc(target, given, asked: JsObject): JsObject
): JsObject {.importjs: "new Proxy(#, {construct: #})".}
  ## Stand before constructor, which keeps each other trait of it.
proc shadowMade(document: JsObject): JsObject {.
  importjs: "#.createElement('div').attachShadow({mode: 'open'})"
.}
  ## Make shadow root of element that no page shows.
proc placeNamed(given: JsObject): cstring {.importjs: "String(#[0]).toLowerCase()".}
  ## Read place that first argument names, in lower case.
proc arrayMade(count: int): JsObject {.importjs: "new Float64Array(#)".}
  ## Make typed array as code that Nim emits does.
proc called(plain, into, source, kind: JsObject): JsObject {.importjs: "#(#, #, #)".}
  ## Run copy of Nim itself.
proc isCopyKnown(): bool {.importjs: "(typeof nimCopy === 'function')@".}
  ## Tell whether program holds routine that copies.
proc copyPlain(): JsObject {.importjs: "(nimCopy)@".}
  ## Reach routine that copies, as it stands now.
proc setCopy(copy: JsObject) {.importjs: "nimCopy = #".}
  ## Send each copy of program through routine given.
proc toObject(copy: proc(into, source, kind: JsObject): JsObject): JsObject {.importjs: "#".}
  ## View routine of Nim as value of page.
proc attempt(call: proc()) {.
  importjs: "(function (call) { try { call(); } catch { } })(#)"
.}
  ## Make call, whatever it raises, since browser refuses most routines with no argument.
proc listEmpty(): JsObject {.importjs: "[]@".}
  ## Make list of no argument.



#[ Wrappers ]#

proc traceWork(measure: Measure; count, bytes: float) =
  ## Keep stack behind count, with work of tallier left out.
  if count <= 0.0: return
  inc DEPTH_QUIET
  noteStack(measure, count, bytes)
  dec DEPTH_QUIET


template trace(measure: Measure, count: float, bytes = 0.0) =
  ## Keep stack behind count, where reader asks for it.
  ##   Test stands in each wrapper, so one that counts alone calls nothing and reads no bytes.
  if TRACERS > 0: traceWork(measure, count, bytes)


proc copyWrapped(plain, into, source, kind: JsObject): JsObject =
  ## Count one copy where it is outermost, and bytes of each part, then make it.
  if DEPTH_QUIET > 0: return plain.called(into, source, kind)
  let bytes = COUNTS[Measure.BytesCopied]
  if DEPTH_COPY == 0: COUNTS[Measure.Copies] += 1.0
  if source.isView: COUNTS[Measure.BytesCopied] += source.byteLength.to(float)
  elif not source.isObject or source == nil: COUNTS[Measure.BytesCopied] += BYTES_PART
  else:
    case kind.kind.to(int)
    of KIND_STRING: COUNTS[Measure.BytesCopied] += BYTES_PART * source.length.to(float)
    of KIND_SET: COUNTS[Measure.BytesCopied] += BYTES_PART * float(source.countKeys)
    of KIND_POINTER, KIND_REFERENCE: COUNTS[Measure.BytesCopied] += BYTES_PART
    else: discard
  inc DEPTH_COPY
  try: result = plain.called(into, source, kind)
  finally: dec DEPTH_COPY
  if DEPTH_COPY == 0: trace(Measure.Copies, 1.0, COUNTS[Measure.BytesCopied] - bytes)


proc arrayWrapped(target, given, asked: JsObject): JsObject =
  ## Make typed array, and count it unless it views bytes that stand already.
  result = constructed(target, given, asked)
  if DEPTH_QUIET > 0 or result.isOver(given): return
  COUNTS[Measure.Allocations] += 1.0
  COUNTS[Measure.BytesAllocated] += result.byteLength.to(float)
  trace(Measure.Allocations, 1.0, result.byteLength.to(float))


proc countUnder(node: JsObject): float = node.querySelectorAll(cstring"*").length.to(float)
  ## Count elements that node holds, at each depth.


proc elementWrapped(plain, owner, given: JsObject): JsObject =
  ## Make one element, and count it once browser took its name, unless tallier makes it.
  result = plain.applied(owner, given)
  if DEPTH_QUIET > 0: return
  COUNTS[Measure.Elements] += 1.0
  trace(Measure.Elements, 1.0)


proc madeMany(elements, count: float) =
  ## Count elements that routine made by itself, since count stood where first figure says.
  ##   Element of its own kind can make children meanwhile, which counted one by one already.
  ##     Larger of both counts stands, since nobody knows which children joined tree.
  if DEPTH_QUIET > 0: return
  let counted = COUNTS[Measure.Elements]
  COUNTS[Measure.Elements] = max(counted, elements + count)
  trace(Measure.Elements, COUNTS[Measure.Elements] - counted)


proc cloneWrapped(plain, owner, given: JsObject): JsObject =
  ## Make node of many, as clone or fragment, and count each element that it holds, itself too.
  let elements = COUNTS[Measure.Elements]
  result = plain.applied(owner, given)
  let kind = result.nodeType.to(int)
  if kind == NODE_ELEMENT: madeMany(elements, 1.0 + result.countUnder)
  elif kind == NODE_FRAGMENT: madeMany(elements, result.countUnder)


proc markupWrapped(plain, owner, given: JsObject): JsObject =
  ## Set markup of element or of shadow root, and count each element that it then holds.
  let elements = COUNTS[Measure.Elements]
  result = plain.applied(owner, given)
  madeMany(elements, owner.countUnder)


proc isGone(node, parent: JsObject): bool =
  ## Tell whether node stands under parent no more; one that never stood has not left.
  node != nil and node.parentNode != parent


proc insertWrapped(plain, owner, given: JsObject): JsObject =
  ## Insert markup beside element or in it, and count each element between its old neighbours.
  ##   Rejected: elements of whole tree before and after, which took 242 ms for 100 inserts in page
  ##       of 100,000 elements, against 0.4 ms (Chromium 159, 2026-12-24).
  let
    elements = COUNTS[Measure.Elements]
    place = given.placeNamed
    is_inside = place == "afterbegin" or place == "beforeend"
    parent = if is_inside: owner else: owner.parentNode
    before =
      if place == "beforebegin": owner.previousElementSibling
      elif place == "beforeend": owner.lastElementChild
      elif place == "afterend": owner
      else: nil
    after =
      if place == "beforebegin": owner
      elif place == "afterbegin": owner.firstElementChild
      elif place == "afterend": owner.nextElementSibling
      else: nil
  result = plain.applied(owner, given)
  if before.isGone(parent) or after.isGone(parent): return  # Walk has no end to trust then.
  var
    count = 0.0
    node = if before == nil: parent.firstElementChild else: before.nextElementSibling
  while node != nil and node != after:
    count += 1.0 + node.countUnder
    node = node.nextElementSibling
  madeMany(elements, count)


proc sizeWrapped(plain, owner, given: JsObject): JsObject =
  ## Read size or place, or scroll or select, and count that read with time it took.
  ##   No handler of page runs inside, so that time is layout, and little beside it.
  if DEPTH_QUIET > 0: return plain.applied(owner, given)
  COUNTS[Measure.SizesRead] += 1.0
  trace(Measure.SizesRead, 1.0)
  let ms_opened = nowMilliseconds()
  result = plain.applied(owner, given)
  COUNTS[Measure.TimeLayoutForced] += nowMilliseconds() - ms_opened


proc isEditing(selection, given: JsObject): bool =
  ## Tell whether call puts selection in part that person can edit, and that has no focus yet.
  ##   Browser then moves focus there, and handlers of page run inside call.
  ##   Call gives node or range first, but for `modify`, which moves selection where it stands.
  ##     Selection that holds range takes no second one, so that call does nothing.
  let asked = given[0]
  if asked.isUndefined or asked == nil: return false
  let is_range = not asked.startContainer.isUndefined
  if is_range and selection.anchorNode != nil: return false
  let node = if is_range: asked.startContainer else: asked
  if node.nodeType.isUndefined or not node.isConnected.to(bool): return false
  let element = if node.closest.isUndefined: node.parentElement else: node
  if element == nil: return false
  let place = element.closest(cstring"[contenteditable]")
  place != nil and place.getRootNode().activeElement != place


proc focusWrapped(plain, owner, given: JsObject): JsObject =
  ## Move focus, and count read of size right before it, which takes layout that call needs.
  ##   Element that stands in no document forces none either way.
  ##   Selection that moves no focus runs no handler, so its call is timed whole.
  ##     Clock opens before that question, which forces same layout where nothing was selected.
  if DEPTH_QUIET > 0: return plain.applied(owner, given)
  COUNTS[Measure.SizesRead] += 1.0
  trace(Measure.SizesRead, 1.0)
  let
    ms_opened = nowMilliseconds()
    is_selection = owner.getRootNode.isUndefined
  if is_selection and not owner.isEditing(given):
    result = plain.applied(owner, given)
    COUNTS[Measure.TimeLayoutForced] += nowMilliseconds() - ms_opened
    return
  let sized =  # Selection is no element, so whole page stands for it.
    if is_selection: globalNamed("document").documentElement
    elif owner.getRootNode().activeElement == owner: nil
    else: owner
  if sized != nil:
    inc DEPTH_QUIET
    try: discard sized.getBoundingClientRect()
    finally: dec DEPTH_QUIET
    COUNTS[Measure.TimeLayoutForced] += nowMilliseconds() - ms_opened
  plain.applied(owner, given)



#[ Replacement ]#

proc sample(owner: JsObject): JsObject =
  ## Get object that routines of owner run on, which no page shows.
  let document = globalNamed("document")
  if owner == globalNamed("globalThis"): owner
  elif owner == globalNamed("Document").prototype: document
  elif owner == globalNamed("Range").prototype: document.createRange()
  elif owner == globalNamed("ShadowRoot").prototype: document.shadowMade
  else: document.createElement(cstring"div")


proc isStanding(owner: JsObject; name, key: cstring): bool =
  ## Tell whether wrapper that earlier stop left there still gets each call, and forget it if not.
  ##   Other script can stand above it, or can have thrown it away.
  ##   Call can pass other wrappers of tallier on its way, as one that makes object for it.
  ##     So wrapper that is asked for answers alone, and each other one does its work.
  for index in 0..<REPLACED.len:
    if REPLACED[index].owner != owner or REPLACED[index].name != name: continue
    if REPLACED[index].key != key: continue  # Property can have wrapper of each kind.
    HAS_REACHED = false
    NUMBER_PROBED = REPLACED[index].number
    attempt(REPLACED[index].call)
    NUMBER_PROBED = 0
    if not HAS_REACHED: REPLACED.delete(index)
    return HAS_REACHED


proc replace(
  owner: JsObject; name, key: cstring; call: proc();
  wrapped: proc(plain: JsObject, number: int): JsObject
) =
  ## Replace routine that owner holds under name, and keep what puts it back.
  ##   Key says which one: `value` of routine, or `get` or `set` of property.
  ##   Call runs whatever stands there, so next start can ask whether wrapper is reached.
  ##   Routine that page lacks or froze stays, and control then finds its counter still.
  let found = owner.described(name)
  if found.isUndefined or not found.configurable.to(bool): return
  if not found[key].isRoutine or isStanding(owner, name, key): return
  inc WRAPPERS
  let
    next = found.cloned
    wrapper = wrapped(found[key], WRAPPERS)
  next[key] = wrapper
  owner.define(name, next)
  REPLACED.add Replacement(
    number: WRAPPERS,
    owner: owner,
    name: name,
    key: key,
    is_on_top: proc(): bool =
      let now = owner.described(name)
      not now.isUndefined and now[key] == wrapper,
    call: call,
    restore: proc() =
      let next = owner.described(name).cloned  # Other script can hold other kind of property.
      next[key] = found[key]
      owner.define(name, next),
  )


proc replaceRoutine(owner: JsObject, name: cstring, maker: Maker, key = cstring"value") =
  ## Replace routine by wrapper that also learns its owner and arguments.
  let call = proc() = discard owner.described(name)[key].applied(owner.sample, listEmpty())
  owner.replace(name, key, call, proc(plain: JsObject, number: int): JsObject =
    routine(proc(owner, given: JsObject): JsObject =
      if NUMBER_PROBED == number: HAS_REACHED = true
      elif READERS > 0: result = maker(plain, owner, given)
      else: result = plain.applied(owner, given)))


proc replaceArray(name: cstring) =
  ## Replace constructor of typed array, which constructs in probe too, since `new` asks for object.
  let call = proc() = discard constructed(globalNamed(name), listEmpty(), globalNamed(name))
  globalNamed("globalThis").replace(name, "value", call, proc(
    plain: JsObject, number: int
  ): JsObject =
    plain.trapped(proc(target, given, asked: JsObject): JsObject =
      if NUMBER_PROBED == number: HAS_REACHED = true
      if READERS > 0: arrayWrapped(target, given, asked)
      else: constructed(target, given, asked)))


proc replaceCopy() =
  ## Replace `nimCopy`, which is name of script and no property that can be described.
  if isStanding(nil, "nimCopy", "value"): return
  inc WRAPPERS
  let
    number = WRAPPERS
    plain = copyPlain()
    wrapper = toObject(proc(into, source, kind: JsObject): JsObject =
      if NUMBER_PROBED == number: HAS_REACHED = true
      elif READERS > 0: result = copyWrapped(plain, into, source, kind)
      else: result = plain.called(into, source, kind))
  setCopy(wrapper)
  REPLACED.add Replacement(
    number: number,
    owner: nil,
    name: "nimCopy",
    key: "value",
    is_on_top: proc(): bool = copyPlain() == wrapper,
    call: proc() = discard copyPlain().called(nil, nil, nil),
    restore: proc() = setCopy(plain),
  )


proc replaceAll() =
  ## Replace each routine that makes what is counted.
  DEPTH_COPY = 0
  if isCopyKnown(): replaceCopy()
  for name in NAMES_ARRAY: replaceArray(name)
  if not isDefined("Document"): return
  let
    document = globalNamed("Document").prototype
    element = globalNamed("Element").prototype
  document.replaceRoutine("createElement", elementWrapped)
  document.replaceRoutine("createElementNS", elementWrapped)
  document.replaceRoutine("importNode", cloneWrapped)
  globalNamed("Node").prototype.replaceRoutine("cloneNode", cloneWrapped)
  element.replaceRoutine("insertAdjacentHTML", insertWrapped)
  for owner in [element, globalNamed("ShadowRoot").prototype]:
    owner.replaceRoutine("innerHTML", markupWrapped, "set")
    owner.replaceRoutine("setHTMLUnsafe", markupWrapped)
  globalNamed("Range").prototype.replaceRoutine("createContextualFragment", cloneWrapped)
  for calls in CALLS_LAYOUT:
    if not isDefined(calls.owner): continue
    let
      named = globalNamed(calls.owner)
      owner = if calls.owner == "globalThis": named else: named.prototype
      maker = if calls.is_heard: focusWrapped else: sizeWrapped
    for name in calls.names: owner.replaceRoutine(name, maker, calls.key)



#[ Reader ]#

proc isObservable*(kind: cstring): bool {.importjs: """
(typeof PerformanceObserver === 'function' &&
  (PerformanceObserver.supportedEntryTypes || []).includes(#))""".}
  ## Tell whether engine gives entries of that kind.


proc hasTasks*(): bool = isObservable("longtask")
  ## Tell whether engine reports long tasks.


proc hasScripts*(): bool = isObservable("long-animation-frame")
  ## Tell whether engine names scripts of long frame.


proc unseen*(): set[Unseen] =
  ## List work that no figure shows here, and what engine does not report.
  result = {Unseen.Painting, Unseen.Collection, Unseen.Literals, Unseen.Host}
  if not hasTasks(): result.incl Unseen.Tasks
  if not hasScripts(): result.incl Unseen.Scripts


proc readCounts*(into: var Amounts) =
  ## Write running count of each measure but time.
  for measure in MeasureCounted: into[measure] = COUNTS[measure]


template quietly*(body: untyped) =
  ## Run work of tallier itself, of which nothing is counted.
  inc DEPTH_QUIET
  body
  dec DEPTH_QUIET


template storing*(storage: var Storage, blocks: int, body: untyped) = quietly: body
  ## Run work of tallier itself that keeps memory, of which page counts typed arrays alone.


template quiet*(work: untyped): untyped =
  ## Get value of work of tallier itself, of which nothing is counted.
  ##   Routine that is quiet inside alone is too late: JS makes its result before its body runs.
  inc DEPTH_QUIET
  try: work
  finally: dec DEPTH_QUIET


proc control() =
  ## Copy one value, make one typed array and one element, and measure it, by routines as they
  ##     now stand.
  let copied = CONTROL_COPIED
  CONTROL_COPIED.list[0] = copied.list[0] + 1
  discard arrayMade(1)
  if isDefined("document"):
    let made = globalNamed("document").createElement(cstring"i")
    discard made.getBoundingClientRect()  # Stands in no document, so forces no layout.


proc startCounters*(
  should_trace = false
): tuple[coverage: Coverages, gaps: array[Measure, set[Gap]]] =
  ## Start to count, and say which counters rose under control.
  ##   Tracing also keeps stack behind each count, from first tally that asks for it.
  ##   Counts then go back to where they stood, so tally that measures already sees no control.
  inc DEPTH_QUIET
  inc READERS
  if READERS == 1: replaceAll()

  # Run control as program runs, and see what rose.
  let
    counts = COUNTS
    depth = DEPTH_QUIET
    tracers = TRACERS
  DEPTH_QUIET = 0
  TRACERS = 0
  control()
  DEPTH_QUIET = depth
  TRACERS = tracers
  if should_trace:
    if TRACERS == 0:
      startStacks()
      inc TRACES
    inc TRACERS
  var has_risen: array[MeasureCounted, bool]
  for measure in MeasureCounted:
    has_risen[measure] = COUNTS[measure] > counts[measure]
    COUNTS[measure] = counts[measure]
  has_risen[Measure.TimeLayoutForced] = has_risen[Measure.SizesRead]  # Control forces no layout.

  # Say how far each count reaches.
  result.coverage[Measure.Time] = Coverage.Whole
  for measure in MeasureCounted:
    if has_risen[measure]: result.coverage[measure] = Coverage.Least
    let gap =
      case measure
      of Measure.Fills, Measure.BytesFilled: Gap.Target
      of Measure.BytesHeld: Gap.Engine
      of Measure.Elements, Measure.SizesRead, Measure.TimeLayoutForced:
        (if has_risen[measure]: Gap.Engine else: Gap.Target)
      else: (if has_risen[measure]: Gap.Compiler else: Gap.Engine)
    result.gaps[measure] = {gap}
  dec DEPTH_QUIET


proc numberTrace*(): int = TRACES
  ## Get number of trace whose stacks are held, so tally can tell whether it is its own still.


proc readCallers*(measure: Measure): Option[seq[Caller]] =
  ## Name routines behind each count of measure, none where nothing here can tell.
  case measure
  of Measure.Copies, Measure.BytesCopied: stacks_page.readCallers(Measure.Copies)
  of Measure.Allocations, Measure.BytesAllocated: stacks_page.readCallers(Measure.Allocations)
  of Measure.Elements: stacks_page.readCallers(measure)
  of Measure.SizesRead, Measure.TimeLayoutForced: stacks_page.readCallers(Measure.SizesRead)
  else: none(seq[Caller])


proc stopCounters*(should_trace = false) =
  ## Stop to count, once no tally reads, and put each routine back.
  ##   Wrapper under that of other script stays, since that one calls it still.
  if READERS == 0: return
  if should_trace: TRACERS = max(0, TRACERS - 1)
  dec READERS
  if READERS > 0: return
  for index in countdown(REPLACED.high, 0):
    if not REPLACED[index].is_on_top(): continue
    REPLACED[index].restore()
    REPLACED.delete(index)

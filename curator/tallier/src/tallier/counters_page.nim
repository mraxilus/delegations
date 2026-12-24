## Count copies, typed arrays and elements of page, from import alone.
##   Each routine that makes one is replaced while tally measures, and put back as last one stops.
##     So page pays nothing while stopped, since its own routines stand there.
##     Cost: first calls after each start run slower, as engine compiles their callers again.
##
##   |--------------------------------|-----------------------|--------------------------------|
##   | Routine replaced               | Measure               | What escapes                   |
##   |--------------------------------|-----------------------|--------------------------------|
##   | `nimCopy`                      | Copies, BytesCopied   | part of list passed as open    |
##   |                                |                       | array, which Nim slices        |
##   | constructor of each typed array| Allocations and bytes | literals, lists and objects    |
##   | `createElement` and its kin,   | Elements              | `outerHTML`, parser of page    |
##   |   `cloneNode`, `innerHTML`     |                       |                                |
##   |--------------------------------|-----------------------|--------------------------------|
##
##   Copy counts once, with all that it holds, since `nimCopy` calls itself for each part.
##     Its bytes are defined count, and no reading of engine. Typed array counts its real length,
##         and each number, flag, reference, character and member of set counts 8.
##       Character counts 8 too, since Nim holds string as list of numbers.
##     Cost: copy walks through wrapper once for each part, so page that is measured copies slower.
##   Fills are absent, since JS has no fill that compiler asks for by name.
##   Page may freeze or lack any routine here, so each counter must rise once under control.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/jsffi

import ./measures


type
  MeasureCounted = range[Measure.Copies..Measure.Elements]
    ## Define measures that wrappers count.

  Maker = proc(plain, owner, given: JsObject): JsObject
    ## Define wrapper, which takes routine it replaces, its owner and its arguments.

  Control = object  ## Define value that control copies, with list, so Nim copies it deep.
    list: seq[int]


const
  NAMES_ARRAY = [
    cstring"BigInt64Array", cstring"BigUint64Array", cstring"Float32Array",
    cstring"Float64Array", cstring"Int16Array", cstring"Int32Array", cstring"Int8Array",
    cstring"Uint16Array", cstring"Uint32Array", cstring"Uint8Array", cstring"Uint8ClampedArray",
  ]
    ## List constructors of typed arrays that `nim js` emits, and those that script asks for.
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
  DEPTH_QUIET* = 0  ## Count open stretches of tallier's own work.
  DEPTH_COPY = 0  ## Count copies open, of which outermost alone counts.
  COPY_PLAIN: JsObject  ## Hold `nimCopy` as page has it.
  RESTORES: seq[proc()]  ## Hold what puts each routine back.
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
proc isOverBuffer(given: JsObject): bool {.importjs: "(#[0] instanceof ArrayBuffer)".}
  ## Tell whether arguments ask for view over bytes that stand already.
proc routine(handler: proc(owner, given: JsObject): JsObject): JsObject {.
  importjs: "(function (handler) { return function () { return handler(this, arguments); }; })(#)"
.}
  ## Make routine of page that hands on its owner and each of its arguments.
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
proc arrayMade(count: int): JsObject {.importjs: "new Float64Array(#)".}
  ## Make typed array as code that Nim emits does.
proc called(plain, into, source, kind: JsObject): JsObject {.importjs: "#(#, #, #)".}
  ## Run copy of Nim itself.
proc isCopyKnown(): bool {.importjs: "(typeof nimCopy === 'function')@".}
  ## Tell whether program holds routine that copies.
proc copyPlain(): JsObject {.importjs: "(nimCopy)@".}
  ## Reach routine that copies, as it stands now.
proc replaceCopy(copy: JsObject) {.importjs: "nimCopy = #".}
  ## Send each copy of program through routine given.
proc toObject(copy: proc(into, source, kind: JsObject): JsObject): JsObject {.importjs: "#".}
  ## View routine of Nim as value of page.



#[ Wrappers ]#

proc copyWrapped(into, source, kind: JsObject): JsObject =
  ## Count one copy where it is outermost, and bytes of each part, then make it.
  if DEPTH_QUIET > 0: return COPY_PLAIN.called(into, source, kind)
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
  try: result = COPY_PLAIN.called(into, source, kind)
  finally: dec DEPTH_COPY


proc arrayWrapped(target, given, asked: JsObject): JsObject =
  ## Make typed array, and count it unless it views bytes that stand already.
  result = constructed(target, given, asked)
  if DEPTH_QUIET > 0 or given.isOverBuffer: return
  COUNTS[Measure.Allocations] += 1.0
  COUNTS[Measure.BytesAllocated] += result.byteLength.to(float)


proc countUnder(node: JsObject): float = node.querySelectorAll(cstring"*").length.to(float)
  ## Count elements that node holds, at each depth.


proc made(count: float) =
  ## Add elements to count, unless tallier makes them.
  if DEPTH_QUIET == 0: COUNTS[Measure.Elements] += count


proc elementWrapped(plain, owner, given: JsObject): JsObject =
  ## Make one element, and count it.
  made(1.0)
  plain.applied(owner, given)


proc cloneWrapped(plain, owner, given: JsObject): JsObject =
  ## Clone node, and count each element that clone holds, itself too.
  result = plain.applied(owner, given)
  let kind = result.nodeType.to(int)
  if kind == NODE_ELEMENT: made(1.0 + result.countUnder)
  elif kind == NODE_FRAGMENT: made(result.countUnder)


proc markupWrapped(plain, owner, given: JsObject): JsObject =
  ## Set markup of element, and count each element that it then holds.
  result = plain.applied(owner, given)
  made(owner.countUnder)


proc insertWrapped(plain, owner, given: JsObject): JsObject =
  ## Insert markup beside element, and count what tree of it gained.
  let
    root = owner.getRootNode()
    before = root.countUnder
  result = plain.applied(owner, given)
  made(root.countUnder - before)



#[ Replacement ]#

proc replace(owner: JsObject, name: cstring, wrapped: proc(plain: JsObject): JsObject) =
  ## Replace routine that owner holds under name, and keep what puts it back.
  ##   Setter of property is replaced where it has one, as `innerHTML` does.
  ##   Routine that page lacks or froze stays, and control then finds its counter still.
  let found = owner.described(name)
  if found.isUndefined or not found.configurable.to(bool): return
  let
    key = if found["set"].isUndefined: cstring"value" else: cstring"set"
    next = found.cloned
  if not found[key].isRoutine: return
  next[key] = wrapped(found[key])
  owner.define(name, next)
  RESTORES.add proc() = owner.define(name, found)


proc replaceRoutine(owner: JsObject, name: cstring, maker: Maker) =
  ## Replace routine by wrapper that also learns its owner and arguments.
  owner.replace(name, proc(plain: JsObject): JsObject =
    routine(proc(owner, given: JsObject): JsObject = maker(plain, owner, given)))


proc replaceAll() =
  ## Replace each routine that makes what is counted.
  DEPTH_COPY = 0
  if isCopyKnown():
    COPY_PLAIN = copyPlain()
    replaceCopy(copyWrapped.toObject)
    RESTORES.add proc() = replaceCopy(COPY_PLAIN)
  for name in NAMES_ARRAY:
    globalNamed("globalThis").replace(name, proc(plain: JsObject): JsObject =
      plain.trapped(arrayWrapped))
  if not isDefined("Document"): return
  let
    document = globalNamed("Document").prototype
    element = globalNamed("Element").prototype
  document.replaceRoutine("createElement", elementWrapped)
  document.replaceRoutine("createElementNS", elementWrapped)
  document.replaceRoutine("importNode", cloneWrapped)
  globalNamed("Node").prototype.replaceRoutine("cloneNode", cloneWrapped)
  element.replaceRoutine("innerHTML", markupWrapped)
  element.replaceRoutine("insertAdjacentHTML", insertWrapped)



#[ Reader ]#

proc readCounts*(into: var Amounts) =
  ## Write running count of each measure but time.
  for measure in MeasureCounted: into[measure] = COUNTS[measure]


template quietly*(body: untyped) =
  ## Run work of tallier itself, of which nothing is counted.
  inc DEPTH_QUIET
  body
  dec DEPTH_QUIET


template quiet*(work: untyped): untyped =
  ## Get value of work of tallier itself, of which nothing is counted.
  ##   Routine that is quiet inside alone is too late: JS makes its result before its body runs.
  inc DEPTH_QUIET
  try: work
  finally: dec DEPTH_QUIET


proc control() =
  ## Copy one value, and make one typed array and one element, by routines as they now stand.
  let copied = CONTROL_COPIED
  CONTROL_COPIED.list[0] = copied.list[0] + 1
  discard arrayMade(1)
  if isDefined("document"): discard globalNamed("document").createElement(cstring"i")


proc startCounters*(): tuple[coverage: Coverages, gaps: array[Measure, set[Gap]]] =
  ## Start to count, and say which counters rose under control.
  inc READERS
  if READERS == 1: replaceAll()
  var before, after: Amounts
  readCounts(before)
  control()
  readCounts(after)
  result.coverage[Measure.Time] = Coverage.Whole
  for measure in MeasureCounted:
    let has_risen = after[measure] > before[measure]
    if has_risen: result.coverage[measure] = Coverage.Least
    let gap =
      case measure
      of Measure.Fills, Measure.BytesFilled: Gap.Target
      of Measure.Elements: (if has_risen: Gap.Engine else: Gap.Target)
      else: (if has_risen: Gap.Compiler else: Gap.Engine)
    result.gaps[measure] = {gap}


proc stopCounters*() =
  ## Stop to count, once no tally reads, and put each routine back.
  if READERS == 0: return
  dec READERS
  if READERS > 0: return
  while RESTORES.len > 0:
    let restore = RESTORES.pop
    restore()

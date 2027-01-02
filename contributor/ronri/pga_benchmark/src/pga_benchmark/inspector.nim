## Read counts out of C compiler emits: terms, divisions, zero fills, intermediates, checks.
##   Library's operators are straight-line C, one function each. What that function spends
##   is countable from its text, deterministically. So regression in it is finding rather
##   than timing noise. Article VII.1 asks emitted code be read, and this reads it every run.
##   Reference forms are inline functions in same cache, counted same way. So both implementations
##   of gap list come from one reader.
##
##   Names are read back through compiler's own mangling. ASCII operator characters become
##     words (`bar` for `|`, `roof` for `^`). Other bytes become `X<hex>`, and any of those
##     appends `_`. Then `_u<n>` disambiguates overloads and `__<module>` names module.
##     Reader strips suffix from last `__`, then decodes head only where trailing `_` says
##     it was encoded.
##   Terms inside loop count once per trip where loop's bound is literal (`for b in Basis`,
##     `0 ..< 16`). Bound naming variable counts once, since trips are not in text.
##   Library chains (norm calls both norms; support calls three products) spend what their
##     callees spend. So counts are own body's, then total with callees found in same reading,
##     recursively.
##   Fill names type it fills, as `sizeof(tySet_...)`, and type reads as its bytes from definitions
##     of same C. So fill of two bytes counts two, and never width of result.
##
##   Cost: text reading is by substring, so pattern compiler changes would silently miss.
##     Suite `Internal: Inspector` holds reader to fixture and to this project's own nimcache.

{.experimental: "strictFuncs".}

import std/[algorithm, math, os, strutils, tables]


type  # Define function read from emitted C, and what its text spends.
  FunctionC* = object  ## Define one function read from emitted C.
    name*: string  ## Hold mangled name as emitted.
    symbol*: string  ## Spell demangled head, e.g. `∧`, `|∙`, `wedge`, `{}`.
    module*: string
      ## Hold module suffix after last `__`, e.g. `referenceZrigid3`; empty where name has none.
    overload*: int  ## Hold overload index `_u<n>`, `-1` where name carries none.
    parameters*: seq[string]
      ## List parameter type stems in order, e.g. `Multivector`, `Point`, `float`; `Result`
      ##   excluded.
    stem_result*: string
      ## Give stem of type call writes: `Result` parameter's, else return type's; `void` if none.
    is_inline*: bool  ## Mark function inline: true for `static N_INLINE`, false for `N_NIMCALL`.
    body*: string
      ## Hold text between function's braces, where each fill names bytes in place of its type.
  Counts* = object  ## Define what one function's text spends.
    multiplies*, adds*, subtractions*, divides*: int
      ## Count floating operations spelled as terms; divisions cost several multiplies each.
    fills_zero*: int
      ## Count `nimZeroMem` calls wider than one word, i.e. whole-object zero fills.
      ##   Fill of word or less is one store of zero, as set of bases at every algebra here is.
      ##     So is pair of scalars at 32 bits, whose fill then counts in bytes alone.
    bytes_zeroed*: int  ## Count bytes that every `nimZeroMem` call fills, of word or less too.
    fills_unsized*: int
      ## Count `nimZeroMem` calls whose type no definition sizes, which model refuses.
    intermediates*: int  ## Count local multivector objects declared.
    copies*: int  ## Count whole-object assignments and memory copies.
    checks*: int  ## Count error-flag branches after calls.
    calls*: int  ## Count call sites of other Nim functions, accessor reads excluded.
    allocations*: int  ## Count heap allocation calls.
    lines*: int  ## Count lines of body.


const  # Spell names compiler gives operators, types and modules in emitted C.
  SPECIALS = [
    ("backslash", "\\"), ("percent", "%"), ("dollar", "$"), ("colon", ":"), ("emark", "!"),
    ("qmark", "?"), ("minus", "-"), ("slash", "/"), ("tilde", "~"), ("roof", "^"),
    ("star", "*"), ("plus", "+"), ("amp", "&"), ("bar", "|"), ("dot", "."), ("at", "@"),
    ("eq", "="), ("lt", "<"), ("gt", ">"),
  ]
    ## List words compiler spells ASCII operator characters with, longest first.
  STEM_MULTIVECTOR* = "tyObject_Multivector"
    ## Spell type stem of library's dense object in emitted C.
  PREFIX_INSTANCE = "tyObject_MultivectorOf__"
    ## Spell C name every instance of library's `MultivectorOf` opens with, hash after it.
  ACCESSOR = "X5BX5D_"
    ## Spell mangled head of `[]`, whose calls are element reads and not counted as calls.
  MARK_LIBRARY = "illuminatedZpga"
    ## Mark every library module by substring of its module suffix, from its checkout path.
  MARK_REFERENCE = "referenceZ"
    ## Mark every typed reference module by prefix of its module suffix, as `bench` builds it.
  MODULE_DENSE = "dense"
    ## Name module suffix of dense form module, as bench entry beside it names it.
    ##   Build from elsewhere spells path before it, ending `Zdense`.
  OPENING_FILL = "nimZeroMem("  ## Spell opening of every zero fill, whose last argument is bytes.
  OPENING_SIZE = ", sizeof("  ## Spell argument of fill that names type, up to name.
  BYTES_WORD = 8  ## Count bytes one store of zero covers, i.e. of 64-bit register.
  SIZES_SCALAR = [
    ("NF", 8), ("NF32", 4), ("NF64", 8), ("NI", 8), ("NI8", 1), ("NI16", 2), ("NI32", 4),
    ("NI64", 8), ("NU", 8), ("NU8", 1), ("NU16", 2), ("NU32", 4), ("NU64", 8), ("NIM_BOOL", 1),
    ("NIM_CHAR", 1),
  ]
    ## Give bytes of each scalar that `nimbase.h` defines, on 64-bit host; alignment is same.
  MODULE_TIMED = "measurements"
    ## Name module suffix of timed calls, where library generic instantiates first unless
    ##   library does.



#[ Names ]#

func stripSuffix(name: string): string =
  ## Drop `_u<n>__module` or `_c<n>__module` suffix, leaving mangled head as encoded.
  let stop = name.rfind("__")
  if stop < 0: return name
  var i = stop - 1
  while i >= 0 and name[i] in Digits: dec i
  if i >= 1 and name[i] in {'u', 'c'} and name[i-1] == '_': name[0..<i-1]
  else: name[0..<stop]


func decode(head: string): string =
  ## Decode encoded head: `X<hex>` bytes and special words become characters.
  var i = 0
  while i < head.len:
    if head[i] == 'X' and i + 2 < head.len and head[i+1] in HexDigits and
        head[i+2] in HexDigits:
      result.add char(parseHexInt(head[i+1..i+2]))
      i += 3
      continue
    var is_special = false
    for (word, c) in SPECIALS:
      if head.continuesWith(word, i):
        result.add c
        i += word.len
        is_special = true
        break
    if not is_special:
      result.add head[i]
      inc i


func demangle*(name: string): string =
  ## Read symbol out of mangled function name.
  ##   Head ending in `_` was encoded and is decoded; plain head is identifier as written.
  let head = name.stripSuffix
  if head.len > 0 and head[^1] == '_': decode(head[0..<head.high])
  else: head


func stem(parameter: string): string =
  ## Read type stem of one C parameter or return type.
  ##   E.g. `Point` from `tyObject_Point__hash* p_p0`, and `float` from `NF`.
  ##   E.g. `Basis` from `tyEnum_Basis__hash`, and `set[Basis]` from `tySet_tyEnum_Basis__hash`.
  ##   Hash follows path of module, so stem drops it, and key holds on every machine.
  let text = parameter.strip
  if text.startsWith("tySet_"): return "set[" & text["tySet_".len..^1].stem & "]"
  for prefix in ["tyObject_", "tyEnum_", "tyDistinct_", "tyTuple_"]:
    if text.startsWith(prefix):
      let start = prefix.len
      var stop = start
      while stop < text.len and text[stop] notin {'_', '*', ' '}: inc stop
      return text[start..<stop]
  if text == "NF" or text.startsWith("NF "): return "float"
  if text == "NI" or text.startsWith("NI "): return "int"
  if text == "NIM_BOOL" or text.startsWith("NIM_BOOL "): return "bool"
  text.split(' ')[0]


func moduleSuffix(name: string): string =
  ## Read module suffix after last `__`; empty where name carries none.
  let at = name.rfind("__")
  if at < 0: "" else: name[at+2..<name.len]


func overloadIndex*(name: string): int =
  ## Read overload index `_u<n>` before module suffix; `-1` where name carries none.
  ##   Compiler numbers overloads in declaration order within module. So index is stable
  ##   where emission order is not.
  let stop = name.rfind("__")
  if stop < 0: return -1
  var i = stop - 1
  while i >= 0 and name[i] in Digits: dec i
  if i >= 1 and i < stop - 1 and name[i] == 'u' and name[i-1] == '_':
    parseInt(name[i+1..<stop])
  else: -1



#[ Functions ]#

func named(source: string, stems: openArray[(int, string)]): string =
  ## Name each `MultivectorOf` instance C source defines after library type of its count.
  ##   C names every instance `tyObject_MultivectorOf__<hash>`. So element count tells them
  ##     apart: `struct <name> {` holds `<array> elements;`, and `typedef NF <array>[<n>];`.
  ##     Field that carries alignment opens with `NIM_ALIGN(<bytes>)`, which is skipped.
  ##   Renamed instance reads `tyObject_<type>__<hash>`, as one type per object did. So every
  ##     reader below sees one stem per library type. Count no stem names keeps its C name.
  ##   First stem of shared count wins, since `multiReplace` applies earliest rename at each place.
  var counts: Table[string, int]
  let lines = source.splitLines
  for line in lines:
    if line.startsWith("typedef NF") and " tyArray__" in line and line.endsWith("];"):
      let
        start = line.find("tyArray__")
        bracket = line.rfind('[')
      counts[line[start..<bracket]] = parseInt(line[bracket+1..^3])
  var renames: seq[(string, string)]
  for index, line in lines:
    if not (line.startsWith("struct " & PREFIX_INSTANCE) and line.endsWith(" {")): continue
    if index + 1 >= lines.len: continue
    let
      instance = line["struct ".len..^3]
      field = lines[index+1].strip
      words = field.split(' ')
      array = if words.len > 1 and words[0].startsWith("NIM_ALIGN("): words[1] else: words[0]
    if not field.endsWith(" elements;") or array notin counts: continue
    for (count, stem) in stems:
      if count == counts[array]:
        renames.add (instance, "tyObject_" & stem & instance[PREFIX_INSTANCE.len-2..^1])
  source.multiReplace(renames)


func toMultiple(bytes, alignment: int): int =
  ## Raise bytes to next multiple of alignment, as C pads field and object.
  ceilDiv(bytes, alignment) * alignment


func sizesTypes*(source: string): Table[string, tuple[bytes, alignment: int]] =
  ## Read bytes and alignment of each type that C source defines, as its own compiler lays it out.
  ##   C defines type before it uses it: `typedef NU16 <set>;`, `typedef NF <array>[<n>];` or
  ##     `struct <object> {` with one field per line. So one pass in order sizes each type.
  ##   Type with field that no definition sizes is absent, as type of other shape is.
  var sizes: Table[string, tuple[bytes, alignment: int]]
  for (name, bytes) in SIZES_SCALAR: sizes[name] = (bytes, bytes)

  func extent(declaration: string): tuple[bytes, alignment: int] =
    ## Read bytes and alignment of declaration, as `NF x` or `NIM_ALIGN(16) tyArray__a elements`.
    ##   Zero bytes mark what no definition sizes; C gives no type of zero bytes here.
    var
      text = declaration.strip
      alignment = 1
    if text.startsWith("NIM_ALIGN("):
      let stop = text.find(')')
      alignment = parseInt(text["NIM_ALIGN(".len..<stop])
      text = text[stop+1..^1].strip
    let words = text.split(' ')
    if words.len != 2: return
    var (bytes, alignment_type) = sizes.getOrDefault(words[0], (0, 1))
    if words[0].endsWith("*") or words[1].startsWith("*"): (bytes, alignment_type) = (8, 8)
    let bracket = words[1].find('[')
    if bracket >= 0:
      let digits = words[1][bracket+1..^2]
      bytes *= (if digits.len > 0 and digits.allCharsInSet(Digits): parseInt(digits) else: 0)
    (bytes, max(alignment, alignment_type))

  # Size each definition in order.
  let lines = source.splitLines
  for index, line in lines:
    if line.startsWith("typedef ") and line.endsWith(";"):
      let
        declaration = line["typedef ".len..^2]
        size = extent(declaration)
        name = declaration.split(' ')[^1].split('[')[0]
      if size.bytes > 0: sizes[name] = size
    elif line.startsWith("struct ") and line.endsWith(" {"):
      var
        bytes = 0
        alignment = 1
        is_sized = true
      for field in lines.toOpenArray(index + 1, lines.high):
        if field.startsWith("}"): break
        let size = extent(field.strip(chars = {';', ' ', '\t'}))
        if size.bytes == 0:
          is_sized = false
          break
        bytes = bytes.toMultiple(size.alignment) + size.bytes
        alignment = max(alignment, size.alignment)
      if is_sized and bytes > 0:
        sizes[line["struct ".len..^3]] = (bytes.toMultiple(alignment), alignment)
  sizes


func sized(source: string): string =
  ## Write bytes of each zero fill in place of type that its `sizeof` names.
  ##   Fill of type that reader cannot size keeps its `sizeof`.
  let sizes = source.sizesTypes
  var position = 0
  while true:
    let opening = source.find(OPENING_FILL, position)
    if opening < 0: break
    let
      stop = source.find(';', opening)  # Fill is one statement, and no name in it holds `;`.
      at = source.find(OPENING_SIZE, opening, stop)
    if at >= 0:
      let size = sizes.getOrDefault(source[at+OPENING_SIZE.len..<stop-2])
      if size.bytes > 0:
        result.add source[position..<at] & ", " & $size.bytes & ")"
        position = stop
        continue
    result.add source[position..<stop]
    position = stop
  result.add source[position..^1]


func functionsIn*(emitted: string, stems: openArray[(int, string)] = []): seq[FunctionC] =
  ## Read every function definition of C source, with its parameter stems and body.
  ##   Instances of `MultivectorOf` are named first, after library type of their element count,
  ##     which `stems` maps. None is named where it is empty, as in fixture C.
  ##   Definition opens on one of these lines:
  ##     - `N_NIMCALL(<type>, <name>)(<params>) {`;
  ##     - `N_NOINLINE(<type>, <name>)(<params>) {`;
  ##     - `static N_INLINE(<type>, <name>)(<params>) {`.
  ##   Declarations end in `;` and are skipped. Body runs to brace closing that line's.
  let source = emitted.named(stems).sized
  var position = 0
  while position < source.len:
    let
      line_end = source.find('\n', position)
      stop = if line_end < 0: source.len else: line_end
      line = source[position..<stop]
    position = stop + 1
    let
      is_inline = line.startsWith("static N_INLINE(")
      is_call = line.startsWith("N_NIMCALL(") or line.startsWith("N_LIB_PRIVATE N_NIMCALL(") or
          line.startsWith("N_NOINLINE(") or line.startsWith("N_LIB_PRIVATE N_NOINLINE(")
    if not (is_inline or is_call) or not line.endsWith("{"): continue
    let
      parenthesis_open = line.find('(')
      comma = line.find(',', parenthesis_open)
      name_stop = line.find(')', comma)
    if comma < 0 or name_stop < 0: continue
    let
      name = line[comma+1..<name_stop].strip
      returns = line[parenthesis_open+1..<comma].stem
      parameters_start = line.find('(', name_stop)
      parameters_stop = line.rfind(')')
    if parameters_start < 0 or parameters_stop <= parameters_start: continue
    var
      parameters: seq[string]
      stem_result = returns
    for parameter in line[parameters_start+1..<parameters_stop].split(','):
      let stem = parameter.stem
      if stem.len == 0: continue
      if parameter.strip.endsWith(" Result"): stem_result = stem
      else: parameters.add stem
    var
      depth = 1
      i = position
    while i < source.len and depth > 0:
      if source[i] == '{': inc depth
      elif source[i] == '}': dec depth
      inc i
    result.add FunctionC(
      name: name,
      symbol: name.demangle,
      module: name.moduleSuffix,
      overload: name.overloadIndex,
      parameters: parameters,
      stem_result: stem_result,
      is_inline: is_inline,
      body: source[position..<i],
    )
    position = i


func sitesPlain(body: string): seq[string] =
  ## Read mangled name at every call site of Nim function in text holding no loop.
  ##   Accessor reads are excluded.
  ##   Call is identifier holding `__` followed by `(`; runtime helpers hold none.
  var i = 0
  while i < body.len:
    if body[i] notin IdentStartChars:
      inc i
      continue
    var stop = i
    while stop < body.len and body[stop] in IdentChars: inc stop
    let name = body[i..<stop]
    i = stop
    if stop < body.len and body[stop] == '(' and "__" in name and not name.startsWith(ACCESSOR):
      result.add name


func countIntermediates(body: string): int =
  ## Count local multivector declarations, i.e. lines `tyObject_Multivector__<id> T<n>_;`.
  for line in body.splitLines:
    let s = line.strip
    if s.startsWith(STEM_MULTIVECTOR & "__") and s.endsWith("_;") and " T" in s and '*' notin s:
      inc result


const  # Spell text that opens loop and its bound in emitted C, and bound depth of calls.
  OPENING_LOOP = "while (1) {"
    ## Spell opening of every loop compiler emits; bound is tested inside.
  OPENING_BOUND = "if ((!(("
    ## Spell opening of loop's bound test, e.g. `if ((!((i_1 < ((NI) 16))))) {`.
  PREFIX_BOUND = "((NI) "
    ## Mark text before literal bound; bound naming variable instead is unknown.
  DEPTH_CALLS_MOST = 32
    ## Set most calls deep that count of function follows, so cycle of calls ends.
    ##   Chosen by hand, far past chains of kernels, which call few levels deep (expected).


func startCounter(context, counter: string): int =
  ## Read value counter was last set to before loop, `<counter> = ((NI) <n>);`; zero else.
  let at = context.rfind(counter & " = ((NI) ")
  if at < 0: return 0
  let digits_start = at + counter.len + " = ((NI) ".len
  var stop = digits_start
  while stop < context.len and context[stop] in Digits: inc stop
  if stop == digits_start: 0 else: parseInt(context[digits_start..<stop])


func trips(inner, context: string): int =
  ## Read how many times loop body runs from its bound test and counter's start.
  ##   One where bound is not literal.
  let at = inner.find(OPENING_BOUND)
  if at < 0: return 1
  let start = at + OPENING_BOUND.len
  var i = start
  while i < inner.len and inner[i] in IdentChars: inc i
  let counter = inner[start..<i]
  if counter.len == 0: return 1
  let is_inclusive = inner.continuesWith(" <= ", i)
  if not is_inclusive and not inner.continuesWith(" < ", i): return 1
  i += (if is_inclusive: " <= ".len else: " < ".len)
  if not inner.continuesWith(PREFIX_BOUND, i): return 1
  i += PREFIX_BOUND.len
  var stop = i
  while stop < inner.len and inner[stop] in Digits: inc stop
  if stop == i: return 1
  let bound = parseInt(inner[i..<stop]) + (if is_inclusive: 1 else: 0)
  max(1, bound - startCounter(context, counter))


func countFills(body: string): tuple[fills, bytes, unsized: int] =
  ## Count fills wider than one word, bytes of every fill, and fills of no known bytes.
  ##   Fill of unknown bytes counts as fill, since it names object that reader met nowhere else.
  var at = body.find(OPENING_FILL)
  while at >= 0:
    let
      stop = body.find(";", at) - 1
      bytes = body[body.rfind(", ", at, stop)+2..<stop]
    if bytes.allCharsInSet(Digits):
      result.bytes += parseInt(bytes)
      if parseInt(bytes) > BYTES_WORD: inc result.fills
    else:
      inc result.fills
      inc result.unsized
    at = body.find(OPENING_FILL, stop)


func plain(body: string): Counts =
  ## Count spent terms of text holding no loop, i.e. once each.
  let (fills, bytes_zeroed, fills_unsized) = body.countFills
  Counts(
    multiplies: body.count(") * ("),
    adds: body.count(") + ("),
    subtractions: body.count(") - ("),
    divides: body.count(") / ("),
    fills_zero: fills,
    bytes_zeroed: bytes_zeroed,
    fills_unsized: fills_unsized,
    copies: body.count("(*Result) = ") + body.count("nimCopyMem(") + body.count("memcpy("),
    checks: body.count("NIM_UNLIKELY((*nimErr_))"),
    calls: body.sitesPlain.len,
    allocations: body.count("alloc(") + body.count("newSeq") + body.count("rawNewString"),
  )


func `+`*(a, b: Counts): Counts =
  ## Add counts field by field.
  Counts(
    multiplies: a.multiplies + b.multiplies,
    adds: a.adds + b.adds,
    subtractions: a.subtractions + b.subtractions,
    divides: a.divides + b.divides,
    fills_zero: a.fills_zero + b.fills_zero,
    bytes_zeroed: a.bytes_zeroed + b.bytes_zeroed,
    fills_unsized: a.fills_unsized + b.fills_unsized,
    intermediates: a.intermediates + b.intermediates,
    copies: a.copies + b.copies,
    checks: a.checks + b.checks,
    calls: a.calls + b.calls,
    allocations: a.allocations + b.allocations,
    lines: a.lines + b.lines,
  )


func `*`(c: Counts, trips: int): Counts =
  ## Scale spent terms by trips; declarations and lines are static and stay.
  Counts(
    multiplies: c.multiplies * trips,
    adds: c.adds * trips,
    subtractions: c.subtractions * trips,
    divides: c.divides * trips,
    fills_zero: c.fills_zero * trips,
    bytes_zeroed: c.bytes_zeroed * trips,
    fills_unsized: c.fills_unsized * trips,
    intermediates: c.intermediates,
    copies: c.copies * trips,
    checks: c.checks * trips,
    calls: c.calls * trips,
    allocations: c.allocations * trips,
    lines: c.lines,
  )


func weighted(body, context: string): Counts =
  ## Count spent terms with every loop's body weighted by its trips.
  ##   Nested loops multiply; text outside loops counts once.
  var
    position = 0
    outside = ""
  while true:
    let at = body.find(OPENING_LOOP, position)
    if at < 0:
      outside.add body[position..<body.len]
      break
    outside.add body[position..<at]
    var
      i = at + OPENING_LOOP.len
      depth = 1
    while i < body.len and depth > 0:
      if body[i] == '{': inc depth
      elif body[i] == '}': dec depth
      inc i
    let
      inner = body[at+OPENING_LOOP.len..<max(at+OPENING_LOOP.len, i-1)]
      before = context & body[0..<at]
    result = result + weighted(inner, before) * trips(inner, before)
    position = i
  result = result + plain(outside)


func sitesWeighted(body, context: string): CountTable[string] =
  ## Count calls of each callee, with each site in loop counted once per trip.
  ##   Callees then fold once per trip; sites outside loops count once.
  var
    position = 0
    outside = ""
  while true:
    let at = body.find(OPENING_LOOP, position)
    if at < 0:
      outside.add body[position..<body.len]
      break
    outside.add body[position..<at]
    var
      i = at + OPENING_LOOP.len
      depth = 1
    while i < body.len and depth > 0:
      if body[i] == '{': inc depth
      elif body[i] == '}': dec depth
      inc i
    let
      inner = body[at+OPENING_LOOP.len..<max(at+OPENING_LOOP.len, i-1)]
      before = context & body[0..<at]
      times = trips(inner, before)
    for callee, calls in sitesWeighted(inner, before): result.inc(callee, calls * times)
    position = i
  for callee in sitesPlain(outside): result.inc callee


func sitesCall(body: string): CountTable[string] =
  ## Count calls of each Nim function in body, by mangled name, once per loop trip.
  ##   Accessor reads are excluded.
  sitesWeighted(body, "")


func count*(body: string): Counts =
  ## Count what one function body spends, by text.
  ##   Terms count once per loop trip where loop's bound is literal; declarations and lines
  ##     count once.
  result = weighted(body, "")
  result.intermediates = body.countIntermediates
  result.lines = body.count('\n')



#[ Totals ]#

func key*(f: FunctionC): string =
  ## Spell key of function by symbol and parameter stems, e.g. `∧(Multivector,Multivector)`.
  f.symbol & "(" & f.parameters.join(",") & ")"


func isModule(f: FunctionC, module: string): bool =
  ## Decide whether module suffix names `module`, as built here or from elsewhere, `Z` before it.
  f.module == module or f.module.endsWith("Z" & module)


func isTimed*(f: FunctionC): bool =
  ## Decide whether function sits in module of timed calls, as built here or from elsewhere.
  f.isModule(MODULE_TIMED)


func isKept*(f: FunctionC, heads: openArray[string]): bool =
  ## Decide whether function belongs to library, reference or dense forms, i.e. to gap list.
  ##   C names generic instance after module that instantiates it first. In `bench`, where no
  ##     code of library instantiates it first, timed calls do. So it sits in `measurements`
  ##     beside helpers of bench. Head of measurand among `heads` tells it from them.
  MARK_LIBRARY in f.module or f.module.startsWith(MARK_REFERENCE) or
      f.isModule(MODULE_DENSE) or f.isTimed and f.symbol in heads


func keyed*(functions: seq[FunctionC], heads: openArray[string]): seq[(string, FunctionC)] =
  ## Tag functions `isKept` keeps, numbering those sharing stems by overload index.
  ##   Key then holds whatever order compiler emits them in: lowest index keeps bare key,
  ##     others append `#u<n>`.
  ##   `{}` over grade and antigrade, and `[]` read beside its `var` twin, collide.
  var
    groups: Table[string, seq[FunctionC]]
    order: seq[string]
  for f in functions:
    if not f.isKept(heads): continue
    if f.key notin groups: order.add f.key
    groups.mgetOrPut(f.key, @[]).add f
  for key in order:
    var group = groups[key]
    group.sort(proc (a, b: FunctionC): int = cmp(a.overload, b.overload))
    for i, f in group:
      let numbered = if i == 0: key else: key & "#u" & $f.overload
      result.add (numbered, f)


func countsFolded(
  own: Table[string, Counts], sites: Table[string, CountTable[string]]
): Table[string, Counts] =
  ## Count each function with its callees folded in, per call.
  ##   Pass `k` holds each function with calls down to `k` levels, read from pass before.
  ##     So each pass reads each pair of caller and callee once, however many calls join them.
  ##   Chain past `DEPTH_CALLS_MOST` calls counts as nothing from there on, so cycle ends.
  ##   Callee absent from reading (runtime, accessors) adds nothing, and nor does call of itself.
  ##   Cost: cycle that calls many times each way outgrows `int`, and raises `OverflowDefect`.
  result = own
  var deeper = own
  for level in 1..DEPTH_CALLS_MOST:
    for caller, counts in deeper.mpairs:
      counts = own[caller]
      for callee, calls in sites[caller]:
        if callee == caller or callee notin result: continue
        for count, count_callee in fields(counts, result[callee]): count += calls * count_callee
    if deeper == result: return
    swap(result, deeper)


func folded(
  functions: seq[FunctionC]
): (Table[string, Counts], Table[string, CountTable[string]]) =
  ## Read own counts and calls of each function once, keyed by mangled name.
  for f in functions:
    if f.name in result[0]: continue
    result[0][f.name] = count(f.body)
    result[1][f.name] = sitesCall(f.body)


func totals*(functions: seq[FunctionC]): Table[string, Counts] =
  ## Count each function with its callees folded in, keyed by mangled name.
  let (own, sites) = folded(functions)
  countsFolded(own, sites)


func totals*(functions: seq[FunctionC], roots: openArray[string]): Table[string, Counts] =
  ## Count named functions only, with their callees folded in; same fold as whole-cache one.
  ##   Reader wanting few functions asks for those, and gets same counts whole-cache fold gives.
  ##   Only functions roots reach are counted. Test build's own bodies are megabytes of C that
  ##   no root calls, and counting them cost minutes (Article IX.8).
  var
    positions: Table[string, int]
    own: Table[string, Counts]
    sites: Table[string, CountTable[string]]
    pending: seq[string]
  for position, f in functions:
    if f.name notin positions: positions[f.name] = position
  for name in roots:
    if name in positions: pending.add name
  while pending.len > 0:
    let name = pending.pop
    if name in own: continue
    let body = functions[positions[name]].body
    own[name] = count(body)
    sites[name] = sitesCall(body)
    for callee in sites[name].keys:
      if callee in positions and callee notin own: pending.add callee
  let counts = countsFolded(own, sites)
  for name in roots:
    if name in counts: result[name] = counts[name]



#[ Cache ]#

proc inspectCache*(directory: string, stems: openArray[(int, string)]): seq[FunctionC] =
  ## Read every function of every C file in nimcache directory, first definition kept.
  ##   `stems` names library type of each element count, as `functionsIn` reads it.
  ##   Inline functions are emitted once per module using them; duplicates share body.
  ##   Files are read in path order, so numbering of colliding keys is same on every
  ##   file system.
  var paths: seq[string]
  for path in walkDirRec(directory):
    if path.endsWith(".c"): paths.add path
  paths.sort
  var seen: Table[string, bool]
  for path in paths:
    for f in functionsIn(readFile(path), stems):
      if f.name in seen: continue
      seen[f.name] = true
      result.add f

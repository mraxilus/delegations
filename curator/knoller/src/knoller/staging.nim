## Enforce staging of compile time, and fix it (`koch fix`).
##   Each routine of compile-time family carries `compileTime` alike, and none carries runtime
##       pragma (STYLE.md §2).
##   Branch on what build fixes is `when`, never `if` (STYLE.md §3).
##   Member of family is routine compile time alone runs.
##     One kind is routine `Head.is_compile_time` reads (`declared.nim`, as `action-verb` reads it).
##       That is, its pragmas hold `compileTime`, or it nests in macro, `static:` or compile-time
##           routine.
##     Other kind is private routine every use of which lies in member, macro, `static:` block or
##         value of `const`.
##       That is, incidental const evaluation.
##     Rule reads use by name.
##     Operator has no name use spells, so rule reads its uses by mentions of type of its first
##         parameter.
##       Mention in `type` section, iterator or template defines that type's interface and is no
##           use.
##     Greatest such set holds, so members calling each other stay.
##   Body of `quote` or `genAst` is code macro emits, which runs where macro puts it.
##     Use there is runtime.
##     Routine declared there is no member, though it nests in macro.
##   Family is members of one module, staged where one routine carries its own `compileTime`.
##     Module staging none passes.
##   Each member carries its own pragma, nested one too.
##     Iterator and template pass, since Nim refuses `compileTime` on both.
##     Macro runs by its keyword.
##   Runtime pragmas, `inline`, `noinit`, `noinline` and `codegenDecl`, act on generated code alone.
##     Compiler generates none for compile-time routine, so each is superstition there.
##   Fix writes on line pragmas stand on, else line closing parameters (`Head.last`).
##     It drops each runtime pragma and puts `compileTime` among bare pragmas in dictionary order
##         (X.10).
##     Or it opens `{.compileTime.}` before `=` of body.
##   Fix widens line, so it is widener.
##     Off held line, it writes freely, and wrapping lays line out after.
##     On held line, it keeps width guard.
##   Branch on what build fixes is `if` whose condition, and each `elif` of its chain, read only:
##     Literals, operators, and type after `is`.
##     Constants.
##     Static and `typedesc` parameters and placeholders of routine around it.
##     Calls build answers (`CALLS_BUILD`), and `CALLS_VALUE` of static value.
##   Constant is one of these:
##     Name `const` binds at module level of file.
##     Local `const` above branch in its routine.
##     Name caller passes.
##   Any other name reads as runtime, so its chain passes.
##   `if` in value of `const`, macro, `static:` block or compile-time routine passes.
##     It is no runtime branch.
##     Nim 2.4.0 cannot read static parameter of macro in `when`.
##   Fix writes `when` for `if`, each `elif` and `else` kept.
##     Branch stays for hand where its scope bounds name or `defer`, since `when` opens none
##         (STYLE.md §1).
##     Line fix would widen past `LINE_MAX` stays for hand too.
##   Branch reads constants of other modules of its package from caller (`constants`), since rule
##       reads one file.
##     `constantsExported` reads those of one module.
##   Module (`.nim`) alone takes both rules: script and nimble file run in VM alone.
##
##   Cost: fewer findings, never false one, since rule reads use as word of code on its line.
##     So field or binding of member's name reads as use there, and keeps routine out of family.
##   Cost: false finding, which build refuses, where operator's runtime use goes through field.
##     Such use names no type of operator, so operator reads as member.
##     So fix stages routine runtime calls.
##   Cost: pair of private routines calling each other, used nowhere else, reads as members.
##   Cost: module staging nothing passes, so routine nesting in its macro keeps runtime pragma.
##   Cost: pragma block spanning lines is unread, so its routine stays for hand.
##   Cost: fewer findings, never false one, in two cases:
##     Condition spanning lines is unread.
##     Constant of package run does not read reads as runtime.
##   Cost: false fix, where branch calls template of other module that declares name there.
##     `when` lets that name out, so line below branch can read it in place of outer one.
##     Text of one file never shows it. Template of file itself is read (`writingCode`).
##   Cost: false finding, which build refuses, where runtime name from dependency spells constant.
##     Constant counts in each file of its package, imported or not.
##     So such runtime name reads as fixed.
##     Parameter of lambda that spells constant reads as fixed too.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
import ./[declared, form, reports, tokens, views]


const  #  List pragmas, words and calls that show what build fixes.
  PRAGMA_STAGE = "compileTime"  ## Name pragma each member of compile-time family carries.
  PRAGMAS_RUNTIME = ["codegenDecl", "inline", "noinit", "noinline"]
    ## List pragmas acting on generated code alone, which compile-time routine has none of.
  PRAGMAS_FOREIGN = ["compilerproc", "compilerRtl", "exportc", "exportcpp", "exportnims"]
    ## List pragmas that let code of other language, or compiler, call routine by name.
    ##   So no use in module says that compile time alone runs it.
    ##   `MARKS_FOREIGN` lists other set: marks of name whose spelling is not ours.
    ##     It lacks calls of compiler, and holds `importc` and more that give no caller.
  PRAGMAS_SPREADING = ["pragma", "push"]
    ## List pragmas that hand their words to routines below, by name of their own or by place.
  KEYWORDS_STAGED = ["proc", "func", "converter"]  ## List routine keywords Nim lets carry pragma.
  KEYWORDS_EXPANDED = ["iterator", "template"]
    ## List keywords of routine whose body runs where it is used, so mention there defines type.
  MODIFIERS_TYPE = ["var", "sink", "lent", "ptr", "ref"]  ## List words standing before type name.
  WORDS_OPERATOR = [
    "and", "div", "false", "in", "mod", "nil", "not", "notin", "of", "or", "shl", "shr", "true",
    "xor",
  ]
    ## List words of condition that are operator or literal, which build fixes where operands are.
  WORDS_TYPE = ["is", "isnot"]  ## List words whose right operand is type, which build fixes.
  CALLS_BUILD = ["compileOption", "compiles", "declared", "defined", "sizeof"]
    ## List calls build answers whatever their argument.
  CALLS_VALUE = ["card", "high", "len", "low", "ord"]
    ## List calls that stay static where their argument is: length, bounds, ordinal, cardinal.
  KEYWORDS_BOUND = [
    "const", "converter", "defer", "func", "iterator", "let", "macro", "method", "proc", "template",
    "type", "var",
  ]
    ## List keywords whose effect scope bounds, which `when` lets reach block around branch.
    ##   Each declares name, but `defer`, whose act then waits for end of that block.
    ##   Cost: any such word counts, so lambda or `q.type` in branch leaves it for hand too.
  KEYWORDS_SCOPE = ["block", "except", "finally", "for", "if", "of", "try", "while"]
    ## List keywords of statement whose body opens scope, so nothing in it reaches past it.
  KEYWORDS_CONTINUING = ["elif", "else"]
    ## List keywords that take scope of statement they continue: `if` opens one, and `when` none.


type  #  Define family of compile-time routines, by its members, and branch build could settle.
  Extent = tuple[first, last: int]  ## Define one-based lines of block, both included.

  Member = object  ## Define routine of compile-time family, as check reads it.
    head: Head
    is_staged: bool  ## Tell whether its pragmas hold `compileTime`.

  Branch = object  ## Define `if` on what build fixes, as fix reads it.
    line: int  ## Locate `if` by one-based line.
    at: int  ## Locate `if` in its line by index.
    condition: string  ## Quote condition, as written.
    is_bound: bool
      ## Tell whether scope of one branch bounds what it holds, which `when` would let out.


func keyDictionary(name: string): string =
  ## Read key of dictionary order: case and `_` ignored, as `idioms.nim` sorts pragmas.
  name.toLowerAscii.replace("_", "")


func isHolding(extent: Extent, line: int): bool =
  ## Decide whether one-based line lies inside extent.
  line >= extent.first and line <= extent.last


func lastBlock(lines: openArray[string], first, last: int): int =
  ## Find zero-based last line of block opened at line `first` whose head ends at line `last`:
  ##     each line below deeper than its opening, blank lines inside it included.
  let indent = lines[first].indentWidth
  result = last
  for k in last + 1 ..< lines.len:
    if lines[k].strip.len == 0: continue
    if lines[k].indentWidth <= indent: break
    result = k


func regions(lines: openArray[string]): tuple[fixed, typed, quoted: seq[Extent]] =
  ## Read blocks compile time alone runs, `const` and `static:`, and `type` sections.
  ##   Read bodies of `quote` and `genAst` too, which macro emits as code.
  for k, line in lines:
    let
      s = line.strip
      word = s.identifierAt(0)
      words = s.wordsCode
      extent = (k + 1, lines.lastBlock(k, k) + 1)
    if word == "const" or s.startsWith("static:"): result.fixed.add extent
    elif word == "type": result.typed.add extent
    if ("quote" in words and s.endsWith("do:")) or ("genAst" in words and s.endsWith(":")):
      result.quoted.add (k + 2, extent[1])


func mentions(lines: openArray[string], name: string): seq[int] =
  ## Read one-based line of each mention of name as word of code, as Nim compares names.
  let id = name.identity
  for k, line in lines:
    if line.wordsCode.anyIt(it.identity == id): result.add k + 1


func typeFirst(parameters: string): string =
  ## Read name of type first parameter group takes, modifier dropped: `a, b: O` gives `O`.
  let at = parameters.find(':')
  if at < 0: return ""
  var words = parameters[at + 1 .. ^1].wordsCode
  while words.len > 0 and words[0] in MODIFIERS_TYPE: words.delete(0)
  if words.len == 0: "" else: words[0]


func isInside(extents: openArray[Extent], line: int): bool =
  ## Decide whether one-based line lies inside any extent.
  for extent in extents:
    if extent.isHolding(line): return true
  false


func isSpreadingForeign(code: string): bool =
  ## Decide whether code hands pragma that gives routine foreign caller to routines below it.
  ##   E.g. `{.push exportc.}`, and `{.pragma: api, exportc.}` for each routine marked `api`.
  ##   Cost: name of pragma that other module declares so is unread.
  for pragma in code.pragmas:
    let words = pragma.wordsCode
    if words.len > 0 and words[0] in PRAGMAS_SPREADING and
        words.anyIt(it.isWordAmong(PRAGMAS_FOREIGN)):
      return true
  false


func members(source: string): seq[Member] =
  ## Read each member of compile-time family of source that carries pragma, in order of lines.
  ##   Read none where no routine carries its own `compileTime`.
  ##   Code outside module can use its private routines in two cases:
  ##     Module includes file.
  ##     Module spreads pragma that gives routine such caller.
  ##   So there only pragma or nesting counts.
  let
    code = source.codeOnly
    lines = code.splitLines
    heads = source.heads
    (fixed, typed, quoted) = lines.regions
    is_open = "include" in code.wordsCode or code.isSpreadingForeign
  if not heads.anyIt(PRAGMA_STAGE in it.pragmas): return
  var
    extents: seq[Extent]
    staged = fixed
    expanded: seq[Extent]
  for h in heads:
    let extent = (h.line, lines.lastBlock(h.line - 1, h.last - 1) + 1)
    extents.add extent
    if h.keyword == "macro": staged.add extent
    if h.keyword in KEYWORDS_EXPANDED: expanded.add extent

  # Read uses of each routine outside its own block: by name, or operator by type it takes.
  #   Line declaring name again, as forward declaration and its body do, is no use of it.
  #     Line that names it twice is one, as overload that calls it there.
  var uses = newSeq[seq[int]](heads.len)
  for k, h in heads:
    if h.is_operator:
      let name = h.parameters.typeFirst
      if name.len == 0: continue
      for line in lines.mentions(name):
        if extents[k].isHolding(line) or typed.isInside(line) or expanded.isInside(line): continue
        uses[k].add line
    else:
      for line in lines.mentions(h.name):
        if extents[k].isHolding(line): continue
        let id = h.name.identity
        if heads.anyIt(it.line == line and it.name.identity == id) and
            lines[line - 1].wordsCode.countIt(it.identity == id) < 2:
          continue
        uses[k].add line

  # Hold greatest set: drop private routine one of whose uses compile time does not alone run.
  var
    is_member = heads.mapIt(
      not quoted.isInside(it.line) and (
        it.is_compile_time or (
          not it.is_exported and it.keyword != "macro" and not is_open and
            not it.pragmas.anyIt(it.isWordAmong(PRAGMAS_FOREIGN))
        )
      )
    )
    is_changed = true
  while is_changed:
    is_changed = false
    for k, h in heads:
      if not is_member[k] or h.is_compile_time: continue
      var is_staged = uses[k].len > 0
      for line in uses[k]:
        if quoted.isInside(line):
          is_staged = false
          break
        if staged.isInside(line): continue
        var is_held = false
        for j in 0 ..< heads.len:
          if j != k and is_member[j] and extents[j].isHolding(line):
            is_held = true
            break
        if not is_held:
          is_staged = false
          break
      if not is_staged:
        is_member[k] = false
        is_changed = true
  for k, h in heads:
    if is_member[k] and h.keyword in KEYWORDS_STAGED:
      result.add Member(head: h, is_staged: PRAGMA_STAGE in h.pragmas)


func blockPragma(code: string): Option[tuple[open, close: int]] =
  ## Find `{.` and `.}` of last pragma block of code line; none where line holds no whole block.
  let open = code.rfind("{.")
  if open < 0: return none(tuple[open, close: int])
  let close = code.find(".}", open + 2)
  if close < 0: none(tuple[open, close: int]) else: some((open: open, close: close))


func itemsPragma(line, code: string; open, close: int): seq[string] =
  ## Read each item of pragma block of line, as written, split at commas outside brackets of code.
  var
    depth = 0
    start = open + 2
  for k in open + 2 .. close:
    let c = if k < close: code[k] else: ','
    if c in {'(', '[', '{'}: inc depth
    elif c in {')', ']', '}'}: dec depth
    elif c == ',' and depth == 0:
      let item = line[start ..< k].strip
      if item.len > 0: result.add item
      start = k + 1


func isCarryingRuntime(head: Head): bool =
  ## Decide whether routine's pragmas hold runtime pragma.
  head.pragmas.anyIt(it in PRAGMAS_RUNTIME)


func rewritten(line, code: string, depth_before: int): string =
  ## Write line with runtime pragmas dropped from its pragma block.
  ##   Line takes `compileTime` among its bare pragmas.
  ##   Where line holds no block, `{.compileTime.}` opens before `=` of body instead.
  let pragma = code.blockPragma
  if pragma.isSome:
    let (open, close) = pragma.get
    var items = line.itemsPragma(code, open, close).filterIt(
      it.identifierAt(0) notin PRAGMAS_RUNTIME
    )
    if not items.anyIt(it.identifierAt(0) == PRAGMA_STAGE):
      var at = 0
      while at < items.len and ':' notin items[at] and
          items[at].identifierAt(0).keyDictionary < PRAGMA_STAGE.keyDictionary:
        inc at
      items.insert(PRAGMA_STAGE, at)
    return line[0 ..< open] & "{." & items.join(", ") & ".}" & line[close + 2 .. ^1]

  # Find `=` opening body outside brackets; else end of code on line.
  var
    depth = depth_before
    at = -1
  for t in code.tokens:
    if t.kind == KindToken.Open: inc depth
    elif t.kind == KindToken.Close: dec depth
    elif t.kind == KindToken.Operator and depth == 0 and t.spelling(code) == "=":
      at = t.first
      break
  let
    is_ending = at < 0
    last = if is_ending: code.strip(leading = false).len else: at
    head = line[0 ..< last].strip(leading = false)
  head & " {." & PRAGMA_STAGE & ".}" & (if is_ending: "" else: " ") & line[last .. ^1]


func depthAt(lines: openArray[string], first, line: int): int =
  ## Count brackets lines from `first` up to `line`, both zero-based, leave open.
  for k in first ..< line:
    for c in lines[k]:
      if c in {'(', '[', '{'}: inc result
      elif c in {')', ']', '}'}: dec result


func checkFamilies*(path, source: string): seq[Report] =
  ## Report member of compile-time family lacking `compileTime` (STYLE.md §2).
  ##   Report member of staged family carrying runtime pragma (STYLE.md §2) too.
  ##   Report each at line its pragmas stand on.
  let lines = source.splitLines
  for member in source.members:
    let h = member.head
    if not member.is_staged:
      result.add initReport(
        path,
        h.last,
        Rule.FamilyCompileTime,
        "Routine compile time alone runs carries `compileTime`, as its family does; got `" &
          h.keyword & " " & h.name & "`.",
        help = "add `compileTime` to the pragmas of the routine",
      )
    elif h.isCarryingRuntime:
      let
        line = lines[h.last - 1]
        pragma = line.codeOnly.blockPragma
        shown =
          if pragma.isNone: h.pragmas.join(", ")
          else: line[pragma.get.open .. pragma.get.close + 1]
      result.add initReport(
        path,
        h.last,
        Rule.FamilyCompileTime,
        "Compile-time routine carries no runtime pragma; got `" & shown & "`.",
        help = "remove each runtime pragma from the routine",
      )


func fixFamilies*(path, source: string; held: Held): Fix =
  ## Add `compileTime` to each member check reports, and drop each runtime pragma, where held line
  ##     stays narrow.
  result.source = source
  let reports = checkFamilies(path, source)
  if reports.len == 0: return
  var
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
  for member in source.members:
    let h = member.head
    if member.is_staged and not h.isCarryingRuntime: continue
    let k = h.last - 1
    if code[k].rfind("{.") >= 0 and code[k].blockPragma.isNone: continue  # block spans lines
    let written = lines[k].rewritten(code[k], code.depthAt(h.line - 1, k))
    if held.isHeld(h.last) and written.isWide and not lines[k].isWide: continue
    lines[k] = written
    code[k] = written.codeOnly
    result.fixed.add initReport(path, h.last, Rule.FamilyCompileTime)
  result.source = lines.join("\n")


func fixFamilies*(path, source: string): Fix =
  ## Add `compileTime` to each member check reports, and drop each runtime pragma, unless line
  ##     would then be wide.
  fixFamilies(path, source, EVERY)


func isStaticCondition(code: string, fixed: openArray[string]): bool =
  ## Decide whether condition reads only what build fixes.
  ##   Build fixes these:
  ##     Literals, operators, and names `fixed` holds.
  ##     Calls build answers.
  ##     Length, bounds, ordinal and cardinal of static value.
  ##     Type after `is`.
  var
    k = 0
    is_read = false
  while k < code.len:
    let c = code[k]
    if c in {'0' .. '9'}:
      # Literal runs on through its fraction and suffix: `1.5`, `0x1F`, `2'u8`.
      while k < code.len and (code[k] in CHARS_NAME + {'\''} or
          (code[k] == '.' and k + 1 < code.len and code[k + 1] in {'0' .. '9'})):
        inc k
      is_read = true
      continue
    if c == '.':
      if k + 1 < code.len and code[k + 1] == '.':
        k += 2
        continue
      let word = code.identifierAt(k + 1)
      if word.len > 0 and word notin CALLS_VALUE: return false
      k += 1 + word.len
      continue
    if c notin CHARS_NAME:
      inc k
      continue
    let
      word = code.identifierAt(k)
      after = k + word.len
    var next = after
    while next < code.len and code[next] == ' ': inc next
    is_read = true
    if word in WORDS_TYPE:
      # Type follows `is`, with its brackets: `T is seq[int]`.
      let name = code.identifierAt(next)
      k = next + name.len
      let close = code.closing(k, '[')
      if close.isSome: k = close.get + 1
      continue
    if word in CALLS_BUILD:
      let close = code.closing(next, '(')
      if close.isNone: return false
      k = close.get + 1
      continue
    if word notin WORDS_OPERATOR and word notin fixed and
        not (word in CALLS_VALUE and next < code.len and code[next] == '('):
      return false
    k = after
  is_read


func colonCondition(code: string, at: int): Option[int] =
  ## Find `:` outside brackets opening branch whose keyword, `if`, `elif` or `else`, ends at index.
  ##   Return none where line holds no such `:`.
  var depth = 0
  for k in at ..< code.len:
    let c = code[k]
    if c in {'(', '[', '{'}: inc depth
    elif c in {')', ']', '}'}:
      dec depth
      if depth < 0: break
    elif c == ':' and depth == 0: return some(k)
  none(int)


func isStaticAt(code: string, at: int, fixed: openArray[string]): bool =
  ## Decide whether line closes condition from index on, which reads only what build fixes.
  let colon = code.colonCondition(at)
  colon.isSome and code[at ..< colon.get].isStaticCondition(fixed)


func wordsAt(code, word: string): seq[int] =
  ## Find index of each `word` of code standing alone, so `elif` never reads as `if`.
  var at = code.find(word)
  while at >= 0:
    let
      before = at == 0 or code[at - 1] notin CHARS_NAME
      after = at + word.len >= code.len or code[at + word.len] notin CHARS_NAME
    if before and after: result.add at
    at = code.find(word, at + word.len)


func isNaming(words, writing: openArray[string]): bool =
  ## Decide whether words name what writes code in place of its name, by identity of each.
  ##   It is code that routine takes, or template or macro of file (`writingCode`).
  ##   Such code can declare name or defer act.
  ##   Cost: branch that only passes that code on, as to `astToStr`, stays for hand too.
  writing.len > 0 and words.anyIt(it.identity in writing)


func writingCode(code: openArray[string], heads: openArray[Head]): seq[string] =
  ## Read identity of each template and macro of file that can declare name where it is called.
  ##   Template does where its body holds bound word, or calls such template above it.
  ##   Macro counts always, since its body never shows what it writes.
  ##   Cost: name that template keeps to itself, as each is without `inject`, counts too.
  for h in heads:
    if h.keyword == "macro": result.add h.name.identity
    if h.keyword != "template": continue
    let
      text = code[h.line - 1 .. code.lastBlock(h.line - 1, h.last - 1)].join("\n")
      (open, equal) = (text.find('('), text.find('='))
      close = if open in 0 ..< equal: text.closing(open, '(') else: none(int)
      words = text[close.get(max(equal, 0)) .. ^1].wordsCode  # type `var T` declares nothing
    if words.anyIt(it in KEYWORDS_BOUND) or words.isNaming(result): result.add h.name.identity


func isScope(lines: openArray[string], k: int): bool =
  ## Decide whether statement at zero-based line `k` opens scope for its body.
  ##   `elif` and `else` read it from line above at their indent that opens their chain.
  ##   So `else` of expression, whose `if` stands inside its line, reads as opening none.
  let indent = lines[k].indentWidth
  for j in countdown(k, 0):
    if lines[j].strip.len == 0 or lines[j].indentWidth > indent: continue
    let word = lines[j].strip.identifierAt(0)
    if lines[j].indentWidth == indent and word in KEYWORDS_CONTINUING: continue
    return lines[j].indentWidth == indent and word in KEYWORDS_SCOPE
  false


func isBound(lines: openArray[string], k: int, tail: string, writing: openArray[string]): bool =
  ## Decide whether branch opening at zero-based line `k` holds what its scope bounds.
  ##   Read text after its `:`, and lines below deeper than it.
  ##     Any word there counts, since bracket opens no scope: `(var a = b; a)`.
  ##     Body of statement that opens scope of its own holds its names, so it is passed.
  ##   Branch that names what writes code (`writing`) anywhere counts too.
  let words_tail = tail.wordsCode
  if words_tail.anyIt(it in KEYWORDS_BOUND) or words_tail.isNaming(writing): return true
  let indent = lines[k].indentWidth
  var scope = -1  # indent of statement whose scope holds line, where one does
  for j in k + 1 ..< lines.len:
    let s = lines[j].strip
    if s.len == 0: continue
    let width = lines[j].indentWidth
    if width <= indent: break
    let words = s.wordsCode
    if words.isNaming(writing): return true
    if scope >= 0 and width > scope: continue
    if words.anyIt(it in KEYWORDS_BOUND): return true
    scope = if lines.isScope(j): width else: -1
  false


func branchesStatic(source: string; constants: openArray[string]): seq[Branch] =
  ## Read each `if` whose condition, and each `elif` of its chain, reads only what build fixes.
  ##   Read only `if` outside value of `const`, macro, `static:` block and compile-time routine.
  let
    lines = source.split('\n')
    code = source.codeOnly.split('\n')
    heads = source.heads
    (fixed, _, _) = code.regions
    declared = source.declarations
    writing_file = code.writingCode(heads)
  var
    passed = fixed
    extents: seq[Extent]
  for h in heads:
    let extent = (h.line, code.lastBlock(h.line - 1, h.last - 1) + 1)
    extents.add extent
    if h.keyword == "macro" or h.is_compile_time: passed.add extent
  var global, runtime: seq[string]
  global.add constants
  for d in declared:
    if d.kind != KindName.Binding or d.reach != Reach.Global: continue
    if d.is_constant: global.add d.name else: runtime.add d.name
  let ids_runtime = runtime.mapIt(it.identity)
  global = global.filterIt(it.identity notin ids_runtime)
    # global `let` or `var` shadows constant of package

  for i, line in code:
    let one = i + 1
    if passed.isInside(one): continue
    for at in line.wordsAt("if"):
      let colon = line.colonCondition(at + 2)
      if colon.isNone: continue
      let (first, last) = (at + 2, colon.get)

      # Names build fixes here:
      #   Constants, and local constants above.
      #   Static parameters and placeholders of each routine around line.
      # Runtime parameter, binding or loop variable of one name shadows constant.
      #   So its name reads as runtime.
      # Code that routine around line takes, as `untyped` parameter, joins `writing` by identity.
      var
        names, shadowed = newSeq[string]()
        writing = writing_file
      names.add global
      for k, h in heads:
        if not extents[k].isHolding(one): continue
        names.add h.placeholders
        var group: seq[string]  # names sharing type of next piece: `a, b: static int`
        for piece in h.parameters.split({',', ';'}):
          let
            name = piece.strip(chars = Whitespace + {'`'}).identifierAt(0)
            colon = piece.find(':')
          if colon < 0 and '=' in piece:  # default whose literal fixes type at runtime
            shadowed.add name
            continue
          if name.len > 0: group.add name
          if colon < 0: continue
          let words = piece[colon + 1 .. ^1].wordsCode
          if words.len > 0 and words[0] in ["static", "typedesc", "type"]: names.add group
          else: shadowed.add group
          if words.anyIt(it.isWordAmong(["typed", "untyped"])):
            writing.add group.mapIt(it.identity)
          group = @[]
        shadowed.add group  # names with no type, which template reads as `untyped`
        writing.add group.mapIt(it.identity)
        for d in declared:
          if d.kind != KindName.Binding or d.reach != Reach.Local or d.line >= one or
              not extents[k].isHolding(d.line):
            continue
          if d.is_constant: names.add d.name else: shadowed.add d.name
      let before = line[0 ..< at].wordsCode
      for (keyword, name) in before.zip(before[min(1, before.len) .. ^1]):
        if keyword in ["let", "var"]: shadowed.add name  # e.g. `(let X = g(); if X: 1 else: 2)`
      for j in 0 .. i:
        let s = code[j].strip
        if not s.startsWith("for ") or " in " notin s or code.lastBlock(j, j) < i: continue
        for variable in s["for ".len ..< s.find(" in ")].split(','):
          shadowed.add variable.strip(chars = {' ', '(', ')'}).identifierAt(0)
      let ids_shadowed = shadowed.mapIt(it.identity)
      names = names.filterIt(it.identity notin ids_shadowed)
      if not line[first ..< last].isStaticCondition(names): continue

      # Chain: `elif` on same line after condition, or lines below at its indent.
      var
        is_static = true
        is_bound = false
      let is_statement = line[0 ..< at].strip.len == 0
      for e in line.wordsAt("elif"):
        if e < last: continue
        if not line.isStaticAt(e + 4, names): is_static = false
      if not is_statement:
        # Expression continues on lines deeper than its own; each `elif` there joins chain.
        #   Any bound word in it counts, since branch of expression can stand anywhere.
        for j in i .. code.lastBlock(i, i):
          let
            tail = if j == i: line[last + 1 .. ^1] else: code[j]
            s = tail.strip
          let words = s.wordsCode
          if words.anyIt(it in KEYWORDS_BOUND) or words.isNaming(writing): is_bound = true
          if j == i or s.identifierAt(0) != "elif": continue
          if not code[j].isStaticAt(code[j].indentWidth + 4, names): is_static = false
      if is_statement:
        is_bound = code.isBound(i, line[last + 1 .. ^1], writing)
        let indent = line.indentWidth
        for j in i + 1 ..< code.len:
          let s = code[j].strip
          if s.len == 0: continue
          if code[j].indentWidth < indent: break
          if code[j].indentWidth > indent: continue
          let word = s.identifierAt(0)
          if word notin ["elif", "else"]: break
          let
            after = code[j].indentWidth + word.len
            closing = code[j].colonCondition(after)
          if word == "elif" and not code[j].isStaticAt(after, names): is_static = false
          if closing.isSome and code.isBound(j, code[j][closing.get + 1 .. ^1], writing):
            is_bound = true
      if not is_static: continue
      result.add Branch(
        line: one,
        at: at,
        condition: lines[i][first ..< last].strip,
        is_bound: is_bound,
      )


func checkBranches*(path, source: string; constants: seq[string] = @[]): seq[Report] =
  ## Report `if` whose condition reads only what build fixes (STYLE.md §3).
  ##   Report it only outside code compile time alone runs.
  ##   `constants` names constants other modules of package export.
  for branch in source.branchesStatic(constants):
    result.add initReport(
      path,
      branch.line,
      Rule.StaticWhen,
      "Branch on static distinction is `when`; got `if " & branch.condition & "`.",
      expected = some("when " & branch.condition),
      help = "write `when` in place of `if`, since the build fixes the condition",
    )


func fixBranches*(path, source: string; constants: seq[string]): Fix =
  ## Write `when` for each `if` check reports, where its scope bounds nothing and line fits.
  result.source = source
  var lines = source.split('\n')
  let branches = source.branchesStatic(constants)
  for k in countdown(branches.high, 0):
    let branch = branches[k]
    if branch.is_bound: continue
    let
      line = lines[branch.line - 1]
      written = line[0 ..< branch.at] & "when" & line[branch.at + 2 .. ^1]
    if written.isWide and not line.isWide: continue
    lines[branch.line - 1] = written
    result.fixed.insert(initReport(path, branch.line, Rule.StaticWhen), 0)
  result.source = lines.join("\n")


func constantsExported*(source: string): seq[string] =
  ## Read name of each constant module exports at its level.
  ##   Branch of other module of its package reads it as fixed by build.
  let code = source.codeOnly.split('\n')
  for d in source.declarations:
    if d.kind != KindName.Binding or not d.is_constant or d.reach != Reach.Global: continue
    let line = code[d.line - 1]
    for at in line.wordsAt(d.name):
      let k = at + d.name.len
      if k < line.len and line[k] == '*':
        result.add d.name
        break

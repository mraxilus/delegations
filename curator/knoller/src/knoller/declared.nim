## Read each name Nim source declares, with its kind and reach (Article V.1, V.10, V.11).
##   Read value binding takes (V.2) or type takes (V.13) too.
##   Reads declarations alone:
##     Binding (`let`, `var`, `const`, `for`, `except … as`).
##     Routine, type, field, parameter, enum member and placeholder in generic brackets.
##   Foreign binding declares name foreign code reads by its spelling, so it is skipped.
##     It is routine whose pragmas hold word of `MARKS_FOREIGN`, as `importc` or `exportc`.
##     Its parameters are ours and are read.
##   Reach of binding is decided in `reach` alone:
##     Global where every enclosing block opens no scope (`when` chain, bare `let`, `var`, `const`
##         or `type`).
##     Local under routine or any other block.
##     Entry inside top-level `when isMainModule:` and outside routine.
##   Name template substitutes, i.e. its parameter, declares nothing of that name in its body.
##   Operator is backticked, so it is never read as name.
##   Parameter of type `typedesc` alone is generic (`is_generic`).
##     It stands for any type, as placeholder does (V.12).
##   `type` alone is same type to Nim, so it is generic too.
##   `typedesc[I]` holds placeholder `I`, so its parameter is not generic.
##   Routine is compile-time where its pragmas hold `compileTime`.
##   Routine is compile-time too where it nests in body that compile time alone runs.
##     Such body is macro, `static:`, or compile-time routine.
##   Macro itself reads by its keyword, and template body runs where it expands.
##     So neither marks itself.
##   Same walk reads head of each routine, operator among them (`heads`).
##     Head holds line, keyword, export, pragmas, parameters, placeholders, and compile time
##         as above.
##     So compile-time family reads one nesting (`staging.nim`).
##   Binding by `const` says so (`is_constant`), for branch on what build fixes.
##   Same walk reads each section bare keyword opens, with reach binding there takes
##       (`sectionsBare`).
##     Bare keyword is `const`, `let`, `var` or `type` alone on its line.
##     So doc of section reads where its names reach (`declarations.nim`).
##   Same walk marks each line of code inside body where `nim doc` reads no doc of declaration
##       (D1 b of #1020).
##     Marks stand in `linesBodied`.
##     Such body is under routine, block opening scope, macro or `static:`.
##     These bodies open none (suite "Article VI.9" of `test_declarations.nim`):
##       Body of `when`, entry block among them.
##       Body of bare section, and of type.
##       Body of template, whose docs `nim doc` reads where it expands.
##     So this reach differs from binding's, which reads template as routine and entry block as
##         its own.
##
##   Cost: text scanner, never parser.
##     Comments and strings are blanked first.
##     Multi-line signature is joined to its closing parenthesis.
##     Object variant branch is read as fields where it sits in `type` block.
##     Tuple type in brackets, and name `{.inject.}` makes, are unread.
##   Cost: boolean is read only where declaration shows it: type `bool`, or value literal
##       `true` or `false`. Boolean from call or expression holds by reading.
##   Cost: generic is read from type as signature spells it, so alias of `typedesc` is unread.
##   Cost: binding's value is read on binding's own line, and lines of its chain below it.
##     Such line opens `.` and continues its chain.
##     So value running past binding's line otherwise is unread (`value`).
##     Type's value is read on its own line alone, so alias wrapping after `=` names no type.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
import ./[kept, tokens, views]


const  #  List words that open or qualify declaration.
  MODIFIERS_CONCEPT = ["var", "ref", "ptr", "type"]
    ## List words standing before concept placeholder.
  TYPES_GENERIC = ["typedesc", "type"]
    ## List types that stand for any type alone on parameter, spelled as Nim compares names (V.12).
  ROOT_JAVASCRIPT* = "JsRoot"  ## Name type that each object of JavaScript inherits.
  MARKS_FOREIGN* = [
    "dynlib", "exportc", "exportcpp", "extern", "header", "importc", "importcpp", "importjs",
    "importobjc", ROOT_JAVASCRIPT,
  ]
    ## List words marking name foreign code reads by its spelling: pragma, or root of JavaScript
    ##     object.
    ##   Read as words among pragmas (`wordsPragma`), never inside other name.
    ##     Routine they mark declares no name of ours (`declarations`).
    ##     `{.push.}` stands over bindings they mark (`idioms.nim`).
    ##     `curator/audit` renames no name they mark, nor `entry.nim` moves it.


func isWordAmong*(word: string, marks: openArray[string]): bool =
  ## Decide whether marks hold word, as Nim compares names: `exportC` is `exportc`.
  marks.anyIt(word.len > 0 and it[0] == word[0] and cmpIgnoreStyle(it, word) == 0)


func pragmasNaming*(code, marks: openArray[string]): seq[string] =
  ## List each pragma that module names for one of marks, from its lines of code.
  ##   E.g. `api` of `{.pragma: api, cdecl.}`, whose list may run over lines.
  for i, line in code:
    if not line.strip.startsWith("{.pragma"): continue
    var words = line.wordsCode
    for j in i + 1 .. code.high:
      if ".}" in code[j-1]: break
      words.add code[j].wordsCode
    if words.anyIt(it.isWordAmong(marks)): result.add words[min(1, words.high)]


type  #  Define declared name, and what its rules need to know of it.
  KindName* {.pure.} = enum  ## Define what declaration introduces name.
    Binding, Routine, Type, Field, Parameter, Member, Placeholder

  Reach* {.pure.} = enum  ## Define how far binding reaches, which fixes its case (V.1, V.10).
    Local  ## Mark reach inside routine or block opening scope; every name not binding.
    Global  ## Mark reach at module level, under blocks opening no scope.
    Entry  ## Mark reach inside entry block, i.e. top-level `when isMainModule:`, outside routine.

  Declared* = object  ## Define one declared name with its place.
    name*: string
    line*: int
    kind*: KindName
    reach*: Reach  ## Give binding's reach; `Local` for every other kind.
    is_mutable*: bool  ## Tell whether binding is by `var`, which notation never excuses (III.5).
    is_constant*: bool
      ## Tell whether binding is by `const`, whose value build fixes (STYLE.md §3).
    is_boolean*: bool
      ## Tell whether name shows `bool` by type or literal value, or `func` returns it (V.4).
    is_generic*: bool
      ## Tell whether parameter is of type `typedesc` alone, which stands for any type (V.12).
    keyword*: string  ## Name keyword declaring routine, as `macro`; empty for every other kind.
    type_return*: string
      ## Name type routine returns, as signature spells it before its pragmas; empty where none.
    is_compile_time*: bool
      ## Tell whether pragmas of routine hold `compileTime`, or routine nests where compile time
      ##     alone runs.
    value*: string
      ## Hold value binding takes on its own line and lines below opening `.`.
      ##   Value is its element where tuple gives one to each name.
      ##   It stays empty where line gives none, or value runs past otherwise.
      ##   Type keeps text after `=` on its line, so alias names type it takes (V.13).

  Head* = object
    ## Define head of one routine, operator among them.
    ##   Compile-time family reads it so (`staging.nim`).
    ##   Foreign routine has none, as it declares no name of ours.
    name*: string  ## Name, or operator between its backticks, e.g. `==`.
    line*: int  ## Locate routine's keyword by one-based line.
    last*: int  ## Mark one-based line signature ends on: its pragmas, else `)` closing parameters.
    keyword*: string  ## Name keyword declaring routine, e.g. `func`.
    is_operator*: bool  ## Tell whether name stands in backticks, so no use spells it as word.
    is_exported*: bool  ## Tell whether `*` follows name, so other module may call it.
    is_compile_time*: bool
      ## Tell whether routine is compile-time one, as `Declared.is_compile_time` reads it.
    pragmas*: seq[string]  ## List words among its pragmas, values included (`wordsPragma`).
    parameters*: string  ## Hold text between parentheses of signature; empty where none.
    placeholders*: seq[string]  ## List placeholders of its generic brackets.

  SectionBare* = object
    ## Define section bare keyword opens: `const`, `let`, `var` or `type` alone on its line.
    line*: int  ## Locate keyword by one-based line.
    keyword*: string  ## Name keyword opening section, e.g. `const`.
    reach*: Reach  ## Reach binding takes on keyword's line, which every name of section shares.

  Opener = object  ## Define block enclosing line, by its opening line.
    indent: int
    head: string  ## Hold first word of opening line.
    is_scope_free: bool
      ## Tell whether block opens no scope: `when` chain, or bare section keyword.
    is_body: bool
      ## Tell whether block opens body where `nim doc` reads no doc of declaration.
      ##   Such body is scope, but type's body and template's, which reads where it expands.
    is_entry: bool
      ## Tell whether block is top-level `when isMainModule:`, where module runs as program.
    substituted: seq[string]
      ## List parameters of template, which its body names in place of argument.
    is_compile_time: bool
      ## Tell whether compile time alone runs body: macro, `static:`, or routine with
      ##     pragma `compileTime`.

  Walk = object  ## Define what one walk of source reads, so each list reads one nesting.
    names: seq[Declared]  ## List every declared name, with its line, kind and reach.
    heads: seq[Head]  ## List head of each routine.
    sections: seq[SectionBare]  ## List each section bare keyword opens.
    bodied: seq[bool]  ## Mark each line inside body where `nim doc` reads no doc.


func nameDeclared(piece: string): string =
  ## Read declared name from `name`, `name*`, `name: T`, `name = v`, `name {.pragma.}`.
  piece.strip.identifierAt(0)


func splitTop(text: string, separators: set[char]): seq[string] =
  ## Split text at separators outside brackets, so `array[2, int]` stays one piece.
  var
    depth = 0
    piece = ""
  for c in text:
    if c in {'(', '[', '{'}: inc depth
    elif c in {')', ']', '}'}: dec depth
    if depth == 0 and c in separators:
      result.add piece
      piece = ""
    else: piece.add c
  result.add piece


func indexTop*(text, mark: string): Option[int] =
  ## Find first `mark` outside brackets; none where text holds none.
  var depth = 0
  for k, c in text:
    if c in {'(', '[', '{'}: inc depth
    elif c in {')', ']', '}'}: dec depth
    elif depth == 0 and text.continuesWith(mark, k): return some(k)
  none(int)


func typeReturn(tail: string): string =
  ## Read type routine returns from signature after its parameters.
  ##   Type is text after `:`, before pragmas or `=` opening body.
  ##   Type is empty where signature names none.
  if not tail.startsWith(":"): return ""
  var text = tail[1 .. ^1]
  for mark in ["{.", " ="]:
    let at = text.find(mark)
    if at >= 0: text = text[0 ..< at]
  text.strip


func closing*(text: string, open: int): Option[int] =
  ## Find bracket closing one opened at index; none where text ends first.
  var depth = 0
  for k in open ..< text.len:
    if text[k] in {'(', '[', '{'}: inc depth
    elif text[k] in {')', ']', '}'}:
      dec depth
      if depth == 0: return some(k)
  none(int)


func closing*(text: string, open: int, bracket: char): Option[int] =
  ## Find bracket closing `bracket` at index; none where other text stands there or text ends first.
  if open < text.len and text[open] == bracket: text.closing(open) else: none(int)


func sideBinding(text: string): string =
  ## Cut binding text at its first `=` outside brackets, so value never reads as name.
  text[0 ..< text.indexTop("=").get(text.len)]


func valueBinding(text: string): string =
  ## Read value binding text gives after its first `=` outside brackets; empty where it gives none.
  let at = text.indexTop("=")
  if at.isNone: "" else: text[at.get + 1 .. ^1].strip


func typeBinding(text: string): string =
  ## Read type binding text states after `:` outside brackets; empty where it states none.
  let
    side = text.sideBinding
    colon = side.indexTop(":")
  if colon.isNone: "" else: side[colon.get + 1 .. ^1].strip


func isBooleanShown(text: string): bool =
  ## Decide whether declaration shows boolean: type `bool`, or value literal `true` or `false`.
  text.typeBinding == "bool" or text.valueBinding in ["true", "false"]


func isGenericShown(text: string): bool =
  ## Decide whether parameter shows type of `TYPES_GENERIC` alone, so it stands for any type.
  text.typeBinding.identity in TYPES_GENERIC


func isBalanced(text: string): bool =
  ## Decide whether every bracket text opens closes in it, so value ends on its line.
  var depth = 0
  for c in text:
    if c in {'(', '[', '{'}: inc depth
    elif c in {')', ']', '}'}: dec depth
    if depth < 0: return false
  depth == 0


func pairsBinding(text: string): seq[(string, string)] =
  ## Read names text binds, each with value it takes: `a = v` gives `v`, `(a, b) = (v, w)` gives
  ##     `v` and `w`. Value is empty where text gives none, runs past line, or tuple gives no one
  ##     value to each name.
  let
    value = text.valueBinding
    pieces = text.sideBinding.strip(chars = {' ', '(', ')'}).splitTop({','})
  var values = newSeq[string](pieces.len)
  if value.isBalanced:
    if pieces.len == 1: values[0] = value
    elif value.len > 1 and value[0] == '(' and value.closing(0) == some(value.high):
      let parts = value[1 ..< value.high].splitTop({','})
      if parts.len == pieces.len: values = parts.mapIt(it.strip)
  for k, piece in pieces:
    let name = piece.strip(chars = {' ', '(', ')'}).nameDeclared
    if name.len > 0 and name != "_": result.add (name, values[k])


func namesBinding(text: string): seq[string] =
  ## Read names text binds: `a`, `a, b: T`, `(a, b) = v`, `a {.used.} = v`.
  text.pairsBinding.mapIt(it[0])


func namesParameter(signature: string): seq[(string, bool, bool)] =
  ## Read parameters of text between parentheses.
  ##   Read each with whether it shows boolean, and whether it is generic.
  ##   `x, y: T; z = false` gives `x`, `y` and `z`, which is boolean; group shares its type.
  let pieces = signature.splitTop({',', ';'})
  var group: seq[string]
  for k, piece in pieces:
    let name = piece.nameDeclared
    if name.len > 0 and name != "_" and name != "var": group.add name
    if ':' in piece or '=' in piece or k == pieces.high:
      let (is_boolean, is_generic) = (piece.isBooleanShown, piece.isGenericShown)
      for member in group: result.add (member, is_boolean, is_generic)
      group = @[]


func isWriting(signature: string): bool =
  ## Decide whether text between parentheses takes `var` parameter, which routine writes.
  for piece in signature.splitTop({',', ';'}):
    if piece.typeBinding.identifierAt(0) == "var": return true
  false


func namesPlaceholder(text: string): seq[string] =
  ## Read placeholders of generic brackets or concept: `T`, `A, B: X`, `var C`, `N: static int`.
  for piece in text.splitTop({',', ';'}):
    var words = piece.strip.splitWhitespace
    while words.len > 1 and words[0] in MODIFIERS_CONCEPT: words.delete(0)
    if words.len == 0: continue
    let name = words.join(" ").nameDeclared
    if name.len > 0: result.add name


func readType(text: string, line: int, names: var seq[Declared]): KindName =
  ## Read type's name, value and placeholders, and enum's members on its line.
  ##   Give kind lines below declare:
  ##     `Member` under enum.
  ##     `Field` under object or alias.
  ##     `Placeholder` under concept.
  let name = text.identifierAt(0)
  if name.len == 0: return KindName.Field
  let
    value = text.valueBinding
    head = value.identifierAt(0)
  names.add Declared(name: name, line: line, kind: KindName.Type, value: value)
  var k = name.len
  if k < text.len and text[k] == '*': inc k
  let close = text.closing(k, '[')
  if close.isSome:
    for p in text[k + 1 ..< close.get].namesPlaceholder:
      names.add Declared(name: p, line: line, kind: KindName.Placeholder)
  if head == "enum":
    for m in value[head.len .. ^1].splitTop({','}):
      if m.nameDeclared.len > 0:
        names.add Declared(name: m.nameDeclared, line: line, kind: KindName.Member)
    return KindName.Member
  if head == "concept":
    for p in value[head.len .. ^1].namesPlaceholder:
      names.add Declared(name: p, line: line, kind: KindName.Placeholder)
    return KindName.Placeholder
  KindName.Field


func continued(lines: openArray[string], i: int): string =
  ## Read lines below line `i` that continue its value as steps of chain, each opening `.`, joined.
  ##   Return empty where none.
  var k = i + 1
  while k < lines.len and lines[k].indentWidth > lines[i].indentWidth and
      lines[k].strip.startsWith('.'):
    result.add lines[k].strip
    inc k


func isOpening(lines: openArray[string], i: int): bool =
  ## Decide whether next non-blank line sits deeper than line `i`, i.e. line opens block.
  var k = i + 1
  while k < lines.len and lines[k].strip.len == 0: inc k
  k < lines.len and lines[k].indentWidth > lines[i].indentWidth


func isSubstituted(openers: openArray[Opener], name: string): bool =
  ## Decide whether enclosing template substitutes name, so declaration there declares argument.
  openers.anyIt(name in it.substituted)


func reach(openers: openArray[Opener], is_scoped = false): Reach =
  ## Decide reach of binding under enclosing blocks, outermost first (V.1, V.10).
  ##   Routine makes local, entry block makes entry, and so does binding opening own scope
  ##       there (`for`, `except … as`). Global needs every enclosing block to open no scope.
  if openers.anyIt(it.head in KEYWORDS_ROUTINE): return Reach.Local
  if openers.anyIt(it.is_entry): return Reach.Entry
  if is_scoped or not openers.allIt(it.is_scope_free): return Reach.Local
  Reach.Global


func walk(source: string): Walk =
  ## Read each list of `Walk` from Nim source in one walk.
  let lines = source.codeOnly.splitLines
  result.bodied = newSeq[bool](lines.len)
  var
    openers: seq[Opener]
    indent_section = -1
    section_child = -1
    is_section_mutable = false
    is_section_constant = false
    indent_type = -1
    indent_object = -1
    indent_enum = -1
    i = 0
  while i < lines.len:
    let
      line = lines[i]
      s = line.strip
      indent = line.indentWidth
      one = i + 1
    if s.len == 0:
      inc i
      continue

    # Close blocks line leaves; branch of `when` chain keeps chain's freedom from scope.
    var closed = Opener(indent: -1)
    while openers.len > 0 and openers[^1].indent >= indent:
      let top = openers.pop
      if top.indent == indent: closed = top
    if indent_section >= 0 and indent <= indent_section:
      indent_section = -1
      section_child = -1
    if indent_type >= 0 and indent <= indent_type: indent_type = -1
    if indent_object >= 0 and indent <= indent_object: indent_object = -1
    if indent_enum >= 0 and indent <= indent_enum: indent_enum = -1
    result.bodied[i] = openers.anyIt(it.is_body)
    let
      word = s.identifierAt(0)
      rest = s[word.len .. ^1]
      is_chain = word in ["elif", "else"] and closed.indent == indent and
        closed.is_scope_free and closed.head in WORDS_CHAIN
      opener = Opener(
        indent: indent,
        head: word,
        is_scope_free: word == "when" or is_chain or (s == word and word in KEYWORDS_SECTION),
        is_entry: indent == 0 and word == "when" and "isMainModule" in s,
      )
      is_opening = lines.isOpening(i)
    var
      next = i + 1
      substituted: seq[string]
      is_compile_time_body = word == "static" and rest.strip == ":"

    block reading:
      if word in KEYWORDS_ROUTINE and rest.len > 0 and rest[0] == ' ':
        # Signature runs to matching parenthesis, across lines; pragmas follow it on same line.
        var
          text = s
          j = i
        while text.count('(') > text.count(')') and j + 1 < lines.len:
          inc j
          text.add lines[j]
        # Pragma block may open on its own line after balanced signature.
        if j + 1 < lines.len and lines[j + 1].strip.startsWith("{."):
          inc j
          text.add lines[j]
        next = j + 1

        # Walk name, placeholders, parameters, then return type; backticked name is operator.
        var k = word.len
        while k < text.len and text[k] == ' ': inc k
        var name, operator = ""
        if k < text.len and text[k] == '`':
          let close = text.find('`', k + 1)
          if close > k: operator = text[k + 1 ..< close]
          k = (if close < 0: text.len else: close + 1)
        else:
          name = text.identifierAt(k)
          k += name.len
        let is_exported = k < text.len and text[k] == '*'
        if is_exported: inc k
        var placeholders: seq[string]
        let close_generic = text.closing(k, '[')
        if close_generic.isSome:
          placeholders = text[k + 1 ..< close_generic.get].namesPlaceholder
          for p in placeholders:
            result.names.add Declared(name: p, line: one, kind: KindName.Placeholder)
          k = close_generic.get + 1
        while k < text.len and text[k] == ' ': inc k
        let close_signature = text.closing(k, '(')
        var
          is_writing = false
          signature = ""
        if close_signature.isSome:
          signature = text[k + 1 ..< close_signature.get]
          for (p, is_boolean, is_generic) in signature.namesParameter:
            if word == "template": substituted.add p
            result.names.add Declared(
              name: p,
              line: one,
              kind: KindName.Parameter,
              is_boolean: is_boolean,
              is_generic: is_generic,
            )
          is_writing = signature.isWriting
          k = close_signature.get + 1

        # Predicate is `func` returning `bool` that writes no `var` parameter; else action.
        let
          tail = text[min(k, text.len) .. ^1].strip
          is_predicate = word == "func" and not is_writing and tail.startsWith(":") and
            tail.identifierAt(1) == "bool"
          pragmas = text.wordsPragma
          is_foreign = pragmas.anyIt(it.isWordAmong(MARKS_FOREIGN))
          is_compile_time = "compileTime" in pragmas or openers.anyIt(it.is_compile_time)
        if name.len > 0 and not is_foreign:
          result.names.add Declared(
            name: name,
            line: one,
            kind: KindName.Routine,
            is_boolean: is_predicate,
            keyword: word,
            type_return: tail.typeReturn,
            is_compile_time: is_compile_time,
          )
        if (name.len > 0 or operator.len > 0) and not is_foreign:
          result.heads.add Head(
            name: if name.len > 0: name else: operator,
            line: one,
            last: j + 1,
            keyword: word,
            is_operator: operator.len > 0,
            is_exported: is_exported,
            is_compile_time: is_compile_time,
            pragmas: pragmas,
            parameters: signature,
            placeholders: placeholders,
          )
        is_compile_time_body = word == "macro" or is_compile_time
        break reading

      # Bare keyword opens section, whose names share reach binding takes on its line.
      if word in KEYWORDS_SECTION and rest.strip.len == 0:
        result.sections.add SectionBare(line: one, keyword: word, reach: openers.reach)
      if word == "type" and rest.strip.len == 0:
        indent_type = indent
        break reading
      if word == "type" or (indent_type >= 0 and indent == indent_type + 2):
        if "=" in s:
          var read: seq[Declared]
          let below = (if word == "type": rest.strip else: s).readType(one, read)
          result.names.add read.filterIt(
            not (it.kind == KindName.Type and openers.isSubstituted(it.name)),
          )
          if below == KindName.Member: indent_enum = indent
          elif below == KindName.Field: indent_object = indent
        break reading

      if indent_enum >= 0 and indent > indent_enum:
        for m in s.splitTop({','}):
          if m.nameDeclared.len > 0:
            result.names.add Declared(name: m.nameDeclared, line: one, kind: KindName.Member)
        break reading

      if indent_object >= 0 and indent > indent_object:
        # Field side runs to its type; `case` names variant's discriminator.
        let text = if word == "case": rest else: s
        if word notin ["of", "else", "elif", "when"]:
          for name in text[0 ..< text.indexTop(":").get(0)].splitTop({','}):
            if name.nameDeclared.len > 0:
              result.names.add Declared(
                name: name.nameDeclared,
                line: one,
                kind: KindName.Field,
                is_boolean: text.isBooleanShown,
              )
        break reading

      if word in KEYWORDS_BINDING:
        if rest.strip.len == 0:
          indent_section = indent
          is_section_mutable = word == "var"
          is_section_constant = word == "const"
        else:
          for (name, value) in (rest & lines.continued(i)).pairsBinding:
            if openers.isSubstituted(name): continue
            result.names.add Declared(
              name: name,
              line: one,
              kind: KindName.Binding,
              reach: openers.reach,
              is_mutable: word == "var",
              is_constant: word == "const",
              is_boolean: rest.isBooleanShown,
              value: value,
            )
        break reading

      if indent_section >= 0 and indent > indent_section:
        # First line under keyword fixes child indent; deeper line continues value above it.
        if section_child < 0: section_child = indent
        if indent == section_child and (s.indexTop(":").get(0) > 0 or s.indexTop("=").get(0) > 0):
          for (name, value) in (s & lines.continued(i)).pairsBinding:
            if openers.isSubstituted(name): continue
            result.names.add Declared(
              name: name,
              line: one,
              kind: KindName.Binding,
              reach: openers.reach,
              is_mutable: is_section_mutable,
              is_constant: is_section_constant,
              is_boolean: s.isBooleanShown,
              value: value,
            )
        break reading

      if word == "for":
        let at = rest.find(" in ")
        if at > 0:
          for name in rest[0 ..< at].namesBinding:
            result.names.add Declared(
              name: name,
              line: one,
              kind: KindName.Binding,
              reach: openers.reach(is_scoped = true),
            )
        break reading

      if word == "except":
        let at = rest.find(" as ")
        if at >= 0:
          let name = rest[at + 4 .. ^1].strip(chars = {' ', ':'}).nameDeclared
          if name.len > 0:
            result.names.add Declared(
              name: name,
              line: one,
              kind: KindName.Binding,
              reach: openers.reach(is_scoped = true),
            )

    if is_opening:
      var held = opener
      held.substituted = substituted
      held.is_compile_time = is_compile_time_body
      held.is_body = not held.is_scope_free and word != "template" and word != "type" and
        indent_type < 0 and indent_object < 0 and indent_enum < 0
      openers.add held
    i = next


var WALK_KEPT {.threadvar.}: Kept[Walk]
  ## Keep walk of last text that thread read, as `tokens.nim` keeps its tokens.


template walked(source: string): Walk =
  ## Read walk of source, unless it is text that thread read last (`kept.nim`).
  ##   It is template, so list that caller takes is copied alone, and three others are not.
  WALK_KEPT.read(source, walk)


func declarations*(source: string): seq[Declared] =
  ## Read every declared name of Nim source with its line, kind and reach.
  {.cast(noSideEffect).}: result = source.walked.names  # Answer hangs from text alone.


func heads*(source: string): seq[Head] =
  ## Read head of each routine of Nim source, operator among them, in order of its lines.
  {.cast(noSideEffect).}: result = source.walked.heads  # Answer hangs from text alone.


func sectionsBare*(source: string): seq[SectionBare] =
  ## Read each section bare keyword of Nim source opens, with its reach, in order of its lines.
  {.cast(noSideEffect).}: result = source.walked.sections  # Answer hangs from text alone.


func linesBodied*(source: string): seq[bool] =
  ## Mark each line of code of Nim source inside body where `nim doc` reads no doc of declaration.
  ##   Lines are zero-based.
  ##   Blank line, comment, and line signature continues, hold none.
  {.cast(noSideEffect).}: result = source.walked.bodied  # Answer hangs from text alone.

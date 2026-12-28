## Write each landmark index as alias its type declares, as V.8 gives, and fix it (`koch fix`).
##   E.g. `Grade.vector`, never `Grade(1)`.
##   Caller reads aliases of package and of library it builds on (`landmarksDeclared`).
##     Caller passes them in (`NamesPackage`).
##   Alias is template or routine at module level whose one parameter is `typedesc[T]`
##       (`aliasesDeclared`).
##     It is alias only where it returns `T`, and its body is one expression, on its line or alone
##         below it.
##     `T` is type, or placeholder whose constraint lists types (`[G: Grade | GradeAnti]`).
##   Body is read for each type (`indexNamed`):
##     - `when G is GradeAnti: … else: …` takes branch of type;
##     - conversion of constant to placeholder or to type itself, as `G(1)`, names index;
##     - `t.low`, `G.low` or `T.low` names index alias `low` names, read through it.
##   Constant is literal, name and arithmetic (`CHARS_INDEX`).
##     So `sample` of `Coefficient(rand(…))` names none.
##   Other `when` branches on configuration, as `origin` does, and other body names no index.
##     So no bare form matches it.
##   Alias declared under `when`, as `infinity` is, exists in one configuration alone.
##     So fix never writes it, and it names no index here.
##   Bare form is conversion `T(…)` whose argument, spaces aside, is index of alias of `T`
##       (`conversionsBare`).
##     Body of alias itself passes, so its own index stays.
##   Fix writes alias where one names index.
##     Where several do, it writes `low` or `high` among them (Architect's ruling, #443).
##       Library writes grade so in 20 of 21 places.
##       Other choice stays for hand.
##     Edit replaces conversion whole, and `.` binds tighter than any prefix operator before it.
##       So reading holds.
##   Edits apply once, before chain, on source as given, as type conversions do.
##     None moves line, so fence holds, and none lands on fenced line.
##     Edit widening narrow line past `LINE_MAX`, or touching span other edit writes, stays for
##         hand.
##
##   Cost: alias read through `low` and `high` of enum names no index, as `Basis.scalar` does.
##     It names none since `low` and `high` of enum are builtin.
##     `ord(Basis.high) + 1` counts bases elsewhere, and only reading tells it from antiscalar.
##   Cost: where no alias names index, as for `Basis.scalar.succ`, rule is silent, since new alias
##       is choice of design.
##   Cost: module that sees type and not its alias fails to build, since fix reads no import.
##     Build of fixed tree reads it.
##     `low` and `high` would build there, as builtin, and name other index.
##       So fix writes either only where source declaring type declares it too, or index does below
##           it (`is_apart`).
##       Module that imports type alone from such source, by `from`, is unread.
##   Cost: name of type or of index that parameter or local takes anywhere in file keeps each index
##       of it for hand.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]
import ./[declared, edits, form, reports, rules, tokens, views]


type  #  Define landmark, alias that names it, and conversion that writes it bare.
  Alias = object  ## Define template or routine naming landmark of type by its one `typedesc`.
    name: string  ## Name alias, as `vector`.
    types: seq[string]  ## List each type it applies to: placeholder's constraint, or type itself.
    placeholder: string  ## Name placeholder `typedesc` takes, as `G`; empty where type is named.
    parameter: string  ## Name its parameter, as `t`.
    body: string  ## Hold its one expression, as code reads it.
    line: int  ## Locate body by one-based line.
    source: int  ## Locate source declaring it by its index among those read.

  Landmark* = object  ## Define landmark index of type, and each alias naming it.
    name*: string  ## Name type, as `Grade`.
    index*: string  ## Hold index as body spells it, with no whitespace, as `DIMENSIONS-1`.
    aliases*: seq[string]  ## List each alias naming index, in order read.
    is_apart*: bool
      ## Tell whether alias fix writes shares name with builtin, and no source declaring type
      ##     declares it.

  Bare = object  ## Define conversion writing landmark index bare.
    line: int  ## Locate type name by zero-based line.
    first: int  ## Locate type name by byte offset.
    after: int  ## Bound conversion by byte offset after closing parenthesis.
    got: string  ## Quote conversion as written.
    landmark: Landmark


const  #  List words and characters that show alias, and aliases that fix prefers.
  KEYWORDS_ALIAS = ["func", "proc", "template"]  ## List keywords declaring alias.
  ALIASES_PREFERRED = ["low", "high"]
    ## Alias fix writes where several name one index, as library writes grade (#443).
  CHARS_INDEX = {'A' .. 'Z', 'a' .. 'z', '0' .. '9', '_', '+', '-', '*'}
    ## List characters constant index is written in: literal, name and arithmetic.
    ##   Constant index is never call, field, float, range or string.


func spaceless(text: string): string =
  ## Write text with no whitespace, as index compares spaces aside.
  for c in text:
    if c notin Whitespace: result.add c


func aliasesDeclared(source: string): seq[Alias] =
  ## Read each alias source declares at module level.
  ##   Alias is template or routine whose one parameter is `typedesc[T]`, which returns `T`.
  ##     It is alias only where its body is one expression.
  let lines = source.codeOnly.split('\n')
  for i, line in lines:
    let keyword = line.identifierAt(0)
    if line.indentWidth > 0 or keyword notin KEYWORDS_ALIAS: continue
    let name = line.identifierAt(keyword.len)
    if name.len == 0: continue
    var k = line.find(name, keyword.len) + name.len
    if k < line.len and line[k] == '*': inc k

    # Read placeholders with constraints, as `[G: Grade | GradeAnti]`.
    var constrained: seq[(string, seq[string])]
    if k < line.len and line[k] == '[':
      let close = line.closing(k)
      if close.isNone: continue
      for piece in line[k + 1 ..< close.get].split({',', ';'}):
        let colon = piece.find(':')
        if colon <= 0: continue
        let types = piece[colon + 1 .. ^1].split('|').mapIt(it.strip)
        constrained.add (piece[0 ..< colon].strip, types)
      k = close.get + 1
    let close = line.closing(k, '(')
    if close.isNone: continue

    # Read one parameter `t: typedesc[T]`, then return type `T` before `=`.
    let
      parameter = line[k + 1 ..< close.get]
      colon = parameter.find(':')
      tail = line[close.get + 1 .. ^1]
      equal = tail.indexTop(" =")
    if colon < 0 or parameter.indexTop(",").isSome or parameter.indexTop(";").isSome: continue
    let kind = parameter[colon + 1 .. ^1].spaceless
    if not kind.startsWith("typedesc[") or not kind.endsWith("]") or equal.isNone: continue
    let held = kind["typedesc[".len ..< kind.high]
    if tail[0 ..< equal.get].spaceless != ":" & held: continue
    var alias = Alias(name: name, parameter: parameter[0 ..< colon].strip)
    let at = constrained.mapIt(it[0]).find(held)
    if at >= 0:
      alias.placeholder = held
      alias.types = constrained[at][1]
    else: alias.types = @[held]

    # Read body: rest of line, else one line below it, which no other line of body follows.
    let rest = tail[equal.get + " =".len .. ^1].strip
    if rest.len > 0:
      alias.body = rest
      alias.line = i + 1
    else:
      var j = i + 1
      while j < lines.len and lines[j].strip.len == 0: inc j
      if j == lines.len or lines[j].indentWidth == 0: continue
      var next = j + 1
      while next < lines.len and lines[next].strip.len == 0: inc next
      if next < lines.len and lines[next].indentWidth > 0: continue
      alias.body = lines[j].strip
      alias.line = j + 1
    result.add alias


func indexNamed(aliases: openArray[Alias]; name, kind: string; depth = 0): string =
  ## Read index alias `name` names for type `kind`, through other aliases; empty where none.
  ##   Chain longer than aliases reads one of them twice, so it is cycle and names none.
  if depth == aliases.len: return
  for alias in aliases:
    if alias.name != name or kind notin alias.types: continue
    let selves = [alias.placeholder, alias.parameter, kind].filterIt(it.len > 0)
    var body = alias.body

    # Take branch of `when` on type; other condition branches on configuration.
    if body.startsWith("when "):
      let colon = body.indexTop(":")
      if colon.isNone: return
      let
        condition = body["when ".len ..< colon.get].split(" is ")
        branches = body[colon.get + 1 .. ^1]
        otherwise = branches.indexTop("else:")
      if otherwise.isNone or condition.len != 2 or condition[0].strip notin selves: return
      body =
        if condition[1].strip == kind: branches[0 ..< otherwise.get].strip
        else: branches[otherwise.get + "else:".len .. ^1].strip

    # Read conversion of constant to placeholder or type itself, else alias read through.
    let
      head = body.identifierAt(0)
      rest = body[head.len .. ^1]
    if head notin selves: return
    if rest.startsWith("(") and rest.closing(0) == some(rest.high):
      let index = rest[1 ..< rest.high].spaceless
      return (if index.len > 0 and index.allIt(it in CHARS_INDEX): index else: "")
    if rest.startsWith(".") and rest[1 .. ^1].identifierAt(0) == rest[1 .. ^1]:
      return aliases.indexNamed(rest[1 .. ^1], kind, depth + 1)
    return


func written(landmark: Landmark): string =
  ## Read alias fix writes for landmark: one alias, else `low` or `high` among several.
  ##   Empty where choice stays for hand.
  if landmark.aliases.len == 1: return landmark.aliases[0]
  for preferred in ALIASES_PREFERRED:
    if preferred in landmark.aliases: return preferred


func landmarksDeclared*(sources: openArray[string]): seq[Landmark] =
  ## Read each landmark index aliases of sources name, with each alias naming it, in order read:
  ##     modules of package, then those of library it builds on.
  var aliases: seq[Alias]
  for k, source in sources:
    for alias in source.aliasesDeclared:
      aliases.add alias
      aliases[^1].source = k
  for alias in aliases:
    for kind in alias.types:
      let index = aliases.indexNamed(alias.name, kind)
      if index.len == 0: continue
      let at = result.mapIt((it.name, it.index)).find((kind, index))
      if at < 0: result.add Landmark(name: kind, index: index, aliases: @[alias.name])
      elif alias.name notin result[at].aliases: result[at].aliases.add alias.name

  # Find sources declaring type of each `low` and `high`, whose module may see builtin alone.
  for landmark in result.mitems:
    let (name, written) = (landmark.name, landmark.written)
    if written notin ALIASES_PREFERRED: continue
    let homes = toSeq(0..sources.high).filterIt(
      name in sources[it] and
      sources[it].declarations.anyIt(it.kind == KindName.Type and it.name == name)
    )
    landmark.is_apart = homes.len > 0 and
        not aliases.anyIt(it.name == written and name in it.types and it.source in homes)


func conversionsBare(source: string; landmarks: openArray[Landmark]): seq[Bare] =
  ## Find each conversion `T(…)` writing index of alias of `T` bare; body of alias passes.
  let
    tokens = source.tokens
    partners = tokens.partners
    bodies = source.aliasesDeclared.mapIt(it.line - 1)
  for k in 0 ..< tokens.len - 1:
    let
      t = tokens[k]
      o = k + 1
    if t.kind != KindToken.Word or t.line in bodies: continue
    if k > 0 and tokens[k - 1].spelling(source) == "." and tokens[k - 1].after == t.first:
      continue
    if tokens[o].spelling(source) != "(" or tokens[o].first != t.after or partners[o] <= o:
      continue
    let
      index = source[tokens[o].after ..< tokens[partners[o]].first].spaceless
      at = landmarks.mapIt((it.name, it.index)).find((t.spelling(source), index))
    if at < 0: continue
    result.add Bare(
      line: t.line,
      first: t.first,
      after: tokens[partners[o]].after,
      got: source[t.first ..< tokens[partners[o]].after],
      landmark: landmarks[at],
    )


func checkLandmarks*(path, source: string; landmarks: openArray[Landmark]): seq[Report] =
  ## Report each landmark index written bare where alias of its type names it (V.8).
  ##   `landmarks` holds those of package and of library it builds on.
  for bare in source.conversionsBare(landmarks):
    let
      written = bare.landmark.written
      named =
        if written.len > 0: "its alias, `" & bare.landmark.name & "." & written & "`"
        else: "one of its aliases, " &
          bare.landmark.aliases.mapIt("`" & bare.landmark.name & "." & it & "`").join(" or ")
    let (column, span) = source.placedIn(bare.first, bare.after)
    result.add initReport(
      path,
      bare.line + 1,
      Rule.AliasLandmark,
      "Landmark index stands as " & named & "; got `" & bare.got & "`.",
      expected =
        if written.len > 0: some(bare.landmark.name & "." & written) else: none(string),
      help = "write the landmark index by the alias of its type",
      column = column,
      span = span,
    )


func editsLandmark*(
  path, source: string;
  landmarks: openArray[Landmark];
  fenced: openArray[int];
  held: openArray[Edit] = [],
): (seq[Edit], seq[Report]) =
  ## Read edits writing alias of each landmark index check reports, and one report for each.
  ##   These keep index bare for hand:
  ##     - fenced line (X.1);
  ##     - choice of several aliases;
  ##     - index above line that declares alias in same file, since template serves code below it;
  ##     - alias of builtin's name that this module may not see (`is_apart`);
  ##     - type or index whose name parameter or local of file takes;
  ##     - edit touching span `held` edits write;
  ##     - line edits would widen past `LINE_MAX`.
  let
    bares = source.conversionsBare(landmarks)
    aliases = source.aliasesDeclared
    declared = if bares.len == 0: @[] else: source.declarations
    locals = declared.filterIt(
      it.kind == KindName.Parameter or (it.kind == KindName.Binding and it.reach != Reach.Global)
    ).mapIt(it.name.identity)
  var found: seq[(int, Edit)]
  for bare in bares:
    let written = bare.landmark.written
    if written.len == 0 or bare.line in fenced: continue
    let own = aliases.filterIt(it.name == written and bare.landmark.name in it.types)
    if own.anyIt(it.line - 1 > bare.line) or (bare.landmark.is_apart and own.len == 0): continue
    if (bare.landmark.index.wordsCode & bare.landmark.name).anyIt(it.identity in locals): continue
    let edit = Edit(first: bare.first, after: bare.after, text: bare.landmark.name & "." & written)
    if held.anyIt(it.isTouching(edit)): continue
    found.add (bare.line, edit)
  let before = source.split('\n')
  while true:
    let
      after = source.applied(found.mapIt(it[1]) & held.toSeq).split('\n')
      widened = toSeq(0 ..< before.len).filterIt(after[it].isWide and not before[it].isWide)
    if widened.len == 0: break
    found = found.filterIt(it[0] notin widened)
  result[0] = found.mapIt(it[1])
  for (line, _) in found: result[1].add initReport(path, line + 1, Rule.AliasLandmark)

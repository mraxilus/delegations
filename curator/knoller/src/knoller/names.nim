## Enforce declared names (Article III.5, V.1-V.6, V.11-V.13; V.10 globals), from text of one
##     file.
##   Reads declarations alone, as `declared.nim` reads them.
##     They are binding, routine, type, field, parameter, enum member and placeholder.
##   Name library owns reaches code only at use site, which is never read.
##   Foreign binding declares library's own name, so it is skipped; its parameters are ours.
##   Word is run between `_` and case changes.
##   Table `ABBREVIATIONS` gives each banned word its one replacement.
##     Word outside table passes, and reading catches rest.
##   `JARGON` is closed list of V.6.
##   Words name may take beyond them are caller's (`exempt`).
##     `curator/audit` reads them from its glossaries (`exemptionsGlossary` there).
##     Command line passes none.
##   V.9 is no rule here: acronym stays only where glossary lists it.
##     Glossary belongs to repository, so knoller, which runs on any repository, reads none.
##     `curator/audit` checks acronyms (`checkAcronyms` there), from words of its glossaries
##         (D2 of #572).
##   V.1, V.11, V.12: case follows kind.
##     Type and enum member are Pascal, and routine camel.
##     Local, parameter and field are snake, global SCREAMING, and placeholder one capital.
##     Pascal opens on capital, camel and snake on none.
##     Pascal and camel hold no `_`, snake no capital, SCREAMING no lowercase.
##     One letter fits by its own case.
##       Capital passes type, global and placeholder.
##       Lowercase passes routine, local, parameter and field.
##     Plain ASCII is no notation, so capital local is finding (Architect's ruling).
##   III.5: source's notation is variable's name holding non-ASCII letter: binding, field or
##       parameter.
##     It holds over case at any scope, so its case is unread.
##     At module scope it holds only for immutable global, so mutable global in notation is finding.
##     Type, routine, member and placeholder are no variable, and their case is read.
##     Mathematical letters carry no case in `std/unicode`, so `caseLetter` reads them by block.
##     Operator is backticked, so it is never read as name.
##   V.10: binding of entry block is entry block's rule (`entry.nim`, `checkBlockEntry`).
##     So it takes no finding here, its case unjudged.
##     Global shares no word with type, compared without case and underscores, as Nim does.
##   V.12: placeholder in brackets after routine or type name, or after `concept`, is one capital.
##     Generic parameter, i.e. of type `typedesc` alone (`declared.nim`), stands for any type as
##         generic does.
##       So it takes placeholder's letter, and no other form (Architect's ruling, #443).
##       No rename of case touches it, since letter is choice.
##     `typedesc[I]` holds placeholder `I`, so its parameter stays snake.
##   V.4: boolean binding, field or parameter opens `is`, `as`, `should`, `found` or `has`,
##       with word after it.
##     `func` returning `bool` is predicate and opens `is`.
##     `proc` returning `bool` reports success of action (V.3), so it is unread
##         (Architect's ruling).
##     `func` writing `var` parameter is action too, and is unread for same reason.
##   V.3: routine never opens with `get`, `compute` or `new`.
##     Verb of generation fixes kind of routine (`isKindOfVerb`):
##       - `construct…` is compile-time routine returning value;
##       - `define…` is macro;
##       - `emit…` returns `NimNode`.
##     Kind never fixes verb, so other macro and helper building syntax tree keep names for their
##         act.
##   V.5: name opening `lut` reads `lut_<value>_by_<key>`.
##   Compile time is read from routine's own `{.compileTime.}`, as STYLE.md §2 applies it across
##       family (`declared.nim`).
##     It is read too from body it nests in that compile time alone runs.
##   V.3: routine never closes with word `Of`, read without case.
##     Property drops it for bare noun, conversion takes `to<Target>`, action its verb.
##     Routine keeps it only where its name spells generic type (V.13), as `toMultivectorOf`
##         spells `MultivectorOf`.
##     Generic type may stand in other module, and knoller reads one file.
##       So spelling is read from words alone:
##         - first word is verb of V.3 taking type after it (`VERBS_TYPE`);
##         - two words or more follow it, last `Of`.
##     `Of` inside name (`basesOfGrade`) is unread.
##   V.13: type closes with `Of` only where same file declares alias of its instance (`stem`).
##     It counts only where that alias takes bare name of type, as `Multivector = MultivectorOf[…]`.
##     Alias reads from type's value (`declared.nim`), whose head is generic type and `[`.
##     These are findings:
##       - proc type;
##       - generic alone;
##       - alias of other name or of no instance;
##       - bare name of other type.
##   V.6: collection type takes plural of its member (`Bases`), never member and word for form
##       (`FORMS_COLLECTION`).
##     Word for form after type same file declares, as `MeshSet` beside `Mesh`, is finding.
##     Plural before word for form passes, as `BasesSet` beside `Basis`.
##       It passes since V.6 asks for it where two collection types would share name.
##     So does type file declares as collection, read from its value's opening
##         (`OPENINGS_COLLECTION`).
##       `BasesSet` beside `Bases = set[Basis]` is collection of collections.
##       Member it names is no member.
##   V.2: binding holding named value in another representation leads with name of its chain.
##     It leads so only where its name holds one.
##     E.g. `c_dual_flags = c.dual.toFlags`, never `flags_c`.
##     Last name of chain describes value, so both orders pass cut of V.2.
##       Tie-breaker settles it.
##     Syntax shows it (`namesConverted`):
##       `$`, `to<Target>` call (V.3) or type conversion over chain of steps from one root.
##       Step is field or call of one input, by dot or by prefix call.
##     Step may keep root, as dual of `c` is `c` in dual space (Architect's ruling, #608).
##     Step may also make new thing, as `m.grade` does, and syntax cannot tell which.
##       So finding lists each name of chain, and reading picks one that passes cut.
##     Type rooting chain is no value.
##     Cut itself, and property such as `grade_m`, hold by reading.
##   Renames: `renamesAbbreviation` and `renamesCase` give rename each rule asks.
##     Rename reaches every use of name, which only semantic pass of compiler finds.
##     So `rewrites.nim` plans it, in scope caller gives (`command.nim`, or `curator/audit`).
##
##   Cost: text scanner, never parser (`declared.nim`).
##   Cost: boolean is read only where declaration shows it: type `bool`, or value literal
##       `true` or `false`. Boolean from call or expression holds by reading.
##   Cost: `in` calls `contains` by spelling, so predicate of that name keeps host's name.
##   Cost: Pascal name of capitals alone, e.g. `ANTI`, passes case of type; reading holds it.
##     Letter outside `std/unicode` case tables and mathematical block carries no case, so it
##         fits every casing.
##   Cost: word table is short list; `english.nim` of `curator/audit` pays same cost.
##   Cost: change of representation is read by spelling, so call of other routine named
##       `to<Target>` reads as one. V.2 finding renames nothing: name that puts value first may
##       still need reading, as `is_moved = moved.toHashSet` does.
##   Cost: chain with index, call of second input, operator or literal reads as no chain.
##     So its name holds by reading.
##     Wrong name of chain at head passes, as `m_grade_int` does.
##   Cost: routine spelling generic type is read from its verb, never from type.
##     So `toGradeOf`, spelling no type, passes and holds by reading.
##     Routine spelling generic type after other verb, as `sampleMultivectorOf`, is finding until
##         rule names its verb.
##   Cost: type closing with `Of` whose alias stands in other module of project is finding.
##     It is finding since alias there is unread.
##     Alias wrapping past its line is unread too (`declared.nim`).
##   Cost: member of collection is read only where same file declares it.
##     It is read only where word for form follows it at once.
##     So member of other module, or qualifier between (`MeshAntiSet`), passes.
##     Collection whose value opens otherwise reads as member, so word for form after it is finding.
##       Alias of other alias (`Bases = Grades`) and `distinct set[Basis]` open otherwise.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils]
from std/unicode import isLower, isUpper, Rune, runes
import ./[declared, entry, reports, rules, tokens, views]


type  #  Define case that each kind of name takes.
  Casing* {.pure.} = enum  ## Define case one kind of name takes (V.1, V.11, V.12).
    Pascal, Camel, Snake, Screaming, Letter

  CaseLetter {.pure.} = enum  ## Define case of one letter; digit and symbol carry none.
    None, Lower, Upper

  Chain = object  ## Define expression read as steps from one root (V.2).
    is_read: bool  ## Tell whether expression reads as chain.
    is_converted: bool
      ## Tell whether last step changes representation: `to<Target>`, type conversion or `$`.
    names: seq[string]
      ## List root, then each step, `to<Target>` aside; type rooting chain left out.


type CaseRename* = object
  ## Define rename case of declaration's kind asks (V.1, V.11), or why fix leaves it to hand.
  line*: int  ## Locate declared name by one-based line.
  column*: int  ## Locate declared name by zero-based byte column.
  name*: string  ## Name as declared.
  renamed*: string  ## Spell name in case of its kind, each coined abbreviation spelled out (V.6).
  rule*: Rule  ## Name rule rename fixes: case of name, or of member (V.1, V.11).
  refusal*: string
    ## Say why fix leaves rename to hand before semantic pass reads it; empty if none.
  is_clash*: bool = false
    ## Tell whether refusal is of new name itself, so help asks for another (`Plan.is_clash`).
  is_local*: bool
    ## Tell whether no other module can name binding: local, or binding of entry block.


const  #  List words that V.3 to V.6 allow, ban or replace.
  ABBREVIATIONS = [
    ("ctx", "context"), ("tmp", "temporary"), ("buf", "buffer"), ("cfg", "configuration"),
    ("dir", "directory"), ("args", "arguments"), ("err", "error"), ("dest", "destination"),
    ("avail", "available"), ("verts", "vertices"), ("attrib", "attribute"),
  ]
    ## Pair each coined abbreviation with its one full word (V.6).
  JARGON* = ["lut", "min", "max", "src", "prev", "curr", "len"]
    ## Hold closed list of V.6, which Architect alone extends.
  VERBS_BANNED = ["get", "compute", "new"]  ## List first words routine never takes (V.3).
  VERBS_TYPE = ["construct", "define", "emit", "init", "to"]
    ## List verbs of V.3 taking type after them.
    ##   So routine opening one may spell generic type closing with `Of` (V.13), as
    ##       `toMultivectorOf` does.
  FORMS_COLLECTION = ["Array", "Seq", "Set", "Table"]
    ## List words for form of collection.
    ##   They close type's name only where two collection types would share it (V.6).
  OPENINGS_COLLECTION = [
    "array[", "CountTable[", "HashSet[", "OrderedTable[", "seq[", "set[", "Table[",
  ]
    ## List openings of value declaring collection type.
    ##   So word for form after it names collection of collections, never member (V.6).
  KINDS_VERB_GENERATION = [
    ("construct", "compile-time routine returning data structure"),
    ("define", "macro"),
    ("emit", "compile-time routine returning syntax tree, never macro"),
  ]
    ## Pair verb of each stage of generation with kind of routine it fixes (V.3).
    ##   Pairs run in order generation runs.
    ##   Kind is spelled as finding states it.
    ##   Kind never fixes verb, so other routine is named for its act.
  ROUTINES_CALLED = ["func", "proc"]
    ## List keywords declaring routine that runs where called: neither macro, template nor iterator.
  PREFIXES_BOOLEAN* = ["is", "as", "should", "found", "has"]
    ## List first words boolean takes: state, interpretation, policy, search outcome, possession
    ##     (V.4).
  KINDS_VARIABLE = {KindName.Binding, KindName.Field, KindName.Parameter}
    ## List kinds naming variable, which source's notation may name at any scope (III.5).
  PREDICATES_HOST = ["contains"]
    ## List predicates host calls by spelling: `in` and `notin` call `contains`.
  RULES_CASE: array[Casing, string] = [
    "is `PascalCase`", "is `lowerCamelCase`", "is `snake_case`", "is `SCREAMING_SNAKE_CASE`",
    "is one capital letter",
  ]
    ## Spell predicate of each casing, as finding states it.
  TYPES_BUILTIN = [
    "bool", "byte", "char", "cint", "cstring", "cuint", "float", "float32", "float64", "int",
    "int16", "int32", "int64", "int8", "string", "uint", "uint16", "uint32", "uint64", "uint8",
  ]
    ## List types Nim spells in lowercase, which convert as prefix call `T(x)` does (STYLE.md §5).
  RULE_GENERIC = "Parameter of type `typedesc` alone is one capital letter"
    ## State case generic parameter takes, as finding states it: placeholder's letter (V.12, #443).


func spansWord(name: string): seq[(int, int)] =
  ## Read span of each word of name, split at `_` and at case changes.
  var first = -1  # Index current word opens at; `-1` between words.
  for k, c in name:
    if c == '_':
      if first >= 0: result.add (first, k)
      first = -1
      continue
    if first < 0:
      first = k
      continue
    let is_boundary = (c in {'A'..'Z'} and name[k-1] in {'a'..'z', '0'..'9'}) or
      (c in {'a'..'z'} and k - first > 1 and name[k-1] in {'A'..'Z'} and
        name[k-2] in {'A'..'Z'})
    if not is_boundary: continue
    # Capital before lowercase starts new word: `JSONData` is JSON, Data.
    let cut = if c in {'a'..'z'}: k - 1 else: k
    result.add (first, cut)
    first = cut
  if first >= 0: result.add (first, name.len)


func words*(name: string): seq[string] =
  ## Split name at `_` and at case changes: `lut_grade`, `wedgeAnti`, `JSONData` give words.
  name.spansWord.mapIt(name[it[0]..<it[1]])


func stem(name: string): string =
  ## Read name before its last word; empty where name is one word.
  ##   `MultivectorOf` gives `Multivector`, `Pair_of` gives `Pair`.
  let spans = name.spansWord
  if spans.len < 2: "" else: name[0..<spans[^2][1]]


func isCollection(value: string): bool =
  ## Decide whether type's value declares collection, by its opening (`OPENINGS_COLLECTION`).
  for opening in OPENINGS_COLLECTION:
    if value.startsWith(opening): return true
  false


func wordFull(word: string, exempt_lower: openArray[string]): string =
  ## Read full word `ABBREVIATIONS` gives coined abbreviation, in word's own case; empty where
  ##     word is none, or exempt.
  let lower = word.toLowerAscii
  if lower in exempt_lower or lower in JARGON: return
  for (short, full) in ABBREVIATIONS:
    if lower != short: continue
    if word == lower: return full
    if word == word.toUpperAscii: return full.toUpperAscii
    return full.capitalizeAscii


func respelled*(name: string, exempt: openArray[string]): string =
  ## Spell name with each coined abbreviation written out, case kept (V.6).
  ##   `ctx_dir` gives `context_directory`, `bufSize` gives `bufferSize`.
  ##   Same name where it coins none.
  let exempt_lower = exempt.mapIt(it.toLowerAscii)
  result = name
  for (first, after) in name.spansWord.reversed:
    let full = name[first..<after].wordFull(exempt_lower)
    if full.len > 0: result = result[0..<first] & full & result[after .. ^1]


func caseLetter(r: Rune): CaseLetter =
  ## Read case of letter, mathematical alphanumerics by block, since `std/unicode` maps none.
  ##   Latin styles run 52 letters, 26 capitals first.
  ##   Greek styles run 58, 25 capitals first, then nabla.
  ##     Then come 25 small, partial differential and 6 small variants.
  let c = int(r)
  if c in 0x1D400..0x1D6A3:
    return (if (c - 0x1D400) mod 52 < 26: CaseLetter.Upper else: CaseLetter.Lower)
  if c in 0x1D6A8..0x1D7C9:
    let k = (c - 0x1D6A8) mod 58
    if k < 25: return CaseLetter.Upper
    if k in [25, 51]: return CaseLetter.None
    return CaseLetter.Lower
  if r.isUpper: CaseLetter.Upper
  elif r.isLower: CaseLetter.Lower
  else: CaseLetter.None


func isNotation*(name: string): bool =
  ## Decide whether name is source's notation, i.e. holds non-ASCII letter (III.5).
  name.anyIt(it >= '\x80')


func isCased*(name: string, casing: Casing): bool =
  ## Decide whether name is written in casing; first letter and every letter decide it.
  var
    first = CaseLetter.None
    count = 0
    has_upper = false
    has_lower = false
  for r in name.runes:
    let c = r.caseLetter
    if count == 0: first = c
    inc count
    has_upper = has_upper or c == CaseLetter.Upper
    has_lower = has_lower or c == CaseLetter.Lower
  case casing
  of Casing.Pascal: first == CaseLetter.Upper and '_' notin name
  of Casing.Camel: first != CaseLetter.Upper and '_' notin name
  of Casing.Snake: not has_upper
  of Casing.Screaming: not has_lower
  of Casing.Letter: count == 1 and first == CaseLetter.Upper


func casing*(d: Declared): Casing =
  ## Read casing declared name takes by its kind and reach (V.1, V.11, V.12).
  ##   Generic parameter takes placeholder's.
  case d.kind
  of KindName.Type, KindName.Member: Casing.Pascal
  of KindName.Routine: Casing.Camel
  of KindName.Field: Casing.Snake
  of KindName.Parameter: (if d.is_generic: Casing.Letter else: Casing.Snake)
  of KindName.Placeholder: Casing.Letter
  of KindName.Binding: (if d.reach == Reach.Global: Casing.Screaming else: Casing.Snake)


func isMiscased*(d: Declared): bool =
  ## Decide whether name breaks case of its kind, as `checkNames` reads it (V.1, V.11, V.12).
  ##   Binding of entry block and variable in source's notation carry no case to read.
  if d.kind == KindName.Binding and d.reach == Reach.Entry: return false
  if d.kind in KINDS_VARIABLE and d.name.isNotation: return false
  not d.name.isCased(d.casing)


func isTarget(word: string): bool =
  ## Decide whether word names change of representation, `to<Target>` (V.3).
  word.len > 2 and word.startsWith("to") and word[2] in {'A'..'Z'}


func isType(word: string): bool =
  ## Decide whether word names type: Pascal (V.1), or lowercase type of Nim.
  word.len > 0 and (word[0] in {'A'..'Z'} or word in TYPES_BUILTIN)


func opening(text: string, close: int): Option[int] =
  ## Find bracket opening one that closes at index; none where text starts first.
  var depth = 0
  for k in countdown(close, 0):
    if text[k] in {')', ']', '}'}: inc depth
    elif text[k] in {'(', '[', '{'}:
      dec depth
      if depth == 0: return some(k)
  none(int)


func isSplitTop(text: string): bool =
  ## Decide whether text holds `,` outside brackets, so it gives more than one input.
  var depth = 0
  for c in text:
    if c in {'(', '[', '{'}: inc depth
    elif c in {')', ']', '}'}: dec depth
    elif c == ',' and depth == 0: return true
  false


func isName(text: string): bool =
  ## Decide whether text is one name, never number.
  text.len > 0 and text[0] notin {'0'..'9'} and text.identifierAt(0) == text


func toChain(text: string): Chain =
  ## Read expression as chain of steps from one root.
  ##   Step is field or call of one input, by dot or by prefix call.
  ##     So `dual(c)` reads as `c.dual`, and empty call reads as its name (`a.basis()`).
  ##   Index, call of second input, operator and literal read as no chain.
  let text = text.strip
  if text.len == 0: return
  if text[0] == '$':
    result = text[1 .. ^1].toChain
    result.is_converted = result.is_read
    return
  if text[0] == '(' and text.closing(0) == some(text.high): return text[1 ..< text.high].toChain
  if text[^1] == ')':
    let open = text.opening(text.high).get(0)
    if open == 0: return
    let
      callee = text[0 ..< open]
      inner = text[open + 1 ..< text.high].strip
    if '.' in callee:
      if inner.len == 0: return callee.toChain
      return
    if not callee.isName or inner.len == 0 or inner.isSplitTop: return
    result = inner.toChain
    if not result.is_read: return
    result.is_converted = callee.isTarget or callee.isType
    if not result.is_converted: result.names.add callee
    return
  let dot = text.rfind('.')
  if dot < 0:
    if not text.isName: return
    return Chain(is_read: true, names: if text.isType: @[] else: @[text])
  let step = text[dot + 1 .. ^1]
  if not step.isName: return
  result = text[0 ..< dot].toChain
  if not result.is_read: return
  result.is_converted = step.isTarget
  if not result.is_converted: result.names.add step


func namesConverted*(value: string): seq[string] =
  ## Read names of chain whose value binding holds in another representation (V.2, V.3).
  ##   Names are root, then each step.
  ##   Read them only where chain ends in `$`, `to<Target>` call or type conversion.
  ##   `a.basis.toFlags` gives `a` and `basis`, `toFlags(dual(c))` gives `c` and `dual`.
  ##   `uint(b)` and `$b` give `b`.
  ##   `m.grade.get`, `dual[c].toFlags` and `toFlags(a + b)` give none.
  let chain = value.toChain
  if chain.is_read and chain.is_converted: chain.names.deduplicate else: @[]


func indexRun(parts, run: openArray[string]): Option[int] =
  ## Find first index where words of run stand in parts in order, case aside.
  ##   Return none where parts hold no such run.
  let
    parts_lower = parts.mapIt(it.toLowerAscii)
    run_lower = run.mapIt(it.toLowerAscii)
  for k in 0 .. parts_lower.len - run_lower.len:
    if parts_lower[k ..< k + run_lower.len] == run_lower: return some(k)
  none(int)


func namesLater*(d: Declared): seq[string] =
  ## Read names of chain whose value binding holds in another representation (V.2).
  ##   Read them only where binding's name holds one of them after its head and none at its head.
  ##   Empty otherwise, and for every other kind, type's value among them.
  if d.kind != KindName.Binding: return
  let
    held = d.value.namesConverted
    at = held.mapIt(d.name.words.indexRun(it.words))
  if some(0) notin at and at.anyIt(it.isSome): held else: @[]


func isKindOfVerb(d: Declared, verb: string): bool =
  ## Decide whether routine is kind its verb of generation fixes (V.3).
  ##   `construct…` is compile-time routine `ROUTINES_CALLED` lists returning value.
  ##   `define…` is macro.
  ##   `emit…` is routine `ROUTINES_CALLED` lists returning `NimNode`.
  ##   Other verb fixes no kind.
  case verb
  of "construct": d.keyword in ROUTINES_CALLED and d.is_compile_time and d.type_return.len > 0
  of "define": d.keyword == "macro"
  of "emit": d.keyword in ROUTINES_CALLED and d.type_return == "NimNode"
  else: true


func listed(names: openArray[string]): string =
  ## Write names as code spans, commas between, `or` before last: `` `m`, `grade` or `get` ``.
  let spans = names.mapIt("`" & it & "`")
  if spans.len < 2: spans.join else: spans[0 .. ^2].join(", ") & " or " & spans[^1]


func cased*(name: string, casing: Casing): string =
  ## Spell name in casing, word by word (V.1, V.11).
  ##   `localValue` gives `local_value`, `Construct_table` gives `constructTable`, `base` gives
  ##       `Base`.
  ##   Camel and Pascal keep later letters of each word, unless name is capitals alone.
  ##     So `parse_JSON` gives `parseJSON`.
  ##   `Letter` keeps name, since placeholder's initial is choice.
  let
    parts = name.words
    is_capitals = name.isCased(Casing.Screaming)
  case casing
  of Casing.Snake: result = parts.mapIt(it.toLowerAscii).join("_")
  of Casing.Screaming: result = parts.mapIt(it.toUpperAscii).join("_")
  of Casing.Letter: result = name
  of Casing.Camel, Casing.Pascal:
    for k, part in parts:
      let rest = if is_capitals: part[1 .. ^1].toLowerAscii else: part[1 .. ^1]
      if k == 0 and casing == Casing.Camel: result.add part.toLowerAscii
      else: result.add part[0].toUpperAscii & rest


func placedName*(
  source: string; tokens: openArray[Token]; line: int; name: string
): tuple[column, span: int] =
  ## Read place of name as declaration on one-based line spells it.
  ##   Place is first word token of that line that spells it.
  ##   None where it stands on line below, as parameter of signature does.
  for t in tokens:
    if t.line + 1 < line or t.kind != KindToken.Word: continue
    if t.line + 1 > line: break
    if t.spelling(source) == name: return source.placedIn(t.first, t.after)


func checkNames*(path, source: string; exempt: openArray[string]): seq[Report] =
  ## Report declared name that breaks rule of names.
  ##   Name breaks one where it does any of these:
  ##     - coins abbreviation `exempt` does not list;
  ##     - opens routine with banned verb;
  ##     - closes routine or type with `Of` where V.3 or V.13 forbids it;
  ##     - names collection by member and form;
  ##     - misnames lookup table or boolean;
  ##     - breaks case of its kind;
  ##     - shares its word with type as global.
  ##   Binding of entry block is entry block's.
  ##   Acronym is caller's (V.9).
  let
    exempt_lower = exempt.mapIt(it.toLowerAscii)
    declared = source.declarations
    types = declared.filterIt(it.kind == KindName.Type)
    keys_type = types.mapIt(it.name.toLowerAscii.replace("_", ""))
    tokens = source.tokens
  for d in declared:
    let
      parts = d.name.words
      place = source.placedName(tokens, d.line, d.name)
    for w in parts:
      let full = w.wordFull(exempt_lower).toLowerAscii
      if full.len == 0: continue
      result.add initReport(
        path,
        d.line,
        Rule.Abbreviation,
        "Name coins abbreviation; got `" & d.name & "`.",
        expected = some(full),
        help = "spell each word of the name in full",
        column = place.column,
        span = place.span,
      )
    if d.kind == KindName.Routine and parts.len > 1 and parts[0] in VERBS_BANNED:
      result.add initReport(
        path,
        d.line,
        Rule.VerbAction,
        "Action is imperative verb and property is bare noun; got `" & d.name & "`.",
        help = "name the action by an imperative verb, and the property by a bare noun",
        column = place.column,
        span = place.span,
      )
    let
      is_closed_of = parts.len > 1 and parts[^1].toLowerAscii == "of"
      bare = d.name.stem
    if d.kind == KindName.Routine and is_closed_of and
        not (parts[0] in VERBS_TYPE and parts.len > 2):
      result.add initReport(
        path,
        d.line,
        Rule.SuffixRoutine,
        "Routine closes with `Of` only where it spells generic type; got `" & d.name & "`.",
        help = "drop `Of` from the name of the routine",
        column = place.column,
        span = place.span,
      )
    if d.kind == KindName.Type and is_closed_of and
        not types.anyIt(it.name == bare and it.value.startsWith(d.name & "[")):
      result.add initReport(
        path,
        d.line,
        Rule.SuffixGeneric,
        "Type closes with `Of` only where alias of its instance takes its bare name; got `" &
        d.name & "`.",
        help = "drop `Of` from the name of the type, or give its bare name to the alias of its " &
          "instance",
        column = place.column,
        span = place.span,
      )
    if d.kind == KindName.Type and parts.len > 1 and parts[^1] in FORMS_COLLECTION and
        types.anyIt(it.name == bare and not it.value.isCollection):
      result.add initReport(
        path,
        d.line,
        Rule.NameCollection,
        "Collection type takes plural of its member `" & bare & "`; got `" & d.name & "`.",
        help = "name the collection by the plural of its member",
        column = place.column,
        span = place.span,
      )
    for (verb, kind) in KINDS_VERB_GENERATION:
      if d.kind != KindName.Routine or parts.len < 2 or parts[0] != verb: continue
      if d.isKindOfVerb(verb): continue
      result.add initReport(
        path,
        d.line,
        Rule.VerbAction,
        "`" & verb & "…` names " & kind & "; got `" & d.keyword & " " & d.name & "`.",
        help = "name the routine by the verb of its kind",
        column = place.column,
        span = place.span,
      )
    if parts.len > 1 and parts[0].toLowerAscii == "lut" and d.name.toLowerAscii.count("_by_") != 1:
      result.add initReport(
        path,
        d.line,
        Rule.TableLookup,
        "Lookup table reads `lut_<value>_by_<key>`; got `" & d.name & "`.",
        help = "name the table `lut_<value>_by_<key>`",
        column = place.column,
        span = place.span,
      )
    let held = d.namesLater
    if held.len == 1:
      result.add initReport(
        path,
        d.line,
        Rule.HeadRepresentation,
        "Name holding `" & held[0] & "` in another representation leads with `" & held[0] &
          "`; got `" & d.name & "`.",
        help = "lead the name with the value that it holds",
        column = place.column,
        span = place.span,
      )
    elif held.len > 1:
      result.add initReport(
        path,
        d.line,
        Rule.HeadRepresentation,
        "Name holding value in another representation leads with a name of its chain, " &
          held.listed & "; got `" & d.name & "`.",
        help = "lead the name with the value that it holds",
        column = place.column,
        span = place.span,
      )

    # Boolean is proposition or mode; predicate `func` is `is…` (V.4).
    if d.is_boolean and d.kind == KindName.Routine:
      if (parts.len < 2 or parts[0] != "is") and d.name notin PREDICATES_HOST:
        result.add initReport(
          path,
          d.line,
          Rule.NameBoolean,
          "Predicate `func` is `is…` in camel case; got `" & d.name & "`.",
          help = "name the predicate `is…` in camel case",
          column = place.column,
          span = place.span,
        )
    elif d.is_boolean and (parts.len < 2 or parts[0].toLowerAscii notin PREFIXES_BOOLEAN):
      result.add initReport(
        path,
        d.line,
        Rule.NameBoolean,
        "Boolean opens `is_`, `as_`, `should_`, `found_` or `has_`; got `" & d.name & "`.",
        help = "open the name with `is_`, `as_`, `should_`, `found_` or `has_`",
        column = place.column,
        span = place.span,
      )

    # Case follows kind; entry binding is entry block's, and notation excuses immutable global.
    if d.kind == KindName.Binding and d.reach == Reach.Entry: continue
    let
      casing = d.casing
      is_notation = d.kind in KINDS_VARIABLE and d.name.isNotation
    if is_notation and d.reach == Reach.Global and d.is_mutable:
      result.add initReport(
        path,
        d.line,
        Rule.Notation,
        "Notation holds over case only for immutable global; got `" & d.name & "`.",
        help = "give the global the case of its kind, or make it immutable",
        column = place.column,
        span = place.span,
      )
    elif d.isMiscased:
      let
        rule =
          if d.kind == KindName.Member: Rule.CaseMember
          elif casing == Casing.Letter: Rule.LetterPlaceholder
          else: Rule.CaseName
        subject = if d.kind == KindName.Binding: $d.reach else: $d.kind
        stated = if d.is_generic: RULE_GENERIC else: subject & " " & RULES_CASE[casing]
        expected =
          if casing == Casing.Letter: none(string)
          else: some(d.name.respelled(exempt).cased(casing))
        help =
          if casing == Casing.Letter: "name the placeholder by one capital letter"
          else: "rename it to the case of its kind"
      result.add initReport(
        path,
        d.line,
        rule,
        stated & "; got `" & d.name & "`.",
        expected = expected,
        help = help,
        column = place.column,
        span = place.span,
      )
    if d.kind == KindName.Binding and d.reach == Reach.Global and
        d.name.isCased(Casing.Screaming) and d.name.toLowerAscii.replace("_", "") in keys_type:
      result.add initReport(
        path,
        d.line,
        Rule.WordGlobal,
        "Global never shares its word with type; got `" & d.name & "`.",
        help = "give the global a word that no type takes",
        column = place.column,
        span = place.span,
      )


func acronyms*(name: string): seq[string] =
  ## Read runs of two or more capitals, digits attached, inside camel or Pascal name.
  if name.isCased(Casing.Screaming) or '_' in name: return
  var run = ""
  let text = name & " "
  for k in 0 ..< text.len - 1:
    let
      c = text[k]
      opens_word = c in {'A'..'Z'} and text[k+1] in {'a'..'z'}
    if (c in {'A'..'Z'} and not opens_word) or (run.len > 0 and c in {'0'..'9'}): run.add c
    else:
      if run.count({'A'..'Z'}) >= 2: result.add run
      run = ""
  if run.count({'A'..'Z'}) >= 2: result.add run


func renamesAbbreviation*(
  source: string, exempt: openArray[string]
): seq[(int, int, string, string)] =
  ## Read each declared name coining abbreviation (V.6), as `checkNames` reads it.
  ##   Read its one-based line, zero-based byte column, name and full spelling.
  let
    tokens = source.tokens
    starts = source.lineStarts
  for d in source.declarations:
    let renamed = d.name.respelled(exempt)
    if renamed == d.name: continue
    for t in tokens:
      if t.line == d.line - 1 and t.kind == KindToken.Word and t.spelling(source) == d.name:
        result.add (d.line, t.first - starts[t.line], d.name, renamed)
        break


func markForeign(code: openArray[string], line: int, kind: KindName): string =
  ## Read word marking name declared at zero-based line as one foreign code reads by spelling.
  ##   Word is one `MARKS_FOREIGN` lists, and stands in pragma of one of these places:
  ##     - signature or line of name;
  ##     - each line enclosing field or member;
  ##     - `{.push.}` over it, which stands over foreign bindings alone (STYLE.md §2).
  ##   Root of JavaScript object stands outside pragma, as type that enclosing line names.
  ##   Pragma that module names (`{.pragma: api, importc.}`) marks as words it stands for do.
  ##   Empty where none.
  ##   Parameter crosses no boundary by name, since foreign call passes arguments by place.
  if kind == KindName.Parameter: return
  var
    pushed = ""
    named: seq[string]  # identity of each pragma of module that stands for mark
  for i in 0 ..< line:
    let s = code[i].strip
    if s.startsWith("{.push"):
      let marks = s.wordsCode.filterIt(it.isWordAmong(MARKS_FOREIGN))
      pushed = if marks.len > 0: marks[0] else: "push"
    elif s.startsWith("{.pop"): pushed = ""
    elif s.startsWith("{.pragma"):
      var words = s.wordsCode
      for j in i + 1 .. line:
        if ".}" in code[j-1]: break
        words.add code[j].wordsCode
      if words.anyIt(it.isWordAmong(MARKS_FOREIGN)): named.add words[min(1, words.high)].identity
  if pushed.len > 0: return pushed

  # Read declaring lines: signature runs to its closing parenthesis, pragma line after it.
  var
    read = @[line]
    text = code[line]
  while text.count('(') > text.count(')') and read[^1] + 1 < code.len:
    read.add read[^1] + 1
    text.add code[read[^1]]
  if kind == KindName.Routine and read[^1] + 1 < code.len and
      code[read[^1] + 1].strip.startsWith("{."):
    read.add read[^1] + 1
  if kind in {KindName.Field, KindName.Member}:
    var indent = code[line].indentWidth
    for i in countdown(line - 1, 0):
      if code[i].strip.len == 0 or code[i].indentWidth >= indent: continue
      read.add i
      indent = code[i].indentWidth
      if indent == 0: break
  for i in read:
    if ROOT_JAVASCRIPT in code[i].wordsCode: return ROOT_JAVASCRIPT
    let open = code[i].find("{.")
    if open < 0: continue
    for word in code[i][open .. ^1].wordsCode:  # pragma can close on line below
      if word.isWordAmong(MARKS_FOREIGN) or word.identity in named: return word


func isMemberSpelled(
  tokens: openArray[Token], partners: openArray[int], k: int, source: string
): bool =
  ## Decide whether enum member at token `k` carries its own string, so `$` reads no name of it:
  ##   `A = "a"` or `A = (0, "a")`.
  if k + 2 >= tokens.len or tokens[k + 1].spelling(source) != "=": return false
  let value = tokens[k + 2]
  if value.kind == KindToken.Text: return true
  if value.spelling(source) != "(" or partners[k + 2] < 0: return false
  toSeq(k + 3 ..< partners[k + 2]).anyIt(tokens[it].kind == KindToken.Text)


func renamesCase*(source: string, exempt: openArray[string]): seq[CaseRename] =
  ## Read rename each declaration needs to take case of its kind (V.1, V.11).
  ##   Case is as `checkNames` reports it.
  ##   Each coined abbreviation is spelled out too (V.6).
  ##   Binding of entry block that fix moves into `proc main` takes case of local, as it reads
  ##       there.
  ##   Rename fix leaves to hand carries refusal:
  ##     - name foreign code reads;
  ##     - member `$` reads;
  ##     - name line declares twice;
  ##     - new name that reads otherwise than rule asks, which clashes.
  ##   Placeholder (V.12) has none, nor generic parameter, which takes its letter.
  ##     Letter is initial of what it ranges over, which is choice.
  let
    tokens = source.tokens
    partners = tokens.partners
    starts = source.lineStarts
    code = source.codeOnly.split('\n')
    entry = source.blockEntry
    declared = source.declarations
    exempt_lower = exempt.mapIt(it.toLowerAscii)
  for d in declared:
    var subject = d
    if d.kind == KindName.Binding and d.reach == Reach.Entry:
      if entry.refusal.len > 0: continue
      subject.reach = Reach.Local
    let casing = subject.casing
    if casing == Casing.Letter or not subject.isMiscased: continue

    # Name rule: case of member (V.11), else case of name's kind (V.1).
    #   Spelling out each coined abbreviation rides on it (V.6).
    let renamed = d.name.respelled(exempt).cased(casing)
    var rename = CaseRename(
      line: d.line,
      name: d.name,
      renamed: renamed,
      rule: if d.kind == KindName.Member: Rule.CaseMember else: Rule.CaseName,
      is_local: d.kind == KindName.Binding and subject.reach == Reach.Local,
    )

    # Find declared name's token from declaration's first line on.
    #   Multi-line signature places parameter below it.
    var k = 0
    while k < tokens.len and (tokens[k].line < d.line - 1 or tokens[k].kind != KindToken.Word or
        tokens[k].spelling(source) != d.name):
      inc k
    if k == tokens.len: continue
    rename.line = tokens[k].line + 1
    rename.column = tokens[k].first - starts[tokens[k].line]

    # Refuse rename that no planner can prove keeps meaning.
    let
      mark = code.markForeign(tokens[k].line, d.kind)
      acronyms = renamed.acronyms.filterIt(
        it notin d.name.acronyms and it.toLowerAscii notin exempt_lower,
      )
    if declared.countIt(it.line == d.line and it.name == d.name) > 1:
      rename.refusal = "line declares `" & d.name & "` twice"
    elif d.name.isNotation: rename.refusal = "`" & d.name & "` holds letter outside ASCII"
    elif mark.len > 0: rename.refusal = "foreign code reads name through `" & mark & "`"
    elif d.kind == KindName.Member and not tokens.isMemberSpelled(partners, k, source):
      rename.refusal = "`$` of member reads its name"
    elif not renamed.isCased(casing):
      rename.refusal = "`" & renamed & "` " & RULES_CASE[casing].replace("is ", "is no ")
      rename.is_clash = true
    elif acronyms.len > 0:
      rename.refusal = "`" & renamed & "` reads `" & acronyms[0] & "` as acronym"
      rename.is_clash = true
    elif d.reach == Reach.Entry and renamed.identity == ROUTINE_ENTRY:
      rename.refusal = "`" & renamed & "` names routine of entry block"
      rename.is_clash = true
    result.add rename

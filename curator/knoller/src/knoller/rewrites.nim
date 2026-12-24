## Plan rename of symbol across files from what semantic pass resolves (`symbols.nim`), as edits
##     (`edits.nim`).
##   Rename is planned whole or refused whole, since part of rename breaks build:
##   - declaration must resolve, in file that compiles, to symbol declared at that very site.
##     Name check's scanner may read use as declaration, and rename of it would repeat other;
##   - every name token of scope that Nim reads as old name must resolve, in file that compiles.
##     One resolving to declaration is renamed, and one resolving to other symbol stays.
##     One resolving to nothing refuses rename, since it cannot be proved either way.
##     Edit spans token as spelled there, since Nim reads `tmpDir` as `tmp_dir`.
##     Answer naming other identifier than token refuses too.
##       It is call compiler placed on name, as `items` on `x` of `for e in x`.
##       So what token names stays unknown.
##     Old name inside braces of interpolated string (`&"…{x}…"`, `fmt"…"`) refuses.
##       It does so since strformat parses it from text, and no token stands there to resolve or
##           rename.
##     Named argument and field of constructor (`f(name = v)`, `T(name: v)`) resolve through callee.
##       Semantic pass resolves them to nothing.
##       They are declaration where callee itself declares it (`symbolNamed`).
##         Each overload declares its own parameter, though they share its qualified name.
##         Forward declaration and its routine declare one each, and Nim asks one name of both.
##           So plan of either writes both (`twin`), and `applied` takes edit both plan once.
##       They refuse rename where callee may take declaration from elsewhere.
##         It is alias or heir of type declaring field, or value holding routine;
##   - no template may put old name where field or argument is named (`refusalSubstituted`).
##     Template puts argument for its parameter in `x.name` and `f(name = v)` too.
##       So argument renamed there names other field;
##   - new name must stand nowhere in files rename writes, since it would collide there.
##     New name must name no global declaration of any module compiled with declaring file either.
##       `system` is among them.
##       Such name would shadow that declaration.
##     Global there is what bare name reaches, `module.name` or enum member.
##     Field, parameter and local of other scope never collide.
##       `globalSymbols` answers them too.
##     New name Nim reads as old one (`localValue` to `local_value`) skips both tests.
##       Such rename changes no reading, so nothing new can collide;
##   - new name is no keyword, and not `result`, which compiler declares in routine;
##   - no edit lands on fenced line (X.1), and none widens line past `LINE_MAX`.
##   Mention of old name in backticks is renamed too, so comment still names what code does.
##     It is renamed only in comment of file where rename takes every use.
##   Refusal names its reason, and rule's finding stays for hand. Rule choosing new name is
##       `names.nim`'s: V.6 abbreviation, and V.1 and V.11 case of each kind.
##   New name fix refuses itself clashes (`Plan.is_clash`):
##     One standing in file, shadowing global, or keyword or `result`.
##     One case rename refuses for new name, as acronym (`CaseRename.is_clash`).
##   Fix refuses that very name, so help asks for another (`helpRefused`), and no finding expects
##       it (`expectedRefused`).
##   Refusal names spelling file holds, as `scalarAnti`, which Nim reads as `scalar_anti`.
##     It does so since name rule gives may stand nowhere as spelled.
##   Refusal text decides comes before pass (`planText`).
##     Rename asks no compiler where its new name stands in its declaring file.
##       This holds only where that file is first of scope to name old name.
##       Rename asks none since pass would refuse it there for that reason.
##         Pass would refuse it once file compiles and resolves its declaration to itself.
##
##   Cost: scope is caller's.
##     Command line reads project of nearest nimble file (D2 of #558).
##     `koch` adds root files that import across projects (`koch.nim`).
##     Use in other project's file is not read.
##   Cost: collision test is by name presence, so rename that would compile may be refused.
##   Cost: forward declaration whose defaults differ from its routine's is read as other overload.
##     So plan of one parameter may be refused where other is written, and build then fails.
##   Cost: macro, and template joining names in backticks, may read spelling of argument.
##     No rename reads that.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, tables]
import ./[declared, edits, form, rules, symbols, tokens, views]


type  #  Define rename, and plan that makes or refuses it.
  Rename* = object  ## Define rename to plan: declaration site, old and new name, rule.
    path*: string  ## Locate declaring file by repository-relative path.
    line*: int  ## Locate declared name by one-based line.
    column*: int  ## Locate declared name by zero-based byte column.
    name*: string  ## Name as declared.
    renamed*: string  ## Name rule gives.
    rule*: Rule  ## Name rule rename fixes, which report of each edit names.
    is_local*: bool
      ## Tell whether no other module can name binding, so scope is declaring file alone.

  Plan* = object  ## Define rename planned, or refused with reason.
    rename*: Rename
    edits*: Table[string, seq[Edit]]  ## Hold edits of each file rename writes.
    lines*: seq[(string, int)]  ## List path and one-based line of each edit, for reports.
    refusal*: string  ## Say why rename is refused; empty where planned.
    is_clash*: bool
      ## Tell whether fix refuses new name itself: it stands, shadows global, or no rename may
      ##     take it.


const  #  Give help of refused rename, and name symbols that rename treats apart.
  NAME_RESULT = "result"  ## Name compiler declares in each routine returning value.
  HELP_REFUSED = "rename by hand, since "
    ## Give help of finding whose rename fix refuses, before why.
  HELP_CLASH = "rename by hand to another name, since "
    ## Give help of finding whose new name fix refuses itself, before why.
  KIND_MEMBER = "skEnumField"
    ## Name kind of enum member, which bare name reaches unless enum is pure.
  KIND_PARAMETER = "skParam"  ## Name kind of parameter.
  KIND_TYPE = "skType"  ## Name kind of type, whose constructor names fields.
  KINDS_ROUTINE = [
    "skConverter", "skFunc", "skIterator", "skMacro", "skMethod", "skProc", "skTemplate",
  ]
    ## Name kinds of routine, whose call names parameters.


func isIdentical(a, b: Symbol): bool =
  ## Decide whether two answers name one symbol: one definition site.
  a.file == b.file and a.line == b.line and a.column == b.column


func isReached(symbol: Symbol): bool =
  ## Decide whether bare name reaches symbol from module importing its own.
  ##   Bare name reaches global, i.e. `module.name`, or enum member.
  ##   Field, parameter and local nest one name deeper.
  symbol.kind == KIND_MEMBER or symbol.name.count('.') == 1


func nameAfter(source: string, first: int): int =
  ## Read byte offset after name token opening at offset.
  ##   Token's spelling may differ from declared name's in case and underscores.
  ##     Nim ignores both past first character.
  result = first
  while result < source.len and source[result] in CHARS_NAME: inc result


func sites(source, name: string): seq[(int, int)] =
  ## Read one-based line and zero-based byte column of each name token Nim reads as `name`.
  let starts = source.lineStarts
  for t in source.tokens:
    if t.kind == KindToken.Word and t.spelling(source).identity == name.identity:
      result.add (t.line + 1, t.first - starts[t.line])


func spelling(source: string, site: (int, int)): string =
  ## Read name token at one-based line and zero-based byte column of site, as file spells it.
  let first = source.lineStarts[site[0] - 1] + site[1]
  source[first ..< source.nameAfter(first)]


func callee(source: string, site: (int, int)): Option[(int, int)] =
  ## Read site of callee whose named argument or field name stands at site.
  ##   E.g. `f(name = v)`, `T(name: v)`.
  ##   Return none where site names no callee.
  ##   Semantic pass resolves no such name, so callee tells whose parameter or field it is.
  let
    tokens = source.tokens
    partners = tokens.partners
    starts = source.lineStarts
  var k = tokens.high
  while k >= 0 and (tokens[k].line + 1, tokens[k].first - starts[tokens[k].line]) != site: dec k
  if k < 1 or k + 1 >= tokens.len or tokens[k + 1].spelling(source) notin ["=", ":"]:
    return none((int, int))
  if tokens[k - 1].kind notin {KindToken.Open, KindToken.Comma}: return none((int, int))
  var open = k - 1
  while open >= 0 and not (tokens[open].kind == KindToken.Open and partners[open] > k):
    dec open
  if open < 1 or tokens[open].spelling(source) != "(" or
      tokens[open - 1].after != tokens[open].first:
    return none((int, int))
  var callee = open - 1
  if tokens[callee].spelling(source) == "]" and partners[callee] > 0:
    callee = partners[callee] - 1
  if callee < 0 or tokens[callee].kind != KindToken.Word: return none((int, int))
  some((tokens[callee].line + 1, tokens[callee].first - starts[tokens[callee].line]))


func isDeclaring(source: string; routine, site: (int, int)): bool =
  ## Decide whether routine named at first site declares parameter at second, in one file.
  ##   Its parameters stand in first `(` after its name, past pattern and generic brackets.
  let
    tokens = source.tokens
    partners = tokens.partners
    starts = source.lineStarts
    first = starts[routine[0]-1] + routine[1]
    at = starts[site[0]-1] + site[1]
  var k = 0
  while k < tokens.len and tokens[k].after <= first: inc k
  while k < tokens.len and tokens[k].spelling(source) notin ["(", "="]:
    k = max(k, partners[k]) + 1
  k < tokens.len and partners[k] > k and at in tokens[k].after..<tokens[partners[k]].first


func isTypedByUsing(source: string, site: (int, int)): bool =
  ## Decide whether parameter at site takes its type from `using`, since its own list gives none.
  ##   Type or default after it, or after next names of its group, is its own.
  ##   Source with no `using` types it nowhere, as parameter of template may stand.
  let
    tokens = source.tokens
    at = source.lineStarts[site[0]-1] + site[1]
  var k = tokens.len
  for i, t in tokens:
    if t.first == at: k = i
  while k < tokens.len and tokens[k].kind in {KindToken.Word, KindToken.Comma, KindToken.Comment}:
    inc k
  k < tokens.len and tokens[k].kind in {KindToken.Close, KindToken.Semicolon} and
      tokens.anyIt(it.spelling(source) == "using")


func parameters(tokens: openArray[Token]; first, last: int): seq[int] =
  ## List each token of parameters between brackets at `first` and `last`, as Nim reads them.
  ##   Comment, and separator after last parameter, read as nothing.
  for k in first + 1 ..< last:
    if tokens[k].kind != KindToken.Comment: result.add k
  if result.len > 0 and tokens[result[^1]].kind in {KindToken.Comma, KindToken.Semicolon}:
    result.setLen(result.high)


func twin(source: string, site: (int, int)): Option[(int, int)] =
  ## Read site of parameter that same routine declares elsewhere in file, for parameter at site.
  ##   Forward declaration and its routine open at one column, and spell name and parameters alike.
  ##     Whitespace, comments, last separator, and `;` for `,` tell none apart (`parameters`).
  let
    tokens = source.tokens
    partners = tokens.partners
    starts = source.lineStarts
    at = starts[site[0]-1] + site[1]
  var lists: seq[(string, int, seq[int])]  # Name, column and parameters of each routine.
  for k in 1..tokens.high:
    if partners[k] <= k: continue
    let routine = tokens.signature(partners, k, source)
    if routine.isNone: continue
    let
      name = tokens[routine.get+1].spelling(source).identity
      column = tokens[routine.get].first - starts[tokens[routine.get].line]
    lists.add (name, column, tokens.parameters(k, partners[k]))

  func spelled(parameters: seq[int]): seq[string] =
    ## Spell each token as Nim compares it.
    parameters.mapIt tokens[it].spelling(source).identity.replace(";", ",")

  for (name, column, own) in lists:
    let place = own.mapIt(tokens[it].first).find(at)
    if place < 0: continue
    for (other, at_column, listed) in lists:
      if (other, at_column) != (name, column) or listed == own: continue
      if spelled(listed) != spelled(own): continue
      let t = tokens[listed[place]]
      return some((t.line + 1, t.first - starts[t.line]))


func linesField(source: string, line: int, name: string): seq[int] =
  ## List one-based line of each field Nim reads as `name` that type on one-based line declares.
  let names = source.declarations
  var k = 0
  while k < names.len and not (names[k].kind == KindName.Type and names[k].line == line): inc k
  for i in k + 1 .. names.high:
    if names[i].kind notin {KindName.Field, KindName.Placeholder}: break
    if names[i].kind == KindName.Field and names[i].name.identity == name.identity:
      result.add names[i].line


func symbolNamed(
  declared, callee: Symbol;
  rename: Rename;
  own: openArray[(int, int)];
  files: openArray[(string, string)];
): Option[Symbol] =
  ## Read what name of argument or field of callee names: declaration of rename, or callee's own.
  ##   Declaration stands at each site of `own`, in its declaring file.
  ##   Return none where no text proves either.
  ##   Routine names its own parameters, and type fields of its own body.
  ##     Place of declaration decides, never qualified name.
  ##       Overloads share it, and answer for nested routine and for its parameter spell it apart.
  ##   Type declaring no such field may inherit it, or stand as alias.
  ##   Value may hold routine whose parameter it names, and parameter may stand for type.
  ##   Callee stands for each name of its own, since rename leaves those.
  let
    root = declared.file[0..<declared.file.len-rename.path.len]
    is_parameter = declared.kind == KIND_PARAMETER
    source = files.filterIt(root & it[0] == callee.file).mapIt(it[1])
  if callee.kind in KINDS_ROUTINE:
    if callee.file != declared.file or source.len == 0: return some(callee)
    for site in own:
      if source[0].isDeclaring((callee.line, callee.column), site):
        return some(Symbol(file: declared.file, line: site[0], column: site[1]))
    return some(callee)
  if callee.kind != KIND_TYPE:
    return if is_parameter or callee.kind == KIND_PARAMETER: none(Symbol) else: some(callee)
  if is_parameter or source.len == 0: return some(callee)
  let lines = source[0].linesField(callee.line, rename.name)
  if callee.file == declared.file and rename.line in lines: return some(declared)
  if lines.len > 0: some(callee) else: none(Symbol)


func templateNaming(source, name: string): Option[(string, int)] =
  ## Read name of template, and one-based line where its body names field or argument by its
  ##     parameter Nim reads as `name`.
  ##   E.g. `r.name = name`, `T(name: name)` and `f(name = name)`.
  ##   Body runs to first line opening no deeper than template's own.
  if "template" notin source: return  # most files hold none, and each rename reads every file
  let
    tokens = source.tokens
    partners = tokens.partners
  for k in 1..tokens.high:
    if partners[k] <= k: continue
    let routine = tokens.signature(partners, k, source)
    if routine.isNone or tokens[routine.get].spelling(source) != "template": continue
    let is_parameter = toSeq(k + 1 ..< partners[k]).anyIt(
      tokens[it].spelling(source).identity == name.identity and
      tokens[it-1].kind in {KindToken.Open, KindToken.Comma, KindToken.Semicolon}
    )
    if not is_parameter: continue

    # Bound body, then find parameter standing where name of field or argument does.
    let indents = source.indents
    var last = tokens[partners[k]].line + 1
    while last < indents.len and indents[last] notin 0..indents[tokens[routine.get].line]:
      inc last
    for i in partners[k] + 1 .. tokens.high:
      if tokens[i].line >= last: break
      if tokens[i].spelling(source).identity != name.identity: continue
      let
        is_field = tokens[i-1].spelling(source) == "."
        is_argument = i < tokens.high and tokens[i+1].spelling(source) in ["=", ":"] and
            tokens[i-1].kind in {KindToken.Open, KindToken.Comma}
      if is_field or is_argument:
        return some((tokens[routine.get+1].spelling(source), tokens[i].line + 1))


func refusalName(rename: Rename): string =
  ## Read why new name refuses rename whatever pass answers.
  ##   Reason is keyword, or `result`, which compiler reads otherwise.
  ##   Reason is empty where neither.
  if rename.renamed.isKeyword: return "`" & rename.renamed & "` is keyword"
  if rename.renamed.identity == NAME_RESULT.identity:
    return "`" & rename.renamed & "` names implicit result of routine"


func refusalInterpolated(rename: Rename; path, source: string): string =
  ## Read why file at path refuses rename.
  ##   File names old name inside braces of interpolated string, which strformat parses from text.
  ##   Reason is empty where file names none so.
  let interpolated = source.linesInterpolated(rename.name)
  if interpolated.len > 0:
    return "`" & path & ":" & $(interpolated[0] + 1) & "` names `" & rename.name &
        "` inside interpolated string"


func refusalSubstituted(rename: Rename, files: openArray[(string, string)]): string =
  ## Read why template of any file refuses rename.
  ##   Its body names field or argument by parameter of old name, so argument renamed there names
  ##       other field.
  ##   Reason is empty where no template does, or where Nim reads new name as old one.
  if rename.name.identity == rename.renamed.identity: return
  for (path, source) in files:
    let naming = source.templateNaming(rename.name)
    if naming.isNone: continue
    let (name, line) = naming.get
    return "template `" & name & "` puts argument for `" & rename.name & "` as name at `" & path &
        ":" & $line & "`"


func refusalStanding(rename: Rename; path, source: string): string =
  ## Read why new name clashes in file at path that rename writes.
  ##   New name stands there, named as file spells it.
  ##   Reason is empty where new name stands nowhere there.
  ##   Reason is empty too where Nim reads it as old name, which changes no reading.
  if rename.name.identity == rename.renamed.identity: return
  let standing = source.sites(rename.renamed)
  if standing.len == 0: return
  let
    spelled = source.spelling(standing[0])
    named =
      if spelled == rename.renamed: "`" & spelled & "`"
      else: "Nim reads `" & rename.renamed & "` as `" & spelled & "`, which"
  named & " already stands in `" & path & "`"


func planText*(rename: Rename, files: openArray[(string, string)]): Plan =
  ## Plan rename from text alone, before semantic pass.
  ##   Plan is refused where `planRename` refuses it by text.
  ##     `planRename` refuses so once declaring file compiles and resolves its declaration to
  ##         itself.
  ##   Else plan is refused not, so caller asks pass.
  ##   Text refuses new name that is keyword or `result`.
  ##   Text refuses old name that template of any file puts where field or argument is named.
  ##     So files may hold more than local rename reaches, whose own file alone is read below.
  ##   Text refuses these in declaring file, where it is first of files to name old name:
  ##     Old name inside interpolated string.
  ##     New name standing there, which rename writing that file clashes with.
  ##   Earlier file naming old name leaves rename to pass, which reads that file first.
  ##   Cost: in these cases, pass refuses first with that reason, and text gives its own (#1128):
  ##     Declaring file compiles on no backend.
  ##     Declaration resolves elsewhere or to nothing.
  ##     New name shadows global.
  ##     Site there resolves to nothing or to call.
  result.rename = rename
  result.refusal = rename.refusalName
  if result.refusal.len > 0:
    result.is_clash = true
    return
  result.refusal = rename.refusalSubstituted(files)
  if result.refusal.len > 0: return
  for (path, source) in files:
    if rename.is_local and path != rename.path: continue
    let interpolated = rename.refusalInterpolated(path, source)
    if path != rename.path:
      if interpolated.len > 0 or source.sites(rename.name).len > 0: return
      continue
    result.refusal =
      if interpolated.len > 0: interpolated else: rename.refusalStanding(path, source)
    result.is_clash = interpolated.len == 0 and result.refusal.len > 0
    return


func queries*(rename: Rename, files: openArray[(string, string)]): seq[Query] =
  ## Build what rename asks semantic pass.
  ##   Rename asks every site of old name in scope, declaration among them.
  ##   Rename asks globals named as new name too, in declaring file.
  for (path, source) in files:
    let sites = source.sites(rename.name)
    var query = Query(path: path, sites: sites)
    for site in sites:
      let callee = source.callee(site)
      if callee.isSome and callee.get notin query.sites: query.sites.add callee.get
    if path == rename.path:
      if (rename.line, rename.column) notin query.sites:
        query.sites.add (rename.line, rename.column)
      query.names.add rename.renamed
    if query.sites.len > 0 or query.names.len > 0: result.add query


func planRename*(
  rename: Rename,
  files: openArray[(string, string)],
  answers: Table[string, Answer],
  fenced: Table[string, seq[int]],
): Plan =
  ## Plan rename across files of scope from answers of semantic pass, or refuse it with reason.
  ##   Refused plan holds no edit.

  template refuse(reason: string, is_clashing = false) =
    result.refusal = reason
    result.is_clash = is_clashing
    result.edits.clear
    result.lines.setLen(0)
    return

  result.rename = rename
  let named = rename.refusalName
  if named.len > 0: refuse named, is_clashing = true
  let substituted = rename.refusalSubstituted(files)
  if substituted.len > 0: refuse substituted
  if rename.path notin answers or answers[rename.path].reason.len > 0:
    refuse "declaring file does not compile on its pin"
  let declaring = answers[rename.path]
  if (rename.line, rename.column) notin declaring.symbols:
    refuse "declaration resolves to no symbol"
  let
    declared = declaring.symbols[(rename.line, rename.column)]
    shadowed = declaring.globals.getOrDefault(rename.renamed).filterIt(
      it.isReached and not it.isIdentical(declared),
    )
    is_respelled = rename.name.identity == rename.renamed.identity
  if not declared.file.endsWith("/" & rename.path) or declared.line != rename.line or
      declared.column != rename.column:
    refuse "`" & rename.path & ":" & $rename.line & "` names symbol declared elsewhere"
  for (path, source) in files:
    if path == rename.path and declared.kind == KIND_PARAMETER and
        source.isTypedByUsing((rename.line, rename.column)):
      refuse "`using` gives type of parameter by its name"
  if shadowed.len > 0 and not is_respelled:
    refuse "`" & rename.renamed & "` would shadow `" & shadowed[0].name & "`", is_clashing = true

  # Find each site declaring name: forward declaration and its routine declare one parameter twice.
  var own = @[(rename.line, rename.column)]
  for (path, source) in files:
    if path != rename.path or declared.kind != KIND_PARAMETER: continue
    let site = source.twin(own[0])
    if site.isSome: own.add site.get

  # Classify each site of old name; any site unresolved refuses rename whole.
  #   Report names sites of parameter declared here alone, since plan of its twin names its own.
  for (path, source) in files:
    let interpolated = rename.refusalInterpolated(path, source)
    if interpolated.len > 0: refuse interpolated
    let sites = source.sites(rename.name)
    if sites.len == 0: continue
    if path notin answers or answers[path].reason.len > 0:
      refuse "`" & path & "` names `" & rename.name & "` and does not compile"
    let starts = source.lineStarts
    var
      edits: seq[Edit]
      is_every = true
    for site in sites:
      var symbol: Symbol
      if site in answers[path].symbols:
        # Answer naming other identifier is call compiler placed on name: `items` of `for`.
        symbol = answers[path].symbols[site]
        if symbol.name.split('.')[^1].identity != rename.name.identity:
          refuse "`" & path & ":" & $site[0] & "` resolves to `" & symbol.name &
            "`, which its token does not name"
      else:
        # Named argument or field resolves through its callee, where that declares it itself.
        let callee = source.callee(site)
        if callee.isNone or callee.get notin answers[path].symbols:
          refuse "`" & path & ":" & $site[0] & "` resolves to no symbol"
        let
          owner = answers[path].symbols[callee.get]
          named = declared.symbolNamed(owner, rename, own, files)
        if named.isNone:
          refuse "`" & path & ":" & $site[0] & "` names it through `" &
              owner.name.split('.')[^1] & "`, which declares none"
        symbol = named.get
      if symbol.file != declared.file or (symbol.line, symbol.column) notin own:
        is_every = false
        continue
      let first = starts[site[0] - 1] + site[1]
      edits.add Edit(first: first, after: source.nameAfter(first), text: rename.renamed)
      if symbol.isIdentical(declared): result.lines.add (path, site[0])
    if edits.len == 0: continue
    let standing = rename.refusalStanding(path, source)
    if standing.len > 0: refuse standing, is_clashing = true

    # Rename mention in backticks of comment where every use is renamed.
    if is_every:
      let quoted = "`" & rename.name & "`"
      for t in source.tokens:
        if t.kind != KindToken.Comment: continue
        var at = source.find(quoted, t.first)
        while at >= 0 and at + quoted.len <= t.after:
          edits.add Edit(first: at + 1, after: at + 1 + rename.name.len, text: rename.renamed)
          at = source.find(quoted, at + quoted.len)

    # Refuse edit on fenced line, or one widening its line.
    let
      before = source.split('\n')
      after = source.applied(edits).split('\n')
    for edit in edits:
      let line = starts.upperBound(edit.first) - 1
      if line in fenced.getOrDefault(path):
        refuse "`" & path & ":" & $(line + 1) & "` is fenced"
    for i in 0 ..< min(before.len, after.len):
      if after[i].isWide and not before[i].isWide:
        refuse "`" & path & ":" & $(i + 1) & "` would cross " & $LINE_MAX & " characters"
    result.edits[path] = edits


func helpRefused*(plan: Plan): string =
  ## Read help of finding whose rename plan refuses.
  ##   Help is rename by hand, to another name where new name clashes, then why.
  (if plan.is_clash: HELP_CLASH else: HELP_REFUSED) & plan.refusal


func expectedRefused*(plan: Plan): Option[string] =
  ## Read value finding of rename plan refuses expects.
  ##   Value is new name, none where it clashes, since fix refused that very name.
  if plan.is_clash: none(string) else: some(plan.rename.renamed)

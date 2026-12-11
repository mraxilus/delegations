## Plan rename of symbol across files from what semantic pass resolves (`symbols.nim`), as edits
##     (`edits.nim`).
##   Rename is planned whole or refused whole, since part of rename breaks build:
##   - declaration must resolve, in file that compiles, to symbol declared at that very site;
##       name check's scanner may read use as declaration, and rename of it would repeat other;
##   - every name token of scope that Nim reads as old name must resolve, in file that
##       compiles: one resolving to declaration is renamed, one resolving to other symbol stays,
##       and one resolving to nothing refuses rename, since it cannot be proved either way. Edit
##       spans token as spelled there, since Nim reads `tmpDir` as `tmp_dir`. Answer naming
##       other identifier than token refuses too: it is call compiler placed on name, as `items`
##       on `x` of `for e in x`, so what token names stays unknown. Old name inside braces of
##       interpolated string (`&"…{x}…"`, `fmt"…"`) refuses, since strformat parses it from text
##       and no token stands there to resolve or rename.
##     Named argument and field of constructor (`f(name = v)`, `T(name: v)`), which semantic
##         pass resolves to nothing, resolve through callee: they are declaration where it is
##         parameter or field of that callee, in file declaring callee;
##   - new name must stand nowhere in files rename writes, and name no global declaration of
##       any module compiled with declaring file, `system` among them: it would collide there, or
##       shadow it. Global there is what bare name reaches, `module.name` or enum member; field,
##       parameter and local of other scope, which `globalSymbols` answers too, never collide.
##     New name Nim reads as old one (`localValue` to `local_value`) skips both tests: it
##         changes no reading, so nothing new can collide;
##   - new name is no keyword, and not `result`, which compiler declares in routine;
##   - no edit lands on fenced line (X.1), and none widens line past `LINE_MAX`.
##   Mention of old name in backticks, in comment of file where rename takes every use, is
##       renamed too, so comment still names what code does.
##   Refusal names its reason, and rule's finding stays for hand. Rule choosing new name is
##       `names.nim`'s: V.6 abbreviation, and V.1 and V.11 case of each kind.
##   New name fix refuses itself clashes (`Plan.is_clash`): one standing in file, shadowing
##       global, or keyword or `result`, and one case rename refuses for new name, as acronym
##       (`CaseRename.is_clash`). Fix refuses that very name, so help asks for another
##       (`helpRefused`), and no finding expects it (`expectedRefused`). Refusal names spelling
##       file holds, as `scalarAnti`, which Nim reads as `scalar_anti`, since name rule gives may
##       stand nowhere as spelled.
##   Refusal text decides comes before pass (`planText`): rename whose new name stands in its
##       declaring file, first of scope to name old name, asks no compiler, as pass would refuse it
##       there for that reason once file compiles and resolves its declaration to itself.
##
##   Cost: scope is caller's: command line reads project of nearest nimble file (D2 of #558),
##       and `koch` adds root files that import across projects (`koch.nim`). Use in other
##       project's file is not read.
##   Cost: collision test is by name presence, so rename that would compile may be refused.
##   Cost: overloads of one routine in one file share qualified name of parameter, so named
##       argument to overload whose parameter rename does not reach is renamed too; build then
##       fails, and tree proof reads it.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, strutils, tables]
import ./[edits, form, rules, symbols, tokens, views]


type  #  TODO: Document.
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


const  #  TODO: Document.
  NAME_RESULT = "result"  ## Name compiler declares in each routine returning value.
  HELP_REFUSED = "rename by hand, since "
    ## Give help of finding whose rename fix refuses, before why.
  HELP_CLASH = "rename by hand to another name, since "
    ## Give help of finding whose new name fix refuses itself, before why.
  KIND_MEMBER = "skEnumField"
    ## Name kind of enum member, which bare name reaches unless enum is pure.


func isIdentical(a, b: Symbol): bool =
  ## Decide whether two answers name one symbol: one definition site.
  a.file == b.file and a.line == b.line and a.column == b.column


func linesInterpolated(source, name: string): seq[int] =
  ## Read zero-based line of each interpolated string naming `name` inside its braces, i.e.
  ##     `&"…{x}…"` or `fmt"…{x}…"`: strformat parses it from text, so no name token stands there.
  let tokens = source.tokens
  for k, t in tokens:
    if not tokens.isInterpolated(k, source): continue
    var
      depth = 0
      word = ""
      is_named = false
    for c in t.spelling(source) & " ":
      if c == '{': inc depth
      elif c == '}' and depth > 0: dec depth
      if depth > 0 and c in CHARS_NAME:
        word.add c
        continue
      is_named = is_named or word.identity == name.identity
      word = ""
    if is_named: result.add t.line


func isReached(symbol: Symbol): bool =
  ## Decide whether bare name reaches symbol from module importing its own: global, i.e.
  ##     `module.name`, or enum member; field, parameter and local nest one name deeper.
  symbol.kind == KIND_MEMBER or symbol.name.count('.') == 1


func nameAfter(source: string, first: int): int =
  ## Read byte offset after name token opening at offset; its spelling may differ from declared
  ##     name's in case and underscores, which Nim ignores past first character.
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


func callee(source: string, site: (int, int)): (int, int) =
  ## Read site of callee whose named argument or field name stands at site (`f(name = v)`,
  ##     `T(name: v)`); `(0, 0)` where site names none. Semantic pass resolves no such name, so
  ##     callee tells whose parameter or field it is.
  let
    tokens = source.tokens
    partners = tokens.partners
    starts = source.lineStarts
  var k = tokens.high
  while k >= 0 and (tokens[k].line + 1, tokens[k].first - starts[tokens[k].line]) != site: dec k
  if k < 1 or k + 1 >= tokens.len or tokens[k + 1].spelling(source) notin ["=", ":"]:
    return (0, 0)
  if tokens[k - 1].kind notin {KindToken.Open, KindToken.Comma}: return (0, 0)
  var open = k - 1
  while open >= 0 and not (tokens[open].kind == KindToken.Open and partners[open] > k):
    dec open
  if open < 1 or tokens[open].spelling(source) != "(" or
      tokens[open - 1].after != tokens[open].first:
    return (0, 0)
  var callee = open - 1
  if tokens[callee].spelling(source) == "]" and partners[callee] > 0:
    callee = partners[callee] - 1
  if callee < 0 or tokens[callee].kind != KindToken.Word: return (0, 0)
  (tokens[callee].line + 1, tokens[callee].first - starts[tokens[callee].line])


func refusalName(rename: Rename): string =
  ## Read why new name refuses rename whatever pass answers: keyword, or `result`, which
  ##     compiler reads otherwise; empty where neither.
  if rename.renamed.isKeyword: return "`" & rename.renamed & "` is keyword"
  if rename.renamed.identity == NAME_RESULT.identity:
    return "`" & rename.renamed & "` names implicit result of routine"


func refusalInterpolated(rename: Rename; path, source: string): string =
  ## Read why file at path refuses rename: it names old name inside braces of interpolated
  ##     string, which strformat parses from text; empty where it names none so.
  let interpolated = source.linesInterpolated(rename.name)
  if interpolated.len > 0:
    return "`" & path & ":" & $(interpolated[0] + 1) & "` names `" & rename.name &
        "` inside interpolated string"


func refusalStanding(rename: Rename; path, source: string): string =
  ## Read why new name clashes in file at path that rename writes: it stands there, named as
  ##     file spells it; empty where it stands nowhere there, or Nim reads it as old name, which
  ##     changes no reading.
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
  ## Plan rename from text alone, before semantic pass: refused where `planRename` refuses it
  ##     by text once declaring file compiles and resolves its declaration to itself, else
  ##     refused not, so caller asks pass. Text refuses new name that is keyword or `result`; and
  ##     in declaring file, where it is first of files to name old name, old name inside
  ##     interpolated string, or new name standing there, which rename writing that file clashes
  ##     with. File before it naming old name leaves rename to pass, which reads that file first.
  ##   Cost: where declaring file compiles on no backend, declaration resolves elsewhere or to
  ##       nothing, new name shadows global, or site there resolves to nothing or to call, pass
  ##       refuses first with that reason, and text gives its own (#1128).
  result.rename = rename
  result.refusal = rename.refusalName
  if result.refusal.len > 0:
    result.is_clash = true
    return
  for (path, source) in files:
    let interpolated = rename.refusalInterpolated(path, source)
    if path != rename.path:
      if interpolated.len > 0 or source.sites(rename.name).len > 0: return
      continue
    result.refusal =
      if interpolated.len > 0: interpolated else: rename.refusalStanding(path, source)
    result.is_clash = interpolated.len == 0 and result.refusal.len > 0
    return


func queries*(rename: Rename, files: openArray[(string, string)]): seq[Query] =
  ## Build what rename asks semantic pass: every site of old name in scope, declaration among
  ##     them, and globals named as new name, in declaring file.
  for (path, source) in files:
    let sites = source.sites(rename.name)
    var query = Query(path: path, sites: sites)
    for site in sites:
      let callee = source.callee(site)
      if callee != (0, 0) and callee notin query.sites: query.sites.add callee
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
  ## Plan rename across files of scope from answers of semantic pass, or refuse it with reason;
  ##     refused plan holds no edit.

  template refuse(reason: string, is_clashing = false) =
    result.refusal = reason
    result.is_clash = is_clashing
    result.edits.clear
    result.lines.setLen(0)
    return

  result.rename = rename
  let named = rename.refusalName
  if named.len > 0: refuse named, is_clashing = true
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
  if shadowed.len > 0 and not is_respelled:
    refuse "`" & rename.renamed & "` would shadow `" & shadowed[0].name & "`", is_clashing = true

  # Classify each site of old name; any site unresolved refuses rename whole.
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
        # Named argument or field resolves through its callee: parameter of that routine, or
        #     field of that type, in file declaring it.
        let callee = source.callee(site)
        if callee == (0, 0) or callee notin answers[path].symbols:
          refuse "`" & path & ":" & $site[0] & "` resolves to no symbol"
        let
          owner = answers[path].symbols[callee]
          is_owned = owner.file == declared.file and
            declared.name == owner.name & "." & declared.name.split('.')[^1]
        symbol = if is_owned: declared else: owner
      if not symbol.isIdentical(declared):
        is_every = false
        continue
      let first = starts[site[0] - 1] + site[1]
      edits.add Edit(first: first, after: source.nameAfter(first), text: rename.renamed)
      result.lines.add (path, site[0])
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
  ## Read help of finding whose rename plan refuses: rename by hand, to another name where new
  ##     name clashes, then why.
  (if plan.is_clash: HELP_CLASH else: HELP_REFUSED) & plan.refusal


func expectedRefused*(plan: Plan): Option[string] =
  ## Read value finding of rename plan refuses expects: new name, none where it clashes, since
  ##     fix refused that very name.
  if plan.is_clash: none(string) else: some(plan.rename.renamed)

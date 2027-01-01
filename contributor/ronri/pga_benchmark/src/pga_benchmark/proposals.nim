## Read proposal exploration: argument, candidate change, claims, and proposals it builds on.
##   Proposal is future state of library, explored before Architect adopts any of it. One
##     directory each, same files for all, so next exploration starts from same frame:
##
##     ```
##     proposals/<NN>-<name>/proposal.md  argument, opening `# P<NN>: <title>`
##     proposals/<NN>-<name>/change.md    candidate edits to library at pin (`changes.nim`)
##     proposals/<NN>-<name>/claims.json  status, proposals it builds on, claims evaluation checks
##     proposals/<NN>-<name>/*.nim        programs claim runs, named relative to directory
##     proposals/<NN>-<name>/change_nimony.md  same proposal as edits to port, where it has them
##     ```
##
##   Number is proposal's for good, as RFC's is: allotted in order, never reused, and cited as
##     `P01`. Path and title both carry it, and `checkNumbers` holds them unique and gapless.
##     So no number is freed for another proposal. P21 alone changed its number, as Architect
##     ruled on 2026-12-31. It was P99 before, so no other proposal takes P99.
##   Numbers run in two blocks, as Architect ruled on 2026-11-15. Running block goes from P01 up.
##     Other block goes from P98 down through `NUMBERS_TOP`. It serves proposal that waits on
##     release outside project when it opens.
##     So such proposal takes no number of running block.
##     Another delegate may be about to take next number of running block.
##   Status is `proposed`, `implemented` (with library commit), `withdrawn` or `deferred`.
##     Proposal that is not proposed is frozen. It stays, with its last evaluation, so its
##     citation still leads to what was proposed and measured. It is no longer applied at pin.
##   Deferred proposal waits on release outside project, as Architect ruled on 2026-11-15. It is
##     tested and reported when it opens, outside general evaluation. It is updated only where
##     Architect asks, so no run of every proposal reaches it.
##   Proposal may name `compiler`, `nim` or `nimony`; Nim builds it where it names none.
##     Evaluation builds with Nim alone, so proposal for Nimony is tested apart too. It is
##     proposed as any other is, so `drive` holds its change to pin.
##     Proposal for Nim builds on none for Nimony, since Nim reads no source of Nimony. Other
##     way stands, since port takes in text that its bases write for Nim.
##   Proposal for Nim may carry its change twice, as edits at pin and as edits to port. So it
##     moves onto port alone, and those built on it keep form that evaluation can build.
##     `changesNimony` lists what goes before those edits, and `drive` applies them all in order.
##     Cost: two texts of one proposal can part, and no check compares them. Second goes, and its
##       edits take place of first, once evaluation builds with Nimony.
##
##   Change is optional: proposal that only adds programs above library carries none. Claims
##     are data rather than prose, so evaluation checks them and page shows verdicts beside them.
##   Claim kinds:
##     - `suites` (library's suites pass);
##     - `tables` (pairs of expressions, pristine then changed, equal at named algebras);
##     - `program` (compiles and exits zero at named algebras);
##     - `count` (one measurand's function spends stated value of one metric);
##     - `build` (compiling library alone costs at most stated share of pristine build).
##       Share is of peak memory or of seconds compiler reports.
##   `suites` or `program` claim may name `defines`, each `name=value`. Its builds pass each
##     as `-d:`, so claim holds at build option other than library's default.
##   `program` claim may name `backend`, `c` or `js`. JS builds for Node, which `-r` runs. So
##     program can count what JS backend does, such as its copies.
##   `tables` claim may name `terms`, `order` or `sorted`. Sorted compares terms of each cell in
##     any order. So change that only reorders terms of table can still claim equal tables.
##   `tables` or `build` claim may name `against`: `pin`, or `base` with proposal's bases applied.
##     Claim against base bounds own change alone, where claim against pin bounds whole stack.
##
##   Argument has one shape, so every page reads in same order:
##     - summary of three labelled paragraphs, what it is, is for and costs;
##     - sections Problem, Idea, Alternatives, Costs and Open decisions;
##     - Landing and Evidence, which appendix shows beside code and measurements.
##     Each fact stands once. Page generates verdicts, measurements, dependencies and code, so
##     argument restates none.
##   Figure is paragraph of one image alone, as `![Derivation map](../../pages/map.svg)`. Path
##     resolves against proposal's directory, and page embeds SVG it names. SVG lives under
##     `pages/`, since layout admits hand-written markup there alone.
##
##   Proposals build on others as graph without cycles, as Architect ruled on 2026-10-04. Each
##     names those whose changes it needs, and is decided on its own. `dependencies` lists
##     what adopting proposal needs first; `dependents` lists what rejecting it blocks.
##
##   Cost: graph is walked once per proposal and again per dependent, so `n` proposals cost
##     `n²` walks. Five cost twenty-five.

{.experimental: "strictFuncs".}

import std/[json, options, sequtils, strutils]

import ./[changes, guard, markdown]


type  # Define proposal as read from its directory, its status, and figure it embeds.
  StatusProposal* {.pure.} = enum  ## Define where proposal stands.
    Proposed, Implemented, Withdrawn, Deferred
  Compiler* {.pure.} = enum  ## Define compiler that builds library with change of proposal.
    Nim, Nimony
  Proposal* = object  ## Define one proposal exploration as read from its directory.
    number*: int  ## Hold number path and title carry, as `2`; zero where path gives none.
    name*: string  ## Name proposal by directory name after number, as `typed-multivectors`.
    directory*: string  ## Locate directory, project-relative, as `proposals/02-typed-multivectors`.
    title*: string  ## Hold heading of `proposal.md` after its citation.
    status*: StatusProposal  ## Tell where proposal stands.
    implemented_in*: string  ## Name library commit implementing it; empty unless implemented.
    compiler*: Compiler  ## Tell which compiler builds library with its change.
    body*: seq[Block]  ## Hold blocks of `proposal.md` after title.
    change*: Change  ## Hold candidate edits; none where proposal carries no `change.md`.
    change_nimony*: Change
      ## Hold edits to port; none where proposal carries no `change_nimony.md`.
    builds_on*: seq[string]  ## Name proposals whose changes apply first; empty where none.
    claims*: JsonNode  ## List claims evaluation checks, in order.
  Figure* = object  ## Define one figure proposal embeds.
    caption*: string  ## Hold text under figure, as image alternative gives it.
    path*: string  ## Locate SVG by project-relative path, as `pages/derivation-map.svg`.
    line*: int  ## Locate line of `proposal.md` figure stands on, for findings.


const  # Name claim kinds, backends, sides, statuses, numbers, sections and link mark of proposal.
  KINDS_CLAIM* = ["suites", "tables", "program", "count", "build"]
    ## List claim kinds evaluation knows how to check.
  KINDS_DEFINED = ["suites", "program"]  ## List kinds whose builds take defines of their own.
  KINDS_PRISTINE = ["tables", "build"]
    ## List kinds that compare changed library with pristine side, so may name what that side is.
  BACKENDS = ["c", "js"]  ## List backends `program` claim can build on; C where it names none.
  TERMS_COMPARED = ["order", "sorted"]
    ## Name how `tables` claim compares cells: terms in order, or terms sorted; in order where it
    ##   names neither.
  SIDES_PRISTINE = ["pin", "base"]
    ## Name library pristine side of claim reads: pin, or pin with proposal's bases applied.
    ##   Claim naming neither reads pin.
  WIDTH_NUMBER = 2  ## Count digits number is written with, zero-padded, in path and citation.
  WORDS_STATUS* = ["proposed", "implemented", "withdrawn", "deferred"]
    ## Spell each status as `claims.json` does, in `StatusProposal` order.
  WORDS_COMPILER = ["nim", "nimony"]
    ## Spell each compiler as `claims.json` does, in `Compiler` order.
  NUMBERS_TOP* = 90..98
    ## Reserve numbers of block that counts down from P98, for proposal that waits on outside
    ##   release.
    ##   P99 stays out, since texts before 2027 cite P21 by it.
    ##   Cost: running block holds 89 proposals before it meets this block.
  LABELS_SUMMARY* = ["What it is", "What it is for", "What it costs"]
    ## List labels of three paragraphs that open `proposal.md`, each in bold, in order.
  SECTIONS_PROPOSAL* = [
    "Problem", "Idea", "Alternatives", "Costs", "Open decisions", "Landing", "Evidence",
  ]  ## List sections `proposal.md` holds after its summary, each once, in order; last two feed
     ##   appendix.
  MARK_REFERENCE = "]:"
    ## Mark that closes label of reference link definition, as `[rigid]: https://…`.
    ##   Cost: renderer reads inline links alone, so such link would show raw; finding names it.


func figure*(node: Block, directory: string): Option[Figure] =
  ## Read figure paragraph names: caption, and path resolved against `directory`.
  ##   Path has `..` folded.
  ##   None for any block that is not one image alone.
  ##   Caption may wrap over lines.
  if node.kind != KindBlock.Paragraph: return none(Figure)
  let
    line = node.lines.join(" ").strip
    middle = line.find("](")
  if not line.startsWith("![") or not line.endsWith(")") or middle < 0: return none(Figure)
  var parts: seq[string]
  for part in (directory & "/" & line[middle+2 .. ^2]).split('/'):
    if part == "..":
      if parts.len > 0: parts.setLen(parts.len - 1)
    elif part.len > 0 and part != ".": parts.add part
  some(Figure(caption: line[2..<middle], path: parts.join("/"), line: node.line))


func isDefinitionReference(text: string): bool =
  ## Tell whether line defines reference link or footnote, i.e. `[label]: address`.
  ##   First `]` closes label, label holds one character at least, and address follows colon.
  ##   Line where `]` first closes link text, as `[a](b) cites x]: y`, defines nothing.
  let close = text.find(']')
  text.startsWith('[') and close > 1 and text.continuesWith(MARK_REFERENCE, close) and
      text[close + MARK_REFERENCE.len .. ^1].strip.len > 0


func citation*(proposal: Proposal): string =
  ## Cite proposal by its number, as `P02`.
  "P" & align($proposal.number, WIDTH_NUMBER, '0')


func isImplemented*(proposal: Proposal): bool =
  ## Tell whether library implements proposal, at commit proposal names.
  proposal.status == StatusProposal.Implemented


func isFrozen*(proposal: Proposal): bool =
  ## Tell whether proposal is implemented, withdrawn or deferred, so no longer applied at pin.
  proposal.status != StatusProposal.Proposed


func isDeferred*(proposal: Proposal): bool =
  ## Tell whether proposal waits on release outside project.
  proposal.status == StatusProposal.Deferred


func isTestedApart*(proposal: Proposal): bool =
  ## Tell whether evaluation leaves proposal out, so its own notes hold its evidence.
  proposal.isDeferred or proposal.compiler != Compiler.Nim


func parseProposal*(
  argument, change: string; claims: JsonNode; directory: string; change_nimony = ""
): (Proposal, seq[Finding]) =
  ## Read proposal from its directory: argument and change texts and parsed claims.
  ##   `change` and `change_nimony` are each empty where proposal carries none.
  ##   Definition of reference link is finding, since page renders inline links alone.
  ##     Finding in list names line list opens on, since block keeps no line of each item.
  ##   `claims` is nil where file is not JSON.
  var
    proposal = Proposal(directory: directory, claims: newJArray())
    findings: seq[Finding]
  let
    base = directory.rsplit('/', 1)[^1]
    dash = base.find('-')
  if dash == WIDTH_NUMBER and base[0..<dash].allCharsInSet(Digits):
    proposal.number = parseInt(base[0..<dash])
    proposal.name = base[dash+1 .. ^1]
  else:
    proposal.name = base
    findings.add Finding(
      path: directory,
      message: "Proposal directory needs its number, as `01-" & base & "`; got `" & base & "`.",
    )
  let blocks = parseBlocks(argument)
  if blocks.len == 0 or blocks[0].kind != KindBlock.Heading or blocks[0].level != 1:
    findings.add Finding(
      path: directory & "/proposal.md",
      line: 1,
      message: "Proposal needs `# " & proposal.citation & ": Title`; got none.",
    )
  else:
    let heading = blocks[0].lines[0]
    if heading.startsWith(proposal.citation & ": "):
      proposal.title = heading[proposal.citation.len+2 .. ^1]
    else:
      proposal.title = heading
      findings.add Finding(
        path: directory & "/proposal.md",
        line: 1,
        message: "Title must open with its citation, as `" & proposal.citation & ": `; got `" &
            heading & "`.",
      )
    proposal.body = blocks[1 .. ^1]

    # Summary is three labelled paragraphs, then each standard section once, in order.
    var
      labels: seq[string]
      headings: seq[string]
      line_first = 1
    for node in proposal.body:
      if node.kind == KindBlock.Heading and node.level == 2:
        if headings.len == 0: line_first = node.line
        headings.add node.lines[0]
      elif headings.len == 0:
        let
          text = node.lines.join(" ")
          close = text.find(".**")
        labels.add(
          if node.kind == KindBlock.Paragraph and text.startsWith("**") and close > 2:
            text[2..<close]
          else: "unlabelled " & ($node.kind).toLowerAscii
        )
    if labels != @LABELS_SUMMARY:
      findings.add Finding(
        path: directory & "/proposal.md",
        line: 2,
        message: "Summary must be paragraphs `" & LABELS_SUMMARY.join("`, `") & "`, each in " &
            "bold, in order; got `" & labels.join("`, `") & "`.",
      )
    if headings != @SECTIONS_PROPOSAL:
      findings.add Finding(
        path: directory & "/proposal.md",
        line: line_first,
        message: "Sections must be `" & SECTIONS_PROPOSAL.join("`, `") & "`, each once, in " &
            "order; got `" & headings.join("`, `") & "`.",
      )
  # Name each line page would show raw where author meant link.
  for node in blocks:
    if node.kind notin {KindBlock.Paragraph, KindBlock.Bullets, KindBlock.Numbers}: continue
    for k, text in node.lines:
      if not text.isDefinitionReference: continue
      findings.add Finding(
        path: directory & "/proposal.md",
        line: if node.kind == KindBlock.Paragraph: node.line + k else: node.line,
        message: "Link needs inline form `[text](address)`, since page renders no " &
            "reference link or footnote; got `" & text & "`.",
      )
  if change.len > 0:
    let (parsed, why) = parseChange(directory & "/change.md", change)
    proposal.change = parsed
    findings.add why
  if change_nimony.len > 0:
    let (parsed, why) = parseChange(directory & "/change_nimony.md", change_nimony)
    proposal.change_nimony = parsed
    findings.add why
  if claims.isNil or claims.kind != JObject:
    findings.add Finding(
      path: directory & "/claims.json",
      message: "Claims are not JSON object; got none.",
    )
    return (proposal, findings)
  let bases = claims{"builds_on"}
  if bases.isNil or bases.kind != JArray or bases.getElems.anyIt(it.kind != JString):
    findings.add Finding(
      path: directory & "/claims.json",
      message: "Builds on must list proposal names, as `[\"cayley-derivation\"]`; got `" &
          (if bases.isNil: "none" else: $bases) & "`.",
    )
  else:
    for base in bases: proposal.builds_on.add base.getStr
  let status = claims{"status"}.getStr
  if status notin WORDS_STATUS:
    findings.add Finding(
      path: directory & "/claims.json",
      message: "Status must be proposed, implemented, withdrawn or deferred; got `" & status &
          "`.",
    )
  else:
    proposal.status = StatusProposal(WORDS_STATUS.find(status))
  let compiler = claims{"compiler"}
  if not compiler.isNil:
    if compiler.kind == JString and compiler.getStr in WORDS_COMPILER:
      proposal.compiler = Compiler(WORDS_COMPILER.find(compiler.getStr))
    else:
      findings.add Finding(
        path: directory & "/claims.json",
        message: "Compiler must be nim or nimony; got `" & $compiler & "`.",
      )
  proposal.implemented_in = claims{"implemented_in"}.getStr
  if proposal.status == StatusProposal.Implemented and proposal.implemented_in.len == 0:
    findings.add Finding(
      path: directory & "/claims.json",
      message: "Implemented proposal needs `implemented_in`, library commit; got none.",
    )
  let listed = claims{"claims"}
  if listed.isNil or listed.kind != JArray:
    findings.add Finding(
      path: directory & "/claims.json",
      message: "Claims need `claims` array; got none.",
    )
    return (proposal, findings)
  for claim in listed:
    let kind = claim{"kind"}.getStr
    if kind notin KINDS_CLAIM:
      findings.add Finding(
        path: directory & "/claims.json",
        message: "Claim kind unknown; got `" & kind & "`.",
      )
      continue
    let defines = claim{"defines"}
    if not defines.isNil and (kind notin KINDS_DEFINED or defines.kind != JArray or
        defines.getElems.anyIt(it.kind != JString or '=' notin it.getStr)):
      findings.add Finding(
        path: directory & "/claims.json",
        message: "Defines need `suites` or `program` claim, and `name=value` strings; got `" &
            $defines & "`.",
      )
      continue
    let backend = claim{"backend"}
    if not backend.isNil and (kind != "program" or backend.kind != JString or
        backend.getStr notin BACKENDS):
      findings.add Finding(
        path: directory & "/claims.json",
        message: "Backend needs `program` claim, and `c` or `js`; got `" & $backend & "`.",
      )
      continue
    let terms = claim{"terms"}
    if not terms.isNil and (kind != "tables" or terms.kind != JString or
        terms.getStr notin TERMS_COMPARED):
      findings.add Finding(
        path: directory & "/claims.json",
        message: "Terms need `tables` claim, and `order` or `sorted`; got `" & $terms & "`.",
      )
      continue
    let against = claim{"against"}
    if not against.isNil and (kind notin KINDS_PRISTINE or against.kind != JString or
        against.getStr notin SIDES_PRISTINE):
      findings.add Finding(
        path: directory & "/claims.json",
        message: "Against needs `tables` or `build` claim, and `pin` or `base`; got `" & $against &
            "`.",
      )
      continue
    proposal.claims.add claim
  (proposal, findings)


func flagsDefine*(claim: JsonNode): seq[string] =
  ## Spell defines claim names as compiler flags, in order; none where it names none.
  for define in claim{"defines"}.getElems: result.add "-d:" & define.getStr


func commandBackend*(claim: JsonNode): seq[string] =
  ## Spell compiler command of backend claim names, with its defines; C where it names none.
  if claim{"backend"}.getStr == "js": @["js", "-d:nodejs"] else: @["c"]


func extensionBackend*(claim: JsonNode): string =
  ## Spell extension of program backend claim names emits; Node reads script by `.js`.
  if claim{"backend"}.getStr == "js": ".js" else: ""


func isAgainstBase*(claim: JsonNode): bool =
  ## Tell whether claim compares changed library with base, pin with proposal's bases applied.
  claim{"against"}.getStr == "base"


func programs*(proposal: Proposal): seq[string] =
  ## List program paths proposal's claims run, project-relative, in order.
  for claim in proposal.claims:
    if claim{"kind"}.getStr == "program":
      result.add proposal.directory & "/" & claim{"path"}.getStr


func programs*(proposals: openArray[Proposal]): seq[string] =
  ## List program paths claims of each proposal run, in order of proposals.
  for proposal in proposals: result.add programs(proposal)


func checkNumbers*(proposals: openArray[Proposal]): seq[Finding] =
  ## Hold numbers unique, and gapless in each block, so none is freed or taken twice.
  ##   Running block counts from one up, and `NUMBERS_TOP` from its top down.
  var seen: seq[int]
  for proposal in proposals:
    if proposal.number == 0: continue
    if proposal.number in seen:
      result.add Finding(
        path: proposal.directory,
        message: "Proposal number is taken; got `" & proposal.citation & "`.",
      )
    seen.add proposal.number
  let
    running = seen.filterIt(it notin NUMBERS_TOP)
    top = seen.filterIt(it in NUMBERS_TOP)
  var missing: seq[int]
  for number in 1..max(running & @[0]):
    if number notin seen: missing.add number
  for number in countdown(NUMBERS_TOP.b, min(top & @[NUMBERS_TOP.b + 1])):
    if number notin seen: missing.add number
  for number in missing:
    result.add Finding(
      path: "proposals",
      message: "Proposal numbers skip one, so it was freed; got `P" &
          align($number, WIDTH_NUMBER, '0') & "` missing.",
    )


func visit(
  proposals: openArray[Proposal];
  name, directory: string;
  compiler: Compiler;
  walk: var seq[string];
  order: var seq[Proposal];
  findings: var seq[Finding];
) =
  ## Add proposal `name` to `order` after every proposal it builds on, depth first.
  ##   `walk` holds names on path from root, so name met twice on it is cycle.
  ##   Implemented proposal stops walk: library holds its edits.
  ##   `compiler` builds proposal walk starts from, so base that Nim cannot read is finding.
  if name in walk:
    findings.add Finding(
      path: directory,
      message: "Proposals build on each other in cycle; got `" & name & "`.",
    )
    return
  if order.anyIt(it.name == name): return
  let found = proposals.filterIt(it.name == name)
  if found.len == 0:
    findings.add Finding(
      path: directory,
      message: "Proposal builds on no proposal here; got `" & name & "`.",
    )
    return
  if found[0].isImplemented: return
  if found[0].isFrozen:
    findings.add Finding(
      path: directory,
      message: "Proposal builds on " & WORDS_STATUS[ord(found[0].status)] & " proposal; got `" &
          found[0].citation & "`.",
    )
    return
  if compiler == Compiler.Nim and found[0].compiler == Compiler.Nimony:
    findings.add Finding(
      path: directory,
      message: "Proposal for Nim builds on one for Nimony; got `" & found[0].citation & "`.",
    )
    return
  walk.add name
  for base in found[0].builds_on:
    visit(proposals, base, directory, compiler, walk, order, findings)
  walk.setLen(walk.len - 1)
  order.add found[0]


func dependencies*(
  proposals: openArray[Proposal], proposal: Proposal
): (seq[Proposal], seq[Finding]) =
  ## List proposals adopting `proposal` needs first, each after those it builds on.
  ##   Order is order changes apply in; implemented ones are absent, since library holds them.
  ##   Unknown names, withdrawn ones, cycles, and ones for Nimony below one for Nim add findings
  ##     at `proposal`'s directory.
  var
    walk = @[proposal.name]
    order: seq[Proposal]
    findings: seq[Finding]
  for base in proposal.builds_on:
    visit(proposals, base, proposal.directory, proposal.compiler, walk, order, findings)
  (order, findings)


func changesNimony*(
  proposals: openArray[Proposal], proposal: Proposal
): (seq[Change], seq[Finding]) =
  ## List changes that go before `change_nimony` of proposal, in order they apply.
  ##   Port comes first, over its bases. Then comes each base of proposal that port does not hold.
  ##   No port is finding at `proposal`'s directory. So is base with change at pin alone.
  let ports = proposals.filterIt(it.compiler == Compiler.Nimony and not it.isFrozen)
  if ports.len != 1:
    return (@[], @[Finding(
      path: proposal.directory,
      message: "Edits to port need one proposed port; got `" & $ports.len & "`.",
    )])
  let held = dependencies(proposals, ports[0])[0]
  var
    changes = held.mapIt(it.change) & @[ports[0].change]
    findings: seq[Finding]
  for base in dependencies(proposals, proposal)[0]:
    if held.anyIt(it.name == base.name): continue
    if base.change.edits.len > 0 and base.change_nimony.edits.len == 0:
      findings.add Finding(
        path: proposal.directory,
        message: "Edits to port need those of each base; got none for `" & base.citation & "`.",
      )
    changes.add base.change_nimony
  (changes, findings)


func dependents*(proposals: openArray[Proposal], proposal: Proposal): seq[Proposal] =
  ## List proposed proposals that rejecting `proposal` blocks, in number order.
  ##   Blocked one needs `proposal` directly or through another.
  for other in proposals:
    if other.isFrozen or other.name == proposal.name: continue
    if dependencies(proposals, other)[0].anyIt(it.name == proposal.name): result.add other


func basesToward*(proposals: openArray[Proposal]; proposal, target: Proposal): seq[Proposal] =
  ## List bases `proposal` reaches `target` through, in number order.
  ##   Empty where proposal builds on target directly, since no path needs naming.
  if target.name in proposal.builds_on: return
  for base in proposals:
    if base.name in proposal.builds_on and
        dependencies(proposals, base)[0].anyIt(it.name == target.name):
      result.add base

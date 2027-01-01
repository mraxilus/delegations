## Render one proposal: summary card, five numbered sections, then code and evidence apart.
##   Proposal page is future state of library, argued in `proposal.md` and checked by its
##     evaluation. Every proposal renders through one shape, so next exploration reads as last
##     one did. Each fact stands in one place:
##
##     ```
##     header      title, status, pin and run; contents
##     card        what it is, is for and costs; what it needs and blocks; verdicts at pin
##     1 Problem   what pin does, and why it falls short
##     2 Idea      how proposal works
##     3 Alternatives   options weighed, and why each lost
##     4 Costs     what gets worse, and what it leaves out
##     5 Open decisions
##     appendix    Code: how it lands, then each file folded, each definition's body folded
##     appendix    Evidence: claims, gains and losses at pin per function, then notes
##     footer      other pages
##     ```
##
##   Page generates verdicts, measurements, dependencies and code, so argument restates none.
##     Section outside standard set follows them, and `drive` names it (`proposals.nim`).
##   Header cites number and status. Frozen proposal shows pin its last evaluation was taken at,
##     since library has moved past it.
##   Proposal tested apart from evaluation shows no verdict and no claim at pin. It is deferred, or
##     needs Nimony. Its chip says so, in place of failing `no evaluation`, and its evidence is
##     its notes.
##   Ids carry proposal's name, so list page holds every proposal and contents still lead home.
##
##   Figure paragraph embeds SVG it names, whole, so figure takes page's colours and font
##     faces. One whose file is absent renders as its text, and `drive` names it.
##
##   Argument comes first, as Architect ordered on 2026-10-16. Reader meets idea and its cost,
##     and appendix holds what checks it.

{.experimental: "strictFuncs".}

import std/[json, options, sequtils, strutils, tables]

import ../[changes, markdown, proposals]
import ./[evaluation, layers, shell, words]
from ../evaluations import Reason


const SECTIONS_SHOWN = [
  ("1", "problem", Message.SectionProblem), ("2", "idea", Message.SectionIdea),
  ("3", "alternatives", Message.SectionAlternatives), ("4", "costs", Message.SectionCosts),
  ("5", "open-decisions", Message.SectionDecisions), ("A", "code", Message.SectionCode),
  ("B", "evidence", Message.SectionEvidence),
]
  ## List sections page shows, in order, each with its mark, its id and its words.
  ##   Appendix is lettered. Id is heading of `proposal.md` in lowercase, joined by dashes, so
  ##     links into page and blocks of section hold in every language.


func htmlBlocks(
  nodes: openArray[Block]; directory: string; figures: Table[string, string]; level: int
): string =
  ## Render blocks of argument, each figure paragraph as SVG it names where page holds it.
  for node in nodes:
    let figure = node.figure(directory)
    if figure.isSome and figure.get.path in figures:
      result.add "<figure class=\"figure\"><div class=\"figure-art\">" &
          svgWorded(figures[figure.get.path]) & "</div><figcaption>" &
          toData(renderInline(figure.get.caption)) & "</figcaption></figure>"
    else:
      result.add toData(renderBlock(node, level))


func htmlDependencies*(
  proposals: openArray[Proposal], proposal: Proposal, urls: Table[string, string]
): string =
  ## Render what adopting proposal needs first and what rejecting it blocks, each one cited.
  ##   One reached through another names that one, as `P01 Title (through P08)`.
  ##   Base library implements is named so, since it needs no decision.

  func named(cited: Proposal, through: seq[Proposal], urls: Table[string, string]): string =
    ## Cite one proposal with its title, then those it is reached through.
    result = citeLinked(cited, urls) & " " & toData(renderInline(cited.title))
    if through.len > 0:
      result = textThrough(result, through.mapIt(citeLinked(it, urls)).join(", "))

  func htmlItems(items: seq[string]): string =
    ## Render items one per line, or mark that there are none.
    if items.len == 0: htmlNone(Message.NoneProposals)
    else: "<span>" & items.join("</span><span>") & "</span>"

  var needs, blocks: seq[string]
  for base in proposals:
    if base.name in proposal.builds_on and base.isImplemented:
      needs.add textImplemented(named(base, @[], urls))
  for base in dependencies(proposals, proposal)[0]:
    needs.add named(base, basesToward(proposals, proposal, base), urls)
  for dependent in dependents(proposals, proposal):
    blocks.add named(dependent, basesToward(proposals, dependent, proposal), urls)
  "<dl class=\"depends\"><div><dt>" & words(Message.DependsOn) & "</dt><dd>" & htmlItems(needs) &
      "</dd></div><div><dt>" & words(Message.BlocksRejected) & "</dt><dd>" & htmlItems(blocks) &
      "</dd></div></dl>"


func htmlProposal*(
  proposal: Proposal;
  proposals: openArray[Proposal];
  evaluation: JsonNode;
  files: Table[string, string];
  figures: Table[string, string];
  baselines: Table[string, JsonNode];
  spread: Spread;
  urls: Table[string, string];
  pin, links: string;
  level = 1;
): string =
  ## Render proposal: header, claims, argument, edits and measurements, title at heading `level`.
  ##   Page renders it at level one; proposal list nests it at level two, so sections follow.
  ##   `figures` maps project-relative SVG path to its text.
  ##   `proposals` holds every proposal, so dependencies are named; `urls` maps name to page.

  func htmlClaims(evaluation: JsonNode): string =
    ## Render claims evaluation checked, each with its verdict and detail.

    func textClaim(claim: JsonNode): string =
      ## Render what one claim asserts, in words.
      ##   Tables or build claim names side it compares against: base, or pristine, i.e. pin.
      let
        algebras = block:
          var names: seq[string]
          for name in claim{"algebras"}.getElems: names.add name.getStr
          names.join(", ")
        defined = block:
          var names: seq[string]
          for define in claim{"defines"}.getElems: names.add code(define.getStr)
          names
      case claim{"kind"}.getStr
      of "suites": textClaimSuites(defined)
      of "tables":
        textClaimTables(
          claim{"pairs"}.len,
          claim.isAgainstBase,
          claim{"terms"}.getStr == "sorted",
          algebras,
        )
      of "program":
        textClaimProgram(
          code(claim{"path"}.getStr),
          claim{"backend"}.getStr == "js",
          algebras,
          defined,
        )
      of "count":
        textClaimCount(
          code(claim{"measurand"}.getStr),
          claim{"value"}.getInt,
          claim{"metric"}.getStr,
          claim{"algebra"}.getStr,
        )
      of "build":
        textClaimBuild(
          claim{"at_most"}.getFloat,
          claim.isAgainstBase,
          claim{"metric"}.getStr == "seconds",
          claim{"algebra"}.getStr,
        )
      else: toData(escapeHtml(claim{"kind"}.getStr))

    func textDetail(claim, detail: JsonNode): string =
      ## Name what evaluation found of claim: its reason, worded over fields beside it.
      ##   Message of compiler or of program is datum, as each one writes it.
      let
        algebra = detail{"algebra"}.getStr
        written = detail{"message"}.getStr
        message = if written.len > 0: toData(escapeHtml(written)) else: ""
      case parseEnum[Reason](detail{"reason"}.getStr)
      of Reason.Suites: textDetailSuites(algebra, detail{"failed"}.getInt)
      of Reason.Build:
        case detail{"side"}.getStr
        of "changed": textDetailBuild(algebra, message)
        else: textDetailBuildAgainst(algebra, detail{"side"}.getStr == "base", message)
      of Reason.Table: textDetailTable(algebra, code(detail{"table"}.getStr))
      of Reason.Exit: textDetailExit(algebra, detail{"code"}.getInt, message)
      of Reason.Cost:
        textDetailCost(
          algebra,
          (detail{"peak_mib"}[0].getFloat, detail{"peak_mib"}[1].getFloat),
          (detail{"seconds"}[0].getFloat, detail{"seconds"}[1].getFloat),
          claim{"metric"}.getStr == "seconds",
          detail{"ratio"}.getFloat,
          detail{"rounds"}.getInt,
        )
      of Reason.Count:
        textDetailCount(
          algebra,
          if detail{"got"}.kind == JNull: none(int) else: some(detail{"got"}.getInt),
        )
      of Reason.Kind: textDetailKind(code(detail{"kind"}.getStr))

    if evaluation.isNil:
      return "<p class=\"note\">" & words(Message.ClaimsUnchecked) & "</p>"
    result = "<ul class=\"claims\">"
    for claim in evaluation{"claims"}:
      let
        is_holding = claim{"passed"}.getBool
        detail = claim{"detail"}.getElems.mapIt(textDetail(claim, it))
      result.add "<li>" &
          (if is_holding: chip(words(Message.ClaimHolds), "pass")
            else: chip(words(Message.ClaimFails), "fail")) & " " &
          textClaim(claim) &
          (if detail.len > 0: "<span class=\"detail\">" & detail.join("<br>") & "</span>"
            else: "") &
          "</li>"
    result.add "</ul>"

  let
    commit_shown =
      if proposal.isFrozen and not evaluation.isNil: evaluation{"taken", "pga"}.getStr else: pin
    standing =
      if proposal.isImplemented:
        textImplementedIn(code(
          proposal.implemented_in[0..<min(7, proposal.implemented_in.len)],
        ))
      elif proposal.isDeferred: words(Message.StandingDeferred)
      elif proposal.isFrozen: words(Message.StandingWithdrawn)
      else: words(Message.StandingProposed)
  let
    (title, section, part) = ("h" & $level, "h" & $(level + 1), "h" & $(level + 2))
    anchor = proposal.name & "-"  # Ids stay apart where list page holds every proposal.

  # Header: title, where proposal stands, then other pages.
  result = "<header><" & title & ">" & escapeHtml(proposal.citation) & ": " &
      toData(renderInline(proposal.title)) & "</" & title & "><p class=\"meta\">" & standing &
      " · " & htmlPin(commit_shown)
  if not evaluation.isNil:
    result.add " · " & textTried(
      escapeHtml(evaluation{"taken", "date"}.getStr),
      pinMeasured(evaluation{"taken"}),
      escapeHtml(evaluation{"taken", "machine"}.getStr),
      evaluation{"taken", "clock"}.getFloat,
    )
  result.add "</p>"

  # Split argument: summary above first section, then each section by its name.
  var
    lead = 0
    sections: seq[(string, seq[Block])]
  while lead < proposal.body.len and
      not (proposal.body[lead].kind == KindBlock.Heading and proposal.body[lead].level == 2):
    inc lead
  for node in proposal.body[lead .. ^1]:
    if node.kind == KindBlock.Heading and node.level == 2: sections.add (node.lines[0], @[])
    elif sections.len > 0: sections[^1][1].add node

  func blocks(sections: seq[(string, seq[Block])], id: string): seq[Block] =
    ## Get blocks of section whose heading gives id; none where argument lacks it.
    for (heading, nodes) in sections:
      if heading.toLowerAscii.replace(' ', '-') == id: return nodes

  # Contents, numbered as sections are.
  result.add "<nav class=\"contents\">"
  for (mark, id, message) in SECTIONS_SHOWN:
    result.add "<a href=\"#" & anchor & id & "\"><span class=\"num\">" & mark & "</span> " &
        words(message) & "</a>"
  result.add "</nav></header>"

  # Summary card: what it is, is for and costs, then what it needs and blocks, then verdicts.
  result.add "<section class=\"glance\"><dl class=\"summary\">"
  var rest: seq[Block]
  for node in proposal.body[0..<lead]:
    let text = node.lines.join(" ")
    var is_labelled = false
    if node.kind == KindBlock.Paragraph and text.startsWith("**"):
      let close = text.find(".**")
      if close > 2:
        result.add "<div><dt>" & toData(escapeHtml(text[2..<close])) & "</dt><dd>" &
            toData(renderInline(text[close+3 .. ^1].strip)) & "</dd></div>"
        is_labelled = true
    if not is_labelled: rest.add node
  result.add "</dl>"
  if rest.len > 0:
    result.add "<div class=\"prose\">" & htmlBlocks(rest, proposal.directory, figures, level) &
        "</div>"
  result.add htmlDependencies(proposals, proposal, urls) &
      "<dl class=\"depends\"><div><dt>" & words(Message.TriedAtPin) & "</dt><dd><div " &
      "class=\"chips\">" &
      (if proposal.isTestedApart and evaluation.isNil: chip(words(Message.TestedApart), "")
       else: chipsVerdict(evaluation, baselines, spread)) & "</div></dd></div></dl>"
  let around = htmlLayersAround(proposals, proposal, urls)
  if around.len > 0:
    result.add "<figure class=\"figure\">" & around & "<figcaption>" &
        textAround(escapeHtml(proposal.citation)) & "</figcaption></figure>"
  result.add "</section>"

  func opening(anchor, section, id, mark: string; message: Message): string =
    ## Open section under its mark, with id contents link to; appendix opens apart.
    "<section class=\"block prose" & (if mark == "A": " appendix\" data-words=\"" &
        words(Message.Appendix) else: "") & "\" id=\"" & anchor & id & "\"><" & section &
        "><span class=\"num\">" & mark & "</span> " & words(message) & "</" & section & ">"

  for (mark, id, message) in SECTIONS_SHOWN:
    result.add opening(anchor, section, id, mark, message)
    case message
    of Message.SectionEvidence:
      if proposal.isTestedApart and evaluation.isNil:
        let reason =
          if proposal.isDeferred: Message.EvidenceDeferred
          else: Message.EvidenceNimony
        result.add "<p class=\"note\">" & words(reason) & "</p>"
      else:
        result.add "<" & part & ">" & words(Message.ClaimsTitle) & "</" & part & ">" &
            htmlClaims(evaluation) & "<" & part & ">" & words(Message.EvidenceTitle) & "</" &
            part & ">"
        let bases = dependencies(proposals, proposal)[0]
        if bases.len > 0 and not evaluation.isNil:
          result.add "<p class=\"note\">" &
              textBased(bases.mapIt(citeLinked(it, urls)).join(", ")) & "</p>"
        result.add htmlEvidence(evaluation, baselines, spread)
      let notes = sections.blocks(id)
      if notes.len > 0:
        result.add "<" & part & ">" & words(Message.NotesTitle) & "</" & part & ">" &
            htmlBlocks(notes, proposal.directory, figures, level)
    of Message.SectionCode:
      let landing = sections.blocks("landing")
      if landing.len > 0:
        result.add "<" & part & ">" & words(Message.LandingTitle) & "</" & part & ">" &
            htmlBlocks(landing, proposal.directory, figures, level)
      if proposal.change.edits.len > 0:
        var based = files
        for base in dependencies(proposals, proposal)[0]:
          discard applyChange(based, base.change, base.directory)  # Misfit is `drive`'s finding.
        result.add "<" & part & ">" & words(Message.FilesTitle) & "</" & part & ">" &
            htmlCode(proposal.change, based)
      else:
        result.add "<p class=\"note\">" & words(Message.ChangeLacking) & "</p>"
      if proposal.change_nimony.edits.len > 0:
        var ported = files
        # Misfit is `drive`'s finding, and so is base with no edits to port.
        for change in changesNimony(proposals, proposal)[0]:
          discard applyChange(ported, change, proposal.directory)
        result.add "<" & part & ">" & words(Message.FilesNimonyTitle) & "</" & part & ">" &
            htmlBlocks(proposal.change_nimony.why, proposal.directory, figures, level) &
            htmlCode(proposal.change_nimony, ported)
    else:
      result.add htmlBlocks(sections.blocks(id), proposal.directory, figures, level)
    result.add "</section>"

  # Section outside standard set stays on page, after it, and `drive` names it.
  for (heading, nodes) in sections:
    if heading notin SECTIONS_PROPOSAL:
      result.add "<section class=\"block prose\"><" & section & ">" &
          toData(renderInline(heading)) & "</" &
          section & ">" & htmlBlocks(nodes, proposal.directory, figures, level) & "</section>"

  # Other pages close page, apart from what proposal says.
  if links.len > 0:
    result.add "<footer class=\"pages\">" & (if links.startsWith(" · "): links[" · ".len .. ^1]
        else: links) & "</footer>"


func bodyProposal*(
  proposal: Proposal;
  proposals: openArray[Proposal];
  evaluation: JsonNode;
  files: Table[string, string];
  figures: Table[string, string];
  baselines: Table[string, JsonNode];
  spread: Spread;
  urls: Table[string, string];
  pin, links: string;
): string =
  ## Render proposal page body: proposal alone, title at level one.
  "<div class=\"page\">" & htmlProposal(
    proposal,
    proposals,
    evaluation,
    files,
    figures,
    baselines,
    spread,
    urls,
    pin,
    links,
  ) & "</div>"

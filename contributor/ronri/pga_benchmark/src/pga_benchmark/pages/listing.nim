## Render Proposals page: proposals tab with graph, table and readings, beside marginalia tab.
##   Proposals page is one of three views of library, beside Progress and Performance (`home.nim`).
##     Proposals argue future states of library, each on page of its own. Marginalia hold smaller
##     changes tried at pin, and notes on library source. Both answer what to change next, so
##     they share one page, as Architect ruled on 2026-10-17.
##   Tabs are radio inputs that `:has()` rules read, as docket's algebra tabs are. Proposals tab
##     is checked at rest.
##   Architect decides each proposal on its own. Proposals build on others as graph without
##     cycles (`proposals.nim`). Proposals tab shows that graph for those still proposed. So reader
##     sees what one decision blocks before opening any page. Frozen ones are decided, so graph
##     leaves them out and table alone keeps them.
##   Graph lays proposals in layers, as columns, and draws links of selected ones (`layers.nim`).
##   Each proposal is read in place. Graph card and table row are labels of one radio per
##     proposal. Checked one shows whole proposal under table, as its own page renders it.
##     Interaction is CSS, as shell's is. One set of rules per proposal ties its labels and its
##     reading to its radio, and form's reset clears it. Radios open form, so each rule reads its
##     radio as sibling.
##   Selection holds one proposal alone, as Architect ruled (#1544D1). So radios form one group.
##     Selected card and tick take twin label of `pick-none`, and Close labels it. So second click
##       on card or tick clears selection, as before, with no script.
##     Cost: each card and tick is drawn twice, twin empty, and one rule per proposal shows twin.
##
##   Cost: page carries every proposal whole, so it weighs their bodies on top of its font faces.

{.experimental: "strictFuncs".}

import std/[json, sequtils, strutils, tables]

import ../[markdown, proposals]
import ./[evaluation, layers, proposal, shell, words]


const  # Name tabs of page, and style twin of tick that clears selection.
  TABS = [("proposals", Message.ViewProposals), ("marginalia", Message.TabMarginalia)]
    ## Name and title each tab of page, in order shown; first is checked at rest.
  STYLE_TICK_UNPICK = "label.tick.unpick{display:none;--pick-on:1;--pick-ring:var(--status);" &
      "--pick-fill:var(--status-wash)}"
    ## Hide twin of tick until its proposal is selected, then draw it ticked in its place.



func htmlListing*(
  proposals: openArray[Proposal];
  evaluations: Table[string, JsonNode];
  files: Table[string, string];
  figures: Table[string, string];
  baselines: Table[string, JsonNode];
  spread: Spread;
  urls: Table[string, string];
  pin: string;
): string =
  ## Render proposals tab: graph, table, then every proposal behind its radio.

  func chipStanding(proposal: Proposal): string =
    ## Render where proposal stands as chip: proposed, implemented, withdrawn or deferred.
    if proposal.isImplemented: chip(words(Message.StandingImplemented), "pass")
    elif proposal.isDeferred: chip(words(Message.StandingDeferred), "")
    elif proposal.isFrozen: chip(words(Message.StandingWithdrawn), "")
    else: chip(words(Message.StandingProposed), "status")

  func chipClaims(proposal: Proposal, evaluation: JsonNode): string =
    ## Render claims that hold over claims checked, as chip; failing where any fails.
    ##   Deferred proposal is tested apart, so its missing evaluation is no failure.
    if evaluation.isNil and proposal.isDeferred: return chip(words(Message.TestedApart), "")
    if evaluation.isNil: return chip(words(Message.EvaluationLacking), "fail")
    let
      claims = evaluation{"claims"}.getElems
      holding = claims.countIt(it{"passed"}.getBool)
    chip(textHolding(holding, claims.len), if holding == claims.len: "pass" else: "fail")

  func htmlCited(cited: seq[Proposal], urls: Table[string, string]): string =
    ## Cite proposals, each linked, or mark that there are none.
    if cited.len == 0: htmlNone(Message.NoneProposals)
    else: cited.mapIt(citeLinked(it, urls)).join(", ")

  let graph = htmlLayers(proposals, urls)
  result = "<p class=\"lead\">" & words(Message.ListLead) & "</p><form class=\"picks\"><input " &
      "class=\"pick-none\" type=\"radio\" name=\"pick\" id=\"" & ID_PICK_NONE & "\" hidden>"
  for proposal in proposals:
    result.add "<input class=\"pick\" type=\"radio\" name=\"pick\" id=\"" & idPick(proposal) & "\">"
  result.add "<section class=\"block\"><h2>" & words(Message.GraphTitle) & "</h2>"
  if graph.len == 0:
    result.add "<p class=\"note\">" & words(Message.GraphEmpty) & "</p>"
  else:
    result.add "<figure class=\"figure\">" & graph & "<figcaption>" & words(Message.GraphNote) &
        "</figcaption></figure>"
  result.add "</section><section class=\"block\"><h2>" & words(Message.ListTitle) &
      "</h2><div class=\"table\"><table class=\"proposals\"><tr>"
  for column in [Message.ColumnRead, Message.ColumnProposal, Message.ColumnStanding,
      Message.ColumnClaims, Message.DependsOn, Message.BlocksRejected]:
    result.add "<th>" & words(column) & "</th>"
  result.add "</tr>"
  for proposal in proposals:
    let evaluation = evaluations.getOrDefault(proposal.name)
    result.add "<tr><td><label class=\"tick\" for=\"" & idPick(proposal) & "\" title=\"" &
        textRead(escapeHtml(proposal.citation)) & "\"></label><label class=\"tick unpick\" " &
        "for=\"" & ID_PICK_NONE & "\" data-pick=\"" & proposal.name & "\" title=\"" &
        words(Message.SelectionClear) & "\"></label></td><td>" & citeLinked(proposal, urls) &
        " " & toData(renderInline(proposal.title)) & "</td><td>" & chipStanding(proposal) &
        "</td><td>" &
        chipClaims(proposal, evaluation) & "</td><td>" &
        htmlCited(dependencies(proposals, proposal)[0], urls) & "</td><td>" &
        htmlCited(dependents(proposals, proposal), urls) & "</td></tr>"
  result.add "</table></div></section><section class=\"block readings\"><h2>" &
      words(Message.ReadingTitle) & "</h2><p class=\"note hint\">" & words(Message.ReadingHint) &
      "</p><p><button class=\"clear\" type=\"reset\">" & words(Message.SelectionClear) &
      "</button></p>"
  var rules: seq[string]
  for proposal in proposals:
    let
      (id, picked) = (idPick(proposal), selectorPicked(proposal))
      url = urls.getOrDefault(proposal.name)
      page =
        if url.len > 0:
          " · <a href=\"" & escapeHtml(url) & "\">" & words(Message.PageOwn) & "</a>"
        else: ""
    result.add "<article class=\"reading\" id=\"reading-" & proposal.name &
      "\"><label class=\"close\" for=\"" & ID_PICK_NONE & "\">" &
      textClose(escapeHtml(proposal.citation)) & "</label>" & htmlProposal(
        proposal,
        proposals,
        evaluations.getOrDefault(proposal.name),
        files,
        figures,
        baselines,
        spread,
        urls,
        pin,
        page,
        level = 2,
      ) & "</article>"
    rules.add picked & "[for=\"" & id & "\"]{--pick-on:1;--pick-ring:var(--status);" &
        "--pick-fill:var(--status-wash)}"
    rules.add picked & "label.tick[for=\"" & id & "\"]{display:none}"
    rules.add picked & "label.tick.unpick[data-pick=\"" & proposal.name &
        "\"]{display:inline-block}"
    rules.add picked & "#reading-" & proposal.name & "{display:grid}"
  result.add "</section></form><style>" & STYLE_TICK_UNPICK & rules.join("") & "</style>"


func bodyListing*(
  proposals: openArray[Proposal];
  count_changes, count_notes: int;
  listing, marginalia, pin: string;
): string =
  ## Render Proposals page body: header with counts, tabs, then proposals and marginalia.
  let undecided = proposals.countIt(not it.isFrozen)
  result = "<div class=\"page\"><header><h1>" & words(Message.ViewProposals) &
      "</h1><p class=\"meta\">" & [textProposals(proposals.len), textUndecided(undecided),
        textChanges(count_changes), textNotes(count_notes), htmlPin(pin)].join(" · ") &
      "</p></header><nav class=\"tabs\" aria-label=\"" & words(Message.TabsNamed) & "\">"
  for index, (name, message) in TABS:
    result.add "<label><input type=\"radio\" name=\"view\" id=\"view-" & name & "\"" &
        (if index == 0: " checked" else: "") & "> " & words(message) & "</label>"
  result.add "</nav><section class=\"view view-proposals\">" & listing &
      "</section><section class=\"view view-marginalia\">" & marginalia & "</section><style>"
  for (name, _) in TABS:
    result.add ".tabs:has(#view-" & name & ":checked)~.view:not(.view-" & name &
        ") { display: none; }"
  result.add "</style></div>"

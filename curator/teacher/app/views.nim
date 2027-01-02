## Keep views that person wants back: picture, turn of its colours, and faults in it.
##   Text in NIF holds them and is their source, as text of settings is (`settings_page.nim`).
##
##   |-----------------------------------------|-----------------------------------------------|
##   | Node                                    | Holds                                         |
##   |-----------------------------------------|-----------------------------------------------|
##   | `(views 1 …)`                           | every view, under number of this form         |
##   | `(view view_01k… lace 0.25 copied)`     | identifier, picture, turn, then each fault    |
##   |-----------------------------------------|-----------------------------------------------|
##
##   Identifier belongs to view and not to its place, so file that person opens twice adds no twin.
##     Bouncer makes and checks it, and is package (Article II.8) in clone that holds tallier too.
##     Its type is `TypeId[View]`, so identifier of other type breaks its view.
##   View that nobody can read loses itself alone, and stays in text until person takes it out.
##     View of same identifier takes its place, as mended file gives it.
##   View comes and goes in place, so each other byte stays, comments of person among them.
##     View that says what text says already moves no byte.
##   Each change can be taken out again, and views that came past it stay.
##   Each routine reads text once, however many views it writes, since file can hold hundreds.
##   Cost: text holds no words of person for view, so page names each by its place and its picture.

{.experimental: "strictFuncs".}

import std/[algorithm, options, sequtils, sets, strutils, tables]

import bouncer
import pkg/tailor/[amounts, files, texts]
from pkg/tailor/words as spoken import words

import ../src/works except Span
import ./[shown, shown_tailor]


type  #  Define view, and node that is none.
  View* {.typeid: "view".} = object  ## Define view that person keeps.
    id*: TypeId[View]
    work*: WorkDrawn
    turn*: float  ## Hold place of slider, in whole turns.
    faults*: Faults

  Broken = object  ## Define node of list that nobody can read as view of its own.
    node: int
    words: spoken.Words  ## Say why.

const  #  Name nodes of text.
  ROOT = "views"  ## Open list of file.
  NODE = "view"
  TEXT_FIRST* = ROOT.toFile([])  ## Hold text before person keeps any view.

func isSame*(a, b: View): bool = (a.work, a.turn, a.faults) == (b.work, b.turn, b.faults)
  ## Tell whether both views show same thing, whatever their identifiers are.


func toText*(view: View): string =
  ## Write view as its node.
  let faults = view.faults.mapIt(toLowerAscii($it))
  "(" & (@[NODE, $view.id, toLowerAscii($view.work), view.turn.toText] & faults).join(" ") & ")"



#[ Reading ]#

func roots(spans: seq[Span]): seq[int] =
  ## Find each list of views, save one that stands inside other one, as `roots` of tailor does.
  for list in spans.findLists(ROOT):
    if result.len == 0 or spans[list].first >= spans[result[^1]].stop: result.add list


func nodes(spans: seq[Span]): seq[int] =
  ## List nodes of each list of views, and those that node without end swallowed.
  ##   One loop goes over all, since routine that calls itself fails on some thousand open lists.
  for list in spans.roots:
    for node in list + 1 .. spans.high:
      if spans[node].first >= spans[list].stop: break
      if spans[node].is_list: result.add node


func isFlat(spans: seq[Span], node: int): bool = not spans[node].children.anyIt(spans[it].is_list)
  ## Tell whether node holds no other one, so that nothing else goes with it.


func identifier(spans: seq[Span], node: int): Option[TypeId[View]] =
  ## Read identifier of node, though rest of it can be broken.
  let given = spans.words(node)
  if given.len > 1 and given[0].word == NODE and spans.isFlat(node):
    result = given[1].word.toTypeId(View)


func readView(spans: seq[Span], node: int): Result[View] =
  ## Read node as view, or say what is wrong with it.
  template refuse(message: Message) =
    ## Give reason in place of view.
    result.problem = message.toWords
    return
  let given = spans.words(node)
  if given.len == 0 or given[0].word != NODE or not spans.isFlat(node): refuse Message.LineViewNode
  var view: View

  # Take identifier, picture and turn, which each view has, in their order.
  let id = spans.identifier(node)
  if id.isNone: refuse Message.LineViewIdentifier
  view.id = id.get
  let work = (WorkDrawn.low..WorkDrawn.high).toSeq.filterIt(
    given.len > 2 and toLowerAscii($it) == given[2].word)
  if work.len == 0: refuse Message.LineViewPicture
  view.work = work[0]
  let turn = (if given.len > 3: given[3].word.toAmount else: none(float))
  if turn.isNone or turn.get notin 0.0..1.0: refuse Message.LineViewTurn
  view.turn = turn.get

  # Take each fault by name that option of terminal gives it too.
  for each in given[4..^1]:
    let fault = Fault.toSeq.filterIt(toLowerAscii($it) == each.word)
    if fault.len == 0: refuse Message.LineViewFault
    view.faults.incl fault[0]
  result.value = some(view)


func readNodes(spans: seq[Span]): tuple[views: seq[View], broken: seq[Broken]] =
  ## Read each view, and find each other node; second view of one identifier is broken too.
  var seen: HashSet[string]
  for node in spans.nodes:
    let read = spans.readView(node)
    if read.value.isNone: result.broken.add Broken(node: node, words: read.problem)
    elif seen.containsOrIncl($read.value.get.id):
      result.broken.add Broken(node: node, words: Message.LineViewTwin.toWords)
    else: result.views.add read.value.get


func loose(text: string, spans: seq[Span]): seq[Broken] =
  ## Find what stands in no node of list: bare word inside it, and whatever stands outside it.
  ##   So view that person pasted past last bracket is not lost in silence.
  ##   Text without list is foreign, so nothing of it is named.
  ##   Original: `readActions` of tailor, which takes lists of actions alone (Article II.9).
  let roots = spans.roots
  if roots.len == 0: return
  var held = newSeq[bool](spans.len)  # By span: whether other one or list of views holds it.
  for span in spans:
    for child in span.children: held[child] = true
  for list in roots:
    held[list] = true
    for at, child in spans[list].children:
      let is_edition = at == 1 and not spans[child].is_literal and
        spans[child].word.allCharsInSet(Digits)
      if at == 0 or is_edition or spans[child].is_list: continue
      result.add Broken(node: child, words: spoken.Message.WordBare.words)
  for at, span in spans:
    if held[at] or span.is_open or text[span.first..<span.stop] == VERSION: continue
    result.add Broken(node: at, words: spoken.nodeOutside(ROOT))


func readViews*(text: string): tuple[views: seq[View], problems: seq[Problem], is_foreign: bool] =
  ## Read each view of text, and say what is wrong with each other part of it.
  ##   Text without list of views is foreign, as text of other program or picture is.
  ##   Problems come in order of their lines, as tailor gives those of settings.
  ##     Same one stands once for its line, since comment of shell leaves each of its words bare.
  let
    spans = text.readSpans(result.problems)
    read = spans.readNodes
  result.is_foreign = spans.roots.len == 0
  result.views = read.views
  for each in read.broken & text.loose(spans):
    let problem = Problem(line: spans[each.node].line, words: each.words)
    if result.problems.len == 0 or result.problems[^1] != problem: result.problems.add problem
  result.problems = result.problems.inOrder



#[ Writing ]#

func withViews*(text: string, views: openArray[View]): string =
  ## Write each view where text holds its identifier, or add it past last one.
  if text.strip.len == 0: return ROOT.toFile(views.mapIt(it.toText))
  var problems: seq[Problem]
  let
    spans = text.readSpans(problems)
    roots = spans.roots

  # Find first node of each identifier, broken one too, so that mended view takes its place.
  var node_by_id: Table[string, int]
  for node in spans.nodes:
    let id = spans.identifier(node)
    if id.isSome: discard node_by_id.hasKeyOrPut($id.get, node)
  var
    written: seq[tuple[span: Span, node: string]]
    added: seq[string]
  for view in views:
    let node = node_by_id.getOrDefault($view.id, -1)
    if node < 0: added.add view.toText
    elif spans.readView(node).value != some(view): written.add (spans[node], view.toText)

  # Write past last view, before bracket that closes list or comment that nobody closed.
  let
    is_cut = problems.anyIt(it.words == spoken.Message.CommentOpen.words)
    stop_whole = (if is_cut: text.rfind('#') else: text.len)
    is_list = roots.len > 0
    stop = (if is_list and not spans[roots[^1]].is_open: spans[roots[^1]].stop - 1 else: stop_whole)
  var at = 0
  for (span, node) in written.sortedByIt(it.span.first):
    result.add text[at..<span.first] & node
    at = span.stop
  result.add text[at..<stop]

  # Give each view line of its own, since literal before it can lack its end.
  let is_lined = stop == 0 or text[stop-1] == '\n'
  if added.len > 0 and is_list:
    for node in added: result.add (if is_lined: "  " & node & "\n" else: "\n  " & node)
  elif added.len > 0:
    result.add (if is_lined: "" else: "\n") & ROOT.toFile(added).split('\n', 1)[1]
  result.add text[stop..^1]


func withView*(text: string, view: View): string = text.withViews([view])
  ## Write one view into text.


func without(text: string, spans: seq[Span]): string =
  ## Take nodes out of text, each with space before it, and with its line where it stood alone.
  result = text
  for span in spans.sortedByIt(-it.first):
    var first = span.first
    while first > 0 and result[first-1] in {' ', '\t'}: dec first
    let is_last = span.stop == result.len or result[span.stop] in {'\r', '\n', ')'}
    if is_last and first > 0 and result[first-1] == '\n': dec first
    result = result[0..<first] & result[span.stop..^1]


func withoutViews*(text: string, ids: openArray[TypeId[View]]): string =
  ## Take each node of those identifiers out of text, since twin would take place of first one.
  var problems: seq[Problem]
  let
    spans = text.readSpans(problems)
    gone = ids.mapIt($it).toHashSet
  text.without(spans.nodes.filterIt(
    spans.identifier(it).isSome and $spans.identifier(it).get in gone).mapIt(spans[it]))


func withoutBroken*(text: string): string =
  ## Take each node out of text that is no view, save one that holds other nodes.
  ##   What stands in no node goes too, since page names it, and person has no other way to it.
  var problems: seq[Problem]
  let
    spans = text.readSpans(problems)
    broken = spans.readNodes.broken.filterIt(spans.isFlat(it.node)) & text.loose(spans)
  text.without(broken.mapIt(spans[it.node]))


func withoutChange*(text, before, after: string): string =
  ## Take change from one text to next one out of text that came of it.
  ##   Views that came or went past that change, as in other tab, stay as they are.
  let
    (now, then) = (text.readViews.views, after.readViews.views)
    shown_then = then.mapIt(it.toText).toHashSet
    ids_now = now.mapIt($it.id).toHashSet
  if now == then: before
  else:
    before.withViews(now.filterIt(it.toText notin shown_then)).withoutViews(
      then.filterIt($it.id notin ids_now).mapIt(it.id))

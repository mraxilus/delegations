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
##   View that nobody can read loses itself alone, and stays in text as person left it.
##   View comes and goes in place, so each other byte stays, comments of person among them.
##   Cost: text holds no words of person for view, so page names each by its place and its picture.

{.experimental: "strictFuncs".}

import std/[options, sequtils, strutils]

import bouncer
import pkg/tailor/[amounts, files, texts]
from pkg/tailor/words as spoken import words

import ../src/works except Span
import ./[shown, shown_tailor]


type View* {.typeid: "view".} = object  ## Define view that person keeps.
  id*: TypeId[View]
  work*: WorkDrawn
  turn*: float  ## Hold place of slider, in whole turns.
  faults*: Faults

const  #  Name nodes of text.
  ROOT = "views"  ## Open list of file.
  NODE = "view"

func isSame*(a, b: View): bool = (a.work, a.turn, a.faults) == (b.work, b.turn, b.faults)
  ## Tell whether both views show same thing, whatever their identifiers are.


func toText*(view: View): string =
  ## Write view as its node.
  let faults = view.faults.mapIt(toLowerAscii($it))
  "(" & (@[NODE, $view.id, toLowerAscii($view.work), view.turn.toText] & faults).join(" ") & ")"



#[ Reading ]#

func readView(spans: seq[Span], node: int): Result[View] =
  ## Read node as view, or say what is wrong with it.
  template refuse(message: Message) =
    ## Give reason in place of view.
    result.problem = message.toWords
    return
  let given = spans.words(node)
  if given.len == 0 or given[0].word != NODE or given.anyIt(it.is_list): refuse Message.LineViewNode
  var view: View

  # Take identifier, picture and turn, which each view has, in their order.
  let id = (if given.len > 1: given[1].word.toTypeId(View) else: none(TypeId[View]))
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


func nodes(spans: seq[Span], list: int): seq[int] =
  ## List nodes of list, and those that node without end swallowed.
  for node in spans[list].children:
    if spans[node].is_list: result.add @[node] & spans.nodes(node)


func readViews*(text: string): tuple[views: seq[View], problems: seq[Problem], is_foreign: bool] =
  ## Read each view of text, and say what is wrong with each other node.
  ##   Text without list of views is foreign, as text of other program or picture is.
  let
    spans = text.readSpans(result.problems)
    lists = spans.findLists(ROOT)
  result.is_foreign = lists.len == 0
  for list in lists:
    for node in spans.nodes(list):
      let
        read = spans.readView(node)
        is_twin = read.value.isSome and result.views.anyIt(it.id == read.value.get.id)
      if read.value.isSome and not is_twin: result.views.add read.value.get
      else: result.problems.add Problem(
        line: text.line(spans[node].first),
        words: if is_twin: Message.LineViewTwin.toWords else: read.problem,
      )



#[ Writing ]#

func place(text: string, id: TypeId[View]): Option[Span] =
  ## Find node of view in text.
  var problems: seq[Problem]
  let spans = text.readSpans(problems)
  for list in spans.findLists(ROOT):
    for node in spans.nodes(list):
      let view = spans.readView(node).value
      if view.isSome and view.get.id == id: return some(spans[node])


func withView*(text: string, view: View): string =
  ## Write view where text holds it, or add it past last one.
  let held = text.place(view.id)
  if held.isSome: return text[0..<held.get.first] & view.toText & text[held.get.stop..^1]
  if text.strip.len == 0: return ROOT.toFile([view.toText])

  # End before comment that nobody closed, since reader stops there.
  var problems: seq[Problem]
  let
    spans = text.readSpans(problems)
    lists = spans.findLists(ROOT)
    is_cut = problems.anyIt(it.words == spoken.Message.CommentOpen.words)
    stop_whole = (if is_cut: text.rfind('#') else: text.len)

  # Add view on line of its own, before bracket that closes list, since literal can lack its end.
  let
    is_list = lists.len > 0
    stop = (if is_list and not spans[lists[^1]].is_open: spans[lists[^1]].stop - 1 else: stop_whole)
    node = (if is_list: view.toText else: "(" & ROOT & " 1 " & view.toText & ")")
    is_lined = stop > 0 and text[stop-1] == '\n'
  text[0..<stop] & (if is_lined: "  " & node & "\n" else: "\n  " & node) & text[stop..^1]


func withoutView*(text: string, id: TypeId[View]): string =
  ## Take view out of text, and each later one of same identifier, which would take its place.
  result = text
  while true:
    let held = result.place(id)
    if held.isNone: return

    # Take space before it too, and its line where it stood there alone.
    let stop = held.get.stop
    var first = held.get.first
    while first > 0 and result[first-1] in {' ', '\t'}: dec first
    let is_last = stop == result.len or result[stop] in {'\r', '\n', ')'}
    if is_last and first > 0 and result[first-1] == '\n': dec first
    result = result[0..<first] & result[stop..^1]

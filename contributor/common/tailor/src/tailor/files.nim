## Read acts of any program out of its file, and out of line in brackets.
##   File is one list of program, as `(desk 1 (move clock 45))`, and each node in it is one act.
##     So line that person types and node of file have one form, and one reader.
##   Program runs acts itself, since it alone knows from what state its file starts.
##   Act that makes thing can name it first, as `(draw line2 22 88)`, so that names outlive reload.
##     Cost: order of acts can count, so program writes them in order that gives its state back.
##   Key is node that holds act, as `(key "Alt+T" (theme flip))`, so person binds any act there.
##   One act changes in place, and each other byte stays, comments of person among them.
##   Broken node loses itself alone: list that nobody closed gives up nodes that it swallowed.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ./[parts, texts, words]


type  #  Define act as text gives it.
  Told*[A] = object  ## Define act with its parts, and where text holds it.
    act*: A
    name*: Option[string]  ## Name thing that act makes.
    parts*: seq[Part]
    line*: int

  Key*[A] = object  ## Define key that calls act.
    chord*: string  ## Name key and those held with it, as `Alt+T`.
    act*: A
    parts*: seq[Part]


const  #  Name nodes that are no act of program.
  NODE_KEY = "key"  ## Open node that binds key.
  EDITION = 1  ## Hold number of form that this module writes; it rises once older reader fails.


func toText*[A](key: Key[A]): string =
  ## Write key with its act, as file holds it.
  "(" & NODE_KEY & " " & key.chord.toLiteral & " " & toText($key.act, key.parts) & ")"


func readAct*[A](text: string, spans: seq[Span], node: int): Result[Told[A]] =
  ## Read list as act with its parts, or say what is wrong with it.
  mixin needs
  template refuse(message: Words) =
    ## Give reason in place of act.
    result.problem = message
    return
  let given = spans.words(node)
  if given.len == 0: refuse Message.NodeEmpty.words
  if given.anyIt(it.is_list): refuse Message.NodeNested.words

  # Find act by its name.
  var told = Told[A](line: text.line(spans[node].first))
  let acts = A.toSeq.filterIt($it == given[0].word)
  if acts.len == 0: refuse given[0].word.actUnknown
  told.act = acts[0]
  let needs = told.act.needs

  # Take name of thing that act makes, which stands before its parts.
  var rest = given[1..^1]
  let is_named = needs.is_making and rest.len > 0 and not rest[0].is_literal and
      rest[0].word.len > 0 and rest[0].word[0] in Letters
  if is_named:
    told.name = some(rest[0].word)
    rest.delete 0

  # Read each part by its slot; stroke takes all places that are left.
  for i, slot in needs.slots:
    if slot.kind == Kind.Stroke:
      var part = initStroke(@[])
      for word in rest[min(i, rest.len) .. ^1]:
        let read = slot.toPart(word)
        if read.value.isNone: refuse read.problem
        part.stroke.add read.value.get.place
      told.parts.add part
      return Result[Told[A]](value: some(told))
    if i >= rest.len: break
    let read = slot.toPart(rest[i])
    if read.value.isNone: refuse read.problem
    told.parts.add read.value.get
  if rest.len != needs.slots.len: refuse partsUnfit(needs.slots.len, rest.len)
  Result[Told[A]](value: some(told))


func isFlat(spans: seq[Span], node: int): bool =
  ## Tell whether list holds no list.
  not spans.words(node).anyIt(it.is_list)


func isKey(spans: seq[Span], node: int): bool =
  ## Tell whether list binds key.
  let given = spans.words(node)
  given.len > 0 and not given[0].is_literal and given[0].word == NODE_KEY


func nodes(spans: seq[Span], list: int): seq[int] =
  ## List nodes of file, and those that broken node swallowed, in order of text.
  for node in spans[list].children:
    if not spans[node].is_list: continue
    result.add node
    if not spans.isFlat(node) and not spans.isKey(node): result.add spans.nodes(node)


func readKey[A](text: string, spans: seq[Span], node: int): Result[Key[A]] =
  ## Read list as key with its act.
  let given = spans[node].children
  if given.len != 3 or not spans[given[1]].is_literal or not spans[given[2]].is_list:
    result.problem = Message.KeyUnfit.words
    return
  let read = readAct[A](text, spans, given[2])
  if read.value.isNone: result.problem = read.problem
  else:
    let told = read.value.get
    result.value = some(Key[A](chord: spans[given[1]].word, act: told.act, parts: told.parts))


func readActs*[A](
  text, root: string
): tuple[acts: seq[Told[A]], keys: seq[Key[A]], problems: seq[Problem]] =
  ## Read each act and key of file whose list opens with root; broken node loses itself alone.
  let
    spans = text.readSpans(result.problems)
    roots = spans.findLists(root)
  template report(node: int, said: Words) =
    ## Name problem at line of its node.
    result.problems.add Problem(line: text.line(spans[node].first), words: said)
  if roots.len == 0:
    result.problems.add Problem(line: 1, words: root.rootMissing)
    return

  # Say where newer program wrote file, since it can hold acts that this one lacks.
  let given = spans.words(roots[0])
  if given.len > 1 and given[1].word.len in 1..6 and given[1].word.allCharsInSet(Digits) and
      given[1].word.parseInt > EDITION: report(roots[0], Message.EditionNewer.words)

  # Read each list there; first act of key counts.
  for node in spans.nodes(roots[0]):
    if spans.isKey(node):
      let read = readKey[A](text, spans, node)
      if read.value.isNone: report(node, read.problem)
      elif result.keys.anyIt(it.chord == read.value.get.chord):
        report(node, read.value.get.chord.keyTwice)
      else: result.keys.add read.value.get
      continue
    let read = readAct[A](text, spans, node)
    if read.value.isSome: result.acts.add read.value.get else: report(node, read.problem)


func withAct*(text, root, act: string, parts: openArray[Part]): string =
  ## Write parts of act where file holds it last, or add act where file lacks it.
  ##   Every other byte stays; text without list of program stays whole.
  var problems: seq[Problem]
  let
    spans = text.readSpans(problems)
    roots = spans.findLists(root)
    written = parts.mapIt(it.toText).join(" ")
  if roots.len == 0: return text

  # Rewrite last one that reads as act, since later node counts over earlier one.
  let held = spans.nodes(roots[0]).filterIt(
    spans.isFlat(it) and spans[it].children.len > 0 and
        spans[spans[it].children[0]].word == act)
  if held.len > 0:
    let given = spans.words(held[^1])
    if given.len == 1: return text[0 ..< given[0].stop] & " " & written & text[given[0].stop .. ^1]
    return text[0 ..< given[1].first] & written & text[given[^1].stop .. ^1]

  # Add it past last node that is whole, since nobody knows where broken one ends.
  var at = spans[roots[0]].first + 1
  for node in spans.words(roots[0]):
    if not node.is_open: at = node.stop
  text[0 ..< at] & "\n  (" & act & " " & written & ")" & text[at .. ^1]


func toFile*(root: string, lines: openArray[string]): string =
  ## Write file of program out of its acts, each on its line.
  VERSION & "\n(" & root & " " & $EDITION & "\n" & lines.mapIt("  " & it & "\n").join & ")\n"

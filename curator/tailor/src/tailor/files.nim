## Read acts of any program out of its file, and out of line in brackets.
##   File is one list of program, as `(desk 1 (move clock 45))`, and each node in it is one act.
##     So line that person types and node of file have one form, and one reader.
##   Program runs acts itself, since it alone knows from what state its file starts.
##   Act that makes thing can name it first, as `(draw line2 22 88)`, so that names outlive reload.
##     Cost: order of acts can count, so program writes them in order that gives its state back.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ./[parts, texts]


type  #  Define act as text gives it.
  Told*[A] = object  ## Define act with its parts, and where text holds it.
    act*: A
    name*: Option[string]  ## Name thing that act makes.
    parts*: seq[Part]
    node*: int  ## Hold index of its list, for program that writes there.
    line*: int


func readAct*[A](text: string, spans: seq[Span], node: int): Result[Told[A]] =
  ## Read list as act with its parts, or say what is wrong with it.
  mixin needs
  template refuse(message: string) =
    ## Give reason in place of act.
    result.problem = message
    return
  let words = spans.words(node)
  if words.len == 0: refuse "This node is empty."
  if words.anyIt(it.is_list): refuse "An act takes no list."

  # Find act by its name.
  var told = Told[A](node: node, line: text.line(spans[node].first))
  let acts = A.toSeq.filterIt($it == words[0].word)
  if acts.len == 0: refuse "No act is called `" & words[0].word & "`."
  told.act = acts[0]
  let needs = told.act.needs

  # Take name of thing that act makes, which stands before its parts.
  var rest = words[1..^1]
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
  if rest.len != needs.slots.len:
    refuse "`" & words[0].word & "` takes " & $needs.slots.len & " parts; got " & $rest.len & "."
  Result[Told[A]](value: some(told))


func readActs*[A](text, root: string): tuple[acts: seq[Told[A]], problems: seq[Problem]] =
  ## Read each act of file whose list opens with root; broken node loses itself alone.
  let
    spans = text.readSpans(result.problems)
    roots = spans.findLists(root)
  if roots.len == 0:
    result.problems.add Problem(line: 1, text: "No `(" & root & " ...)` stands here.")
    return

  # Read each list there, and pass edition of file by.
  for node in spans[roots[0]].children:
    if not spans[node].is_list: continue
    let read = readAct[A](text, spans, node)
    if read.value.isSome: result.acts.add read.value.get
    else:
      let line = text.line(spans[node].first)
      result.problems.add Problem(line: line, text: read.problem)


func toFile*(root: string, lines: openArray[string]): string =
  ## Write file of program out of its acts, each on its line.
  VERSION & "\n(" & root & " 1\n" & lines.mapIt("  " & it & "\n").join & ")\n"

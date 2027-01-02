## Read actions of any program out of its file, and out of line in brackets.
##   File is one list of program, as `(desk 1 (move clock 45))`, and each node in it is one action.
##     So line that person types and node of file have one form, and one reader.
##   Program runs actions itself, since it alone knows from what state its file starts.
##   Action that makes thing can name it first, as `(draw line2 22 88)`, so names outlive reload.
##     Cost: order of actions can count, so program writes them in order that gives its state back.
##   Key is node that holds action, as `(key "Alt+T" (theme flip))`, so person binds any action.
##     Key can hold signal too, as `(key "F2" (next))`, so person who has few keys picks each one.
##     Cost: action of program hides signal of same name.
##   One action changes in place, and each other byte stays, comments of person among them.
##   Broken node loses itself alone: list that nobody closed gives up nodes that it swallowed.
##     Cost: key that nobody closed and that lacks its action takes next node for it.
##   Text that lost list of program gets new one at its end, so no change is ever lost.
##     Reader takes each such list, and later node counts, also once person mends first one.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, sets, strutils]

import ./[chords, parameters, texts, words]


type  #  Define action as text gives it.
  VersionKeys* = range[0..999_999_999]
    ## Define version of program, which rises where it brings key; 0 comes before first one.
    ##   Bound fits number of each platform, and time in days as `20270102`.

  Told*[A] = object  ## Define action with its parameters, and where text holds it.
    action*: A
    name*: Option[string]  ## Name thing that action makes.
    parameters*: seq[Parameter]
    line*: int

  Signal* {.pure.} = enum
    ## Define signals that take nothing (`dialogues.nim`), by their names in line and key.
    Undo = "undo"
    Redo = "redo"
    Take = "take"
    Next = "next"
    Previous = "previous"
    Finish = "finish"
    Leave = "leave"

  Key*[A] = object
    ## Define key that calls action, or makes signal where it names none.
    ##   `initKey` builds one that holds one of them; key with neither does nothing.
    chord*: string  ## Name key and those held with it, as `Alt+T`.
    action*: Option[A]
    parameters*: seq[Parameter]
    signal*: Option[Signal]
    line*: int  ## Hold line where file holds it; 0 where code built it.
    since*: VersionKeys
      ## Hold version of program that brought it as first key; 0 where it stood before.

  Stray* = object  ## Define node of text that counts for nothing.
    node*: int  ## Give place of its span, which holds its bytes and its line.
    words*: Words  ## Say why.


const  #  Name nodes that are no action of program.
  NODE_KEY = "key"  ## Open node that binds key.
  NODE_VERSION = "version"  ## Open node that names version of program whose keys text had.
  EDITION = 1  ## Hold number of form that this module writes; it rises once older reader fails.
  WORD_BARE = Message.WordBare.words  ## Say that word stands in no node.


func initKey*[A](
  chord: string, action: A, parameters: openArray[Parameter], since: VersionKeys = 0
): Key[A] =
  ## Build key that calls action.
  Key[A](chord: chord, action: some(action), parameters: parameters.toSeq, since: since)


func initKey*[A](chord: string, signal: Signal, since: VersionKeys = 0): Key[A] =
  ## Build key that makes signal.
  Key[A](chord: chord, signal: some(signal), since: since)


func toLine*[A](key: Key[A]): string =
  ## Write what key calls as line in brackets, so page says it to dialogue.
  if key.action.isSome: toText($key.action.get, key.parameters)
  elif key.signal.isSome: "(" & $key.signal.get & ")"
  else: ""


func keyPressed*[A](keys: openArray[Key[A]], press: Press): Option[Key[A]] =
  ## Find key that person pressed, by first of its names that keys hold (`names`).
  for name in press.names:
    for k in 0..<keys.len:  # Index, since loop over keys copies each one in page.
      if keys[k].chord == name: return some(keys[k])


func toText*[A](key: Key[A]): string =
  ## Write key with what it calls, as file holds it.
  "(" & NODE_KEY & " " & key.chord.toLiteral & " " & key.toLine & ")"


func readAction*[A](spans: seq[Span], node: int): Result[Told[A]] =
  ## Read list as action with its parameters, or say what is wrong with it.
  ##   Build stops where writer and this reader would take name of action for something else.
  mixin needs
  static:
    for action in A:
      doAssert ($action).toWord == $action,
        "Name of action should be one plain word, as line and file hold it; got `" & $action & "`."
      doAssert $action != NODE_KEY,
        "Name of action should leave `" & NODE_KEY & "` to node of key; got `" & $action & "`."
  template refuse(message: Words) =
    ## Give reason in place of action.
    result.problem = message
    return
  let given = spans.words(node)
  if given.len == 0: refuse Message.NodeEmpty.words
  if given.anyIt(it.is_list): refuse Message.NodeNested.words

  # Find action by its name.
  var told = Told[A](line: spans[node].line)
  let actions = A.toSeq.filterIt($it == given[0].word)
  if actions.len == 0: refuse given[0].word.actionUnknown
  told.action = actions[0]
  let needs = told.action.needs

  # Take name of thing that action makes, which stands before its parameters.
  #   Name in marks is told from first parameter by kind, or by count where both take marks.
  var rest = given[1..^1]
  let
    is_marked = needs.slots.len > 0 and needs.slots[0].kind in {Kind.Text, Kind.Thing}
    is_named = needs.is_making and rest.len > 0 and (
      if rest[0].is_literal: not is_marked or rest.len > needs.slots.len
      else: rest[0].word.len > 0 and rest[0].word[0] in Letters)
  if is_named:
    told.name = some(rest[0].word)
    rest.delete 0

  # Read each parameter by its slot; stroke takes all places that are left.
  for i, slot in needs.slots:
    if slot.kind == Kind.Stroke:
      var parameter = initStroke(@[])
      for word in rest[min(i, rest.len) .. ^1]:
        let read = slot.toParameter(word)
        if read.value.isNone: refuse read.problem
        parameter.stroke.add read.value.get.place
      told.parameters.add parameter
      return Result[Told[A]](value: some(told))
    if i >= rest.len: break
    let read = slot.toParameter(rest[i])
    if read.value.isNone: refuse read.problem
    told.parameters.add read.value.get
  if rest.len != needs.slots.len: refuse parametersUnfit(needs.slots.len, rest.len)
  Result[Told[A]](value: some(told))


func toSignal*[A](spans: seq[Span], node: int, action: typedesc[A]): Option[Signal] =
  ## Read list as signal, where it holds one name and program has no action of that name.
  let given = spans.words(node)
  if given.len != 1 or given[0].is_list or given[0].is_literal or
      A.toSeq.anyIt($it == given[0].word): return
  for signal in Signal:
    if $signal == given[0].word: return some(signal)


func isFlat(spans: seq[Span], node: int): bool =
  ## Tell whether list holds no list.
  not spans.words(node).anyIt(it.is_list)


func isKey(spans: seq[Span], node: int): bool =
  ## Tell whether list binds key.
  let given = spans[node].children
  given.len > 0 and not spans[given[0]].is_literal and spans[given[0]].word == NODE_KEY


func isVersion(spans: seq[Span], node: int): bool =
  ## Tell whether list names version, also by word in marks, since `withAction` writes there too.
  let given = spans[node].children
  given.len > 0 and spans[given[0]].word == NODE_VERSION


func nodes(spans: seq[Span], list: int): seq[int] =
  ## List each node of list, and those that broken node swallowed, in order of text.
  ##   Action of key is no node of file, but what it or its key swallowed is.
  ##   One loop goes over all, since routine that calls itself fails on some thousand open lists.
  var action_key = -1  # Action of last key, which stands before each node past it.
  for node in list + 1 .. spans.high:
    if spans[node].first >= spans[list].stop: break
    if not spans[node].is_list or node == action_key: continue
    result.add node
    let given = spans[node].children
    if given.len > 2 and spans.isKey(node) and not spans[given[1]].is_list and
        spans[given[2]].is_list: action_key = given[2]


func roots*(spans: seq[Span], root: string): seq[int] =
  ## Find each list of program, save one that stands inside other one.
  for list in spans.findLists(root):
    if result.len == 0 or spans[list].first >= spans[result[^1]].stop: result.add list


func nodes*(spans: seq[Span], root: string): seq[int] =
  ## List nodes of each list of program, and those that broken node swallowed, in order of text.
  ##   Action inside `(key ...)` goes with its key, so it is no node here.
  for list in spans.roots(root): result.add spans.nodes(list)


func edition(spans: seq[Span], list: int): Option[int] =
  ## Give node that holds number of form of list, which stands right past its name.
  let given = spans[list].children
  if given.len > 1 and not spans[given[1]].is_list and not spans[given[1]].is_literal and
      spans[given[1]].word.allCharsInSet(Digits): result = some(given[1])


func isOpening(spans: seq[Span], node: int): bool =
  ## Tell whether node is one that opens NIF file, wherever it stands.
  let given = spans[node].children
  given.len == 1 and not spans[given[0]].is_literal and spans[given[0]].word == VERSION[1..^2]


func strays(spans: seq[Span], roots: seq[int], root: string): seq[Stray] =
  ## Find what counts for nothing beside lists of program that caller found.

  # Mark what counts, or goes with node that holds it; node around list of program goes with none.
  #   Node comes before each one in it, so one walk goes past lists and nodes together.
  var
    is_held = newSeq[bool](spans.len)
    next = 0  # Place among lists of program of first one past node.
  for node, span in spans:
    while next < roots.len and roots[next] <= node: inc next
    let is_around = not span.is_open and next < roots.len and
      spans[roots[next]].first < span.stop
    for child in span.children: is_held[child] = not is_around
    if is_around: is_held[node] = true

  # Name each bare word, past name of list and its edition.
  for list in roots:
    is_held[list] = true
    let edition = spans.edition(list)
    for i, child in spans[list].children:
      if i > 0 and not spans[child].is_list and edition != some(child):
        result.add Stray(node: child, words: WORD_BARE)

  # Name what is left; all share one reason, built once first of them stands.
  var outside: Words
  for node, span in spans:
    if is_held[node] or span.is_open or spans.isOpening(node): continue
    if outside[Language.English].len == 0: outside = root.nodeOutside
    result.add Stray(node: node, words: outside)


func strays*(spans: seq[Span], root: string): seq[Stray] =
  ## Find what counts for nothing: word that stands bare in list of program, and whatever stands
  ##     outside each list, save node that opens NIF file.
  ##   Bare words come first, then what stands outside, and each of both in order of text.
  ##   Program that reads its nodes itself calls it, as one whose node holds several values.
  ##   Program can take each one out of text, and no list of it goes too.
  ##     So node around such list is none, and what stands beside that list in it is.
  ##   Text without list of program is file of other one, so nothing of it is named.
  ##   List without end has its own problem, so neither it nor what stands right in it is stray.
  let roots = spans.roots(root)
  if roots.len > 0: result = spans.strays(roots, root)


func readKey[A](spans: seq[Span], node: int): Result[Key[A]] =
  ## Read list as key with action or signal that it calls.
  let given = spans[node].children
  if given.len != 3 or not spans[given[1]].is_literal or not spans[given[2]].is_list:
    result.problem = Message.KeyUnfit.words
    return
  let
    chord = spans[given[1]].word
    signal = spans.toSignal(given[2], A)
    read = readAction[A](spans, given[2])
  if signal.isSome: result.value = some(initKey[A](chord, signal.get))
  elif read.value.isNone: result.problem = read.problem
  else: result.value = some(initKey(chord, read.value.get.action, read.value.get.parameters))
  if result.value.isSome: result.value.get.line = spans[node].line


func version(spans: seq[Span], node: int): Option[VersionKeys] =
  ## Read version out of its node; none where that holds no whole number in its bounds.
  let given = spans.words(node)
  if given.len != 2 or given[1].is_list or given[1].is_literal: return
  let digits = given[1].word
  if digits.len <= ($VersionKeys.high).len and digits.allCharsInSet(Digits):
    result = some(VersionKeys(digits.parseInt))


func isNewer(edition: string): bool =
  ## Tell whether digits name later edition than this one, however many they are.
  let digits = edition.strip(trailing = false, chars = {'0'})
  digits.len > ($EDITION).len or (digits.len == ($EDITION).len and digits > $EDITION)


func readActions*[A](text, root: string): tuple[
  actions: seq[Told[A]], keys: seq[Key[A]], broken: seq[A], problems: seq[Problem]
] =
  ## Read each action and key of file whose list opens with root; broken node loses itself alone.
  ##   Node that names action and gives it no whole parameters is listed as broken, for program that
  ##       waits.
  ##   Whatever counts for nothing is named, so that no line of person is lost in silence.
  let
    spans = text.readSpans(result.problems)
    roots = spans.roots(root)
  template report(node: int, said: Words) =
    ## Name problem at line of its node.
    result.problems.add Problem(line: spans[node].line, words: said)
  if roots.len == 0:
    result.problems.insert Problem(line: 1, words: root.rootMissing)  # First line, so first one.
    result.problems.sortByLine
    return

  # Say where newer program wrote file, since it can hold actions that this one lacks.
  for list in roots:
    let edition = spans.edition(list)
    if edition.isSome and spans[edition.get].word.isNewer:
      report(list, Message.EditionNewer.words)

  # Name what counts for nothing once for each line, since comment of shell leaves each of its
  #     words so.
  for stray in spans.strays(roots, root):
    let is_named = result.problems.len > 0 and result.problems[^1].words == stray.words and
      result.problems[^1].line == spans[stray.node].line
    if not is_named: report(stray.node, stray.words)

  # Read each list there; first action of key counts.
  #   Version is no action, save where program has one of that name, which then hides it.
  const is_hidden = A.toSeq.anyIt($it == NODE_VERSION)
  var chords: HashSet[string]
  for node in spans.nodes(root):
    if not is_hidden and spans.isVersion(node):
      if spans.version(node).isNone: report(node, amountUnfit($VersionKeys.low, $VersionKeys.high))
      continue
    if spans.isKey(node):
      let read = readKey[A](spans, node)
      if read.value.isNone: report(node, read.problem)
      elif chords.containsOrIncl(read.value.get.chord):
        report(node, read.value.get.chord.keyTwice)
      else: result.keys.add read.value.get
      continue
    let read = readAction[A](spans, node)
    if read.value.isSome:
      result.actions.add read.value.get
      continue
    report(node, read.problem)
    for action in A:
      if spans[node].children.len > 0 and spans.words(node)[0].word == $action:
        result.broken.add action
  result.problems.sortByLine


func toFile*(root: string, lines: openArray[string]): string =
  ## Write file of program out of its actions, each on its line.
  VERSION & "\n(" & root & " " & $EDITION & "\n" & lines.mapIt("  " & it & "\n").join & ")\n"


func pastComments(text: string, first: int): int =
  ## Give place past each comment that follows on same line, since it speaks of what it follows.
  result = first
  while true:
    var at = result
    while at < text.len and text[at] in {' ', '\t'}: inc at
    let stop = if at < text.len and text[at] == '#': text.find('#', at + 1) else: -1
    if stop < 0: return
    result = stop + 1


func withNodes(text: string, spans: seq[Span], list: int, nodes: openArray[string]): string =
  ## Add nodes past last one of list that is whole, since nobody knows where broken one ends.
  var at = spans[list].first + 1
  for node in spans.words(list):
    if not node.is_open: at = text.pastComments(node.stop)
  text[0 ..< at] & nodes.mapIt("\n  " & it).join & text[at .. ^1]


func withAction*(text, root, action: string, parameters: openArray[Parameter]): string =
  ## Write parameters of action where file holds it last, or add action where file lacks it.
  ##   Every other byte stays; text without list of program gets one at its end.
  var problems: seq[Problem]
  let
    spans = text.readSpans(problems)
    roots = spans.roots(root)
    written = parameters.mapIt(it.toText).join(" ")

  # Add list, before comment that nobody closed, since reader stops there.
  if roots.len == 0:
    if text.strip.len == 0: return root.toFile([toText(action, parameters)])
    let
      is_open = problems.anyIt(it.words == Message.CommentOpen.words)
      stop = if is_open: text.rfind('#') else: text.len
      gap = if stop == 0 or text[stop-1] == '\n': "" else: "\n"
    return text[0 ..< stop] & gap & root.toFile([toText(action, parameters)]).split('\n', 1)[1] &
        text[stop .. ^1]

  # Rewrite last one that reads as action, since later node counts over earlier one.
  let held = spans.nodes(root).filterIt(
    spans.isFlat(it) and spans[it].children.len > 0 and
        spans[spans[it].children[0]].word == action)
  if held.len > 0:
    let given = spans.words(held[^1])
    if given.len == 1: return text[0 ..< given[0].stop] & " " & written & text[given[0].stop .. ^1]
    let gap = if given[1].first == given[0].stop: " " else: ""  # Name and value can touch.
    return text[0 ..< given[1].first] & gap & written & text[given[^1].stop .. ^1]

  text.withNodes(spans, roots[^1], ["(" & action & " " & written & ")"])


func withKeys*[A](text, root: string, keys: openArray[Key[A]]): string =
  ## Add each first key of program that came after text was written, and name version in text.
  ##   Text names it as `(version 2)`; one that names none is older than each key with `since`.
  ##   Key that person took out stays out, since text names version that brought it.
  ##     Cost: person who takes line of version out gets each later key again.
  ##   Chord that text binds already stays so, and key that wants it is left out for good.
  ##   Text stays as it is where it holds no list of program, or version that nobody can read.
  ##   Program stores what this gives, or calls it at each read of stored text, so page that reads
  ##       that text again keeps its keys; never on text that person is typing.
  static:
    for action in A:
      doAssert $action != NODE_VERSION,
        "Name of action should leave `" & NODE_VERSION & "` to version of text."
  let newest = keys.mapIt(it.since).foldl(max(a, b), VersionKeys.low)
  if newest == 0: return text
  var problems: seq[Problem]
  let
    spans = text.readSpans(problems)
    roots = spans.roots(root)
  if roots.len == 0: return text

  # Find version of text and its chords; highest version counts, so no key comes back.
  var
    version = VersionKeys.low
    chords: HashSet[string]
  for node in spans.nodes(root):
    let given = spans.words(node)
    if spans.isVersion(node):
      let read = spans.version(node)
      if read.isNone: return text
      version = max(version, read.get)
    elif spans.isKey(node) and given.len > 1 and given[1].is_literal: chords.incl given[1].word
  if version >= newest: return text

  # Add keys first, since version then says that they came.
  let later = keys.filterIt(it.since > version and it.chord notin chords)
  text.withNodes(spans, roots[^1], later.mapIt(it.toText)).withAction(
    root, NODE_VERSION, [initAmount(float(newest))])

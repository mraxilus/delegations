## Read NIF as nodes that know where they stand, so that one value changes and no other byte does.
##   Broken node loses itself alone: each other one still counts, and each problem names its line.
##   Comment stands between two `#`, as this repository reads specification of NIF.
##     One that hides list on later line is named, since `# …` to end of line is habit of shell.
##   Reader of `ricysoho` reads same grammar, but refuses comment and sign of number.
##     It also stops at first fault, and gives no place of node, so file of person needs this one.
##     Cost: two readers of one grammar stand in this repository.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[algorithm, options, sequtils, strutils]

import ./words


type  #  Define nodes of text, and what goes wrong with them.
  Span* = object  ## Define place of one node in text.
    first*, stop*: int  ## Hold offsets of its first byte and past its last.
    line*: int  ## Hold line of its first byte, from 1.
    word*: string  ## Hold name, number or literal; empty for list.
    is_list*, is_literal*: bool
    is_open*: bool  ## Tell whether text ends before list does.
    children*: seq[int]  ## Hold indices of its nodes.

  Problem* = object  ## Define one thing in text that nobody could take.
    line*: int
    words*: Words  ## Say it in each language that page shows.

  Result*[T] = object  ## Define value that text gives, or reason why it gives none.
    value*: Option[T]
    problem*: Words  ## Hold reason; empty where value stands.


const  #  Name first line of file, and bytes that literal escapes.
  VERSION* = "(.nif27)"  ## Hold first line of each NIF file.
  MARK_ORDER = "\xEF\xBB\xBF"  ## Hold mark of byte order in UTF-8, which means nothing here.
  ESCAPED = {'\0'..'\31', '(', ')', '[', ']', '{', '}', '~', '\'', '"', '\\', '@'}
    ## List bytes that literal writes as two digits.


func toLiteral*(text: string): string =
  ## Write text as literal of NIF, each control byte as its two digits.
  result = "\""
  for letter in text:
    if letter in ESCAPED: result.add "\\" & toHex(ord(letter), 2)
    else: result.add letter
  result.add "\""


func toWord*(name: string): string =
  ## Write name as word of NIF where it is plain one, else as literal, so that any name reads back.
  ##   So `clock` and `notes/plan.md` stay as person typed them, and "la .alis." takes its marks.
  let is_plain = name.len > 0 and not name.anyIt(it in ESCAPED + {' ', '#'})
  if is_plain: name else: name.toLiteral


func readLiteral(text: string, first: int): tuple[word: string, stop: int, is_closed: bool] =
  ## Read literal from its opening mark up to its closing one, or to end of line.
  var at = first + 1
  while at < text.len and text[at] notin {'"', '\n'}:
    let is_escape = text[at] == '\\' and at + 2 < text.len and text[at + 1] in HexDigits and
        text[at + 2] in HexDigits
    if is_escape:
      result.word.add char(parseHexInt(text[at + 1 .. at + 2]))
      at += 3
    else:
      result.word.add text[at]
      inc at
  result.is_closed = at < text.len and text[at] == '"'
  result.stop = if result.is_closed: at + 1 else: at

  # Give closing brackets back that literal without end swallowed, so its list ends there.
  #   Bracket that opens inside literal keeps one that closes it.
  if not result.is_closed:
    let own = text[first ..< at]
    var count = own.count(')') - own.count('(')
    while result.stop > first + 1 and (text[result.stop-1] in {' ', '\t', '\r'} or
        (text[result.stop-1] == ')' and count > 0)):
      dec result.stop
      count -= ord(text[result.stop] == ')')


func isHiding(text: string, first, stop: int): bool =
  ## Tell whether comment holds line past its first one that opens with list, as setting does.
  ##   Bracket inside prose of comment hides nothing.
  var at = text.find('\n', first, stop)
  while at >= 0:
    while at < stop and text[at] in Whitespace: inc at
    if text[at] == '(': return true
    at = text.find('\n', at, stop)


func sortByLine*(problems: var seq[Problem]) =
  ## Put problems in order of their lines, as person goes through text.
  ##   Those of one line keep their order among themselves.
  ##   Most lists stand so already, and one walk tells it.
  ##     Sorts in place, since page copies each problem that goes through routine and back.
  for i in 1..problems.high:
    if problems[i].line >= problems[i-1].line: continue
    problems.sort(proc (a, b: Problem): int = cmp(a.line, b.line))
    return


func inOrder*(problems: sink seq[Problem]): seq[Problem] =
  ## Give problems in order of their lines.
  result = problems
  result.sortByLine


func readSpans*(text: string, problems: var seq[Problem]): seq[Span] =
  ## Read each node with its place; node past broken byte still counts.
  ##   Its lines are counted on from node to node, so broken file costs one walk as whole one does.
  var
    at = 0
    waiting: seq[int]  # Lists that still wait for their end.
    (at_counted, line) = (0, 1)  # Byte up to which lines are counted, and line there.
  template count() =
    ## Count lines on to byte where reader stands.
    while at_counted < at:
      line += ord(text[at_counted] == '\n')
      inc at_counted
  template report(line_at: int, message: Message) =
    ## Name problem at its line.
    problems.add Problem(line: line_at, words: message.words)
  template add(span: Span) =
    ## Add node, and name it in list that holds it.
    result.add span
    if waiting.len > 0: result[waiting[^1]].children.add result.high

  # Read node after node, past mark of byte order that some editors of Windows write first.
  if text.startsWith(MARK_ORDER): at = MARK_ORDER.len
  while at < text.len:
    count()
    case text[at]
    of Whitespace: inc at
    of '#':
      let stop = text.find('#', at + 1)
      if stop < 0:
        report(line, Message.CommentOpen)
        break
      # Person who writes comments as shell does ends one by mark of next, and hides nodes between.
      if text.isHiding(at, stop): report(line, Message.CommentLong)
      at = stop + 1
    of '(':
      add Span(first: at, stop: at + 1, line: line, is_list: true)
      waiting.add result.high
      inc at
    of ')':
      if waiting.len == 0: report(line, Message.ListClosed)
      else: result[waiting.pop].stop = at + 1
      inc at
    of '"':
      let read = text.readLiteral(at)
      if read.is_closed:
        add Span(first: at, stop: read.stop, line: line, word: read.word, is_literal: true)
      else: report(line, Message.LiteralOpen)
      at = read.stop
    else:
      var stop = at
      while stop < text.len and text[stop] notin Whitespace + {'(', ')', '"', '#'}: inc stop
      doAssert stop > at, "Some branch should take each byte; got `" & text[at] & "`."
      add Span(first: at, stop: stop, line: line, word: text[at ..< stop])
      at = stop

  # Close each list that text left open, and say so.
  for i in waiting:
    report(result[i].line, Message.ListOpen)
    result[i].stop = text.len
    result[i].is_open = true


func words*(spans: seq[Span], node: int): seq[Span] =
  ## Read nodes that list holds.
  for child in spans[node].children: result.add spans[child]


func findLists*(spans: seq[Span], word: string): seq[int] =
  ## Find each list that opens with word.
  for i, span in spans:
    if span.is_list and span.children.len > 0 and spans[span.children[0]].word == word:
      result.add i

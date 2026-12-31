## Print each argument that terminal program refuses, as finding (STYLE.md §3).
##   Finding says where argument stands, what is wrong, which values are right, and what to write.
##   Crier renders it, as it does for each tool of repository, so each tool prints alike.
##     Crier is package (Article II.8), in clone that holds tallier too (`nim.cfg`).
##   Terminal shows block with marker under wrong part, and pipe or log takes one line for each.
##   Command line is no file, so location names it in angle brackets, as line 1.
##     Shell removes quotes before program starts, so that line shows arguments without them.

{.experimental: "strictFuncs".}

import std/[editdistance, options, os, sequtils, strutils, terminal, unicode]

import crier

import ./[
  options as asked,
  settings_terminal,
]


const  #  Name source of findings, and say how near name must be.
  NAME_SOURCE = "command line"  ## Name source of each finding, which is no file.
  LETTERS_WRONG_MAX = 2  ## Bound letters that person mistyped; two that changed places are two.
  LETTERS_NEAR = 2
    ## Count letters of name for each one that person may have mistyped.
    ##   Past half of its letters, word is nearer to other words than to name.
  MARKS_VALUE = {':', '='}  ## Hold marks that part name of option from its value.

type Guess = object  ## Define what person most likely meant, which can be wrong (Article IV.9).
  text: string
  letters_wrong: int  ## Count letters that part it from what person wrote; 0 where that opens it.


func nearest(text: string, names: openArray[string]): Option[Guess] =
  ## Guess name that person meant: one that text opens, or else one that few letters part from it.
  ##   None where each one is far, since wrong guess costs person more than none.
  let small = strutils.toLowerAscii(text)
  if small.len > 0:
    for name in names:
      if name.startsWith(small): return some(Guess(text: name))
  var least = clamp(text.runeLen div LETTERS_NEAR, 1, LETTERS_WRONG_MAX) + 1
  for name in names:
    let letters_wrong = editDistance(small, name)
    if letters_wrong >= least: continue
    least = letters_wrong
    result = some(Guess(text: name, letters_wrong: letters_wrong))


func proposed(argument: string): Option[Guess] =
  ## Guess argument that person meant, with value that they gave where option takes it.
  ##   Word with no dash is value first, as `lace`, and option of that name after.
  let
    bare = argument.strip(trailing = false, chars = {'-'})
    pieces = bare.split(MARKS_VALUE, maxsplit = 1)
  if bare == argument and pieces.len == 1:
    for flag in [Flag.Works, Flag.Fault]:
      result = bare.nearest(flag.names)
      if result.isNone: continue
      result.get.text = flag.spelled(result.get.text)
      return
  result = pieces[0].nearest(Flag.mapIt(OPTIONS[it].name))
  for flag in Flag:
    if result.isNone or result.get.text != OPTIONS[flag].name: continue
    let value = (if pieces.len > 1: pieces[1] else: "")
    result.get.text = (if flag.isTaken(value): flag.spelled(value) else: flag.spelled)
    return


func help(refusal: Refusal, argument: string): string =
  ## Say what to write in place of argument that program refuses.
  case refusal.reason
  of Reason.Argument, Reason.Name:
    let meant = argument.proposed
    if meant.isSome: "write `" & meant.get.text & "`" else: "leave it out"
  of Reason.Value:
    let
      flag = refusal.flag.get
      name = refusal.actual.nearest(flag.names)
    if name.isSome: "write `" & flag.spelled(name.get.text) & "`"
    elif OPTIONS[flag].value.len == 0: "write `" & flag.spelled & "`"
    else: "leave `--" & OPTIONS[flag].name & "` out to " & OPTIONS[flag].absent


func toNotice*(refusal: Refusal, arguments: openArray[string]): Notice =
  ## Give finding of refused argument, whose source line is command line.
  let runes_before = arguments[0..<refusal.argument].mapIt(it.runeLen + 1).foldl(a + b, 0)
  result = Notice(
    source_name: NAME_SOURCE,
    line: 1,
    column: runes_before + refusal.column + 1,
    span: refusal.actual.runeLen,
    actual: some(refusal.actual),
    help: refusal.help(arguments[refusal.argument]),
    source: some(arguments.join(" ")),
  )
  case refusal.reason
  of Reason.Argument:
    result.rule = "works.argument"
    result.summary = "program takes options alone"
  of Reason.Name:
    result.rule = "works.option-name"
    result.summary = "no option has this name"
    result.expected = some(Flag.mapIt("--" & OPTIONS[it].name).join(", "))
  of Reason.Value:
    result.rule = "works.option-value"
    let
      flag = refusal.flag.get
      values = (if flag.values.len > 0: flag.values else: OPTIONS[flag].value)
    result.summary = (if values.len == 0: "option takes no value" else: "option takes other values")
    if values.len > 0: result.expected = some(values)


func toNotice*(unread: Unread, path_settings: string): Notice =
  ## Give finding of line that nobody can read in file of settings.
  let words = unread.words.strip(leading = false, chars = {'.'})
  result = Notice(
    path: path_settings,
    line: unread.line,
    rule: "works.settings",
    summary: toLowerAscii(words[0]) & words[1..^1],
    help: "name file that page saved",
  )
  if unread.line == 0: return
  result.help = "mend it, or save file from page once more"
  result.source = some(unread.source)


func toForm*(layout: Option[Layout]): Option[crier.Form] =
  ## Give form of crier that person forces; none where stream decides.
  if layout.isNone: none(crier.Form)
  elif layout.get == Layout.Line: some(crier.Form.Line)
  else: some(crier.Form.Terminal)


proc write*(file: File, notices: openArray[Notice], layout: Option[Layout]) =
  ## Print findings to file, in form that person forces, or else that file asks for.
  let
    is_terminal = file.isatty
    form = formOutput(is_terminal, layout.toForm)
    is_colored = form == crier.Form.Terminal and
        isColored(is_terminal, getEnv("NO_COLOR"), getEnv("TERM"))
  file.write notices.render(form, is_colored), "\n"
  if form == crier.Form.Terminal: file.write "\n"  # Block ends with blank line, as crier parts two.

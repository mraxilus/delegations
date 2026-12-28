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

import ./options as asked


const  #  Name source of findings, and say how near name must be.
  NAME_SOURCE = "command line"  ## Name source of each finding, which is no file.
  LETTERS_WRONG_MAX = 2  ## Bound letters that person mistyped; two that changed places are two.
  LETTERS_NEAR = 2  ## Count letters of name for each one that person may have mistyped.
  MARKS_VALUE = {':', '='}  ## Hold marks that part name of option from its value.


func nearest(text: string, names: openArray[string]): Option[string] =
  ## Give name that person most likely meant: one that text opens, or else one that few letters
  ##     part from it; none where each one is far.
  let small = strutils.toLowerAscii(text)
  if small.len > 0:
    for name in names:
      if name.startsWith(small): return some(name)
  var least = clamp(text.runeLen div LETTERS_NEAR, 1, LETTERS_WRONG_MAX) + 1
  for name in names:
    let distance = editDistance(small, name)
    if distance < least: (least, result) = (distance, some(name))


func proposed(argument: string): Option[string] =
  ## Give argument that person most likely meant, with value that they gave where option takes it.
  ##   Word with no dash is value first, as `lace`, and option of that name after.
  let
    bare = argument.strip(trailing = false, chars = {'-'})
    pieces = bare.split(MARKS_VALUE, maxsplit = 1)
  if bare == argument and pieces.len == 1:
    for setting in [Setting.Works, Setting.Fault]:
      let value = bare.nearest(setting.names)
      if value.isSome: return some(setting.spelled(value.get))
  let name = pieces[0].nearest(Setting.mapIt(OPTIONS[it].name))
  for setting in Setting:
    if name != some(OPTIONS[setting].name): continue
    let value = (if pieces.len > 1: pieces[1] else: "")
    return some(if setting.isTaken(value): setting.spelled(value) else: setting.spelled)


func help(refusal: Refusal, argument: string): string =
  ## Say what to write in place of argument that program refuses.
  case refusal.reason
  of Reason.Argument, Reason.Name:
    let meant = argument.proposed
    if meant.isSome: "write `" & meant.get & "`" else: "leave it out"
  of Reason.Value:
    let
      setting = refusal.setting.get
      name = refusal.actual.nearest(setting.names)
    if name.isSome: "write `" & setting.spelled(name.get) & "`"
    elif OPTIONS[setting].value.len == 0: "write `" & setting.spelled & "`"
    else: "leave `--" & OPTIONS[setting].name & "` out to " & OPTIONS[setting].absent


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
    result.expected = some(Setting.mapIt("--" & OPTIONS[it].name).join(", "))
  of Reason.Value:
    result.rule = "works.option-value"
    let values = refusal.setting.get.values
    result.summary = (if values.len == 0: "option takes no value" else: "option takes other values")
    if values.len > 0: result.expected = some(values)


func toForm*(layout: Option[Layout]): Option[crier.Form] =
  ## Give form of crier that person forces; none where stream decides.
  if layout.isNone: none(crier.Form)
  elif layout.get == Layout.Line: some(crier.Form.Line)
  else: some(crier.Form.Terminal)


proc write*(
  file: File, refused: openArray[Refusal], arguments: openArray[string], layout: Option[Layout]
) =
  ## Print each refused argument to file, in form that person forces, or else that file asks for.
  let
    is_terminal = file.isatty
    form = formOutput(is_terminal, layout.toForm)
    is_colored = form == crier.Form.Terminal and isColored(is_terminal, getEnv("NO_COLOR"))
  file.write refused.mapIt(it.toNotice(@arguments)).render(form, is_colored), "\n"
  if form == crier.Form.Terminal: file.write "\n"  # Block ends with blank line, as crier parts two.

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
  LETTERS_NEAR = 2  ## Count letters of name for each one that person may have mistyped.


func nearest(text: string, names: openArray[string]): Option[string] =
  ## Give name that person most likely meant; none where each one is far from text.
  var least = max(1, text.runeLen div LETTERS_NEAR) + 1
  for name in names:
    let distance = editDistance(strutils.toLowerAscii(text), name)
    if distance < least: (least, result) = (distance, some(name))


func help(refusal: Refusal): string =
  ## Say what to write in place of refused argument.
  case refusal.reason
  of Reason.Argument:
    for setting in [Setting.Works, Setting.Fault]:
      let name = refusal.actual.nearest(setting.names)
      if name.isSome: return "write `" & setting.spelled(name.get) & "`"
    "leave it out"
  of Reason.Name:
    let name = refusal.actual.nearest(Setting.mapIt("--" & OPTIONS[it].name))
    for setting in Setting:
      if name == some("--" & OPTIONS[setting].name): return "write `" & setting.spelled & "`"
    "leave it out"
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
    help: refusal.help,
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


proc write*(
  file: File, refused: openArray[Refusal], arguments: openArray[string], layout: Option[Layout]
) =
  ## Print each refused argument to file, in form that person forces, or else that file asks for.
  let
    is_terminal = file.isatty
    forced =
      if layout.isNone: none(crier.Form)
      elif layout.get == Layout.Line: some(crier.Form.Line)
      else: some(crier.Form.Terminal)
    form = formOutput(is_terminal, forced)
    is_colored = form == crier.Form.Terminal and isColored(is_terminal, getEnv("NO_COLOR"))
  file.write refused.mapIt(it.toNotice(@arguments)).render(form, is_colored), "\n"
  if form == crier.Form.Terminal: file.write "\n"  # Block ends with blank line, as crier parts two.

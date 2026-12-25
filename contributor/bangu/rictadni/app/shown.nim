## Read what tag page shows from answer of `sample`, or from run of `suggester --serve`.
##   That is tiles, command of `tagger`, report and status.
##   No element of page is touched here.
##   Tiles come from verdicts `readAnswer` keeps.
##   So page shows each suggestion of `suggestions.nim`, once, in order, with gloss and confidence.
##   Report is never read back (II.9).
##   Run of server gives same suggestions, as NIF that child printed (`nif.nim`).
##   Status is message of `words.nim`, in language that caller names.
##
##   |-----------------|-----------------------------------------------------------------------|
##   | Routine         | Effect                                                                |
##   |-----------------|-----------------------------------------------------------------------|
##   | `toShownAnswer` | read answer of `sample` for text: suggestions, report and status      |
##   | `toShownServed` | read output, report and exit of child: same three                     |
##   | `toCommand`     | command of `tagger` that tags thing of name so; empty where no tag    |
##   |-----------------|-----------------------------------------------------------------------|

{.experimental: "strictFuncs".}

import std/[sequtils, strutils]

import ../src/rictadni/[nif, suggestions]
import ./words


type  #  Define what page shows for answer or run.
  Shown* = object  ## Define what page shows for one answer or run.
    suggestions*: seq[Suggestion]  ## Hold each gismu kept, in order, each once.
    report*: string  ## Hold report of answer, as `suggester` writes it to standard error.
    status*: string  ## Hold one sentence under button.
    is_fail*: bool  ## Tell whether status reports failure: no gismu, or run refused.

const  #  Name thing, command, models, tier and effort.
  NAME_DEFAULT* = "notes/text.md"  ## Hold name of thing in front before person names one.
  COMMAND_TAG = "tagger tag "  ## Hold command of `tagger` that tags thing, before name and tags.
  CHARACTERS_BARE = {'a'..'z', 'A'..'Z', '0'..'9', '.', '_', '/', ':', '-', '+', '=', '@', '%', ','}
    ## Hold characters shell reads as themselves, so word holding no other needs no quote.
  MODEL_UNNAMED* = "the tier that answered"  ## Hold model report names where `sample` names none.
  MODEL_PAGE* = "claude-opus-5-5"
    ## Hold model page asks; `sample` takes no schema, so not that of CLI.
  TIER_PAGE* = "complex"  ## Hold tier page asks where runtime cannot give model.
  EFFORT_PAGE* = Effort.High  ## Hold effort page asks; `sample` takes low, medium or high alone.


func spanObject*(answer: string): string =
  ## Cut answer to its span from first `{` to last `}`, since model may wrap object in words.
  ##   Whole answer where none opens, so reader names what came.
  let start = answer.find('{')
  if start < 0: answer else: answer[start..max(start, answer.rfind('}'))]


func toShownAnswer*(language: Language, text, answer, model: string): Shown =
  ## Read answer of `sample` for text: each suggestion reader keeps, then report.
  let
    read = readAnswer(answer.spanObject, model)
    named = if model.len > 0: model else: MODEL_UNNAMED
  result.suggestions = read.verdicts.suggestions
  result.report = read.toReport(text.toPassage, named)
  result.is_fail = result.suggestions.len == 0
  result.status =
    if result.is_fail: Message.StatusAnswerNone.words(language)
    else: language.statusKept(result.suggestions.len)


func toShownServed*(language: Language; output, report: string; code: int): Shown =
  ## Read run of child of server: each suggestion it printed, its report, and status by its exit.
  ##   Child prints nothing where it kept none; output page cannot read is failure, named in report.
  result.report = report
  if output.len > 0:
    let read = output.readSuggestions
    if read.is_read: result.suggestions = read.suggestions
    else: result.report.add read.problem & "\n"
  result.is_fail = code != 0 or result.suggestions.len == 0
  result.status =
    case code
    of 0:
      if result.is_fail: Message.StatusRunUnread.words(language)
      else: language.statusKept(result.suggestions.len)
    of 1: Message.StatusRunNone.words(language)
    else: language.statusRefused(code)


func toQuoted(word: string): string =
  ## Quote word for POSIX shell where it holds character shell reads otherwise; else word alone.
  ##   Tag needs it as name does, since apostrophe of lojban opens quote of shell.
  if word.len > 0 and word.allIt(it in CHARACTERS_BARE): word
  else: "'" & word.replace("'", "'\\''") & "'"


func toCommand*(name: string, tags: openArray[string]): string =
  ## Render command of `tagger` that tags thing of name with each tag; empty where none.
  if tags.len == 0: return ""
  result = COMMAND_TAG & name.toQuoted
  for tag in tags: result.add " " & tag.toQuoted

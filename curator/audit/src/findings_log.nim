## Keep findings of closing message of each turn, so next turn of delegate reads them (#1300).
##   Finding in text of message never blocks it, as Architect ruled on #1300.
##     Message stands on screen once `stop` reads it.
##     Diff of message showed Architect each error twice.
##   So `stop` logs each such finding here.
##     `prompt` and `start` give it to next turn, with count of each kind over last messages
##         (`contextReminders`).
##       Kind of 58 of 92 refusals for bare number came straight after refusal of same kind
##           (#1300).
##   Log is one file for each conversation, named by session id hook input gives.
##     Log stands outside tree under home, as rows that wait are (`pathWaiting`).
##   Log keeps last `MESSAGES_REMINDED` messages, each one line, clean message too, so count says
##       of how many.
##   Each line is JSON of one message: time `stop` read it, and rule, line form and help of each
##       finding.
##   This module alone writes and reads log, inside koch.
##     So rule of #755 on data that one program writes and another reads binds none of it.
##   Hook input is JSON already, so log takes no parser of its own.
##   Notice beside log holds text that next prompt gives once, then removes (`takeNotice`).
##     Stop writes gap of each form there after each reflection that logged rows (`D6 a` of #1515).
##     Stop hook gives no context that does not block turn, so prompt gives it.
##     Cost: prompt that never comes leaves notice, and next stop writes over it.
##
##   Cost: no schema names form of log to any reader outside this module.
##   Cost: log of ended conversation stays, at most `MESSAGES_REMINDED` lines; nothing prunes it.
##   Cost: harness without hooks keeps no log (AGENTS.md, Under another harness).

{.experimental: "strictFuncs".}

import std/[algorithm, json, os, sequtils, strutils, tables]
import ./findings


type FindingLogged = object  ## Define one finding as log holds it.
  rule: string  ## Name id of rule, as `koch.bare-number`; empty where check names none.
  line: string  ## Hold line form of finding, help of kind left out (`lineShown`).
  help: string  ## Tell what reader does about finding; empty where check gives none.


const  #  Fix place, size and words of log of findings.
  MESSAGES_REMINDED* = 10
    ## Count last messages whose kinds reminder counts, so kind fades after as many clean ones.
  KEY_FINDINGS* = "KOCH_FINDINGS_DIR"  ## Name environment variable overriding folder of logs.
  DIRECTORY_FINDINGS* = ".cache/koch/findings"
    ## Name default folder of logs, under home, beside rows that wait (`DIRECTORY_CLAIMS`).
  EXTENSION_LOG = ".jsonl"  ## Close name of each log: JSON, one message to line.
  EXTENSION_NOTICE = ".notice"  ## Close name of notice of each conversation, beside its log.
  HEADER_FINDINGS* = "Findings of your last message (GUIDE.md, Output contract). It stands on " &
    "screen, so fix none of them there, and write each next message without them:"
  HEADER_KINDS* = "Kinds found in your last $1, most first, each with its remedy:"
  REMEDY_NONE = "no remedy given; read finding above"  ## Stand where no finding of kind gives help.


proc pathFindings*(session: string): string =
  ## Read path of log of conversation that `session` names.
  ##   Path is under `KEY_FINDINGS` where set, else under home.
  ##   Empty where id is empty or holds character other than letter, digit, `-` or `_`.
  ##     So no id names path outside folder.
  if session.len == 0 or not session.allCharsInSet(IdentChars + {'-'}): return ""
  let root = getEnv(KEY_FINDINGS)
  (if root.len > 0: root else: getHomeDir() / DIRECTORY_FINDINGS) / session & EXTENSION_LOG


proc pathNotice*(session: string): string =
  ## Read path of notice of conversation that `session` names, beside its log; empty where none.
  let path = session.pathFindings
  if path.len == 0: "" else: path.changeFileExt(EXTENSION_NOTICE)


proc writeNotice*(session: string; lines: openArray[string]) =
  ## Write lines as notice of conversation, which next prompt gives once (`D6 a` of #1515).
  ##   No line writes none, so notice of earlier stop stands.
  ##   Write that fails writes none, so it never blocks stop, as log of findings never does.
  let path = session.pathNotice
  if path.len == 0 or lines.len == 0: return
  try:
    createDir(path.parentDir)
    writeFile(path, lines.join("\n") & "\n")
  except IOError, OSError: discard


proc takeNotice*(session: string): string =
  ## Read notice of conversation and remove it, so prompt gives it once; empty where none.
  ##   Notice that reads no way gives none, so it never blocks prompt.
  let path = session.pathNotice
  if path.len == 0 or not fileExists(path): return ""
  try:
    result = readFile(path).strip
    removeFile(path)
  except IOError, OSError: result = ""


func lineShown(f: Finding): string =
  ## Render line form of finding as next turn reads it.
  ##   Help of finding of kind stands once, in list of kinds.
  ##   Finding of no kind keeps its own.
  if f.rule.len == 0: return f.toLine
  var shown = f
  shown.help = ""
  shown.toLine


func lineMessage*(found: openArray[Finding], at: string): string =
  ## Render line of log for one message: time `stop` read it, then rule, line form and help of each
  ##   finding.
  let logged = found.mapIt(%*{"rule": it.rule, "line": it.lineShown, "help": it.help})
  $(%*{"at": at, "findings": logged})


proc logFindings*(path: string; found: openArray[Finding]; at: string) =
  ## Add line of message to log at path, keeping last `MESSAGES_REMINDED` lines.
  ##   Whole file goes to path at once, through file beside it, so no reader sees half of it.
  var lines = (if fileExists(path): readFile(path).splitLines.filterIt(it.len > 0) else: @[])
  lines.add lineMessage(found, at)
  createDir(path.parentDir)
  let written = path & ".new"
  writeFile(written, lines[max(0, lines.len - MESSAGES_REMINDED) .. ^1].join("\n") & "\n")
  moveFile(written, path)


proc contextReminders*(log: string): string =
  ## Compose findings of last message of log, then each kind its messages hold, most first.
  ##   Each kind comes with count of messages holding it and help of its latest finding.
  ##   Empty where none holds one.
  ##   Line that is not JSON of message is skipped, so log cut by hand still reads.
  ##   Finding with no rule shows with its message, and counts as no kind.
  var messages: seq[seq[FindingLogged]]
  for line in log.splitLines:
    if line.strip.len == 0: continue
    try:
      let node = line.parseJson
      if node.kind != JObject: continue
      messages.add node{"findings"}.getElems.mapIt(
        FindingLogged(rule: it{"rule"}.getStr, line: it{"line"}.getStr, help: it{"help"}.getStr)
      )
    except JsonParsingError, ValueError: discard
  if messages.len == 0: return ""

  # Give each finding of last message whole, since it names what to write otherwise.
  var lines: seq[string]
  if messages[^1].len > 0:
    lines.add HEADER_FINDINGS
    lines.add messages[^1].mapIt(it.line)

  # Count messages holding each kind, and keep help of its latest finding.
  var
    counts: Table[string, int]
    helps: Table[string, string]
  for message in messages:
    for rule in message.mapIt(it.rule).deduplicate:
      if rule.len > 0: counts.mgetOrPut(rule, 0).inc
    for logged in message:
      if logged.rule.len > 0 and logged.help.len > 0: helps[logged.rule] = logged.help
  if counts.len == 0: return lines.join("\n")

  # Name each kind, most first, then by id, so same log always reads same.
  var rules = toSeq(counts.keys)
  rules.sort do (a, b: string) -> int:
    result = cmp(counts[b], counts[a])
    if result == 0: result = cmp(a, b)
  lines.add HEADER_KINDS % (if messages.len == 1: "message" else: $messages.len & " messages")
  for rule in rules:
    lines.add "- `" & rule & "` in " & $counts[rule] & " of " & $messages.len & ": " &
      helps.getOrDefault(rule, REMEDY_NONE)
  lines.join("\n")


proc readReminders*(session: string): string =
  ## Read log of conversation that `session` names, as `contextReminders` composes it.
  ##   Empty where id names no log, or file cannot be read.
  let path = session.pathFindings
  if path.len == 0 or not fileExists(path): return ""
  try: readFile(path).contextReminders
  except IOError: ""

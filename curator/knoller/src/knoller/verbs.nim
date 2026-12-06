## Read each doc whose first word states no purpose of its declaration (Article VI.1): word on no
##   list of verbs (`VERBS`), or, in doc of type, word other than `Define`.
##   Doc is each comment `outlines.nim` reads as doc: `##` doc, and doc Nim reads not, after `#`
##     and two spaces (VI.9); header of module, field, member and section among them. Generated
##     doc, i.e. literal passed as argument `docs`, is read by its first line holding text too
##     (`docsGenerated`), since triple-quoted literal drops its first newline.
##   Doc of type is doc `declarations.nim` places in place of type (`linesDocType`); it opens
##     with `Define` alone. `TODO:` stands in place of verb in doc waiting for text (VI.1).
##   First word is run of letters, hyphens and apostrophes opening first line; doc opening with
##     other character, as name in backticks, opens with none.
##   List holds verb whose sense of command is common, seeded from first words of docs in tree at
##     `815ec08c`, in lowercase, sorted, so lookup halves it. Word opening noun phrase in most of
##     its docs stays off, as `Help`, `Index` and `Seed`, which open `Help of …`: doc opening
##     with it names value, and reader reports it.
##   No rule reports reading yet: root curator adds rule, its row of citation and its call in
##     static pass, as Architect ruled on #1165; until then reader returns places alone.
##
##   Cost: word both verb and noun passes as either, as `Name` or `Report`; reading holds that it
##     states purpose.
##   Cost: verb off list is reported; list grows by pull request of knoller.
##   Cost: generated doc whose first word stands outside its first literal, as in chain opening
##     with empty literal, or behind escape, takes column of first byte of that literal.

{.experimental: "strictFuncs".}

import std/[algorithm, strutils]
import ./[declarations, outlines, tokens]


type DocUnverbed* = object  ## Define one doc whose first word states no purpose.
  line*: int  ## Locate doc by zero-based line of its first line.
  column*: int  ## Locate first word by zero-based byte column, past marker and its spaces.
  word*: string  ## Hold first word as doc spells it; empty where none opens doc.
  is_type*: bool  ## Tell whether doc is of type, which opens with `Define`.


const  #  Hold words that open doc.
  VERBS* = [
    "abandon", "abbreviate", "accept", "accumulate", "add", "address", "advance", "aim", "alias",
    "allocate", "allow", "alphabetise", "animate", "answer", "append", "apply", "arm", "arrive",
    "ask", "assemble", "assert", "assign", "attach", "average", "await", "begin", "bind", "blend",
    "bound", "bow", "box", "break", "bridge", "bring", "build", "cache", "call", "carry", "carve",
    "cast", "cause", "chain", "change", "charge", "check", "choose", "cite", "classify", "clear",
    "clip", "clone", "close", "collapse", "collect", "colour", "combine", "commit", "compare",
    "compile", "complete", "compose", "compress", "compute", "construct", "continue", "convert",
    "copy", "count", "create", "credit", "cross", "cut", "damp", "dash", "decide", "declare",
    "decode", "define", "deflate", "delegate", "delete", "demand", "derive", "describe", "digest",
    "dim", "disable", "disarm", "discard", "dispatch", "display", "divide", "document", "dolly",
    "drag", "draw", "drive", "drop", "ease", "echo", "embed", "emit", "encode", "end", "enforce",
    "enumerate", "escape", "evaluate", "exchange", "exclude", "execute", "exit", "expand",
    "explain", "export", "extract", "face", "fail", "feed", "fetch", "fill", "filter", "find",
    "fit", "fix", "flag", "float", "fold", "follow", "form", "format", "forward", "free", "gather",
    "generate", "get", "give", "group", "grow", "guard", "halt", "halve", "handle", "hang", "hide",
    "hold", "host", "hover", "import", "indent", "insert", "inset", "inspect", "interleave", "join",
    "judge", "keep", "kill", "label", "lay", "lead", "leave", "let", "lift", "link", "list", "load",
    "locate", "lock", "look", "loop", "make", "map", "mark", "match", "measure", "meet", "mention",
    "merge", "mirror", "move", "multiply", "name", "narrow", "navigate", "negate", "note", "nudge",
    "obtain", "offer", "offset", "open", "orbit", "order", "outline", "pad", "pair", "parenthesise",
    "parse", "patch", "pick", "pin", "pivot", "place", "plan", "poison", "pop", "port", "pose",
    "post", "present", "press", "prime", "print", "probe", "project", "prompt", "prove", "pull",
    "push", "put", "quantize", "query", "quote", "raise", "rank", "re-export", "re-indent",
    "re-reckon", "re-route", "reach", "read", "recompose", "recompute", "record", "recover", "redo",
    "redraw", "reduce", "refer", "refill", "refuse", "regenerate", "register", "release",
    "remember", "remove", "rename", "render", "reopen", "replace", "replay", "replicate", "reply",
    "report", "request", "reserve", "reset", "reshape", "resist", "resolve", "restamp", "restore",
    "return", "reveal", "reverse", "rewrite", "rise", "roll", "rotate", "round", "route", "run",
    "sample", "say", "scale", "scan", "schedule", "screenshot", "scroll", "search", "select",
    "send", "separate", "serve", "set", "settle", "shade", "share", "shorten", "show", "shrink",
    "shut", "sift", "sign", "skip", "slide", "smooth", "snap", "solve", "sort", "span", "spell",
    "split", "spread", "stack", "stage", "stamp", "stand", "start", "state", "step", "stop",
    "store", "strike", "strip", "stroke", "subtract", "suggest", "swap", "sweep", "tabulate", "tag",
    "take", "tally", "tear", "tell", "tessellate", "test", "tick", "tint", "trace", "track",
    "transcribe", "translate", "transpose", "treat", "try", "turn", "twist", "type-check", "undo",
    "unfold", "unitize", "update", "upload", "use", "verify", "view", "visualise", "wait", "walk",
    "warn", "watch", "wedge", "weigh", "widen", "wire", "withdraw", "work", "wrap", "write",
    "yield", "zoom",
  ]
    ## List each verb that opens doc, in lowercase and sorted (VI.1).
  WORD_TYPE = "Define"  ## Open doc of each type (VI.1).
  TAG_TODO = "TODO:"  ## Stand in place of verb in doc waiting for text (VI.1).
  CHARS_WORD = {'A' .. 'Z', 'a' .. 'z', '-', '\''}  ## Spell first word of doc.


func wordFirst(text: string): string =
  ## Read first word of text: run of letters, hyphens and apostrophes opening it.
  for c in text:
    if c notin CHARS_WORD: break
    result.add c


func isVerb(word: string; is_type: bool): bool =
  ## Decide whether word opens doc as VI.1 asks: `Define` in doc of type, else verb of list.
  if is_type: word == WORD_TYPE else: VERBS.binarySearch(word.toLowerAscii) >= 0


func docsUnverbed*(source: string): seq[DocUnverbed] =
  ## Read each doc whose first word is on no list of verbs, or, in doc of type, is not `Define`;
  ##   doc opening with `TODO:` passes.
  let types = source.linesDocType

  # Read each comment that is doc, by its first line.
  for c in source.comments:
    if c.kind == KindComment.Plain: continue
    let
      first = c.lines[0]
      is_type = first.line in types
      word = first.text.wordFirst
    if first.text.startsWith(TAG_TODO) or word.isVerb(is_type): continue
    result.add DocUnverbed(
      line: first.line,
      column: first.marker + first.width + first.step,
      word: word,
      is_type: is_type,
    )

  # Read each generated doc by its first line holding text.
  let starts = source.lineStarts
  for (_, first, after, texts) in source.docsGenerated:
    var text = ""
    for t in texts:
      text = t.strip(trailing = false)
      if text.len > 0: break
    let word = text.wordFirst
    if text.startsWith(TAG_TODO) or word.isVerb(is_type = false): continue

    # Locate first word inside first literal; first byte of literal where none stands there.
    var opening = first
    if text.len > 0:
      let found = source.find((if word.len > 0: word else: text[0..0]), first, after - 1)
      if found >= 0: opening = found
    let row = starts.upperBound(opening) - 1
    result.add DocUnverbed(line: row, column: opening - starts[row], word: word)

## Read each doc whose first word states no purpose of its declaration (Article VI.1).
##   Such word is on no list of verbs (`VERBS`), or, in doc of type, is word other than `Define`.
##   Doc is each comment `outlines.nim` reads as doc:
##     `##` doc.
##     Doc Nim reads not, after `#` and two spaces (VI.9).
##   Header of module, field, member and section are among them.
##   Generated doc, i.e. literal passed as argument `docs`, is read too (`docsGenerated`).
##     It is read by its first line holding text, since triple-quoted literal drops its first
##         newline.
##   Doc of type is doc `declarations.nim` places in place of type (`linesDocType`); it opens
##       with `Define` alone. `TODO:` stands in place of verb in doc waiting for text (VI.1).
##   First word is run of letters, hyphens and apostrophes opening first line.
##     Doc opening with other character, as name in backticks, opens with none.
##   List holds verb whose sense of command is common.
##     List is seeded from first words of docs in tree at `815ec08c`.
##     Common English verbs widen it, so verb no doc of tree opened with passes too (#1476).
##       They come from first words of docs of standard library of Nim 2.4.4, and from usage.
##       Each verb in `-ize` stands beside its twin in `-ise`, as `initialize` and `initialise`.
##     List is in lowercase, sorted, so lookup halves it.
##   Word opening noun phrase in most of its docs stays off, as `Help`, `Index` and `Seed`.
##     Such words open `Help of …`.
##     Doc opening with such word names value, and reader reports it.
##   Each place reports as rule `VerbDoc` (`checkDocsUnverbed`).
##     Caller reads it only where comments drop articles (`checkStatic` of `chain.nim`).
##       Caller does so since VI.1 binds no doc of project whose prose stays in its own language
##           (`D1 a` on #1165).
##
##   Cost: word both verb and noun passes as either, as `Name` or `Report`; reading holds that it
##       states purpose.
##   Cost: verb off list is reported; list grows by pull request of knoller.
##   Cost: generated doc takes column of first byte of its first literal, in two cases:
##     Its first word stands outside that literal, as in chain opening with empty literal.
##     Its first word stands behind escape.

{.experimental: "strictFuncs".}

import std/[algorithm, strutils]
import ./[declarations, outlines, reports, rules, tokens]


type DocUnverbed* = object  ## Define one doc whose first word states no purpose.
  line*: int  ## Locate doc by zero-based line of its first line.
  column*: int  ## Locate first word by zero-based byte column, past marker and its spaces.
  word*: string  ## Hold first word as doc spells it; empty where none opens doc.
  is_type*: bool  ## Tell whether doc is of type, which opens with `Define`.


const  #  Hold words that open doc.
  VERBS* = [
    "abandon", "abbreviate", "accelerate", "accept", "access", "accommodate", "accomplish",
    "accrue", "accumulate", "acknowledge", "acquire", "act", "activate", "adapt", "add", "address",
    "adjust", "admit", "adopt", "advance", "advise", "affect", "afford", "aggregate", "agree",
    "aim", "alert", "alias", "align", "allocate", "allow", "alphabetise", "alphabetize", "alter",
    "analyse", "analyze", "animate", "annotate", "announce", "answer", "anticipate", "append",
    "apply", "approach", "approve", "archive", "argue", "arise", "arm", "arrange", "arrive",
    "ascend", "ascertain", "ask", "assemble", "assert", "assess", "assign", "assist", "associate",
    "assume", "assure", "attach", "attain", "attempt", "attend", "augment", "authenticate",
    "authorise", "authorize", "automate", "average", "avoid", "await", "bake", "balance", "bear",
    "beat", "become", "begin", "behave", "belong", "bend", "bind", "bisect", "blend", "blink",
    "blur", "boost", "boot", "borrow", "bounce", "bound", "bow", "box", "break", "bridge", "bring",
    "broadcast", "browse", "build", "bump", "bundle", "bypass", "cache", "calculate", "calibrate",
    "cancel", "capitalise", "capitalize", "capture", "carry", "carve", "cascade", "cast", "catch",
    "categorise", "categorize", "cause", "cease", "certify", "chain", "change", "characterise",
    "characterize", "charge", "chase", "check", "choose", "chop", "circulate", "cite", "clamp",
    "clarify", "classify", "clean", "cleanse", "clear", "click", "climb", "clip", "clone", "close",
    "cluster", "coalesce", "coerce", "collapse", "collect", "color", "colour", "combine", "come",
    "commit", "communicate", "compare", "compensate", "compile", "complete", "comply", "compose",
    "compress", "compute", "concatenate", "conceal", "conclude", "condense", "conduct", "confine",
    "confirm", "conform", "connect", "consider", "consolidate", "constrain", "construct", "consult",
    "consume", "contain", "continue", "contrast", "contribute", "convert", "convey", "cooperate",
    "copy", "correct", "correlate", "correspond", "count", "cover", "create", "credit", "crop",
    "cross", "cull", "customise", "customize", "cut", "damp", "dampen", "dash", "deallocate",
    "debug", "decide", "declare", "decline", "decode", "decompose", "decorate", "decouple",
    "decrease", "decrement", "deduce", "deduplicate", "defer", "define", "deflate", "delay",
    "delegate", "delete", "deliver", "demand", "demonstrate", "demote", "denote", "deny", "depend",
    "deploy", "deprecate", "derive", "descend", "describe", "deserialise", "deserialize",
    "designate", "destroy", "detach", "detect", "determine", "develop", "devise", "diagnose",
    "differentiate", "diffuse", "dig", "digest", "dim", "diminish", "disable", "disallow", "disarm",
    "discard", "disclose", "disconnect", "discover", "dismiss", "dispatch", "dispense", "displace",
    "display", "dispose", "disregard", "distinguish", "distribute", "dither", "divide", "do",
    "document", "dolly", "download", "drag", "drain", "draw", "drive", "drop", "dump", "ease",
    "echo", "edit", "elaborate", "elevate", "eliminate", "embed", "emit", "emphasise", "emphasize",
    "employ", "emulate", "enable", "encapsulate", "enclose", "encode", "encourage", "end",
    "enforce", "engage", "enhance", "enlarge", "enqueue", "enrich", "ensure", "enter", "enumerate",
    "equalise", "equalize", "erase", "escalate", "escape", "establish", "estimate", "evaluate",
    "evict", "evolve", "examine", "exceed", "exchange", "exclude", "execute", "exercise", "exhaust",
    "exhibit", "exit", "expand", "expect", "expire", "explain", "explode", "exploit", "explore",
    "export", "expose", "express", "extend", "extract", "extrapolate", "face", "fade", "fail",
    "fasten", "feed", "fetch", "fill", "filter", "finalise", "finalize", "find", "finish", "fire",
    "fit", "fix", "flag", "flatten", "flip", "float", "flush", "focus", "fold", "follow", "force",
    "forecast", "forget", "fork", "form", "format", "forward", "free", "freeze", "fulfil",
    "fulfill", "fuse", "gain", "gather", "gauge", "generalise", "generalize", "generate", "get",
    "give", "glue", "go", "govern", "grab", "grant", "greet", "grip", "group", "grow", "guarantee",
    "guard", "guess", "halt", "halve", "handle", "hang", "harden", "harmonise", "harmonize", "hide",
    "highlight", "hit", "hold", "host", "hover", "identify", "ignore", "illustrate", "imitate",
    "implement", "imply", "import", "impose", "improve", "include", "incorporate", "increase",
    "increment", "indicate", "infer", "inflate", "inform", "inherit", "inhibit", "initialise",
    "initialize", "initiate", "inject", "insert", "inset", "inspect", "install", "instantiate",
    "instruct", "integrate", "interact", "intercept", "interleave", "interpolate", "interpret",
    "interrupt", "intersect", "introduce", "invalidate", "invert", "investigate", "invoke",
    "isolate", "iterate", "join", "judge", "jump", "justify", "keep", "kill", "land", "launch",
    "lay", "lead", "learn", "leave", "lend", "lengthen", "let", "lift", "link", "list", "listen",
    "load", "localise", "localize", "locate", "lock", "look", "loop", "maintain", "make", "manage",
    "manipulate", "map", "mark", "match", "materialise", "materialize", "maximise", "maximize",
    "measure", "meet", "memoise", "memoize", "mention", "merge", "migrate", "mimic", "minimise",
    "minimize", "mirror", "mix", "modify", "mount", "move", "multiplex", "multiply", "mutate",
    "name", "narrow", "navigate", "negate", "nest", "normalise", "normalize", "note", "notify",
    "nudge", "nullify", "obey", "observe", "obtain", "occupy", "offer", "omit", "open", "operate",
    "optimise", "optimize", "orbit", "order", "organise", "organize", "orient", "originate",
    "outline", "overlap", "override", "overwrite", "pack", "pad", "paint", "pair", "pan",
    "parallelise", "parallelize", "parameterise", "parameterize", "parenthesise", "parenthesize",
    "parse", "pass", "paste", "patch", "pause", "peek", "perform", "permit", "persist", "pick",
    "pin", "pivot", "place", "plan", "play", "plug", "poison", "poll", "pop", "populate", "port",
    "pose", "post", "postpone", "precompute", "predict", "prefer", "prepare", "prepend", "present",
    "preserve", "press", "prevent", "preview", "prime", "print", "prioritise", "prioritize",
    "probe", "proceed", "process", "produce", "progress", "prohibit", "project", "promise",
    "promote", "prompt", "propagate", "propose", "protect", "prove", "provide", "prune", "publish",
    "pull", "pump", "purge", "push", "put", "qualify", "quantify", "quantise", "quantize", "query",
    "quit", "quote", "raise", "randomise", "randomize", "rank", "rasterise", "rasterize",
    "re-export", "re-indent", "re-reckon", "re-route", "reach", "react", "read", "realise",
    "realize", "reallocate", "rearrange", "rebuild", "recall", "receive", "recognise", "recognize",
    "recommend", "recompile", "recompose", "recompute", "reconcile", "reconstruct", "record",
    "recover", "recreate", "rectify", "recurse", "redefine", "redirect", "redo", "redraw", "reduce",
    "refactor", "refer", "refill", "refine", "reflect", "reformat", "refresh", "refuse",
    "regenerate", "register", "reject", "relate", "relax", "release", "relocate", "rely", "remain",
    "remember", "remove", "render", "reopen", "reorder", "repair", "repeat", "replace", "replay",
    "replicate", "reply", "report", "represent", "reproduce", "request", "require", "rescale",
    "reserve", "reset", "reshape", "resist", "resize", "resolve", "respect", "respond", "restamp",
    "restart", "restore", "restrict", "resume", "retain", "retrieve", "retry", "return", "reuse",
    "reveal", "reverse", "revert", "review", "revise", "revoke", "rewind", "rewrite", "rise",
    "roll", "rotate", "round", "route", "run", "sample", "sanitise", "sanitize", "satisfy", "save",
    "say", "scale", "scan", "scatter", "schedule", "scramble", "screenshot", "scroll", "seal",
    "search", "seek", "select", "send", "separate", "serialise", "serialize", "serve", "set",
    "settle", "shade", "shake", "sharpen", "shift", "ship", "shorten", "show", "shrink", "shuffle",
    "shut", "sift", "sign", "simplify", "simulate", "skew", "skip", "sleep", "slide", "smooth",
    "snap", "solve", "sort", "span", "spawn", "specialise", "specialize", "specify", "spell",
    "spend", "split", "stabilise", "stabilize", "stack", "stage", "stamp", "stand", "start",
    "stash", "state", "stay", "steer", "step", "stitch", "stop", "store", "straighten",
    "strengthen", "stretch", "strike", "strip", "stroke", "subdivide", "submit", "subscribe",
    "subtract", "succeed", "suggest", "summarise", "summarize", "supply", "suppress", "suspend",
    "sustain", "swap", "sweep", "switch", "synchronise", "synchronize", "synthesise", "synthesize",
    "tabulate", "tag", "take", "tally", "tear", "tell", "terminate", "tessellate", "test",
    "throttle", "throw", "tick", "tighten", "tint", "toggle", "tokenise", "tokenize", "touch",
    "trace", "track", "train", "transcribe", "transfer", "transform", "translate", "transmit",
    "transpose", "trap", "traverse", "treat", "trigger", "trim", "truncate", "try", "tune", "turn",
    "tweak", "twist", "type-check", "unbind", "unblock", "undefine", "undo", "unescape", "unfold",
    "unify", "unindent", "uninstall", "unite", "unitise", "unitize", "unlink", "unload", "unlock",
    "unmap", "unpack", "unregister", "unroll", "unset", "unsubscribe", "unwind", "unwrap", "update",
    "upgrade", "upload", "validate", "vary", "vectorise", "vectorize", "verify", "view", "visit",
    "visualise", "visualize", "wait", "wake", "walk", "warn", "watch", "wedge", "weigh", "widen",
    "wipe", "wire", "withdraw", "wrap", "write", "yield", "zip", "zoom",
  ]
    ## List each verb that opens doc, in lowercase and sorted (VI.1).
  WORD_TYPE = "Define"  ## Open doc of each type (VI.1).
  TAG_TODO = "TODO:"  ## Stand in place of verb in doc waiting for text (VI.1).
  CHARS_WORD = {'A' .. 'Z', 'a' .. 'z', '-', '\''}  ## Spell first word of doc.
  HELP_VERB = "open the doc with a verb that completes `This declaration exists to …`, or with " &
    "`TODO:` while it waits for text"  ## Tell what reader does about doc opening with no verb.
  HELP_TYPE = "open the doc of the type with `Define`"
    ## Tell what reader does about doc of type opening with other word.


func wordFirst(text: string): string =
  ## Read first word of text: run of letters, hyphens and apostrophes opening it.
  for c in text:
    if c notin CHARS_WORD: break
    result.add c


func isVerb(word: string; is_type: bool): bool =
  ## Decide whether word opens doc as VI.1 asks: `Define` in doc of type, else verb of list.
  if is_type: word == WORD_TYPE else: VERBS.binarySearch(word.toLowerAscii) >= 0


func docsUnverbed*(source: string): seq[DocUnverbed] =
  ## Read each doc whose first word is on no list of verbs, or, in doc of type, is not `Define`.
  ##   Doc opening with `TODO:` passes.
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


func checkDocsUnverbed*(path, source: string): seq[Report] =
  ## Report each doc whose first word states no purpose of its declaration (VI.1), at that word.
  let lines = source.splitLines
  for d in source.docsUnverbed:
    let
      (column, span) = lines[d.line].placed(d.column, d.column + d.word.len)
      message =
        if d.is_type: "Doc of type opens with `" & WORD_TYPE & "`; got `" & d.word & "`."
        else: "Doc opens with verb stating purpose of its declaration; got `" & d.word & "`."
    result.add initReport(
      path,
      d.line + 1,
      Rule.VerbDoc,
      message,
      help = if d.is_type: HELP_TYPE else: HELP_VERB,
      column = column,
      span = span,
    )

## Name routine that stands in stack of program, as its source spells it.
##   Compiler of Nim spells routine as `name_u<number>__<module>` in C and in JS alike.
##     |----------------------------------|--------------------|-------------------------------|
##     | Symbol                           | Target             | Routine                       |
##     |----------------------------------|--------------------|-------------------------------|
##     | `copyPoints_u0__names`           | both               | `copyPoints` of `names`       |
##     | `eqcopy__u3__names`              | C                  | `=copy` of `names`            |
##     | `XE2X88XA7__u1__algebra`         | C                  | `∧` of `algebra`              |
##     | `HEX2B_u0__names`                | JS                 | `+` of `names`                |
##     | `_ZN5names10copyPointsE3int`     | C, for debugger    | `copyPoints` of `names`       |
##     |----------------------------------|--------------------|-------------------------------|
##     Tried with Nim 2.4.0 and 2.4.4; other release may spell names another way, and suite of
##         callers then fails (`test_callers.nim`).
##   Routine of runtime, of tallier, and hook that compiler writes say nothing to reader, so each
##       is passed by, and routine that called it stands in its place.
##     Cost: hook that project wrote itself is passed by too.
##   Module `_` and digits 95 share one spelling, so name `a95b` of module reads `a_b`.

{.experimental: "strictFuncs".}

import std/[algorithm, options, strutils]


type
  Routine* = object  ## Define routine that asked for work.
    name*: string  ## Name it as its source does, operator too.
    module*: string  ## Give path of its module from main one, empty for routine of other language.

  Caller* = object  ## Define what one chain of routines asked for since start.
    routines*: seq[Routine]
      ## Name routine that asked, then those that called it, nearest first.
      ##   Empty where none has name, as in code at top level.
    count*: int
    bytes*: Option[int]  ## Give bytes of all, none for work that has no size.


const
  ROUTINES_MAX* = 3  ## Bound routines named for each caller, as probe of pga_visualiser does.
  FRAMES_MAX* = 24  ## Bound frames read of each stack, those of runtime and of tallier too.
  WORDS_OPERATOR = [
    ("backslash", '\\'), ("percent", '%'), ("dollar", '$'), ("emark", '!'), ("minus", '-'),
    ("qmark", '?'), ("colon", ':'), ("slash", '/'), ("tilde", '~'), ("plus", '+'), ("roof", '^'),
    ("star", '*'), ("amp", '&'), ("bar", '|'), ("dot", '.'), ("at", '@'), ("eq", '='), ("gt", '>'),
    ("lt", '<'),
  ]
    ## List word for each sign of operator, as compiler of Nim writes it in C, longest word first.
  HOOKS = ["=copy", "=deepcopy", "=destroy", "=dup", "=sink", "=trace", "=wasMoved"]
    ## List hooks that compiler writes for types.
  MODULES_TALLIER = [
    "counters_program", "stacks_program", "tallier/counters_page", "tallier/counters_program",
    "tallier/pages", "tallier/readings", "tallier/stacks_page", "tallier/stacks_program",
    "tallier/tallies",
  ]
    ## List modules of tallier that can stand in stack; build for debugger names them with no path.



#[ Names ]#

func readSigns(name: string): Option[string] =
  ## Read name that holds nothing but words of operators, none where it holds anything else.
  var
    signs = ""
    at = 0
  while at < name.len:
    let at_word = at
    if name[at] == 'X' and at + 2 < name.len and name[at+1..at+2].allCharsInSet(HexDigits):
      signs.add char(parseHexInt(name[at+1..at+2]))
      at += 3
      continue
    for (word, sign) in WORDS_OPERATOR:
      if not name.continuesWith(word, at): continue
      signs.add sign
      at += word.len
      break
    if at == at_word: return none(string)
  if signs.len == 0: none(string) else: some(signs)


func readNameC(name: string): string =
  ## Read name as C holds it, whose last `_` says that it holds signs.
  ##   Signs stand alone, as in operator, before name, as in hook, or after it, as in setter.
  if not name.endsWith("_"): return name
  let spelled = name[0..^2]
  for middle in countdown(spelled.len, 1):
    let before = spelled[0..<middle].readSigns
    if before.isSome: return before.get & spelled[middle..^1]
  if spelled.endsWith("eq"): spelled[0..^3] & "=" else: spelled


func readNamePage(name: string): string =
  ## Read name as JS holds it, where each sign is `HEX` and two digits.
  var at = 0
  while at < name.len:
    let is_sign = name.continuesWith("HEX", at) and at + 4 < name.len and
      name[at+3..at+4].allCharsInSet(HexDigits)
    if is_sign:
      result.add char(parseHexInt(name[at+3..at+4]))
      at += 5
    else:
      result.add name[at]
      inc at


func readModule(module: string): string = module.multiReplace(("Z", "/"), ("O", "."), ("95", "_"))
  ## Read path of module.


func readNested(symbol: string): Option[Routine] =
  ## Read name that C++ spells, with length before each part, as build for debugger does.
  var
    parts: seq[string]
    at = "_ZN".len
  while at < symbol.len and symbol[at] in Digits:
    var length = 0
    while at < symbol.len and symbol[at] in Digits and length < symbol.len:
      length = 10 * length + ord(symbol[at]) - ord('0')
      inc at
    if length == 0 or at + length > symbol.len: return none(Routine)
    parts.add symbol[at..<at+length]
    at += length
  if parts.len != 2: return none(Routine)
  let at_number = parts[1].rfind("_u")
  if at_number > 0 and parts[1][at_number+2..^1].allCharsInSet(Digits):
    parts[1].setLen(at_number)
  some(Routine(name: parts[1], module: parts[0]))


func toRoutine*(symbol: string): Option[Routine] =
  ## Read routine that compiler of Nim spelled so, none where symbol is of other language.
  if symbol.startsWith("_ZN"): return symbol.readNested
  let
    at_clone = symbol.find('.')  # gcc adds such mark to each clone, as `.constprop.0`.
    whole = if at_clone > 0: symbol[0..<at_clone] else: symbol
    at_module = whole.rfind("__")
  if at_module <= 0: return none(Routine)
  let
    head = whole[0..<at_module]
    at_number = max(head.rfind("_u"), head.rfind("_c"))
  if at_number <= 0 or at_number + 2 >= head.len: return none(Routine)
  if not head[at_number+2..^1].allCharsInSet(Digits): return none(Routine)
  let name = head[0..<at_number]
  some(Routine(
    name: when defined(js): name.readNamePage else: name.readNameC,
    module: whole[at_module+2..^1].readModule,
  ))


func isShown*(routine: Routine): bool =
  ## Tell whether routine says something to reader: none of runtime, of tallier, and no hook.
  if routine.name in HOOKS: return false
  if routine.module == "system" or routine.module.startsWith("system/"): return false
  for module in MODULES_TALLIER:
    if routine.module == module or routine.module.endsWith("/" & module): return false
  true



#[ Callers ]#

func addWork*(callers: var seq[Caller], routines: seq[Routine], count: int, bytes: Option[int]) =
  ## Add count and bytes to caller of those routines, or add that caller.
  ##   Several stacks give one caller, as where routine copies on two lines.
  for index in 0..<callers.len:
    if callers[index].routines != routines: continue
    callers[index].count += count
    if bytes.isSome: callers[index].bytes = some(callers[index].bytes.get(0) + bytes.get)
    return
  callers.add Caller(routines: routines, count: count, bytes: bytes)


func sortByCount*(callers: var seq[Caller]) =
  ## Put caller that asked most often first, and first by name of those that asked as often.
  callers.sort(proc(a, b: Caller): int =
    result = cmp(b.count, a.count)
    if result == 0: result = cmp($a.routines, $b.routines))

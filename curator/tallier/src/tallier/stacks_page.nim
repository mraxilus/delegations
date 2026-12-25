## Hold stack behind each copy, array, element and read of size of page, while reader asks for it.
##   Engine gives stack as text, and same text counts in one site.
##     Names are read out of text once reader asks (`routines.nim`).
##   Chromium and Node hand each frame to routine that page sets, so text holds names alone.
##     Rejected: text that they write by themselves, whose places took 22 us for each count in
##         place of 16 (Chromium 159, 2026-12-24).
##   Firefox and Safari write `name@place`, by their documents. Nobody tried them here.
##   Routine of script that Nim did not write keeps its own name, with no module.
##     Cost: script that build tool shortened shows its short names.
##   Page can lock its `Error`, and then nobody is named, while each count stays true.
##   Whole costs far more than count alone, so reader asks for it apart, and for one act.

{.experimental: "strictFuncs".}

when not defined(js): {.error: "Import `stacks_program` in compiled program.".}

import std/[jsffi, options, strutils]

import ./[measures, routines]


const SITES_MAX = 4096  ## Bound stacks held; later one counts with no name.


var  #  Hold sites, global since each wrapper adds to them.
  SITES: JsObject  ## Hold site by measure and text of stack.
  LOST: array[Measure, tuple[count, bytes: float]]  ## Hold work of stacks that found no place.



#[ Bindings ]#

proc initMap(): JsObject {.importjs: "new Map()@".}
  ## Make table by text.
proc stackText(bound: int): cstring {.importjs: """(function (bound) {
  var has_limit = Object.hasOwn(Error, 'stackTraceLimit'), limit = Error.stackTraceLimit;
  var has_reader = Object.hasOwn(Error, 'prepareStackTrace'), reader = Error.prepareStackTrace;
  var text = '', read = function (error, frames) {
    var names = '';
    for (var k = 0; k < frames.length; k += 1) names += (frames[k].getFunctionName() || '') + '\n';
    return names;
  };
  try { Error.stackTraceLimit = bound; } catch (refusal) {}
  try { Error.prepareStackTrace = read; } catch (refusal) {}
  if (Error.prepareStackTrace === read) {
    text = new Error().stack;
    if (has_reader) Error.prepareStackTrace = reader; else delete Error.prepareStackTrace;
  }
  try {
    if (has_limit) Error.stackTraceLimit = limit; else delete Error.stackTraceLimit;
  } catch (refusal) {}
  return typeof text === 'string' ? text : '';
})(#)""".}
  ## Read stack as text, with name on each line, and leave `Error` as page had it.
  ##   Chromium and Node hand frames to routine that page sets, so no place is written for each.
  ##   Page that locks this routine gets no text, since engine would write lines of other form.
  ##   Page that locks count of frames gives what stands within its own count.
proc keyOf(measure: int, text: cstring): cstring {.importjs: "(# + '|' + #)".}
  ## Join measure and stack.
proc values(map: JsObject): JsObject {.importjs: "Array.from(#.values())".}
  ## List what table holds.



#[ Sites ]#

proc startStacks*() =
  ## Forget each stack held.
  SITES = initMap()
  LOST = default(typeof(LOST))


proc noteStack*(measure: Measure; count, bytes: float) =
  ## Count work under stack that asked for it.
  let
    text = stackText(FRAMES_MAX)
    key = keyOf(ord(measure), text)
    found = SITES.get(key)
  if not found.isUndefined:
    found.count = found.count.to(float) + count
    found.bytes = found.bytes.to(float) + bytes
  elif SITES.size.to(int) < SITES_MAX:
    let site = newJsObject()
    site.measure = ord(measure)
    site.count = count
    site.bytes = bytes
    site.text = text
    discard SITES.set(key, site)
  else:
    LOST[measure].count += count
    LOST[measure].bytes += bytes



#[ Names ]#

func readSymbol*(line: string): string =
  ## Read name of routine in one line of stack, empty where line names none.
  ##   Engine can write object or outer routine before name, with dot or slash between.
  ##   Name in brackets, as `[Symbol.iterator]`, holds dot of its own, so bracket opens it.
  let
    at_place = line.find('@')
    name = if at_place < 0: line else: line[0..<at_place]
    at_bracket = name.find('[')
    start = if at_bracket < 0: name.rfind({'.', '/', ' '}) + 1 else: at_bracket
    symbol = name[start..^1]
  if symbol in ["<", "<anonymous>"]: "" else: symbol


proc readCallers*(measure: Measure): Option[seq[Caller]] =
  ## Name routines behind work of that measure.
  var callers: seq[Caller]
  let has_bytes = measure in {Measure.Copies, Measure.Allocations}
  for site in SITES.values:
    if site.measure.to(int) != ord(measure): continue
    var routines: seq[Routine]
    for line in ($site.text.to(cstring)).splitLines:
      let symbol = line.readSymbol
      if symbol.len == 0: continue
      let routine = symbol.toRoutine.get(Routine(name: symbol))
      if not routine.isShown: continue
      routines.add routine
      if routines.len == ROUTINES_MAX: break
    let bytes = if has_bytes: some(int(site.bytes.to(float))) else: none(int)
    callers.addWork(routines, int(site.count.to(float)), bytes)
  if LOST[measure].count > 0.0:
    let bytes = if has_bytes: some(int(LOST[measure].bytes)) else: none(int)
    callers.addWork(@[], int(LOST[measure].count), bytes)
  callers.sortByCount
  some(callers)

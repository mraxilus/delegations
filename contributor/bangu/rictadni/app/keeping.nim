## Keep index in storage of browser as text of index file, and read it back.
##   Page never writes over text it cannot read, since that text may be index of later version.
##     So each write asks first whether text there is one that page read or wrote last.
##       Text of that kind reads as index, so page reads it no second time.
##       Other text comes from other page of browser, and is read whole.
##     Without that, each tag would read whole index again (`PROVENANCE.md`, Profile of tag page).
##   Browser that refuses storage gives nothing on read and false on write (`browser.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/options

import tallier

import ../src/rictadni/[index, nif]
import ./[browser, profile, words]


type Warning* = object  ## Define what page says of index that storage does not keep.
  message*: Option[Message]  ## Hold message; `none` where storage keeps index.
  reason*: string  ## Hold reason that reader of index gives, where it refuses text of storage.

const KEY_INDEX* = "rictadni index"
  ## Hold key storage keeps index under, as index file holds it.

var KNOWN: cstring = ""
  ## Hold text that page read or wrote last, since each act of page reaches it.


proc readKept*(text: cstring = storedAsIs(KEY_INDEX)): tuple[index: Index, warning: Warning] =
  ## Read index out of text that storage keeps: empty where none; warning says why page cannot.
  if text.len == 0: return
  let loaded = TALLY_PAGE.stage(Work.Subcommand): ($text).readIndex
  if loaded.is_loaded:
    result.index = loaded.index
    KNOWN = text
  else:
    result.warning = Warning(message: some(Message.ProblemIndex), reason: loaded.problem)


proc keep*(index: Index): Warning =
  ## Keep index in storage; give warning where storage does not keep it.
  ##   Spelling and reading of index are code of `tagger`, so profile counts them there.
  let text = storedAsIs(KEY_INDEX)
  if text.len > 0 and KNOWN != text:
    result = text.readKept.warning
    if result.message.isSome: return
  let written = TALLY_PAGE.stage(Work.Subcommand): cstring(index.toNif)
  if store(KEY_INDEX, written): KNOWN = written
  else: result.message = some(Message.ProblemStorage)

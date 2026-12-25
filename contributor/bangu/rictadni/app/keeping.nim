## Keep index in storage of browser as text of index file, and read it back.
##   Page never writes over text it cannot read, since that text may be index of later version.
##     So each write asks first whether text there is one that page read or wrote last.
##       Text of that kind reads as index, so page reads it no second time.
##       Other text comes from other page of browser, and is read whole.
##     Tag in index of 1,000 things took 60 ms where each write read text again, and takes 15 ms
##         (median of 15, Chromium on Linux, 2026-12-25).
##   Browser that refuses storage gives nothing on read and false on write (`browser.nim`).

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/options

import ../src/rictadni/[index, nif]
import ./[browser, words]


type Warning* = object  ## Define what page says of index that storage does not keep.
  message*: Option[Message]  ## Hold message; `none` where storage keeps index.
  reason*: string  ## Hold reason that reader of index gives, where it refuses text of storage.

const KEY_INDEX* = "rictadni index"
  ## Hold key storage keeps index under, as index file holds it.

var KNOWN: tuple[key: string, text: cstring]
  ## Hold text that page read or wrote last, and its key, since each act of page reaches it.


proc readKept*(key = KEY_INDEX): tuple[index: Index, warning: Warning] =
  ## Read index storage keeps: empty where none; warning says why page cannot read text there.
  let text = storedAsIs(key)
  if text.len == 0: return
  let loaded = ($text).readIndex
  if loaded.is_loaded:
    result.index = loaded.index
    KNOWN = (key, text)
  else:
    result.warning = Warning(message: some(Message.ProblemIndex), reason: loaded.problem)


proc keep*(index: Index, key = KEY_INDEX): Warning =
  ## Keep index in storage; give warning where storage does not keep it.
  let text = storedAsIs(key)
  if text.len > 0 and (KNOWN.key != key or KNOWN.text != text):
    result = readKept(key).warning
    if result.message.isSome: return
  let written = cstring(index.toNif)
  if store(key, written): KNOWN = (key, written)
  else: result.message = some(Message.ProblemStorage)

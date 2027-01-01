## Keep index in storage of browser as text of index file, and read it back.
##   Each act that can change index asks first for text that storage holds now (`readOther`).
##     Text that page read or wrote last is its own index, so page reads it no second time.
##     Other text comes from other page of browser, and is read whole, so act goes on from it.
##     Without that, each tag would read whole index again (`PROVENANCE.md`, Profile of tag page).
##   Page never writes over text it cannot read, since that text may be index of later version.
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

var  #  Hold what page knows of text in storage, since each act of page reaches it.
  KNOWN: cstring = ""  ## Hold text that page read or wrote last.
  REFUSED: Warning  ## Hold why page cannot read text that storage holds; no message where it can.


proc readKept*(text: cstring = storedAsIs(KEY_INDEX)): tuple[index: Index, warning: Warning] =
  ## Read index out of text that storage keeps: empty where none; warning says why page cannot.
  REFUSED = Warning()
  if text.len == 0: return
  let loaded = TALLY_PAGE.stage(Work.Subcommand): ($text).readIndex
  if loaded.is_loaded:
    result.index = loaded.index
    KNOWN = text
  else:
    REFUSED = Warning(message: some(Message.ProblemIndex), reason: loaded.problem)
    result.warning = REFUSED


proc readOther*(): Option[tuple[index: Index, warning: Warning]] =
  ## Read index that other page of browser kept since page last looked; `none` where none did.
  ##   Event `storage` tells of it too, but page that stood behind button Back hears none.
  ##   Storage that somebody emptied gives `none`, so page keeps its tags and next act writes them.
  let text = storedAsIs(KEY_INDEX)
  if text.len > 0 and KNOWN != text: return some(text.readKept)
  REFUSED = Warning()


proc keep*(index: Index): Warning =
  ## Keep index in storage; give warning where storage does not keep it.
  ##   Act asked `readOther` first, so text there is one of page, or one that page cannot read.
  ##   Spelling of index is code of `tagger`, so profile counts it there.
  if REFUSED.message.isSome: return REFUSED
  let written = TALLY_PAGE.stage(Work.Subcommand): cstring(index.toNif)
  if store(KEY_INDEX, written): KNOWN = written
  else: result.message = some(Message.ProblemStorage)

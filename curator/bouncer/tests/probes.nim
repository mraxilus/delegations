## Do once what reader of stored data waits on bouncer for, so `koch check-costs` can count it.
##   Each identifier here is fixed text, so probe does same work in each run.

{.experimental: "strictFuncs".}

import std/options
import ../../../contributor/common/tallier/src/tallier/probes
import ../src/bouncer


type Row {.typeid: "row".} = object  ## Define what identifiers name.


const  #  Fix texts that probes read: identifier that holds, and ones whose prefix or end fails.
  IDENTIFIER = "row_01h455vb4pex5vsknk084sn02q"  ## Hold identifier, as row of file does.
  STRANGER = "user_01h455vb4pex5vsknk084sn02q"  ## Hold identifier of other type.
  BROKEN = "row_01h455vb4pex5vsknk084sn02u"  ## Hold letter that alphabet lacks, at its end.


var READ = 0  ## Hold count read, so compiler drops no probe; mutable since probes write it.


proc readIdentifier() {.apart.} = READ += int(IDENTIFIER.toTypeId(Row).isSome)
  ## Read identifier of one field of stored row.


proc refuseStranger() {.apart.} = READ += int(STRANGER.flaw(Row).isSome)
  ## Refuse identifier of other type.


proc refuseBroken() {.apart.} = READ += int(BROKEN.flaw(Row).isSome)
  ## Refuse identifier whose last character is none of alphabet.


proc writeIdentifier() {.apart.} = READ += len($IDENTIFIER.toTypeId(Row).get)
  ## Read identifier and write it again, as row that moves between files takes it.


readIdentifier()
refuseStranger()
refuseBroken()
writeIdentifier()
if READ != 3 + IDENTIFIER.len: quit "Each probe must read its identifier."

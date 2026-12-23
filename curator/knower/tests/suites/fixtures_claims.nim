## Hold fixture of log of claims: delegate of short name.
##   Delegate of short name, as `s1`, takes UUID that spells name, so key of row reads it.
##     Key derives from fields of row (#1442), so suite can no longer write `s1` as key.

{.experimental: "strictFuncs".}

import std/[options, strutils]
import ../../src/knower/claims_log


func uuidNamed*(name: string): string =
  ## Name delegate of short name, as `s1`, by UUIDv5 whose last group spells name in hex.
  "00000000-0000-5000-8000-" & name.toHex.toLowerAscii.align(12, '0')


func idNamed*(name: string): TypeId[Delegate] =
  ## Name delegate of short name as TypeID of its type, as row holds it.
  TypeId[Delegate](uuid: name.uuidNamed.toUuid.get)


func keyNamed*(key: string): string =
  ## Write key whose delegate is short name, as `s1/c/1/STATE_HIT`, as row derives it (#1442).
  let parts = key.split('/')
  (@[parts[0].uuidNamed] & parts[1 .. ^1]).join("/")

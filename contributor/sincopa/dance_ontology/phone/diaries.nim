## Keep what app, phone and bands did, in lines that person can copy for whoever mends them.
##
##   Lines are for that reader alone, and no program reads them (Article XIII.2).
##   Oldest ones go once text is long, since message that person sends holds only so much.

{.experimental: "strictFuncs".}

import std/[math, strformat, strutils]


type Diary* = object  ## Define lines that app keeps.
  text*: string
  fresh*: string  ## Hold lines that disk has not got yet.
  origin*: int64  ## Hold milliseconds of day at moment nought of phone, in time of place.


const LETTERS_MOST = 60_000  ## Keep so many letters: some hours of one band.


func trim(diary: var Diary) =
  ## Drop oldest lines where text is too long.
  if diary.text.len <= LETTERS_MOST: return
  let cut = diary.text.find('\n', diary.text.len - LETTERS_MOST)
  diary.text = diary.text[cut + 1 .. ^1]


func add*(diary: var Diary, lines: string) =
  ## Put lines of earlier day before all that comes.
  diary.text.add lines
  diary.trim


func note*(diary: var Diary; at: uint64; line: string) =
  ## Keep line with time of day.
  const day = 24 * 3_600_000
  let
    millis = floorMod(diary.origin + int64(at div 1_000_000), day)
    (hour, minute) = (millis div 3_600_000, millis div 60_000 mod 60)
    (second, rest) = (millis div 1000 mod 60, millis mod 1000)
    whole = &"{hour:02}:{minute:02}:{second:02}.{rest:03} {line}\n"
  diary.text.add whole
  diary.fresh.add whole
  diary.trim

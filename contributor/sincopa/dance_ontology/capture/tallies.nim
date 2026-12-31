## Say of each packet of band whether it is next one, late one, copy, or first of band anew.
##
##   |---------|------------------------------------------------------------------|
##   | Code    | Meaning                                                          |
##   |---------|------------------------------------------------------------------|
##   | Coming  | what packet is to those that came before it                      |
##   | Tally   | number and tick of last packets of band, and how many never came |
##   | tell    | what packet is, which tally then knows too                       |
##   | isBlank | whether nothing came yet                                         |
##   | restart | count from next packet on, as recording starts                   |
##   | gaps    | oldest packets that never came, from some number on              |
##   |---------|------------------------------------------------------------------|
##
##   Band numbers its packets and stamps each one, both from nought as it wakes.
##     So number and tick together say whether band woke anew.
##   Band sends its last few again after link broke (`bands.REWIND`).
##     Radio may have lost some of those and brought later ones.
##       So packet that comes behind others is copy, or one that never came before.
##       First real band lost every second packet that it sent in heap, measured 2026-12-28.
##   Page and reader of recording both ask here, so both count same packets as lost.
##   Hot path: each packet, 14 times each second for each band; allocates nothing.
##     Constant for next packet, and linear in width of gap for late one.
##   Cost: band that woke anew, and was first heard past number and tick of its last packet, counts
##       as band that was away. It must then have been awake for longer than before.

{.experimental: "strictFuncs".}

import std/options

import ./bands


const KEPT = 512'u32  ## Keep so many last packets: 37 seconds, and band holds 30 at most.


type
  Coming* {.pure.} = enum  ## Define what packet is to those that came before it.
    Next,  ## Say that it follows them, over gap where some are missing.
    Late,  ## Say that it closes part of gap.
    Copy,  ## Say that it came before.
    Early,  ## Say that band took it before count began, so it belongs to nothing that is counted.
    Anew  ## Say that it is first one that tally knows of, since band woke.

  Tally* = object  ## Define what came from one band.
    lost*: int  ## Count packets that never came, over each time that band was awake.
    first, last: uint32  ## Hold number of first and of latest packet since band woke.
    floor: uint32  ## Hold number from which packets count; nought where each one does.
    kept: array[int(KEPT), Option[tuple[sequence: uint32, tick: uint64]]]
      ## Hold last packets, each at its number modulo length.


func find(tally: Tally, sequence: uint32): Option[uint64] =
  ## Find tick of packet with this number, or none where it did not come or is long gone.
  let kept = tally.kept[int(sequence mod KEPT)]
  if kept.isSome and kept.get.sequence == sequence: some(kept.get.tick) else: none(uint64)


func isBlank*(tally: Tally): bool = tally.find(tally.last).isNone
  ## Say whether no packet came yet, since latest one is always kept.


func latest*(tally: Tally): uint32 = tally.last
  ## Get number of latest packet, which is nought where none came.


func restart*(tally: var Tally) =
  ## Count from next packet on, as recording starts now.
  ##   Gap that is open already may close later, with packets that recording never knew of.
  tally.lost = 0
  if not tally.isBlank: tally.floor = tally.last + 1


func isLate(tally: Tally; sequence: uint32; tick: uint64): bool =
  ## Say whether packet that never came fits between ticks of those on either side of it.
  if tally.last - sequence >= KEPT: return false
  var after = sequence + 1
  while tally.find(after).isNone: inc after  # Loop ends at latest one, which is kept.
  if tick >= tally.find(after).get: return false
  if sequence < tally.first: return tally.first - sequence <= REWIND
  for before in countdown(sequence - 1, max(tally.first, tally.last - min(tally.last, KEPT - 1))):
    let told = tally.find(before)
    if told.isSome: return told.get < tick
  true


func tell*(tally: var Tally; sequence: uint32; tick: uint64): Coming =
  ## Take packet with this number, whose first reading band took at this tick.
  let told = tally.find(sequence)
  result =
    if tally.isBlank: Coming.Anew
    elif sequence > tally.last:
      if tick > tally.find(tally.last).get: Coming.Next else: Coming.Anew
    elif told.isSome:
      if told.get == tick: Coming.Copy else: Coming.Anew
    elif tally.isLate(sequence, tick): Coming.Late
    else: Coming.Anew
  if result in {Coming.Copy, Coming.Late} and sequence < tally.floor: result = Coming.Early

  # Count gap that packet opens, or its part of gap that it closes.
  case result
  of Coming.Copy, Coming.Early: return
  of Coming.Next:
    tally.lost += int(sequence - tally.last) - 1
    tally.last = sequence
  of Coming.Late:
    if sequence > tally.first: dec tally.lost
    else:
      tally.lost += int(tally.first - sequence) - 1
      tally.first = sequence
  of Coming.Anew:
    tally = Tally(lost: tally.lost, first: sequence, last: sequence)
  tally.kept[int(sequence mod KEPT)] = some((sequence: sequence, tick: tick))


func gaps*(tally: Tally, start: uint32): Gaps =
  ## Find oldest packets that never came, among those that tally keeps and from this number on.
  ##   Mask of nought says that there is none.
  if tally.isBlank: return
  var first = max([start, tally.first, tally.floor, tally.last - min(tally.last, KEPT - 1)])
  while first < tally.last and tally.find(first).isSome: inc first
  result.first = first
  for i in 0'u32 ..< min(64'u32, tally.last - min(first, tally.last)):
    if tally.find(first + i).isNone: result.mask = result.mask or (1'u64 shl i)

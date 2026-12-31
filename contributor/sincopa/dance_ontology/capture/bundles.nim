## Hold one program of Nano as each of its two slots takes it.
##
##   |----------|--------------------------------------------------------------------|
##   | Code     | Meaning                                                            |
##   |----------|--------------------------------------------------------------------|
##   | Bundle   | program built for each slot, with head of both                     |
##   | piece    | bytes of one of them                                               |
##   | toBytes  | bundle as one file, which app carries                              |
##   | toBundle | bundle of that file, or none where it is no such file              |
##   |----------|--------------------------------------------------------------------|
##
##   Program runs only where linker laid it, so band takes image that was built for its free slot
##       (`slots`).
##   File says how long first image is, and then holds both.

{.experimental: "strictFuncs".}

import std/options

import ./[packets, pieces, slots, updates]


type Bundle* = object  ## Define one program for both slots.
  heads*: array[Slot, Head]
  bytes: seq[byte]
  starts: array[Slot, int]  ## Hold where each image begins.


const BYTES_LENGTH = 4  ## Count bytes in which file says how long its first image is.


func initBundle*(images: array[Slot, seq[byte]], number: uint32): Bundle =
  ## Lay both files of linker together, and fill last word of each as blank memory is.
  for slot in Slot:
    result.starts[slot] = result.bytes.len
    result.bytes.add images[slot]
    while result.bytes.len mod 4 != 0: result.bytes.add 0xFF
    template inner: untyped = result.bytes.toOpenArray(result.starts[slot], result.bytes.high)
      ## Alias image.
    result.heads[slot] = Head(
      model: Model.NanoFirst, program: number, length: uint32(inner.len), checksum: inner.checksum)


func isEmpty*(bundle: Bundle): bool = bundle.bytes.len == 0
  ## Say whether nobody brought program.


func piece*(bundle: Bundle; slot: Slot; place, count: uint32): seq[byte] =
  ## Get bytes of image for this slot, from this place on.
  let start = bundle.starts[slot] + int(place)
  @(bundle.bytes.toOpenArray(start, start + int(count) - 1))


func toBytes*(bundle: Bundle): seq[byte] =
  ## Write bundle as one file.
  for k in 0..<BYTES_LENGTH:
    result.add uint8((bundle.heads[Slot.First].length shr (8 * k)) and 0xFF)
  result.add bundle.bytes


func toBundle*(bytes: openArray[byte], number: uint32): Option[Bundle] =
  ## Read bundle of file, for program of this number.
  if bytes.len < BYTES_LENGTH: return
  let middle = BYTES_LENGTH + int(bytes.toNumber(0))
  if middle notin BYTES_LENGTH + 1 ..< bytes.len: return
  let images = [
    Slot.First: @(bytes.toOpenArray(BYTES_LENGTH, middle - 1)),
    Slot.Second: @(bytes.toOpenArray(middle, bytes.high))]
  some(initBundle(images, number))

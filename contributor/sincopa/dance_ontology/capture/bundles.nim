## Hold one program of Nano as each of its two slots takes it.
##
##   |----------|--------------------------------------------------------------------|
##   | Code     | Meaning                                                            |
##   |----------|--------------------------------------------------------------------|
##   | Program  | file that app carries, as `bundles.proto` has it                   |
##   | Bundle   | program built for each slot, with head of both                     |
##   | piece    | bytes of one of them                                               |
##   | toBytes  | bundle as that file                                                |
##   | toBundle | bundle of that file, or none where it is no such file              |
##   |----------|--------------------------------------------------------------------|
##
##   Program runs only where linker laid it, so band takes image that was built for its free slot
##       (`slots`).
##   File says number of its program itself, so app never sends old one under new number.

{.experimental: "strictFuncs".}

import std/options

import ./[forms, packets, pieces, slots, updates]


type
  Program* = object  ## Define file that brings program, field by field as its schema has it.
    number*: uint32
    first*, second*: seq[byte]

  Bundle* = object  ## Define one program for both slots.
    heads*: array[Slot, Head]
    images: array[Slot, seq[byte]]


func initBundle*(images: array[Slot, seq[byte]], number: uint32): Bundle =
  ## Take both files of linker, and fill last word of each as blank memory is.
  result.images = images
  for slot, image in result.images.mpairs:
    while image.len mod 4 != 0: image.add 0xFF
    result.heads[slot] = Head(
      model: Model.NanoFirst, program: number, length: uint32(image.len), checksum: image.checksum)


func number*(bundle: Bundle): uint32 = bundle.heads[Slot.First].program
  ## Get number of program, which both images share; nought where nobody brought one.


func isEmpty*(bundle: Bundle): bool = bundle.number == 0
  ## Say whether nobody brought program.


func piece*(bundle: Bundle; slot: Slot; place, count: uint32): seq[byte] =
  ## Get bytes of image for this slot, from this place on.
  @(bundle.images[slot].toOpenArray(int(place), int(place + count) - 1))


func toBytes*(bundle: Bundle): seq[byte] =
  ## Write bundle as one file.
  Program(
    number: bundle.number, first: bundle.images[Slot.First], second: bundle.images[Slot.Second]
  ).toForm


func toBundle*(bytes: openArray[byte]): Option[Bundle] =
  ## Read bundle of file.
  let program = bytes.toThing(Program).get(Program())
  if program.number == 0 or program.first.len == 0 or program.second.len == 0: return
  some(initBundle([Slot.First: program.first, Slot.Second: program.second], program.number))

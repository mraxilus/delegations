## Hold program that goes to band to what band tells: where to go on, and when to give up.

{.experimental: "strictFuncs".}

import std/[options, unittest]

import protobuf_serialization

import ../../capture/[bundles, slots, updates]
import ../../phone/[renewals, stand_ins]
from ../../capture/bundles_schema as schema import nil


const
  BUNDLE = initBundle(2 * int(BYTES_PIECE) + 3, 8)
    ## Bring program of two pieces and three bytes, which last word fills up to four.


func tell(standing: Standing, next = 0): seq[uint8] =
  ## Write what band tells whose second slot is free: how it stands, and how many bytes came.
  @[uint8(ord(standing)), uint8(next and 0xFF), uint8(next shr 8), 0, 0, uint8(ord(Slot.Second))]


suite "Internal: Renewals":
  test "each message goes on where band stands, and never where phone thinks":
    var renewal: Renewal
    renewal.want BUNDLE
    check renewal.next(BUNDLE).len == 0  # Band has to say first which slot is free.
    renewal.told Standing.None.tell
    check renewal.slot == Slot.Second
    check renewal.next(BUNDLE) == @[uint8(ord(Act.Begin))] & @(BUNDLE.heads[Slot.Second].toBytes)
    renewal.written
    check renewal.next(BUNDLE).len == 0  # Band has to tell first.
    renewal.told Standing.Taking.tell(int(BYTES_PIECE))
    check renewal.next(BUNDLE).len == int(BYTES_PIECE) + 5 and renewal.place == BYTES_PIECE
    check renewal.next(BUNDLE)[5..^1] == BUNDLE.piece(Slot.Second, BYTES_PIECE, BYTES_PIECE)
    renewal.written
    check renewal.next(BUNDLE).len == 4 + 5
    renewal.broke
    renewal.told Standing.Taking.tell(int(BYTES_PIECE))
    renewal.written
    renewal.told Standing.Taking.tell(4)
    check renewal.place == 4 and renewal.stage == Stage.Sending


  test "program that comes broken is sent three times, and refusal waits for button":
    var renewal: Renewal
    renewal.want BUNDLE
    for attempt in 1..3:
      renewal.told Standing.None.tell
      check renewal.stage == Stage.Chosen
      renewal.written
      renewal.told Standing.Taking.tell(int(renewal.length))
      check renewal.next(BUNDLE) == [uint8(ord(Act.End))]
      renewal.written
      renewal.told Standing.Broken.tell(4)
    check renewal.stage == Stage.Failed and not renewal.isBusy

    renewal.want BUNDLE
    renewal.told Standing.None.tell
    renewal.written
    renewal.told Standing.Refused.tell
    check renewal.stage == Stage.Refused and not renewal.isBusy
    renewal.broke  # Button breaks link, and next one asks again.
    check renewal.stage == Stage.Wanted


  test "band that never says which slot is free gets nothing, and update is given up":
    for bytes in [@[], Standing.None.tell[0..4], Standing.None.tell[0..4] & 2'u8]:
      var renewal: Renewal
      renewal.want BUNDLE
      for attempt in 1..3:
        check renewal.stage == Stage.Wanted and renewal.next(BUNDLE).len == 0
        renewal.told bytes
      check renewal.stage == Stage.Failed


  test "bundle is one file, which comes back whole by its schema, and no other file is one":
    let
      bytes = BUNDLE.toBytes
      told = Protobuf.decode(bytes, schema.Program)
    check bytes.toBundle == some(BUNDLE) and BUNDLE.number == 8
    check told.number == 8 and told.first.len == int(BUNDLE.heads[Slot.First].length)
    check told.second == BUNDLE.piece(Slot.Second, 0, BUNDLE.heads[Slot.Second].length)
    for cut in 0..<bytes.len: check bytes[0..<cut].toBundle.isNone
    # Program of cable is no bundle: it opens with end of stack, and then where code begins.
    check (@[uint8(0), 0, 4, 32, 1, 1, 1, 0] & newSeq[uint8](4_000)).toBundle.isNone
    check newSeq[uint8](4_000).toBundle.isNone

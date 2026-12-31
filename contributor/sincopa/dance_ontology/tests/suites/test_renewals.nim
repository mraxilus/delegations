## Hold program that goes to band to what band tells: where to go on, and when to give up.

{.experimental: "strictFuncs".}

import std/unittest

import ../../capture/updates
import ../../phone/renewals


func tell(standing: Standing, next = 0): seq[uint8] =
  ## Write what band tells: how it stands, and how many bytes came.
  @[uint8(ord(standing)), uint8(next and 0xFF), uint8(next shr 8), 0, 0]


suite "Internal: Renewals":
  test "each message goes on where band stands, and never where phone thinks":
    let
      program = newSeq[byte](2 * int(BYTES_PIECE) + 3)
      head = Head(program: 7, length: uint32(program.len))
    var renewal: Renewal
    renewal.want head
    check renewal.next(program)[0] == uint8(ord(Act.Begin))
    renewal.written
    check renewal.next(program).len == 0  # Band has to tell first.
    renewal.told Standing.Taking.tell(int(BYTES_PIECE))
    check renewal.next(program).len == int(BYTES_PIECE) + 5 and renewal.place == BYTES_PIECE
    renewal.written
    check renewal.next(program).len == 3 + 5
    renewal.broke
    renewal.written
    renewal.told Standing.Taking.tell(1)
    check renewal.place == 1 and renewal.stage == Stage.Sending


  test "program that comes broken is sent three times, and refusal waits for button":
    var renewal: Renewal
    renewal.want Head(program: 7, length: 4)
    for attempt in 1..3:
      check renewal.stage == Stage.Wanted
      renewal.written
      renewal.told Standing.Taking.tell(4)
      check renewal.next([1'u8, 2, 3, 4]) == [uint8(ord(Act.End))]
      renewal.written
      renewal.told Standing.Broken.tell(4)
    check renewal.stage == Stage.Failed and not renewal.isBusy

    renewal.want Head(program: 7, length: 4)
    renewal.written
    renewal.told Standing.Refused.tell
    check renewal.stage == Stage.Refused and not renewal.isBusy
    renewal.broke  # Button breaks link, and next one asks again.
    check renewal.stage == Stage.Wanted

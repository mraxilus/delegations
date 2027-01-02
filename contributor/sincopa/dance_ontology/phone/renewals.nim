## Give band its next program over radio, one message at time, over links that break.
##
##   |----------|----------------------------------------------------------------------|
##   | Code     | Meaning                                                              |
##   |----------|----------------------------------------------------------------------|
##   | Stage    | how far that is                                                      |
##   | Renewal  | program that band gets, and how much of it band has                  |
##   | next     | what to write to band now, or that it should tell how far it is      |
##   | written  | take that band has last message                                      |
##   | told     | take what band tells of itself                                       |
##   | broke    | take that link broke, so next one goes on                            |
##   | ran      | take which program band runs                                         |
##   |----------|----------------------------------------------------------------------|
##
##   Band takes program for two minutes after hand pressed its button, and refuses it otherwise.
##     So refusal is no fault: person presses button, band starts anew, and link that follows asks.
##   Band says first which of its two slots is free, since each takes image of its own (`bundles`).
##   Band keeps what came, and tells where to go on, so nothing here trusts its own count.
##   Program that comes changed is sent anew few times, and then given up.
##   Band goes back to its old program where new one breaks, and its next packets tell so.

{.experimental: "strictFuncs".}

import ../capture/[bundles, slots, updates]


type
  Stage* {.pure.} = enum  ## Define how far renewal is.
    None,
    Wanted,  ## Ask band which slot is free.
    Chosen, Begun, Sending, Ended,
    Refused,  ## Say that person should press button of band.
    Whole,  ## Say that band starts program now.
    Failed

  Renewal* = object  ## Define program that band gets, and how much of it band has.
    stage*: Stage
    slot*: Slot  ## Hold where band puts it.
    place*: uint32  ## Count bytes that band has.
    heads: array[Slot, Head]
    is_left: bool  ## Say that band has gone to start new program.
    tries: int


const TRIES = 3  ## Send program so many times before it is given up.


func want*(renewal: var Renewal, bundle: Bundle) =
  ## Give band this program from now on.
  renewal = Renewal(stage: Stage.Wanted, heads: bundle.heads)


func length*(renewal: Renewal): uint32 = renewal.heads[renewal.slot].length
  ## Count bytes that band gets.


func isBusy*(renewal: Renewal): bool =
  ## Say whether renewal has message for band now.
  renewal.stage in {Stage.Wanted, Stage.Chosen, Stage.Begun, Stage.Sending, Stage.Ended}


func next*(renewal: Renewal, bundle: Bundle): seq[uint8] =
  ## Get message to write to band, or none where band should tell how it stands.
  case renewal.stage
  of Stage.Chosen: result = @[uint8(ord(Act.Begin))] & @(renewal.heads[renewal.slot].toBytes)
  of Stage.Sending:
    if renewal.place >= renewal.length: return @[uint8(ord(Act.End))]
    let count = min(uint32(BYTES_PIECE), renewal.length - renewal.place)
    result.add uint8(ord(Act.Piece))
    for shift in countup(0, 24, 8): result.add uint8((renewal.place shr shift) and 0xFF)
    result.add bundle.piece(renewal.slot, renewal.place, count)
  of Stage.None, Stage.Wanted, Stage.Begun, Stage.Ended, Stage.Refused, Stage.Whole, Stage.Failed:
    discard


func written*(renewal: var Renewal) =
  ## Take that band has message that `next` gave.
  case renewal.stage
  of Stage.Chosen: renewal.stage = Stage.Begun
  of Stage.Sending:
    if renewal.place >= renewal.length: renewal.stage = Stage.Ended
    else: renewal.place = min(renewal.place + BYTES_PIECE, renewal.length)
  of Stage.None, Stage.Wanted, Stage.Begun, Stage.Ended, Stage.Refused, Stage.Whole, Stage.Failed:
    discard


func told*(renewal: var Renewal, bytes: openArray[uint8]) =
  ## Take what band tells of itself: how it stands, how many bytes came, and which slot is free.
  if renewal.stage notin {Stage.Wanted, Stage.Begun, Stage.Ended}: return
  let
    is_whole = bytes.len == 6 and bytes[0] <= uint8(ord(Standing.high)) and
      bytes[5] <= uint8(ord(Slot.high))
    standing = if is_whole: Standing(bytes[0]) else: Standing.None
  if renewal.stage == Stage.Wanted and is_whole:
    (renewal.slot, renewal.stage) = (Slot(bytes[5]), Stage.Chosen)
    return
  case standing
  of Standing.Refused: renewal.stage = Stage.Refused
  of Standing.Whole: renewal.stage = Stage.Whole
  of Standing.Taking:
    renewal.place = bytes.toNumber(1)  # Band knows, also where last message never came.
    renewal.stage = Stage.Sending
  of Standing.None, Standing.Broken:
    inc renewal.tries
    renewal.stage = if renewal.tries < TRIES: Stage.Wanted else: Stage.Failed


func broke*(renewal: var Renewal) =
  ## Take that link broke: next one asks band again, and band goes on where it stands.
  if renewal.isBusy or renewal.stage == Stage.Refused: renewal.stage = Stage.Wanted
  elif renewal.stage == Stage.Whole: renewal.is_left = true


func ran*(renewal: var Renewal, program: uint32) =
  ## Take which program band runs, as each of its packets tells.
  ##   Band that runs new one is done, whatever phone last heard of it.
  ##     Band starts that by itself, so link can break before anybody reads that all came.
  if renewal.stage == Stage.None: return
  if program == renewal.heads[renewal.slot].program: renewal = Renewal()
  elif renewal.stage == Stage.Whole and renewal.is_left: renewal.stage = Stage.Failed

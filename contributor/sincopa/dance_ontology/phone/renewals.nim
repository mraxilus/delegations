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
##   |----------|----------------------------------------------------------------------|
##
##   Band takes program for two minutes after hand pressed its button, and refuses it otherwise.
##     So refusal is no fault: person presses button, band starts anew, and link that follows asks.
##   Band keeps what came, and tells where to go on, so nothing here trusts its own count.
##   Program that comes changed is sent anew few times, and then given up.

{.experimental: "strictFuncs".}

import ../capture/updates


type
  Stage* {.pure.} = enum  ## Define how far renewal is.
    None, Wanted, Begun, Sending, Ended,
    Refused,  ## Say that person should press button of band.
    Whole,  ## Say that band puts program in place now, and starts anew.
    Failed

  Renewal* = object  ## Define program that band gets, and how much of it band has.
    stage*: Stage
    head*: Head
    place*: uint32  ## Count bytes that band has.
    tries: int


const TRIES = 3  ## Send program so many times before it is given up.


func want*(renewal: var Renewal, head: Head) = renewal = Renewal(stage: Stage.Wanted, head: head)
  ## Give band this program from now on.


func isBusy*(renewal: Renewal): bool =
  ## Say whether renewal has message for band now.
  renewal.stage in {Stage.Wanted, Stage.Begun, Stage.Sending, Stage.Ended}


func next*(renewal: Renewal, program: openArray[byte]): seq[uint8] =
  ## Get message to write to band, or none where band should tell how far it is.
  case renewal.stage
  of Stage.Wanted: result = @[uint8(ord(Act.Begin))] & @(renewal.head.toBytes)
  of Stage.Sending:
    if renewal.place >= renewal.head.length: return @[uint8(ord(Act.End))]
    let last = min(renewal.place + BYTES_PIECE, renewal.head.length)
    result.add uint8(ord(Act.Piece))
    for shift in countup(0, 24, 8): result.add uint8((renewal.place shr shift) and 0xFF)
    result.add program.toOpenArray(int(renewal.place), int(last) - 1)
  of Stage.None, Stage.Begun, Stage.Ended, Stage.Refused, Stage.Whole, Stage.Failed: discard


func written*(renewal: var Renewal) =
  ## Take that band has message that `next` gave.
  case renewal.stage
  of Stage.Wanted: renewal.stage = Stage.Begun
  of Stage.Sending:
    if renewal.place >= renewal.head.length: renewal.stage = Stage.Ended
    else: renewal.place = min(renewal.place + BYTES_PIECE, renewal.head.length)
  of Stage.None, Stage.Begun, Stage.Ended, Stage.Refused, Stage.Whole, Stage.Failed: discard


func told*(renewal: var Renewal, bytes: openArray[uint8]) =
  ## Take what band tells of itself: how it stands, and how many bytes came.
  if renewal.stage notin {Stage.Begun, Stage.Ended}: return
  let standing =
    if bytes.len == 5 and bytes[0] <= uint8(ord(Standing.high)): Standing(bytes[0])
    else: Standing.None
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

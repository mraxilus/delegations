## Say what page and core of app tell each other, as objects that both compile.
##
##   |---------|---------------------------------------------------------------------|
##   | Code    | Meaning                                                             |
##   |---------|---------------------------------------------------------------------|
##   | Ask     | what person wants, or that page only looks                          |
##   | Sight   | all that page shows, which answers each ask                         |
##   | toLine  | bytes as letters, which cross from page to app as string            |
##   | toBytes | those bytes again                                                   |
##   |---------|---------------------------------------------------------------------|
##
##   Page runs in view of browser and core in library, and only strings pass between them.
##     Kotlin hands each string on and reads none, so form of both stands here alone.
##   Core says what happened by `Notice`, and page finds words for it (Article XIII).

{.experimental: "strictFuncs".}

import ../capture/bands


type
  Want* {.pure.} = enum  ## Define what person can want of app.
    Look,  ## Ask how things stand, and want nothing.
    Start, Stop,
    Save,  ## Save without waiting for what bands still hold.
    Film, Widen,
    Search,  ## Look for bands around, or stop looking.
    Join, Remove, Wear,
    Rest,  ## Let bands sleep so many minutes after they lost phone.
    Place,  ## Keep where phone is, or keep it out of recording.
    Copy, Forget,  ## Copy log of app, or start it anew.
    Renew  ## Give band newer program.

  Ask* = object  ## Define what page asks of core.
    want*: Want
    address*: string  ## Name band that it is about.
    number*: int  ## Hold limb, minutes, or one for on and nought for off.

  Phase* {.pure.} = enum  ## Define how recording stands.
    Idle, Starting, Recording, Waiting, Saving

  Standing* {.pure.} = enum  ## Define how band stands to phone.
    None, Joining, Linked, Broken

  Renewing* {.pure.} = enum  ## Define how program of band stands.
    None, Older, Sending, Refused, Waiting, Whole, Failed

  Notice* {.pure.} = enum  ## Define what app tells person of once.
    None, NoRadio, NoLocation, NoAnswer, Refused, Full, Broke, NoCamera, FilmBroke, SoundBroke,
    FileBroke, FileCut

  Sent* = object  ## Define packet that page has not seen, for its picture.
    packet*: seq[byte]

  Worn* = object  ## Define band that person chose, as page shows it.
    address*, name*: string
    limb*: Limb
    standing*: Standing
    is_live*: bool
    lost*: int
    behind*: int  ## Hold milliseconds.
    loud*: int  ## Hold how strongly phone hears it, in decibels under milliwatt.
    renewing*: Renewing
    share*: int  ## Hold hundredths of program that band has.
    came*: int  ## Count packets.
    sent*: seq[Sent]

  Heard* = object  ## Define band that answers search, and nobody chose yet.
    address*, name*: string
    limb*: Limb  ## Hold where it was worn last.
    is_near*: bool

  Ended* = object  ## Define how band did in recording that ended last.
    limb*: Limb
    came*, breaks*, longest*: int  ## Count packets and breaks, and hold longest silence, in ms.

  Sight* = object  ## Define all that page shows.
    phase*: Phase
    is_on*: bool  ## Say whether Bluetooth is on.
    seconds*: int
    quiet*: int  ## Hold how far sound stands under full scale, in decibels.
    battery*: int
    megabytes*: int
    is_filming*, is_wide*, is_widenable*, is_searching*, is_placed*: bool
    films*, pictures*: int
    minutes*: int
    others*: int  ## Count devices that search heard and that are no band.
    muted*: int  ## Count seconds of sound that Android muted.
    name*: string  ## Hold name of recording that runs, or that ended last.
    notice*: Notice
    detail*: string  ## Hold what broke, as system words it.
    ended*: seq[Ended]
    worn*: seq[Worn]
    heard*: seq[Heard]


func toText*(bytes: openArray[byte]): string =
  ## Turn bytes into text of same bytes.
  for value in bytes: result.add char(value)


when defined(js):
  # Letter of value nought can end string on its way through browser, so letters start at 256.
  func toLine*(bytes: seq[byte]): cstring {.
    importjs: "Array.from(#, (value) => String.fromCharCode(256 + value)).join('')"
  .}
    ## Turn bytes into letters, one for each, as `Screen.kt` does.

  func toBytes*(line: cstring): seq[byte] {.
    importjs: "Array.from(#, (letter) => letter.charCodeAt(0) & 255)"
  .}
    ## Turn those letters into bytes again.

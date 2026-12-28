## Hold every word that recorder shows, by message and language (Article XIII.1).
##   Rows are grouped by place that shows them, since reader of table looks for them there.
##   Page has one language, so nothing here chooses one yet.

{.experimental: "strictFuncs".}

import std/strformat

import ../capture/bands


type  #  Define words of page by message and language.
  Language* {.pure.} = enum  ## Define languages that page shows, each by its tag of BCP 47.
    English = "en"

  Message* {.pure.} = enum  ## Define each message that holds no value.
    # Title, and steps from bands to file.
    Recorder, Lede, StepConnect, StepFilm, StepClap, StepDance, StepSend,
    # What stops page before anything can start.
    NoInterface, NoRadio,
    # Recording as whole.
    Start, Stop, SaveNow, SaveAgain, NeedsBand, KeepOpen, WaitsForBands,
    # Card of one limb.
    Connect, Remove, WornOn, NoBand, Joining, WaitsForPackets, Broken, NoneLost, UpToDate,
    CatchingUp,
    # What went wrong as band was asked for.
    ChoseNone, AlreadyWorn, JoinFailed,
    # Sets of four limbs.
    Wearing, WristsOfBoth, LeadAlone,
    # Names of limbs, and what strip draws.
    LeadWristLeft, LeadWristRight, FollowWristLeft, FollowWristRight,
    LeadAnkleLeft, LeadAnkleRight, FollowAnkleLeft, FollowAnkleRight, Turn, Sound

  Words = array[Language, string]  ## Define words of one message in each language.

const
  LUT_WORDS_BY_MESSAGE*: array[Message, Words] = [
    Message.Recorder: [Language.English: "Recorder"],
    Message.Lede: [Language.English: "Records how each limb moves and how loud the room is, " &
        "from up to four bands. No sound that anyone could listen to is kept."],
    Message.StepConnect: [Language.English: "Give a band power, then connect it below. Its light " &
        "takes the colour of its card, so strap it where the card says."],
    Message.StepFilm: [Language.English: "Put one phone on a stand where it sees you both " &
        "whole, and leave it there. The other one may move. Start both filming."],
    Message.StepClap: [Language.English: "Start recording, and stand still for 5 seconds. Then " &
        "clap three times where both phones see your hands."],
    Message.StepDance: [Language.English: "Dance."],
    Message.StepSend: [Language.English: "Stop and save. Send the file with both films."],
    Message.NoInterface: [Language.English: "This browser cannot reach Bluetooth from a page. " &
        "Open this file in Chrome or Edge on a computer, or in Chrome on an Android phone."],
    Message.NoRadio: [Language.English: "Bluetooth is off, or this computer has none. " &
        "Switch it on, then load this page again."],
    Message.Start: [Language.English: "Start recording"],
    Message.Stop: [Language.English: "Stop and save"],
    Message.SaveNow: [Language.English: "Save without waiting"],
    Message.SaveAgain: [Language.English: "Save it again"],
    Message.NeedsBand: [Language.English: "Connect a band first."],
    Message.KeepOpen: [Language.English: "Keep this page open and in front until you stop."],
    Message.WaitsForBands: [Language.English: "Waiting for what a band still holds. Bring each " &
        "band near. The file is saved when all of it is here."],
    Message.Connect: [Language.English: "Connect a band"],
    Message.Remove: [Language.English: "Remove"],
    Message.WornOn: [Language.English: "Worn on"],
    Message.NoBand: [Language.English: "No band yet"],
    Message.Joining: [Language.English: "Connecting"],
    Message.WaitsForPackets: [Language.English: "Connected, and waiting for its first readings"],
    Message.Broken: [Language.English: "Out of reach. The band keeps half a minute, and this " &
        "page tries again each second."],
    Message.NoneLost: [Language.English: "nothing lost"],
    Message.UpToDate: [Language.English: "up to date"],
    Message.CatchingUp: [Language.English: "catching up"],
    Message.ChoseNone: [Language.English: "No band was chosen."],
    Message.AlreadyWorn: [Language.English: "That band is on another card already."],
    Message.JoinFailed: [Language.English: "That band did not answer. Hold it closer, and " &
        "connect it again."],
    Message.Wearing: [Language.English: "Bands on"],
    Message.WristsOfBoth: [Language.English: "the wrists of both"],
    Message.LeadAlone: [Language.English: "the lead alone, wrists and ankles"],
    Message.LeadWristLeft: [Language.English: "Lead’s left wrist"],
    Message.LeadWristRight: [Language.English: "Lead’s right wrist"],
    Message.FollowWristLeft: [Language.English: "Follow’s left wrist"],
    Message.FollowWristRight: [Language.English: "Follow’s right wrist"],
    Message.LeadAnkleLeft: [Language.English: "Lead’s left ankle"],
    Message.LeadAnkleRight: [Language.English: "Lead’s right ankle"],
    Message.FollowAnkleLeft: [Language.English: "Follow’s left ankle"],
    Message.FollowAnkleRight: [Language.English: "Follow’s right ankle"],
    Message.Turn: [Language.English: "how fast it turns"],
    Message.Sound: [Language.English: "how loud the room is"],
  ]
    ## List words of each message that holds no value.
  LUT_MESSAGE_BY_LIMB*: array[Limb.LeadWristLeft..Limb.FollowAnkleRight, Message] = [
    Limb.LeadWristLeft: Message.LeadWristLeft,
    Limb.LeadWristRight: Message.LeadWristRight,
    Limb.FollowWristLeft: Message.FollowWristLeft,
    Limb.FollowWristRight: Message.FollowWristRight,
    Limb.LeadAnkleLeft: Message.LeadAnkleLeft,
    Limb.LeadAnkleRight: Message.LeadAnkleRight,
    Limb.FollowAnkleLeft: Message.FollowAnkleLeft,
    Limb.FollowAnkleRight: Message.FollowAnkleRight,
  ]
    ## Name each limb that band can be strapped to.

static:
  for message, words in LUT_WORDS_BY_MESSAGE:
    for language, text in words:
      doAssert text.len > 0, &"Message holds words; got none for `{message}` in `{language}`."


func readingsShown*(language: Language, count: int): string =
  ## Say how many readings of motion came in last second.
  case language
  of Language.English:
    if count == 1: "1 reading a second" else: &"{count} readings a second"


func lostShown*(language: Language, count: int): string =
  ## Say how many packets never came, each of them some 75 ms.
  case language
  of Language.English:
    if count == 0: LUT_WORDS_BY_MESSAGE[Message.NoneLost][language]
    elif count == 1: "1 packet lost"
    else: &"{count} packets lost"


func behindShown*(language: Language, seconds: float): string =
  ## Say how far band is behind, to tenth of second, as it sends what it kept.
  case language
  of Language.English: &"{seconds:.1f} s behind"


func elapsedShown*(language: Language, seconds: int): string =
  ## Write time that recording takes so far, as minutes and seconds.
  case language
  of Language.English: &"{seconds div 60}:{seconds mod 60:02}"


func savedShown*(language: Language; name: string; seconds: int; megabytes: float): string =
  ## Say what was saved, under which name, how long and how large it is.
  case language
  of Language.English:
    &"Saved as {name}: {language.elapsedShown(seconds)}, {megabytes:.1f} MB."


func fileShown*(language: Language; year, month, day, hour, minute, second: int): string =
  ## Name file by moment at which its recording started, so files sort by time.
  ##   No colon, since some systems refuse it in name.
  case language
  of Language.English:
    &"dance {year}-{month:02}-{day:02} {hour:02}.{minute:02}.{second:02}.bands"


func stripShown*(language: Language, limb: string): string =
  ## Say for reader who sees no picture what strip draws.
  case language
  of Language.English: &"Last ten seconds of {limb}: how fast it turns, and how loud the room is"

## Hold every word that recorder shows, by message and language (Article XIII.1).
##   Rows are grouped by place that shows them, since reader of table looks for them there.
##   Page has one language, so nothing here chooses one yet.
##   App of phone shares this table, since both name same limbs and same acts (`phone/`).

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
    LeadAnkleLeft, LeadAnkleRight, FollowAnkleLeft, FollowAnkleRight, Turn, Sound,
    # App of phone: its name, recording, and notice that stands while screen is off.
    NameApp, Recording, TapToOpen, LedeNight, Film, EndFilm, WideLens, UsualLens, WaitsNearby,
    ClosesFiles,
    # Search for bands, and card of band.
    LooksForBands, LookForBands, StopLooking, Nearby, Add, VeryNear, RadioIsOff, BrokenNight,
    # Newer program for band.
    OlderProgram, UpdateBand, PressButton, UpdateWaits, StartsProgram, UpdateFailed,
    # What person sets, and log for whoever mends app.
    More, BandsSleep, KeepPlace, CopyLog, StartLogAnew,
    # What went wrong.
    NoSearch, LocationIsOff, PhoneFull, NoCamera, AppBroke, FilmBroke, SoundBroke, FileBroke,
    FileCut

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
    Message.NameApp: [Language.English: "Dance recorder"],
    Message.Recording: [Language.English: "Recording"],
    Message.TapToOpen: [Language.English: "Tap to open and stop"],
    Message.LedeNight: [Language.English: "Records the bands, the music and how this phone " &
        "moves, for a whole night. It goes on while the screen is off."],
    Message.Film: [Language.English: "Film"],
    Message.EndFilm: [Language.English: "End the film"],
    Message.WideLens: [Language.English: "Wide lens"],
    Message.UsualLens: [Language.English: "Usual lens"],
    Message.WaitsNearby: [Language.English: "Waiting for what a band still holds. Bring " &
        "each band near."],
    Message.ClosesFiles: [Language.English: "Closing the files."],
    Message.LooksForBands: [Language.English: "Looking for bands. A band that was worn before " &
        "joins by itself."],
    Message.LookForBands: [Language.English: "Look for bands"],
    Message.StopLooking: [Language.English: "Stop looking"],
    Message.Nearby: [Language.English: "Bands nearby"],
    Message.Add: [Language.English: "Add"],
    Message.VeryNear: [Language.English: "very near"],
    Message.RadioIsOff: [Language.English: "Bluetooth is off. Switch it on to link the bands."],
    Message.BrokenNight: [Language.English: "Out of reach. The band keeps half a minute, " &
        "and the phone looks for it."],
    Message.OlderProgram: [Language.English: "This band has an older program."],
    Message.UpdateBand: [Language.English: "Update the band"],
    Message.PressButton: [Language.English: "Press the button on the band once. The update then " &
        "goes on by itself."],
    Message.UpdateWaits: [Language.English: "The update goes on after this recording."],
    Message.StartsProgram: [Language.English: "The band has its new program, and starts it now."],
    Message.UpdateFailed: [Language.English: "The update did not go through. Hold the band " &
        "beside the phone, and try again."],
    Message.More: [Language.English: "More"],
    Message.BandsSleep: [Language.English: "After they lose the phone, bands sleep in"],
    Message.KeepPlace: [Language.English: "Keep the place, to find the venue later"],
    Message.CopyLog: [Language.English: "Copy the log"],
    Message.StartLogAnew: [Language.English: "Start the log anew"],
    Message.NoSearch: [Language.English: "The phone did not search for bands. Switch Bluetooth " &
        "off and on, then look again."],
    Message.LocationIsOff: [Language.English: "This phone finds no band while its location is " &
        "off. Switch it on, then look again."],
    Message.PhoneFull: [Language.English: "The recording stopped, since the phone is nearly full."],
    Message.NoCamera: [Language.English: "This phone has no back camera."],
    Message.AppBroke: [Language.English: "Something went wrong, and the app goes on."],
    Message.FilmBroke: [Language.English: "The film stopped. The rest goes on."],
    Message.SoundBroke: [Language.English: "The sound stopped. The rest goes on."],
    Message.FileBroke: [Language.English: "The phone did not write the recording. The app holds " &
        "it, and tries again each second."],
    Message.FileCut: [Language.English: "The end of the recording is lost, since the phone " &
        "refused it for a minute."],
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



#[ Words of App ]#

func versionShown*(language: Language; app, program: int): string =
  ## Say which app this is, and which program it brings for bands.
  case language
  of Language.English: &"App {app}, with band program {program}"


func nightShown*(language: Language, seconds: int): string =
  ## Write time that night takes so far, with its hours.
  case language
  of Language.English: &"{seconds div 3600}:{seconds div 60 mod 60:02}:{seconds mod 60:02}"


func standShown*(language: Language; quiet, battery, megabytes: int): string =
  ## Say how loud sound is under its limit, how full battery is, and how large recording is.
  case language
  of Language.English: &"Sound −{quiet} dB, battery {battery}%, {megabytes} MB"


func linkShown*(language: Language; lost: int; behind: float; is_live: bool): string =
  ## Say how link of band does: what it lost, and how many seconds it is behind.
  case language
  of Language.English:
    let
      first =
        if lost == 0: "Nothing lost" elif lost == 1: "1 packet lost" else: &"{lost} packets lost"
      second =
        if is_live: "up to date" elif behind > 0.5: &"{behind:.1f} s behind" else: "catching up"
    &"{first}, {second}"


func mutedShown*(language: Language, seconds: int): string =
  ## Say for how long phone let app hear nothing, as it does while other app has microphone.
  case language
  of Language.English:
    let time = if seconds == 1: "1 second" else: &"{seconds} seconds"
    &"The phone muted the microphone for {time}."


func filmShown*(language: Language; number, pictures: int): string =
  ## Say which film runs, and how many pictures it has.
  case language
  of Language.English:
    if pictures == 1: &"film {number}, 1 picture" else: &"film {number}, {pictures} pictures"


func restShown*(language: Language, minutes: int): string =
  ## Say after how long bands sleep.
  case language
  of Language.English:
    if minutes == 60: "1 hour"
    elif minutes mod 60 == 0: &"{minutes div 60} hours"
    elif minutes == 1: "1 minute"
    else: &"{minutes} minutes"


func updateShown*(language: Language, share: int): string =
  ## Say how much of new program band has.
  case language
  of Language.English: &"Updating, {share}%. Keep the band beside the phone."


func othersShown*(language: Language, count: int): string =
  ## Say how many other devices phone hears, so that person sees whether its radio works.
  case language
  of Language.English:
    if count == 1: "1 other device heard" else: &"{count} other devices heard"


func lastShown*(language: Language, limb: string): string =
  ## Say where band was worn last.
  case language
  of Language.English: &"last on: {limb}"


func answerShown*(language: Language, name: string): string =
  ## Say that band never came.
  case language
  of Language.English: &"{name} did not answer. Hold it closer, and add it again."


func refusedShown*(language: Language, leave: string): string =
  ## Say which leave phone did not give, by name that Android has for it.
  case language
  of Language.English:
    let app = LUT_WORDS_BY_MESSAGE[Message.NameApp][language]
    &"The phone refused {leave}. Allow it in Settings, Apps, {app}, Permissions."


func brokeShown*(language: Language; words, detail: string): string =
  ## Say what broke, with words that system has for it.
  case language
  of Language.English: &"{words} The phone says: {detail}"


func keptShown*(language: Language; name: string; seconds, megabytes: int): string =
  ## Say what was saved, and where.
  case language
  of Language.English:
    &"Saved in Downloads, folder Dance: {name}, {language.nightShown(seconds)}, {megabytes} MB."


func wornShown*(language: Language; packets, breaks, silence: int): string =
  ## Say how band did in night that ended: longest silence comes in milliseconds.
  case language
  of Language.English:
    let
      came = if packets == 1: "1 packet" else: &"{packets} packets"
      times = if breaks == 1: "1 break" else: &"{breaks} breaks"
    &"{came}, {times}, longest silence {float(silence) / 1000.0:.1f} s"

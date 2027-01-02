## Hold words that page shows, in one table by message and language (Article XIII).
##   Message that holds no value is row of `LUT_WORDS_BY_MESSAGE`.
##     Message that holds value is routine, whose `case` over language gives whole sentence.
##     So compiler refuses message that lacks words in one language, of either kind.
##   Shell `pages/speech.html` holds no words: mark `data-word` names message of each element.
##     Build writes words there (`tools/page.nim`), so page shows them before its script runs.
##   Not here, since each is no message of page: syllables heard, and NIF of them.
##   Language has one member, so no two cells can share words.
##     Second language brings check of that, and control that chooses it (XIII.1, XIII.7).
##   Build with `-d:tsicrepu.stretched=true` gives each message longer, and in brackets.
##     Drive alone builds page so: words in no bracket stand in no table, and words that leave
##         their box would be cut in longer language.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[math, strformat, strutils, unicode]

import ../../src/tsicrepu/leaves


type  #  Define words of page by message and language.
  Language* {.pure.} = enum  ## Define languages page shows, each by its tag of BCP 47.
    English = "en"

  Message* {.pure.} = enum  ## Define each message that holds no value, by part of page.
    # Name page, and hold its bar.
    PageTitle  ## Name tab of browser, and page itself, as its row in `README.md` does.
    PageSearch  ## Describe page to who looks for it on claude.ai.
    BarTimes  ## Offer times, on button that shows them.
    BarSettings  ## Offer settings and list of actions, on button that shows them.

    # Take speech, and give what was heard away.
    SpeechListen  ## Offer to hear microphone, on button.
    SpeechStop  ## Offer to stop, on same button while it hears.
    SpeechOpen  ## Offer to hear recording, on button that asks for file.
    SpeechClear  ## Offer to empty page.
    SpeechCopyText  ## Offer to copy text of syllables.
    SpeechCopyNif  ## Offer to copy same syllables as program reads them.
    SpeechCopied  ## Say that copy is made.
    SpeechNotCopied  ## Say that browser refused copy.

    # Say what page does now.
    StateOpening  ## Say that model has come and now opens.
    StateReading  ## Say that browser reads file of recording.
    StateReady  ## Say that page can hear.
    StateListening  ## Say that microphone is heard.
    StateResting  ## Say that microphone is open, and that nothing it hears is written.
    StateDone  ## Say that recording is heard to its end.
    StateNoMicrophone  ## Say that browser gives no microphone, and what works instead.
    StateNoAudio  ## Say that file holds no audio that browser can read.
    StateNoModel  ## Say that model did not load or stopped, and what to do.

    # Take line that person types, and say why it did nothing.
    LineLabel  ## Name field for line: in field while it is empty, and in list of actions.
    LineNothing  ## Say that page heard nothing yet, so action has nothing to take.
    LineNoCard  ## Say that action needs syllable whose card is open.
    LineNoSyllable  ## Say that text holds no such syllable.
    LineListening  ## Say that microphone is heard already.
    LineNotListening  ## Say that no microphone is open, so nothing stops.
    LinePress  ## Say that browser lists files only once person presses key or button.
    LinePressCopy  ## Say that browser copies only once person presses key or button.

    # Take command that person speaks.
    VoiceWake  ## Open what to say so that page writes again.
    VoiceHint  ## Say what list of spoken lines is for, in settings.

    # Show syllables, and sidebar with card of one that person chose.
    HeardRegion  ## Name place of syllables to screen reader.
    HeardBlank  ## Say in that place what to do, while it is empty.
    SideRegion  ## Name sidebar that holds card and times, to screen reader.
    CardClose  ## Name button `×` that closes card, to screen reader.
    CardPlay  ## Offer to play that part of audio, on button.
    CardSyllable  ## Name kind of leaf under its letters, where it is clear.
    CardMissing  ## Name kind of leaf there, where part of it was not clear.
    CardReasons  ## Show heading over likely reasons.

    # Show settings, in sidebar too.
    SettingsClose  ## Name button `×` that closes settings, to screen reader.
    SettingsHint  ## Say what list and text under it are for.
    SettingsEntry  ## Name text of file, to screen reader.
    SettingsSave  ## Offer that text as file, on button.
    SettingsOpen  ## Offer to open such file, on button.
    SettingsReset  ## Offer first text, on button.
    SettingsBefore  ## Offer text that other one took place of, on button.
    SettingsFirst  ## Say that no text came before this one.
    SettingsGiven  ## Say that browser has file.
    SettingsFailed  ## Say that browser refused file, and what works instead.
    SettingsForeign  ## Say that file held no settings of page.
    SettingsLost  ## Say that browser does not keep text.
    ActionListen  ## Say what action `listen` does.
    ActionHear  ## Say what action `hear` does.
    ActionStop  ## Say what action `stop` does.
    ActionSyllable  ## Say what action `syllable` takes.
    ActionTimes  ## Say what action `times` takes.

    # Show times.
    TimesTitle  ## Name times, over them.
    TimesClose  ## Name button `×` that closes times, to screen reader.
    TimesBlank  ## Say that times come once page hears.
    TimesHeading  ## Say what each bar measures.
    TimesModel  ## Name work of model.
    TimesSounds  ## Name work of code of project, from audio to syllables.
    TimesDrawing  ## Name work of drawing them.

    # Name what page holds from others, as their licences ask.
    SourcesTitle  ## Name list.
    SourcesModel  ## Name model and its origin.
    SourcesRuntime  ## Name library that runs model.
    SourcesLicence  ## Offer text of licence of that library, on link.


const  #  Fix words of each message.
  LENGTHS_STRETCHED = [(10, 30), (30, 20)]
    ## Hold longest text, and tenths of its length it is stretched to; longer text takes 15.
    ##   Growth is that of table of W3C on length of text (GUIDE.md, How to show words).
  FILLER_STRETCHED = " longer"  ## Hold word that stretches text, so longer text still wraps.
  LEAST_WHOLE = 99.95  ## Hold least time written whole, which one decimal place would round to 100.
  IS_STRETCHED* {.booldefine: "tsicrepu.stretched".} = false
    ## Tell whether each message comes longer and in brackets, for drive alone.
  LANGUAGE_PAGE* = Language.English  ## Fix language page shows.
  LUT_WORDS_BY_MESSAGE*: array[Message, array[Language, string]] = [
    Message.PageTitle: ["Lojban speech to text"],
    Message.PageSearch: ["Speak Lojban, or open a recording, and see its syllables appear as the " &
        "page hears them. Capitals mark stress, and a syllable that was not clear stands between " &
        "marks with its likely reasons. A sidebar shows how long each step takes. The page is a " &
        "speech recogniser and transcriber that runs inside the browser."],
    Message.BarTimes: ["Times"],
    Message.BarSettings: ["Settings"],
    Message.SpeechListen: ["Listen"],
    Message.SpeechStop: ["Stop"],
    Message.SpeechOpen: ["Open a recording"],
    Message.SpeechClear: ["Clear"],
    Message.SpeechCopyText: ["Copy text"],
    Message.SpeechCopyNif: ["Copy NIF"],
    Message.SpeechCopied: ["Copied."],
    Message.SpeechNotCopied: ["The browser did not allow the copy."],
    Message.StateOpening: ["Opening the model."],
    Message.StateReading: ["Reading the recording."],
    Message.StateReady: ["Ready."],
    Message.StateListening: ["Listening."],
    Message.StateResting: ["Resting."],
    Message.StateDone: ["Heard to the end."],
    Message.StateNoMicrophone: ["No microphone is available here. Open a recording instead."],
    Message.StateNoAudio: ["This file holds no audio that the browser can read."],
    Message.StateNoModel: ["The model does not work here. Reload the page to try again."],
    Message.LineLabel: ["Type what to do"],
    Message.LineNothing: ["Nothing is heard yet."],
    Message.LineNoCard: ["Choose a syllable first."],
    Message.LineNoSyllable: ["No syllable stands there."],
    Message.LineListening: ["The page listens already."],
    Message.LineNotListening: ["The microphone is off already."],
    Message.LinePress: ["Press Enter to choose the file."],
    Message.LinePressCopy: ["Press Enter to copy."],
    Message.VoiceWake: ["To write again, say:"],
    Message.VoiceHint: ["While the page listens, say one of these lines between two pauses. It " &
        "then leaves the text."],
    Message.HeardRegion: ["Syllables heard"],
    Message.HeardBlank: ["Press Listen and speak Lojban, or open a recording. Your voice stays " &
        "on this device. The page first loads a model of 146 MB."],
    Message.SideRegion: ["Details"],
    Message.CardClose: ["Close the syllable"],
    Message.CardPlay: ["Play it"],
    Message.CardSyllable: ["Clear syllable"],
    Message.CardMissing: ["Not clear"],
    Message.CardReasons: ["Likely reason"],
    Message.SettingsClose: ["Close the settings"],
    Message.SettingsHint: ["Type a line in the field above the text, or press its key. The file " &
        "below holds each setting and each key. A change there counts at once."],
    Message.SettingsEntry: ["File of settings"],
    Message.SettingsSave: ["Save as file"],
    Message.SettingsOpen: ["Open a file"],
    Message.SettingsReset: ["Start over"],
    Message.SettingsBefore: ["Bring back the text before"],
    Message.SettingsFirst: ["No text came before this one."],
    Message.SettingsGiven: ["Your browser has the file."],
    Message.SettingsFailed: ["The file was not saved. Copy the text instead."],
    Message.SettingsForeign: ["That file holds no settings of this page, so nothing changed."],
    Message.SettingsLost: ["This browser does not keep this text, so it holds for this visit " &
        "alone. Save it as a file."],
    Message.ActionListen: ["Start to listen, or stop"],
    Message.ActionHear: ["Listen, if the page does not yet"],
    Message.ActionStop: ["Stop, if the page listens"],
    Message.ActionSyllable: ["Show a syllable: its number, next, previous, first or last"],
    Message.ActionTimes: ["Show how long each step takes: on or off"],
    Message.TimesTitle: ["Times"],
    Message.TimesClose: ["Close the times"],
    Message.TimesBlank: ["Times appear once the page hears speech."],
    Message.TimesHeading: ["Work for each second of speech"],
    Message.TimesModel: ["Model"],
    Message.TimesSounds: ["Audio to syllables"],
    Message.TimesDrawing: ["Drawing"],
    Message.SourcesTitle: ["Sources"],
    Message.SourcesModel: ["The model is tsicrepu 1.0.0 (CC BY 4.0). It learned Lojban from ZIPA " &
        "small, by Jian Zhu and others (CC BY 4.0)."],
    Message.SourcesRuntime: ["ONNX Runtime 1.31.1 runs it, by Microsoft (MIT licence)."],
    Message.SourcesLicence: ["Text of its licence"],
  ]
    ## Hold words of each message in each language.
  LUT_WORDS_BY_REASON: array[Reason, array[Language, string]] = [
    Reason.Blend: ["between two sounds of Lojban"],
    Reason.Cut: ["the audio lost part of it"],
    Reason.Foreign: ["a sound that Lojban lacks"],
    Reason.Noise: ["noise over the voice"],
    Reason.Quiet: ["the voice was too quiet"],
  ]
    ## Hold words of each reason that syllable is not clear.


func stretched*(text: string): string =
  ## Lengthen text as other language can, and put it in brackets, for drive of page.
  ##   Original: `stretched` of `rictadni/app/words.nim`, which page of project here cannot import.
  let count = text.runeLen
  var tenths = 15
  for k in countdown(LENGTHS_STRETCHED.high, 0):
    if count <= LENGTHS_STRETCHED[k][0]: tenths = LENGTHS_STRETCHED[k][1]
  result = "[" & text
  while 10 * result.runeLen < tenths * count: result.add FILLER_STRETCHED
  result.add ']'


template given(text: string): string =
  ## Give words as page shows them: as they stand, or stretched where build asks for that.
  when IS_STRETCHED: text.stretched else: text


func words*(message: Message, language: Language): string =
  ## Give words of message.
  LUT_WORDS_BY_MESSAGE[message][language].given

func words*(reason: Reason, language: Language): string =
  ## Give words of reason.
  LUT_WORDS_BY_REASON[reason][language].given

func decimal(value: float): string = value.formatFloat(ffDecimal, 1)
  ## Write number with one decimal place, as each language of page reads it.


func loading*(language: Language; bytes, whole: int): string =
  ## Say how much of model came.
  case language
  of Language.English:
    given(&"Loading the model: {bytes div 1_000_000} of {whole div 1_000_000} MB.")


func hearing*(language: Language; seconds, whole: int): string =
  ## Say how much is heard of recording, or of live speech once microphone stopped.
  case language
  of Language.English: given(&"Hearing it: {seconds} of {whole} s.")


func told*(language: Language, answer: string): string =
  ## Say what `tailor` answers to line of person; its words are in `language` already.
  case language
  of Language.English: given(answer)


func asked*(language: Language, line: string): string =
  ## Ask whether person meant that line; what to say by voice follows in same row of page.
  case language
  of Language.English: given(&"{line}: yes or no?")


func problem*(language: Language, line: int, answer: string): string =
  ## Say what `tailor` finds wrong with line of file of settings.
  case language
  of Language.English: given(&"Line {line}: {answer}")


func stress*(language: Language, percent: int): string =
  ## Say how likely speaker stressed syllable.
  case language
  of Language.English: given(&"Stress: {percent}%")


func span*(language: Language; start, finish: int): string =
  ## Say when syllable was said, from milliseconds.
  case language
  of Language.English:
    given(&"From {start / 1_000:.2f} to {finish / 1_000:.2f} s")


func share*(language: Language, percent: int): string =
  ## Write chance of reason.
  case language
  of Language.English: given(&"{percent}%")


func milliseconds*(language: Language, value: float): string =
  ## Write time of work, with one decimal place below `LEAST_WHOLE`, where it still tells much.
  case language
  of Language.English:
    if value < LEAST_WHOLE: given(&"{value.decimal} ms") else: given(&"{int(round(value))} ms")


func speed*(language: Language, factor: float): string =
  ## Say how fast page hears, against speech itself.
  case language
  of Language.English:
    if factor >= 1: given(&"It hears {factor.decimal} times as fast as speech.")
    else: given(&"It falls behind: it hears at {factor.decimal} times the speed of speech.")


func delay*(language: Language; most, middle: float): string =
  ## Say how long after its end syllable of live speech came: slowest one first, then middle one.
  case language
  of Language.English:
    given(&"The slowest syllable came {most.decimal} s after its end, and half of them within " &
        &"{middle.decimal} s.")

## Do once what person waits on listener, page and judge for, so `koch check-costs` can count it.
##   Model is left out of each probe, since it runs in library that picks code by processor.
##     It takes most of time, and `tests/measured/hear_recordings.nim` holds how often it runs.
##   Page runs same routines, compiled to JavaScript.
##     Cost: that compiler makes other code of them, and nothing here counts that.
##   Speech is waves and chances that are made once, so probe does same work in each run.
##   No probe reaches these routines of other projects, which `koch check-costs` asks about (#2319):
##     Unprobed: isConsonant, isVowel: they make sentences of synthetic voice, before teaching.
##     Unprobed: readWord: one run reads each word of passage three times at most.
##     Unprobed: add, finish, initSave: one run saves its file once, at its end.
##     Unprobed: toggleSide: page alone calls it, and `probes_page.nim` counts seven acts that do.
##     Unprobed: begin, give, initThing, leave: acts of `probes_page.nim` count them, as its button.
##     Unprobed: initDialogue, replace: page opens one dialogue, and file takes place of its state.
##     Unprobed: toLine: press of key names its line once, and `sayLine` holds what line then does.
##     Unprobed: rootMissing: page asks it once for file that person opens.
##     Unprobed: faults, initKey, initSettings, toFile: build works them out.

{.experimental: "strictFuncs".}

import std/[math, options, sequtils]

import tailor/[dialogues, lines, texts]  # For `sayLine` and `writeSettings`.
import tallier/probes

import ../app/page/[actions, commands, excerpts, shown, words]
import ../app/teaching/[phrases, repeats, texts]
import ../src/tsicrepu
import ../src/tsicrepu/recognisers
import ./suites/[reader, speaker]


const  #  Fix speech that probes hear.
  RATE_MICROPHONE = 48_000  ## Fix rate of audio of page, as most browsers give it.
  SAMPLES_MICROPHONE = 4_096
    ## Fix samples of two pieces of microphone, as page gets them (`app/page/browser.nim`).
  FRAMES_WINDOW = 24  ## Count frames of each window at pace `Quick`, i.e. 0.48 s.
  SAMPLES_PIECE = FRAMES_WINDOW * RATE div 50  ## Count samples of audio that lasts as long.
  FRAMES_AFTER = 12  ## Count frames that window hears past those.
  PIECES_BEFORE = 2
    ## Count pieces of audio, each as long as window, that listener takes before probe.
    ##   First one settles no window, since window also hears what follows it; third settles leaves.
  PITCH = 220.0  ## Fix pitch of voice, in Hz.
  HEIGHT = 0.1  ## Fix height of voice, where highest wave is 1.
  HEIGHT_NOISE = 0.0001  ## Fix height of quiet under it.
  TEXT = "lo cicyractu"  ## Hold words that speaker says, which last longer than those pieces.
  WORD_AGAIN = 1  ## Name word that speaker says twice in reading that is judged.
  LINE = "times on"  ## Hold line that changes setting, so its text changes too.
  COMMAND = "ko jarco lo temci."  ## Hold same line by voice, with pause that closes it.

type Audio = object  ## Define speech that listener hears.
  frames: seq[Shares]  ## Give chances of each frame.
  wave: Wave  ## Give audio of same frames.


func speakAloud(sounds: seq[int]): Audio =
  ## Make audio and chances that say sounds: voice is tone, and silence is quiet tone.
  const samples_frame = RATE div 50
  result.frames = sounds.speak.frames
  for frame, shares in result.frames:
    let height = if shares.silent == 1: HEIGHT_NOISE else: HEIGHT
    for at in frame*samples_frame ..< (frame+1)*samples_frame:
      result.wave.samples.add float32(height * sin(2 * PI * PITCH * float(at) / RATE))


func countFrames(spectrum: Spectrum): int = (spectrum.steps - STEPS_HEARD) div 2 + 1
  ## Count frames that model gives for spectrum.


let  #  Make speech of probes once, so no probe counts its making.
  SAID = TEXT.toSaid  ## Hold each sound of text, with its word.
  SOUNDS = SAID.mapIt(it.reading)
  VOICE = speakAloud(SOUNDS)
  FRAMES_ALL = Wave(samples: VOICE.wave.samples[0..<(PIECES_BEFORE+1)*SAMPLES_PIECE])
    .toSpectrum.countFrames
    ## Count frames of audio that listener gets in all, where its speech ends.


var  #  Hold settings of person who works page by lines, which `main` fills; probes write them.
  DIALOGUE: Dialogue[Chosen, Action]
  TEXT_SETTINGS: string
  SPOKEN: seq[Leaf]  ## Hold leaves of command, until probe takes them out of text.


proc hearOpening(spectrum: Spectrum): seq[Shares] = VOICE.frames[0..<spectrum.countFrames]
  ## Give chances of recording that opens speech, as model would.


let  #  Make what page and judge take.
  FILE = Wave(samples: VOICE.wave.samples[0..<RATE div 4]).toFile
    ## Hold recording of 0.25 s, as WAV.
  PIECES = VOICE.wave.samples[0..<SAMPLES_MICROPHONE]
    ## Hold pieces of microphone; voice is higher at that rate, which changes no work.
  AGAIN = speak(
    SAID.filterIt(it.word <= WORD_AGAIN).mapIt(it.reading) &
    SAID.filterIt(it.word >= WORD_AGAIN).mapIt(it.reading)
  ).scores
    ## Hold reading whose speaker went back once.
  LEAVES = "lo,ci,cy,rac,t¿u?".toHeards.toLeaves  ## Hold leaves that page shows, last one unclear.

var  #  Hold what live listener keeps between two windows, which each hearing changes.
  LISTENER = Listener()
  RESAMPLER = initResampler(RATE_MICROPHONE)
  COUNT_HEARD = 0  ## Count windows that listener heard.
  ANSWERED = 0
    ## Count bytes that probes gave, so compiler drops none; mutable since each of them adds to it.


proc hearNext(spectrum: Spectrum): seq[Shares] =
  ## Give chances of next window, as model would.
  inc COUNT_HEARD
  let finish = min(COUNT_HEARD * FRAMES_WINDOW + FRAMES_AFTER, FRAMES_ALL)
  VOICE.frames[finish-spectrum.countFrames..<finish]


proc hearPiece(at: int): seq[Leaf] =
  ## Let listener hear new audio of one window.
  let first = at * SAMPLES_PIECE
  LISTENER.listen(VOICE.wave.samples.toOpenArray(first, first + SAMPLES_PIECE - 1), hearNext)



#[ Listener ]#

proc hearWindow() {.apart.} =
  ## Take next 0.48 s of live speech, whose syllables person waits for.
  ANSWERED += hearPiece(PIECES_BEFORE).toText.len


proc endSpeech() {.apart.} =
  ## Settle what waits as speaker stops.
  ANSWERED += LISTENER.pause(hearNext).toText.len


proc hearRecording() {.apart.} =
  ## Turn recording into NIF, from its file on.
  let wave = FILE.toWave
  ANSWERED += wave.toSpectrum.hearWhole(hearOpening).toHeards(wave).toLeaves.toNif.len



#[ Page ]#

proc takeMicrophone() {.apart.} =
  ## Bring two pieces of microphone to rate of listener.
  ANSWERED += RESAMPLER.resample(PIECES).len

proc showLeaves() {.apart.} = ANSWERED += LEAVES.toMarkup(0, 0).len
  ## Write markup of whole sentence.


proc openCard() {.apart.} =
  ## Write card of syllable that is not clear, whose card says most.
  let leaf = LEAVES[^2]
  ANSWERED += leaf.toTitles(Language.English).len + leaf.toParts(Language.English).len


proc playCard() {.apart.} =
  ## Cut syllable of card out of speech, and make it loud.
  let
    cut = excerpt(Moment(300), Moment(540), RATE, VOICE.wave.samples.len)
    samples = VOICE.wave.samples[cut.around].sounding(cut, RATE)
  ANSWERED += samples.len



#[ Judge ]#

proc cutRepeats() {.apart.} = ANSWERED += AGAIN.keepBest(SAID).repeats.len
  ## Cut worse saying out of sentence whose speaker went back once.


proc judgeSentence() {.apart.} =
  ## Look for each slip of one sentence.
  ANSWERED += AGAIN.toTake(@[SAID]).sentences[0].slips.len



#[ Ways of Input ]#

proc siftCommand() {.apart.} =
  ## Find command in phrase that pause closes, which page does for each phrase of microphone.
  var sieve: Sieve
  ANSWERED += ord(sieve.sift(SPOKEN, is_resting = false, is_asked = false).command.isSome)


proc sayLine() {.apart.} =
  ## Do line that person typed or said, as page does before it shows what came of it.
  DIALOGUE.say(LINE.toLine, Modality.Text)
  ANSWERED += DIALOGUE.runs


proc writeSettings() {.apart.} =
  ## Read whole text of settings and write changed value into it, as page does after that line.
  let before = TEXT_SETTINGS.readSettings(ROOT, initSettings[Action]()).settings
  TEXT_SETTINGS = TEXT_SETTINGS.withSettings(ROOT, before, DIALOGUE.state)
  ANSWERED += TEXT_SETTINGS.len


template test(probe: untyped) =
  ## Run probe once, and leave by failure where it adds nothing, since it did not do its work.
  let before = ANSWERED
  probe()
  if ANSWERED == before: quit "Each probe must do its work; `" & astToStr(probe) & "` did not."


proc main() =
  ## Run each probe once.
  for at in 0..<PIECES_BEFORE:
    discard hearPiece(at)
  test hearWindow
  test endSpeech
  test hearRecording
  test takeMicrophone
  test showLeaves
  test openCard
  test playCard
  test cutRepeats
  test judgeSentence

  # Open page of new person last, so memory that it takes moves no count above.
  (DIALOGUE, TEXT_SETTINGS) =
    (initDialogue[Chosen, Action](initSettings[Action]()), TEXT_FIRST)
  SPOKEN = COMMAND.toHeards.toLeaves
  test siftCommand
  if SPOKEN.len > 0: quit "Command must leave text."
  test sayLine
  test writeSettings
  if not TEXT_SETTINGS.readSettings(ROOT, initSettings[Action]()).settings.isOn(Action.Times):
    quit "Text must hold what line `" & LINE & "` changed."


main()

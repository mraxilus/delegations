## Listen to person, and give page words that they say.
##   Original: `curator/teacher/app/voice_page.nim` (Article II.9), which no package gives.
##     Here page owns button, and says itself what came of session.
##   Speech comes from first of these that page finds:
##
##   |---|-------------------------------------------------------------------|
##   | 1 | `dictation` of host, where page stands in frame of claude.ai      |
##   | 2 | speech recognition of browser itself                              |
##   | 3 | nothing, so page shows no button                                  |
##   |---|-------------------------------------------------------------------|
##
##   Page listens from one press until next one, so nobody is heard who did not ask for it.
##     Session can take moment to end, and words said before press still come then.
##     Browser ends session by itself as person is silent, so page starts next one.
##       After many such ones in row it stops, and says so, since person may have gone.
##     Host starts session from press alone, so page stops as host does, and says so.
##     Cost: browser can send sound to server of its maker, which page cannot tell.
##   Page asks for English, since neither one hears Lojban; gismu goes by its English there.
##   Words come in pieces, which page shows; it does what they say once piece is whole.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/jsffi

import ./browser


const  #  Fix language, and how long silence lasts before page stops.
  LANGUAGE_HEARD = "en-US"  ## Hold language that page asks for, as both ways name it.
  SESSIONS_SILENT_MAX = 20
    ## Bound sessions in row that hear nothing, after which page stops.
    ##   Chromium ends each one after some 8 s of silence, so that is some 3 min (recalled).

type
  Listener = object  ## Define way to hear person, whichever one page found.
    start, stop: proc()
    is_lasting: bool  ## Tell whether page can start next session itself, with no press.

  Session* {.pure.} = enum  ## Define what came of session, for page to say.
    Silent  ## Tell that nobody is heard, as person asked.
    Listening
    Ended  ## Tell that nobody is heard any more, though person did not ask for that.
    Failed  ## Tell that nobody is heard, since browser, host or person refused it.

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  HEARING: Listener
  SAY: proc(session: Session)  ## Hold routine of page that says what came of session.
  IS_FOUND = false  ## Tell whether page found way to hear.
  IS_WANTED = false  ## Tell whether person asked page to hear, which button says.
  IS_RUNNING = false  ## Tell whether session runs, from its start until its own word of its end.
  IS_STOPPING = false  ## Tell whether page asked session to end, which takes moment.
  COUNT_SILENT = 0  ## Count sessions in row that heard nothing.

proc askDictation(give: proc(dictation: JsObject)) {.importjs:
    "((give) => { const host = window.claude; if (!host || !host.use) return give(null); " &
        "host.use('dictation').then((it) => give(it || null), () => give(null)); })(#)".}
  ## Give `dictation` of host; null where page has no host, or host lends none.

proc startDictation(dictation: JsObject, language: cstring, fail: proc()) {.importjs:
    "((it, language, fail) => it.start({language}).catch(fail))(#, #, #)".}
  ## Start dictation of host, or tell that host refused.

proc makeRecognition(): JsObject {.importjs:
    "(((Kind) => Kind ? new Kind() : null)(" &
        "window.SpeechRecognition || window.webkitSpeechRecognition))".}
  ## Make speech recognition of browser; null where browser has none.

proc startRecognition(recognition: JsObject, fail: proc()) {.importjs:
    "((it, fail) => { try { it.start(); } catch { fail(); } })(#, #)".}
  ## Start recognition of browser, or tell that it refused.


proc isHearing*(): bool = IS_FOUND
  ## Tell whether page has way to hear person.


proc isListening*(): bool = IS_WANTED
  ## Tell whether page listens to person now.


proc want(is_wanted: bool, session: Session) =
  ## Take what person wants, and let page say so.
  IS_WANTED = is_wanted
  SAY(session)


proc start() =
  ## Start session.
  IS_RUNNING = true
  HEARING.start()


proc turnVoice*() =
  ## Start hearing, or end it; press that comes before end of last session waits for that end.
  ##   Browser refuses second session beside first one.
  COUNT_SILENT = 0
  want(not IS_WANTED, if IS_WANTED: Session.Silent else: Session.Listening)
  if IS_WANTED and not IS_RUNNING: start()
  elif not IS_WANTED and not IS_STOPPING:
    IS_STOPPING = true
    HEARING.stop()


proc ended() =
  ## Take word that session ended, and start next one while person wants to be heard.
  ##   That is where they pressed again meanwhile, or where session ended by silence alone.
  let is_silence = IS_WANTED and not IS_STOPPING
  if is_silence: inc COUNT_SILENT
  (IS_RUNNING, IS_STOPPING) = (false, false)
  if not IS_WANTED: return
  if is_silence and (not HEARING.is_lasting or COUNT_SILENT >= SESSIONS_SILENT_MAX):
    want(false, Session.Ended)
  else: start()


proc refused() =
  ## Take word that session never began, and let page say so.
  (IS_RUNNING, IS_STOPPING) = (false, false)
  want(false, Session.Failed)


proc broke() =
  ## Take word that session breaks, and let page say so; word of its end still comes.
  IS_STOPPING = true
  want(false, Session.Failed)


proc taken(heard: proc(text: string, is_whole: bool), text: string, is_whole: bool) =
  ## Give page words that came, and begin to count silence anew.
  COUNT_SILENT = 0
  heard(text, is_whole)


proc prepareVoice*(
    found: proc(); said: proc(session: Session); heard: proc(text: string, is_whole: bool)
) =
  ## Find way to hear, and tell page once there is one.
  ##   Page gives routines that say what came of session, and that take words.
  SAY = said
  askDictation(proc(dictation: JsObject) =
    if dictation.isTruthy:
      HEARING = Listener(
        start: proc() = dictation.startDictation(LANGUAGE_HEARD, refused),
        stop: proc() = discard dictation.stop(),
      )
      discard dictation.onPartial(proc(event: JsObject) =
        heard.taken(event.text.toText, is_whole = false))
      discard dictation.onFinal(proc(event: JsObject) =
        heard.taken(event.text.toText, is_whole = true))
      discard dictation.onState(proc(event: JsObject) =
        if event.state.toText == "idle" and IS_RUNNING: ended())
    else:
      let recognition = makeRecognition()
      if not recognition.isTruthy: return
      HEARING = Listener(
        start: proc() = recognition.startRecognition(refused),
        stop: proc() = discard recognition.stop(),
        is_lasting: true,
      )
      recognition.lang = cstring(LANGUAGE_HEARD)
      recognition.continuous = true
      recognition.interimResults = true
      recognition.onresult = proc(event: JsObject) =
        for at in event.resultIndex.to(int)..<event.results.length.to(int):
          let piece = event.results[at]
          heard.taken(piece[0].transcript.toText, piece.isFinal.to(bool))
      recognition.onerror = proc(event: JsObject) =
        if event.error.toText notin ["no-speech", "aborted"]: broke()
      recognition.onend = proc(event: JsObject) = ended()
    IS_FOUND = true
    found())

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
##     Cost: browser can send sound to server of its maker, which page cannot tell.
##   Page asks for English, since neither one hears Lojban; gismu goes by its English there.
##   Words come in pieces, which page shows; it does what they say once piece is whole.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/jsffi

import ./browser


const LANGUAGE_HEARD = "en-US"  ## Hold language that page asks for, as both ways name it.

type
  Listener = object  ## Define way to hear person, whichever one page found.
    start, stop: proc()

  Session* {.pure.} = enum  ## Define what came of session, for page to say.
    Silent  ## Tell that nobody is heard.
    Listening
    Failed  ## Tell that nobody is heard, since browser, host or person refused it.

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  HEARING: Listener
  SAY: proc(session: Session)  ## Hold routine of page that says what came of session.
  IS_FOUND = false  ## Tell whether page found way to hear.
  IS_WANTED = false  ## Tell whether person asked page to hear, which button says.
  IS_RUNNING = false  ## Tell whether session runs, from its start until its own word of its end.
  IS_STOPPING = false  ## Tell whether page asked session to end, which takes moment.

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
  want(not IS_WANTED, if IS_WANTED: Session.Silent else: Session.Listening)
  if IS_WANTED and not IS_RUNNING: start()
  elif not IS_WANTED and not IS_STOPPING:
    IS_STOPPING = true
    HEARING.stop()


proc ended() =
  ## Take word that session ended, and start next one where person pressed again meanwhile.
  let is_again = IS_STOPPING and IS_WANTED
  (IS_RUNNING, IS_STOPPING) = (false, false)
  if is_again: start()
  elif IS_WANTED: want(false, Session.Silent)


proc refused() =
  ## Take word that session never began, and let page say so.
  (IS_RUNNING, IS_STOPPING) = (false, false)
  want(false, Session.Failed)


proc broke() =
  ## Take word that session breaks, and let page say so; word of its end still comes.
  IS_STOPPING = true
  want(false, Session.Failed)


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
        heard(event.text.toText, is_whole = false))
      discard dictation.onFinal(proc(event: JsObject) =
        heard(event.text.toText, is_whole = true))
      discard dictation.onState(proc(event: JsObject) =
        if event.state.toText == "idle" and IS_RUNNING: ended())
    else:
      let recognition = makeRecognition()
      if not recognition.isTruthy: return
      HEARING = Listener(
        start: proc() = recognition.startRecognition(refused),
        stop: proc() = discard recognition.stop(),
      )
      recognition.lang = cstring(LANGUAGE_HEARD)
      recognition.continuous = true
      recognition.interimResults = true
      recognition.onresult = proc(event: JsObject) =
        for at in event.resultIndex.to(int)..<event.results.length.to(int):
          let piece = event.results[at]
          heard(piece[0].transcript.toText, piece.isFinal.to(bool))
      recognition.onerror = proc(event: JsObject) =
        if event.error.toText notin ["no-speech", "aborted"]: broke()
      recognition.onend = proc(event: JsObject) = ended()
    IS_FOUND = true
    found())

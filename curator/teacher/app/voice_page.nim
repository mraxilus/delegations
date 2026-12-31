## Take what person says as line, so voice reaches all that typed line does.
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
##   Page asks for English, since neither one hears Lojban; line takes both languages.
##   Words come in pieces, and field shows them; line runs once piece is whole.
##   Module makes its own button, so project that leaves it out changes no other file but lines
##       that name it.

{.experimental: "strictFuncs".}

import std/jsffi

import ./[browser, shown, wording]


const LANGUAGE_HEARD = "en-US"  ## Hold language that page asks for, as both ways name it.

type Listener = object  ## Define way to hear person, whichever one page found.
  start, stop: proc ()

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  HEARING: Listener
  FAIL: proc ()  ## Hold routine that tells person that nothing hears them.
  IS_WANTED = false  ## Tell whether person asked page to hear, which button says.
  IS_RUNNING = false  ## Tell whether session runs, from its start until its own word of its end.
  IS_STOPPING = false  ## Tell whether page asked session to end, which takes moment.
  BUTTON: JsObject

proc askDictation(give: proc (dictation: JsObject)) {.importjs:
    "((give) => { const host = window.claude; if (!host || !host.use) return give(null); " &
        "host.use('dictation').then((it) => give(it || null), () => give(null)); })(#)".}
  ## Give `dictation` of host; null where page has no host, or host lends none.

proc startDictation(dictation: JsObject, language: cstring, fail: proc ()) {.importjs:
    "((it, language, fail) => it.start({language}).catch(fail))(#, #, #)".}
  ## Start dictation of host, or tell that host refused.

proc makeRecognition(): JsObject {.importjs:
    "(((Kind) => Kind ? new Kind() : null)(" &
        "window.SpeechRecognition || window.webkitSpeechRecognition))".}
  ## Make speech recognition of browser; null where browser has none.

proc startRecognition(recognition: JsObject, fail: proc ()) {.importjs:
    "((it, fail) => { try { it.start(); } catch { fail(); } })(#, #)".}
  ## Start recognition of browser, or tell that it refused.


proc want(is_wanted: bool) =
  ## Take what person wants, and say on button what next press does.
  IS_WANTED = is_wanted
  BUTTON.say(if is_wanted: Message.NameVoiceStop else: Message.NameVoice)


proc start() =
  ## Start session.
  IS_RUNNING = true
  HEARING.start()


proc turn() =
  ## Start hearing, or end it; press that comes before end of last session waits for that end.
  ##   Browser refuses second session beside first one.
  want(not IS_WANTED)
  if IS_WANTED and not IS_RUNNING: start()
  elif not IS_WANTED and not IS_STOPPING:
    IS_STOPPING = true
    HEARING.stop()


proc ended() =
  ## Take word that session ended, and start next one where person pressed again meanwhile.
  let is_again = IS_STOPPING and IS_WANTED
  (IS_RUNNING, IS_STOPPING) = (false, false)
  if is_again: start() else: want(false)


proc refused() =
  ## Take word that session never began, and tell person.
  (IS_RUNNING, IS_STOPPING) = (false, false)
  want(false)
  FAIL()


proc broke() =
  ## Take word that session breaks, and tell person; word of its end still comes.
  IS_STOPPING = true
  want(false)
  FAIL()


proc prepareVoice*(place: JsObject; heard: proc (text: string, is_whole: bool); fail: proc ()) =
  ## Add button beside field of line, once page found way to hear.
  ##   Page of line gives routine that takes words, and one that says that nothing hears.
  FAIL = fail
  proc add() =
    ## Add button, which starts and stops hearing.
    BUTTON = make("button", Message.NameVoice)
    BUTTON["type"] = cstring("button")
    BUTTON.listen("click", proc (event: JsObject) = turn())
    place.append(BUTTON)

  askDictation(proc (dictation: JsObject) =
    if not dictation.isNull:
      HEARING = Listener(
        start: proc () = dictation.startDictation(LANGUAGE_HEARD, refused),
        stop: proc () = discard dictation.stop(),
      )
      discard dictation.onPartial(proc (event: JsObject) =
        heard($event.text.to(cstring), is_whole = false))
      discard dictation.onFinal(proc (event: JsObject) =
        heard($event.text.to(cstring), is_whole = true))
      discard dictation.onState(proc (event: JsObject) =
        if event.state.to(cstring) == "idle" and IS_RUNNING: ended())
      add()
      return
    let recognition = makeRecognition()
    if recognition.isNull: return
    HEARING = Listener(
      start: proc () = recognition.startRecognition(refused),
      stop: proc () = discard recognition.stop(),
    )
    recognition.lang = cstring(LANGUAGE_HEARD)
    recognition.continuous = true
    recognition.interimResults = true
    recognition.onresult = proc (event: JsObject) =
      for at in event.resultIndex.to(int)..<event.results.length.to(int):
        let piece = event.results[at]
        heard($piece[0].transcript.to(cstring), piece.isFinal.to(bool))
    recognition.onerror = proc (event: JsObject) =
      if event.error.to(cstring) notin [cstring("no-speech"), "aborted"]: broke()
    recognition.onend = proc (event: JsObject) = ended()
    add())

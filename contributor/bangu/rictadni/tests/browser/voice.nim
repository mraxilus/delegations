## Stand in place of whatever hears person, so no microphone and no server of speech takes part.
##   Original: `curator/teacher/tests/browser/lines_page.nim` (Article II.9).
##   Browser hears in one mode of suite, host of page in other one, and nothing in each other one.

{.experimental: "strictFuncs".}

import std/jsffi


proc standBrowser*() {.importjs:
    "(() => { const held = window.HEARD = {starts: 0, stops: 0, language: ''}; " &
        "delete window.webkitSpeechRecognition; " &
        "window.SpeechRecognition = class { constructor() { held.hearer = this; } " &
        "start() { if (held.is_refused) throw new Error('refused'); held.language = this.lang; " &
        "held.starts += 1; } " &
        "stop() { held.stops += 1; if (!held.is_slow) this.onend({}); } }; })()".}
  ## Stand for browser that hears.

proc standNothing*() {.importjs:
    "(delete window.webkitSpeechRecognition, delete window.SpeechRecognition)".}
  ## Stand for browser that hears nobody.

proc makeDictation*(): JsObject {.importjs:
    "(() => { const held = window.HEARD = {starts: 0, stops: 0, language: ''}; " &
        "return held.hearer = {onPartial(f) { this.partial = f; }, " &
        "onFinal(f) { this.final = f; }, " &
        "onState(f) { this.state = f; }, async start({language}) { " &
        "if (held.is_refused) throw {code: 'not_granted'}; held.language = language; " &
        "held.starts += 1; }, " &
        "async stop() { held.stops += 1; this.state({state: 'idle'}); }}; })()".}
  ## Make `dictation` of host that hears.

proc hear*(text: cstring, is_whole: bool) {.importjs:
    "((text, whole) => { const it = HEARD.hearer; if (it.onresult) it.onresult({resultIndex: 1, " &
        "results: [null, Object.assign([{transcript: text}], {isFinal: whole})]}); " &
        "else (whole ? it.final : it.partial)({text}); })(#, #)".}
  ## Say words to whatever hears for page, whole or as guess that others follow.

proc failHearing*(error: cstring) {.importjs: "HEARD.hearer.onerror({error: #})".}
  ## Tell page that browser stopped hearing.

proc endHearing*() {.importjs:
    "((it) => it.onend ? it.onend({}) : it.state({state: 'idle'}))(HEARD.hearer)".}
  ## End session with no press, as browser does after long silence.

proc slowHearing*(is_slow: bool) {.importjs: "(HEARD.is_slow = #)".}
  ## Let session end moment after page asks, as real one does, once suite says so.

proc refuseHearing*(is_refused: bool) {.importjs: "(HEARD.is_refused = #)".}
  ## Make next start fail, as where person refuses microphone.

proc startsHeard*(): int {.importjs: "(HEARD.starts)".}
  ## Count starts of session.

proc stopsHeard*(): int {.importjs: "(HEARD.stops)".}
  ## Count ends of session that page asked for.

proc languageHeard*(): cstring {.importjs: "(HEARD.language)".}
  ## Read language that page asked for.

proc pressRecently*(is_recent: bool) {.importjs:
    "Object.defineProperty(navigator, 'userActivation', {value: {isActive: #}, " &
        "configurable: true})".}
  ## Let browser say whether person pressed key or mouse just now.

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
        "stop() { held.stops += 1; if (held.late) hearWhole(held.late); held.late = ''; " &
        "if (!held.is_slow) this.onend({}); } }; " &
        "const hearWhole = (text) => held.hearer.onresult({resultIndex: 0, " &
        "results: [Object.assign([{transcript: text}], {isFinal: true})]}); })()".}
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
        "async stop() { held.stops += 1; if (held.late) this.final({text: held.late}); " &
        "held.late = ''; this.state({state: 'idle'}); }}; })()".}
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

proc lateHearing*(text: cstring) {.importjs: "(HEARD.late = #)".}
  ## Hold words that come whole after page asks session to end, as last ones of real one do.

proc hidePage*(is_hidden: bool) {.importjs:
    "((hidden) => { Object.defineProperty(document, 'hidden', {value: hidden, " &
        "configurable: true}); document.dispatchEvent(new Event('visibilitychange')); })(#)".}
  ## Put page out of sight, as other tab over it does, or back.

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

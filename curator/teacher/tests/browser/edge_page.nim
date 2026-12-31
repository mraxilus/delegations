## Stand at edge of browser for parts of page that keep text: storage, files, host and other tab.
##   Suite of each part loads page anew for each visit, and hash of address says which visit comes.
##     So text that one visit left is what next one opens with.
##   Suite takes file that page gives, and gives one that person chose.

{.experimental: "strictFuncs".}

import std/[asyncjs, jsffi, sequtils, strutils]

import ./[acts, report]


const TURNS_MOST = 2000  ## Bound turns of browser in which it reads file, so lost file ends run.

proc readStorage*(key: cstring): JsObject {.importjs: "localStorage.getItem(#)".}
  ## Read value that browser keeps, null where it keeps none.

proc writeStorage*(key, value: cstring) {.importjs: "localStorage.setItem(#, #)".}
  ## Keep value in browser.

proc refuseStorage*() {.importjs:
    "Object.defineProperty(window, 'localStorage', {get() { throw new Error('refused'); }})".}
  ## Make browser refuse storage at each use.

proc watchFiles*() {.importjs:
    "(() => { HELD.files = []; HTMLAnchorElement.prototype.click = function () { " &
        "HELD.files.push({name: this.download, address: this.href}); }; })()".}
  ## Take each file that page gives by link.

proc nameTaken*(): cstring {.importjs: "(HELD.files.at(-1).name)".}
  ## Read name of last file that page gave.

proc textTaken*(): Future[cstring] {.importjs:
    "fetch(HELD.files.at(-1).address).then((it) => it.text())".}
  ## Read last file that page gave.

proc chooseFile*(input: JsObject, text: cstring) {.importjs:
    "((input, text) => { const chosen = new DataTransfer(); " &
        "chosen.items.add(new File([text], 'mine.nif.txt')); input.files = chosen.files; " &
        "input.dispatchEvent(new Event('change', {bubbles: true})); })(#, #)".}
  ## Choose file of that text, as person does in dialogue of browser.

proc offerHost*() {.importjs:
    "(() => { const save = async () => { if (HELD.code) throw {code: HELD.code}; }; " &
        "window.claude = {use: async (name) => name === 'downloads' ? {save} : null}; })()".}
  ## Stand for host of claude.ai, which saves files.

proc answerFile*(code: cstring) {.importjs: "(HELD.code = #)".}
  ## Let host refuse each file from now on by this code; empty one takes it.

proc sendStorage*(key: cstring, value: JsObject) {.importjs:
    "window.dispatchEvent(new StorageEvent('storage', {key: #, newValue: #}))".}
  ## Tell page that other tab wrote value, as browser does.

proc turnReal*(): Future[void] {.importjs: "new Promise((go) => setTimeout(go, 0))".}
  ## Let browser hand on what it does later, as `toggle` of element that opens.


proc visitNow*(): int =
  ## Give place of visit, which hash of address holds.
  let hash = $WINDOW.location.hash.to(cstring)
  if hash.len > 1: hash[1..^1].parseInt else: 0


proc visitNext*(visits: int) =
  ## Load page for next visit, or post end of run after last one or after first failure.
  let at = visitNow()
  if countFailures() > 0 or at == visits - 1:
    reportEnd(if countFailures() > 0: 1 else: 0)
    return
  WINDOW.location.hash = cstring($(at + 1))
  WINDOW.location.reload()


proc button*(name: string): JsObject =
  ## Find button by its words.
  all("button").filterIt(it.text == name)[0]


proc choose*(input: JsObject, text: string, shown: proc (): string) {.async.} =
  ## Choose file, and wait until page answers it, by change of what suite reads.
  let before = shown()
  input.chooseFile(cstring(text))
  for _ in 1..TURNS_MOST:
    if shown() != before: return
    await turnReal()

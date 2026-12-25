## Reach page and browser for suite: read what page shows, act as person does, and break browser.
##   Machinery of suite alone, so each routine names what it does, and suite says why.
##   Probe that breaks browser wraps function that page calls, so page meets fault where it would.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi]


let  #  Name globals of browser that suite reaches.
  DOCUMENT* {.nodecl, importc: "document".}: JsObject  ## Hold document of page.
  WINDOW* {.nodecl, importc: "window".}: JsObject  ## Hold window of page.

proc byId*(id: cstring): JsObject {.importjs: "document.getElementById(#)".}
  ## Find element of page by id.
proc text*(id: cstring): string = $byId(id).textContent.to(cstring)
  ## Read text of element.
proc isShown*(id: cstring): bool {.importjs:
  "(document.getElementById(#).getClientRects().length > 0)".}
  ## Tell whether element has place on page.
proc count*(selector: cstring): int {.importjs: "document.querySelectorAll(#).length".}
  ## Count elements that selector finds.
proc press*(key, code: cstring, has_alt = false) {.importjs:
  "document.dispatchEvent(new KeyboardEvent('keydown', {key: #, code: #, altKey: #}))".}
  ## Press key as person does.
proc clickAt*(selector: cstring) {.importjs:
  "document.querySelector(#).dispatchEvent(new MouseEvent('click', {detail: 1, bubbles: true}))".}
  ## Click element as pointer does; plain `click()` comes as key does, with no count of clicks.
proc isFocused*(selector: cstring): bool {.importjs:
  "(document.activeElement === document.querySelector(#))".}
  ## Tell whether key would reach element.
proc fetchText*(address: cstring): Future[cstring] {.importjs:
  "fetch(#).then(answer => answer.text())".}
  ## Fetch text of file of server.
proc nextFrame*(): Future[void] {.importjs: "new Promise(done => setTimeout(done, 20))@".}
  ## Let page work, then come back.
proc giveFile*(address, name: cstring): Future[void] {.importjs: """(async (address, name) => {
  const answer = await fetch(address), files = new DataTransfer();
  files.items.add(new File([await answer.arrayBuffer()], name));
  const input = document.getElementById('file');
  input.files = files.files;
  input.dispatchEvent(new Event('change', {bubbles: true}));
})(#, #)""".}
  ## Give page file of server, as person who chooses it does.


proc readOutside*(): seq[cstring] {.importjs: """(() => {
  const found = [], walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let node; node = walker.nextNode();) {
    const element = node.parentElement, text = node.textContent.trim();
    if (!text || element.closest('script, kbd, [translate="no"], .close') || !element.offsetParent)
      continue;
    const range = document.createRange();
    range.selectNodeContents(node);
    const words = range.getBoundingClientRect(), box = element.getBoundingClientRect();
    const is_message = text.startsWith('[') && text.endsWith(']');
    if (!is_message && !element.closest('a')) found.push('no table: ' + text);
    if (words.right > Math.min(innerWidth, box.right) + 1) found.push('past box: ' + text);
  }
  if (document.documentElement.scrollWidth > innerWidth) found.push('page is wider than window');
  return found;
})()""".}
  ## List each text that stands outside brackets of stretched table, or leaves its box or window.
proc readContrast*(selector: cstring): float {.importjs: """(element => {
  const read = color => color.match(/[\d.]+/g).map(Number).slice(0, 3);
  const light = color => color.map(value => value / 255)
    .map(value => value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4)
    .reduce((sum, value, i) => sum + value * [0.2126, 0.7152, 0.0722][i], 0);
  const style = getComputedStyle(element), page = getComputedStyle(document.body);
  const back = read(page.backgroundColor), ink = read(style.color)
    .map((value, i) => value * style.opacity + back[i] * (1 - style.opacity));
  const [low, high] = [light(ink), light(back)].sort((a, b) => a - b);
  return (high + 0.05) / (low + 0.05);
})(document.querySelector(#))""".}
  ## Give contrast of text of element against page, as WCAG 2.2 defines it.
proc measureHidden*(): int {.importjs: """(() => {
  const heard = document.getElementById('heard');
  heard.style.paddingTop = '1500px';
  scrollTo(0, document.documentElement.scrollHeight);
  const text = heard.lastElementChild.getBoundingClientRect();
  const card = document.getElementById('card').getBoundingClientRect();
  heard.style.paddingTop = '';
  return Math.round(text.bottom - card.top);
})()""".}
  ## Count pixels of last syllable that open card hides at end of long page; below 0 where none.



#[ Status, Asks and Copies ]#

proc watchPage*() {.importjs: """(() => {
  const status = document.getElementById('status');
  const post = Worker.prototype.postMessage;
  window.words_said = [];
  window.kinds_asked = [];
  new MutationObserver(() => window.words_said.push(status.textContent))
    .observe(status, {childList: true});
  Worker.prototype.postMessage = function (message, ...rest) {
    window.kinds_asked.push(message.kind);
    return post.call(this, message, ...rest);
  };
  Object.defineProperty(navigator, 'clipboard', {value: {
    writeText: async text => { window.text_copied = text; },
  }});
})()""".}
  ## Remember each word of status, each kind of ask to worker, and last text copied.
proc wordsSaid*(): seq[cstring] {.importjs: "window.words_said@".}
  ## Give words of status, one for each time that page wrote them.
proc kindAsked*(): int {.importjs: "window.kinds_asked.at(-1)@".}
  ## Give kind of last ask to worker.
proc textCopied*(): cstring {.importjs: "window.text_copied@".}
  ## Give last text that page copied.



#[ Microphone ]#

proc watchTracks*() {.importjs: """(() => {
  const media = navigator.mediaDevices, open = media.getUserMedia.bind(media);
  window.tracks_seen = [];
  media.getUserMedia = async wanted => {
    const stream = await open(wanted);
    window.tracks_seen.push(...stream.getTracks());
    return stream;
  };
})()""".}
  ## Remember each track of microphone that browser gives page from now on.
proc countTracks*(): int {.importjs: "window.tracks_seen.length@".}
  ## Count tracks that browser gave.
proc countLive*(): int {.importjs:
  "window.tracks_seen.filter(track => track.readyState === 'live').length@".}
  ## Count tracks that still hear.
proc endTracks*() {.importjs:
  "window.tracks_seen.forEach(track => track.dispatchEvent(new Event('ended')))@".}
  ## Tell page that each track ended, as browser does where person pulls cable.
proc breakTap*(is_broken: bool) {.importjs: """(is_broken => {
  const own = AudioContext.prototype;
  if (is_broken) own.createScriptProcessor = () => { throw new Error('tap is broken'); };
  else delete own.createScriptProcessor;
})(#)""".}
  ## Let browser refuse tap of microphone, or mend it.
proc delayResume*() {.importjs: """(() => {
  const resume = AudioContext.prototype.resume;
  AudioContext.prototype.resume = async function () {
    await resume.call(this);
    while (this.currentTime < 0.3) await new Promise(done => setTimeout(done, 10));
  };
})()""".}
  ## Let audio run for 0.3 s before browser says that it does.

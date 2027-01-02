## Reach elements, audio and worker of browser for script of page.
##   Machinery of page, of no concept of lojban, so it reads no leaf (I.2).
##   Helpers of elements follow `rictadni/app/browser.nim` (II.9).
##   Microphone comes through `createScriptProcessor`, which each browser holds.
##     Rejected: `AudioWorklet`, whose script comes from address of its own, and host of page could
##         refuse that one while it allows worker.
##     Cost: it is old form, which browser may drop, and it runs beside drawing of page.
##   Each promise of browser that can fail gives `nil` in place of its value.
##     So no exception of browser crosses into Nim.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[asyncjs, jsffi]


let  #  Name globals that script reaches.
  DOCUMENT* {.nodecl, importc: "document".}: JsObject  ## Hold document of page.
  IS_WORKER* {.nodecl, importc: "(typeof document === 'undefined')".}: bool
    ## Tell whether script runs as worker, which has no document.

proc now*(): float {.importjs: "performance.now()".}
  ## Give time of browser, in milliseconds.
proc byId*(id: cstring): JsObject {.importjs: "document.getElementById(#)".}
  ## Find element of page by id.
proc listen*(element: JsObject, kind: cstring, handler: proc (event: JsObject)) {.importjs:
  "#.addEventListener(#, #)".}
  ## Wire handler to each event of kind at element.
proc isAbsent*(value: JsObject): bool {.importjs: "(# == null)".}
  ## Tell whether browser gave nothing.
proc toAddress*(name: cstring): cstring {.importjs: "new URL(#, document.baseURI).href".}
  ## Give whole address of file beside page, since worker has no address of its own.
proc toCount*(value: JsObject): int {.importjs: "Number(#)".}
  ## Read number that attribute holds.
proc countBelow*(): int {.importjs:
  "(document.documentElement.scrollHeight - innerHeight - Math.round(scrollY))".}
  ## Count pixels of page below window.
proc dropFrom*(node: JsObject): bool {.importjs: """((node) => {
  const before = node.previousSibling, is_opening = before?.nodeName === 'BR';
  while (node.nextSibling) node.nextSibling.remove();
  node.remove();
  if (is_opening) before.remove();
  return is_opening;
})(#)""".}
  ## Take node out of page, and each one behind it in same element.
  ##   Tell whether node opened new line, whose break then goes too.
proc scrollToEnd*() {.importjs: "scrollTo(0, document.documentElement.scrollHeight)".}
  ## Show end of page.
proc takeKey*(element: JsObject) {.importjs: "#.focus({preventScroll: true})".}
  ## Take key to element, and leave page where person reads.
  ##   Browser would else scroll to what bar holds, since `scroll-padding` of shared style tells it
  ##       that bar hides whatever stands there.
proc isBelow*(element, bar: JsObject): bool {.importjs: """((element, bar) => {
  const top = element.getBoundingClientRect().top;
  return top >= bar.getBoundingClientRect().bottom && top < innerHeight;
})(#, #)""".}
  ## Tell whether element starts in part of window that bar leaves free.
proc firstBelow*(selector: cstring, bar: JsObject): JsObject {.importjs: """((selector, bar) => {
  const foot = bar.getBoundingClientRect().bottom, all = document.querySelectorAll(selector);
  let [low, high] = [0, all.length];
  while (low < high) {
    const middle = (low + high) >> 1;
    if (all[middle].getBoundingClientRect().top < foot) low = middle + 1; else high = middle;
  }
  return all[low];
})(#, #)""".}
  ## Find first element of selector that starts below bar; `undefined` where none does.
  ##   Elements stand in order of lines, so search halves them, and long text costs no more.
proc topOf*(element: JsObject): float {.importjs: "(#.getBoundingClientRect().top)".}
  ## Measure from top of window to top of element, in pixels.
proc isByKey*(event: JsObject): bool {.importjs: "(#.detail === 0)".}
  ## Tell whether key made click, which browser then counts as none.
proc isControlled*(event: JsObject): bool {.importjs:
  "((event) => event.ctrlKey || event.metaKey)(#)".}
  ## Tell whether person holds Ctrl, or key that Mac has in its place.
proc isInField*(event: JsObject): bool {.importjs:
  "((event) => !!event.target.closest?.('input, textarea'))(#)".}
  ## Tell whether person types into field, where each key is letter of theirs.
proc isActive*(): bool {.importjs: "(navigator.userActivation?.isActive ?? true)@".}
  ## Tell whether person pressed key or button just now; browser that cannot tell says so.
proc logError*(message: cstring) {.importjs: "console.error(#)".}
  ## Write message for person who works on page.
proc soon*(handler: proc ()) {.importjs: "setTimeout(#, 0)".}
  ## Run handler once messages that wait are taken.
proc copyText*(text: cstring): Future[bool] {.importjs:
  "(async text => { try { await navigator.clipboard.writeText(text); return true; } " &
      "catch { return false; } })(#)".}
  ## Write text to clipboard; false where browser refuses.



#[ Worker ]#

proc startWorker*(id_script: cstring): JsObject {.importjs: """(id => {
  const script = document.getElementById(id).textContent;
  return new Worker(URL.createObjectURL(new Blob([script], {type: 'text/javascript'})));
})(#)""".}
  ## Start worker that runs same script as page, so both sides of each message are one program.
proc post*(port, message: JsObject) {.importjs: "#.postMessage(#)".}
  ## Send message to other side, which gets copy of it.
proc onMessage*(port: JsObject, handler: proc (message: JsObject)) {.importjs:
  "#.onmessage = (event => (#)(event.data))".}
  ## Wire handler to each message of other side.
proc onFailure*(port: JsObject, handler: proc (reason: cstring)) {.importjs:
  "#.onerror = (event => (#)(event.message))".}
  ## Wire handler to worker that could not start, or that error stopped.
let SELF* {.nodecl, importc: "self".}: JsObject  ## Hold worker itself, as port to page.



#[ Audio ]#

proc count*(samples: JsObject): int {.importjs: "#.length".}
  ## Count samples of typed array.
proc toSamples*(samples: JsObject): seq[float32] {.importjs: "#".}
  ## Read typed array as list of samples, which none of its readers changes.
proc part*(samples: JsObject; first, after: int): JsObject {.importjs: "#.slice(#, #)".}
  ## Copy part of samples.


proc openMicrophone*(): Future[JsObject] {.importjs: """
(async () => {
  let stream = null;
  const release = () => stream?.getTracks().forEach(track => track.stop());
  try {
    stream = await navigator.mediaDevices.getUserMedia({audio: {
      channelCount: 1, autoGainControl: false, echoCancellation: false, noiseSuppression: false}});
    const context = new AudioContext(), source = context.createMediaStreamSource(stream);
    const tap = context.createScriptProcessor(2048, 1, 1);
    source.connect(tap);
    tap.connect(context.destination);
    await context.resume();
    if (!stream.active) throw new Error('microphone ended before it was heard');
    return {
      start: (take, end) => {
        tap.onaudioprocess = event =>
          take(event.inputBuffer.getChannelData(0).slice(), context.sampleRate);
        stream.getTracks().forEach(track => { track.onended = end; });
      },
      close: () => {
        tap.onaudioprocess = null;
        release();
        context.close();
      },
    };
  } catch {
    release();
    return null;
  }
})()@""".}
  ## Ask for microphone, whose audio browser leaves unchanged; `nil` where none works.
  ##   It gives no sound before `start`, so caller is ready for first one.
proc start*(
  microphone: JsObject; take: proc (samples: JsObject, rate: int); finish: proc ()
) {.importjs: "#.start(#, #)".}
  ## Give each piece of audio from now on, and say when microphone ends by itself.
proc close*(microphone: JsObject) {.importjs: "#.close()".}
  ## Give microphone back.


proc decode*(file: JsObject, rate: int): Future[JsObject] {.importjs: """
(async (file, rate) => {
  try {
    const context = new OfflineAudioContext(1, 1, rate);
    const audio = await context.decodeAudioData(await file.arrayBuffer());
    const samples = new Float32Array(audio.length);
    for (let channel = 0; channel < audio.numberOfChannels; channel++) {
      const values = audio.getChannelData(channel);
      for (let i = 0; i < samples.length; i++) samples[i] += values[i] / audio.numberOfChannels;
    }
    return samples;
  } catch { return null; }
})(#, #)""".}
  ## Read recording as one channel at rate, through decoder of browser; `nil` where it has none.


proc join*(pieces: seq[JsObject]; first, count: int): seq[float32] {.importjs: """
((pieces, first, count) => {
  const samples = new Float32Array(count);
  let at = 0;
  for (const piece of pieces) {
    const from = Math.max(0, first - at), to = Math.min(piece.length, first + count - at);
    if (to > from) samples.set(piece.subarray(from, to), at + from - first);
    at += piece.length;
  }
  return samples;
})(#, #, #)""".}
  ## Copy so many samples from pieces that follow each other, from first one on.
proc play*(samples: seq[float32]; rate: int; seconds_fade, seconds_echo: float): JsObject {.
  importjs: """
((samples, rate, seconds_fade, seconds_echo) => {
  const context = new AudioContext(), audio = context.createBuffer(1, samples.length, rate);
  audio.getChannelData(0).set(samples);
  const source = context.createBufferSource(), level = context.createGain();
  let until = performance.now() + 1000 * (audio.duration + seconds_echo);
  source.buffer = audio;
  source.connect(level);
  level.connect(context.destination);
  source.onended = () => context.close();
  source.start();
  return {
    isHeard: () => performance.now() < until,
    stop: () => {
      const now = context.currentTime;
      level.gain.setValueAtTime(1, now);
      level.gain.linearRampToValueAtTime(0, now + seconds_fade);
      source.stop(now + seconds_fade);
      until = Math.min(until, performance.now() + 1000 * (seconds_fade + seconds_echo));
    },
  };
})(#, #, #, #)""".}
  ## Play samples, which bring their own fades; sound that stops early fades too.
proc stop*(sound: JsObject) {.importjs: "#.stop()".}
  ## Stop sound that `play` gave, which may have ended.
proc isHeard*(sound: JsObject): bool {.importjs: "#.isHeard()".}
  ## Tell whether room can still hold sound that `play` gave, i.e. its echo too.
  ##   Clock says so, since sound that browser holds back never says that it ended.
proc silence*(samples: JsObject): JsObject {.importjs: "#.fill(0)".}
  ## Turn samples into silence, in place.

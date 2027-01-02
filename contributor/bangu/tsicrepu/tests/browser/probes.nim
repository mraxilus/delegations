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
proc isApart*(id, id_other: cstring): bool {.importjs: """((id, id_other) => {
  const [one, other] = [id, id_other].map(
    name => document.getElementById(name).getBoundingClientRect());
  return one.right <= other.left || other.right <= one.left || one.bottom <= other.top ||
    other.bottom <= one.top;
})(#, #)""".}
  ## Tell whether boxes of two elements share no place.
proc count*(selector: cstring): int {.importjs: "document.querySelectorAll(#).length".}
  ## Count elements that selector finds.
proc press*(key, code: cstring, has_alt = false) {.importjs:
  "document.dispatchEvent(new KeyboardEvent('keydown', {key: #, code: #, altKey: #}))".}
  ## Press key as person does.
proc pressIn*(id, key, code: cstring) {.importjs: """((id, key, code) => {
  const event = new KeyboardEvent('keydown', {key, code, bubbles: true});
  document.getElementById(id).dispatchEvent(event);
})(#, #, #)""".}
  ## Press key as person does whose focus is on element.
proc writeIn*(id, text: cstring) {.importjs: """((id, text) => {
  const field = document.getElementById(id);
  field.value = text;
  field.dispatchEvent(new Event('input', {bubbles: true}));
})(#, #)""".}
  ## Write text into field as person does, with none of its letters apart.
proc written*(id: cstring): string = $byId(id).value.to(cstring)
  ## Read what field holds.
proc submit*(id: cstring) {.importjs: "document.getElementById(#).requestSubmit()".}
  ## Send form as Enter in its field does.
proc giveText*(id, text: cstring): Future[void] {.importjs: """(async (id, text) => {
  const files = new DataTransfer(), input = document.getElementById(id);
  files.items.add(new File([text], 'settings.nif.txt'));
  input.files = files.files;
  input.dispatchEvent(new Event('change', {bubbles: true}));
  await new Promise(done => setTimeout(done, 20));
})(#, #)""".}
  ## Give page file of that text, as person who chooses it does.
proc textStored*(): cstring {.importjs: "Object.values(localStorage).join('')@".}
  ## Read all that page keeps in browser.
proc breakStorage*() {.importjs:
  "(Storage.prototype.setItem = () => { throw new Error('full'); })@".}
  ## Let browser refuse to keep anything, as private window can.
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
    const edge = element.closest('.page.cut .row') ? Infinity : innerWidth;
    if (words.right > Math.min(edge, box.right) + 1) found.push('past box: ' + text);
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
proc widthsText*(selector: cstring): seq[float] {.importjs: """(selector =>
  [...document.querySelectorAll(selector)].map(element => {
    const range = document.createRange();
    range.selectNodeContents(element);
    return range.getBoundingClientRect().width;
  }))(#)""".}
  ## List width of text of each element, without padding of its box.
proc bottomOf*(element: JsObject): float {.importjs: "(#.getBoundingClientRect().bottom)".}
  ## Measure from top of window to foot of element, in pixels.
proc countMoving*(): int {.importjs: "document.getAnimations().length".}
  ## Count parts of page that still move, as sidebar does while it slides in.
proc midmost*(selector: cstring): JsObject {.importjs: """((selector) => {
  const middle = innerHeight / 2;
  return [...document.querySelectorAll(selector)].find(
    element => element.getBoundingClientRect().top >= middle);
})(#)""".}
  ## Find first element of selector that starts below middle of window.
proc repeatHeard*(count: int) {.importjs: """(count => {
  const heard = document.getElementById('heard');
  heard.innerHTML = heard.innerHTML.repeat(count);
})(#)""".}
  ## Repeat syllables that page wrote, so they fill lines of wide window without minutes of speech.
proc roomsLeft*(): seq[float] {.importjs: """(() => {
  const heard = document.getElementById('heard'), edge = heard.getBoundingClientRect().right;
  const boxes = [...heard.children].map(element => {
    const range = document.createRange();
    range.selectNodeContents(element);
    return range.getBoundingClientRect();
  });
  return boxes.flatMap((box, i) => i > 0 && box.top > (boxes[i - 1].top + boxes[i - 1].bottom) / 2
    ? [edge - boxes[i - 1].right - box.width] : []);
})()""".}
  ## List pixels that each line but last leaves free, past letters that start next line.
  ##   Mark can start line too, since browser breaks one on each side of button.



#[ Status, Asks and Copies ]#

proc watchPage*() {.importjs: """(() => {
  const status = document.getElementById('status');
  const post = Worker.prototype.postMessage;
  window.words_said = [];
  window.kinds_asked = [];
  window.loudness_asked = [];
  new MutationObserver(() => window.words_said.push(status.textContent))
    .observe(status, {childList: true});
  Worker.prototype.postMessage = function (message, ...rest) {
    window.kinds_asked.push(message.kind);
    window.loudness_asked.push((message.samples ?? []).reduce(
      (most, sample) => Math.max(most, Math.abs(sample)), 0));
    return post.call(this, message, ...rest);
  };
  Object.defineProperty(navigator, 'clipboard', {value: {
    writeText: async text => { window.text_copied = text; },
  }});
})()""".}
  ## Remember each word of status, kind and loudest sample of each ask to worker, and last text
  ##     copied.
proc wordsSaid*(): seq[cstring] {.importjs: "window.words_said@".}
  ## Give words of status, one for each time that page wrote them.
proc kindAsked*(): int {.importjs: "window.kinds_asked.at(-1)@".}
  ## Give kind of last ask to worker.
proc kindsAsked*(): int {.importjs: "window.kinds_asked.length@".}
  ## Count asks to worker.
proc loudnessAsked*(count: int): float {.importjs: "Math.max(...window.loudness_asked.slice(-#))".}
  ## Give loudest sample in so many last asks to worker, which is 0 where they hold none.
proc textCopied*(): cstring {.importjs: "window.text_copied@".}
  ## Give last text that page copied.



#[ Sound ]#

proc watchPlayed*() {.importjs: """(() => {
  const own = AudioBufferSourceNode.prototype, {start, stop} = own;
  window.sounds_played = [];
  own.start = function (...rest) {
    const sound = {samples: this.buffer.getChannelData(0), rate: this.buffer.sampleRate,
      is_playing: true};
    window.sounds_played.push(sound);
    this.addEventListener('ended', () => { sound.is_playing = false; });
    this.stop = (...at) => { sound.is_playing = false; stop.apply(this, at); };
    return start.apply(this, rest);
  };
})()""".}
  ## Remember each sound that page plays from now on.
proc countPlayed*(): int {.importjs: "window.sounds_played.length@".}
  ## Count sounds that page played.
proc countPlaying*(): int {.importjs:
  "window.sounds_played.filter(sound => sound.is_playing).length@".}
  ## Count sounds that page plays now, and did not stop.
proc loadRecording*(address: cstring): Future[void] {.importjs: """(async address => {
  const context = new OfflineAudioContext(1, 1, 16000);
  const audio = await context.decodeAudioData(await (await fetch(address)).arrayBuffer());
  const channels = Array.from({length: audio.numberOfChannels}, (_, i) => audio.getChannelData(i));
  window.recording = channels[0].map((_, i) =>
    channels.reduce((sum, channel) => sum + channel[i], 0) / channels.length);
})(#)""".}
  ## Decode recording of server for `comparePlayed`, at rate at which page decodes it.
proc countRecording*(): int {.importjs: "window.recording.length@".}
  ## Count samples that `loadRecording` decoded.
proc comparePlayed*(first, after: int): JsObject {.importjs: """((first, after) => {
  const {samples, rate} = window.sounds_played.at(-1), around = rate / 4;
  const start = Math.max(0, first - around);
  const own = samples.subarray(first - start, after - start);
  const said = window.recording.subarray(first, Math.min(after, window.recording.length));
  const loudest = part => part.reduce((most, sample) => Math.max(most, Math.abs(sample)), 0);
  const multiply = (left, right) => left.reduce((sum, sample, i) => sum + sample * right[i], 0);
  const count_edge = rate / 1000;
  return {
    rate, count: samples.length,
    count_wanted: Math.min(window.recording.length, after + around) - start,
    likeness: multiply(own, said) / Math.sqrt(multiply(own, own) * multiply(said, said)),
    peak: loudest(own), peak_all: loudest(samples), peak_said: loudest(said),
    edge: Math.max(loudest(samples.subarray(0, count_edge)),
      loudest(samples.subarray(-count_edge))),
  };
})(#, #)""".}
  ## Compare last sound that page played with recording that it cut syllable from.
  ##   `likeness` is correlation over syllable, and `edge` is loudest of first and last millisecond.
proc quieten*(share: float) {.importjs: """(share => {
  const own = OfflineAudioContext.prototype, decode = own.decodeAudioData;
  own.decodeAudioData = async function (...rest) {
    const audio = await decode.apply(this, rest);
    for (let channel = 0; channel < audio.numberOfChannels; channel++) {
      const samples = audio.getChannelData(channel);
      samples.forEach((sample, i) => { samples[i] = sample * share; });
    }
    return audio;
  };
})(#)""".}
  ## Let each recording from now on come at share of its level, as from microphone without gain.

proc holdDecode*() {.importjs: """(() => {
  const own = OfflineAudioContext.prototype, decode = own.decodeAudioData;
  const released = new Promise(done => { window.release_decode = done; });
  let count = 0, count_given = 0;
  window.count_decoded = () => count_given;
  own.decodeAudioData = async function (...rest) {
    const is_held = count++ === 0, audio = await decode.apply(this, rest);
    if (is_held) await released;
    count_given++;
    return audio;
  };
})()""".}
  ## Let browser hold next recording back once it is decoded, until `releaseDecode`.
  ##   Each call counts anew, since it wraps probe of call before it.
proc releaseDecode*() {.importjs: "window.release_decode()@".}
  ## Give page recording that `holdDecode` held back.
proc countDecoded*(): int {.importjs: "window.count_decoded()@".}
  ## Count recordings that page got since `holdDecode`.



#[ Worker ]#

proc watchPaces*() {.importjs: """(() => {
  const heard = document.getElementById('heard');
  window.paces_seen = [];
  new MutationObserver(() => {
    const pace = heard.dataset.pace;
    if (window.paces_seen.at(-1) !== pace) window.paces_seen.push(pace);
  }).observe(heard, {attributeFilter: ['data-pace']});
})()""".}
  ## Remember each pace that worker takes from now on.
proc pacesSeen*(): seq[cstring] {.importjs: "window.paces_seen@".}
  ## Give those paces, in order.

proc setClock*(step: int) {.importjs: """(step => {
  if (window.clock) return window.clock.postMessage(step);
  window.clock = new BroadcastChannel('clock');
  const Own = Blob;
  window.Blob = function (parts, options) {
    const clock = '{ let step = ' + step + ', ticks = 0; ' +
      'performance.now = () => (ticks += step); ' +
      'new BroadcastChannel("clock").onmessage = event => { step = event.data; }; }';
    return new Own([clock, ...parts], options);
  };
})(#)""".}
  ## Let clock of worker run so many milliseconds at each look, so its machine looks quick or slow.
  ##   First call comes before worker starts, and each later one changes its clock.
  ##   Script of worker is made from `Blob`, so nothing else on page meets this.
  ##   Library looks at that clock too, so window takes some steps of it.
  ##   Cost: worker then times nothing, so page shows no true time.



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
proc feedMicrophone*(kind_samples, kind_finish, kind_heard: int) {.importjs: """((...kinds) => {
  const post = Worker.prototype.postMessage, watched = new WeakSet();
  window.count_waiting = 0;
  Worker.prototype.postMessage = function (message, ...rest) {
    if (!watched.has(this)) this.addEventListener('message', ({data, isTrusted}) => {
      if (isTrusted && data.kind === kinds[2]) window.count_waiting--;
    });
    watched.add(this);
    [window.worker_fed, window.turn_fed] = [this, message.turn];
    if (kinds.slice(0, 2).includes(message.kind)) window.count_waiting++;
    return post.call(this, message, ...rest);
  };
  AudioContext.prototype.createScriptProcessor = function () {
    return window.tap = this.createGain();
  };
})(#, #, #)""".}
  ## Let microphone hear nothing but what `sayLive` says, and count asks that worker did not answer.
  ##   Worker answers each ask of first two kinds with one of last kind.
proc sayLive*(address: cstring): Future[void] {.importjs: """(async address => {
  const context = new OfflineAudioContext(1, 1, window.tap.context.sampleRate);
  const audio = await context.decodeAudioData(await (await fetch(address)).arrayBuffer());
  const channels = Array.from({length: audio.numberOfChannels}, (_, i) => audio.getChannelData(i));
  const samples = channels[0].map((_, i) =>
    channels.reduce((sum, channel) => sum + channel[i], 0) / channels.length);
  for (let first = 0; first < samples.length; first += 2048) {
    const piece = samples.slice(first, first + 2048);
    window.tap.onaudioprocess({inputBuffer: {getChannelData: () => piece}});
    while (window.count_waiting > 4) await new Promise(done => setTimeout(done, 1));
  }
})(#)""".}
  ## Say recording of server into microphone of `feedMicrophone`, in pieces as browser gives them.
  ##   At most four pieces wait, i.e. 0.2 s, so page falls behind on no machine.

proc countWaiting*(): int {.importjs: "window.count_waiting@".}
  ## Count asks that worker of `feedMicrophone` did not answer.
proc turnFed*(): int {.importjs: "window.turn_fed@".}
  ## Give turn of last ask to that worker.
proc answerAs*(answer: JsObject) {.importjs: """((data) =>
  window.worker_fed.dispatchEvent(new MessageEvent('message', {data: structuredClone(data)}))
)(#)""".}
  ## Give page answer of suite, as if that worker heard it.

proc delayResume*() {.importjs: """(() => {
  const resume = AudioContext.prototype.resume;
  AudioContext.prototype.resume = async function () {
    await resume.call(this);
    while (this.currentTime < 0.3) await new Promise(done => setTimeout(done, 10));
  };
})()""".}
  ## Let audio run for 0.3 s before browser says that it does.
proc breakTracks*(is_broken: bool) {.importjs: """(is_broken => {
  const own = AudioContext.prototype;
  window.resume_own ??= own.resume;
  own.resume = !is_broken ? window.resume_own : async function () {
    window.tracks_seen.forEach(track => track.stop());
    await window.resume_own.call(this);
  };
})(#)""".}
  ## Let each track end before browser says that audio runs, as cable that person pulls then.
proc holdMicrophone*() {.importjs: """(() => {
  const media = navigator.mediaDevices, open = media.getUserMedia.bind(media);
  const released = new Promise(done => { window.release_microphone = done; });
  window.count_held = 0;
  media.getUserMedia = async wanted => {
    window.count_held++;
    await released;
    return open(wanted);
  };
})()""".}
  ## Let browser ask person for microphone, who answers nothing until `releaseMicrophone`.
proc countHeld*(): int {.importjs: "window.count_held@".}
  ## Count how often page asked for microphone since `holdMicrophone`.
proc releaseMicrophone*() {.importjs: "window.release_microphone()@".}
  ## Let person allow microphone that `holdMicrophone` held back.

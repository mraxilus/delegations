## Give program what browser lends to its page: pressed key, file, and text that browser keeps.
##   Page imports this module by its name, and umbrella leaves it out.
##     So terminal, window and suite link no browser.
##   Module shows nothing and holds no word, so page says what came of each act.
##
##   |------------------------------------|-----------------------------------------------------|
##   | Page stands                        | It gives file                                       |
##   |------------------------------------|-----------------------------------------------------|
##   | alone in browser                   | by link with `download`, which this module clicks   |
##   | in frame of host, as of claude.ai  | by `downloads` of host, since frame starts no file  |
##   | in such frame without `downloads`  | never, so page shows no button                      |
##   |------------------------------------|-----------------------------------------------------|
##
##   Browser lists files only after press of person, and refuses voice and eyes in silence.
##     `chooseFile` then leads to button, and page says why.
##   Browser can refuse to keep text, as in private window or in frame of host.
##     `keep` tells so, since person else loses in silence what they set.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/jsffi

import ./[chords, files]


type Giving* {.pure.} = enum  ## Define what came of file that page gave.
  Asked  ## Tell that host asks person, so its answer comes later.
  Taken  ## Tell that browser has file, which is as far as page can see it go.
  Declined  ## Tell that person said no to host.
  Crowded  ## Tell that host takes no more files for moment.
  Failed


var HOST: JsObject
  ## Hold `downloads` of host; undefined where page stands alone, and null where host refuses them.
  ##   Browser calls each handler with event alone, so it is global.



#[ Key ]#

proc isApple*(): bool {.importjs: "/Mac|iPhone|iPad/.test(navigator.platform)".}
  ## Tell whether keyboard has Command, so page names keys so (`toShown`, `toShortcut`).

proc toPress*(event: JsObject): Press =
  ## Read key that event of keyboard holds; Command counts as Control, as person of Mac expects.
  ##   Control counts there too, so person can press what file says.
  let modifiers = [
    Modifier.Control: event.ctrlKey.to(bool) or event.metaKey.to(bool),
    Modifier.Alt: event.altKey.to(bool),
    Modifier.Shift: event.shiftKey.to(bool),
  ]
  result = Press(key: $event.key.to(cstring), code: $event.code.to(cstring))
  for modifier, is_held in modifiers:
    if is_held: result.modifiers.incl modifier



#[ File ]#

proc askHost(answer: proc (host: JsObject)) {.importjs: """((answer) => {
  const host = window.claude;
  const none = window.parent === window ? undefined : null;
  if (!host || !host.use) answer(none);
  else (async () => host.use('downloads'))().then(
    (found) => answer(found || none), () => answer(none));
})(#)""".}
  ## Ask host for `downloads`; frame without such host can start no file.

proc toBlob*(text: cstring): JsObject {.importjs: "new Blob([#], {type: 'text/plain'})".}
  ## Make file of text, as `give` takes it.

proc saveHost(host: JsObject, name: cstring, file: JsObject, answer: proc (code: cstring))
  {.importjs: """((host, name, file, answer) => {
  (async () => host.save({filename: name, data: file}))().then(
    () => answer(''), (error) => answer(String((error && error.code) || 'unavailable')));
})(#, #, #, #)""".}
  ## Offer file through host, and take code of its refusal; empty one says that person has file.

proc saveAlone(name: cstring, file: JsObject) {.importjs: """((name, file) => {
  const link = document.createElement('a');
  link.href = URL.createObjectURL(file); link.download = name; link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 60000);
})(#, #)""".}
  ## Give file by link; browser can read its address after click, so address stays for one minute.


proc whenGiving*(show: proc ()) =
  ## Learn how page gives file, and let it show its button then, where it has such way.
  askHost(proc (host: JsObject) =
    HOST = host
    if not host.isNull: show())


proc give*(file: JsObject, name: string, take: proc (giving: Giving)) =
  ## Give `Blob` of page to person as file, and tell what comes of it; ask `whenGiving` first.
  ##   Text comes as `toBlob`, so no call can swap text and name.
  if HOST.isUndefined:
    saveAlone(cstring(name), file)
    take(Giving.Taken)
    return
  take(Giving.Asked)
  HOST.saveHost(cstring(name), file, proc (code: cstring) =
    take(
      case $code
      of "": Giving.Taken
      of "declined": Giving.Declined
      of "rate_limited": Giving.Crowded
      else: Giving.Failed
    ))


proc isPressed(): bool {.importjs: "(navigator.userActivation?.isActive ?? true)".}
  ## Tell whether person pressed something just now; browser that cannot tell says so.

proc leadTo(node: JsObject) {.importjs: "#.focus({focusVisible: true})".}
  ## Move focus to node with its ring, which browser leaves out once person used mouse.


proc chooseFile*(input, button: JsObject): bool =
  ## List files of person for field `input`; false where no press allows it.
  ##   Focus then stands on button, whose next press lists them, and page says so.
  result = isPressed()
  if result: discard input.click()
  else: button.leadTo


proc readFile*(
  file: JsObject, take: proc (text, name: cstring), refuse: proc (name: cstring)
) {.importjs: """((file, take, refuse) => {
  file.text().then((text) => take(text, file.name), () => refuse(file.name));
})(#, #, #)""".}
  ## Read whole file, as one that person dropped; folder is refused, and so is file that went.


proc whenChosen*(input: JsObject, take: proc (file: JsObject)) =
  ## Take file that person chooses in field `input`, also same one again; first one of several.
  discard input.addEventListener(cstring("change"), proc (event: JsObject) =
    let file = input.files[0]
    input.value = cstring("")
    if not file.isUndefined: take(file))


proc whenChosen*(input: JsObject, take: proc (text, name: cstring), refuse: proc (name: cstring)) =
  ## Take text of file that person chooses in field `input`.
  input.whenChosen(proc (file: JsObject) = file.readFile(take, refuse))



#[ Text that Browser Keeps ]#

proc kept*(key: cstring): cstring {.importjs: """((key) => {
  try { return localStorage.getItem(key) || ''; } catch { return ''; }
})(#)""".}
  ## Read text that browser keeps by key; empty where it keeps none, or refuses.

proc keep*(key, text: cstring): bool {.importjs: """((key, text) => {
  try { localStorage.setItem(key, text); return true; } catch { return false; }
})(#, #)""".}
  ## Keep text by key, and tell whether browser did.
  ##   Pages of one site share keys, so each program opens its own with its name.


proc whenOther*(key: cstring, take: proc (text: string)) =
  ## Take text that other tab of same page keeps by key; empty where it took text away.
  ##   Page then shows first text again, as `openText` gives it.
  ##     Else its next change brings old text back.
  ##   It is text of now, and not that of event, since tab can hear of several at once.
  ##   Trap: page that keeps what it takes here sends it back, and both tabs go on in circle.
  let window {.importc: "window", nodecl.}: JsObject
  discard window.addEventListener(cstring("storage"), proc (event: JsObject) =
    if not event.key.isNull and event.key.to(cstring) != key: return  # Null where all went.
    take($kept(key)))


proc openText*[A](key: cstring, root, first: string, keys: openArray[Key[A]]): string =
  ## Read text of settings that browser keeps, with each key that came later (`withKeys`).
  ##   Text with such key is kept at once, else next read would lose it.
  ##   New person gets `first`, and nothing is kept for them yet.
  result = $kept(key)
  if result.len == 0: return first
  let later = result.withKeys(root, keys)
  if later != result: discard keep(key, cstring(later))
  result = later

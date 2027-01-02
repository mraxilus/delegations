## Give file to person, by route that page learns as it opens, and read one that they choose.
##   Original: `curator/teacher/app/files_page.nim` (Article II.9), which no package gives.
##
##   |-----------------------------------|----------------------------------------------------|
##   | Page stands                       | Route                                              |
##   |-----------------------------------|----------------------------------------------------|
##   | alone in browser                  | link with `download`, which this module clicks     |
##   | in frame of claude.ai             | `downloads` of host, since frame may start no file |
##   | in such frame without `downloads` | none, so page shows no button                      |
##   |-----------------------------------|----------------------------------------------------|
##
##   Module shows nothing itself, so part that gives file says what came of it.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/jsffi


type Giving* {.pure.} = enum  ## Define what came of file that page gave.
  Asked  ## Tell that host asks person, so its answer comes later.
  Taken  ## Tell that browser has file, which is as far as page can see it go.
  Declined
  Failed

var HOST: JsObject  ## Hold `downloads` of host; undefined where page stands alone in browser.

proc askHost(give: proc(host: JsObject)) {.importjs:
    "((give) => { const host = window.claude; if (!host || !host.use) return give(undefined); " &
        "host.use('downloads').then((it) => give(it || null), () => give(null)); })(#)".}
  ## Give `downloads` of host: null where host refuses them, undefined where page has no host.

proc save(host: JsObject; name, text: cstring; take: proc(code: cstring)) {.importjs:
    "((host, name, text, take) => (async () => host.save({filename: name, data: new Blob([text], " &
        "{type: 'text/plain'})}))().then(() => take(''), (e) => take(e && e.code || " &
        "'unavailable')))(#, #, #, #)".}
  ## Offer file to person through host, and take code of refusal, empty where person has file.

proc download(name, text: cstring) {.importjs:
    "((name, text) => { const a = document.createElement('a'); a.download = name; " &
        "a.href = URL.createObjectURL(new Blob([text], {type: 'text/plain'})); a.click(); " &
        "setTimeout(() => URL.revokeObjectURL(a.href), 60000); })(#, #)".}
  ## Give file by link that page clicks itself; browser reads its address after click.

proc isUndefined(value: JsObject): bool {.importjs: "(# === undefined)".}
  ## Test value is that of nothing given.

proc readFile*(input: JsObject, take: proc(text: cstring)) {.importjs:
    "((input, take) => { const file = input.files[0]; input.value = ''; " &
        "if (file) file.text().then(take); })(#, #)".}
  ## Read file that person chose, and forget choice, so that same file can come again.


proc whenGiving*(show: proc()) =
  ## Learn route for files, and let part show its button where page has one.
  askHost(proc(host: JsObject) =
    HOST = host
    if host.isUndefined or not host.isNil: show())


proc give*(text, name: string; take: proc(giving: Giving)) =
  ## Give text to person as file of name, and tell part what comes of it.
  if HOST.isUndefined:
    download(cstring(name), cstring(text))
    take(Giving.Taken)
    return
  take(Giving.Asked)
  HOST.save(cstring(name), cstring(text), proc(code: cstring) =
    take(
      case $code
      of "": Giving.Taken
      of "declined": Giving.Declined
      else: Giving.Failed
    ))

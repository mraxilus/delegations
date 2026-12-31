## Give file to person, by route that page learns as it opens, and take one that they choose.
##
##   |-----------------------------------|----------------------------------------------------|
##   | Page stands                       | Route                                              |
##   |-----------------------------------|----------------------------------------------------|
##   | alone in browser                  | link with `download`, which this module clicks     |
##   | in frame of claude.ai             | `downloads` of host, since frame may start no file |
##   | in such frame without `downloads` | none, so page shows no button                      |
##   |-----------------------------------|----------------------------------------------------|
##
##   Module shows nothing itself, so each part that gives files says what came of it.

{.experimental: "strictFuncs".}

import std/jsffi

import ./browser


type Giving* {.pure.} = enum  ## Define what came of file that page gave.
  Asked  ## Tell that host asks person, so its answer comes later.
  Taken  ## Tell that browser has file, which is as far as page can see it go.
  Declined
  Crowded  ## Tell that host takes no more files for moment.
  Failed

var  #  Hold state of module; browser calls each handler with event alone, so it is global.
  HOST: JsObject  ## Hold `downloads` of host, where page stands in its frame.
  ADDRESS: cstring  ## Hold address of last file, since browser reads it after click.

proc askHost(give: proc (host: JsObject)) {.importjs:
    "((give) => { const host = window.claude; if (!host || !host.use) return give(undefined); " &
        "host.use('downloads').then((it) => give(it || null), () => give(null)); })(#)".}
  ## Give `downloads` of host; none where host refuses them, undefined where page has no host.

proc save(host: JsObject, name: cstring, file: JsObject, take: proc (code: cstring)) {.importjs:
    "((host, name, file, take) => (async () => host.save({filename: name, data: file}))().then(" &
        "() => take(''), (e) => take(e && e.code || 'unavailable')))(#, #, #, #)".}
  ## Offer file to person through host, and take code of refusal, empty where person has file.

proc toFile*(text, kind: cstring): JsObject {.importjs: "new Blob([#], {type: #})".}
  ## Give text as file of media type.

proc toAddress*(file: JsObject): cstring {.importjs: "URL.createObjectURL(#)".}
  ## Give address of file, which browser keeps until page drops it.

proc dropAddress(address: cstring) {.importjs: "URL.revokeObjectURL(#)".}
  ## Let browser drop file of address.


proc readFile*(input: JsObject, take: proc (text: cstring)) {.importjs:
    "((input, take) => { const file = input.files[0]; input.value = ''; " &
        "if (file) file.text().then(take); })(#, #)".}
  ## Read file that person chose, and forget choice, so that same file can come again.


proc whenGiving*(show: proc ()) =
  ## Learn route for files, and then let part show its button, where page has such route.
  askHost(proc (host: JsObject) =
    if host.isNull: return
    HOST = host
    show())


proc give*(file: JsObject, name: string, take: proc (giving: Giving)) =
  ## Give file to person, by route of page, and tell part what comes of it.
  if not HOST.isUndefined:
    take(Giving.Asked)
    HOST.save(cstring(name), file, proc (code: cstring) =
      take(
        case $code
        of "": Giving.Taken
        of "declined": Giving.Declined
        of "rate_limited": Giving.Crowded
        else: Giving.Failed
      ))
    return
  if not ADDRESS.isNil: dropAddress(ADDRESS)
  ADDRESS = file.toAddress
  let link = make("a")
  link.href = ADDRESS
  link.download = cstring(name)
  discard link.click()
  take(Giving.Taken)

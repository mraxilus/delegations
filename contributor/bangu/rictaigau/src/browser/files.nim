## dunda pa datnyvei le prenu gi'e cpacu pa datnyvei ri to `#1935` toi
##
##   |-----------------------------------------|------------------------------------------|
##   | le stuzi be le papri                    | le pluta be le datnyvei                  |
##   |-----------------------------------------|------------------------------------------|
##   | no drata papri                          | pa se jorne poi ponse `download`         |
##   | le korbi pe `claude.ai`                 | le se dunda be `downloads`               |
##   | le korbi poi na se curmi `downloads`    | no pluta                                 |
##   |-----------------------------------------|------------------------------------------|
##
## ni'o le korbi pe `claude.ai` cu to'e curmi pa se jorne poi ponse `download`
##   .i le bartu papri cu dunda `downloads` va'o lo nu le papri cu cpedu ri
##   .i pa bartu prenu cu cpacu no da
##   .i se ki'u bo le papri cu jarco no batke be lo nu dunda fi la'e di'u
##
## ni'o ti fukpi `curator/teacher/app/files_page.nim` to `Article II.9` toi
##   .i le krasi cu cusku ji'a lo du'u le bartu papri cu masno ki'u lo nu ri dunda lo pixra
##   .i ti dunda pa selci'a po'o

{.experimental: "strictFuncs".}

import std/jsffi


type Giving* {.pure.} = enum  ## le jalge be pa nu dunda pa datnyvei
  Taken = "Saved"  ## le samtci cu ponse le datnyvei
  Failed = "Unsaved"  ## le prenu .a le bartu papri cu to'e curmi


var
  HOST: JsObject
    ## le se dunda be le bartu papri
    ##   .i ro fancu pe le samtci cu cpacu pa nu fasnu po'o
    ##   .i se ki'u bo ro fancu cu tcidu ti


proc hostAsked(told: proc(host: JsObject)) {.importjs:
  "(function(f) { var h = window.claude; if (!h || !h.use) return f(undefined); " &
  "h.use('downloads').then(function(n) { f(n || null); }, function() { f(null); }); })(#)".}
  ## cpedu `downloads` le bartu papri
  ##   .i `null` cu cusku lo nu le bartu papri cu to'e curmi
  ##   .i `undefined` cu cusku lo nu no bartu papri cu zvati
proc hostSaved(host: JsObject, name, text: cstring, told: proc(is_taken: bool)) {.importjs:
  "(function(h, n, t, f) { new Promise(function(done) { " &
  "done(h.save({ filename: n, data: new Blob([t], { type: 'text/plain' }) })); })" &
  ".then(function() { f(true); }, function() { f(false); }); })(#, #, #, #)".}
  ## le bartu papri cu dunda le datnyvei ba lo nu le prenu cu curmi
proc linkSaved(name, text: cstring) {.importjs:
  "(function(n, t) { var a = document.createElement('a'); " &
  "a.href = URL.createObjectURL(new Blob([t], { type: 'text/plain' })); a.download = n; " &
  "a.click(); setTimeout(function() { URL.revokeObjectURL(a.href); }, 60000); })(#, #)".}
  ## samcu'a pa se jorne poi dunda le datnyvei
  ##   .i le samtci cu tcidu le judri ba lo nu samcu'a
  ##   .i se ki'u bo le judri cu stali ze'a pa mentu


proc fileRead*(input: JsObject, taken: proc(text: cstring)) {.importjs:
  "(function(i, f) { var file = i.files[0]; i.value = ''; if (file) file.text().then(f); })(#, #)".}
  ## tcidu le datnyvei poi le prenu cu cuxna ke'a
  ##   .i le cuxna cu se vimcu
  ##   .i ki'u bo le prenu cu ka'e cuxna le mintu za'u re'u


proc whenGiving*(shown: proc()) =
  ## gunka `shown` va'o lo nu le papri cu ponse pa pluta be lo nu dunda pa datnyvei
  hostAsked(proc(host: JsObject) =
    if host.isNull: return
    HOST = host
    shown())


proc given*(name, text: string, told: proc(giving: Giving)) =
  ## dunda pa selci'a le prenu ta'i pa datnyvei gi'e cusku le jalge
  if HOST.isUndefined:
    linkSaved(cstring(name), cstring(text))
    told(Giving.Taken)
    return
  HOST.hostSaved(cstring(name), cstring(text), proc(is_taken: bool) =
    told(if is_taken: Giving.Taken else: Giving.Failed))

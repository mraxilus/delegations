## cpacu le batke be pa mupli selci'a ta'i le cmene be ri
##   .i le mupli cu krasi `ricysoho/samples` to `#1605` toi
##   .i lo cipra na pilno le stuzi be le batke ne'i le liste
##   .i ki'u bo pa cnino mupli .a pa se vimcu mupli cu galfi le stuzi
##   .i jdima fa lo nu pa mupli poi se vimcu cu fliba ro cipra poi cmene ri

{.experimental: "strictFuncs".}

import std/[jsffi, sequtils, strutils]

from ricysoho/samples/citri_lo_glibau import TEXT_ARTICLE


const  # lo cmene be lo mupli poi lo cipra cu cuxna ke'a
  NAME_SHORT* = "la .gendlin."  ## le cmene be le cmalu mupli poi zo ni'o cu krasi ke'a
  NAME_TALE* = "cicyractu .e cakyrespa"
    ## le cmene be le lisri poi le papri cu jarco ke'a ca lo nu cfari
  NAME_LONG* = "citri lo glibau"  ## le cmene be le mupli poi zmadu le se viska lo ka clani
  TEXT_WHOLE* = TEXT_ARTICLE.split("\n\n").mapIt(it.splitWhitespace.join(" ")).join("\n")
    ## le prosa pe `NAME_LONG` poi vasru pa clani ju'agri po'o gi'e cfari pa linji bu'u ro zo ni'o
    ##   .i le mupli cu vasru 17 ju'agri poi le gunka cu tcidu ke'a ta'i lo mulno
    ##   .i ku'i lo cipra be lo nu tcidu ta'i lo jufra cu nitcu pa ju'agri poi zmadu
    ##       `LENGTH_WHOLE_MOST` pe `text_layers.nim`


proc sampleNamed*(name: cstring): JsObject {.importjs:
  "(Array.from(document.querySelectorAll('[data-sample]')).find(function(b) { " &
  "return b.textContent === #; }) || null)".}
  ## le batke be pa mupli to `null` va'o lo nu no batke cu ponse le cmene toi

## ralte le selci'a be fi `HTML` be'o poi ro cipra pe le vi datnyveiste cu fasnu ne'i ke'a
##   .i `tools/browser.nim` punji le cmene .e le tadji .e le samtci ne'i le selci'a
##   .i le selci'a cu zvati `tests/` ki'u lo nu `koch drive` cu jinvi lo du'u pa datnyvei poi vasru
##       lo krasi be lo papri cu zbasu pa papri
##   .i `koch drive` cu tcidu no datnyvei pe `tests/` lo nu jdice

{.experimental: "strictFuncs".}


const  # le selci'a be lo papri pe lo cipra
  SKELETON_PAGE* = (
    "<!doctype html><html><head><meta charset=\"utf-8\"><title>",
    "</title></head><body data-mode=\"", "\">", "</body></html>",
  )
    ## le krasi noi lidne le cmene noi lidne le tadji noi lidne le samtci noi lidne le fanmo

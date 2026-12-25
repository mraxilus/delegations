## tcidu ro lerna'u pe pa selci'a pe `JavaScript` ta'i pa nu tcidu to `collector.nim` toi
##   .i le temci cu mapti le ni le selci'a cu clani
##   .i ku'i `runes` cu fukpi le selci'a ca ro lerfu ne'i `JavaScript`
##   .i `tests/browser/suite_points.nim` cu cipra lo du'u ro lerna'u cu mintu le se dunda be `runes`

{.experimental: "strictFuncs".}


proc codePoints*(text: cstring): seq[int]
    {.importjs: "Array.from(#, function(c) { return c.codePointAt(0); })".}
  ## jarco ro lerna'u pe le selci'a ta'i le porsi
  ##   .i le fancu cu korbi `Nim` `JavaScript`

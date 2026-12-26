## cipra lo du'u `tanru.nim` cu dunda le mintu ne'i `JavaScript` .e `C` to `#1635` toi
##   .i le cipra cu vasru le mulno cipra pe `suites/test_tanru.nim` to `Article IX.7` toi
##   .i ki'u bo lo papri cu ciska lo lujvo ta'i `$` pe `Tanru`
##   .i le jvocuxna cu se cipra ta'i pa mulno sisku ne'i le mintu samtci
##
## ni'o `initReporter` cu lidne le mulno cipra
##   .i ki'u bo ro cipra cu gunka ca lo nu le pagbu cu se cpacu

{.experimental: "strictFuncs".}

import ./report


initReporter()


include ../suites/test_tanru


# lo famna'u pe le nu cipra ba lo nu ro cipra cu selsku
reportEnd(if countFailures() > 0: 1 else: 0)

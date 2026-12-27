discard """
action: run
cmd: "nim c --hints:off -d:testing -d:nimUnittestOutputLevel:PRINT_FAILURES $options $file"
matrix: "-d:ricysoho.timed"
"""
## cipra le genturfa'i poi ka'e merli le temci be ro jufra to `src/ricysoho/timings.nim` toi
##   .i le papri pe lo tricu po'o cu pilno le vi selzba
##   .i `test_suites.nim` cu cipra le fadni selzba
##   .i se ki'u bo ro selzba cu ponse pa datnyvei to `Article IX.7` toi

{.experimental: "strictFuncs".}

include "suites/test_timings.nim"

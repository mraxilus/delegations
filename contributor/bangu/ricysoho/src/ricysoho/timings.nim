## curmi lo nu pa samtci cu merli lo temci be lo nu le gerna cu tcidu pa pagbu to `#1764` toi
##   .i `ricysoho.timed` cu cuxna lo nu le vi datnyvei cu curmi
##   .i le papri pe lo tricu po'o cu cuxna to `tools/page.nim` toi
##   .i ji'a le fadni selzba cu vasru no minde pe le vi datnyvei
##
## ni'o le vi datnyvei cu merli no da gi'e nitcu no bakfu
##   .i `live_text.nim` cu cuxna `TIMER` gi'e pilno `tallier`
##   .i ki'u bo le jitro samtci cu cpacu le gerna pu lo nu pa bakfu cu zasti

{.experimental: "strictFuncs".}

const IS_TIMED* {.booldefine: "ricysoho.timed".} = false
  ## xu ro pagbu cu ka'e ponse lo temci be vo'a

when IS_TIMED:
  var TIMER*: proc(is_over: bool): float {.nimcall.}
    ## le merli be lo temci
    ##   .i kunti va'o lo nu no da cu merli to `Article VII.4` toi
    ##   .i se cenba ki'u lo nu pa prenu cu kalri ja ganlo le pagbu poi cusku lo temci


  func timed*(is_over: bool): float =
    ## cfari ja fanmo le temci be pa pagbu gi'e dunda le temci ta'i lo milti snidu
    ##   .i li 0 va'o lo nu le temci cu cfari .a lo nu no da cu merli
    ##   .i `cast` cu curmi lo nu pa `func` cu pilno `TIMER`
    ##   .i ki'u bo le tricu poi le gerna cu zbasu ke'a cu jalge no temci
    {.cast(noSideEffect).}: result = if TIMER.isNil: 0.0 else: TIMER(is_over)

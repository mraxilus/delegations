## punji le mlana pe `STYLE_SIDE` le gapru be le jbobatke pe pa fonxa to `#1920` toi
##   .i pa jbobatke poi kalri cu gapru le dizlo be le papri gi'e galfi no stuzi pe le papri
##   .i `visualViewport` cu cusku le pagbu be le se viska be'o poi le jbobatke na gapru ke'a
##   .i se ki'u bo `fit` cu ciska le re namcu pe le pagbu le mlana ca lo nu pa jbobatke cu kalri
##   .i ca lo drata `fit` cu ciska no namcu
##   .i se ki'u bo `STYLE_SIDE` cu punji le mlana le mulno se viska
##   .i pa papri cu pilno `fit` pa roi ca lo nu le mlana co'a zasti
##
## ni'o pa papri poi zvati pa drata papri cu cpacu no notci be le jbobatke
##   .i `claude.ai` cu jarco so'o lojbo papri ta'i la'e di'u
##   .i se ki'u bo `placeFree` cu smadi le pagbu ca lo nu le prenu ka'e ciska
##   .i jdima fa lo nu le mlana cu tordu ji'a va'o lo nu le prenu cu ponse pa jbobatke poi na zvati
##       le skami
##   .i jdima ji'a fa lo nu le mlana cu tordu va'o lo nu le prenu pu ganlo gau le jbobatke gi'e na
##       cliva le dacti poi se ciska
##
## ni'o le samtci pe `iOS` cu barda pixra le papri ca lo nu pa dacti poi se ciska cu ponse pa cmalu
##     lerfu
##   .i le korbi cu du `16px`
##   .i ca la'e di'u le mlana cu jersi le pagbu poi se viska
##   .i va'o lo nu le prenu cu barda pixra ta'i lo degji kei le mlana cu cpana le mulno papri
##   .i ki'u bo da'i pa mlana poi jersi `visualViewport` cu mipri le se barda pixra
##
## ni'o le samtci cu sepli `style.nim`
##   .i ki'u bo pa papri poi no da se ciska ne'i ke'a cu nitcu le javni po'o
##   .i la rictaigau cu krasi le samtci to `#1928` toi
##
## ni'o no da pu cipra le samtci ne'i pa fonxa
##   .i ki'u bo `headless Chromium` cu ponse no jbobatke
##   .i se ki'u bo le cipra cu galfi `visualViewport` ta'i vo'a to `browser/suite_side.nim` toi

{.experimental: "strictFuncs".}

import std/options

when defined(js):
  import std/jsffi


const  # lo namcu poi `placeFree` cu smadi sepi'o ke'a
  SHARE_FREE = 0.5
    ## le pagbu be le se viska be'o poi pa jbobatke na gapru ke'a
    ##   .i na se merli
    ##   .i ki'u bo le namcu cu krasi lo nu pa jbobatke cu gapru ji'i `0.4`
  SHARE_KEYBOARD = 0.85
    ## pa ni clani poi mleca le vi pagbu be le traji cu cusku lo nu pa jbobatke cu kalri
    ##   .i na se merli


type
  Place* = tuple[top, height: float]
    ## lo stuzi je clani be le pagbu be le se viska be'o poi pa jbobatke na gapru ke'a

  View* = object  ## le se cusku pe le samtci pe pa papri
    width*, height*: float
      ## le ni ganra .e le ni clani be le papri
      ##   .i pa nu barda pixra na galfi ri
    seen*: Place  ## le pagbu poi `visualViewport` cu cusku ke'a
    scale*: float  ## lo ni le prenu .a le samtci pu barda pixra le papri
    is_guessing*: bool
      ## lo du'u xu kau le papri cu cpacu no notci be le jbobatke kei .e lo du'u xu kau le prenu
      ##     ka'e ciska

  Largest* = tuple[width, height: float]
    ## le traji ni clani be le papri ca lo nu le ni ganra cu stali


func grow*(largest: var Largest, view: View) =
  ## morji le traji ni clani be le papri
  ##   .i pa fonxa poi se carna cu ponse pa drata ni ganra
  ##   .i ca lo nu pa jbobatke cu kalri le ni clani be le papri cu ka'e cmalu
  ##   .i se ki'u bo le pu ni ganra cu basti le traji
  ##   .i ki'u bo ri cu jibni le mulno ni clani ba lo nu pa fonxa cu se carna
  if view.width != largest.width:
    let is_turned = (largest.width < largest.height) != (view.width < view.height)
    largest = (view.width, if is_turned: largest.width else: 0.0)
  largest.height = max(largest.height, view.height)


func placeFree*(view: View, most: float): Option[Place] =
  ## dunda le pagbu be le se viska be'o poi le jbobatke pe pa fonxa na gapru ke'a
  ##   .i dunda no da va'o lo nu no jbobatke cu kalri
  ##   .i `most` cu du le ni clani be le papri pu lo nu le jbobatke cu kalri to `grow` toi
  ##   .i pa nu barda pixra cu cmalu gau le se viska gi'e na sinxa lo nu pa jbobatke cu kalri
  ##   .i se ki'u bo le ni clani cu se pilji `scale`
  if view.seen.height * view.scale < SHARE_KEYBOARD * most: some(view.seen)
  elif view.is_guessing: some((0.0, SHARE_FREE * most))
  else: none(Place)


when defined(js):
  proc listened(target: JsObject, name: cstring, handler: proc()) {.importjs:
    "#.addEventListener(#, #)".}
    ## gunka `handler` ca ro lo nu `name` cu fasnu
  proc later(window: JsObject, handler: proc()) {.importjs: "#.setTimeout(#, 0)".}
    ## gunka `handler` ba lo nu ro ca nu fasnu cu mulno
  proc hasVisual(window: JsObject): bool {.importjs: "(!!#.visualViewport)".}
    ## jdice lo du'u xu kau le samtci pe le papri cu ponse `visualViewport`
  proc isTyping(window: JsObject): bool {.importjs: """(function(window) {
    var node = window.document.activeElement;
    return !!node && node.matches(':read-write') && node.inputMode !== 'none';
  })(#)""".}
    ## jdice lo du'u xu kau le prenu ka'e ciska
    ##   .i `:read-write` cu cuxna no batke .e no dacti poi le prenu cu ka'e tcidu po'o
  proc isFramed(window: JsObject): bool {.importjs: """(function(window) {
    return window.parent !== window && !!window.matchMedia &&
      window.matchMedia('(hover: none) and (pointer: coarse)').matches;
  })(#)""".}
    ## jdice lo du'u xu kau le papri cu zvati pa drata papri ne'i pa fonxa .a pa simsa


  proc view(window: JsObject): View =
    ## dunda ro da poi le samtci pe le papri cu cusku ke'a
    ##   .i `innerHeight` cu cenba ca lo nu barda pixra le papri ne'i `iOS`
    ##   .i se ki'u bo le ni clani cu klama `clientHeight`
    let root = window.document.documentElement
    result = View(
      width: root.clientWidth.to(float),
      height: root.clientHeight.to(float),
      scale: 1.0,
      is_guessing: window.isFramed and window.isTyping,
    )
    result.seen = (0.0, result.height)
    if not window.hasVisual: return
    let visual = window.visualViewport
    result.seen = (visual.offsetTop.to(float), visual.height.to(float))
    result.scale = visual.scale.to(float)


  proc fit*(side: JsObject) =
    ## punji `side` le gapru be le jbobatke pe pa fonxa ca ro lo nu le se viska cu cenba
    ##   .i `side` cu du le mlana pe `STYLE_SIDE` gi'e cpacu `--view-top` .e `--view-height`
    ##   .i no drata dacti cu cpacu le re namcu
    ##   .i ki'u bo da'i le skami cu jdice le tarmi be ro dacti pe le papri za'u re'u
    ##   .i le mlana cu cenba ba lo nu pa nu samcu'a cu mulno
    ##   .i ki'u bo pa degji cu vimcu le cuxna pe pa batke le selci'a pu lo nu samcu'a
    ##   .i da'i le batke cu muvdu gi'e se ki'u bo cpacu no nu samcu'a
    let window = side.ownerDocument.defaultView
    var
      largest: Largest
      shown = none(Place)  # le namcu poi ca se ciska
    proc fitted() =
      ## ciska ja vimcu le re namcu va'o lo nu ri cenba
      let view = window.view
      largest.grow(view)
      let place = view.placeFree(largest.height)
      if place == shown: return
      shown = place
      if place.isNone:
        for name in [cstring("--view-top"), "--view-height"]:
          discard side.style.removeProperty(name)
        return
      discard side.style.setProperty(cstring("--view-top"), cstring($place.get.top & "px"))
      discard side.style.setProperty(cstring("--view-height"), cstring($place.get.height & "px"))
    fitted()
    window.listened("resize", fitted)
    if window.hasVisual:
      for name in [cstring("resize"), "scroll"]: window.visualViewport.listened(name, fitted)
    for name in [cstring("focusin"), "focusout"]:
      window.document.listened(name, proc() = window.later(fitted))

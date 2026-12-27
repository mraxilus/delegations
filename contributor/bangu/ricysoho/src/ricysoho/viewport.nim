## punji le mlana pe `STYLE_SIDE` le gapru be le jbobatke pe pa fonxa to `#1920` toi
##   .i pa jbobatke poi kalri cu gapru le dizlo be le papri gi'e galfi no stuzi pe le papri
##   .i `visualViewport` cu cusku le pagbu be le se viska be'o poi le jbobatke na gapru ke'a
##   .i se ki'u bo `fit` cu ciska le re namcu pe le pagbu le mlana ca ro lo nu ri cenba
##   .i pa papri cu pilno `fit` pa roi ca lo nu le mlana co'a zasti
##
## ni'o pa papri poi zvati pa drata papri cu cpacu no notci be le jbobatke
##   .i `claude.ai` cu jarco so'o lojbo papri ta'i la'e di'u
##   .i se ki'u bo `heightFree` cu smadi le ni clani ca lo nu le prenu ka'e ciska
##   .i jdima fa lo nu le mlana cu tordu ji'a va'o lo nu le prenu cu ponse pa jbobatke poi na zvati
##       le skami
##
## ni'o le samtci cu sepli `style.nim`
##   .i ki'u bo pa papri poi no da se ciska ne'i ke'a cu nitcu le javni po'o
##   .i la rictaigau cu krasi le samtci to `#1928` toi
##
## ni'o no da pu cipra le samtci ne'i pa fonxa
##   .i ki'u bo `headless Chromium` cu ponse no jbobatke
##   .i se ki'u bo le cipra cu galfi `visualViewport` ta'i vo'a to `browser/suite_side.nim` toi

{.experimental: "strictFuncs".}

when defined(js):
  import std/jsffi


const  # lo namcu poi `heightFree` cu smadi sepi'o ke'a
  SHARE_FREE* = 0.5
    ## le pagbu be le se viska be'o poi pa jbobatke na gapru ke'a
    ##   .i na se merli
    ##   .i ki'u bo le namcu cu krasi lo nu pa jbobatke cu gapru ji'i `0.4`
  SHARE_KEYBOARD* = 0.85
    ## pa ni clani poi mleca le vi pagbu be le traji cu cusku lo nu pa jbobatke cu kalri
    ##   .i na se merli


func heightFree*(visual, most: float, is_typing: bool): float =
  ## dunda le ni clani be le pagbu be le se viska be'o poi le jbobatke pe pa fonxa na gapru ke'a
  ##   .i `visual` cu du le ni clani poi le samtci pe le papri cu cusku ke'a
  ##   .i `most` cu du le ni clani be le papri pu lo nu le jbobatke cu kalri
  ##   .i `is_typing` cu jetnu va'o lo nu le papri cu cpacu no notci be le jbobatke kei .e lo nu le
  ##       prenu ka'e ciska
  ##   .i va'o la'e di'u le fancu cu smadi `SHARE_FREE`
  ##   .i ku'i pa ni clani poi pu mleca `SHARE_KEYBOARD` cu cusku ri
  if not is_typing or visual < SHARE_KEYBOARD * most: visual else: SHARE_FREE * most


when defined(js):
  type
    Place = tuple[top, height: float]
      ## lo stuzi je clani be le pagbu be le se viska be'o poi le mlana ka'e cpana ke'a

    Largest = tuple[width, height: float]
      ## le traji ni clani be le se viska ca lo nu le ni ganra cu stali
      ##   .i pa fonxa poi se carna cu ponse pa drata traji


  proc listened(target: JsObject, name: cstring, handler: proc()) {.importjs:
    "#.addEventListener(#, #)".}
    ## gunka `handler` ca ro lo nu `name` cu fasnu
  proc later(view: JsObject, handler: proc()) {.importjs: "#.setTimeout(#, 0)".}
    ## gunka `handler` ba lo nu ro ca nu fasnu cu mulno
  proc number(view: JsObject, name: cstring): float {.importjs: "(#[#])".}
    ## dunda pa namcu pe le canko
  proc hasVisual(view: JsObject): bool {.importjs: "(!!#.visualViewport)".}
    ## jdice lo du'u xu kau le samtci pe le papri cu ponse `visualViewport`
  proc isTyping(view: JsObject): bool {.importjs: """(function(view) {
    var node = view.document.activeElement;
    return !!node && (node.isContentEditable || node.matches('textarea, input:not([type=button], ' +
      '[type=checkbox], [type=color], [type=file], [type=image], [type=radio], [type=range], ' +
      '[type=reset], [type=submit])'));
  })(#)""".}
    ## jdice lo du'u xu kau le prenu ka'e ciska
    ##   .i pa klesi be `input` be'o poi pa batke cu cpedu no jbobatke
  proc isFramed(view: JsObject): bool {.importjs: """(function(view) {
    return view.parent !== view && !!view.matchMedia &&
      view.matchMedia('(hover: none) and (pointer: coarse)').matches;
  })(#)""".}
    ## jdice lo du'u xu kau le papri cu zvati pa drata papri ne'i pa fonxa .a pa simsa


  proc place(view: JsObject, largest: var Largest): Place =
    ## dunda le pagbu be le se viska be'o poi le mlana ka'e cpana ke'a
    ##   .i pa nu barda pixra le papri ta'i lo degji cu galfi `visualViewport` ji'a
    ##   .i ca la'e di'u le mlana cu cpana le mulno se viska gi'e muvdu kansa le papri
    ##   .i ki'u bo da'i pa mlana poi jersi `visualViewport` cu mipri le se barda pixra
    let (width, height) = (view.number("innerWidth"), view.number("innerHeight"))
    if width != largest.width: largest = (width, 0.0)
    largest.height = max(largest.height, height)
    var (top, visual) = (0.0, height)  # le samtci poi cusku no da
    if view.hasVisual:
      if abs(view.visualViewport.number("scale") - 1) > 0.01: return (0.0, height)
      top = view.visualViewport.number("offsetTop")
      visual = view.visualViewport.number("height")
    (top, visual.heightFree(largest.height, is_typing = view.isTyping and view.isFramed))


  proc fit*(side: JsObject) =
    ## punji `side` le gapru be le jbobatke pe pa fonxa ca ro lo nu le se viska cu cenba
    ##   .i `side` cu du le mlana pe `STYLE_SIDE` gi'e cpacu `--view-top` .e `--view-height`
    ##   .i no drata dacti cu cpacu le re namcu
    ##   .i ki'u bo da'i le skami cu jdice le tarmi be ro dacti pe le papri za'u re'u
    ##   .i le mlana cu cenba ba lo nu pa nu samcu'a cu mulno
    ##   .i ki'u bo pa degji cu vimcu le cuxna pe pa batke le selci'a pu lo nu samcu'a
    ##   .i da'i le batke cu muvdu gi'e se ki'u bo cpacu no nu samcu'a
    let view = side.ownerDocument.defaultView
    var
      largest: Largest
      shown: Place = (-1.0, -1.0)  # le namcu poi pu se ciska
    proc fitted() =
      ## ciska le re namcu va'o lo nu ri cenba
      let place = view.place(largest)
      if place == shown: return
      shown = place
      discard side.style.setProperty(cstring("--view-top"), cstring($place.top & "px"))
      discard side.style.setProperty(cstring("--view-height"), cstring($place.height & "px"))
    fitted()
    view.listened("resize", fitted)
    if view.hasVisual:
      for name in [cstring("resize"), "scroll"]: view.visualViewport.listened(name, fitted)
    for name in [cstring("focusin"), "focusout"]:
      view.document.listened(name, proc() = view.later(fitted))

## jitro le mlana pe `STYLE_SIDE` ne'i pa papri to `#1920` toi
##   .i `toggleSide` cu kalri ja ganlo le mlana gi'e rinka lo nu le se danre cu se viska
##   .i `watchSide` cu sepli le selci'a le mlana ca ro lo nu le mlana cu cenba
##   .i `fitSide` cu punji le mlana le gapru be le jbobatke pe pa fonxa
##   .i pa papri cu pilno `fitSide` pa roi ca lo nu le mlana co'a zasti
##
## ni'o le mlana cu zvati le dizlo be le canko gi'e na galfi lo ni ganra be lo linji
##   .i se ki'u bo no linji cu se katna
##   .i jdima fa lo nu le mlana cu gapru le dizlo linji
##   .i se ki'u bo pa valsi poi se danre gi'e se gapru le mlana cu muvdu le gapru be le mlana
##   .i ji'a le fanmo be le papri cu cpacu pa kunti stuzi poi clani le mlana
##
## ni'o pa papri poi co'a pilno le mlana cu bilga lo nu vimcu ro javni poi punji le karda pa stuzi
##   .i mupli fa lo nu `position: fixed` cu punji le karda le bartu be le mlana
##   .i ca la'e di'u `fitSide` cu galfi no stuzi be le karda
##
## ni'o pa jbobatke poi kalri cu gapru le dizlo be le papri gi'e galfi no stuzi pe le papri
##   .i `visualViewport` cu cusku le pagbu be le se viska be'o poi le jbobatke na gapru ke'a
##   .i se ki'u bo `fitSide` cu ciska le re namcu pe le pagbu le mlana ca lo nu pa jbobatke cu kalri
##   .i ca lo drata `fitSide` cu ciska no namcu
##
## ni'o pa papri poi zvati pa drata papri cu cpacu no notci be le jbobatke
##   .i `claude.ai` cu jarco so'o lojbo papri ta'i la'e di'u
##   .i se ki'u bo `placeFree` cu smadi le pagbu ca lo nu le prenu ka'e ciska
##   .i jdima fa lo nu le mlana cu zvati le midju be le canko ji'a va'o lo nu le prenu cu ponse pa
##       jbobatke poi na zvati le skami
##   .i ca la'e di'u le selci'a cu se viska le cnita be le mlana ji'a
##   .i va'o lo nu le papri cu cmalu binxo ca lo nu le prenu ka'e ciska kei `placeFree` na smadi
##   .i ki'u bo le bartu papri pu cmalu gau le papri ki'u le jbobatke
##   .i jdima fa lo nu pa drata krinu be la'e di'u cu rinka lo nu le jbobatke cu gapru le se vasru
##   .i jdima ji'a fa lo nu la'e di'u cu fasnu va'o lo nu le prenu pu ganlo gau le jbobatke gi'e na
##       cliva le dacti poi se ciska
##   .i le bartu papri cu ka'e muvdu le nenri papri fi le gapru ki'u le jbobatke
##   .i ro nu pencu cu cusku le ni muvdu to `readCorner` toi
##   .i ki'u bo pa degji cu ponse pa stuzi ne'i le skami .e pa stuzi ne'i le papri
##
## ni'o le samtci pe `iOS` cu barda pixra le papri ca lo nu pa dacti poi se ciska cu ponse pa cmalu
##     lerfu
##   .i le korbi cu du `16px`
##   .i ca la'e di'u le se vasru cu jersi le pagbu poi se viska
##   .i va'o lo nu le prenu cu barda pixra ta'i lo degji kei `fitSide` cu ciska no namcu
##   .i ki'u bo da'i pa mlana poi jersi `visualViewport` cu mipri le se barda pixra
##
## ni'o le samtci cu sepli `style.nim`
##   .i ki'u bo pa papri poi pilno pa drata samtci cu nitcu le javni po'o
##   .i la rictaigau cu krasi le samtci to `#1928` .e `#2099` toi
##
## ni'o no da pu cipra le samtci ne'i pa fonxa
##   .i ki'u bo `headless Chromium` cu ponse no jbobatke
##   .i se ki'u bo le cipra cu galfi `visualViewport` ta'i vo'a to `browser/suite_side.nim` toi

{.experimental: "strictFuncs".}

import std/options

when defined(js):
  import std/jsffi


const  # lo namcu poi `placeFree` .e `readCorner` cu pilno ke'a
  SHARE_FREE = 0.5
    ## le pagbu be le se viska be'o poi pa jbobatke na gapru ke'a
    ##   .i na se merli
    ##   .i ki'u bo le namcu cu krasi lo nu pa jbobatke cu gapru ji'i `0.4`
  SHARE_KEYBOARD = 0.85
    ## pa ni clani poi mleca le vi pagbu be le traji cu cusku lo nu pa jbobatke cu kalri
    ##   .i na se merli
  GAP_EDGE = 28.0
    ## le ni pa dacti poi le samtci cu muvdu le papri ke'a cu darno le gapru linji .a le mlana
    ##     to `px` toi
    ##   .i `72px` pe `STYLE_SHARED` cu sumji `44px` `28px`
    ##   .i `44px` cu du le ni pa porsi pe le linji cu clani
    ##   .i `STYLE_SIDE` cu pilno le mintu namcu
  SLACK_CORNER = 1.0
    ## lo ni le zunle be le papri cu ka'e cenba ca lo nu pa degji po'o cu pencu to `px` toi
    ##   .i le skami cu jibgau le stuzi be le degji pa mulno namcu


type
  Place* = tuple[top, foot: float]
    ## le ni le pagbu poi na se gapru pa jbobatke cu sepli le gapru .e le dizlo be le papri

  Corner* = tuple[left, top: float]
    ## le stuzi be le zunle gapru kojna be le papri ne'i le skami

  View* = object  ## le se cusku pe le samtci pe pa papri
    width*, height*: float
      ## le ni ganra .e le ni clani be le papri
      ##   .i pa nu barda pixra na galfi ri
    seen*: tuple[top, height: float]  ## le pagbu poi `visualViewport` cu cusku ke'a
    scale*: float  ## lo ni le prenu .a le samtci pu barda pixra le papri
    is_guessing*: bool
      ## lo du'u xu kau le papri cu cpacu no notci be le jbobatke kei .e lo du'u xu kau le prenu
      ##     ka'e ciska

  Pose = object  ## le se morji pe pa ni ganra be le papri
    width, height: float  ## `height` cu du le traji ni clani
    corner: Option[Corner]  ## le stuzi be le papri pu lo nu le jbobatke cu kalri

  Fitting* = object
    ## le se morji be `fitSide`
    ##   .i pa fonxa cu ponse re ni ganra
    ##   .i se ki'u bo ri ka'e carna gi'e xruti ca lo nu le jbobatke cu kalri
    poses: array[2, Pose]  ## le pamoi cu srana le ca ni ganra
    shift: float  ## le ni le bartu papri ca muvdu le papri fi le gapru



func grow*(fitting: var Fitting, view: View) =
  ## morji le traji ni clani be le papri be'o poi ponse le ca ni ganra
  ##   .i ca lo nu le prenu ka'e ciska le bartu papri cu ka'e cmalu gau le papri ki'u pa jbobatke
  ##   .i ca lo drata no jbobatke cu kalri
  ##   .i se ki'u bo le ca ni clani cu traji
  ##   .i da'i pa purci ni clani poi zmadu cu cusku lo nu pa jbobatke cu kalri
  ##   .i le ni le bartu papri pu muvdu le papri cu srana pa ni ganra po'o
  ##   .i le pu ni ganra cu cfari le traji pe pa cnino ni ganra
  ##   .i ki'u bo ri cu jibni le mulno ni clani ba lo nu pa fonxa cu se carna
  template pose: untyped = fitting.poses[0]
    ## datcme le se morji pe le ca ni ganra
  if pose.width != view.width:
    swap(fitting.poses[0], fitting.poses[1])
    fitting.shift = 0.0
    if pose.width != view.width:
      let
        former = fitting.poses[1].width
        is_turned = (former < fitting.poses[1].height) != (view.width < view.height)
      pose = Pose(width: view.width, height: if is_turned: former else: 0.0)
  pose.height = (if view.is_guessing: max(pose.height, view.height) else: view.height)


func readCorner*(fitting: var Fitting, corner: Corner, is_guessing: bool) =
  ## tcidu le ni le bartu papri pu muvdu le papri ki'u pa jbobatke
  ##   .i `corner` cu klama pa nu pencu
  ##   .i va'o lo nu no jbobatke cu kalri kei ri du le stuzi be le papri
  ##   .i va'o lo nu ri kalri kei le traji be ro `corner` cu go'i
  ##   .i ki'u bo le bartu papri cu muvdu le papri fi le gapru po'o
  ##   .i pa papri poi se barda pixra cu cusku lo jitfa stuzi
  ##   .i ki'u bo le stuzi cu cenba ta'i le stuzi be le degji
  ##   .i ji'a pa jbobatke cu muvdu no papri fi le zunle .a le pritu
  ##   .i se ki'u bo pa cenba stuzi be le zunle cu cusku lo nu le papri cu se barda pixra
  template low: untyped = fitting.poses[0].corner
    ## datcme le stuzi poi se morji
  if not is_guessing or low.isNone: low = some(corner)
  elif abs(corner.left - low.get.left) > SLACK_CORNER: return
  else: low = some((corner.left, max(low.get.top, corner.top)))
  fitting.shift = low.get.top - corner.top


func placeFree*(fitting: Fitting, view: View): Option[Place] =
  ## dunda le stuzi be le pagbu be le papri be'o poi le jbobatke pe pa fonxa na gapru ke'a
  ##   .i dunda no da va'o lo nu no jbobatke cu kalri
  ##   .i `grow` cu bilga lo nu morji `view` pu ti
  ##   .i pa nu barda pixra cu cmalu gau le se viska gi'e na sinxa lo nu pa jbobatke cu kalri
  ##   .i se ki'u bo le ni clani cu se pilji `scale`
  ##   .i le bartu papri cu muvdu le papri lo ni na zmadu le ni pa jbobatke cu gapru ke'a
  ##   .i se ki'u bo pa srera se tcidu cu catke no mlana le bartu be le papri
  let most = fitting.poses[0].height
  if view.seen.height * view.scale < SHARE_KEYBOARD * most:
    return some((view.seen.top, max(0.0, view.height - view.seen.top - view.seen.height)))
  if not view.is_guessing: return none(Place)
  let
    covered = view.height - SHARE_FREE * most
    top = min(fitting.shift, covered)
  some((top, covered - top))


when defined(js):
  const SLACK_HEIGHT = 1.0
    ## le ni pa clani ka'e frica le jetnu to `px` toi
    ##   .i `scrollHeight` cu jibgau le ni clani pa mulno namcu


  type Cause {.pure.} = enum  ## le krinu be lo nu `fitPage` cu gunka
    Pressed  ## le prenu ca danre pa dacti pe le selci'a
    Resized  ## le canko .a le jbobatke cu cenba
    Grown  ## le mlana cu cenba lo tarmi gi'a kalri secau lo nu cmene pa se danre


  proc listened(target: JsObject, name: cstring, handler: proc(event: JsObject)) {.importjs:
    "#.addEventListener(#, #, {capture: true, passive: true})".}
    ## gunka `handler` ca ro lo nu `name` cu fasnu
    ##   .i `capture` cu cpacu ji'a lo nu fasnu poi pa dacti pe le papri cu sisti ke'a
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
  proc isFramed(window: JsObject): bool {.importjs:
    "(function(window) { return window.parent !== window; })(#)".}
    ## jdice lo du'u xu kau le papri cu zvati pa drata papri
  proc isThumbed(window: JsObject): bool {.importjs: "(function(window) { return " &
    "window.matchMedia('(hover: none) and (pointer: coarse)').matches; })(#)".}
    ## jdice lo du'u xu kau lo degji cu jitro le skami
  proc fingers(event: JsObject): int {.importjs: "(#.touches.length)".}
    ## le te kancu be lo degji poi ca'o pencu le skami
  proc leftAt(event: JsObject): float {.importjs:
    "(function(touch) { return touch.screenX - touch.clientX; })(#.changedTouches[0])".}
    ## le stuzi be le zunle be le papri ne'i le skami
  proc topAt(event: JsObject): float {.importjs:
    "(function(touch) { return touch.screenY - touch.clientY; })(#.changedTouches[0])".}
    ## le stuzi be le gapru be le papri ne'i le skami
  proc scrolled(window: JsObject, top: float) {.importjs:
    "#.scrollTo({top: #, behavior: 'instant'})".}
    ## muvdu le papri le stuzi po'u `top` ca pa nu gunka
    ##   .i pa papri ka'e cpedu lo nu ro nu muvdu cu masno
  proc measured(nodes: openArray[JsObject], handler: proc()) {.importjs: """((nodes, handler) => {
    const observer = new nodes[0].ownerDocument.defaultView.ResizeObserver(handler);
    nodes.forEach(node => observer.observe(node));
  })(#, #)""".}
    ## gunka `handler` ca lo krasi .e ro lo nu le tarmi be pa dacti be fi `nodes` cu cenba
    ##   .i le skami cu cusku la'e di'u pu lo nu pixra
  proc topOf(node: JsObject): float {.importjs: "(#.getBoundingClientRect().top)".}
    ## le stuzi be le gapru be pa dacti ne'i le se viska
  proc foot(node: JsObject): float {.importjs: "(#.getBoundingClientRect().bottom)".}
    ## le stuzi be le dizlo be pa dacti ne'i le se viska
  proc hasClass(page: JsObject, name: cstring): bool {.importjs: "(#.classList.contains(#))".}
    ## jdice lo du'u xu kau `page` cu ponse le klesi
  proc toggled(page: JsObject, name: cstring, is_on: bool) {.importjs: "#.classList.toggle(#, #)".}
    ## punji ja vimcu pa klesi
  proc isWatched(page: JsObject): bool {.importjs: "(!!#.sideWatched)".}
    ## jdice lo du'u xu kau `watchSide` pu gunka
  proc pressed(page, place: JsObject): bool {.importjs: """((page, place) => {
    if (!place || place === page.sidePlace || place.closest('.side')) return false;
    page.sidePlace = place;
    return true;
  })(#, #)""".}
    ## morji `place` gi'e jdice lo du'u xu kau ri cnino
    ##   .i pa dacti poi le mlana cu vasru ke'a na muvdu kansa le papri
    ##   .i se ki'u bo le romoi se cpedu poi na go'i cu stali le se morji
    ##   .i ji'a go'i va'o lo nu no da se cpedu
  proc known(page: JsObject): JsObject {.importjs: "(#.sidePlace || null)".}
    ## le se morji be `pressed`
    ##   .i pa dacti poi pu cliva le papri cu zvati li 0 gi'e se ki'u bo se mipri no da
  proc forgotten(page: JsObject) {.importjs: "(#.sidePlace = null)".}
    ## vimcu le se morji be `pressed`
  proc cover*(page: JsObject): float {.importjs: "(#.sideRoom || 0)".}
    ## le ni le mlana pe `page` cu gapru le dizlo pagbu be le canko to `px` toi
    ##   .i ri du li 0 va'o lo nu le mlana cu ganlo gi'a vasru pa tricu
    ##   .i pa jbobatke poi kalri cu zmadu gau ri
    ##   .i ki'u bo ca la'e di'u le mlana cu zvati le gapru be le jbobatke
    ##   .i ri du le se morji be `watchSide` .e `toggleSide` gi'e se ki'u bo tcidu no stuzi
    ##   .i jdima fa lo nu ba lo nu pa drata samtci cu galfi le mlana kei le namcu cu cenba ca le
    ##       bavla'i pixra
    ##   .i se ki'u bo pa papri poi punji le klesi ta'i vo'a cu bilga lo nu denpa le pixra pu lo nu
    ##       ri muvdu le se danre
  proc covered(page: JsObject, room: float) {.importjs: """((page, room) => {
    const document = page.ownerDocument;
    page.sideRoom = room;
    [document.documentElement, ...document.querySelectorAll('.frames, .floating')].forEach(node =>
      node.style.setProperty('--side-room', room + 'px'));
  })(#, #)""".}
    ## ciska `--side-room` gi'e morji le namcu
    ##   .i le papri .e le vreji be lo temci .e ro dacti poi ponse `.floating` cu cpacu le namcu
    ##   .i no dacti cu cpacu le namcu pa drata dacti to `@property` toi
  proc roomFoot(page: JsObject): float {.importjs: "(#.sideFoot || 0)".}
    ## le se morji be `footed`
  proc footed(page: JsObject, room: float) {.importjs: """((page, room) => {
    if (room === (page.sideFoot || 0)) return;
    page.sideFoot = room;
    page.ownerDocument.documentElement.style.paddingBottom = room ? room + 'px' : '';
  })(#, #)""".}
    ## punji pa kunti stuzi poi clani `room` le fanmo be le papri gi'e morji le namcu
  proc heightFormer(page: JsObject): float {.importjs: "(#.sideHeight || 0)".}
    ## le ni clani be le canko ca le romoi nu `fitPage` cu gunka
  proc footNeeded(page: JsObject): float {.importjs: "(#.sideEnd || 0)".}
    ## le stuzi poi le papri cu bilga lo nu klama ke'a ja'e lo nu no da muvdu
  proc kept(page: JsObject, height, foot: float) {.importjs:
    "Object.assign(#, {sideHeight: #, sideEnd: #})".}
    ## morji le namcu be `heightFormer` .e le namcu be `footNeeded`


  proc isGuessing(window: JsObject): bool = window.isFramed and window.isThumbed and window.isTyping
    ## jdice lo du'u xu kau pa jbobatke ka'e kalri secau lo nu le papri cu cpacu pa notci


  proc heightClient(window: JsObject): float {.importjs:
    "(#.document.documentElement.clientHeight)".}
    ## le ni clani be le papri
    ##   .i `innerHeight` cu cenba ca lo nu barda pixra le papri ne'i `iOS`


  proc heightWindow(side: JsObject): float =
    ## le ni clani be le canko
    ##   .i pa fonxa ka'e mipri pa pagbu be le samtci
    ##   .i ca la'e di'u le mlana cu clani zmadu le papri gi'e klama le dizlo be le skami
    ##   .i se ki'u bo le traji be le re ni clani cu se pilno
    max(side.ownerDocument.defaultView.heightClient, side.offsetHeight.to(float))


  proc view(side: JsObject): View =
    ## dunda ro da poi le samtci pe le papri cu cusku ke'a
    let
      window = side.ownerDocument.defaultView
      root = window.document.documentElement
    result = View(
      width: root.clientWidth.to(float),
      height: side.heightWindow,
      scale: 1.0,
      is_guessing: window.isGuessing,
    )
    result.seen = (0.0, result.height)
    if not window.hasVisual: return
    let visual = window.visualViewport
    result.seen = (visual.offsetTop.to(float), visual.height.to(float))
    result.scale = visual.scale.to(float)


  proc heightCovered(side: JsObject): float =
    ## merli le namcu poi `cover` cu dunda ke'a
    ##   .i ri klama `offsetTop` ki'u lo nu le mlana cu muvdu le gapru ze'a lo nu kalri
    if side.closest(cstring(".page")).hasClass("structured"): return 0.0
    side.offsetHeight.to(float) - side.querySelector(cstring(".side-body")).offsetTop.to(float)


  proc fitFoot(page: JsObject) =
    ## punji le kunti stuzi poi mapti `footNeeded` le fanmo be le papri
    ##   .i ri clani su'o le mlana
    ##   .i se ki'u bo le romoi linji cu ka'e klama le gapru be le mlana
    let bare = page.ownerDocument.documentElement.scrollHeight.to(float) - page.roomFoot
    page.footed(max(page.cover, page.footNeeded - bare))


  proc placed(page: JsObject, at: float) =
    ## muvdu le papri le stuzi po'u `at` ba lo nu jmina le kunti stuzi poi ri claxu
    let
      side = page.querySelector(cstring(".side"))
      height = side.heightWindow
    page.kept(height, foot = at + height)
    page.fitFoot
    let window = page.ownerDocument.defaultView
    if at != window.scrollY.to(float): window.scrolled(at)


  proc fitPage(page: JsObject, at: float, cause: Cause) =
    ## sepli le selci'a le mlana ba lo nu le mlana .a le canko cu cenba
    ##   .i `at` cu du le stuzi be le papri pu lo nu cenba
    ##   .i le samtci ka'e muvdu le papri ca lo nu le papri cu cmalu binxo
    ##
    ## ni'o le mlana cu cpana le selci'a gi'e na galfi le stuzi be pa linji
    ##   .i se ki'u bo ti muvdu le papri va'o lo nu le mlana cu mipri le se danre kei po'o
    ##   .i va'o lo nu no da ca se danre kei le dacti poi pu se viska ku'o po'o cu se muvdu
    ##   .i ki'u bo da'i le prenu pu muvdu le papri gi'e tcidu pa drata stuzi
    ##   .i ca lo nu le prenu cu ciska kei le dacti poi se ciska cu basti le se danre
    ##   .i ca lo nu le jbobatke .a le canko cu cenba kei ri cu muvdu ji'a va'o lo nu ri se mipri
    ##   .i ki'u bo le prenu cu catlu ri
    let
      window = page.ownerDocument.defaultView
      side = page.querySelector(cstring(".side"))
      (height, height_former) = (side.heightWindow, page.heightFormer)
      (room, former) = (side.heightCovered, page.cover)
    if room != former: page.covered(room)

    # muvdu le se danre .a le dacti poi se ciska le gapru be le mlana
    let
      is_field = cause != Cause.Pressed and window.isTyping and
          not side.contains(window.document.activeElement).to(bool)
      known = (if is_field: window.document.activeElement else: page.known)
    var wanted = at
    if room > 0 and not known.isNil:
      let
        sunk = window.scrollY.to(float) - at
        (top, foot) = (known.topOf + sunk, known.foot + sunk)
        bar = page.querySelector(cstring(".bar"))
        highest = (if bar.isNil: 0.0 else: bar.foot) + GAP_EDGE
        lowest = height - room - GAP_EDGE - (foot - top)
        is_wanted = cause == Cause.Pressed or (is_field and cause == Cause.Resized)
        is_seen = (if is_wanted: top < max(height, height_former)
          else: foot <= height_former - former)
      # pa clani dacti poi se ciska cu stali
      #   .i ki'u bo no da cusku le stuzi be le linji pe le korbi ne'i ri
      if foot > height - room and is_seen and not (is_field and lowest < highest):
        wanted = max(at, at + top - max(lowest, highest))
    page.placed(wanted)


  proc fitSide*(side: JsObject) =
    ## punji le se vasru be `side` le gapru be le jbobatke pe pa fonxa ca ro lo nu ri cenba
    ##   .i `side` cu du le mlana pe `STYLE_SIDE` gi'e cpacu `--view-top` .e `--view-foot`
    ##   .i no drata dacti cu cpacu le re namcu
    ##   .i ki'u bo da'i le skami cu jdice le tarmi be ro dacti pe le papri za'u re'u
    ##   .i le mlana cu cenba ba lo nu pa nu samcu'a .a pa nu muvdu le papri cu mulno
    ##   .i ki'u bo pa degji cu vimcu le cuxna pe pa batke le selci'a pu lo nu samcu'a
    ##   .i da'i le batke cu muvdu gi'e se ki'u bo cpacu no nu samcu'a
    ##
    ## ni'o le samtci ka'e muvdu le se viska secau lo nu galfi le ni clani be ri
    ##   .i ca la'e di'u le mlana cu muvdu gi'e na cenba lo tarmi
    ##   .i se ki'u bo `watchSide` cu cpacu no notci
    ##   .i ti cu galfi le namcu be `cover` po'o
    ##   .i ki'u bo da'i pa nu muvdu le papri cu jinga le degji
    let
      window = side.ownerDocument.defaultView
      page = side.closest(cstring(".page"))
    var
      fitting: Fitting
      height_seen = 0.0  # le ni clani be le se viska ca le purci nu ciska
      shown = none(Place)  # le namcu poi ca se ciska
      is_pinched = false  # le ca nu pencu pu pilno re degji
      is_dragged = false  # le degji poi pencu le papri pu muvdu
    proc fitted() =
      ## ciska ja vimcu le re namcu va'o lo nu ri cenba
      let view = side.view
      fitting.grow(view)
      let place = fitting.placeFree(view)
      if place == shown: return
      let is_moved = shown.isSome and place.isSome and view.seen.height == height_seen
      (shown, height_seen) = (place, view.seen.height)
      if place.isNone:
        for name in [cstring("--view-top"), "--view-foot"]:
          discard side.style.removeProperty(name)
      else:
        discard side.style.setProperty(cstring("--view-top"), cstring($place.get.top & "px"))
        discard side.style.setProperty(cstring("--view-foot"), cstring($place.get.foot & "px"))

      # le selci'a cu sepli le mlana
      if not page.isWatched: return
      if is_moved: page.covered(side.heightCovered)
      else: page.fitPage(window.scrollY.to(float), Cause.Resized)
    proc touched(event: JsObject, is_moving: bool) =
      ## tcidu le stuzi be le papri ta'i pa nu pencu poi pilno pa degji
      ##   .i re degji cu ka'e barda pixra le papri
      ##   .i se ki'u bo pa nu pencu poi pu pilno re degji cu cusku no da
      is_dragged = is_moving
      is_pinched = event.fingers > 1 or (is_pinched and is_moving)
      if is_pinched: return
      fitting.readCorner((event.leftAt, event.topAt), window.isGuessing)

    fitted()
    window.listened("resize", proc(event: JsObject) = fitted())
    if window.hasVisual:
      for name in [cstring("resize"), "scroll"]:
        window.visualViewport.listened(name, proc(event: JsObject) = fitted())

    # lo papri poi zvati pa drata papri po'o cu nitcu lo nu smadi
    #   .i ki'u bo `visualViewport` cu cusku ro da lo drata papri
    if not window.isFramed: return
    let document = window.document
    for name in [cstring("focusin"), "focusout", "click"]:
      document.listened(name, proc(event: JsObject) = window.later(fitted))
    document.listened("touchstart", proc(event: JsObject) = event.touched(is_moving = false))
    document.listened("touchmove", proc(event: JsObject) = event.touched(is_moving = true))
    document.listened("touchend", proc(event: JsObject) =
      if is_dragged: fitted())


  proc watchSide*(page: JsObject) =
    ## zukte `fitPage` ca ro lo nu le mlana pe `page` .a le canko cu cenba
    ##   .i pa cnino karda ka'e zenba gau le ni gapru
    ##   .i pa fonxa poi se carna cu cmalu gau le canko
    ##   .i le bartu papri ji'a ka'e go'i ki'u pa jbobatke
    ##   .i `toggleSide` cu pilno ti
    ##   .i pa papri poi punji le klesi ta'i vo'a cu bilga lo nu pilno ti pa roi
    ##
    ## ni'o le kunti stuzi poi zmadu le mlana cu cliva ca lo nu le prenu cu muvdu le papri fi le
    ##     gapru .a lo nu le selci'a cu banro
    ##   .i ki'u bo ca la'e di'u no da nitcu ri
    ##   .i ri cu cliva ji'a ca lo nu le ni ganra be le canko cu cenba
    ##   .i ki'u bo le ni clani be le selci'a cu cenba ca la'e di'u
    ##   .i le samtci cu tcidu no stuzi ze'a lo nu no kunti stuzi cu zmadu le mlana
    let
      window = page.ownerDocument.defaultView
      root = window.document.documentElement
      side = page.querySelector(cstring(".side"))
    page.sideWatched = true
    page.kept(side.heightWindow, foot = 0.0)
    measured([side, side.querySelector(cstring(".side-body"))], proc() =
      if side.heightCovered != page.cover:
        page.fitPage(window.scrollY.to(float), Cause.Grown))

    # vimcu le kunti stuzi poi no da ca nitcu ke'a
    #   .i pa xadba be `px` na vimcu da
    #   .i ki'u bo da'i ro nu vimcu cu muvdu le papri gi'e rinka pa drata nu vimcu
    measured([page], proc() =
      if page.roomFoot > page.cover: page.fitFoot)
    window.listened("scroll", proc(event: JsObject) =
      if page.roomFoot <= page.cover: return
      let foot = window.scrollY.to(float) + side.heightWindow
      if page.footNeeded - foot < SLACK_HEIGHT: return
      page.kept(page.heightFormer, foot)
      page.fitFoot)

    # le canko cu cenba
    #   .i pa fonxa ka'e galfi le ni clani be le mlana po'o ca lo nu le prenu cu muvdu le papri
    #   .i la'e di'u cu muvdu no da
    var (width, height) = (root.clientWidth.to(float), window.heightClient)
    window.listened("resize", proc(event: JsObject) =
      let (width_former, height_former) = (width, height)
      (width, height) = (root.clientWidth.to(float), window.heightClient)
      if width != width_former: page.footed(page.cover)
      elif height == height_former: return
      page.fitPage(window.scrollY.to(float), Cause.Resized))


  proc watchBar(page: JsObject) =
    ## merli le ni clani be le gapru linji pe `page` ca ro lo nu le linji cu cenba
    ##   .i le papri cu pilno `--bar-room` lo nu le linji na gapru pa dacti poi le papri cu muvdu
    ##       ke'a ki'u le samtci
    ##
    ## ni'o pa linji po'o cu se merli
    ##   .i pa papri cu bilga lo nu le linji cu zvati pu lo nu le mlana co'a kalri .e lo nu no drata
    ##       linji cu basti
    ##   .i le skami cu cusku le ni clani ca lo nu pixra
    ##   .i se ki'u bo pa nu muvdu poi fasnu pu la'e di'u cu pilno le purci namcu
    let bar = page.querySelector(cstring(".bar"))
    if bar.isNil: return
    measured([bar], proc() =
      let room = bar.offsetHeight.to(float) + GAP_EDGE
      discard page.ownerDocument.documentElement.style.setProperty(
        cstring("--bar-room"), cstring($room & "px")
      ))


  proc watchOnce(page: JsObject) =
    ## gunka `watchBar` .e `watchSide` pa roi
    if page.isWatched: return
    page.watchBar
    page.watchSide


  proc scrollPage*(page: JsObject, at: float) =
    ## muvdu le papri pe `page` le stuzi po'u `at` ca pa nu gunka
    ##   .i va'o lo nu le papri cu tordu kei pa kunti stuzi cu se jmina le fanmo be ri
    ##   .i le kunti stuzi cu cliva ca lo nu no da ca nitcu ri to `watchSide` toi
    ##   .i la rictadni cu pilno ti ki'u lo nu le linji cu cenba pu lo nu le mlana cu kalri
    page.watchOnce
    page.placed(at)


  proc toggleSide*(page: JsObject, is_shown: bool, place: JsObject = nil) =
    ## kalri ja ganlo le mlana pe `page` noi ponse le klesi po'u `.page`
    ##   .i `place` cu du le dacti poi le prenu cu tcidu ke'a mu'u le se danre
    ##   .i `document.activeElement` na mapti la'e di'u
    ##   .i ki'u bo pa nu danre pa batke ne'i `Safari` cu cuxna no da
    ##   .i va'o lo nu le mlana cu mipri `place` kei le papri cu muvdu ja'e lo nu ri se viska
    ##   .i pa papri poi basti `place` pu la'e di'u cu bilga lo nu cpedu za'u re'u
    ##   .i va'o lo nu no `place` cu se cmene kei le purci se danre na ca se srana
    ##
    ## ni'o va'o lo nu no da cenba kei no stuzi cu se tcidu
    ##   .i ki'u bo pa nu tcidu cu rinka lo nu le skami cu jdice le stuzi be ro dacti
    ##   .i jdima fa lo nu no da cu muvdu va'o lo nu le prenu za'u re'u danre le mintu dacti
    let
      is_changed = page.hasClass("sided") != is_shown
      is_new = page.pressed(place)
    page.watchOnce
    if not is_changed and not (is_shown and is_new): return
    let at = page.ownerDocument.defaultView.scrollY.to(float)
    page.toggled("sided", is_shown)
    if is_shown: page.toggled("met", true)
    if is_shown and place.isNil: page.forgotten
    page.fitPage(at, if is_shown and not place.isNil: Cause.Pressed else: Cause.Grown)

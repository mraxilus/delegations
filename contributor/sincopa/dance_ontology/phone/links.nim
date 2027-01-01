## Decide what phone does to link each band, and to keep it linked all night.
##
##   |----------|----------------------------------------------------------------------|
##   | Code     | Meaning                                                              |
##   |----------|----------------------------------------------------------------------|
##   | Thing    | what of band phone reads, writes or listens to                       |
##   | Order    | what phone is asked to do next                                       |
##   | Link     | one band that person chose, and how its link stands                  |
##   | next     | what phone should do now, or nothing                                 |
##   | stood    | link stands; other verbs beside it take what else phone was told     |
##   |----------|----------------------------------------------------------------------|
##
##   Phone tells what happened, and `next` says what to do; neither knows of other.
##     So whole night of faults runs in suite, on clock that suite moves.
##   Android answers one question at time, and link hangs for half minute on one with no answer.
##     So `next` asks nothing while question is open.
##     Band that still sends keeps its link then, and only one that is silent too is linked anew.
##   Band is told its limb and its hours before it sends, since answers got lost beside heap.
##   Each number here comes from logs of one phone and one band, 2026-12-28 (issue 2061).

{.experimental: "strictFuncs".}

import std/options

import ./renewals
import ../capture/[bands, bundles, packets, recalls, tallies, waits]


export renewals


type
  Thing* {.pure.} = enum  ## Define what of band phone reads, writes or listens to.
    None, Packets, Limb, Rest, Health, Missing, Update, Updated,
    Loudness  ## Stand for how strongly phone hears band, which phone knows by itself.

  Order* {.pure.} = enum  ## Define what phone is asked to do.
    None,
    Open,  ## Ask for link now; phone gives that up by itself after half minute.
    Await,  ## Ask for link however long it takes.
    Hurry,  ## Ask for quick link and for large messages.
    Find,  ## Ask what band offers.
    Write, Read, Listen,
    Weigh,  ## Ask how strongly phone hears band.
    Cut,  ## Ask band to end link.
    Close  ## Forget link, whether band answered or not.

  Errand* = object  ## Define one thing that phone is asked to do.
    order*: Order
    thing*: Thing
    bytes*: seq[uint8]

  Step* {.pure.} = enum  ## Define how far link is.
    Resting, Opening, Sizing, Finding, Telling, Linked, Cutting,
    Lost  ## Say that band never came, and nobody looks for it.

  Wish* = object  ## Define what person wants of band now.
    limb*: Limb
    minutes*: int  ## Let band sleep so long after it lost phone.
    is_on*: bool  ## Say whether Bluetooth of phone is on.
    is_recording*: bool  ## Say that band's readings are kept now, so new program waits.

  Link* = object  ## Define one band that person chose, and how its link stands.
    step*: Step
    tally*: Tally
    wait*: Wait
    renewal*: Renewal
    program*: uint32  ## Hold number of program of band; nought until packet told it.
    model*: Model
    loud*: int  ## Hold how strongly phone hears band, in decibels under milliwatt.
    breaks*, came*: int  ## Count links that broke, and packets that came.
    vain: int  ## Count links in row that stood, and broke before band sent.
    longest*: float  ## Hold longest time between two packets, in milliseconds.
    offers: set[Thing]
    recall: Recall
    since, due: float  ## Hold when step began, and when next try or question may come.
    heard: float  ## Hold when last packet came, or when link began to send.
    came_at: float  ## Hold when last packet came, over whichever link.
    looked: float  ## Hold when band was last asked how it does.
    asked: Thing  ## Hold open question, whose answer has not come.
    asked_at: float
    limb_told: Limb
    minutes_told: int
    is_patient, is_proven, is_hurried, is_sized, is_weighed: bool


const
  MS_AGAIN = 300.0  ## Try again so long after link broke.
  MS_GONE = 3000.0
    ## Try again so long after phone cut link itself, which Android says is done at once.
    ##   Its radio takes up to two and half seconds, seven times of eight.
    ##     Sooner try gets old link back, which is dead.
  MS_VAIN = 10_000.0  ## Try again so long after link broke, where many broke in row.
  VAIN_MOST = 5  ## Take so many links in row that broke before band sent as many.
  MS_OFF = 3000.0  ## Look so often whether Bluetooth is on again.
  MS_SIZE = 2000.0  ## Wait so long for phone to say how large messages may be; some never do.
  MS_STEP = 40_000.0  ## Give up try that phone never answers; it gives up by itself after 30 s.
  MS_ANSWER = 3000.0  ## Wait so long for answer of band that is silent too.
  MS_QUIET = 1000.0  ## Take band as silent after so long: it sends some 14 packets meanwhile.
  MS_SILENT = 8000.0  ## Link band anew that sent nothing for so long.
  MS_CUT = 2000.0  ## Wait so long for band to end link.
  MS_CALM = 2000.0  ## Ask nothing small of band until it has sent for so long.
  MS_LOOK = 5000.0  ## Ask so often how band does.


func enter(link: var Link; step: Step; now: float) = (link.step, link.since) = (step, now)
  ## Let link be at this step from now on.


func initLink*(now: float): Link = Link(step: Step.Resting, due: now)
  ## Look for band that person chose, from now on.


func isLinked*(link: Link): bool = link.step == Step.Linked
  ## Say whether band sends.


func isProven*(link: Link): bool = link.is_proven
  ## Say whether band has sent since person chose it.


func isAsked*(link: Link): bool = Thing.Missing in link.offers
  ## Say whether program of band closes gaps.


func isSilent(link: Link; now, ms: float): bool = now - link.heard > ms
  ## Say whether nothing came from band for so long.


func isCaughtUp*(link: Link, now: float): bool =
  ## Say whether band sends what happens now, and holds nothing that phone lacks.
  link.isLinked and not link.tally.isBlank and link.wait.isLive(now)


func isGapped*(link: Link): bool = link.isAsked and link.tally.gaps(0).mask != 0
  ## Say whether some packets never came that band may still give.



#[ Told by Phone ]#

func stood*(link: var Link, now: float) =
  ## Take that link stands, over which nothing was asked yet.
  if link.step notin {Step.Resting, Step.Opening}: return
  link.enter Step.Sizing, now
  inc link.vain
  (link.is_hurried, link.is_sized, link.is_weighed) = (false, false, false)
  link.offers = {}
  link.asked = Thing.None
  (link.limb_told, link.minutes_told) = (Limb.None, 0)


func sized*(link: var Link) = link.is_sized = true
  ## Take that phone said how large messages may be.


func found*(link: var Link; offers: set[Thing]; now: float) =
  ## Take what band offers.
  if link.step != Step.Finding: return
  link.offers = offers
  if Thing.Packets in offers: link.enter Step.Telling, now
  else: link.since = now - MS_STEP - 1.0  # It is no band, or phone missed what it is.


func broke*(link: var Link, now: float) =
  ## Take that link is gone, whoever ended it, or that try for one failed.
  if link.step in {Step.Resting, Step.Lost}: return
  let
    was = link.step
    is_vain = link.vain >= VAIN_MOST
  if link.isLinked: inc link.breaks
  link.renewal.broke
  link.asked = Thing.None
  # Give up what never answered, what is no band, and what nobody can link after many tries.
  #   Link that stood, offered what band offers and broke shows that band is near.
  let is_strange = was == Step.Cutting and Thing.Packets notin link.offers
  if not link.is_proven and (was == Step.Opening or is_strange or is_vain):
    link.enter Step.Lost, now
    return
  link.is_patient = was == Step.Opening  # Quick try first, and one that waits once that fails.
  link.due = now + (if was == Step.Cutting: MS_GONE elif is_vain: MS_VAIN else: MS_AGAIN)
  link.enter Step.Resting, now


func untell(link: var Link) =
  ## Take that last question never reached band, so that it hears of its limb or its hours again.
  if link.asked == Thing.Limb: link.limb_told = Limb.None
  if link.asked == Thing.Rest: link.minutes_told = 0
  link.asked = Thing.None


func refused*(link: var Link, now: float) =
  ## Take that phone was too busy for last question, so that it comes again.
  link.untell
  link.due = now + MS_AGAIN


func answered*(link: var Link; thing: Thing; is_good: bool; bytes: openArray[uint8]; now: float) =
  ## Take answer of band to question on this thing.
  if thing != link.asked: return
  if is_good: link.asked = Thing.None
  else:
    link.untell
    link.due = now + MS_AGAIN
    if thing == Thing.Packets: link.since = now - MS_STEP - 1.0
    return
  case thing
  of Thing.Packets:
    link.enter Step.Linked, now
    link.is_proven = true
    link.vain = 0
    (link.heard, link.looked) = (now, now)
  of Thing.Update: link.renewal.written
  of Thing.Updated: link.renewal.told bytes
  of Thing.None, Thing.Limb, Thing.Rest, Thing.Health, Thing.Missing, Thing.Loudness: discard


func weighed*(link: var Link, loud: int) =
  ## Take how strongly phone hears band; band is asked next how it does.
  if link.asked != Thing.Loudness: return
  (link.loud, link.is_weighed) = (loud, true)
  link.asked = Thing.None


func silence*(link: Link, now: float): float =
  ## Get longest time without packet, up to now, in milliseconds; breaks count too.
  if link.came > 0: max(link.longest, now - link.came_at) else: 0.0


func heard*(
  link: var Link;
  now: float;
  bytes: openArray[byte]
): tuple[coming: Coming, packet: Option[Packet]] =
  ## Take packet, say what it is to those before it, and open it.
  ##   One that nobody can open passes for copy, and has no packet.
  ##     It leaves band silent, so link that cuts each packet is soon made anew.
  ##       Phone cuts so where it did not settle on large messages.
  ##   Hot path: 14 times each second for each band.
  result.coming = Coming.Copy
  result.packet = bytes.unpack
  if result.packet.isNone: return
  link.longest = link.silence(now)
  (link.heard, link.came_at) = (now, now)
  inc link.came
  template packet: untyped = result.packet.get
    ## Alias packet, since `let` of object copies it.
  (link.program, link.model) = (packet.program, packet.model)
  let tick = float(packet.tick + uint64(packet.span)) / 1000.0
  result.coming = link.tally.tell(packet.sequence, packet.tick)
  case result.coming
  of Coming.Copy, Coming.Early: discard
  of Coming.Next: link.wait.add now, tick
  of Coming.Late: discard  # It says nothing of newest reading.
  of Coming.Anew: (link.wait, link.recall) = (initWait(now, tick), Recall())



#[ Asked of Phone ]#

func ask(link: var Link; now: float; order: Order; thing: Thing; bytes: seq[uint8] = @[]): Errand =
  ## Ask band one question, which stays open until its answer comes.
  (link.asked, link.asked_at) = (thing, now)
  Errand(order: order, thing: thing, bytes: bytes)


func cut(link: var Link, now: float): Errand =
  ## End link that is no good.
  if link.isLinked: inc link.breaks
  link.enter Step.Cutting, now
  Errand(order: Order.Cut)


func tell(link: var Link; wish: Wish; now: float): Errand =
  ## Tell band what it does not know yet: its limb first, and then how long to stay awake.
  if Thing.Limb in link.offers and wish.limb notin {Limb.None, link.limb_told}:
    link.limb_told = wish.limb
    return link.ask(now, Order.Write, Thing.Limb, @[uint8(ord(wish.limb))])
  if Thing.Rest in link.offers and wish.minutes notin [0, link.minutes_told]:
    link.minutes_told = wish.minutes
    let bytes = @[uint8(wish.minutes and 0xFF), uint8(wish.minutes shr 8)]
    return link.ask(now, Order.Write, Thing.Rest, bytes)


func question(link: var Link; wish: Wish; bundle: Bundle; now: float): Errand =
  ## Pick question for band that sends: its new program, then gaps, then all that is small.
  ##   New program waits for end of recording, since band that starts it loses what it still holds.
  if link.renewal.isBusy and not wish.is_recording and Thing.Update in link.offers:
    let message = link.renewal.next(bundle)
    return if message.len > 0: link.ask(now, Order.Write, Thing.Update, message)
      else: link.ask(now, Order.Read, Thing.Updated)
  if link.isSilent(now, MS_QUIET): return
  if Thing.Missing in link.offers:
    let gaps = link.recall.recall(link.tally, now)
    if gaps.isSome: return link.ask(now, Order.Write, Thing.Missing, @(gaps.get.toBytes))
  if now - link.since < MS_CALM or not link.isCaughtUp(now): return
  result = link.tell(wish, now)
  if result.order != Order.None: return
  if link.is_weighed:
    link.is_weighed = false
    if Thing.Health in link.offers: return link.ask(now, Order.Read, Thing.Health)
  if now - link.looked >= MS_LOOK:
    link.looked = now
    return link.ask(now, Order.Weigh, Thing.Loudness)


func next*(link: var Link; wish: Wish; bundle: Bundle; now: float): Errand =
  ## Say what phone should do now; order is none where it should wait.
  ##   Caller asks after each thing that it told, and few times each second besides.
  case link.step
  of Step.Lost: discard
  of Step.Resting:
    if now < link.due: return
    if not wish.is_on:
      link.due = now + MS_OFF
      return
    link.enter Step.Opening, now
    link.offers = {}
    return Errand(order: if link.is_patient: Order.Await else: Order.Open)
  of Step.Opening:
    # Android drops patient try as its Bluetooth goes off, and tells nobody.
    let is_late = not link.is_patient and now - link.since > MS_STEP
    if is_late or not wish.is_on: return link.cut(now)
  of Step.Sizing:
    if not link.is_hurried:
      link.is_hurried = true
      return Errand(order: Order.Hurry)
    if link.is_sized or now - link.since > MS_SIZE:
      link.enter Step.Finding, now
      return Errand(order: Order.Find)
  of Step.Finding:
    if now - link.since > MS_STEP: return link.cut(now)
  of Step.Telling, Step.Linked:
    if link.isLinked and link.isSilent(now, MS_SILENT) or now - link.since > MS_STEP and
        not link.isLinked: return link.cut(now)
    if link.asked != Thing.None:
      let is_quiet = not link.isLinked or link.isSilent(now, MS_QUIET)
      return if is_quiet and now - link.asked_at > MS_ANSWER: link.cut(now) else: Errand()
    if now < link.due: return
    if link.isLinked: return link.question(wish, bundle, now)
    result = link.tell(wish, now)
    if result.order == Order.None: result = link.ask(now, Order.Listen, Thing.Packets)
  of Step.Cutting:
    if now - link.since > MS_CUT:
      link.broke now
      return Errand(order: Order.Close)

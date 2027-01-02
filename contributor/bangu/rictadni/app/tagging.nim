## Tag thing in front, read word chosen, and find tagged things, in browser: tagging part of page.
##   Part holds index, name of thing in front, and gismu suggested for its text.
##   Each act answers subcommand of `tagger` through `answer` of `commands.nim`.
##     So page and command line answer each act alike, and page holds no copy of subcommand (II.9).
##   Page reads data of each outcome, i.e. `index`, `printed` and `toExplanation`.
##     It never reads text of subcommand back, and shows report of subcommand as given.
##   Each other text is message of `words.nim`, in `LANGUAGE_PAGE`.
##   Part draws into elements host page gives (`Hosts`), and wires their events itself.
##     So editor can take part over with elements of its own, once it is project `rictaigau`.
##   Host keeps index through `on_change`, which part calls after each change of index.
##   Host gives index that other page of browser kept through `on_act`, which part calls before
##       each act that can change index.
##   Host gives card its place through `on_card`, which part calls once card opened or closed.
##   Host opens and closes its own menu, where it lists things found, through `on_find` and
##       `on_open`.
##     It empties its own text there where thing is other than last one.
##   Each change of tags can be taken back and done again, by thing in front (`changes.nim`).
##   Gismu suggested is kept as `tag <name> -` keeps it: with gloss and confidence, from same NIF.
##     Card of tag then names both, and word person typed has neither.
##   Focus stays where person left it: act changes its button in place where it can.
##     Where button goes, as that of tag removed, its neighbour takes focus, else its list.
##     Tags that page draws again, as after undo or after other tab wrote, keep focus so too.
##     So key Tab goes on from there, and never from top of page.
##   Each lujvo shows in form `$` of `Tag` renders, i.e. that of command line.
##
##   |----------------|----------------------------------------------------------------------|
##   | Routine        | Effect                                                               |
##   |----------------|----------------------------------------------------------------------|
##   | `initTagging`  | hold index and thing in front, wire elements, and draw them          |
##   | `suggest`      | show gismu suggested for text, each as toggle that keeps it as tag   |
##   | `tagWith`      | run `tag` on thing in front, and show tags or why words were refused |
##   | `tagSuggested` | run `tag` on it with gismu suggested, each with all it came with     |
##   | `untagWith`    | run `untag` on thing in front                                        |
##   | `tagTyped`     | run `tag` with words that person typed, and read one of them         |
##   | `keepSuggested`| run `tag` with each gismu suggested that thing in front lacks        |
##   | `turnChange`   | take last change of thing in front back, or do it again              |
##   | `commandFront` | command of `tagger` that tags thing in front as it stands            |
##   | `openCard`     | open card of title and kind, which caller fills                      |
##   | `openRaw`      | open card on text of command line, which closes once text is stale   |
##   | `read`         | show card of what reader knows of word, as `read` explains it        |
##   | `closeCard`    | hide card, and give focus back to what opened it                     |
##   | `closeStale`   | close card whose text of command line is no longer what page holds   |
##   | `findShown`    | run `find` for query, or `show` for empty query, and list things     |
##   | `listShown`    | list rows that host offers, and no thing                             |
##   | `openThing`    | put thing of name in front, with its tags                            |
##   | `takeIndex`    | hold index host read again, and draw thing in front                  |
##   |----------------|----------------------------------------------------------------------|

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[jsffi, options, sequtils, strutils]

from ricysoho import `$`  # Renders `Word`; rest of parser would clash with names of part.
import tallier

import ../src/rictadni/[commands, english, index, nif, suggestions, tags]
import ./[browser, changes, profile, shown, words]


type  #  Define elements part draws into, and what part holds.
  Hosts* = object  ## Define elements part draws into and listens at, which host page gives.
    name*: Field  ## Hold field naming thing in front.
    tags*: JsObject  ## Hold list of tags of thing in front.
    entry*: Field  ## Hold field taking words to tag thing with.
    suggested*: JsObject  ## Hold list of gismu suggested for text.
    keep*: JsObject  ## Hold button keeping each gismu suggested as tag.
    card*: JsObject  ## Hold card of word chosen, or of text host page puts there.
    terms*: JsObject  ## Hold list of how each term of query read.
    found*: JsObject  ## Hold list of things query found.
    notice*: JsObject  ## Hold line naming last act.

  Tagging* = object  ## Define what part holds, and how it tells host.
    index*: Index  ## Hold every tagged thing.
    changes: Changes  ## Hold changes of it that person can take back or do again.
    name*: string  ## Hold name of thing in front.
    suggested*: seq[Suggestion]  ## Hold gismu suggested for text, in order.
    preferred: string  ## Hold tag card reads, in preferred form; empty where it reads none.
    act: JsObject  ## Hold button of card that keeps that tag on thing in front, or drops it.
    origin: JsObject  ## Hold line of card naming gloss and confidence tag was suggested with.
    raw: proc(): string
      ## Hold call that gives text of command line card shows, as it is now; nil where card shows
      ##   word.
    opener*: JsObject
      ## Hold element with focus when card opened, which takes it back; person reads page there.
    hosts: Hosts  ## Hold elements part draws into.
    on_act: proc()
      ## Hold call before each act that can change index, so host gives one that other page kept.
    on_card: proc()
      ## Hold call after card opens or closes, so host gives it place beside text or takes that.
    on_change: proc(index: Index)  ## Hold call that keeps index, after each change.
    on_find: proc(query: string)  ## Hold call that opens menu on query.
    on_open: proc(is_other: bool)
      ## Hold call after thing comes in front, told whether it is other than last one.

var TAGGING_PAGE*: Tagging
  ## Hold part of page; one part serves one page, and each handler of browser reaches it.

# Declare acts before items that call them, since each act draws such items again.
proc tagWith*(words: openArray[string])
  ## Run `tag` on thing in front with each word; show its tags, or why words were refused.
proc tagSuggested*(suggestions: openArray[Suggestion])
  ## Run `tag` on thing in front with gismu suggested, and keep gloss and confidence of each.
proc untagWith*(words: openArray[string])
  ## Run `untag` on thing in front with each word; show its tags, or why words were refused.
proc read*(word: string)
  ## Show card of what reader knows of word: tag, preferred form, English, or why it is none.
proc closeStale*()
  ## Close card whose text of command line is no longer what page holds.
proc suggest*(suggestions: openArray[Suggestion])
  ## Show gismu suggested for text, each as toggle that keeps it as tag of thing in front.



#[ Rendering ]#

proc tagsInFront(): seq[Tag] =
  ## Read tags of thing in front; none where index holds no such thing.
  let resource = TAGGING_PAGE.index.resource(TAGGING_PAGE.name)
  if resource.isSome: resource.get.tags else: @[]


proc kept(word: string): Option[TagKept] =
  ## Find tag thing in front keeps that word reads as, in any spelling; `none` where it keeps none.
  let
    reading = word.readTag
    resource = TAGGING_PAGE.index.resource(TAGGING_PAGE.name)
  if not reading.is_tag or resource.isNone: return
  for one in resource.get.kept:
    if one.tag == reading.tag: return some(one)


proc isKept(word: string): bool = word.kept.isSome
  ## Test thing in front keeps tag word reads as, in any spelling.


proc toggle(word: string) =
  ## Keep word as tag of thing in front, or drop it where thing holds it already.
  ##   Word suggested for text comes with its gloss and confidence, from toggle and card alike.
  let suggested = TAGGING_PAGE.suggested.filterIt($it.gismu == word)
  if word.isKept: untagWith([word])
  elif suggested.len > 0: tagSuggested(suggested)
  else: tagWith([word])


proc button(class_name, text: string; handler: proc(event: JsObject)): JsObject =
  ## Make button of class and text, calling handler on click.
  result = make("button", class_name, text)
  result.`type` = cstring("button")
  result.listen("click", handler)


proc named(button: JsObject, words: string): JsObject =
  ## Show `×` on button, and name it for screen reader by words, which stand in it as text.
  ##   Attribute would hold them in one language, and tag inside them is lojban (XIII.6).
  let name = make("span", "hidden-text")
  name.write(words)
  discard button.append(name, make("span", "", "×").asData)
  discard button.lastChild.setAttribute(cstring("aria-hidden"), cstring("true"))
  button


proc focusedTag(): Option[tuple[at: int, class_name: string]] =
  ## Find button of tag that holds focus, by index of tag and by class; `none` where none does.
  let (tags, focused) = (TAGGING_PAGE.hosts.tags, DOCUMENT.activeElement)
  if not tags.contains(focused).to(bool): return
  for class_name in ["chip", "remove"]:
    let buttons = tags.querySelectorAll(cstring("." & class_name)).toArray.to(seq[JsObject])
    for k in 0..<buttons.len:
      if buttons[k] == focused: return some((k, class_name))


proc focusTag(at: int, class_name = "remove") =
  ## Focus button of class of tag at index, or of last one where none is there; list where no tag
  ##   is left.
  ##   Word of tag and its `×` stay apart, since Enter reads tag on one and removes it on other.
  let buttons = TAGGING_PAGE.hosts.tags.querySelectorAll(cstring("." & class_name)).toArray
      .to(seq[JsObject])
  discard (if buttons.len > 0: buttons[min(at, buttons.high)] else: TAGGING_PAGE.hosts.tags).focus()


proc itemTag(tag: Tag, at: int): JsObject =
  ## Make item of tag at index of thing in front: tag, which reads it, and button removing it.
  let word = $tag
  result = make("li", "tag")
  discard result.append(
    asLojban(button("chip", word, proc(event: JsObject) =
      timed(Work.Read, event, proc() = read(word)))),
    named(button("remove", "", proc(event: JsObject) =
      timed(Work.Tag, event, proc() =
        untagWith([word])
        focusTag(at))), LANGUAGE_PAGE.tagRemove(word)),
  )


proc itemSuggested(suggestion: Suggestion): JsObject =
  ## Make item of gismu suggested: toggle that keeps it as tag, or removes it, and reads it.
  ##   It stands as word of editor does: word, bar of its colour, and small label under both.
  ##   It keeps its height in window as tags over it fill one row more, or one row less: before card
  ##       opens, since sidebar then holds it where it stands.
  ##     Page at its top cannot scroll up for row that goes, so it is held again once card is open.
  ##       Bar of phone grew by then, and gives that room.
  ##     Line that asks for name of thing comes into view instead, where thing has none.
  ##     Cost: where row of gismu itself breaks, it stands further left or right than before.
  ##   Bar is filled as far as confidence goes, and label names it.
  ##     Where model gave none, bar stays empty and label holds gloss alone.
  result = make("li")
  let
    gismu = $suggestion.gismu
    tile = button("tile", "", proc(event: JsObject) =
      timed(Work.Tag, event, proc() =
        let top = event.currentTarget.topDrawn
        toggle(gismu)
        let is_named = TAGGING_PAGE.hosts.name.problem.hidden.to(bool)
        if is_named: event.currentTarget.holdAt(top)
        read(gismu)
        if is_named: event.currentTarget.holdAt(top, slack = 1)))
  let (line, fill, label) = (make("span", "line"), make("i"), make("span", "label"))
  fill.style.width = cstring($suggestion.confidence.get(0) & "%")
  discard line.append(fill)
  discard label.append(make("span", "gloss", suggestion.gloss).asEnglish)
  if suggestion.confidence.isSome:
    let chance = LANGUAGE_PAGE.percent(suggestion.confidence.get)
    discard label.append(make("span", "chance", chance).asData)
  discard tile.append(make("b", "", gismu).asLojban, line, label)
  discard result.append(tile)


proc itemMeaning(meaning: Meaning): JsObject =
  ## Make item of meaning English leads to: button that reads its tag.
  ##   Each item is made in its own call, as other items are.
  ##     Handlers made in one loop share its variables, so each would read last meaning.
  let
    form = $Tag(words: meaning.words)
    chosen = button("meaning", "", proc(event: JsObject) =
      timed(Work.Read, event, proc() = read(form)))
  result = make("li")
  discard chosen.append(make("span", "", form).asLojban, make("span", "",
      " · " & meaning.textEnglish).asEnglish)
  discard result.append(chosen)


proc line(class_name, text: string): JsObject =
  ## Make line of class that shows message.
  result = make("p", class_name)
  result.write(text)


proc renderAct() =
  ## Name what button of card does to thing in front: keep tag card reads, or drop it.
  ##   Name gloss and confidence tag came with too, where thing in front keeps it with either.
  ##   Card that is hidden is written by nobody, since next one that opens is made anew.
  if TAGGING_PAGE.preferred.len == 0 or TAGGING_PAGE.hosts.card.hidden.to(bool): return
  let
    kept = TAGGING_PAGE.preferred.kept
    one = if kept.isSome: kept.get else: TagKept()
    has_origin = one.gloss.len > 0 or one.confidence.isSome
    name = TAGGING_PAGE.name
  TAGGING_PAGE.act.write(
    if kept.isSome: LANGUAGE_PAGE.cardDrop(name) else: LANGUAGE_PAGE.cardKeep(name)
  )
  TAGGING_PAGE.origin.hidden = not has_origin
  TAGGING_PAGE.origin.write(
    if has_origin: LANGUAGE_PAGE.cardSuggested(one.gloss, one.confidence) else: ""
  )


proc renderSuggested() =
  ## Show each gismu suggested as kept or not, on its own toggle, so toggle keeps focus.
  ##   Button that keeps all goes once all are kept, and list takes its focus.
  let
    (list, keep) = (TAGGING_PAGE.hosts.suggested, TAGGING_PAGE.hosts.keep)
    tiles = list.querySelectorAll(cstring(".tile")).toArray.to(seq[JsObject])
    is_focused = keep == DOCUMENT.activeElement
  for k, suggestion in TAGGING_PAGE.suggested:
    discard tiles[k].setAttribute(cstring("aria-pressed"), cstring($isKept($suggestion.gismu)))
  keep.hidden = TAGGING_PAGE.suggested.allIt(isKept($it.gismu))
  if is_focused and keep.hidden.to(bool): discard list.focus()


proc renderFront() =
  ## Draw tags of thing in front, toggles of gismu suggested, and button of open card, and close
  ##   card of its last command, since each follows thing in front.
  ##   Tag that held focus can go, so its neighbour takes focus then.
  let focused = focusedTag()
  discard TAGGING_PAGE.hosts.tags.replaceChildren()
  for k, tag in tagsInFront(): discard TAGGING_PAGE.hosts.tags.append(itemTag(tag, k))
  if focused.isSome: focusTag(focused.get.at, focused.get.class_name)
  renderSuggested()
  renderAct()
  closeStale()


proc marked(tag, class_name, text, words: string): JsObject =
  ## Make element of report of subcommand, each span between backticks as code, without backticks.
  ##   Report names each word between backticks, so code shows where name stands.
  ##   Where words person gave hold backtick, spans mean nothing, so text shows as it is.
  ##   Report is text of command line and no message of page, so it carries mark and language
  ##     of its own (`words.nim`).
  result = make(tag, class_name).asReport
  let spans = if '`' in words: @[text] else: text.split('`')
  for k in 0..<spans.len:
    if spans[k].len == 0: continue
    if k mod 2 == 1: discard result.append(make("code", "", spans[k]))
    else: discard result.append(textNode(cstring(spans[k])))


proc refuseWords(report, words: string) =
  ## Say under field of tags why each word was refused, one to line, as subcommand reports it.
  var lines: seq[JsObject]
  for line in report.splitLines:
    if line.len > 0: lines.add marked("span", "", line & "\n", words)
  TAGGING_PAGE.hosts.entry.refuse(lines)


proc showNotice*(message: Option[Message], told = "") =
  ## Name last act in line of notice, which then fades; none where act was refused, since line
  ##   under field says why.
  ##   Words told go to screen reader alone, which sees no tag come or go.
  ##   Same message fades anew: class goes, browser lays page out, and class comes back.
  let notice = TAGGING_PAGE.hosts.notice
  notice.write(if message.isSome: message.get.words(LANGUAGE_PAGE) else: "")
  if told.len > 0:
    let more = make("span", "hidden-text")
    more.write(told)
    discard notice.append(textNode(cstring" "), more)
  discard notice.classList.remove(cstring("shown"))
  if message.isNone: return
  discard notice.offsetWidth.to(int)
  discard notice.classList.add(cstring("shown"))


proc commandFront*(): string =
  ## Render command of `tagger` that tags thing in front as it stands; empty where it has no tag.
  ##   Command holds words alone, so gloss and confidence of each tag stay behind.
  toCommand(TAGGING_PAGE.name, tagsInFront().mapIt($it))


proc hasGlossFront*(): bool =
  ## Test some tag of thing in front holds gloss, which its command leaves out.
  let resource = TAGGING_PAGE.index.resource(TAGGING_PAGE.name)
  resource.isSome and resource.get.kept.anyIt(it.gloss.len > 0)



#[ Acts ]#

proc catchUp() =
  ## Let host give index that other page kept, before act goes on from index held here.
  if TAGGING_PAGE.on_act.isNil: return
  TALLY_PAGE.stage(Work.Keep): TAGGING_PAGE.on_act()


proc keep() =
  ## Tell host that index changed, so it keeps index.
  if TAGGING_PAGE.on_change.isNil: return
  TALLY_PAGE.stage(Work.Keep): TAGGING_PAGE.on_change(TAGGING_PAGE.index)


proc changed(outcome: Outcome) =
  ## Take index outcome holds, tell host where it changed, and draw thing in front again.
  ##   Hold thing before and after, so person can take change back.
  if outcome.index.isSome:
    let before = TAGGING_PAGE.index.standing(TAGGING_PAGE.name)
    TAGGING_PAGE.index = outcome.index.get
    TAGGING_PAGE.changes.record(
      Change(before: before, after: TAGGING_PAGE.index.standing(TAGGING_PAGE.name))
    )
    keep()
  renderFront()


proc refuse(outcome: Outcome, words: openArray[string]) =
  ## Say why `tag` or `untag` refused words, or name of thing, under field that holds them.
  case outcome.code
  of 0: discard
  of 1: refuseWords(outcome.report, words.join(" "))
  else: TAGGING_PAGE.hosts.name.refuse(Message.ProblemName.words(LANGUAGE_PAGE))


proc tagged(outcome: Outcome, words: openArray[string]) =
  ## Show what `tag` answered for words: tags of thing in front, or why it refused them or name.
  outcome.refuse(words)
  showNotice(
    if outcome.code != 0: none(Message)
    elif outcome.index.isSome: some(Message.NoticeKept)
    else: some(Message.NoticeHeld)
  )
  outcome.changed


proc tagWith*(words: openArray[string]) =
  ## Run `tag` on thing in front with each word; show its tags, or why words were refused.
  if words.len == 0: return
  catchUp()
  let outcome = TALLY_PAGE.stage(Work.Subcommand):
    answer(@["tag", TAGGING_PAGE.name] & @words, TAGGING_PAGE.index)
  outcome.tagged(words)


proc tagSuggested*(suggestions: openArray[Suggestion]) =
  ## Run `tag` on thing in front with gismu suggested, and keep gloss and confidence of each.
  if suggestions.len == 0: return
  catchUp()
  let outcome = TALLY_PAGE.stage(Work.Subcommand):
    answer(["tag", TAGGING_PAGE.name, "-"], TAGGING_PAGE.index, some(suggestions.toNif))
  outcome.tagged(suggestions.mapIt($it.gismu))


proc untagWith*(words: openArray[string]) =
  ## Run `untag` on thing in front with each word; show its tags, or why it refused words or name.
  if words.len == 0: return
  catchUp()
  let outcome = TALLY_PAGE.stage(Work.Subcommand):
    answer(@["untag", TAGGING_PAGE.name] & @words, TAGGING_PAGE.index)
  outcome.refuse(words)
  showNotice(
    if outcome.code != 0: none(Message)
    elif outcome.index.isSome: some(Message.NoticeRemoved)
    else: some(Message.NoticeAbsent)
  )
  outcome.changed


proc isReading*(): bool =
  ## Test card stands open on word that can be tag.
  TAGGING_PAGE.preferred.len > 0 and not TAGGING_PAGE.hosts.card.hidden.to(bool)


proc keepRead*(is_kept: bool) =
  ## Keep tag that open card reads on thing in front, or drop it, and say where it is so already.
  if not isReading(): return
  let word = TAGGING_PAGE.preferred
  if word.isKept != is_kept: toggle(word)
  else: showNotice(some(if is_kept: Message.NoticeHeld else: Message.NoticeAbsent))


proc isTurnable*(direction: Direction): bool =
  ## Tell whether thing in front has change that step can go to.
  TAGGING_PAGE.changes.isPossible(TAGGING_PAGE.name, direction)


proc turnChange*(direction: Direction) =
  ## Take last change of tags of thing in front back, or do last one taken back again.
  catchUp()
  if not TAGGING_PAGE.changes.turn(TAGGING_PAGE.index, TAGGING_PAGE.name, direction): return
  keep()
  showNotice(
    some(if direction == Direction.Back: Message.NoticeUndone else: Message.NoticeRedone),
    LANGUAGE_PAGE.noticeTags(tagsInFront().mapIt($it).join(" "))
  )
  renderFront()


proc closeCard*() =
  ## Hide card; where it holds focus, give focus back to what opened it, else to field of tags.
  ##   Page scrolls to neither one, since person may read elsewhere by then.
  let
    (card, opener) = (TAGGING_PAGE.hosts.card, TAGGING_PAGE.opener)
    is_focused = card.contains(DOCUMENT.activeElement).to(bool)
  card.hidden = true
  if not TAGGING_PAGE.on_card.isNil: TAGGING_PAGE.on_card()
  if not is_focused: return
  focusInPlace(if opener.isConnected.to(bool): opener else: TAGGING_PAGE.hosts.entry.input)


proc openCard*(title: JsObject; kind: string; is_problem = false) =
  ## Open card under title and kind, beside button that closes it; caller fills rest of `card`.
  ##   Act in card itself opens new card, whose title then takes focus.
  let
    card = TAGGING_PAGE.hosts.card
    is_within = card.contains(DOCUMENT.activeElement).to(bool)
    top = make("div", "top")
    titles = make("div", "titles")
    close = button("close", "", proc(event: JsObject) = closeCard())
    key = make("kbd", "", "Esc").asData
  if not is_within: TAGGING_PAGE.opener = DOCUMENT.activeElement
  TAGGING_PAGE.preferred = ""
  TAGGING_PAGE.raw = nil
  title.tabIndex = -1  # Script alone focuses it, and key Tab passes it.
  discard titles.append(title, make("span", "kind", kind))
  discard key.setAttribute(cstring("aria-hidden"), cstring("true"))
  discard close.named(Message.CardClose.words(LANGUAGE_PAGE)).prepend(key)
  discard top.append(titles, close)
  discard card.replaceChildren(top)
  card.className = cstring(if is_problem: "card problem" else: "card")
  card.hidden = false
  if not TAGGING_PAGE.on_card.isNil: TAGGING_PAGE.on_card()
  if is_within: discard title.focus()


proc openRaw*(title, kind: Message; raw: proc(): string; is_asked: bool): JsObject =
  ## Open card on text of command line that call gives, as it stands; give element that holds it.
  ##   Title takes focus where person asked for card, since menu that opened it is far from it.
  ##   Card is closed once call gives other text, so it never shows report or command of before.
  let title_card = make("h2", "title", title.words(LANGUAGE_PAGE))
  openCard(title_card, kind.words(LANGUAGE_PAGE))
  TAGGING_PAGE.raw = raw
  result = make("pre", "raw", raw())
  discard TAGGING_PAGE.hosts.card.append(result.asReport)
  if is_asked: discard title_card.focus()


proc closeStale*() =
  let card = TAGGING_PAGE.hosts.card
  if TAGGING_PAGE.raw.isNil or card.hidden.to(bool): return
  if card.querySelector(cstring(".raw")).textContent.toText != TAGGING_PAGE.raw(): closeCard()


proc read*(word: string) =
  ## Show card of what reader knows of word: tag, preferred form, English, or why it is none.
  let
    explanation = TALLY_PAGE.stage(Work.Subcommand): word.toExplanation
    card = TAGGING_PAGE.hosts.card
    title = if explanation.is_tag: explanation.preferred else: explanation.text
    count = explanation.glosses.len
  openCard(
    make("h2", "title", title).asLojban,
    if not explanation.is_tag: Message.CardRefused.words(LANGUAGE_PAGE)
    elif count == 1: Message.CardGismu.words(LANGUAGE_PAGE)
    else: LANGUAGE_PAGE.cardLujvo(count),
    is_problem = not explanation.is_tag
  )

  # Give English of tag, then its tanru and spelling, and definition of each word, as `read` does.
  #   Tanru of one gismu is that gismu, which title gives already.
  if explanation.is_tag:
    let (parts, table) = (make("div", "parts"), make("table", "places"))
    discard card.append(
      make("p", "key", explanation.glosses.mapIt(it.keyword).join(" · ")).asEnglish, parts, table
    )
    if count > 1: discard parts.append(line("part", LANGUAGE_PAGE.cardTag(explanation.tanru)))
    if explanation.text != explanation.preferred:
      discard parts.append(line("part", LANGUAGE_PAGE.cardWritten(explanation.text)))
    if explanation.spelled.len > 0:
      discard parts.append(line("part", LANGUAGE_PAGE.cardSpelled(explanation.spelled)))
    TAGGING_PAGE.origin = make("p", "part suggested")
    discard parts.append(TAGGING_PAGE.origin)
    for gloss in explanation.glosses:
      let row = make("tr")
      discard row.append(make("th", "", gloss.word).asLojban,
          make("td", "", gloss.definition).asEnglish)
      discard table.append(row)
  else: discard card.append(marked("p", "meaning", explanation.refusal, word))

  # Offer each meaning English leads to, each read in turn.
  if explanation.meanings.len > 0:
    discard card.append(line("heading", Message.CardMeanings.words(LANGUAGE_PAGE)))
    let list = make("ol", "meanings")
    for meaning in explanation.meanings: discard list.append(itemMeaning(meaning))
    discard card.append(list)

  # Offer acts on tag: keep it on thing in front, or drop it, and find things tagged so.
  TAGGING_PAGE.preferred = explanation.preferred
  if explanation.is_tag:
    let
      actions = make("div", "actions")
      preferred = explanation.preferred
    TAGGING_PAGE.act = button("", "", proc(event: JsObject) =
      timed(Work.Tag, event, proc() = toggle(preferred)))
    renderAct()
    discard actions.append(TAGGING_PAGE.act, button("",
        Message.CardFind.words(LANGUAGE_PAGE), proc(event: JsObject) =
      if not TAGGING_PAGE.on_find.isNil: TAGGING_PAGE.on_find(preferred)))
    discard card.append(actions)


proc tagTyped*(words: openArray[string]) =
  ## Tag thing in front with words that person typed, and read first one refused, else last one.
  if words.len == 0: return
  tagWith(words)
  let refused = words.filterIt(not it.readTag.is_tag)
  read(if refused.len > 0: refused[0] else: words[^1])


proc keepSuggested*() =
  ## Tag thing in front with each gismu suggested that it lacks.
  tagSuggested(TAGGING_PAGE.suggested.filterIt(not isKept($it.gismu)))


proc isKeeping*(): bool = not TAGGING_PAGE.hosts.keep.hidden.to(bool)
  ## Test some gismu suggested is no tag of thing in front yet.


proc namesKept*(): seq[string] = TAGGING_PAGE.index.resources.mapIt(it.name)
  ## List name of each thing of index, in its order.


proc thingMeant*(said: string, is_meant: proc(name: string): bool): Option[string] =
  ## Name thing of index that person means: one of that very name, else first that host takes so.
  ##   Cost: linear in things of index, so host asks once for each line that opens thing.
  for resource in TAGGING_PAGE.index.resources:
    if resource.name == said: return some(said)
    if result.isNone and is_meant(resource.name): result = some(resource.name)


proc openThing*(name: string) =
  ## Put thing of name in front, with its tags.
  ##   Suggestions of other thing go, since keeping them would tag this one by text of that one.
  let is_other = name != TAGGING_PAGE.name
  if is_other: suggest([])
  TAGGING_PAGE.name = name
  TAGGING_PAGE.hosts.name.input.value = cstring(name)
  TAGGING_PAGE.hosts.name.accept
  renderFront()
  if not TAGGING_PAGE.on_open.isNil: TAGGING_PAGE.on_open(is_other)


proc itemFound(resource: Resource): JsObject =
  ## Make row of thing found: its name and tags, which put it in front.
  result = make("li", "row")
  discard result.setAttribute(cstring("role"), cstring("option"))
  discard result.setAttribute(cstring("data-name"), cstring(resource.name))
  let tags = make("span", "tags-found", resource.tags.mapIt($it).join(" ")).asLojban
  discard result.append(make("span", "name-found", resource.name).asData, tags)
  let name = resource.name
  result.listen("click", proc(event: JsObject) =
    timed(Work.Find, event, proc() = openThing(name)))


proc listShown*(rows: openArray[JsObject]) =
  ## List rows that host offers, and nothing else.
  discard TAGGING_PAGE.hosts.terms.replaceChildren()
  discard TAGGING_PAGE.hosts.found.replaceChildren()
  for row in rows: discard TAGGING_PAGE.hosts.found.append(row)


proc findShown*(query: string, offered: openArray[JsObject]) =
  ## Run `find` for terms of query, or `show` where it holds none; list how each term read, then
  ##   rows host offers for query, as acts, then each thing found.
  ##   Rows of host stand first, since person cannot reach what stands under every thing of long
  ##       index.
  ##   Line that nothing is found joins terms, since list of things holds things alone.
  ##     It stays out where host offers row, since menu then holds what person sought.
  let
    hosts = TAGGING_PAGE.hosts
    terms = query.splitWhitespace
    outcome = TALLY_PAGE.stage(Work.Subcommand):
      if terms.len == 0: answer(["show"], TAGGING_PAGE.index)
      else: answer(@["find"] & terms, TAGGING_PAGE.index)
  listShown(offered)
  for line in outcome.report.splitLines:
    if line.len > 0: discard hosts.terms.append(marked("li", "", line, query))
  if offered.len > 0 and outcome.printed.len > 0:
    let rule = make("li", "rule")
    discard rule.setAttribute(cstring("role"), cstring("presentation"))
    discard hosts.found.append(rule)
  for resource in outcome.printed: discard hosts.found.append(itemFound(resource))
  let empty =
    if TAGGING_PAGE.index.resources.len == 0: some(Message.MenuEmpty)
    elif outcome.printed.len == 0 and offered.len == 0: some(Message.MenuNone)
    else: none(Message)
  if empty.isSome:
    discard hosts.terms.append(make("li", "empty", empty.get.words(LANGUAGE_PAGE)))


proc takeIndex*(index: Index) =
  ## Hold index host read again, as where other page changed it, and draw thing in front.
  ##   Changes of each thing that other page changed go, since step would write over that.
  TAGGING_PAGE.index = index
  TAGGING_PAGE.changes.forget(index)
  renderFront()


proc suggest*(suggestions: openArray[Suggestion]) =
  ## Show gismu suggested for text, each as toggle that keeps it as tag of thing in front.
  TAGGING_PAGE.suggested = @suggestions
  discard TAGGING_PAGE.hosts.suggested.replaceChildren()
  for suggestion in suggestions:
    discard TAGGING_PAGE.hosts.suggested.append(itemSuggested(suggestion))
  renderSuggested()



#[ Wiring ]#

proc initTagging*(
  hosts: Hosts; index: Index; name: string; on_act, on_card: proc();
  on_change: proc(index: Index); on_find: proc(query: string); on_open: proc(is_other: bool)
) =
  ## Hold index and thing in front, wire fields of hosts, and draw thing in front.
  ##   What is wrong with field is said of what it holds, so line goes once person changes that.
  TAGGING_PAGE = Tagging(index: index, name: name, hosts: hosts, on_act: on_act,
      on_card: on_card, on_change: on_change, on_find: on_find, on_open: on_open)
  hosts.name.input.value = cstring(name)
  hosts.name.input.listen("input", proc(event: JsObject) =
    TAGGING_PAGE.name = $hosts.name.input.value.to(cstring)
    hosts.name.accept
    renderFront())
  hosts.entry.input.listen("input", proc(event: JsObject) = hosts.entry.accept)
  hosts.entry.input.listen("keydown", proc(event: JsObject) =
    if $event.key.to(cstring) != "Enter" or event.isControlled: return  # those ask for gismu
    discard event.preventDefault()
    let words = ($hosts.entry.input.value.to(cstring)).splitWhitespace
    if words.len == 0: return
    timed(Work.Tag, event, proc() =
      tagTyped(words)
      if hosts.entry.problem.hidden.to(bool) and hosts.name.problem.hidden.to(bool):
        hosts.entry.input.value = cstring("")))
  hosts.keep.listen("click", proc(event: JsObject) =
    timed(Work.Tag, event, proc() = keepSuggested()))
  for list in [hosts.tags, hosts.suggested]: list.tabIndex = -1  # Script alone focuses list.
  renderFront()

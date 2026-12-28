## Read one line, typed or spoken, as act with its parts, for any program.
##   Order of words is free, and part that line lacks stays open, so another medium can fill it.
##     So `move clock 45`, `put the clock at forty five` and `(move clock 45)` are one act.
##   Act decides how number reads: `45` is place for move, and amount for size.
##     So "four five two seven" is one exact place for move, and two places for line.
##     Amount can be `2.5`, `-2`, `1e-13`, "two point five" or "minus two", and `+=2` steps it.
##   Thing, `here` and `left of the note` stand for place where act wants place.
##   "This" is what hand stands on, and "here" is where it stands, whichever medium put it there.
##     So voice names act while eyes or finger point (Bolt, 1980).
##     Page notes hand at each such word as it comes (`countPointing`), since eyes go on.
##   Line without act answers what act in making asks for.
##   Word that nobody knows stops line, and answer names it.
##     Word that is one letter off known one only leaves act ready, and waits for yes.
##     So does line that program heard with doubt; order in doubt is asked for again, since yes and
##         order itself cost person one word each.
##
##   |---------------------------------|---------------------------------------------------------|
##   | Routine that program adds       | Gives                                                   |
##   |---------------------------------|---------------------------------------------------------|
##   | `phrases(state)`                | words that name acts, things and values (`Phrase`)      |
##   | `beside(state, name, ...)`      | place next to thing, where whole mover fits             |
##   | `sought(state, act, words)`     | what words lead to that no phrase holds, as by tags     |
##   |---------------------------------|---------------------------------------------------------|
##
##   Line says one act: second act, part past those that act takes, or "no" in it stops line.
##     Cost: line of two acts runs neither, and person says each one alone.
##   Cost: grammar beyond parts is not read, as `all but the clock`.
##   Cost: phrases are matched word by word at each line, which holds for hundreds of them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ./[amounts, dialogues, files, parts, places, texts, words]


type  #  Define what words give.
  Phrase*[A] = object  ## Define words that give act, parts of it, or both.
    words*: seq[string]
    act*: Option[A]
    parts*: seq[Part]

  Sought*[A] = object  ## Define what program finds behind words that no phrase holds.
    act*: Option[A]
    parts*: seq[Part]
    between*: seq[A]  ## Hold acts that words fit alike, where nothing tells them apart.
    missed*: seq[string]  ## Hold words that lead nowhere, and that can be near miss.
    strange*: seq[string]  ## Hold words that program knows, though they lead nowhere here.
    is_unsure*: bool

  Order {.pure.} = enum  ## Define what line can ask of dialogue itself.
    Undo, Redo, Take, Next, Previous, Finish, Leave

  Sign {.pure.} = enum  ## Define what item of line is.
    Act, Part, Number, Step, This, Here, Side, On, From, Order

  Lead {.pure.} = enum  ## Define what word or mark stands right before number.
    By, Point, Pi, Minus, Plus, Dash, Comma

  Item[A] = object  ## Define what one phrase or number of line gives.
    sign: Sign
    act: Option[A]
    part: Option[Part]
    number: string
    leads: set[Lead]  ## Hold what stands before number.
    direction: Direction  ## Hold side of thing, or whether step goes up.
    order: Order
    by: Medium
    nth: int  ## Hold which word that points it is.

  Token = object  ## Define one word of line, with place where line holds it.
    word: string  ## Hold word without case or marks, and number in digits.
    is_comma: bool  ## Tell whether comma touches number from left.
    first, stop: int

  Scan[A] = object  ## Define all that line gives, before act decides what it means.
    items: seq[Item[A]]
    unknown: seq[string]


const  #  List marks between words, and words that every program shares.
  MARKS = Whitespace + {',', '(', ')', '"', '!', '?', ';', ':', '%'}
  FILLERS = [
    "+", "-", "a", "all", "an", "and", "at", "be", "bu'u", "by", "cell", "column", "corner", "cu",
    "fa'a", "for", "gi'e", "give", "go", "goes", "i", "in", "into", "is", "it's", "its", "le", "li",
    "lo", "make", "me", "much", "my", "of", "pixels", "place", "please", "point", "points", "px",
    "row", "set", "setting", "side", "size", "the", "them", "then", "these", "those", "ti", "to",
    "together", "turn", "use", "value", "vau", "very", "want", "way", "with", "word", "words",
  ]
    ## List words that carry no part, where no phrase holds them.
  WORDS_THIS = ["it", "ta", "that", "this"]  ## List words for thing that hand is on.
  WORDS_HERE = ["here", "there"]  ## List words for place where hand stands.
  WORDS_ON = ["on", "onto", "on top of"]  ## List words that put thing on another.
  WORD_FROM = "from"  ## Hold word before place that thing comes from, or that stroke starts at.
  LEADS = [
    ("+", Lead.Plus), ("-", Lead.Dash), ("by", Lead.By), ("ma'u", Lead.Plus),
    ("minus", Lead.Minus), ("negative", Lead.Minus), ("ni'u", Lead.Minus), ("pi", Lead.Pi),
    ("plus", Lead.Plus), ("point", Lead.Point),
  ]
    ## List words that tell how number after them reads, as in "up by 5" and "two point five".
    ##   Dash that stands alone is minus where amount can be below zero, and parts words elsewhere.
  LEADS_AMOUNT = {Lead.Pi, Lead.Minus, Lead.Plus}
    ## List leads that no place takes; "point 45" can name place, so `Lead.Point` stays out.
  ONES = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
  TEENS = [
    "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen",
    "eighteen", "nineteen",
  ]
  TENS = ["twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
  SIDES = [
    ("above", Direction.Up), ("below", Direction.Down), ("beneath", Direction.Down),
    ("beside", Direction.Right), ("left of", Direction.Left), ("next to", Direction.Right),
    ("over", Direction.Up), ("right of", Direction.Right), ("under", Direction.Down),
  ]
    ## List words that name side of thing.
  PLACES_NAMED = [
    ("bottom", "85"), ("bottom left", "82"), ("bottom right", "88"), ("center", "55"),
    ("centre", "55"), ("left side", "52"), ("middle", "55"), ("right side", "58"), ("top", "25"),
    ("top left", "22"), ("top right", "28"),
  ]
    ## List places that people name, each at middle of its third of surface.
  AMOUNTS = [
    ("jdika", Direction.Down), ("less", Direction.Down), ("more", Direction.Up),
    ("zenba", Direction.Up),
  ]
    ## List words that step amount.
  ORDERS = [
    ("back", Order.Previous), ("cancel", Order.Leave), ("cliva", Order.Leave),
    ("done", Order.Finish), ("go back", Order.Undo), ("krefu", Order.Redo), ("leave", Order.Leave),
    ("mulno", Order.Finish), ("never mind", Order.Leave), ("next", Order.Next), ("no", Order.Leave),
    ("ok", Order.Take), ("okay", Order.Take), ("previous", Order.Previous), ("redo", Order.Redo),
    ("stop", Order.Leave), ("take", Order.Take), ("take it", Order.Take), ("undo", Order.Undo),
    ("xruti", Order.Undo), ("yes", Order.Take),
  ]
  ORDERS_AGREEING = {Order.Take, Order.Finish}
    ## List orders that line of act can hold, since they ask for what line says anyhow.
  LETTERS_NEAR = 5
    ## Bound shortest word that near miss can stand for; shorter ones differ by one letter from
    ##     many others, as "size" and "side".



#[ Words ]#

func isNumber(word: string): bool =
  ## Tell whether word is number, also one that steps, as `+=2`.
  let is_told = word.startsWith("+=") or word.startsWith("-=")
  word[(if is_told: 2 else: 0) .. ^1].toAmount.isSome


func numberSaid(word: string): string =
  ## Write number word in digits; empty where word is none.
  let (one, teen, ten) = (ONES.find(word), TEENS.find(word), TENS.find(word))
  if one >= 0: $one
  elif teen >= 0: $(10 + teen)
  elif ten >= 0: $((ten + 2) * 10)
  else: ""


func signAt(line: string, first: int): Token =
  ## Read sign that opens word there: one that stands alone, or one that number word follows.
  ##   Token is empty where sign means nothing, as in `twenty-five` and `-force`.
  if line[first] notin {'-', '+'} or (first > 0 and line[first-1] notin MARKS): return
  var stop = first + 1
  while stop < line.len and line[stop] notin MARKS + {'-', '+'}: inc stop
  let
    word = line[first + 1 ..< stop].strip(leading = false, chars = {'.'})
    is_minus = line[first] == '-'
  if word.len == 0 and (stop >= line.len or line[stop] in MARKS):
    result = Token(word: $line[first], first: first, stop: first + 1)
  elif word.numberSaid.len > 0:
    result = Token(word: if is_minus: "minus" else: "plus", first: first, stop: first + 1)


func numberAt(line: string, first: int): Token =
  ## Read number that opens there, with its sign, as `-2.5`, `.5`, `+= 2` or `1e-13`.
  ##   Token is empty where none does, or where letters go on, as in `3d`.
  var
    at = first
    word = ""
  if line[at] in {'-', '+'}:
    word.add line[at]
    inc at
    if at < line.len and line[at] == '=':
      word.add '='
      inc at
      while at < line.len and line[at] in Whitespace: inc at
  let stop = line.numberStop(at)
  if stop == at or (stop < line.len and line[stop] notin MARKS + {'-', '+', '.'}): return
  if line[at] == '.': word.add '0'
  Token(word: word & line[at ..< stop], first: first, stop: stop)


func toTokens(line: string): seq[Token] =
  ## Split line into words, and write numbers in digits, so that "forty five" is `45`.
  ##   Each mark of other form gives way to as many bytes, so that places of words hold in line.
  let lowered = line.multiReplace(("“", "\"\"\""), ("”", "\"\"\""), ("−", "  -")).toLowerAscii
  var at = 0
  while at < lowered.len:
    if lowered[at] in MARKS:
      inc at
      continue

    # Take number whole, since point and sign are part of it; most words open with letter.
    if lowered[at] in Digits + {'-', '+', '.'}:
      var token = lowered.numberAt(at)
      if token.word.len == 0: token = lowered.signAt(at)
      if token.word.len > 0:
        token.is_comma = at > 0 and lowered[at-1] == ','
        result.add token
        at = token.stop
        continue

    # Read up to next mark; hyphen between letters parts two words, and before digit it is sign.
    var stop = at + 1
    while stop < lowered.len and lowered[stop] notin MARKS + {'-', '+'}: inc stop
    let
      bare = lowered[at ..< stop].strip(chars = {'-', '+', '.'})
      said = bare.numberSaid
      is_joined = said.len == 1 and said != "0" and result.len > 0 and result[^1].word.len == 2 and
          result[^1].word[1] == '0' and result[^1].word[0] in {'2'..'9'}

    # Join ten and one that follow each other, and write each number word in digits.
    if is_joined:
      result[^1].word[1] = said[0]
      result[^1].stop = stop
    elif bare.len > 0:
      result.add Token(word: if said.len > 0: said else: bare, first: at, stop: stop)
    at = stop


func toWords*(line: string): seq[string] = line.toTokens.mapIt(it.word)
  ## Split phrase as reader splits line, so that words of phrase meet words of line.


func isNear(a, b: string): bool =
  ## Tell whether two words differ by one letter: changed, left out or added.
  if abs(a.len - b.len) > 1 or a == b: return false
  var at = 0
  while at < min(a.len, b.len) and a[at] == b[at]: inc at
  if a.len == b.len: a[at + 1 .. ^1] == b[at + 1 .. ^1]
  elif a.len > b.len: a[at + 1 .. ^1] == b[at .. ^1]
  else: a[at .. ^1] == b[at + 1 .. ^1]


func countPointing*(line: string): int =
  ## Count words of line that point, so that page notes where hand stands at each one.
  line.toTokens.countIt(it.word in WORDS_THIS or it.word in WORDS_HERE)



#[ Items ]#

func initShared[A](): seq[tuple[words: seq[string], item: Item[A]]] =
  ## List each phrase that every program shares.
  template add(text: string, given: Item[A]) =
    ## Add phrase, split at its spaces.
    result.add (text.splitWhitespace, given)
  for direction in Direction:
    for language in Language:
      add(LUT_NAME_BY_DIRECTION[direction][language],
        Item[A](sign: Sign.Part, part: some(initDirection(direction))))
  for (text, digits) in PLACES_NAMED:
    add(text, Item[A](sign: Sign.Part, part: some(initPlace(digits.toPoint.get))))
  for (text, direction) in SIDES: add(text, Item[A](sign: Sign.Side, direction: direction))
  for (text, direction) in AMOUNTS: add(text, Item[A](sign: Sign.Step, direction: direction))
  for text in WORDS_ON: add(text, Item[A](sign: Sign.On))
  add(WORD_FROM, Item[A](sign: Sign.From))
  for text in WORDS_THIS: add(text, Item[A](sign: Sign.This))
  for text in WORDS_HERE: add(text, Item[A](sign: Sign.Here))
  for (text, order) in ORDERS: add(text, Item[A](sign: Sign.Order, order: order))


func toItems[A](phrase: Phrase[A], medium: Medium): seq[Item[A]] =
  ## Give items of phrase: act alone, parts alone, or parts that also name their act.
  if phrase.parts.len == 0: return @[Item[A](sign: Sign.Act, act: phrase.act, by: medium)]
  phrase.parts.mapIt(Item[A](sign: Sign.Part, act: phrase.act, part: some(it), by: medium))


func isLead(tokens: seq[Token], at: int): bool =
  ## Tell whether word there tells how number after it reads.
  var i = at
  while i < tokens.len and LEADS.anyIt(it[0] == tokens[i].word): inc i
  i > at and i < tokens.len and tokens[i].word.isNumber


func leads(tokens: seq[Token], first, at: int): set[Lead] =
  ## Read words and mark right before number, as in "by minus 2", back to first word that is free.
  ##   Word that phrase holds leads nothing, so setting called "point" takes 12 in "point 12".
  if tokens[at].is_comma: result.incl Lead.Comma
  var i = at - 1
  while i >= first:
    let found = LEADS.filterIt(it[0] == tokens[i].word)
    if found.len == 0: return
    result.incl found[0][1]
    dec i


func toScan[S, A](
  dialogue: Dialogue[S, A], tokens: seq[Token], phrases: seq[Phrase[A]], medium: Medium
): Scan[A] =
  ## Read each word by longest phrase that holds it; phrase of program goes before shared one.
  let shared = initShared[A]()
  func isAt(words: seq[string], at: int): bool =
    ## Tell whether words stand in line from there on.
    if at + words.len > tokens.len: return false
    for i, word in words:
      if tokens[at + i].word != word: return false
    true
  var
    at = 0
    first = 0  # First word past last phrase.
    nth = 0
  while at < tokens.len:
    var
      most = 0
      items: seq[Item[A]]
    for phrase in phrases:
      if phrase.words.len > most and phrase.words.isAt(at):
        (most, items) = (phrase.words.len, phrase.toItems(medium))
    for (words, item) in shared:
      if words.len > most and words.isAt(at): (most, items) = (words.len, @[item])
    let
      word = tokens[at].word
      named = result.items.filterIt(it.sign == Sign.Act).mapIt(it.act)

    # Let word lead number where line named its act already, as in "point two point five".
    if most > 0 and tokens.isLead(at) and ((at > 0 and tokens[at-1].word.isNumber) or
        items.allIt(it.sign == Sign.Act and it.act in named)): most = 0

    # Take phrase, or number, or keep word that nobody knows.
    if most > 0:
      for item in items.mitems:
        item.by = medium
        item.nth = nth
        if item.sign in {Sign.This, Sign.Here}: inc nth
      result.items.add items
      first = at + most
    elif word.isNumber:
      let leads = tokens.leads(first, at)
      result.items.add Item[A](sign: Sign.Number, number: word, leads: leads, by: medium)
    elif word notin FILLERS and not tokens.isLead(at): result.unknown.add word
    at += max(1, most)


func nearest[A](phrases: seq[Phrase[A]], word: string, medium: Medium): seq[Item[A]] =
  ## Read word as one that differs from it by one letter.
  if word.len < LETTERS_NEAR: return
  for phrase in phrases:
    if phrase.words.len == 1 and phrase.words[0].len >= LETTERS_NEAR and
        word.isNear(phrase.words[0]): return phrase.toItems(medium)



#[ Meaning ]#

func isTaking[S, A](state: S, act: A, part: Part): bool =
  ## Tell whether act has room for part as it stands.
  mixin needs, offers
  for slot in act.needs.slots:
    if slot.kind != part.kind: continue
    return
      case part.kind
      of Kind.Thing: part.thing in state.offers(some(act), @[])
      of Kind.Amount: part.is_step or part.amount in slot.low..slot.high
      else: true


func isGrouped[A](numbers: seq[Item[A]], at: int): bool =
  ## Tell whether comma before number groups thousands, as in `1,000,000`, and marks no fraction.
  let first = numbers[0].number.strip(chars = {'-', '+', '='})
  numbers[at].number.split('.')[0].len == 3 and first.len in 1..3 and first[0] != '0' and
      (at == 1 or Lead.Comma in numbers[at-1].leads)


func toAmount[A](slot: Slot, numbers: seq[Item[A]], steps: seq[Part]): Option[Part] =
  ## Read amount out of numbers and of words that step it; "down to 20" is 20, and "up by 5" adds.
  ##   Digits that follow each other are one number, as "two six" and "three point one four".
  ##   None where two numbers stand side by side, as in `14-16` and `1 .5`, or where comma can mark
  ##       fraction, since `2,5` is 2.5 to one person and slip to another.
  if numbers.len == 0: return if steps.len > 0: some(steps[^1]) else: none(Part)
  var text = ""
  for i, item in numbers:
    let is_comma = i > 0 and Lead.Comma in item.leads
    if is_comma and not numbers.isGrouped(i): return
    if i > 0 and Lead.Dash in item.leads: return
    if '.' in item.number or 'e' in item.number:
      if i < numbers.high or (i > 0 and not is_comma): return
    if Lead.Minus in item.leads or (Lead.Dash in item.leads and slot.low < 0): text.add '-'
    if Lead.Plus in item.leads: text.add '+'
    if card(item.leads * {Lead.Pi, Lead.Point}) > 0: text.add(if i == 0: "0." else: ".")
    text.add item.number

  # Read text as file does, and let "by" make step of it.
  let
    read = slot.toPart(Span(word: text)).value
    is_signed = text[0] in {'-', '+'}
    is_by = numbers.anyIt(Lead.By in it.leads) and (steps.len > 0 or is_signed)
  if read.isNone or not (is_by or read.get.is_step): return read

  # Take way from sign or from word that steps, and refuse line where they part.
  let
    is_down = steps.len > 0 and steps[^1].amount < 0
    by = if is_down and not is_signed: -read.get.amount else: read.get.amount
  if steps.len > 0 and (by < 0) != is_down: return
  some(initAmount(by, is_step = true))


func isFitting[S, A](state: S, act: A, items: seq[Item[A]]): bool =
  ## Tell whether act takes each value of line, so that "off" and `6` tell settings apart.
  mixin needs
  let slots = act.needs.slots
  if slots.len == 0 or slots[0].kind notin {Kind.Amount, Kind.Thing}: return true
  for item in items:
    case item.sign
    of Sign.Part:
      if item.part.get.kind in {Kind.Thing, Kind.Amount} and
          not state.isTaking(act, item.part.get): return false
    of Sign.Number, Sign.Step:
      if slots[0].kind != Kind.Amount: return false
    else: discard

  # Read all numbers as one amount, since "two point five" gives three words.
  let numbers = items.filterIt(it.sign == Sign.Number)
  if numbers.len == 0: return true
  let amount = slots[0].toAmount(numbers, @[])
  amount.isSome and state.isTaking(act, amount.get)


func actsTaking[S, A](state: S, items: seq[Item[A]]): seq[A] =
  ## List acts that take thing which line names and no act names, where program holds none so.
  ##   So "off" fits each setting that is on or off, and "clock" is thing on desk.
  mixin offers
  for item in items:
    if item.sign != Sign.Part or item.act.isSome or item.part.get.kind != Kind.Thing: continue
    if item.part.get.thing in state.offers(none(A), @[]): return @[]
    return A.toSeq.filterIt(state.isTaking(it, item.part.get))


func actsNamed[A](items: seq[Item[A]]): seq[A] =
  ## List acts that line names by their own words, each once.
  items.filterIt(it.sign == Sign.Act).mapIt(it.act.get).deduplicate


func toAct[S, A](state: S, items: seq[Item[A]]): Option[A] =
  ## Choose act of line: one that it names, unless value names another that alone can take it.
  ##   So "letters mono" means typeface, though "letters" alone names size.
  let named = items.actsNamed
  for item in items:
    if item.sign != Sign.Part or item.act.isNone: continue
    if named.len == 0 or not state.isTaking(named[0], item.part.get): return item.act
  if named.len > 0: return some(named[0])


func toPlaces(numbers: seq[string], is_one: bool): seq[Point] =
  ## Read numbers as places: all as one, or each alone, where single digits pair up.
  var digits: seq[string]
  if is_one: digits = @[numbers.join]
  else:
    for number in numbers:
      if number.len == 1 and digits.len > 0 and digits[^1].len == 1: digits[^1].add number
      else: digits.add number
  if digits.allIt(it.toPoint.isSome): digits.mapIt(it.toPoint.get) else: @[]


func refusal(slots: seq[Slot], given: seq[Given]): Option[Message] =
  ## Say why act has no room for each part: it takes none of that kind, or fewer of them.
  let kinds = slots.mapIt(it.kind)
  var left = kinds
  for each in given:
    let
      is_side = each.part.kind == Kind.Direction and Kind.Direction notin kinds
      kind = if is_side: Kind.Place else: each.part.kind  # Direction stands for place beside.
      at = left.find(kind)
    if kind notin kinds: return some(Message.PartUnfit)
    if at < 0: return some(Message.OneAct)
    left.delete at


func pointedAt[S, A](dialogue: Dialogue[S, A], nth: int, medium: Medium): Pointed =
  ## Give what hand stood on as that word came, or stands on now.
  if nth < dialogue.pointed.len: dialogue.pointed[nth]
  else: Pointed(at: dialogue.hand, near: dialogue.near, by: dialogue.by_hand.get(medium))


func toGiven[S, A](
  dialogue: Dialogue[S, A], act: Option[A], items: seq[Item[A]], is_new: bool
): Result[seq[Given]] =
  ## Give parts that items mean to act; none where some item means nothing to it.
  mixin beside, needs, place
  let slots = if act.isSome: act.get.needs.slots else: @[]
  func isIn(kinds: set[Kind]): bool = slots.anyIt(it.kind in kinds)
    ## Tell whether act takes part of one of those kinds.
  template refuse(message: Words) =
    ## Give reason in place of parts.
    result.problem = message
    return
  var
    given: seq[Given]
    points: seq[Given]  # Places in order, since stroke takes them all.
    numbers: seq[Item[A]]
    steps: seq[Part]
    side = none(Direction)
    by_last = Medium.Text
    is_leaving = false  # Tell whether line says from where thing comes.
  let is_stroke = isIn({Kind.Stroke})
  template addStep(is_up: bool) =
    ## Add one step of amount, where act takes one.
    for slot in slots:
      if slot.kind == Kind.Amount:
        steps.add initAmount(if is_up: slot.step else: -slot.step, is_step = true)
  template settle() =
    ## Turn numbers so far into places, before place of other form follows.
    if numbers.len > 0:
      if numbers.anyIt(card(it.leads * LEADS_AMOUNT) > 0): refuse Message.PlaceNumber.words
      let read = numbers.mapIt(it.number).toPlaces(is_one = not (is_stroke or is_leaving))
      if read.len == 0: refuse Message.PlaceNumber.words
      for point in read: points.add Given(part: initPlace(point), by: by_last)
      numbers = @[]
  for item in items:
    by_last = item.by
    let pointed = dialogue.pointedAt(item.nth, item.by)

    # Find thing that item names or points at.
    var (name, by) = (none(string), item.by)
    if item.sign == Sign.This:
      if pointed.near.isNone: refuse Message.NothingToTake.words
      (name, by) = (pointed.near, pointed.by)
    elif item.sign == Sign.Part and item.part.get.kind == Kind.Thing:
      name = some(item.part.get.thing)

    # Read thing as place, where it stands beside word of side or where act wants place.
    if name.isSome:
      let
        held = if is_new: none(Given) else: dialogue.part(Kind.Thing)
        has_thing = held.isSome or given.anyIt(it.part.kind == Kind.Thing)
        is_held = held.isSome and held.get.part.thing == name.get
        is_place = isIn({Kind.Place, Kind.Stroke}) and (has_thing or not isIn({Kind.Thing}))
      if side.isSome:
        let mover =
          if given.anyIt(it.part.kind == Kind.Thing):
            some(given.filterIt(it.part.kind == Kind.Thing)[0].part.thing)
          elif held.isSome: some(held.get.part.thing)
          else: none(string)
        let point = dialogue.state.beside(name.get, side.get, mover)
        if point.isNone: refuse name.get.roomMissing
        points.add Given(part: initPlace(point.get), by: by)
        side = none(Direction)
      elif is_held and isIn({Kind.Place}): discard  # Line names thing that act has already.
      elif is_place:
        let point = dialogue.state.place(name.get)
        if point.isSome:
          settle()
          points.add Given(part: initPlace(point.get), by: by)
      else: given.add Given(part: initThing(name.get), by: by)
      continue

    # Read each other item as it stands.
    case item.sign
    of Sign.Here:
      settle()
      points.add Given(part: initPlace(pointed.at), by: pointed.by)
    of Sign.Side: side = some(item.direction)
    of Sign.From:
      settle()
      is_leaving = true
    of Sign.Number: numbers.add item
    of Sign.Step: addStep(item.direction == Direction.Up)
    of Sign.Part:
      let part = item.part.get
      case part.kind
      of Kind.Place:
        settle()
        points.add Given(part: part, by: item.by)
      of Kind.Amount:
        # Step that belongs to other act counts as one step of this one.
        if item.act.isSome and item.act != act: addStep(part.amount > 0)
        else: steps.add part
      of Kind.Direction:
        if isIn({Kind.Amount}) and not isIn({Kind.Direction}):
          addStep(part.direction in {Direction.Up, Direction.Right})
        else: given.add Given(part: part, by: item.by)
      else: given.add Given(part: part, by: item.by)
    else: discard
  if side.isSome: given.add Given(part: initDirection(side.get), by: by_last)

  # Read numbers that are left by what act takes.
  if isIn({Kind.Amount}):
    let slot = slots.filterIt(it.kind == Kind.Amount)[0]
    if steps.anyIt(it.amount < 0) and steps.anyIt(it.amount > 0): refuse Message.OneAct.words
    let amount = slot.toAmount(numbers, steps)
    if numbers.len > 0 and amount.isNone: refuse slot.scale.amountUnfit
    if amount.isSome: given.add Given(part: amount.get, by: by_last)
  elif slots.len > 0 and not isIn({Kind.Place, Kind.Stroke}):
    if numbers.len > 0: refuse Message.NumberUnfit.words
  else: settle()

  # Give stroke all its places, and other act each one that thing does not come from.
  if is_stroke:
    if points.len > 0:
      given.add Given(part: initStroke(points.mapIt(it.part.place)), by: points[0].by)
  elif act.isNone:
    if points.len > 0: given.add points[^1]
  else: given.add points[min(ord(is_leaving), points.len) .. ^1]

  # Refuse part that act has no room for, since line says more than this act does.
  if act.isSome:
    let message = slots.refusal((if is_new: @[] else: dialogue.given) & given)
    if message.isSome: refuse message.get.words
  Result[seq[Given]](value: some(given))



#[ Line ]#

func ordered[S, A](dialogue: var Dialogue[S, A], order: Order, medium: Medium) =
  ## Do what line asks of dialogue itself.
  case order
  of Order.Undo: dialogue.turnBack
  of Order.Redo: dialogue.turnBack(is_redo = true)
  of Order.Take: dialogue.take(medium)
  of Order.Next: dialogue.step(Direction.Right, medium)
  of Order.Previous: dialogue.step(Direction.Left, medium)
  of Order.Leave: dialogue.leave
  of Order.Finish:
    if dialogue.isWanting({Kind.Stroke, Kind.Text}): dialogue.finish(medium)
    else: dialogue.take(medium)


func gave[S, A](
  dialogue: var Dialogue[S, A], act: Option[A], given: seq[Given], medium: Medium, is_go: bool
) =
  ## Give act its parts, and run it where it is whole; act that fails leaves older one waiting.
  ##   Copy leaves out states for undo, since each one can hold whole desk or file.
  let before = (
    act: dialogue.act, by_act: dialogue.by_act, given: dialogue.given, traced: dialogue.traced,
    typed: dialogue.typed, amount: dialogue.amount
  )
  if act.isSome:
    if given.anyIt(it.part.kind == Kind.Thing): dialogue.given = @[]  # Named thing goes first.
    dialogue.begin(act.get, medium, is_go)

  # Without act, name takes thing in hand, place puts hand there, and direction steps.
  if dialogue.act.isNone:
    for each in given:
      case each.part.kind
      of Kind.Place: dialogue.aim(each.part.place, medium)
      of Kind.Direction: dialogue.step(each.part.direction, medium)
      of Kind.Thing: dialogue.give(each.part, each.by)
      else: dialogue.answer(Message.SayPart)
    return

  # Stroke that comes in pieces grows, and ends with line that gives it whole.
  for each in given:
    let
      count = if each.part.kind == Kind.Stroke: each.part.stroke.len else: 0
      is_piece = count > 0 and (count + dialogue.traced.len < 2 or (act.isNone and count < 2))
    if is_piece: dialogue.traced.add each.part.stroke
    elif each.part.kind == Kind.Stroke:
      let stroke = dialogue.traced & each.part.stroke
      dialogue.give(initStroke(stroke), each.by, is_go = false)
    else: dialogue.give(each.part, each.by, is_go = false)
  if given.len == 0 and act.isNone: dialogue.answer(Message.SayPart)
  if is_go: dialogue.go(medium)
  if dialogue.told.isSome and dialogue.act.isNone and before.act.isSome:
    (dialogue.act, dialogue.by_act, dialogue.given, dialogue.traced, dialogue.typed,
        dialogue.amount) = before


func toPlace[S, A](
  dialogue: Dialogue[S, A], act: A, tokens: seq[Token], phrases: seq[Phrase[A]], medium: Medium
): Option[Given] =
  ## Read tail of line as one place and nothing else.
  let scan = dialogue.toScan(tokens, phrases, medium)
  if scan.unknown.len > 0 or scan.items.anyIt(it.sign in {Sign.Act, Sign.Order}): return

  # Refuse tail that holds two places, since first of them belongs to words before it.
  func isPlaced(item: Item[A]): bool =
    ## Tell whether item gives place of its own.
    item.sign in {Sign.Here, Sign.This} or
        (item.sign == Sign.Part and item.part.get.kind in {Kind.Place, Kind.Thing})
  let has_number = scan.items.anyIt(it.sign == Sign.Number)
  if scan.items.filterIt(it.isPlaced).len + ord(has_number) != 1: return
  let read = dialogue.toGiven(some(act), scan.items, is_new = true)
  if read.value.isNone or read.value.get.len != 1: return
  if read.value.get[0].part.kind == Kind.Place: some(read.value.get[0]) else: none(Given)


func isWritten[S, A](
  dialogue: var Dialogue[S, A], line: string, tokens: seq[Token], phrases: seq[Phrase[A]],
  medium: Medium, is_go: bool
): bool =
  ## Take line whose act wants words, since they can hold anything; tell whether it was such line.
  mixin needs
  const openers = [
    "above", "at", "below", "beside", "bu'u", "here", "in", "left", "next", "on", "over", "right",
    "there", "under",
  ]

  # Find phrase that names act of words, past fillers alone.
  var
    at = 0
    act = none(A)
  while at < tokens.len and act.isNone:
    for phrase in phrases:
      if phrase.act.isNone or phrase.parts.len > 0 or at + phrase.words.len > tokens.len: continue
      if not phrase.act.get.needs.slots.anyIt(it.kind == Kind.Text): continue
      if tokens[at ..< at + phrase.words.len].mapIt(it.word) != phrase.words: continue
      act = phrase.act
      at += phrase.words.len
      break
    if act.isNone:
      if tokens[at].word notin FILLERS: return false
      inc at
  if act.isNone: return false

  # Pass dash between name of act and its words, and part those from place that can follow them.
  #   Place is longest tail that reads whole as one.
  while at < tokens.high and tokens[at].word in ["-", "+"]: inc at
  let has_place = act.get.needs.slots.anyIt(it.kind == Kind.Place)
  var
    stop = tokens.len
    place = none(Given)
  if has_place:
    for i in at ..< tokens.len:
      if tokens[i].word notin openers: continue
      place = dialogue.toPlace(act.get, tokens[i .. ^1], phrases, medium)
      if place.isSome:
        stop = i
        break
  elif at < tokens.high and tokens[at].word == "to": inc at  # `set title to` gives value.

  # Give what line holds; words keep case and marks of person.
  dialogue.begin(act.get, medium)
  if place.isSome: dialogue.give(place.get.part, place.get.by, is_go = false)
  if stop > at:
    let text = line[tokens[at].first ..< (if stop == tokens.len: line.len else: tokens[stop].first)]
    dialogue.give(initText(text.strip(chars = Whitespace + {'"'})), medium, is_go = false)
  if is_go: dialogue.go(medium)
  true


func say*[S, A](
  dialogue: var Dialogue[S, A], line: string, medium: Medium, is_unsure = false
) =
  ## Take line that person typed or spoke; one that program heard with doubt waits for yes.
  mixin needs, phrases, sought
  template ask() =
    ## Ask for yes, where doubt alone keeps whole act from running.
    if dialogue.isReady and dialogue.told.isNone: dialogue.answer(Message.SayYes)
  let text = line.strip
  if text.len == 0: return
  dialogue.told = none(Words)
  dialogue.is_refused = false

  # Read exact form, as file holds it.
  if text[0] == '(':
    var problems: seq[Problem]
    let
      spans = text.readSpans(problems)
      read = readAct[A](text, spans, 0)
    if problems.len > 0: dialogue.told = some(problems[0].words)
    elif read.value.isNone: dialogue.told = some(read.problem)
    else:
      let
        told = read.value.get
        given = told.parts.mapIt(Given(part: it, by: medium))
      dialogue.gave(some(told.act), given, medium, is_go = not is_unsure)
      ask()
    return

  # Take whole line as words, where act waits for them; one word can still order dialogue.
  #   Local named `phrases` as routine of program is crashes Nim 2.4.4, and no test can hold that.
  let
    known = dialogue.state.phrases
    tokens = text.toTokens
    scan = dialogue.toScan(tokens, known, medium)
    is_order = scan.items.len > 0 and scan.unknown.len == 0 and
        scan.items.allIt(it.sign == Sign.Order)
  if tokens.len == 0: return
  if is_order:
    if is_unsure: dialogue.answer(Message.SayAgain)
    else: dialogue.ordered(scan.items[0].order, medium)
    return
  let
    others = scan.items.filterIt(it.sign != Sign.Order)
    is_other = dialogue.act.isSome and dialogue.act.get.needs.is_lasting and
        scan.unknown.len == 0 and dialogue.state.toAct(others).isSome
  if dialogue.isWanting({Kind.Text}) and not is_other:
    dialogue.give(initText(text.strip(chars = {'"'} + Whitespace)), medium, is_go = not is_unsure)
    ask()
    return
  if dialogue.isWritten(text, tokens, known, medium, is_go = not is_unsure):
    ask()
    return

  # Ask program for words that no phrase holds, and then for ones that are near miss.
  var
    items = scan.items.filterIt(it.sign != Sign.Order)
    is_guessed = is_unsure
    act = dialogue.state.toAct(items)
  if scan.unknown.len > 0:
    let found = dialogue.state.sought(if act.isSome: act else: dialogue.act, scan.unknown)
    if found.strange.len > 0:
      dialogue.told = some(found.strange[0].wordUnknown)
      return
    for word in found.missed:
      let near = known.nearest(word, medium)
      if near.len == 0:
        dialogue.told = some(word.wordUnknown)
        return
      items.add near
      is_guessed = true
    is_guessed = is_guessed or found.is_unsure
    for part in found.parts:
      items.add Item[A](sign: Sign.Part, act: found.act, part: some(part), by: medium)
    if found.act.isSome and found.parts.len == 0:
      items.add Item[A](sign: Sign.Act, act: found.act)
    act = dialogue.state.toAct(items)
    if found.between.len > 0 and act.isNone:
      let fitting = found.between.filterIt(dialogue.state.isFitting(it, items))
      if fitting.len == 1: act = some(fitting[0])
      else:
        dialogue.between = if fitting.len > 0: fitting else: found.between
        dialogue.answer(Message.SayWhich)
        return

  # Refuse line that names two acts, or that cancels what it says.
  let is_cancelling = scan.items.anyIt(it.sign == Sign.Order and it.order notin ORDERS_AGREEING)
  if is_cancelling or items.actsNamed.len > 1:
    dialogue.answer(Message.OneAct)
    dialogue.is_refused = true
    return

  # Hold value that several acts take, and ask which one is meant, unless act in making takes it.
  let
    is_held = dialogue.act.isSome and dialogue.state.isFitting(dialogue.act.get, items)
    fitting = if act.isNone and not is_held: dialogue.state.actsTaking(items) else: @[]
  if fitting.len > 0:
    dialogue.leave
    dialogue.give(items.filterIt(it.sign == Sign.Part)[0].part.get, medium)
    dialogue.between = fitting
    dialogue.answer(Message.SayWhich)
    return

  # Give act what items mean to it.
  let given = dialogue.toGiven(if act.isSome: act else: dialogue.act, items, is_new = act.isSome)
  if given.value.isNone:
    dialogue.told = some(given.problem)
    dialogue.is_refused = act.isSome
    return
  dialogue.gave(act, given.value.get, medium, is_go = not is_guessed)
  dialogue.is_refused = act.isSome and dialogue.told.isSome
  ask()

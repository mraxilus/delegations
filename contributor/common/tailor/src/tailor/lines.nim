## Read one line, typed or spoken, as action with its parameters, for any program.
##   Order of words is free, and parameter that line lacks stays open, for other modality to fill.
##     So `move clock 45`, `put the clock at forty five` and `(move clock 45)` are one action.
##   Action decides how number reads: `45` is place for move, and amount for size.
##     So "four five two seven" is one exact place for move, and two places for line.
##     Amount can be `2.5`, `-2`, `1e-13`, "two point five" or "minus two", and `+=2` steps it.
##   Thing, `here` and `left of the note` stand for place where action wants place.
##   "This" is what focus stands on, and "here" is where it stands, whichever modality put it there.
##     So voice names action while eyes or finger point (Bolt, 1980).
##     Page notes focus at each such word as it comes (`countPointing`), since eyes go on.
##   Line without action answers what action in making asks for.
##   Word that nobody knows stops line, and answer names it.
##     Word that is one letter off known one only leaves action ready, and waits for yes.
##     So does line that program heard with doubt; signal in doubt is asked for again, since yes
##         and signal itself cost person one word each.
##
##   |---------------------------------|---------------------------------------------------------|
##   | Routine that program adds       | Gives                                                   |
##   |---------------------------------|---------------------------------------------------------|
##   | `phrases(state)`                | words that name actions, things and values (`Phrase`)   |
##   | `beside(state, name, ...)`      | place next to thing, where whole mover fits             |
##   | `sought(state, action, words)`  | what words lead to that no phrase holds, as by tags     |
##   |---------------------------------|---------------------------------------------------------|
##
##   Line says one action: second one, parameter past those that action takes, or "no" stops line.
##     So do two signals that disagree, as "yes no", also where action takes words.
##     Cost: line of two actions runs neither, and person says each one alone.
##   Cost: grammar beyond parameters is not read, as `all but the clock`.
##   Cost: phrases are matched word by word at each line, which holds for hundreds of them.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, sequtils, strutils]

import ./[amounts, dialogues, files, parameters, places, texts, words]


type  #  Define what words give.
  Phrase*[A] = object
    ## Define words that give action, parameters of it, or both.
    ##   Several actions can own same words for values, as "off", each by phrase of its own.
    words*: seq[string]
    action*: Option[A]
    parameters*: seq[Parameter]

  Sought*[A] = object  ## Define what program finds behind words that no phrase holds.
    action*: Option[A]
    parameters*: seq[Parameter]
    between*: seq[A]  ## Hold actions that words fit alike, where nothing tells them apart.
    missed*: seq[string]  ## Hold words that lead nowhere, and that can be near miss.
    strange*: seq[string]  ## Hold words that program knows, though they lead nowhere here.
    is_unsure*: bool

  Sign {.pure.} = enum  ## Define what item of line is.
    Action, Parameter, Number, Step, This, Here, Side, On, From, Signal

  Lead {.pure.} = enum  ## Define what word or mark stands right before number.
    By, Point, Pi, Minus, Plus, Dash, Comma

  Fit[A] = tuple[action: A, parameter: Parameter]  ## Define value that word means to one action.

  Item[A] = object  ## Define what one phrase or number of line gives.
    sign: Sign
    action: Option[A]
    parameter: Option[Parameter]
    fits: seq[Fit[A]]  ## Hold what word means to each action that owns it, where several do.
    number: string
    leads: set[Lead]  ## Hold what stands before number.
    direction: Direction  ## Hold side of thing, or whether step goes up.
    signal: Signal
    by: Modality
    nth: int  ## Hold which word that points it is.

  Token = object  ## Define one word of line, with place where line holds it.
    word: string  ## Hold word without case or marks, and number in digits.
    is_comma: bool  ## Tell whether comma touches number from left.
    first, stop: int

  Scan[A] = object  ## Define all that line gives, before action decides what it means.
    items: seq[Item[A]]
    unknown: seq[string]


const  #  List marks between words, and words that every program shares.
  MARKS = Whitespace + {',', '(', ')', '"', '!', '?', ';', ':', '%'}
  MARKS_CLOSING = {',', ')', '!', '?', ';', ':', '%'}
    ## List marks that belong to word before them, where no space parts it from next one.
  MARKS_PARTING = {',', ';', ':'}  ## List marks that part name of action and its words.
  FILLERS = [
    "+", "-", "a", "all", "an", "and", "at", "be", "bu'u", "by", "cell", "column", "corner", "cu",
    "fa'a", "for", "gi'e", "give", "go", "goes", "i", "in", "into", "is", "it's", "its", "le", "li",
    "lo", "make", "me", "much", "my", "of", "pixels", "place", "please", "point", "points", "px",
    "row", "set", "setting", "side", "size", "the", "them", "then", "these", "those", "ti", "to",
    "together", "turn", "use", "value", "vau", "very", "want", "way", "with", "word", "words",
  ]
    ## List words that carry no parameter, where no phrase holds them.
  WORDS_THIS = ["it", "ta", "that", "this"]  ## List words for thing that focus is on.
  WORDS_HERE = ["here", "there"]  ## List words for place where focus stands.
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
  SIGNALS = [
    ("back", Signal.Previous), ("cancel", Signal.Leave), ("cliva", Signal.Leave),
    ("done", Signal.Finish), ("finish", Signal.Finish), ("go back", Signal.Undo),
    ("krefu", Signal.Redo), ("leave", Signal.Leave), ("mulno", Signal.Finish),
    ("never mind", Signal.Leave), ("next", Signal.Next), ("no", Signal.Leave),
    ("ok", Signal.Take), ("okay", Signal.Take), ("previous", Signal.Previous),
    ("redo", Signal.Redo), ("stop", Signal.Leave),
    ("take", Signal.Take), ("take it", Signal.Take), ("undo", Signal.Undo),
    ("xruti", Signal.Undo), ("yes", Signal.Take),
  ]
  ANSWERS = [("go'i", Signal.Take), ("na go'i", Signal.Leave), ("nago'i", Signal.Leave)]
    ## List answers of lojban that count only where action waits for yes or no.
    ##   Elsewhere `go'i` repeats last sentence, so it stays word that nobody knows.
  SIGNALS_AGREEING = {Signal.Take, Signal.Finish}
    ## List signals that line of action can hold, since they ask for what line says anyhow.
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
  ##     Curved apostrophe changes in word alone, once its place is taken.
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
    var bare = lowered[at ..< stop].strip(chars = {'-', '+', '.'})
    if '\xE2' in bare: bare = bare.multiReplace(("’", "'"), ("‘", "'"))  # Few words hold such byte.
    let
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


func wordsStart(line: string, tokens: openArray[Token], at: Positive): int =
  ## Find where words of action start, before word there and past name of action.
  ##   Mark that closes belongs to name where it touches name, as in `note:milk`.
  ##   Colon or comma that stands alone parts name and words; every other mark is of words.
  result = tokens[at-1].stop
  while result < tokens[at].first and line[result] in MARKS_CLOSING: inc result
  while result < tokens[at].first and (line[result] in Whitespace or
      (line[result] in MARKS_PARTING and line[result+1] in Whitespace)): inc result


func wordsStop(line: string, tokens: openArray[Token], at: Positive): int =
  ## Find where words of action stop, before place that word there opens.
  ##   They stop at last space; without one, mark that closes is of words, as in `milk?(at 33)`.
  let gap = line.rfind(Whitespace, tokens[at-1].stop, tokens[at].first - 1)
  if gap >= 0: return gap
  result = tokens[at-1].stop
  while result < tokens[at].first and line[result] in MARKS_CLOSING: inc result


func opened(text: string, pair: tuple[opening, closing: string]): int =
  ## Count marks that open in text and do not close there; below zero where more of them close.
  ##   Quote that opens as it closes counts one where its number is odd.
  if pair.opening == pair.closing: text.count(pair.opening) mod 2
  else: text.count(pair.opening) - text.count(pair.closing)


func words(line: string, first, stop: int): string =
  ## Read words that stand there in line, with marks of person.
  ##   Quote or bracket at their edge goes where its partner stands outside, as in `"write milk"`.
  ##   Pair of quotes around all of them goes too, since it tells where they stand.
  ##   Words with no such mark at either edge stay as they are, and nothing counts marks for them.
  const
    quotes = [(opening: "\"", closing: "\""), ("“", "”")]
    pairs = [quotes[0], quotes[1], ("(", ")")]
    edges = block:  # Each byte that opens or closes mark, since curved quote holds three.
      var found: set[char]
      for (opening, closing) in pairs:
        for mark in [opening, closing]: found.incl {mark[0], mark[^1]}
      found
  result = line[first ..< stop].strip
  if result.len == 0 or (result[0] notin edges and result[^1] notin edges): return
  let (before, after) = (line[0 ..< first], line[stop .. ^1])

  # Drop mark at edge whose partner stands outside, and is not taken by mark that stands there too.
  for pair in pairs:
    let within = result.opened(pair)
    if within == 0: continue
    let
      is_partnered =
        if pair.opening == pair.closing: before.opened(pair) != after.opened(pair)
        elif within > 0: after.opened(pair) < 0
        else: before.opened(pair) > 0
      mark = if within > 0: pair.opening else: pair.closing
    if not is_partnered: continue
    if result.startsWith(mark): result.removePrefix(mark)
    else: result.removeSuffix(mark)
    result = result.strip

  # Drop one pair of quotes around all words, and keep every other one.
  for (opening, closing) in quotes:
    if result.len < opening.len + closing.len or
        not (result.startsWith(opening) and result.endsWith(closing)): continue
    let inner = result[opening.len ..< result.len - closing.len]
    if opening notin inner and closing notin inner: return inner.strip


func isNear(a, b: string): bool =
  ## Tell whether two words differ by one letter: changed, left out or added.
  if abs(a.len - b.len) > 1 or a == b: return false
  var at = 0
  while at < min(a.len, b.len) and a[at] == b[at]: inc at
  if a.len == b.len: a[at + 1 .. ^1] == b[at + 1 .. ^1]
  elif a.len > b.len: a[at + 1 .. ^1] == b[at .. ^1]
  else: a[at .. ^1] == b[at + 1 .. ^1]


func countPointing*(line: string): int =
  ## Count words of line that point, so that page notes where focus stands at each one.
  line.toTokens.countIt(it.word in WORDS_THIS or it.word in WORDS_HERE)



#[ Items ]#

func initShared[A](is_asked: bool): seq[tuple[words: seq[string], item: Item[A]]] =
  ## List each phrase that every program shares, and answers where question waits.
  template add(text: string, given: Item[A]) =
    ## Add phrase, split at its spaces.
    result.add (text.splitWhitespace, given)
  for direction in Direction:
    for language in Language:
      add(LUT_NAME_BY_DIRECTION[direction][language],
        Item[A](sign: Sign.Parameter, parameter: some(initDirection(direction))))
  for (text, digits) in PLACES_NAMED:
    add(text, Item[A](sign: Sign.Parameter, parameter: some(initPlace(digits.toPoint.get))))
  for (text, direction) in SIDES: add(text, Item[A](sign: Sign.Side, direction: direction))
  for (text, direction) in AMOUNTS: add(text, Item[A](sign: Sign.Step, direction: direction))
  for text in WORDS_ON: add(text, Item[A](sign: Sign.On))
  add(WORD_FROM, Item[A](sign: Sign.From))
  for text in WORDS_THIS: add(text, Item[A](sign: Sign.This))
  for text in WORDS_HERE: add(text, Item[A](sign: Sign.Here))
  for (text, signal) in SIGNALS: add(text, Item[A](sign: Sign.Signal, signal: signal))
  if is_asked:
    for (text, signal) in ANSWERS: add(text, Item[A](sign: Sign.Signal, signal: signal))


func toItems[A](phrases: seq[Phrase[A]], at: int, modality: Modality): seq[Item[A]] =
  ## Give items of phrase there: action alone, parameters alone, or ones that name action too.
  ##   Value that other actions own by same words names none of them, and means its own to each.
  template phrase: untyped = phrases[at]
    ## Alias phrase, since copy holds its words too.
  if phrase.parameters.len == 0:
    return @[Item[A](sign: Sign.Action, action: phrase.action, by: modality)]
  if phrase.action.isSome and phrase.parameters.len == 1:
    var fits = @[(action: phrase.action.get, parameter: phrase.parameters[0])]
    for i in at + 1 .. phrases.high:
      if phrases[i].action.isNone or phrases[i].parameters.len != 1 or
          phrases[i].words != phrase.words: continue
      if not fits.anyIt(it.action == phrases[i].action.get):
        fits.add (phrases[i].action.get, phrases[i].parameters[0])
    if fits.len > 1:
      return @[Item[A](
        sign: Sign.Parameter, parameter: some(fits[0].parameter), fits: fits, by: modality)]
  phrase.parameters.mapIt(
    Item[A](sign: Sign.Parameter, action: phrase.action, parameter: some(it), by: modality))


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
  dialogue: Dialogue[S, A], tokens: seq[Token], phrases: seq[Phrase[A]], modality: Modality
): Scan[A] =
  ## Read each word by longest phrase that holds it; phrase of program goes before shared one.
  let shared = initShared[A](is_asked = dialogue.isReady)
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
    var most, longest = 0
    for i, phrase in phrases:
      if phrase.words.len > most and phrase.words.isAt(at): (most, longest) = (phrase.words.len, i)
    var items = if most > 0: phrases.toItems(longest, modality) else: @[]
    for (words, item) in shared:
      if words.len > most and words.isAt(at): (most, items) = (words.len, @[item])
    let
      word = tokens[at].word
      named = result.items.filterIt(it.sign == Sign.Action).mapIt(it.action)

    # Let word lead number where line named its action already, as in "point two point five".
    if most > 0 and tokens.isLead(at) and ((at > 0 and tokens[at-1].word.isNumber) or
        items.allIt(it.sign == Sign.Action and it.action in named)): most = 0

    # Take phrase, or number, or keep word that nobody knows.
    if most > 0:
      for item in items.mitems:
        item.by = modality
        item.nth = nth
        if item.sign in {Sign.This, Sign.Here}: inc nth
      result.items.add items
      first = at + most
    elif word.isNumber:
      let leads = tokens.leads(first, at)
      result.items.add Item[A](sign: Sign.Number, number: word, leads: leads, by: modality)
    elif word notin FILLERS and not tokens.isLead(at): result.unknown.add word
    at += max(1, most)


func signals[A](scan: Scan[A]): set[Signal] =
  ## List signals of line that holds nothing else; empty where it holds more than signals.
  if scan.unknown.len > 0 or scan.items.anyIt(it.sign != Sign.Signal): return
  for item in scan.items: result.incl item.signal


func nearest[A](phrases: seq[Phrase[A]], word: string, modality: Modality): seq[Item[A]] =
  ## Read word as one that differs from it by one letter.
  if word.len < LETTERS_NEAR: return
  for i, phrase in phrases:
    if phrase.words.len == 1 and phrase.words[0].len >= LETTERS_NEAR and
        word.isNear(phrase.words[0]): return phrases.toItems(i, modality)



#[ Meaning ]#

func isTaking[S, A](state: S, action: A, parameter: Parameter): bool =
  ## Tell whether action has room for parameter as it stands.
  mixin needs, offers
  for slot in action.needs.slots:
    if slot.kind != parameter.kind: continue
    return
      case parameter.kind
      of Kind.Thing: parameter.thing in state.offers(some(action), @[])
      of Kind.Amount: parameter.is_step or parameter.amount in slot.low..slot.high
      else: true


func isGrouped[A](numbers: seq[Item[A]], at: int): bool =
  ## Tell whether comma before number groups thousands, as in `1,000,000`, and marks no fraction.
  let first = numbers[0].number.strip(chars = {'-', '+', '='})
  numbers[at].number.split('.')[0].len == 3 and first.len in 1..3 and first[0] != '0' and
      (at == 1 or Lead.Comma in numbers[at-1].leads)


func toAmount[A](slot: Slot, numbers: seq[Item[A]], steps: seq[Parameter]): Option[Parameter] =
  ## Read amount out of numbers and of words that step it; "down to 20" is 20, and "up by 5" adds.
  ##   Digits that follow each other are one number, as "two six" and "three point one four".
  ##   None where two numbers stand side by side, as in `14-16` and `1 .5`, or where comma can mark
  ##       fraction, since `2,5` is 2.5 to one person and slip to another.
  if numbers.len == 0: return if steps.len > 0: some(steps[^1]) else: none(Parameter)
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
    read = slot.toParameter(Span(word: text)).value
    is_signed = text[0] in {'-', '+'}
    is_by = numbers.anyIt(Lead.By in it.leads) and (steps.len > 0 or is_signed)
  if read.isNone or not (is_by or read.get.is_step): return read

  # Take way from sign or from word that steps, and refuse line where they part.
  let
    is_down = steps.len > 0 and steps[^1].amount < 0
    by = if is_down and not is_signed: -read.get.amount else: read.get.amount
  if steps.len > 0 and (by < 0) != is_down: return
  some(initAmount(by, is_step = true))


func meant[A](item: Item[A], action: A): Option[Parameter] =
  ## Give parameter that item means to action; none where word belongs to other actions alone.
  if item.fits.len == 0: return item.parameter
  for fit in item.fits:
    if fit.action == action: return some(fit.parameter)


func isOwning[A](action: A, items: var seq[Item[A]]): bool =
  ## Give each word what it means to action, or change none where action lacks one of them.
  if items.anyIt(it.fits.len > 0 and it.meant(action).isNone): return false
  for item in items.mitems:
    if item.fits.len > 0: item.parameter = item.meant(action)
  true


func isFitting[S, A](state: S, action: A, items: seq[Item[A]]): bool =
  ## Tell whether action takes each value of line, so that "off" and `6` tell settings apart.
  mixin needs
  let slots = action.needs.slots
  if slots.len == 0 or slots[0].kind notin {Kind.Amount, Kind.Thing}: return true
  for item in items:
    case item.sign
    of Sign.Parameter:
      let parameter = item.meant(action)
      if parameter.isNone or (parameter.get.kind in {Kind.Thing, Kind.Amount} and
          not state.isTaking(action, parameter.get)): return false
    of Sign.Number, Sign.Step:
      if slots[0].kind != Kind.Amount: return false
    else: discard

  # Read all numbers as one amount, since "two point five" gives three words.
  let numbers = items.filterIt(it.sign == Sign.Number)
  if numbers.len == 0: return true
  let amount = slots[0].toAmount(numbers, @[])
  amount.isSome and state.isTaking(action, amount.get)


func isShared[S, A](state: S, item: Item[A]): bool =
  ## Tell whether item is value that names no action, as "off" of two settings.
  ##   Thing that program offers while nothing is asked is none, as clock on desk.
  mixin offers
  item.sign == Sign.Parameter and item.action.isNone and (item.fits.len > 0 or (
    item.parameter.get.kind == Kind.Thing and
        item.parameter.get.thing notin state.offers(none(A), @[])))


func actionsNamed[A](items: seq[Item[A]]): seq[A] =
  ## List actions that line names by their own words, each once.
  items.filterIt(it.sign == Sign.Action).mapIt(it.action.get).deduplicate


func toAction[S, A](state: S, items: seq[Item[A]]): Option[A] =
  ## Choose action of line: one that it names, unless value names another that alone can take it.
  ##   So "letters mono" means typeface, though "letters" alone names size.
  let named = items.actionsNamed
  for item in items:
    if item.sign != Sign.Parameter or item.action.isNone: continue
    if named.len == 0 or not state.isTaking(named[0], item.parameter.get): return item.action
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
  ## Say why action has no room for each parameter: it takes none of that kind, or fewer of them.
  let kinds = slots.mapIt(it.kind)
  var left = kinds
  for each in given:
    let
      is_side = each.parameter.kind == Kind.Direction and Kind.Direction notin kinds
      kind = if is_side: Kind.Place else: each.parameter.kind  # Direction stands for place beside.
      at = left.find(kind)
    if kind notin kinds: return some(Message.ParameterUnfit)
    if at < 0: return some(Message.OneAction)
    left.delete at


func refusal[S, A](state: S, action: A, items: seq[Item[A]]): Words =
  ## Say why action has no room for word: line holds more than one action, or value is none of its.
  mixin needs, ran
  if items.countIt(it.sign in {Sign.Number, Sign.Parameter, Sign.Step}) > 1:
    return Message.OneAction.words
  let slots = action.needs.slots
  if slots.len == 1 and slots[0].kind == Kind.Thing:
    let outcome = state.ran(action, [initThing("")])  # No value has empty name, so list comes back.
    if outcome.problem.isSome: return outcome.problem.get
  Message.ParameterUnfit.words


func pointedAt[S, A](dialogue: Dialogue[S, A], nth: int, modality: Modality): Pointed =
  ## Give what focus stood on as that word came, or stands on now.
  if nth < dialogue.pointed.len: dialogue.pointed[nth]
  else: Pointed(at: dialogue.focus, near: dialogue.near, by: dialogue.by_focus.get(modality))


func toGiven[S, A](
  dialogue: Dialogue[S, A], action: Option[A], items: seq[Item[A]], is_new: bool
): Result[seq[Given]] =
  ## Give parameters that items mean to action; none where some item means nothing to it.
  mixin beside, needs, place
  let slots = if action.isSome: action.get.needs.slots else: @[]
  func isIn(kinds: set[Kind]): bool = slots.anyIt(it.kind in kinds)
    ## Tell whether action takes parameter of one of those kinds.
  template refuse(message: Words) =
    ## Give reason in place of parameters.
    result.problem = message
    return
  var
    given: seq[Given]
    points: seq[Given]  # Places in order, since stroke takes them all.
    numbers: seq[Item[A]]
    steps: seq[Parameter]
    side = none(Direction)
    by_last = Modality.Text
    is_leaving = false  # Tell whether line says from where thing comes.
  let is_stroke = isIn({Kind.Stroke})
  template addStep(is_up: bool) =
    ## Add one step of amount, and refuse it where action takes none.
    if action.isSome and not isIn({Kind.Amount}): refuse dialogue.state.refusal(action.get, items)
    for slot in slots:
      if slot.kind == Kind.Amount:
        steps.add initAmount(if is_up: slot.step else: -slot.step, is_step = true)
  template settle() =
    ## Turn numbers so far into places, before place of other form follows.
    if numbers.len > 0:
      if numbers.anyIt(card(it.leads * LEADS_AMOUNT) > 0): refuse Message.PlaceNumber.words
      let read = numbers.mapIt(it.number).toPlaces(is_one = not (is_stroke or is_leaving))
      if read.len == 0: refuse Message.PlaceNumber.words
      for point in read: points.add Given(parameter: initPlace(point), by: by_last)
      numbers = @[]
  for item in items:
    by_last = item.by
    let pointed = dialogue.pointedAt(item.nth, item.by)

    # Find thing that item names or points at.
    var (name, by) = (none(string), item.by)
    if item.sign == Sign.This:
      if pointed.near.isNone: refuse Message.NothingToTake.words
      (name, by) = (pointed.near, pointed.by)
    elif item.sign == Sign.Parameter and item.parameter.get.kind == Kind.Thing:
      name = some(item.parameter.get.thing)

    # Read thing as place, where it stands beside word of side or where action wants place.
    if name.isSome:
      let
        held = if is_new: none(Given) else: dialogue.parameter(Kind.Thing)
        has_thing = held.isSome or given.anyIt(it.parameter.kind == Kind.Thing)
        is_held = held.isSome and held.get.parameter.thing == name.get
        is_place = isIn({Kind.Place, Kind.Stroke}) and (has_thing or not isIn({Kind.Thing}))
      if side.isSome:
        let mover =
          if given.anyIt(it.parameter.kind == Kind.Thing):
            some(given.filterIt(it.parameter.kind == Kind.Thing)[0].parameter.thing)
          elif held.isSome: some(held.get.parameter.thing)
          else: none(string)
        let point = dialogue.state.beside(name.get, side.get, mover)
        if point.isNone: refuse name.get.roomMissing
        points.add Given(parameter: initPlace(point.get), by: by)
        side = none(Direction)
      elif is_held and isIn({Kind.Place}): discard  # Line names thing that action has already.
      elif is_place:
        let point = dialogue.state.place(name.get)
        if point.isSome:
          settle()
          points.add Given(parameter: initPlace(point.get), by: by)
      else: given.add Given(parameter: initThing(name.get), by: by)
      continue

    # Read each other item as it stands.
    case item.sign
    of Sign.Here:
      settle()
      points.add Given(parameter: initPlace(pointed.at), by: pointed.by)
    of Sign.Side: side = some(item.direction)
    of Sign.From:
      settle()
      is_leaving = true
    of Sign.Number: numbers.add item
    of Sign.Step: addStep(item.direction == Direction.Up)
    of Sign.Parameter:
      let parameter = item.parameter.get
      case parameter.kind
      of Kind.Place:
        settle()
        points.add Given(parameter: parameter, by: item.by)
      of Kind.Amount:
        # Step that belongs to other action counts as one step of this one.
        if item.action.isSome and item.action != action: addStep(parameter.amount > 0)
        else: steps.add parameter
      of Kind.Direction:
        if isIn({Kind.Amount}) and not isIn({Kind.Direction}):
          addStep(parameter.direction in {Direction.Up, Direction.Right})
        else: given.add Given(parameter: parameter, by: item.by)
      else: given.add Given(parameter: parameter, by: item.by)
    else: discard
  if side.isSome: given.add Given(parameter: initDirection(side.get), by: by_last)

  # Read numbers that are left by what action takes.
  if isIn({Kind.Amount}):
    let slot = slots.filterIt(it.kind == Kind.Amount)[0]
    if steps.anyIt(it.amount < 0) and steps.anyIt(it.amount > 0): refuse Message.OneAction.words
    let amount = slot.toAmount(numbers, steps)
    if numbers.len > 0 and amount.isNone: refuse slot.scale.amountUnfit
    if amount.isSome: given.add Given(parameter: amount.get, by: by_last)
  elif action.isSome and not isIn({Kind.Place, Kind.Stroke}):
    if numbers.len > 0: refuse Message.NumberUnfit.words
  else: settle()

  # Give stroke all its places, and other action each one that thing does not come from.
  if is_stroke:
    if points.len > 0:
      given.add Given(parameter: initStroke(points.mapIt(it.parameter.place)), by: points[0].by)
  elif action.isNone:
    if points.len > 0: given.add points[^1]
  else: given.add points[min(ord(is_leaving), points.len) .. ^1]

  # Refuse parameter that action has no room for, since line says more than this action does.
  if action.isSome:
    let message = slots.refusal((if is_new: @[] else: dialogue.given) & given)
    if message.isSome: refuse message.get.words
  Result[seq[Given]](value: some(given))



func toMeant[S, A](
  dialogue: Dialogue[S, A], items: seq[Item[A]]
): seq[tuple[action: A, given: seq[Given]]] =
  ## Give whole line to each action that takes all of it, where value in it names none.
  if not items.anyIt(dialogue.state.isShared(it)): return
  for action in A:
    var owned = items
    if not action.isOwning(owned) or not dialogue.state.isFitting(action, owned): continue
    let given = dialogue.toGiven(some(action), owned, is_new = true)
    if given.value.isSome: result.add (action, given.value.get)



#[ Line ]#

func receive*[S, A](dialogue: var Dialogue[S, A], signal: Signal, modality: Modality) =
  ## Do what line or key asks of dialogue itself.
  case signal
  of Signal.Undo: dialogue.turnBack
  of Signal.Redo: dialogue.turnBack(is_redo = true)
  of Signal.Take: dialogue.take(modality)
  of Signal.Next: dialogue.step(Direction.Right, modality)
  of Signal.Previous: dialogue.step(Direction.Left, modality)
  of Signal.Leave: dialogue.leave
  of Signal.Finish:
    if dialogue.isWanting({Kind.Stroke, Kind.Text}): dialogue.finish(modality)
    else: dialogue.take(modality)


func gave[S, A](
  dialogue: var Dialogue[S, A], action: Option[A], given: seq[Given], modality: Modality,
  is_activating: bool
) =
  ## Give action its parameters, and run it where it is whole.
  ##   Action that fails leaves older one waiting.
  ##   Copy leaves out states for undo, since each one can hold whole desk or file.
  let before = (
    action: dialogue.action, by_action: dialogue.by_action, given: dialogue.given,
    traced: dialogue.traced, typed: dialogue.typed, amount: dialogue.amount, board: dialogue.board
  )
  if action.isSome:
    if given.anyIt(it.parameter.kind == Kind.Thing): dialogue.given = @[]  # Named thing goes first.
    dialogue.begin(action.get, modality, is_activating)

  # Without action, name takes hold of thing, place puts focus there, and direction steps.
  if dialogue.action.isNone:
    for each in given:
      case each.parameter.kind
      of Kind.Place: dialogue.aim(each.parameter.place, modality)
      of Kind.Direction: dialogue.step(each.parameter.direction, modality)
      of Kind.Thing: dialogue.give(each.parameter, each.by)
      else: dialogue.answer(Message.SayParameter)
    return

  # Stroke that comes in pieces grows, and ends with line that gives it whole.
  for each in given:
    let
      count = if each.parameter.kind == Kind.Stroke: each.parameter.stroke.len else: 0
      is_piece = count > 0 and (count + dialogue.traced.len < 2 or (action.isNone and count < 2))
    if is_piece: dialogue.traced.add each.parameter.stroke
    elif each.parameter.kind == Kind.Stroke:
      let stroke = dialogue.traced & each.parameter.stroke
      dialogue.give(initStroke(stroke), each.by, is_activating = false)
    else: dialogue.give(each.parameter, each.by, is_activating = false)
  if given.len == 0 and action.isNone: dialogue.answer(Message.SayParameter)
  if is_activating: dialogue.activate(modality)
  if dialogue.told.isSome and dialogue.action.isNone and before.action.isSome:
    (dialogue.action, dialogue.by_action, dialogue.given, dialogue.traced, dialogue.typed,
        dialogue.amount, dialogue.board) = before


func toPlace[S, A](
  dialogue: Dialogue[S, A], action: A, tokens: seq[Token], phrases: seq[Phrase[A]],
  modality: Modality
): Option[Given] =
  ## Read tail of line as one place and nothing else.
  let scan = dialogue.toScan(tokens, phrases, modality)
  if scan.unknown.len > 0 or scan.items.anyIt(it.sign in {Sign.Action, Sign.Signal}): return

  # Refuse tail that holds two places, since first of them belongs to words before it.
  func isPlaced(item: Item[A]): bool =
    ## Tell whether item gives place of its own.
    item.sign in {Sign.Here, Sign.This} or
        (item.sign == Sign.Parameter and item.parameter.get.kind in {Kind.Place, Kind.Thing})
  let has_number = scan.items.anyIt(it.sign == Sign.Number)
  if scan.items.filterIt(it.isPlaced).len + ord(has_number) != 1: return
  let read = dialogue.toGiven(some(action), scan.items, is_new = true)
  if read.value.isNone or read.value.get.len != 1: return
  if read.value.get[0].parameter.kind == Kind.Place: some(read.value.get[0]) else: none(Given)


func isOpening(tokens: openArray[Token], words: seq[string]): bool =
  ## Tell whether line opens with words, and copy none of them.
  if words.len > tokens.len: return false
  for i, word in words:
    if tokens[i].word != word: return false
  true


func named[A](phrases: seq[Phrase[A]], tokens: openArray[Token]): tuple[
  actions: seq[A], count: int
] =
  ## Name actions of words that tokens open with, by longest name that fits, and count its words.
  ##   So shown name `find a book` starts search, and no search for `a book`.
  ##   Words go first, since few phrases fit and each question for needs builds list of slots.
  mixin needs
  for phrase in phrases:
    let count = phrase.words.len
    if count < result.count or phrase.action.isNone or
        phrase.parameters.len > 0 or not tokens.isOpening(phrase.words): continue
    if not phrase.action.get.needs.slots.anyIt(it.kind == Kind.Text): continue
    if count > result.count: result = (@[], count)
    if phrase.action.get notin result.actions: result.actions.add phrase.action.get


func toWritten[S, A](
  dialogue: Dialogue[S, A],
  action: A,
  line: string,
  tokens: seq[Token],
  at: int,
  phrases: seq[Phrase[A]],
  modality: Modality,
): seq[Given] =
  ## Read line past name of action as words, and as place that can follow them.
  ##   Place is longest tail that reads whole as one.
  ##   Dash between name of action and its words is none of them.
  ##   Stands outside `isWritten`: nested there, it copied each phrase of table for each line.
  mixin needs
  const openers = [
    "above", "at", "below", "beside", "bu'u", "here", "in", "left", "next", "on", "over", "right",
    "there", "under",
  ]
  var (first, stop) = (at, tokens.len)
  while first < tokens.high and tokens[first].word in ["-", "+"]: inc first
  if action.needs.slots.anyIt(it.kind == Kind.Place):
    for i in first ..< tokens.len:
      if tokens[i].word notin openers: continue
      let place = dialogue.toPlace(action, tokens[i .. ^1], phrases, modality)
      if place.isNone: continue
      result.add place.get
      stop = i
      break
  elif action.needs.is_lasting and first < tokens.high and tokens[first].word == "to":
    inc first  # `set title to` gives value, and `find to do` gives words.

  # Words keep case and marks of person.
  if stop > first:
    let
      past = if stop == tokens.len: line.len else: line.wordsStop(tokens, stop)
      words = line.words(line.wordsStart(tokens, first), past)
    result.add Given(parameter: initText(words), by: modality)


func isWritten[S, A](
  dialogue: var Dialogue[S, A],
  line: string,
  tokens: seq[Token],
  phrases: seq[Phrase[A]],
  waiting: seq[tuple[action: A, given: seq[Given]]],
  modality: Modality,
  is_activating: bool,
): bool =
  ## Take line whose action wants words, since they can hold anything; tell whether it was such one.
  ##   Longer name of any other row goes first, as button `Find again` beside row `find`.
  ##   Name that is one letter off waits for yes, once program itself knows no such word.
  ##   Name that several rows share asks which.
  mixin needs, sought
  # Find name of action of words, past fillers alone.
  var
    at = 0
    found = phrases.named(tokens)
  while found.count == 0 and at < tokens.high and tokens[at].word in FILLERS:
    inc at
    found = phrases.named(tokens[at .. ^1])
  let
    is_near = found.count == 0
    rest = tokens[at .. ^1]
  if not is_near and phrases.anyIt(it.words.len > found.count and rest.isOpening(it.words)):
    return false
  if is_near:
    if phrases.anyIt(tokens[at].word in it.words): return false
    for item in phrases.nearest(tokens[at].word, modality):
      if item.action.isSome and item.action.get.needs.slots.anyIt(it.kind == Kind.Text):
        found.actions.add item.action.get
    found.actions = found.actions.deduplicate
    if found.actions.len == 0: return false
    if dialogue.state.sought(dialogue.action, @[tokens[at].word]).missed.len == 0: return false
    found.count = 1
  at += found.count

  # Ask which one is meant, where several share name.
  if found.actions.len > 1:
    let meant = found.actions.mapIt(
      (action: it, given: dialogue.toWritten(it, line, tokens, at, phrases, modality)))
    dialogue.leave
    (dialogue.between, dialogue.meant) = (found.actions, meant)
    dialogue.answer(Message.SayWhich)
    return true

  # Give what line holds, or what line before it gave to action that this one names alone.
  let
    action = found.actions[0]
    parameters = dialogue.toWritten(action, line, tokens, at, phrases, modality)
  if parameters.len == 0: dialogue.meant = waiting
  dialogue.begin(action, modality)
  for each in parameters: dialogue.give(each.parameter, each.by, is_activating = false)
  if is_activating and not is_near: dialogue.activate(modality)
  true


func isWords[S, A](dialogue: Dialogue[S, A], line: string, modality: Modality): bool =
  ## Tell whether line holds words, and not signals alone.
  mixin phrases
  let tokens = line.toTokens
  tokens.len > 0 and
      card(dialogue.toScan(tokens, dialogue.state.phrases, modality).signals) == 0


func say*[S, A](
  dialogue: var Dialogue[S, A], line: string, modality: Modality, is_unsure = false
) =
  ## Take line that person typed or spoke; one that program heard with doubt waits for yes.
  mixin needs, phrases, sought
  template ask() =
    ## Ask for yes, where doubt alone keeps whole action from running.
    if dialogue.isReady and dialogue.told.isNone: dialogue.answer(Message.SayYes)
  let text = line.strip
  if text.len == 0: return
  let waiting = dialogue.meant  # Line that names one of its settings alone takes it.
  dialogue.told = none(Words)
  dialogue.between = @[]
  dialogue.meant = @[]
  dialogue.is_refused = false

  # Read exact form, as file holds it; other line in brackets is words where action takes them.
  #   Signal in brackets is never words, as `(no)`, so person who means it loses no step.
  if text[0] == '(':
    var problems: seq[Problem]
    let
      spans = text.readSpans(problems)
      read = readAction[A](spans, 0)
      signal = spans.toSignal(0, A)
      is_exact = problems.len == 0 and spans[0].stop == text.len and
          (signal.isSome or read.value.isSome)
    if not is_exact and dialogue.isWanting({Kind.Text}) and dialogue.isWords(text, modality):
      dialogue.give(initText(text), modality, is_activating = not is_unsure)
      ask()
    elif problems.len > 0: dialogue.told = some(problems[0].words)
    elif signal.isSome:
      if is_unsure: dialogue.answer(Message.SayAgain)
      else: dialogue.receive(signal.get, modality)
    elif read.value.isNone: dialogue.told = some(read.problem)
    else:
      let
        told = read.value.get
        given = told.parameters.mapIt(Given(parameter: it, by: modality))
      dialogue.gave(some(told.action), given, modality, is_activating = not is_unsure)
      ask()
    return

  # Read what each word of line gives.
  #   Local named `phrases` as routine of program is crashes Nim 2.4.4, and no test can hold that.
  let
    known = dialogue.state.phrases
    tokens = text.toTokens
    scan = dialogue.toScan(tokens, known, modality)
  if tokens.len == 0: return

  # Do what signals ask; "done" counts past "okay", and ones that disagree, as "yes no", ask again.
  let signals = scan.signals
  if card(signals) > 0:
    if is_unsure: dialogue.answer(Message.SayAgain)
    elif signals == SIGNALS_AGREEING: dialogue.receive(Signal.Finish, modality)
    elif card(signals) == 1: dialogue.receive(scan.items[0].signal, modality)
    elif dialogue.isReady: dialogue.answer(Message.SayYes)
    else:
      dialogue.answer(Message.OneAction)
      dialogue.is_refused = true
    return

  # Take whole line as words, where action waits for them; signals alone are never words.
  let
    others = scan.items.filterIt(it.sign != Sign.Signal)
    is_other = dialogue.action.isSome and dialogue.action.get.needs.is_lasting and
        scan.unknown.len == 0 and dialogue.state.toAction(others).isSome
  if dialogue.isWanting({Kind.Text}) and not is_other:
    dialogue.give(initText(text.words(0, text.len)), modality, is_activating = not is_unsure)
    ask()
    return
  if dialogue.isWritten(
    text, tokens, known, waiting, modality, is_activating = not is_unsure
  ):
    ask()
    return

  # Ask program for words that no phrase holds, and then for ones that are near miss.
  var
    items = scan.items.filterIt(it.sign != Sign.Signal)
    is_guessed = is_unsure
    action = dialogue.state.toAction(items)
  if scan.unknown.len > 0:
    let found = dialogue.state.sought(if action.isSome: action else: dialogue.action, scan.unknown)
    if found.strange.len > 0:
      dialogue.told = some(found.strange[0].wordUnknown)
      return
    for word in found.missed:
      let near = known.nearest(word, modality)
      if near.len == 0:
        dialogue.told = some(word.wordUnknown)
        return
      items.add near
      is_guessed = true
    is_guessed = is_guessed or found.is_unsure
    for parameter in found.parameters:
      items.add Item[A](
        sign: Sign.Parameter, action: found.action, parameter: some(parameter), by: modality)
    if found.action.isSome and found.parameters.len == 0:
      items.add Item[A](sign: Sign.Action, action: found.action)
    action = dialogue.state.toAction(items)
    if found.between.len > 0 and action.isNone:
      let fitting = found.between.filterIt(dialogue.state.isFitting(it, items))
      if fitting.len == 1: action = some(fitting[0])
      else:
        dialogue.between = if fitting.len > 0: fitting else: found.between
        dialogue.answer(Message.SayWhich)
        return

  # Refuse line that names two actions, or that cancels what it says.
  let is_cancelling = scan.items.anyIt(
    it.sign == Sign.Signal and it.signal notin SIGNALS_AGREEING)
  if is_cancelling or items.actionsNamed.len > 1:
    dialogue.answer(Message.OneAction)
    dialogue.is_refused = true
    return

  # Ask which action is meant where several take whole line, unless action in making takes it.
  let is_held = dialogue.action.isSome and dialogue.state.isFitting(dialogue.action.get, items)
  if action.isNone and not is_held:
    let meant = dialogue.toMeant(items)
    if meant.len == 1: action = some(meant[0].action)
    elif meant.len > 1:
      dialogue.leave
      (dialogue.between, dialogue.meant) = (meant.mapIt(it.action), meant)
      dialogue.answer(Message.SayWhich)
      return
    elif items.anyIt(it.fits.len > 0):
      dialogue.answer(Message.OneAction)
      dialogue.is_refused = true
      return

  # Give action what items mean to it.
  let actor = if action.isSome: action else: dialogue.action
  if actor.isSome and not actor.get.isOwning(items):
    dialogue.told = some(dialogue.state.refusal(actor.get, items))
    dialogue.is_refused = action.isSome
    return
  let given = dialogue.toGiven(actor, items, is_new = action.isSome)
  if given.value.isNone:
    dialogue.told = some(given.problem)
    dialogue.is_refused = action.isSome
    return
  if action.isSome and given.value.get.len == 0: dialogue.meant = waiting
  dialogue.gave(action, given.value.get, modality, is_activating = not is_guessed)
  dialogue.is_refused = action.isSome and dialogue.told.isSome
  ask()

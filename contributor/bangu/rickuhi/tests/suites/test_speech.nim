## Hold words that search gives back for text that listener wrote.
##   No authority numbers these laws, so suites take names of behaviour.
##   Test speaks texts of corpora itself, and blurs their sounds at rates that `tsicrepu` measured.
##     Habits come from other corpora than speech, so search knows no sentence that it hears.
##     Cost: speaker here stresses at random, and knows no speed or voice, so floors hold for it
##       alone. `PROVENANCE.md` gives figures of real recordings.
##   Not covered: row that search loses since it keeps `PATHS_MOST` paths alone.

{.experimental: "strictFuncs".}

when compileOption("profiler"):
  import std/nimprof

import std/[options, random, sequtils, strutils, unittest]

import ricysoho
import ricysoho/lists/gismu

import ../../dependencies/ricysoho/contributor/bangu/ricysoho/tests/suites/corpora
import ../../src/rickuhi


const  #  Fix speech, and floors under what comes back.
  SEED = 919  ## Fix random draws, so each run speaks same sounds.
  RATE_UNCLEAR = 0.116  ## Draw faults at rates that `PROVENANCE.md` gives for listener.
  RATE_WRONG = 0.013
  RATE_LOST = 0.020
  RATE_ADDED = 0.036
  SHARE_SPOKEN = 2  ## Take one sentence of as many, since search of each takes tenth of second.
  WORDS_LEAST = 5  ## Take texts of as many words or more, since shorter ones hold little order.
  SPEECHES_CAPITAL = 40  ## Read as many speeches again without capitals.
  TEXTS_NOISE = 40  ## Read as many rows of random letters.
  LETTERS_NOISE = 40  ## Bound length of each.
  LETTERS_NAME = 100  ## Fix length of rows that hold no word of lojban.
  COUNT_WORDS_LEAST = 1500  ## Require as many words spoken.
  SHARE_CLEAR_LEAST = 92  ## Require as many words of clear speech, in percent; run gave 93.6.
    ##   Rest are mostly names and compounds that no list and no other corpus holds.
  SHARE_BACK_LEAST = 73  ## Require as many words of blurred speech; run gave 74.8.
  LETTERS_WORD_MOST = 40  ## Bound length of word that search builds from noise.
  ENDS_SHARE = 40  ## Take one gismu of about as many, since each takes habits of its own.
  POINTS_CHANCE_MOST = 5  ## Bound gap of mean chance and share of right words; run gave 2.6.
  LETTERS_LEFT_MOST = 10  ## Bound letters after last word, whose sounds search can take as added.
  SHARE_RIGHT_LEAST = 92  ## Require as many right ones among sure words; run gave 93.6.
  SHARE_SURE_LEAST = 62  ## Require as many sure words for words spoken; run gave 64.4.

type Speech = tuple[words: seq[string], heard: string]  ## Define words said, and text heard.


func sounds(word: string): seq[string] =
  ## Cut word into its sounds, diphthong whole.
  for letter in word:
    let is_glide = result.len > 0 and result[^1] & letter in ["ai", "au", "ei", "oi"]
    if is_glide: result[^1].add letter else: result.add $letter


func isNucleus(sound: string): bool = sound[0] in {'a', 'e', 'i', 'o', 'u', 'y'}
  ## Test whether sound makes syllable.


func syllables(word: string): seq[seq[string]] =
  ## Cut word into syllables, each with one nucleus and one consonant before it at most.
  for sound in word.sounds:
    if result.len == 0 or (sound.isNucleus and result[^1].anyIt(it.isNucleus)):
      result.add newSeq[string]()
      if result.len > 1 and result[^2].len > 0 and not result[^2][^1].isNucleus:
        result[^1].add result[^2].pop
    result[^1].add sound


proc blurred(sound: string, random: var Rand): string =
  ## Write sound as listener does, with its faults.
  let draw = random.rand(1.0)
  if draw < RATE_LOST: discard
  elif draw < RATE_LOST + RATE_UNCLEAR: result = "?"
  elif draw < RATE_LOST + RATE_UNCLEAR + RATE_WRONG:
    result = $random.sample(if sound.isNucleus: "aeiou" else: "bkns")
  else: result = sound
  if random.rand(1.0) < RATE_ADDED: result.add "?"


proc speak(words: seq[string], random: var Rand, is_blurred: bool): string =
  ## Write words as listener hears them, with comma between syllables.
  ##   Pause stands where word needs one, and nowhere else.
  for at, word in words:
    if at > 0: result.add (if word.sounds[0].isNucleus or not words[at-1].sounds[^1].isNucleus: "."
      else: ",")
    for number, syllable in word.syllables:
      if number > 0: result.add ","
      var letters = syllable.join
      if is_blurred: letters = syllable.mapIt(it.blurred(random)).join
      result.add (if random.rand(2) == 0: letters.toUpperAscii else: letters)


func words(text: string): seq[string] =
  ## List words of text, or none where one is no word of lojban letters.
  for occurrence in text.readTextMarked.occurrences:
    let word = occurrence.text.toLowerAscii.replace(".", "").replace(",", "")
    if word.len == 0: continue
    if word.anyIt(it notin {'a'..'z', '\''}) or word.readWord.toTerminal.isNone: return @[]
    result.add word


proc speeches(is_blurred: bool): seq[Speech] =
  ## Give words and sounds for share of sentences of Tatoeba that are long enough.
  var
    random = initRand(SEED)
    count = 0
  for (name, text) in textsCorpora():
    if not name.startsWith("Tatoeba") or "zoi" in text or "la'o" in text: continue
    let words = text.words
    if words.len < WORDS_LEAST: continue
    if count mod SHARE_SPOKEN == 0: result.add (words, words.speak(random, is_blurred))
    inc count


func kept(said, given: openArray[string]): seq[bool] =
  ## Tell which words given stand in words said, in same order, as many as can.
  var lengths = newSeqWith(said.len + 1, newSeq[int](given.len + 1))
  for i in countdown(said.high, 0):
    for j in countdown(given.high, 0):
      lengths[i][j] =
        if said[i] == given[j]: lengths[i+1][j+1] + 1 else: max(lengths[i+1][j], lengths[i][j+1])
  result = newSeq[bool](given.len)
  var i, j = 0
  while i < said.len and j < given.len:
    if said[i] == given[j]:
      result[j] = true
      inc i
      inc j
    elif lengths[i+1][j] >= lengths[i][j+1]: inc i
    else: inc j


func texts(corpora: openArray[string]): seq[string] =
  ## List texts of corpora named.
  for (name, text) in textsCorpora():
    if corpora.anyIt(name.startsWith(it)): result.add text


let  #  Hold habits and guesses once, since search is slow part of suite.
  HABITS = texts(["CLL", "Wikipedia"]).initHabits
  SPEECHES = speeches(is_blurred = true)
  GUESSES = SPEECHES.mapIt(HABITS.guesses(it.heard))



suite "Words of speech":
  test "Clear speech gives its words back":
    var count, count_back = 0
    for (words, heard) in speeches(is_blurred = false):
      count += words.len
      count_back += words.kept(HABITS.guesses(heard).mapIt(it.word)).countIt(it)
    checkpoint $count_back & " back of " & $count
    check count >= COUNT_WORDS_LEAST
    check 100 * count_back >= SHARE_CLEAR_LEAST * count


  test "Blurred speech gives most words back, and sure ones are right":
    var count, count_back, count_sure, count_right = 0
    for at, guesses in GUESSES:
      let
        words = SPEECHES[at].words
        kept = words.kept(guesses.mapIt(it.word))
      count += words.len
      count_back += kept.countIt(it)
      for number, guess in guesses:
        if guess.chance < CHANCE_SURE: continue
        inc count_sure
        if kept[number]: inc count_right
    checkpoint $count_back & " back of " & $count & ", " & $count_right & " right of " &
        $count_sure & " sure"
    check count >= COUNT_WORDS_LEAST
    check 100 * count_back >= SHARE_BACK_LEAST * count
    check 100 * count_right >= SHARE_RIGHT_LEAST * count_sure
    check 100 * count_sure >= SHARE_SURE_LEAST * count


  test "Each guess is word to parser, on letters of its own, in order":
    for at, guesses in GUESSES:
      var stop = -1
      for guess in guesses:
        check guess.word.readWord.toTerminal.isSome
        check guess.chance in 0..100
        check guess.span.a > stop or guess.span.len == 0
        check guess.span.b < SPEECHES[at].heard.len
        stop = max(stop, guess.span.b)


  test "Search goes on to end of speech, past names that it cannot read":
    # Name crowds words out where compounds have no bound, and row then ends at name.
    for at, guesses in GUESSES:
      check SPEECHES[at].heard.len - guesses[^1].span.b <= LETTERS_LEFT_MOST
    var random = initRand(SEED)
    for _ in 1..TEXTS_NOISE:
      let heard = newSeqWith(LETTERS_NAME, random.sample("bcdfgjklmnprstvxzaeiou,?")).join
      check heard.len - HABITS.guesses(heard)[^1].span.b <= LETTERS_LEFT_MOST


  test "Capitals change nothing, since listener finds stress too seldom":
    for at in 0..<SPEECHES_CAPITAL:
      check HABITS.guesses(SPEECHES[at].heard.toLowerAscii) == GUESSES[at]


  test "Syllables that listener marks give words of real recordings":
    check HABITS.guesses("MI,na,??im,pei.").mapIt(it.word)[0..2] == @["mi", "na", "jimpe"]
    check HABITS.guesses("ma,stu,zi,lo,VIM,ku'a").mapIt(it.word) ==
        @["ma", "stuzi", "lo", "vimku'a"]


  test "Chance of words matches share of right ones":
    var sum, count, count_right = 0
    for at, guesses in GUESSES:
      let kept = SPEECHES[at].words.kept(guesses.mapIt(it.word))
      count += guesses.len
      count_right += kept.countIt(it)
      for guess in guesses: sum += guess.chance
    checkpoint "mean chance " & $(sum / count) & ", right " & $(100 * count_right / count)
    check abs(sum - 100 * count_right) <= POINTS_CHANCE_MOST * count


  test "Compound that no list holds comes back, with each hyphen":
    let habits = initHabits([])
    for (heard, word) in [
      ("lo,GEN,vla", "genvla"), ("lo,GER,ny,kla", "gernykla"), ("lo,CA,ky,JDI,ka", "cakyjdika")
    ]:
      check habits.guesses(heard).mapIt(it.word) == @["lo", word]


  test "Row of noise makes no endless word, and no endless search":
    for noise in ["nr", "x", "kla,"]:
      for guess in HABITS.guesses(noise.repeat(LETTERS_NAME)):
        check guess.word.len <= LETTERS_WORD_MOST


  test "Text without sound gives no word":
    for heard in ["", " ", ".", ",", ".,. .", "8", "\n", "w"]:
      check HABITS.guesses(heard).len == 0


  test "Letters at random give words within text, and never fail":
    var random = initRand(SEED)
    for _ in 1..TEXTS_NOISE:
      var heard = ""
      for _ in 1..random.rand(LETTERS_NOISE):
        heard.add random.sample("aeiouy'bcdfgjklmnprstvxz???,,,..hqw \xC3\xA9")
      for guess in HABITS.guesses(heard):
        check guess.span.a in 0..heard.high
        check guess.span.b in -1..heard.high



suite "Habits":
  var random = initRand(SEED)


  test "Unclear sound becomes word that texts put there":
    for word in ["lo", "le", "la"]:
      let habits = initHabits([word & " gerna cu cmalu", "mi viska " & word & " gerna"])
      check habits.guesses("l?,GER,na").mapIt(it.word) == @[word, "gerna"]


  test "Chance falls where other word sounds alike":
    let (clear, unclear) = (HABITS.guesses("lo,GER,na"), HABITS.guesses("l?,GER,na"))
    check clear[0].chance > unclear[0].chance
    check clear[1].word == unclear[1].word


  test "Order of words decides between words that sound alike":
    let habits = initHabits(["mi klama", "mi klama", "do krama", "do krama"])
    check habits.guesses("mi,K?A,ma").mapIt(it.word) == @["mi", "klama"]
    check habits.guesses("do,K?A,ma").mapIt(it.word) == @["do", "krama"]


  test "Word that ends each of its texts still takes any word after it":
    # Weight of no follower was infinite once, so search put false word in its place.
    for entry in LIST_GISMU:
      if entry.word.len != 5 or entry.word.readWord.toTerminal.isNone: continue
      if random.rand(ENDS_SHARE) > 0: continue
      let
        words = @["mi", entry.word, "i", "mi", entry.word]
        habits = initHabits(newSeqWith(3, "mi " & entry.word))
      check habits.guesses(words.speak(random, false)).mapIt(it.word) == words


  test "Part of compound that texts use often wins over rare one":
    let texts = ["lo selgerna cu selvalsi", "lo selzarci cu selbajra", "lo selpinxe cu selcitka"]
    check initHabits(texts).guesses("lo,s?l,kla")[1].word == "selkla"
    check initHabits([]).guesses("lo,s?l,kla")[1].word != "selkla"


  test "Unclear sound alone in its syllable is vowel":
    # Other reading makes it consonant of word beside it, and so takes chance from each word.
    let guesses = initHabits([]).guesses("mi,?,do")
    check guesses.mapIt(it.word) == @["mi", "do"]
    check guesses.allIt(it.chance > 50)


  test "Quotation of other language counts no word, and text goes on after it":
    let
      habits = initHabits(["mi cusku zoi gy. le the le gy. lo gerna", "la'o gy. le gy. lo gerna"])
      without = initHabits(["mi cusku zoi gy", "gy lo gerna", "la'o gy", "gy lo gerna"])
    check habits.guesses("l?,GER,na")[0].word == "lo"
    check habits.guesses("l?,GER,na") == without.guesses("l?,GER,na")


  test "Search needs no text":
    check initHabits([]).guesses("lo,GER,na,cu,CMA,lu").mapIt(it.word) ==
        @["lo", "gerna", "cu", "cmalu"]
